unit FF2P.Windows.ArchiveFileSystem;

interface

uses
  System.SysUtils,
  System.Classes,
  System.Generics.Collections,
  System.SyncObjs,
  System.IOUtils,
  System.Math,
  Winapi.Windows,
  FF2P.Core.FilePorts,
  FF2P.Core.Operations,
  FF2P.Core.Archives,
  FF2P.Core.ArchiveFileSystem,
  FF2P.Windows.Paths;

type
  TArchiveIndex = class
  public
    SizeBytes: Int64;
    ModifiedAt: TDateTime;
    Entries: TArray<TArchiveEntry>;
  end;

  TWindowsArchiveCatalog = class(TInterfacedObject, IArchiveCatalog)
  private
    FBaseDirectory: string;
    FSettings: TArchiveSettings;
    FIndexes: TDictionary<string, TArchiveIndex>;
    FLock: TCriticalSection;
    function SevenZipPath: string;
    function CacheDirectory(const AArchivePath: string): string;
    procedure Run7z(const AParameters: string; out AOutput: string;
      out AExitCode: Cardinal; out AStarted: Boolean);
    function LoadEntries(const AArchivePath: string;
      out AEntries: TArray<TArchiveEntry>): TOperationOutcome;
    function TryFileEntry(const AArchivePath, AInternalPath: string;
      out AEntry: TArchiveEntry): Boolean;
    function ExtractMember(const AArchivePath, AInternalPath,
      ADirectory: string): TOperationOutcome;
    function MaterializeFile(const AArchivePath, AInternalPath, ACache: string;
      const AEntry: TArchiveEntry; out ALocalPath: string): TOperationOutcome;
  public
    constructor Create(const ABaseDirectory: string;
      const ASettings: TArchiveSettings);
    destructor Destroy; override;
    function ListEntries(const AArchivePath: string;
      out AEntries: TArray<TArchiveEntry>): TOperationOutcome;
    function Materialize(const AArchivePath, AInternalPath: string;
      AWholeArchive: Boolean; out ALocalPath: string): TOperationOutcome;
  end;

  TArchiveAwareDirectoryReader = class(TInterfacedObject, IDirectoryReader)
  private
    FInner: IDirectoryReader;
    FCatalog: IArchiveCatalog;
  public
    constructor Create(const AInner: IDirectoryReader;
      const ACatalog: IArchiveCatalog);
    function List(const ADirectory: TFileLocation;
      const AContext: TOperationContext;
      out AEntries: TArray<TFileEntry>): TOperationOutcome;
  end;

  TArchiveAwareFileOpener = class(TInterfacedObject, IFileOpen)
  private
    FInner: IFileOpen;
    FCatalog: IArchiveCatalog;
  public
    constructor Create(const AInner: IFileOpen;
      const ACatalog: IArchiveCatalog);
    function Open(const ALocation: TFileLocation;
      const AContext: TOperationContext): TOperationOutcome;
  end;

  TArchiveAwareFileCopy = class(TInterfacedObject, IFileCopy)
  private
    FInner: IFileCopy;
    FCatalog: IArchiveCatalog;
  public
    constructor Create(const AInner: IFileCopy;
      const ACatalog: IArchiveCatalog);
    function Copy(const ARequest: TCopyRequest;
      const AContext: TOperationContext): TOperationOutcome;
  end;

  TArchiveAwareFileVerbLauncher = class(TInterfacedObject, IFileVerbLauncher)
  private
    FInner: IFileVerbLauncher;
    FCatalog: IArchiveCatalog;
  public
    constructor Create(const AInner: IFileVerbLauncher;
      const ACatalog: IArchiveCatalog);
    function Launch(const ALocation: TFileLocation; const AVerb: string;
      const AContext: TOperationContext): TOperationOutcome;
  end;

implementation

function HashText(const AText: string): Cardinal;
var
  Index: Integer;
