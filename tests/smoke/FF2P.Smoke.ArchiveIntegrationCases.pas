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
  FF2P.Windows.ArchiveFileSystem,
  FF2P.Windows.ArchiveWrite,
  FF2P.Windows.Paths;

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
    if TDirectory.Exists(Root) then
      TDirectory.Delete(Root, True);
  end;
  Writeln(Format('Archive Integration Tests Found: %d; Passed: %d',
    [CheckCount, CheckCount]));
end;

end.
