unit FF2P.Smoke.ArchiveIntegrationCases;

interface

procedure RunArchiveIntegrationSmoke;

implementation

uses
  System.SysUtils,
  System.IOUtils,
  System.Classes,
  FF2P.Core.FilePorts,
  FF2P.Core.Operations,
  FF2P.Core.Archives,
  FF2P.Core.ArchiveFileSystem,
  FF2P.Windows.Archives,
  FF2P.Windows.VerifiedSources,
  FF2P.Windows.ArchiveFileSystem,
  FF2P.Windows.ArchiveWrite,
  FF2P.Windows.IsoImage,
  FF2P.Windows.PluginHost,
  FF2P.Windows.ShellSession,
  FF2P.Windows.FileCopy,
  FF2P.Windows.Paths;

type
  TLaunchProbe = class(TInterfacedObject, IFileOpen)
    Path: string;
    function Open(const ALocation: TFileLocation; const AContext: TOperationContext): TOperationOutcome;
  end;

  TEditDuringPack = class(TInterfacedObject, IArchiveEngine)
  private
    FEngine: IArchiveEngine;
    FSource: string;
  public
    constructor Create(const AEngine: IArchiveEngine; const ASource: string);
    function Pack(const ARequest: TArchivePackRequest): TOperationOutcome;
    function Extract(const ARequest: TArchiveExtractRequest): TOperationOutcome;
    function Test(const AArchivePath, APassword: string): TOperationOutcome;
    procedure SetProgressHandler(const AHandler: TArchiveProgressHandler);
  end;

function TLaunchProbe.Open(const ALocation: TFileLocation;
  const AContext: TOperationContext): TOperationOutcome;
begin
  Path := ALocation.Path;
  Result := TOperationOutcome.Create(osSucceeded);
end;

constructor TEditDuringPack.Create(const AEngine: IArchiveEngine; const ASource: string);
begin
  inherited Create;
  FEngine := AEngine;
  FSource := ASource;
end;

function TEditDuringPack.Pack(const ARequest: TArchivePackRequest): TOperationOutcome;
begin
  TFile.WriteAllText(FSource, 'edited', TEncoding.ASCII);
  TFile.WriteAllText(TPath.Combine(ExtractFileDir(FSource), 'late.txt'), 'late');
  Result := FEngine.Pack(ARequest);
end;

function TEditDuringPack.Extract(const ARequest: TArchiveExtractRequest): TOperationOutcome;
begin
  Result := FEngine.Extract(ARequest);
end;

function TEditDuringPack.Test(const AArchivePath, APassword: string): TOperationOutcome;
begin
  Result := FEngine.Test(AArchivePath, APassword);
end;

procedure TEditDuringPack.SetProgressHandler(const AHandler: TArchiveProgressHandler);
begin
  FEngine.SetProgressHandler(AHandler);
end;

var
  CheckCount: Integer = 0;

procedure Check(ACondition: Boolean; const AMessage: string);
begin
  Inc(CheckCount);
  if not ACondition then
    raise Exception.Create('FAIL: ' + AMessage);
  Writeln('PASS: ', AMessage);
end;

function FindEntry(const AEntries: TArray<TArchiveEntry>; const APath: string): Boolean;
var
  Index: Integer;
begin
  for Index := 0 to High(AEntries) do
    if SameText(AEntries[Index].Path, APath) then
      Exit(True);
  Result := False;
end;

function FindSevenZip: string;
var
  Candidate: string;
begin
  Result := TPath.Combine(ExtractFileDir(ParamStr(0)),
    'Modules\Total7zip\64\7z.exe');
  if TFile.Exists(Result) then
    Exit;
  Candidate := 'D:\DevProgramming\FF2P\Modules\Total7zip\64\7z.exe';
  if TFile.Exists(Candidate) then
    Exit(Candidate);
  Candidate := TPath.Combine(ExtractFileDir(ParamStr(0)),
    '..\Modules\Total7zip\64\7z.exe');
  if TFile.Exists(Candidate) then
    Exit(Candidate);
  Result := '';
end;

function Has7zMagic(const APath: string): Boolean;
var
  Data: TBytes;
  Magic: array[0..5] of Byte;
  Index: Integer;
begin
  Magic[0] := $37;
  Magic[1] := $7A;
  Magic[2] := $BC;
  Magic[3] := $AF;
  Magic[4] := $27;
  Magic[5] := $1C;
  Data := TFile.ReadAllBytes(APath);
  if Length(Data) < 6 then
    Exit(False);
  for Index := 0 to 5 do
    if Data[Index] <> Magic[Index] then
      Exit(False);
  Result := True;
end;

procedure RunArchiveIntegrationSmoke;
var
  Root, SourceDir, AddedPath, SecondAddedPath, ThirdAddedPath, TarPath, SevenPath, ZipPath,
    TgzPath, HostDir, HostZip, NestedSource, NestedZip, UnicodeAddedPath,
    Tool, BaseDir, LocalPath: string;
  Settings: TArchiveSettings;
  Engine: IArchiveEngine;
  Catalog: IArchiveCatalog;
  Writer: TArchiveWriter;
  Entries, InnerEntries: TArray<TArchiveEntry>;
  Outcome: TOperationOutcome;
  SafePath, Preserved, MoveSource, RarFile, UnpackDir, ExistingOutput, SkippedPath, AddedFile: string;
  RarRoot, Snapshot, Original: string;
  VerifiedFile, VerifiedFolder: TVerifiedSource;
  Retained: Boolean;
  RarEngine: IArchiveEngine;
  ArchiveMove: IFileMove;
  Context: TOperationContext;
  InvalidEngine: IArchiveEngine;
  DisabledTools: TArchiveSettings;