begin
  Result := 2166136261;
  for Index := 1 to Length(AText) do
  begin
    Result := Result xor Ord(AText[Index]);
    Result := Result * 16777619;
  end;
end;

function TWindowsArchiveCatalog.SevenZipPath: string;
var
  Configured: string;
begin
  Configured := FSettings.SevenZipPath.Trim;
  if Configured <> '' then
  begin
    if ExtractFileDrive(Configured) = '' then
      Exit(TPath.Combine(FBaseDirectory, Configured));
    Exit(Configured);
  end;
  if SizeOf(Pointer) = 8 then
    Result := TPath.Combine(FBaseDirectory, 'Modules\Total7zip\64\7z.exe')
  else
    Result := TPath.Combine(FBaseDirectory, 'Modules\Total7zip\7z.exe');
end;

constructor TWindowsArchiveCatalog.Create(const ABaseDirectory: string;
  const ASettings: TArchiveSettings);
begin
  inherited Create;
  FBaseDirectory := ABaseDirectory;
  FSettings := ASettings;
  FIndexes := TDictionary<string, TArchiveIndex>.Create;
  FLock := TCriticalSection.Create;
end;

destructor TWindowsArchiveCatalog.Destroy;
begin
  FIndexes.Free;
  FLock.Free;
  inherited;
end;

procedure TWindowsArchiveCatalog.Run7z(const AParameters: string;
  out AOutput: string; out AExitCode: Cardinal; out AStarted: Boolean);
var
  Tool, CommandLine: string;
  Startup: TStartupInfoW;
  Process: TProcessInformation;
  Security: TSecurityAttributes;
  ReadPipe, WritePipe: THandle;
  Buffer: array[0..8191] of AnsiChar;
  Read: DWORD;
  Bytes: TBytes;
begin
  AOutput := '';
  AExitCode := Cardinal(-1);
  AStarted := False;
  Tool := SevenZipPath;
  if not TFile.Exists(Tool) then
    Exit;
  CommandLine := '"' + Tool + '" ' + AParameters;
  UniqueString(CommandLine);
  Security := Default(TSecurityAttributes);
  Security.nLength := SizeOf(Security);
  Security.bInheritHandle := True;
  if not CreatePipe(ReadPipe, WritePipe, @Security, 0) then
    Exit;
  try
    SetHandleInformation(ReadPipe, HANDLE_FLAG_INHERIT, 0);
    Startup := Default(TStartupInfoW);
    Startup.cb := SizeOf(Startup);
    Startup.dwFlags := STARTF_USESTDHANDLES;
    Startup.hStdOutput := WritePipe;
    Startup.hStdError := WritePipe;
    Startup.hStdInput := GetStdHandle(STD_INPUT_HANDLE);
    if not CreateProcessW(PWideChar(Tool), PWideChar(CommandLine), nil, nil, True,
      CREATE_NO_WINDOW, nil, nil, Startup, Process) then
      Exit;
    AStarted := True;
    CloseHandle(WritePipe);
    WritePipe := 0;
    try
      repeat
        if not ReadFile(ReadPipe, Buffer, SizeOf(Buffer), Read, nil) then
          Break;
        if Read = 0 then
          Break;
        SetLength(Bytes, Length(Bytes) + Read);
        Move(Buffer[0], Bytes[Length(Bytes) - Read], Read);
      until False;
      if Length(Bytes) > 0 then
        AOutput := TEncoding.UTF8.GetString(Bytes);
    finally
      if ReadPipe <> 0 then
        CloseHandle(ReadPipe);
      ReadPipe := 0;
    end;
    try
      WaitForSingleObject(Process.hProcess, INFINITE);
      GetExitCodeProcess(Process.hProcess, AExitCode);
    finally
      CloseHandle(Process.hThread);
      CloseHandle(Process.hProcess);
    end;
  finally
    if WritePipe <> 0 then
      CloseHandle(WritePipe);
    if ReadPipe <> 0 then
      CloseHandle(ReadPipe);
  end;
end;

function TWindowsArchiveCatalog.CacheDirectory(
  const AArchivePath: string): string;
var
  SizeBytes: Int64;
  ModifiedAt: TDateTime;
  Key: string;
  Name: string;
begin
  SizeBytes := 0;
  ModifiedAt := 0;
  try
    SizeBytes := TFile.GetSize(AArchivePath);
    ModifiedAt := TFile.GetLastWriteTime(AArchivePath);
  except
    SizeBytes := 0;
    ModifiedAt := 0;
  end;
  Key := AArchivePath + '|' + IntToStr(SizeBytes) + '|' +
    FloatToStr(ModifiedAt);
  Name := ExtractFileName(AArchivePath);
  Result := TPath.Combine(TPath.GetTempPath, 'FF2P\Archives-v2',
    Name + '-' + IntToHex(HashText(Key), 8));
end;

function TWindowsArchiveCatalog.LoadEntries(const AArchivePath: string;
  out AEntries: TArray<TArchiveEntry>): TOperationOutcome;
var
  Index: TArchiveIndex;
  SizeBytes: Int64;
  ModifiedAt: TDateTime;
  Output: string;
  ExitCode: Cardinal;
  Started: Boolean;
  Params: string;
  OldIndex: TArchiveIndex;
begin
  AEntries := nil;
  if not TFile.Exists(AArchivePath) then
    Exit(TOperationOutcome.Create(osFailed, 'Archive not found: ' + AArchivePath));
  SizeBytes := 0;
  ModifiedAt := 0;
  try
    SizeBytes := TFile.GetSize(AArchivePath);
    ModifiedAt := TFile.GetLastWriteTime(AArchivePath);
  except
    SizeBytes := 0;
    ModifiedAt := 0;
  end;
  FLock.Acquire;
  try
    if FIndexes.TryGetValue(AArchivePath, Index) and
      (Index.SizeBytes = SizeBytes) and (Index.ModifiedAt = ModifiedAt) then
    begin
      AEntries := System.Copy(Index.Entries);
      Exit(TOperationOutcome.Create(osSucceeded));
    end;
  finally
    FLock.Release;
  end;
  Params := 'l -slt -sccUTF-8 -y "' + AArchivePath + '"';
  Run7z(Params, Output, ExitCode, Started);
  if not Started then
    Exit(TOperationOutcome.Create(osFailed,
      'Could not start archive tool: ' + SevenZipPath));
  if ExitCode <> 0 then
    Exit(TOperationOutcome.Create(osFailed,
      'Could not list archive: ' + AArchivePath));
  if not Parse7zListing(Output, AEntries) then
    Exit(TOperationOutcome.Create(osFailed,
      'Could not parse archive listing: ' + AArchivePath));
  Index := TArchiveIndex.Create;
  Index.SizeBytes := SizeBytes;
  Index.ModifiedAt := ModifiedAt;
  Index.Entries := System.Copy(AEntries);
  FLock.Acquire;
  try
    if FIndexes.TryGetValue(AArchivePath, OldIndex) then
      OldIndex.Free;
    FIndexes.AddOrSetValue(AArchivePath, Index);
  finally
    FLock.Release;
  end;
  Result := TOperationOutcome.Create(osSucceeded);
end;

function TWindowsArchiveCatalog.ListEntries(const AArchivePath: string;
  out AEntries: TArray<TArchiveEntry>): TOperationOutcome;
begin
  Result := LoadEntries(AArchivePath, AEntries);
end;

function TWindowsArchiveCatalog.TryFileEntry(const AArchivePath,
  AInternalPath: string; out AEntry: TArchiveEntry): Boolean;
var
  Entries: TArray<TArchiveEntry>;