begin
  CheckCount := 0;
  Tool := FindSevenZip;
  if Tool = '' then
  begin
    Writeln('Archive integration tests skipped: 7-Zip tool is not deployed');
    Exit;
  end;
  Root := TPath.Combine(TPath.GetTempPath(), 'FF2P\ArchiveIntegrationTests');
  if TDirectory.Exists(Root) then
    TDirectory.Delete(Root, True);
  SourceDir := TPath.Combine(Root, 'source');
  TDirectory.CreateDirectory(TPath.Combine(SourceDir, 'sub'));
  TDirectory.CreateDirectory(TPath.Combine(SourceDir, 'Папка\Вложенная'));
  TFile.WriteAllText(TPath.Combine(SourceDir, 'a.txt'), 'alpha', TEncoding.UTF8);
  TFile.WriteAllText(TPath.Combine(SourceDir, 'sub\b.txt'), 'beta', TEncoding.UTF8);
  TFile.WriteAllText(TPath.Combine(SourceDir, 'Папка\файл.txt'), 'gamma', TEncoding.UTF8);
  TFile.WriteAllText(TPath.Combine(SourceDir, 'Папка\Вложенная\deep.txt'), 'delta', TEncoding.UTF8);
  AddedPath := TPath.Combine(Root, 'added.txt');
  SecondAddedPath := TPath.Combine(Root, 'second.txt');
  ThirdAddedPath := TPath.Combine(Root, 'third.txt');
  UnicodeAddedPath := TPath.Combine(Root, 'добавленный.txt');
  TFile.WriteAllText(AddedPath, 'epsilon', TEncoding.UTF8);
  TFile.WriteAllText(SecondAddedPath, 'zeta', TEncoding.UTF8);
  TFile.WriteAllText(ThirdAddedPath, 'theta', TEncoding.UTF8);
  TFile.WriteAllText(UnicodeAddedPath, 'eta', TEncoding.UTF8);

  Settings := DefaultArchiveSettings;
  Settings.SevenZipPath := Tool;
  BaseDir := ExtractFileDir(Tool);
  Engine := TWindowsArchiveEngine.Create(BaseDir, Settings);
  Catalog := TWindowsArchiveCatalog.Create(BaseDir, Settings);
  Writer := TArchiveWriter.Create(Engine, Catalog);
  try
    SafePath := TPath.Combine(Root, 'existing.zip');
    Preserved := 'keep earlier archive';
    TFile.WriteAllText(SafePath, Preserved, TEncoding.UTF8);
    DisabledTools := Settings;
    DisabledTools.SevenZipPath := TPath.Combine(Root, 'unavailable.exe');
    InvalidEngine := TWindowsArchiveEngine.Create(BaseDir, DisabledTools);
    Outcome := InvalidEngine.Pack(BuildPackRequest(SourceDir, SafePath,
      ['a.txt'], afZip, 5, True, True));
    Check((Outcome.Status = osFailed) and TFile.Exists(TPath.Combine(SourceDir, 'a.txt')) and
      (TFile.ReadAllText(SafePath, TEncoding.UTF8) = Preserved),
      'missing tool preserves the previous archive and the original file');
    Outcome := Engine.Pack(BuildPackRequest(SourceDir, SafePath,
      ['a.txt', 'not-present.txt'], afZip, 5, True, True));
    Check((Outcome.Status = osFailed) and TFile.Exists(TPath.Combine(SourceDir, 'a.txt')) and
      (TFile.ReadAllText(SafePath, TEncoding.UTF8) = Preserved),
      '7-Zip warning for a missing item preserves both the old archive and originals');
    MoveSource := TPath.Combine(SourceDir, 'verified');
    TDirectory.CreateDirectory(TPath.Combine(MoveSource, 'empty'));
    TFile.WriteAllText(TPath.Combine(MoveSource, 'test.txt'), 'byte check', TEncoding.UTF8);
    Outcome := Engine.Pack(BuildPackRequest(SourceDir, SafePath, ['verified'], afZip, 5, True, True));
    Check((Outcome.Status = osSucceeded) and not TDirectory.Exists(MoveSource) and
      (Engine.Test(SafePath, '').Status = osSucceeded),
      'packing with source deletion verifies the saved tree before removal');

    Original := TPath.Combine(Root, 'edited\user.txt');
    Snapshot := TPath.Combine(Root, 'snapshot\user.txt');
    TDirectory.CreateDirectory(ExtractFileDir(Original));
    TDirectory.CreateDirectory(ExtractFileDir(Snapshot));
    TFile.WriteAllText(Original, 'before', TEncoding.ASCII);
    TFile.Copy(Original, Snapshot);
    VerifiedFile := TVerifiedSource.Verify(Original, Snapshot);
    VerifiedFolder := TVerifiedSource.Verify(ExtractFileDir(Original), ExtractFileDir(Snapshot));
    TFile.WriteAllText(Original, 'edited', TEncoding.ASCII);
    Retained := False;
    try
      VerifiedFile.RemoveIfUnchanged;
    except
      on E: EInOutError do
        Retained := True;
    end;
    Check(Retained and (TFile.ReadAllText(Original, TEncoding.ASCII) = 'edited') and
      (TFile.ReadAllText(Snapshot, TEncoding.ASCII) = 'before'),
      'same-size edit after verification survives archive cleanup');
    TFile.WriteAllText(Original, 'before', TEncoding.ASCII);
    VerifiedFile.RemoveIfUnchanged;
    TFile.WriteAllText(Original, 'new arrival', TEncoding.ASCII);
    Retained := False;
    try
      VerifiedFolder.RemoveIfUnchanged;
    except
      on E: EOSError do
        Retained := True;
    end;
    Check(Retained and (TFile.ReadAllText(Original, TEncoding.ASCII) = 'new arrival'),
      'nonrecursive cleanup preserves a new file under the verified folder');

    RarRoot := ExtractFileDir(ParamStr(0));
    for var Level := 1 to 2 do
      if not FileExists(TPath.Combine(RarRoot, 'Modules\arc\Rar64.exe')) then
        RarRoot := ExtractFileDir(RarRoot);
    if FileExists(TPath.Combine(RarRoot, 'Modules\arc\Rar64.exe')) then
    begin
      RarEngine := TWindowsArchiveEngine.Create(RarRoot, Settings);
      RarFile := TPath.Combine(Root, 'conflict.rar');
      Outcome := RarEngine.Pack(BuildPackRequest(SourceDir, RarFile, ['a.txt'], afRar, 5, True, False));
      Check(Outcome.Status = osSucceeded, 'RAR collision fixture is packed: ' + Outcome.MessageText);
      UnpackDir := TPath.Combine(Root, 'rename');
      TDirectory.CreateDirectory(UnpackDir);
      ExistingOutput := TPath.Combine(UnpackDir, 'a.txt');
      TFile.WriteAllText(ExistingOutput, 'old data', TEncoding.ASCII);
      Outcome := RarEngine.Extract(BuildExtractRequest(RarFile, UnpackDir, aoRename, False));
      Check((Outcome.Status = osSucceeded) and
        (TFile.ReadAllText(ExistingOutput, TEncoding.ASCII) = 'old data') and
        (Length(TDirectory.GetFiles(UnpackDir)) = 2),
        'RAR auto rename keeps both versions: ' + Outcome.MessageText);
    end;

    var IsoMember := TPath.Combine(SourceDir, 'inside.zip');
    Outcome := Engine.Pack(BuildPackRequest(SourceDir, IsoMember, ['a.txt'], afZip, 1, True, False));
    Check(Outcome.Status = osSucceeded, 'a nested ISO fixture is ready');
    TFile.WriteAllText(TPath.Combine(SourceDir, 'sub\demo.exe'), 'fixture', TEncoding.ASCII);
    var IsoPath := TPath.Combine(Root, 'sample.iso');
    Outcome := Engine.Pack(BuildPackRequest(SourceDir, IsoPath,
      ['a.txt', 'sub', 'Папка', 'inside.zip'], afIso, 0, True, False));
    Check((Outcome.Status = osSucceeded) and not Has7zMagic(IsoPath),
      'ISO data image is created: ' + Outcome.MessageText);
    Outcome := Catalog.ListEntries(IsoPath, Entries);
    Check((Outcome.Status = osSucceeded) and FindEntry(Entries, 'Папка\файл.txt') and
      FindEntry(Entries, 'sub\b.txt'), 'ISO lists Unicode names and nested files');
    var Host := TPluginHost.Create(ExtractFilePath(ParamStr(0)));
    try
      Host.Discover;
      var AppCatalog: IArchiveCatalog := TPluginArchiveCatalog.Create(Host, Catalog);
      var LaunchProbe := TLaunchProbe.Create;
      var Opener: IFileOpen := TArchiveAwareFileOpener.Create(LaunchProbe, AppCatalog);
      Outcome := Opener.Open(LocalLocation(IsoPath + '\sub\demo.exe'), Default(TOperationContext));
      Check((Outcome.Status = osSucceeded) and TFile.Exists(LaunchProbe.Path) and
        (TFile.ReadAllText(LaunchProbe.Path) = 'fixture') and
        TFile.Exists(TPath.Combine(ExtractFileDir(LaunchProbe.Path), 'b.txt')),
        'Enter passes a real ISO program path and its neighbours to the launch adapter');
      Check(not Assigned(Host.WCXForFile(IsoPath)) and not Assigned(Host.WCXForFile('IMAGE.ISO')),
        'a WCX mapping cannot override the ISO data engine');
      Opener := nil;
      AppCatalog := nil;
    finally
      Host.Free;
    end;
    var FileCopy: IFileCopy := TArchiveWriteFileCopy.Create(TArchiveAwareFileCopy.Create(
      TCopyFileEx.Create(Default(TShellSettings)), Catalog), Writer);
    var CopyRequest := Default(TCopyRequest);
    CopyRequest.Sources := [LocalLocation(AddedPath)];
    CopyRequest.Destination := LocalLocation(IsoPath + '\sub');
    Outcome := FileCopy.Copy(CopyRequest, Default(TOperationContext));
    Check(Outcome.Status = osSucceeded, 'ISO accepts a nested copy: ' + Outcome.MessageText);
    Outcome := Catalog.Materialize(IsoPath, 'sub\added.txt', False, LocalPath);
    Check((Outcome.Status = osSucceeded) and (TFile.ReadAllText(LocalPath, TEncoding.UTF8) =
      TFile.ReadAllText(AddedPath, TEncoding.UTF8)) and TFile.Exists(AddedPath),
      'ISO reads the new file back and keeps its source');
    Outcome := Catalog.Materialize(IsoPath, 'Папка\файл.txt', False, LocalPath);
    Check((Outcome.Status = osSucceeded) and (TFile.ReadAllText(LocalPath, TEncoding.UTF8) = 'gamma'),
      'editing ISO preserves original Unicode file and data');
    var IsoOutput := TPath.Combine(Root, 'iso-out');
    TDirectory.CreateDirectory(IsoOutput);
    CopyRequest.Sources := [LocalLocation(IsoPath + '\sub\added.txt')];
    CopyRequest.Destination := LocalLocation(IsoOutput);
    Outcome := FileCopy.Copy(CopyRequest, Default(TOperationContext));
    Check((Outcome.Status = osSucceeded) and
      (TFile.ReadAllText(TPath.Combine(IsoOutput, 'added.txt')) = TFile.ReadAllText(AddedPath)),
      'F5 archive adapter copies from ISO to a local folder: ' + Outcome.MessageText);
    Check(not TFile.Exists(TPath.Combine(ExtractFileDir(ExtractFileDir(LocalPath)), 'a.txt')),
      'copying one ISO file does not expand unrelated root files');
    // A cached member that no longer matches the image must not be copied.
    Outcome := Catalog.Materialize(IsoPath, 'sub\added.txt', False, LocalPath);
    TFile.WriteAllText(LocalPath, 'cut');
    TFile.Delete(TPath.Combine(IsoOutput, 'added.txt'));
    Outcome := FileCopy.Copy(CopyRequest, Default(TOperationContext));
    Check((Outcome.Status = osSucceeded) and
      (TFile.ReadAllText(TPath.Combine(IsoOutput, 'added.txt')) = TFile.ReadAllText(AddedPath)),
      'F5 never copies a truncated or edited cache file: ' + Outcome.MessageText);
    Check(TFile.ReadAllText(LocalPath) = 'cut', 'a changed cache file is left for its owner');
    CopyRequest.Sources := [LocalLocation(IsoPath + '\sub')];
    Outcome := FileCopy.Copy(CopyRequest, Default(TOperationContext));
    Check((Outcome.Status = osSucceeded) and TFile.Exists(TPath.Combine(IsoOutput, 'sub\b.txt')) and
      TFile.Exists(TPath.Combine(IsoOutput, 'sub\added.txt')),
      'F5 copies a full ISO directory after a single member was cached: ' + Outcome.MessageText);
    CopyRequest.Sources := [LocalLocation(IsoPath + '\inside.zip')];
    Outcome := FileCopy.Copy(CopyRequest, Default(TOperationContext));
    Check((Outcome.Status = osSucceeded) and
      (Engine.Test(TPath.Combine(IsoOutput, 'inside.zip'), '').Status = osSucceeded),
      'an archive selected inside an ISO is copied as a file');
    var LabelPath := TPath.Combine(Root, 'label.iso');
    var LabelRequest := BuildPackRequest(SourceDir, LabelPath, ['a.txt'], afIso, 0, True, False);
    LabelRequest.VolumeLabel := 'Фото';
    var IsoLabel: string;
    Outcome := WriteDataIso(LabelRequest);
    Check(Outcome.Status = osSucceeded, 'an ISO with a Unicode label is written: ' + Outcome.MessageText);
    Outcome := CheckEditableIso(LabelPath, IsoLabel);
    Check((Outcome.Status = osSucceeded) and (IsoLabel = 'Фото'),
      'the Joliet volume label is read back: ' + IsoLabel + ' ' + Outcome.MessageText);
    Check(Writer.AddFiles(LabelPath, '', [LocalLocation(AddedPath)], '',
      Default(TOperationContext)).Status = osSucceeded, 'the labelled ISO accepts a file');
    Check((CheckEditableIso(LabelPath, IsoLabel).Status = osSucceeded) and (IsoLabel = 'Фото'),
      'the rebuilt ISO keeps its label');
    // A SUSP marker in the first root record is how Rock Ridge images start.
    var RockBytes := TFile.ReadAllBytes(LabelPath);
    var RootRecord := Integer(PCardinal(@RockBytes[16 * 2048 + 158])^) * 2048;
    RockBytes[RootRecord] := 42;
    RockBytes[RootRecord + 34] := Ord('S');
    RockBytes[RootRecord + 35] := Ord('P');
    RockBytes[RootRecord + 36] := 7;
    TFile.WriteAllBytes(LabelPath, RockBytes);
    Check(CheckEditableIso(LabelPath, IsoLabel).Status = osFailed,
      'a Rock Ridge ISO is read only');
    var ProtectedPath := TPath.Combine(Root, 'hybrid.iso');
    TFile.Copy(IsoPath, ProtectedPath);
    var ImageBytes := TFile.ReadAllBytes(ProtectedPath);
    ImageBytes[510] := $55;
    ImageBytes[511] := $AA;
    TFile.WriteAllBytes(ProtectedPath, ImageBytes);
    Outcome := Writer.AddFiles(ProtectedPath, '', [LocalLocation(SecondAddedPath)], '',
      Default(TOperationContext));
    var AfterEdit := TFile.ReadAllBytes(ProtectedPath);
    Check((Outcome.Status = osFailed) and (Length(ImageBytes) = Length(AfterEdit)) and
      CompareMem(@ImageBytes[0], @AfterEdit[0], Length(ImageBytes)),
      'a hybrid ISO is read only and a rejected edit keeps every original byte');
    ArchiveMove := TArchiveWriteFileMove.Create(nil, Writer);
    Outcome := ArchiveMove.Move([LocalLocation(SecondAddedPath)], LocalLocation(ProtectedPath),
      Default(TOperationContext));
    Check((Outcome.Status = osFailed) and TFile.Exists(SecondAddedPath),
      'F6 to protected ISO preserves the source');
    FileCopy := nil;
    // Standalone TAR: pack, list Unicode names, read a UTF-8 name, add a file.
    TarPath := TPath.Combine(Root, 'sample.tar');
    Outcome := Engine.Pack(BuildPackRequest(SourceDir, TarPath,
      ['a.txt', 'sub', 'Папка'], afTar, 0, True, False));
    Check(Outcome.Status = osSucceeded, 'TAR archive is packed');
    Check(not Has7zMagic(TarPath),
      'a .tar archive contains a tar stream, not 7z data');
    Outcome := Catalog.ListEntries(TarPath, Entries);
    Check((Outcome.Status = osSucceeded) and
      FindEntry(Entries, 'a.txt') and FindEntry(Entries, 'sub\b.txt') and
      FindEntry(Entries, 'Папка\файл.txt') and
      FindEntry(Entries, 'Папка\Вложенная\deep.txt'),
      'TAR listing preserves Cyrillic names and nested structure');
    Outcome := Catalog.Materialize(TarPath, 'Папка\файл.txt', False, LocalPath);
    Check((Outcome.Status = osSucceeded) and TFile.Exists(LocalPath) and
      (TFile.ReadAllText(LocalPath, TEncoding.UTF8) = 'gamma'),
      'a Cyrillic-named TAR entry extracts with the right content');
    Outcome := Writer.AddFiles(TarPath, '',
      [LocalLocation(AddedPath)], '', Default(TOperationContext));
    Check(Outcome.Status = osSucceeded, 'a file is added to a standalone TAR');
    Outcome := Catalog.ListEntries(TarPath, Entries);
    Check((Outcome.Status = osSucceeded) and FindEntry(Entries, 'added.txt') and
      FindEntry(Entries, 'Папка\файл.txt') and FindEntry(Entries, 'sub\b.txt') and
      (not Has7zMagic(TarPath)) and
      (Engine.Test(TarPath, '').Status = osSucceeded),
      'TAR editing keeps tar format, original Cyrillic entries and the added file');

    // Standalone 7z: pack and edit; must remain 7z and keep names.
    SevenPath := TPath.Combine(Root, 'sample.7z');
    Outcome := Engine.Pack(BuildPackRequest(SourceDir, SevenPath,
      ['a.txt', 'sub', 'Папка'], af7z, 5, True, False));
    Check((Outcome.Status = osSucceeded) and
      Has7zMagic(SevenPath),
      'a .7z archive contains 7z data');
    Outcome := Writer.AddFiles(SevenPath, '',
      [LocalLocation(AddedPath)], '', Default(TOperationContext));
    Check((Outcome.Status = osSucceeded) and
      Has7zMagic(SevenPath) and
      (Engine.Test(SevenPath, '').Status = osSucceeded),
      'editing a 7z archive keeps valid 7z data');
    Outcome := Catalog.ListEntries(SevenPath, Entries);
    Check((Outcome.Status = osSucceeded) and FindEntry(Entries, 'added.txt') and
      FindEntry(Entries, 'Папка\файл.txt') and
      FindEntry(Entries, 'Папка\Вложенная\deep.txt'),
      'editing a 7z archive keeps Cyrillic names and structure');

    // ZIP: pack/edit Unicode names.
    ZipPath := TPath.Combine(Root, 'sample.zip');
    Outcome := Engine.Pack(BuildPackRequest(SourceDir, ZipPath,
      ['a.txt', 'sub', 'Папка'], afZip, 5, True, False));
    Check(Outcome.Status = osSucceeded, 'ZIP archive is packed');
    var MarkerFile := TPath.Combine(Root, '.ff2p-complete');
    TFile.WriteAllText(MarkerFile, 'user data', TEncoding.ASCII);
    Outcome := Writer.AddFiles(ZipPath, '', [LocalLocation(MarkerFile)], '', Default(TOperationContext));
    Check((Outcome.Status = osSucceeded) and
      (Catalog.Materialize(ZipPath, '.ff2p-complete', True, LocalPath).Status = osSucceeded) and
      (TFile.ReadAllText(LocalPath, TEncoding.ASCII) = 'user data'),
      'archive marker cannot overwrite a user member');
    var FirstPart := TPath.Combine(SourceDir, 'split.001');
    var SecondPart := TPath.Combine(SourceDir, 'split.002');
    TFile.WriteAllText(FirstPart, 'first');
    TDirectory.CreateDirectory(TPath.Combine(Root, 'split.002'));
    Outcome := PublishVolumes([FirstPart, SecondPart], ZipPath);
    Check((Outcome.Status = osFailed) and TFile.Exists(FirstPart) and
      not TFile.Exists(TPath.Combine(Root, 'split.001')) and
      TDirectory.Exists(TPath.Combine(Root, 'split.002')), 'failed second volume rolls back the first');
    TFile.WriteAllText(SecondPart, 'second');
    TDirectory.Delete(TPath.Combine(Root, 'split.002'), False);
    Check(PublishVolumes([FirstPart, SecondPart], ZipPath).Status = osSucceeded,
      'volume publication retries after rollback');
    var LiveDir := TPath.Combine(Root, 'live');
    TDirectory.CreateDirectory(LiveDir);
    Original := TPath.Combine(LiveDir, 'live.txt');
    TFile.WriteAllText(Original, 'before', TEncoding.ASCII);
    var EditingWriter := TArchiveWriter.Create(TEditDuringPack.Create(Engine, Original), Catalog);
    try
      ArchiveMove := TArchiveWriteFileMove.Create(nil, EditingWriter);
      Outcome := ArchiveMove.Move([LocalLocation(LiveDir)], LocalLocation(ZipPath),
        Default(TOperationContext));
      Check((Outcome.Status = osPartial) and
        (TFile.ReadAllText(Original, TEncoding.ASCII) = 'edited') and
        TFile.Exists(TPath.Combine(LiveDir, 'late.txt')) and
        (Catalog.Materialize(ZipPath, 'live\live.txt', False, LocalPath).Status = osSucceeded) and
        (TFile.ReadAllText(LocalPath, TEncoding.ASCII) = 'before'),
        'F6 keeps changes and arrivals during repack of an open ZIP');
    finally
      ArchiveMove := nil;
      EditingWriter.Free;
    end;
    ArchiveMove := TArchiveWriteFileMove.Create(nil, Writer);
    SkippedPath := TPath.Combine(Root, 'a.txt');
    AddedFile := TPath.Combine(Root, 'moved.txt');
    TFile.WriteAllText(SkippedPath, 'source kept', TEncoding.ASCII);
    TFile.WriteAllText(AddedFile, 'stored', TEncoding.ASCII);
    Context := Default(TOperationContext);
    Context.ConflictPolicy := cpSkip;
    Outcome := ArchiveMove.Move([LocalLocation(SkippedPath), LocalLocation(AddedFile)],
      LocalLocation(ZipPath), Context);
    Check((Outcome.Status = osPartial) and TFile.Exists(SkippedPath) and
      not TFile.Exists(AddedFile) and (TFile.ReadAllText(SkippedPath, TEncoding.ASCII) = 'source kept') and
      (Catalog.ListEntries(ZipPath, Entries).Status = osSucceeded) and FindEntry(Entries, 'moved.txt'),
      'mixed F6 archives the accepted source and retains the skipped source');
    Check((Catalog.Materialize(ZipPath, 'a.txt', False, LocalPath).Status = osSucceeded) and
      (TFile.ReadAllText(LocalPath, TEncoding.UTF8) = 'alpha'),
      'F6 skip preserves the previous archive member');
    AddedFile := TPath.Combine(Root, 'second\a.txt');
    TDirectory.CreateDirectory(ExtractFileDir(AddedFile));
    TFile.WriteAllText(AddedFile, 'second', TEncoding.ASCII);
    Context.ConflictPolicy := cpReplace;
    Outcome := ArchiveMove.Move([LocalLocation(SkippedPath), LocalLocation(AddedFile)],
      LocalLocation(ZipPath), Context);
    Check((Outcome.Status = osFailed) and TFile.Exists(SkippedPath) and TFile.Exists(AddedFile) and
      (Catalog.Materialize(ZipPath, 'a.txt', False, LocalPath).Status = osSucceeded) and
      (TFile.ReadAllText(LocalPath, TEncoding.UTF8) = 'alpha'),
      'F6 rejects duplicate replace targets before changing ZIP or deleting either source');
    Context.ConflictPolicy := cpKeepBoth;
    Outcome := ArchiveMove.Move([LocalLocation(SkippedPath), LocalLocation(AddedFile)],
      LocalLocation(ZipPath), Context);
    Check((Outcome.Status = osSucceeded) and not TFile.Exists(SkippedPath) and
      not TFile.Exists(AddedFile) and
      (Catalog.Materialize(ZipPath, 'a (2).txt', False, LocalPath).Status = osSucceeded) and
      (TFile.ReadAllText(LocalPath, TEncoding.ASCII) = 'source kept') and
      (Catalog.Materialize(ZipPath, 'a (3).txt', False, LocalPath).Status = osSucceeded) and
      (TFile.ReadAllText(LocalPath, TEncoding.ASCII) = 'second'),
      'F6 keep both reserves distinct ZIP names including existing members');
    Context.ConflictPolicy := cpReplace;
    Outcome := ArchiveMove.Move([LocalLocation(BuildArchiveLocationPath(ZipPath, 'a.txt'))],
      LocalLocation(ZipPath), Context);
    Check((Outcome.Status = osFailed) and
      (Catalog.Materialize(ZipPath, 'a.txt', False, LocalPath).Status = osSucceeded) and
      (TFile.ReadAllText(LocalPath, TEncoding.UTF8) = 'alpha'),
      'F6 moving an archive member onto itself cannot delete the member');
    ArchiveMove := nil;
    Outcome := Writer.AddFiles(ZipPath, '',
      [LocalLocation(AddedPath)], '', Default(TOperationContext));
    Check(Outcome.Status = osSucceeded, 'a file is added to a ZIP archive');
    Outcome := Catalog.ListEntries(ZipPath, Entries);
    Check((Outcome.Status = osSucceeded) and FindEntry(Entries, 'added.txt') and
      FindEntry(Entries, 'Папка\файл.txt') and
      FindEntry(Entries, 'Папка\Вложенная\deep.txt'),
      'ZIP editing keeps UTF-8 Cyrillic names and folders');
    Outcome := Catalog.Materialize(ZipPath, 'Папка\Вложенная\deep.txt', False, LocalPath);
    Check((Outcome.Status = osSucceeded) and
      (TFile.ReadAllText(LocalPath, TEncoding.UTF8) = 'delta'),
      'a deep Cyrillic-named ZIP entry reads correctly after editing');

    // User scenario: BaseUTF8.tgz -> BaseUTF8.tar -> files; copy a file into the tar.
    TgzPath := TPath.Combine(Root, 'BaseUTF8.tgz');
    Outcome := Engine.Pack(BuildPackRequest(SourceDir, TgzPath,
      ['a.txt', 'sub', 'Папка'], afTgz, 9, True, False));
    Check(Outcome.Status = osSucceeded, 'BaseUTF8.tgz fixture is packed');
    Outcome := Catalog.ListEntries(TgzPath, Entries);
    Check((Outcome.Status = osSucceeded) and (Length(Entries) = 1) and
      (Entries[0].Path = 'BaseUTF8.tar'),
      'a freshly packed tgz exposes its tar stream under the archive name');
    Outcome := MaterializeArchiveLocation(Catalog,
      BuildArchiveLocationPath(TgzPath, 'BaseUTF8.tar\Папка\файл.txt'), False, LocalPath);
    Check((Outcome.Status = osSucceeded) and
      (TFile.ReadAllText(LocalPath, TEncoding.UTF8) = 'gamma'),
      'the nested tar inside a freshly packed tgz is readable with Cyrillic names');

    Outcome := Writer.AddFiles(TgzPath, 'BaseUTF8.tar',
      [LocalLocation(AddedPath)], '', Default(TOperationContext));
    Check(Outcome.Status = osSucceeded,
      'a file is copied into BaseUTF8.tgz\BaseUTF8.tar');
    Outcome := Catalog.ListEntries(TgzPath, Entries);
    Check((Outcome.Status = osSucceeded) and (Length(Entries) = 1) and
      (Entries[0].Path = 'BaseUTF8.tar'),
      'tgz editing preserves the inner tar name BaseUTF8.tar without ff2p-archive-edit names');
    Check(Engine.Test(TgzPath, '').Status = osSucceeded,
      'the edited tgz passes the archive integrity test');
    Outcome := Catalog.Materialize(TgzPath, 'BaseUTF8.tar', False, LocalPath);
    Check((Outcome.Status = osSucceeded) and TFile.Exists(LocalPath),
      'the edited BaseUTF8.tar stream can be extracted');
    if TFile.Exists(LocalPath) then
    begin
      Outcome := Catalog.ListEntries(LocalPath, InnerEntries);
      Check((Outcome.Status = osSucceeded) and
        FindEntry(InnerEntries, 'added.txt') and
        FindEntry(InnerEntries, 'a.txt') and
        FindEntry(InnerEntries, 'sub\b.txt') and
        FindEntry(InnerEntries, 'Папка\файл.txt') and
        FindEntry(InnerEntries, 'Папка\Вложенная\deep.txt') and
        not FindEntry(InnerEntries, 'BaseUTF8.tar') and
        not FindEntry(InnerEntries, 'ff2p-archive-edit-0CC22E0B.tar'),
        'the inner tar keeps the original files, folders and Cyrillic names with the added file');
    end;
    Outcome := MaterializeArchiveLocation(Catalog, BuildArchiveLocationPath(TgzPath, 'BaseUTF8.tar\added.txt'), False, LocalPath);
    Check((Outcome.Status = osSucceeded) and
      (TFile.ReadAllText(LocalPath, TEncoding.UTF8) = 'epsilon'),
      'the file copied into the nested tar is readable through the double archive');
    Outcome := MaterializeArchiveLocation(Catalog, BuildArchiveLocationPath(TgzPath, 'BaseUTF8.tar\Папка\Вложенная\deep.txt'), False, LocalPath);
    Check((Outcome.Status = osSucceeded) and
      (TFile.ReadAllText(LocalPath, TEncoding.UTF8) = 'delta'),
      'Cyrillic files inside the double archive stay intact after editing');

    Outcome := Writer.AddFiles(TgzPath, 'BaseUTF8.tar\sub',
      [LocalLocation(SecondAddedPath)], '', Default(TOperationContext));
    Check(Outcome.Status = osSucceeded, 'a file is copied into a subfolder of the nested tar');
    Outcome := Catalog.ListEntries(TgzPath, Entries);
    Check((Outcome.Status = osSucceeded) and (Length(Entries) = 1) and
      (Entries[0].Path = 'BaseUTF8.tar'),
      'editing a nested tar subfolder still preserves the tgz wrapper name');
    Outcome := MaterializeArchiveLocation(Catalog, BuildArchiveLocationPath(TgzPath, 'BaseUTF8.tar\sub\second.txt'), False, LocalPath);
    Check((Outcome.Status = osSucceeded) and
      (TFile.ReadAllText(LocalPath, TEncoding.UTF8) = 'zeta') and
      (MaterializeArchiveLocation(Catalog, BuildArchiveLocationPath(TgzPath, 'BaseUTF8.tar\a.txt'), False, LocalPath).Status = osSucceeded) and
      (TFile.ReadAllText(LocalPath, TEncoding.UTF8) = 'alpha'),
      'subfolder additions in the nested tar are stored and original files remain');
    Outcome := MaterializeArchiveLocation(Catalog, BuildArchiveLocationPath(TgzPath, 'BaseUTF8.tar\added.txt'), False, LocalPath);
    Check((Outcome.Status = osSucceeded) and
      (TFile.ReadAllText(LocalPath, TEncoding.UTF8) = 'epsilon'),
      'earlier additions in the nested tar survive later edits');

    Outcome := Writer.AddFiles(TgzPath, '',
      [LocalLocation(ThirdAddedPath)], '', Default(TOperationContext));
    Check(Outcome.Status = osSucceeded,
      'a file copied into the tgz root is accepted');
    Outcome := Catalog.ListEntries(TgzPath, Entries);
    Check((Outcome.Status = osSucceeded) and (Length(Entries) = 1) and
      (Entries[0].Path = 'BaseUTF8.tar'),
      'adding to the tgz root keeps the BaseUTF8.tar wrapper name and structure');
    Outcome := MaterializeArchiveLocation(Catalog,
      BuildArchiveLocationPath(TgzPath, 'BaseUTF8.tar\third.txt'), False, LocalPath);
    Check((Outcome.Status = osSucceeded) and
      (TFile.ReadAllText(LocalPath, TEncoding.UTF8) = 'theta') and
      (MaterializeArchiveLocation(Catalog,
        BuildArchiveLocationPath(TgzPath, 'BaseUTF8.tar\sub\second.txt'), False, LocalPath).Status = osSucceeded) and
      (TFile.ReadAllText(LocalPath, TEncoding.UTF8) = 'zeta'),
      'a tgz-root addition lands inside the wrapped tar without adding layers');

    // Nested archive inside a subdirectory: host.zip\inner\nested.zip.
    NestedSource := TPath.Combine(Root, 'nested_source');
    TDirectory.CreateDirectory(NestedSource);
    TFile.WriteAllText(TPath.Combine(NestedSource, 'deep.txt'), 'nested', TEncoding.UTF8);
    TFile.WriteAllText(TPath.Combine(NestedSource, 'вложенный.txt'), 'nested-cyr', TEncoding.UTF8);
    NestedZip := TPath.Combine(Root, 'nested.zip');
    Outcome := Engine.Pack(BuildPackRequest(NestedSource, NestedZip,
      ['deep.txt', 'вложенный.txt'], afZip, 5, True, False));
    Check(Outcome.Status = osSucceeded, 'nested archive fixture is packed');
    HostDir := TPath.Combine(Root, 'host_source');
    TDirectory.CreateDirectory(TPath.Combine(HostDir, 'inner'));
    TFile.WriteAllText(TPath.Combine(HostDir, 'top.txt'), 'top', TEncoding.UTF8);
    TFile.Copy(NestedZip, TPath.Combine(HostDir, 'inner\nested.zip'));
    HostZip := TPath.Combine(Root, 'host.zip');
    Outcome := Engine.Pack(BuildPackRequest(HostDir, HostZip,
      ['top.txt', 'inner'], afZip, 5, True, False));
    Check(Outcome.Status = osSucceeded, 'host archive with a nested archive folder is packed');
    Outcome := MaterializeArchiveLocation(Catalog, BuildArchiveLocationPath(HostZip, 'inner\nested.zip\вложенный.txt'), False, LocalPath);
    Check((Outcome.Status = osSucceeded) and
      (TFile.ReadAllText(LocalPath, TEncoding.UTF8) = 'nested-cyr'),
      'a nested archive inside a subdirectory is readable through the catalog');
    Outcome := Writer.AddFiles(HostZip, 'inner\nested.zip',
      [LocalLocation(AddedPath)], '', Default(TOperationContext));
    Check(Outcome.Status = osSucceeded, 'a file is added to a nested archive inside a subdirectory');
    Outcome := MaterializeArchiveLocation(Catalog, BuildArchiveLocationPath(HostZip, 'inner\nested.zip\added.txt'), False, LocalPath);
    Check((Outcome.Status = osSucceeded) and
      (TFile.ReadAllText(LocalPath, TEncoding.UTF8) = 'epsilon'),
      'the added file is readable inside the nested archive in a subdirectory');
    Outcome := MaterializeArchiveLocation(Catalog, BuildArchiveLocationPath(HostZip, 'inner\nested.zip\deep.txt'), False, LocalPath);
    Check((Outcome.Status = osSucceeded) and
      (TFile.ReadAllText(LocalPath, TEncoding.UTF8) = 'nested') and
      (Catalog.Materialize(HostZip, 'top.txt', False, LocalPath).Status = osSucceeded) and
      (TFile.ReadAllText(LocalPath, TEncoding.UTF8) = 'top'),
      'outer and nested files survive editing an archive inside a subdirectory');
    Outcome := Writer.AddFiles(HostZip, '',
      [LocalLocation(UnicodeAddedPath)], '', Default(TOperationContext));
    Check(Outcome.Status = osSucceeded, 'a Cyrillic-named file is added to the host ZIP');
    Outcome := Catalog.Materialize(HostZip, 'добавленный.txt', False, LocalPath);
    Check((Outcome.Status = osSucceeded) and
      (TFile.ReadAllText(LocalPath, TEncoding.UTF8) = 'eta') and
      (MaterializeArchiveLocation(Catalog, BuildArchiveLocationPath(HostZip, 'inner\nested.zip\added.txt'), False, LocalPath).Status = osSucceeded),
      'a Cyrillic-named ZIP entry is stored without breaking the nested archive');
  finally
    ArchiveMove := nil;
    if TDirectory.Exists(Root) then
      TDirectory.Delete(Root, True);
  end;
  Writeln(Format('Archive Integration Tests Found: %d; Passed: %d',
    [CheckCount, CheckCount]));
end;

end.