begin
  Result := False;
  AEntry := Default(TArchiveEntry);
  if LoadEntries(AArchivePath, Entries).Status <> osSucceeded then
    Exit;
  for var Entry in Entries do
    if not Entry.IsDirectory and
      SameText(NormalizeArchiveInternalPath(Entry.Path), AInternalPath) then
    begin
      AEntry := Entry;
      Exit(True);
    end;
end;

function TWindowsArchiveCatalog.ExtractMember(const AArchivePath,
  AInternalPath, ADirectory: string): TOperationOutcome;
var
  Output: string;
  ExitCode: Cardinal;
  Started: Boolean;
begin
  Run7z('x -y -spd -o"' + ADirectory + '" "' + AArchivePath + '" "' +
    AInternalPath + '"', Output, ExitCode, Started);
  if not Started then
    Exit(TOperationOutcome.Create(osFailed,
      'Could not start archive tool: ' + SevenZipPath));
  if ExitCode <> 0 then
    Exit(TOperationOutcome.Create(osFailed,
      'Could not unpack archive entry: ' + AInternalPath));
  Result := TOperationOutcome.Create(osSucceeded);
end;

function CachedFileMatches(const APath: string; const AEntry: TArchiveEntry): Boolean;
const
  // FAT and ZIP store times with a two second step.
  TimeTolerance = 2.5 / SecsPerDay;
begin
  try
    Result := TFile.Exists(APath) and (TFile.GetSize(APath) = AEntry.SizeBytes) and
      // Some archives keep no time: the size still tells a partial file.
      ((AEntry.ModifiedAt <= 0) or
        (Abs(TFile.GetLastWriteTime(APath) - AEntry.ModifiedAt) <= TimeTolerance));
  except
    Result := False;
  end;
end;

{ Only a file that still matches the archive listing is reused. Anything else
  (a partial extraction, a copy edited by a viewer) is unpacked again beside the
  cache, and the existing file is left alone because it may hold user edits. }
function TWindowsArchiveCatalog.MaterializeFile(const AArchivePath, AInternalPath,
  ACache: string; const AEntry: TArchiveEntry; out ALocalPath: string): TOperationOutcome;
var
  Target, Stage, Extracted: string;
begin
  ALocalPath := '';
  Target := TPath.Combine(ACache, AInternalPath);
  if CachedFileMatches(Target, AEntry) then
  begin
    ALocalPath := Target;
    Exit(TOperationOutcome.Create(osSucceeded));
  end;
  Stage := TPath.Combine(ACache + '.stage', TGUID.NewGuid.ToString);
  Extracted := TPath.Combine(Stage, AInternalPath);
  try
    TDirectory.CreateDirectory(Stage);
    Result := ExtractMember(AArchivePath, AInternalPath, Stage);
    if (Result.Status = osSucceeded) and not TFile.Exists(Extracted) then
      Result := TOperationOutcome.Create(osFailed,
        'The archive entry was not extracted: ' + AInternalPath);
    if Result.Status = osSucceeded then
    begin
      ALocalPath := Extracted;
      if not TFile.Exists(Target) then
      begin
        TDirectory.CreateDirectory(ExtractFileDir(Target));
        if RenameFile(Extracted, Target) then
          ALocalPath := Target;
      end;
    end;
  except
    on Error: Exception do
      Result := TOperationOutcome.Create(osFailed, Error.Message);
  end;
  if (ALocalPath <> Extracted) or (Result.Status <> osSucceeded) then
    try
      if TDirectory.Exists(Stage) then
        TDirectory.Delete(Stage, True);
    except
      // A leftover in TEMP is never reused: every stage has its own name.
    end;
end;

function TWindowsArchiveCatalog.Materialize(const AArchivePath,
  AInternalPath: string; AWholeArchive: Boolean;
  out ALocalPath: string): TOperationOutcome;
var
  Cache, Target, Marker, Params, Output: string;
  Internal: string;
  ExitCode: Cardinal;
  Started: Boolean;
  Member: TArchiveEntry;
begin
  ALocalPath := '';
  if not TFile.Exists(AArchivePath) then
    Exit(TOperationOutcome.Create(osFailed, 'Archive not found: ' + AArchivePath));
  Internal := NormalizeArchiveInternalPath(AInternalPath);
  Cache := CacheDirectory(AArchivePath);
  try
    TDirectory.CreateDirectory(Cache);
  except
    on Error: Exception do
      Exit(TOperationOutcome.Create(osFailed, Error.Message));
  end;
  if AWholeArchive then
  begin
    Marker := Cache + '.complete';
    if not TFile.Exists(Marker) then
    begin
      Params := 'x -y -o"' + Cache + '" "' + AArchivePath + '"';
      Run7z(Params, Output, ExitCode, Started);
      if not Started then
        Exit(TOperationOutcome.Create(osFailed,
          'Could not start archive tool: ' + SevenZipPath));
      if ExitCode <> 0 then
        Exit(TOperationOutcome.Create(osFailed,
          'Could not unpack archive: ' + AArchivePath));
      TFile.WriteAllText(Marker, '');
    end;
    Target := Cache;
    if Internal <> '' then
      Target := TPath.Combine(Cache, Internal);
  end
  else
  begin
    if Internal = '' then
      Exit(TOperationOutcome.Create(osFailed, 'Archive entry is missing'));
    if TryFileEntry(AArchivePath, Internal, Member) then
      Exit(MaterializeFile(AArchivePath, Internal, Cache, Member, ALocalPath));
    // A directory is unpacked every time, so a failed attempt cannot be reused.
    Target := TPath.Combine(Cache, Internal);
    Result := ExtractMember(AArchivePath, Internal, Cache);
    if Result.Status <> osSucceeded then
      Exit;
  end;
  if not TFile.Exists(Target) and not TDirectory.Exists(Target) then
    Exit(TOperationOutcome.Create(osFailed,
      'The archive entry was not extracted: ' + Internal));
  ALocalPath := Target;
  Result := TOperationOutcome.Create(osSucceeded);
end;

constructor TArchiveAwareDirectoryReader.Create(const AInner: IDirectoryReader;
  const ACatalog: IArchiveCatalog);
begin
  inherited Create;
  FInner := AInner;
  FCatalog := ACatalog;
end;

function TArchiveAwareDirectoryReader.List(const ADirectory: TFileLocation;
  const AContext: TOperationContext; out AEntries: TArray<TFileEntry>): TOperationOutcome;
var
  Location: TArchiveLocation;
  CurrentArchive, Remaining, InternalPrefix: string;
  Raw: TArray<TArchiveEntry>;
  Children: TArray<TArchiveDirectoryEntry>;
  Entry: TFileEntry;
  Index: Integer;
begin
  AEntries := nil;
  if not ParseArchiveLocation(ADirectory.Path, Location) or not Location.IsArchive then
    Exit(FInner.List(ADirectory, AContext, AEntries));
  if not ResolveArchiveLocation(FCatalog, ADirectory.Path, CurrentArchive,
    Remaining, InternalPrefix) then
    Exit(FInner.List(ADirectory, AContext, AEntries));
  Result := FCatalog.ListEntries(CurrentArchive, Raw);
  if Result.Status <> osSucceeded then
    Exit;
  Children := ArchiveDirectoryEntries(Raw, Remaining);
  SetLength(AEntries, Length(Children));
  for Index := 0 to High(Children) do
  begin
    Entry := Default(TFileEntry);
    Entry.Name := Children[Index].Name;
    Entry.Location := LocalLocation(BuildArchiveLocationPath(Location.ArchivePath,
      InternalPrefix + Children[Index].InternalPath));
    Entry.IsDirectory := Children[Index].IsDirectory;
    Entry.SizeBytes := Children[Index].SizeBytes;
    Entry.ModifiedAt := Children[Index].ModifiedAt;
    if Children[Index].Encrypted then
      Include(Entry.Attributes, fatEncrypted);
    AEntries[Index] := Entry;
  end;
end;

constructor TArchiveAwareFileOpener.Create(const AInner: IFileOpen;
  const ACatalog: IArchiveCatalog);
begin
  inherited Create;
  FInner := AInner;
  FCatalog := ACatalog;
end;

function TArchiveAwareFileOpener.Open(const ALocation: TFileLocation;
  const AContext: TOperationContext): TOperationOutcome;
var
  Location: TArchiveLocation;
  LocalPath: string;
  WholeArchive: Boolean;
begin
  if not ParseArchiveLocation(ALocation.Path, Location) or
    not Location.IsArchive or (Location.InternalPath = '') then
    Exit(FInner.Open(ALocation, AContext));
  WholeArchive := IsExecutableArchiveEntry(Location.InternalPath);
  Result := MaterializeArchiveLocation(FCatalog, ALocation.Path, WholeArchive,
    LocalPath);
  if Result.Status <> osSucceeded then
    Exit;
  Result := FInner.Open(LocalLocation(LocalPath), AContext);
end;

constructor TArchiveAwareFileCopy.Create(const AInner: IFileCopy;
  const ACatalog: IArchiveCatalog);
begin
  inherited Create;
  FInner := AInner;
  FCatalog := ACatalog;
end;

function TArchiveAwareFileCopy.Copy(const ARequest: TCopyRequest;
  const AContext: TOperationContext): TOperationOutcome;
var
  Request: TCopyRequest;
  Source: TFileLocation;
  Location: TArchiveLocation;
  LocalPath, Container, Internal, Prefix: string;
  Sources: TArray<TFileLocation>;
  Index: Integer;
  AnyArchive: Boolean;
begin
  Sources := System.Copy(ARequest.Sources);
  AnyArchive := False;
  for Index := 0 to High(Sources) do
  begin
    Source := Sources[Index];
    if ParseArchiveLocation(Source.Path, Location) and Location.IsArchive and
      (Location.InternalPath <> '') then
    begin
      if not ResolveArchiveLocation(FCatalog, Source.Path, Container, Internal, Prefix) then
        Exit(TOperationOutcome.Create(osFailed, 'Invalid archive path: ' + Source.Path));
      // A nested archive selected as a file has already been extracted by the resolver.
      if Internal = '' then
        LocalPath := Container
      else
      begin
        Result := FCatalog.Materialize(Container, Internal,
          not SameText(ExtractFileExt(Container), '.iso'), LocalPath);
        if Result.Status <> osSucceeded then
          Exit;
      end;
      Sources[Index] := LocalLocation(LocalPath);
      AnyArchive := True;
    end;
  end;
  if not AnyArchive then
    Exit(FInner.Copy(ARequest, AContext));
  Request := ARequest;
  Request.Sources := Sources;
  Result := FInner.Copy(Request, AContext);
end;

constructor TArchiveAwareFileVerbLauncher.Create(const AInner: IFileVerbLauncher;
  const ACatalog: IArchiveCatalog);
begin
  inherited Create;
  FInner := AInner;
  FCatalog := ACatalog;
end;

function TArchiveAwareFileVerbLauncher.Launch(const ALocation: TFileLocation;
  const AVerb: string; const AContext: TOperationContext): TOperationOutcome;
var
  Location: TArchiveLocation;
  LocalPath: string;
  WholeArchive: Boolean;
begin
  if not ParseArchiveLocation(ALocation.Path, Location) or
    not Location.IsArchive or (Location.InternalPath = '') then
    Exit(FInner.Launch(ALocation, AVerb, AContext));
  WholeArchive := IsExecutableArchiveEntry(Location.InternalPath);
  Result := MaterializeArchiveLocation(FCatalog, ALocation.Path, WholeArchive,
    LocalPath);
  if Result.Status <> osSucceeded then
    Exit;
  Result := FInner.Launch(LocalLocation(LocalPath), AVerb, AContext);
end;

end.
