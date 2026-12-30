unit FF2P.Smoke.WindowsCases;

interface

uses
  System.SysUtils,
  FF2P.Smoke.Temp,
  System.IOUtils,
  System.Classes,
  Winapi.Windows,
  Winapi.ActiveX,
  Winapi.ShlObj,
  FF2P.Core.FilePorts,
  FF2P.Core.Operations,
  FF2P.Core.FileCommandContext,
  FF2P.Core.FileCommands,
  FF2P.Core.FileSearch,
  FF2P.Presentation.Search,
  FF2P.Presentation.JobManager,
  FF2P.Presentation.CommandLine,
  FF2P.Storage.SearchTemplates,
  FF2P.Storage.SettingsIni,
  FF2P.Windows.Paths,
  FF2P.Windows.FileSources,
  FF2P.Windows.FileCopy,
  FF2P.Windows.ShellFiles,
  FF2P.Windows.ShellProgress,
  FF2P.Windows.ShellSession,
  FF2P.Presentation.ExternalPrograms,
  FF2P.Windows.ExternalPrograms;

procedure RunWindowsSmoke;
procedure RunExternalLaunchProbe;

implementation

uses
  System.Diagnostics,
  Winapi.CommCtrl,
  Winapi.Messages,
  Winapi.ShellAPI,
  FF2P.Windows.ShellContextMenu,
  FF2P.Windows.FileDrag;

const
  LaunchProbeName = 'launch probe ' + #$042F + '.txt';
  LaunchMarkerSuffix = '.launched';

procedure RunExternalLaunchProbe;
var
  FileName, Root, Pending: string;
begin
  FileName := ParamStr(1);
  Root := ExtractFileDir(FileName);
  if (ParamCount <> 1) or (ExtractFileName(FileName) <> LaunchProbeName) or
    not SameText(ExtractFileDir(Root), ExcludeTrailingPathDelimiter(TPath.GetTempPath)) or
    not ExtractFileName(Root).StartsWith('FF2P-Shell-') or not TFile.Exists(FileName) then
    raise EArgumentException.Create('Invalid external launch probe input');

  Pending := FileName + LaunchMarkerSuffix + '.pending';
  TFile.WriteAllLines(Pending, [FileName, GetCurrentDir], TEncoding.UTF8);
  TFile.Move(Pending, FileName + LaunchMarkerSuffix);
end;

type
  TSearchJobFixture = record
    Cancellation: IOperationCancellation;
    Complete: TSearchCompletion;
    Progress: ISearchProgress;
  end;

  TRecordedSearchProgress = class(TInterfacedObject, ISearchProgress)
  public
    SeenPath, MatchedPath: string;
    Matches: Integer;
    procedure Visit(const APath: string);
    procedure Match(const AEntry: TFileEntry);
  end;

  TDeferredSearchJobs = class(TInterfacedObject, ISearchJobs)
  public
    Jobs: TArray<TSearchJobFixture>;
    procedure Submit(const AQuery: TFileSearchRequest; const ACancellation: IOperationCancellation;
      const ACompleted: TSearchCompletion);
  end;

  TSearchViewFixture = class(TInterfacedObject, ISearchView)
  public
    Started, Finished, Updates, MatchCount: Integer;
    LatestPath: string;
    VisitThread, MatchThread: Cardinal;
    Status: TOperationStatus;
    procedure SearchStarted;
    procedure SearchVisiting(const APath: string);
    procedure SearchMatched(const AEntry: TFileEntry);
    procedure SearchFinished(const AOutcome: TOperationOutcome; const AEntries: TArray<TFileEntry>);
  end;

  TThreadedSearchFixture = class(TInterfacedObject,
    IOperation<TFileSearchRequest, TArray<TFileEntry>>)
  public
    WorkerThread: Cardinal;
    function Execute(const ARequest: TFileSearchRequest; const AContext: TOperationContext;
      out AResults: TArray<TFileEntry>): TOperationOutcome;
  end;

  TCancelled = class(TInterfacedObject, IOperationCancellation)
    function IsCancellationRequested: Boolean;
  end;

  TProgressRecorder = class(TInterfacedObject, IOperationProgress, IOperationItemProgress,
    IOperationFileProgress)
  public
    Received: Boolean;
    Processed, Total, SuccessCount, SkippedCount, FailedCount, FilesReported: Integer;
    LastFile: string;
    FileNames: TArray<string>;
    procedure ReportItems(AProcessed, ATotal, ASucceeded, ASkipped, AFailed: Integer);
    procedure Report(ACompleted, ATotal: Int64);
    procedure ReportFile(const AName: string; ACompleted, ATotal: Int64);
  end;

procedure TRecordedSearchProgress.Visit(const APath: string);
begin
  SeenPath := APath;
end;

procedure TRecordedSearchProgress.Match(const AEntry: TFileEntry);
begin
  if SameText(SeenPath, AEntry.Location.Path) then
    MatchedPath := AEntry.Location.Path;
  Inc(Matches);
end;

procedure TDeferredSearchJobs.Submit(const AQuery: TFileSearchRequest;
  const ACancellation: IOperationCancellation; const ACompleted: TSearchCompletion);
var
  Index: Integer;
begin
  Index := Length(Jobs);
  SetLength(Jobs, Index + 1);
  Jobs[Index].Cancellation := ACancellation;
  Jobs[Index].Complete := ACompleted;
  Jobs[Index].Progress := AQuery.Progress;
end;

procedure TSearchViewFixture.SearchStarted;
begin
  Inc(Started);
end;

procedure TSearchViewFixture.SearchVisiting(const APath: string);
begin
  Inc(Updates);
  LatestPath := APath;
  VisitThread := GetCurrentThreadId;
end;

procedure TSearchViewFixture.SearchMatched(const AEntry: TFileEntry);
begin
  Inc(MatchCount);
  MatchThread := GetCurrentThreadId;
end;

procedure TSearchViewFixture.SearchFinished(const AOutcome: TOperationOutcome;
  const AEntries: TArray<TFileEntry>);
begin
  Inc(Finished);
  Status := AOutcome.Status;
end;

procedure TProgressRecorder.Report(ACompleted, ATotal: Int64);
begin
  Received := (ACompleted >= 0) and (ATotal >= ACompleted);
end;

procedure TProgressRecorder.ReportItems(AProcessed, ATotal, ASucceeded, ASkipped, AFailed: Integer);
begin
  Processed := AProcessed;
  Total := ATotal;
  SuccessCount := ASucceeded;
  SkippedCount := ASkipped;
  FailedCount := AFailed;
end;

procedure TProgressRecorder.ReportFile(const AName: string; ACompleted, ATotal: Int64);
begin
  Inc(FilesReported);
  LastFile := AName;
  FileNames := FileNames + [AName];
end;

function TCancelled.IsCancellationRequested: Boolean;
begin
  Result := True;
end;

procedure Check(ACondition: Boolean; const AScenario: string);
begin
  if not ACondition then
    raise Exception.Create('FAIL: ' + AScenario);
  Writeln('PASS: ', AScenario);
end;

procedure CheckStatus(const AOutcome: TOperationOutcome; AExpected: TOperationStatus;
  const AScenario: string);
begin
  if AOutcome.Status <> AExpected then
    raise Exception.CreateFmt('FAIL: %s, status %d: %s',
      [AScenario, Ord(AOutcome.Status), AOutcome.MessageText]);
end;

function UnicodeName: string;
begin
  Result := 'report-' + #$042F + #$03BB + '.txt';
end;

procedure CheckExtendedPathsAndLargeDirectory(const ATempRoot: string);
const
  LargeFileCount = 2000;
  DeepData: array[0..4] of AnsiChar = ('1', '2', '3', '4', '5');
var
  Reader: IDirectoryReader;
  Context: TOperationContext;
  Entries: TArray<TFileEntry>;
  Dirs: TArray<string>;
  Current, DeepFile, LargeDir, FileName: string;
  Level, Index: Integer;
  Handle: THandle;
  Written: DWORD;
  Outcome: TOperationOutcome;
  Measured: Int64;
  Measure: IOperation<TFileLocation, Int64>;
  OneByte: AnsiChar;
  FoundFirst, FoundLast: Boolean;
  Entry: TFileEntry;
  Watch: TStopwatch;
begin
  Context := Default(TOperationContext);
  Reader := TWindowsDirectoryReader.Create;
  Check((ToExtendedPath('C:\work\file.txt') = '\\?\C:\work\file.txt') and
    (ToExtendedPath('\\server\share\file.txt') = '\\?\UNC\server\share\file.txt') and
    (ToExtendedPath('\\?\C:\work\file.txt') = '\\?\C:\work\file.txt'),
    'extended Windows path prefixes cover drive, UNC and already extended paths');

  Current := TPath.Combine(ATempRoot, 'long');
  SetLength(Dirs, 1);
  Dirs[0] := Current;
  try
    TDirectory.CreateDirectory(Current);
    for Level := 1 to 5 do
    begin
      Current := TPath.Combine(Current,
        Format('long-segment-%.2d-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx', [Level]));
      if not CreateDirectoryW(PWideChar(ToExtendedPath(Current)), nil) then
        RaiseLastOSError;
      Dirs := Dirs + [Current];
    end;
    DeepFile := TPath.Combine(Current, 'deep-file.txt');
    Handle := CreateFileW(PWideChar(ToExtendedPath(DeepFile)), GENERIC_WRITE, 0, nil,
      CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, 0);
    if Handle = INVALID_HANDLE_VALUE then
      RaiseLastOSError;
    try
      Written := 0;
      Check(WriteFile(Handle, DeepData[0], 5, Written, nil) and (Written = 5) and
        (Length(DeepFile) > MAX_PATH),
        'fixture exceeds MAX_PATH and is written through the extended path');
    finally
      CloseHandle(Handle);
    end;

    CheckStatus(Reader.List(LocalLocation(IncludeTrailingPathDelimiter(Current) + 'missing'),
      Context, Entries), osFailed, 'missing folder under a long path');
    CheckStatus(Reader.List(LocalLocation(Current), Context, Entries), osSucceeded,
      'long path deepest directory listing');
    Check((Length(Entries) = 1) and (Entries[0].Name = 'deep-file.txt') and
      (Entries[0].SizeBytes = 5) and not Entries[0].IsDirectory and
      (Entries[0].Location.Path = DeepFile),
      'long path entry keeps name, size and plain location path');
    CheckStatus(Reader.List(LocalLocation(Dirs[High(Dirs) - 1]), Context, Entries), osSucceeded,
      'long path intermediate directory listing');
    Check((Length(Entries) = 1) and Entries[0].IsDirectory and
      (Entries[0].Location.Path = Dirs[High(Dirs)]),
      'long path nested folder is listed as a directory');

    Measure := TMeasureFolder.Create(Reader);
    Outcome := Measure.Execute(LocalLocation(Dirs[0]), Context, Measured);
    Check((Outcome.Status = osSucceeded) and (Measured = 5),
      'folder size measurement walks a long path tree');

    LargeDir := TPath.Combine(ATempRoot, 'large');
    TDirectory.CreateDirectory(LargeDir);
    for Index := 0 to LargeFileCount - 1 do
    begin
      FileName := TPath.Combine(LargeDir, Format('file-%.4d.dat', [Index]));
      Handle := CreateFileW(PWideChar(FileName), GENERIC_WRITE, 0, nil, CREATE_ALWAYS,
        FILE_ATTRIBUTE_NORMAL, 0);
      if Handle = INVALID_HANDLE_VALUE then
        RaiseLastOSError;
      try
        OneByte := 'x';
        Written := 0;
        WriteFile(Handle, OneByte, 1, Written, nil);
      finally
        CloseHandle(Handle);
      end;
    end;
    Watch := TStopwatch.StartNew;
    Outcome := Reader.List(LocalLocation(LargeDir), Context, Entries);
    Watch.Stop;
    FoundFirst := False;
    FoundLast := False;
    for Entry in Entries do
      if Entry.Name = 'file-0000.dat' then
        FoundFirst := True
      else if Entry.Name = 'file-1999.dat' then
        FoundLast := (Entry.SizeBytes = 1) and not Entry.IsDirectory;
    Check((Outcome.Status = osSucceeded) and (Length(Entries) = LargeFileCount) and
      FoundFirst and FoundLast and (Watch.ElapsedMilliseconds < 10000),
      'large directory listing returns all ' + IntToStr(LargeFileCount) + ' entries');
  finally
    if DeepFile <> '' then
      DeleteFileW(PWideChar(ToExtendedPath(DeepFile)));
    for Level := High(Dirs) downto 0 do
      RemoveDirectoryW(PWideChar(ToExtendedPath(Dirs[Level])));
  end;
end;

procedure CheckDirectoryAndVolumes(const ATempRoot: string);
var
  Reader: IDirectoryReader;
  VolumeReader: IVolumeReader;
  Entries: TArray<TFileEntry>;
  Volumes: TArray<TVolumeInfo>;
  Context: TOperationContext;
  Path: string;
  Navigate: IOperation<TFileLocation, TDirectoryContents>;
  Contents: TDirectoryContents;
  Index: Integer;
  DriveType: DWORD;
  KindsValid: Boolean;
begin
  Context := Default(TOperationContext);
  Reader := TWindowsDirectoryReader.Create;
  Path := TPath.Combine(ATempRoot, 'listing');
  TDirectory.CreateDirectory(Path);

  CheckStatus(Reader.List(LocalLocation(Path), Context, Entries), osSucceeded, 'empty directory');
  Check(Length(Entries) = 0, 'empty directory lists zero entries');

  TFile.WriteAllText(TPath.Combine(Path, UnicodeName), '123', TEncoding.ASCII);
  Navigate := TOpenLocation.Create(Reader);
  CheckStatus(Navigate.Execute(LocalLocation(Path), Context, Contents), osSucceeded, 'Unicode listing');
  Entries := Contents.Entries;
  Check((Contents.Location.Path = Path) and (Length(Entries) = 1) and
    (Entries[0].Name = UnicodeName) and (Entries[0].SizeBytes = 3) and
    not Entries[0].IsDirectory and (Entries[0].ModifiedAt > 0), 'Unicode metadata through navigation command');

  CheckStatus(Reader.List(LocalLocation(Path + '-missing'), Context, Entries),
    osFailed, 'missing folder');
  Check(Length(Entries) = 0, 'missing folder returns no stale entries');

  VolumeReader := TWindowsVolumeReader.Create;
  CheckStatus(VolumeReader.ListVolumes(Volumes), osSucceeded, 'drive list');
  Check((Length(Volumes) > 0) and (Volumes[0].Root.ProviderId = LocalProviderId) and
    (Volumes[0].Root.Path <> '') and (Volumes[0].Kind = vkFixed),
    'Windows logical drive enumeration');
  KindsValid := True;
  for Index := 0 to High(Volumes) do
  begin
    DriveType := GetDriveTypeW(PWideChar(Volumes[Index].Root.Path));
    case DriveType of
      DRIVE_FIXED:
        KindsValid := KindsValid and (Volumes[Index].Kind in [vkFixed, vkFlash]);
      DRIVE_REMOVABLE:
        KindsValid := KindsValid and (Volumes[Index].Kind in [vkFloppy, vkFlash]);
      DRIVE_REMOTE:
        KindsValid := KindsValid and (Volumes[Index].Kind = vkNetwork);
      DRIVE_CDROM:
        KindsValid := KindsValid and (Volumes[Index].Kind = vkOptical);
      DRIVE_RAMDISK:
        KindsValid := KindsValid and (Volumes[Index].Kind = vkFixed);
    else
      KindsValid := False;
    end;
  end;
  Check(KindsValid and (VolumeKindForRoot('C:\') = vkFixed) and
    (VolumeKindForRoot('1:\') = vkUnknown),
    'logical drive kinds match Windows drive types and fixed roots map to HDD');
end;

procedure CheckShellOperations(const ATempRoot: string);
var
  Settings: TShellSettings;
  Context: TOperationContext;
  Operations: TShellFileOperations;
  Copier: IFileCopy;
  Mover: IFileMove;
  Renamer: IFileRename;
  Creator: IDirectoryCreate;
  Deleter: IFileDelete;
  Opener: IFileOpen;
  SourceFolder, TargetFolder, MoveFolder: string;
  Source, Target, Moved, Renamed, Collision, Locked, RecyclePath, First: string;
  Request: TCopyRequest;
  Outcome: TOperationOutcome;
  Stream: TFileStream;
  CopyCommand: IOperation<TFileCommandContext, TNoOutput>;
  Progress: TProgressRecorder;
  NoOutput: TNoOutput;
begin
  Settings := Default(TShellSettings);
  Settings.MutationRoot := ATempRoot;
  Context := Default(TOperationContext);
  Operations := TShellFileOperations.Create(Settings);
  Copier := Operations;
  Mover := Operations;
  Renamer := Operations;
  Creator := Operations;
  Deleter := Operations;
  Opener := TShellFileOpener.Create(Settings);

  SourceFolder := TPath.Combine(ATempRoot, 'source');
  TargetFolder := TPath.Combine(ATempRoot, 'target');
  MoveFolder := TPath.Combine(ATempRoot, 'moved');
  TDirectory.CreateDirectory(SourceFolder);
  TDirectory.CreateDirectory(TargetFolder);
  CheckStatus(Creator.CreateDirectory(LocalLocation(ATempRoot), 'moved', Context),
    osSucceeded, 'shell create folder');
  Check(TDirectory.Exists(MoveFolder), 'shell created directory');

  Source := TPath.Combine(SourceFolder, UnicodeName);
  Target := TPath.Combine(TargetFolder, UnicodeName);
  TFile.WriteAllText(Source, 'source', TEncoding.ASCII);
  Request.Sources := [LocalLocation(Source)];
  Request.Destination := LocalLocation(TargetFolder);
  CopyCommand := TCopyFiles.Create(Copier);
  Progress := TProgressRecorder.Create;
  Context.Progress := Progress;
  Context.ItemProgress := Progress;
  Outcome := CopyCommand.Execute(TFileCommandContext.Capture(LocalLocation(SourceFolder),
    Request.Destination, Request.Sources), Context, NoOutput);
  CheckStatus(Outcome, osSucceeded, 'shell copy command');
  Check(Progress.Received, 'shell reports progress through the core interface');
  Check((Progress.Processed = 1) and (Progress.Total = 1) and (Progress.SuccessCount = 1),
    'copy reports completed top-level files');
  Context.ItemProgress := nil;
  Context.Progress := nil;
  Check(TFile.Exists(Source) and TFile.Exists(Target) and
    (TFile.ReadAllText(Target, TEncoding.ASCII) = 'source'), 'shell copied Unicode file');

  TFile.WriteAllText(Target, 'keep', TEncoding.ASCII);
  CheckStatus(Copier.Copy(Request, Context), osSucceeded, 'shell copy collision');
  Check((TFile.ReadAllText(Target, TEncoding.ASCII) = 'keep') and
    (Length(TDirectory.GetFiles(TargetFolder)) = 2), 'headless collision preserves original');

  Moved := TPath.Combine(MoveFolder, UnicodeName);
  CheckStatus(Mover.Move([LocalLocation(Source)], LocalLocation(MoveFolder), Context),
    osSucceeded, 'shell move');
  Check(not TFile.Exists(Source) and TFile.Exists(Moved), 'shell moved item');
  Renamed := TPath.Combine(MoveFolder, 'renamed.txt');
  CheckStatus(Renamer.Rename(LocalLocation(Moved), 'renamed.txt', Context),
    osSucceeded, 'shell rename');
  Check(not TFile.Exists(Moved) and TFile.Exists(Renamed), 'shell renamed item');

  Collision := TPath.Combine(MoveFolder, 'exists.txt');
  TFile.WriteAllText(Collision, 'keep', TEncoding.ASCII);
  CheckStatus(Renamer.Rename(LocalLocation(Renamed), 'exists.txt', Context),
    osFailed, 'shell rename collision');
  Check(TFile.Exists(Renamed) and (TFile.ReadAllText(Collision, TEncoding.ASCII) = 'keep'),
    'rename conflict leaves both files intact');

  Context.Cancellation := TCancelled.Create;
  Outcome := Deleter.Delete([LocalLocation(Renamed)], ddPermanent, Context);
  Context.Cancellation := nil;
  CheckStatus(Outcome, osCancelled, 'pre-cancelled deletion');
  Check(TFile.Exists(Renamed), 'pre-cancelled deletion preserves item');

  CheckStatus(Deleter.Delete([LocalLocation(Renamed)], ddPermanent, Context),
    osSucceeded, 'explicit permanent deletion');
  Check(not TFile.Exists(Renamed), 'shell permanently deleted test item');

  RecyclePath := TPath.Combine(MoveFolder, 'ff2p-recycle-probe.txt');
  TFile.WriteAllText(RecyclePath, 'ff2p smoke', TEncoding.ASCII);
  CheckStatus(Deleter.Delete([LocalLocation(RecyclePath)], ddRecycle, Context),
    osSucceeded, 'shell recycle');
  Check(not TFile.Exists(RecyclePath), 'shell accepted recycle request and removed source');

  Locked := TPath.Combine(SourceFolder, 'locked.txt');
  TFile.WriteAllText(Locked, 'locked', TEncoding.ASCII);
  Stream := TFileStream.Create(Locked, fmOpenReadWrite or fmShareExclusive);
  try
    Request.Sources := [LocalLocation(Locked)];
    CheckStatus(Copier.Copy(Request, Context), osFailed, 'locked source');
    Check(not TFile.Exists(TPath.Combine(TargetFolder, 'locked.txt')), 'locked source was not copied');

    First := TPath.Combine(SourceFolder, 'a-first.txt');
    TFile.WriteAllText(First, 'first', TEncoding.ASCII);
    Request.Sources := [LocalLocation(First), LocalLocation(Locked)];
    CheckStatus(Copier.Copy(Request, Context), osPartial, 'partially successful batch');
    Check(TFile.Exists(TPath.Combine(TargetFolder, 'a-first.txt')) and
      not TFile.Exists(TPath.Combine(TargetFolder, 'locked.txt')), 'real shell batch reports partial success');
  finally
    Stream.Free;
  end;

  Outcome := Opener.Open(LocalLocation(TPath.Combine(ATempRoot, 'missing.no-association')), Context);
  Check((Outcome.Status = osFailed) and (Outcome.MessageText <> ''),
    'shell open returns failure for missing file');
end;

procedure CheckTransferOptions(const ARoot: string);
var
  Source, Target, Leaf, Other, Copied: string;
  Settings: TShellSettings;
  Context: TOperationContext;
  Request: TCopyRequest;
  Engine: TCopyFileEx;
  Copier: IFileCopy;
  Mover: IFileMove;
begin
  Source := TPath.Combine(ARoot, 'filter-source');
  Target := TPath.Combine(ARoot, 'filter-target');
  Leaf := TPath.Combine(Source, 'sub\test.txt');
  Other := TPath.Combine(Source, 'sub\keep.bin');
  Copied := TPath.Combine(Target, 'filter-source\sub\test.txt');
  TDirectory.CreateDirectory(ExtractFileDir(Leaf));
  TDirectory.CreateDirectory(Target);
  TFile.WriteAllText(Leaf, '123456789', TEncoding.ASCII);
  TFile.WriteAllText(Other, 'keep', TEncoding.ASCII);
  Settings := Default(TShellSettings);
  Settings.MutationRoot := ARoot;
  Engine := TCopyFileEx.Create(Settings);
  Copier := TFileCopyRouter.Create(nil, Engine);
  Mover := Engine;
  Request := Default(TCopyRequest);
  Request.Sources := [LocalLocation(Source)];
  Request.Destination := LocalLocation(Target);
  Context := Default(TOperationContext);
  Context.Transfer.FileMask := '*.txt; *.md';
  Context.Transfer.VerifyCrc := True;
  Context.Transfer.CopyNtfsPermissions := True;
  CheckStatus(Copier.Copy(Request, Context), osSucceeded, 'F5 masks CRC and NTFS');
  Check((StreamCrc32(Copied, Context) = $CBF43926) and TFile.Exists(Leaf) and
    not TFile.Exists(TPath.Combine(Target, 'filter-source\sub\keep.bin')),
    'CRC32 reference vector and nested transfer mask');
  TDirectory.Delete(TPath.Combine(Target, 'filter-source'), True);
  CheckStatus(Mover.Move(Request.Sources, Request.Destination, Context), osSucceeded,
    'F6 masked transfer');
  Check(TFile.Exists(Other) and not TFile.Exists(Leaf) and
    (TFile.ReadAllText(Copied, TEncoding.ASCII) = '123456789'),
    'F6 retains the excluded sibling');
end;

procedure CheckBackgroundDirectoryCopy(const ATempRoot: string);
var
  Settings: TShellSettings;
  Context: TOperationContext;
  Operations: TCopyFileEx;
  Copier: IFileCopy;
  Progress: TProgressRecorder;
  SourceRoot, TargetRoot, Folder, Nested, EmptyDir, Single, Root, Deep, Empty,
  SingleTarget, RenamedRoot: string;
  Request: TCopyRequest;
  Outcome: TOperationOutcome;
  QueueFiles: TArray<TQueueFileSnapshot>;
  ReportedMatch, SelfMatch, Found: Boolean;
  ReportedPath: string;
  QueueFile: TQueueFileSnapshot;
begin
  Settings := Default(TShellSettings);
  Settings.UiMode := suInteractive;
  Settings.MutationRoot := ATempRoot;
  Operations := TCopyFileEx.Create(Settings);
  Copier := Operations;
  SourceRoot := TPath.Combine(ATempRoot, 'dir copy source');
  TargetRoot := TPath.Combine(ATempRoot, 'dir copy target');
  TDirectory.CreateDirectory(SourceRoot);
  TDirectory.CreateDirectory(TargetRoot);
  Folder := TPath.Combine(SourceRoot, 'Folder');
  Nested := TPath.Combine(Folder, 'sub');
  EmptyDir := TPath.Combine(Folder, 'empty');
  TDirectory.CreateDirectory(Nested);
  TDirectory.CreateDirectory(EmptyDir);
  TFile.WriteAllText(TPath.Combine(Folder, 'root.txt'), 'root', TEncoding.ASCII);
  TFile.WriteAllText(TPath.Combine(Nested, 'deep.txt'), 'deep', TEncoding.ASCII);
  Single := TPath.Combine(SourceRoot, 'single.txt');
  TFile.WriteAllText(Single, 'single', TEncoding.ASCII);

  Request := Default(TCopyRequest);
  Request.Sources := [LocalLocation(Folder), LocalLocation(Single)];
  Request.Destination := LocalLocation(TargetRoot);
  Progress := TProgressRecorder.Create;
  Context := Default(TOperationContext);
  Context.ItemProgress := Progress;
  Context.FileProgress := Progress;
  Context.ConflictPolicy := cpKeepBoth;
  Outcome := Copier.Copy(Request, Context);
  Root := TPath.Combine(TargetRoot, 'Folder');
  Deep := TPath.Combine(Root, 'sub\deep.txt');
  Empty := TPath.Combine(Root, 'empty');
  SingleTarget := TPath.Combine(TargetRoot, 'single.txt');
  CheckStatus(Outcome, osSucceeded, 'background copy copies a folder and a file from one selection');
  Check(TFile.Exists(TPath.Combine(Root, 'root.txt')) and TFile.Exists(Deep) and
    TDirectory.Exists(Empty) and TFile.Exists(SingleTarget) and
    (TFile.ReadAllText(Deep, TEncoding.ASCII) = 'deep'),
    'recursive folder copy preserves nested files and empty folders alongside selected files');
  Check((Progress.Processed = 2) and (Progress.Total = 2) and
    (Progress.SuccessCount = 2) and (Progress.FailedCount = 0) and
    (Progress.FilesReported >= 2),
    'folder counts as one top-level item and reports nested file progress');
  QueueFiles := QueueFolderFiles(SourceRoot);
  ReportedMatch := Length(Progress.FileNames) >= 3;
  for ReportedPath in Progress.FileNames do
  begin
    SelfMatch := False;
    for QueueFile in QueueFiles do
      if SameText(QueueFile.SourcePath, ReportedPath) then
      begin
        SelfMatch := True;
        Break;
      end;
    if not SelfMatch then
      ReportedMatch := False;
  end;
  for QueueFile in QueueFiles do
  begin
    Found := False;
    for ReportedPath in Progress.FileNames do
      if SameText(QueueFile.SourcePath, ReportedPath) then
      begin
        Found := True;
        Break;
      end;
    if not Found then
      ReportedMatch := False;
  end;
  Check(ReportedMatch,
    'real copy progress reports the same full paths as queue folder expansion');

  Outcome := Copier.Copy(Request, Context);
  RenamedRoot := TPath.Combine(TargetRoot, 'Folder (2)');
  CheckStatus(Outcome, osSucceeded, 'background folder conflict keeps both');
  Check(TDirectory.Exists(RenamedRoot) and
    TFile.Exists(TPath.Combine(RenamedRoot, 'sub\deep.txt')) and
    (TFile.ReadAllText(TPath.Combine(Root, 'root.txt'), TEncoding.ASCII) = 'root'),
    'keep both copies a colliding folder under a new name');

  Request.Sources := [LocalLocation(Folder)];
  Progress := TProgressRecorder.Create;
  Context.ItemProgress := Progress;
  Context.FileProgress := Progress;
  Context.ConflictPolicy := cpSkip;
  Outcome := Copier.Copy(Request, Context);
  Check((Outcome.Status = osPartial) and Outcome.MessageText.Contains('Skipped: 1') and
    (Progress.SkippedCount = 1) and not TDirectory.Exists(TPath.Combine(TargetRoot, 'Folder (3)')),
    'skip policy skips an existing folder without copying');
  Request := Default(TCopyRequest);
  Request.Sources := [LocalLocation(Folder)];
  Request.Destination := LocalLocation(Nested);
  Outcome := Copier.Copy(Request, Default(TOperationContext));
  Check((Outcome.Status = osFailed) and
    not TDirectory.Exists(TPath.Combine(Nested, 'Folder')),
    'copy into a descendant fails before creating the target directory');
  Writeln('Background Directory Copy Tests Found: 7; Passed: 7');
end;

procedure CheckBackgroundExcludedCopy(const ATempRoot: string);
var
  Settings: TShellSettings;
  Context: TOperationContext;
  Operations: TCopyFileEx;
  Copier: IFileCopy;
  Progress: TProgressRecorder;
  SourceFolder, TargetRoot, TargetFolder: string;
  CopyRequest: TCopyRequest;
  Outcome: TOperationOutcome;
  Exclusions: ICopyExclusions;
begin
  Settings := Default(TShellSettings);
  Settings.UiMode := suInteractive;
  Settings.MutationRoot := ATempRoot;
  Operations := TCopyFileEx.Create(Settings);
  Copier := Operations;
  SourceFolder := TPath.Combine(ATempRoot, 'excluded copy source');
  TargetRoot := TPath.Combine(ATempRoot, 'excluded copy target');
  TargetFolder := TPath.Combine(TargetRoot, 'excluded copy source');
  TDirectory.CreateDirectory(SourceFolder);
  TDirectory.CreateDirectory(TargetRoot);
  TFile.WriteAllText(TPath.Combine(SourceFolder, 'keep.txt'), 'keep', TEncoding.ASCII);
  TFile.WriteAllText(TPath.Combine(SourceFolder, 'drop.txt'), 'drop', TEncoding.ASCII);
  TFile.WriteAllText(TPath.Combine(SourceFolder, 'drop2.txt'), 'drop2', TEncoding.ASCII);
  CopyRequest := Default(TCopyRequest);
  CopyRequest.Sources := [LocalLocation(SourceFolder)];
  CopyRequest.Destination := LocalLocation(TargetRoot);
  CopyRequest.ExcludedPaths := [TPath.Combine(SourceFolder, 'drop.txt')];
  Exclusions := NewCopyExclusions;
  Exclusions.Exclude(TPath.Combine(SourceFolder, 'drop2.txt'));
  CopyRequest.Exclusions := Exclusions;
  Progress := TProgressRecorder.Create;
  Context := Default(TOperationContext);
  Context.ItemProgress := Progress;
  Context.FileProgress := Progress;
  Context.ConflictPolicy := cpKeepBoth;
  Outcome := Copier.Copy(CopyRequest, Context);
  CheckStatus(Outcome, osSucceeded,
    'a folder copy with files excluded in the queue succeeds');
  Check(TFile.Exists(TPath.Combine(TargetFolder, 'keep.txt')) and
    not TFile.Exists(TPath.Combine(TargetFolder, 'drop.txt')) and
    not TFile.Exists(TPath.Combine(TargetFolder, 'drop2.txt')),
    'the real copy operation skips both static and running shared queue exclusions');
  Writeln('Excluded Queue Copy Tests Found: 2; Passed: 2');
end;

procedure CheckBackgroundCollisions(const ATempRoot: string);
var
  Settings: TShellSettings;
  Context: TOperationContext;
  Operations: TShellFileOperations;
  Copier: IFileCopy;
  Mover: IFileMove;
  SourceRoot, CopyRoot, MoveRoot, Source: string;
  Request: TCopyRequest;

  function PreservesBoth(const AFolder: string): Boolean;
  var
    Files: TArray<string>;
    Target, Path, Alternate: string;
  begin
    Target := TPath.Combine(AFolder, 'report.txt');
    Files := TDirectory.GetFiles(AFolder);
    if (Length(Files) <> 2) or not TFile.Exists(Target) then
      Exit(False);
    Alternate := '';
    for Path in Files do
      if not SameText(Path, Target) then
        Alternate := Path;
    Result := (Alternate <> '') and SameText(ExtractFileExt(Alternate), '.txt') and
      (TFile.ReadAllText(Target, TEncoding.ASCII) = 'original') and
      (TFile.ReadAllText(Alternate, TEncoding.ASCII) = 'incoming');
  end;

begin
  Settings := Default(TShellSettings);
  Settings.UiMode := suInteractive;
  Settings.MutationRoot := ATempRoot;
  Operations := TShellFileOperations.Create(Settings);
  Copier := Operations;
  Mover := Operations;
  Context := Default(TOperationContext);
  Context.Unattended := True;
  SourceRoot := TPath.Combine(ATempRoot, 'background source');
  CopyRoot := TPath.Combine(ATempRoot, 'background copy');
  MoveRoot := TPath.Combine(ATempRoot, 'background move');
  TDirectory.CreateDirectory(SourceRoot);
  TDirectory.CreateDirectory(CopyRoot);
  TDirectory.CreateDirectory(MoveRoot);
  Source := TPath.Combine(SourceRoot, 'report.txt');
  TFile.WriteAllText(Source, 'incoming', TEncoding.ASCII);
  TFile.WriteAllText(TPath.Combine(CopyRoot, 'report.txt'), 'original', TEncoding.ASCII);
  TFile.WriteAllText(TPath.Combine(MoveRoot, 'report.txt'), 'original', TEncoding.ASCII);

  Request.Sources := [LocalLocation(Source)];
  Request.Destination := LocalLocation(CopyRoot);
  CheckStatus(Copier.Copy(Request, Context), osSucceeded, 'background copy resolves a name collision');
  Check(TFile.Exists(Source) and PreservesBoth(CopyRoot),
    'background copy preserves the source, the existing target and the renamed copy');
  CheckStatus(Mover.Move(Request.Sources, LocalLocation(MoveRoot), Context),
    osSucceeded, 'background move resolves a name collision');
  Check(not TFile.Exists(Source) and PreservesBoth(MoveRoot),
    'background move preserves the existing target and removes the source after the renamed move');
  Writeln('Background Collision Tests Found: 4; Passed: 4');
end;

procedure CheckExplicitTransferNames(const ATempRoot: string);
var
  Settings: TShellSettings;
  Context: TOperationContext;
  ShellOps: TShellFileOperations;
  FileOps: TCopyFileEx;
  SourceRoot, TargetRoot, MoveRoot: string;
  Source, Moved, CopyTarget, BackgroundTarget: string;
  Request: TCopyRequest;
begin
  Settings := Default(TShellSettings);
  Settings.UiMode := suInteractive;
  Settings.MutationRoot := ATempRoot;
  ShellOps := TShellFileOperations.Create(Settings);
  FileOps := TCopyFileEx.Create(Settings);
  SourceRoot := TPath.Combine(ATempRoot, 'explicit name source');
  TargetRoot := TPath.Combine(ATempRoot, 'explicit name target');
  MoveRoot := TPath.Combine(ATempRoot, 'explicit name move');
  TDirectory.CreateDirectory(SourceRoot);
  TDirectory.CreateDirectory(TargetRoot);
  TDirectory.CreateDirectory(MoveRoot);
  Context := Default(TOperationContext);
  Context.ConflictPolicy := cpKeepBoth;
  Request := Default(TCopyRequest);

  Source := TPath.Combine(SourceRoot, 'alpha.txt');
  TFile.WriteAllText(Source, 'alpha', TEncoding.ASCII);
  Request.Sources := [LocalLocation(Source)];
  Request.Destination := LocalLocation(TargetRoot);
  CopyTarget := TPath.Combine(TargetRoot, 'beta.txt');
  Context.ItemNames := ['beta.txt'];
  CheckStatus(ShellOps.Copy(Request, Context), osSucceeded,
    'shell copy applies an explicit target name');
  Check(TFile.Exists(CopyTarget) and
    (TFile.ReadAllText(CopyTarget, TEncoding.ASCII) = 'alpha'),
    'shell copy writes the chosen name with the source contents');
  Check(not TFile.Exists(TPath.Combine(TargetRoot, 'alpha.txt')),
    'shell copy does not create the original name beside the renamed copy');

  Source := TPath.Combine(SourceRoot, 'gamma.txt');
  TFile.WriteAllText(Source, 'gamma', TEncoding.ASCII);
  Context.ItemNames := ['delta.txt'];
  Moved := TPath.Combine(MoveRoot, 'delta.txt');
  CheckStatus(ShellOps.Move([LocalLocation(Source)], LocalLocation(MoveRoot), Context),
    osSucceeded, 'shell move applies an explicit target name');
  Check(not TFile.Exists(Source) and TFile.Exists(Moved) and
    (TFile.ReadAllText(Moved, TEncoding.ASCII) = 'gamma'),
    'shell move renames and removes the source');

  Source := TPath.Combine(SourceRoot, 'epsilon.txt');
  TFile.WriteAllText(Source, 'epsilon', TEncoding.ASCII);
  Request.Sources := [LocalLocation(Source)];
  BackgroundTarget := TPath.Combine(TargetRoot, 'zeta.txt');
  Context.ItemNames := ['zeta.txt'];
  CheckStatus(FileOps.Copy(Request, Context), osSucceeded,
    'background copy applies an explicit target name');
  Check(TFile.Exists(BackgroundTarget) and
    (TFile.ReadAllText(BackgroundTarget, TEncoding.ASCII) = 'epsilon') and
    not TFile.Exists(TPath.Combine(TargetRoot, 'epsilon.txt')),
    'background copy writes the chosen name and skips the original one');
  Writeln('Explicit Transfer Name Tests Found: 5; Passed: 5');
end;

type
  TFakeCopier = class(TInterfacedObject, IFileCopy)
  public
    Calls: Integer;
    function Copy(const ARequest: TCopyRequest;
      const AContext: TOperationContext): TOperationOutcome;
  end;

function TFakeCopier.Copy(const ARequest: TCopyRequest;
  const AContext: TOperationContext): TOperationOutcome;
begin
  Inc(Calls);
  Result := TOperationOutcome.Create(osSucceeded);
end;

procedure CheckCopyRouter;
var
  Foreground, Background: TFakeCopier;
  Router: IFileCopy;
  Request: TCopyRequest;
  Context: TOperationContext;
begin
  Foreground := TFakeCopier.Create;
  Background := TFakeCopier.Create;
  Router := TFileCopyRouter.Create(Foreground, Background);
  Request := Default(TCopyRequest);
  Context := Default(TOperationContext);
  Router.Copy(Request, Context);
  Check((Foreground.Calls = 1) and (Background.Calls = 0),
    'foreground copy uses the interactive Windows shell copier');
  Context.SuppressProgressUi := True;
  Router.Copy(Request, Context);
  Check((Foreground.Calls = 1) and (Background.Calls = 1),
    'queued copy suppresses the Windows dialog and uses the background copier');
  Context.SuppressProgressUi := False;
  Context.Unattended := True;
  Router.Copy(Request, Context);
  Check((Foreground.Calls = 1) and (Background.Calls = 2),
    'unattended copy uses the background copier');
  Router := nil;
  Writeln('File Copy Router Tests Found: 3; Passed: 3');
end;

procedure CheckFileCopyConflictPolicies(const ATempRoot: string);
var
  Settings: TShellSettings;
  Operations: TCopyFileEx;
  Copier: IFileCopy;
  Context: TOperationContext;
  Progress: TProgressRecorder;
  SourceRoot, TargetRoot, Source, Target, Alternate, Third: string;
  Request: TCopyRequest;
  Outcome: TOperationOutcome;
begin
  Settings := Default(TShellSettings);
  Settings.UiMode := suInteractive;
  Settings.MutationRoot := ATempRoot;
  Operations := TCopyFileEx.Create(Settings);
  Copier := Operations;
  SourceRoot := TPath.Combine(ATempRoot, 'policy copy source');
  TargetRoot := TPath.Combine(ATempRoot, 'policy copy target');
  TDirectory.CreateDirectory(SourceRoot);
  TDirectory.CreateDirectory(TargetRoot);
  Source := TPath.Combine(SourceRoot, 'report.txt');
  Target := TPath.Combine(TargetRoot, 'report.txt');
  Alternate := TPath.Combine(TargetRoot, 'report (2).txt');
  Third := TPath.Combine(TargetRoot, 'report (3).txt');
  TFile.WriteAllText(Source, 'incoming', TEncoding.ASCII);
  TFile.WriteAllText(Target, 'original', TEncoding.ASCII);
  Request := Default(TCopyRequest);
  Request.Sources := [LocalLocation(Source)];
  Request.Destination := LocalLocation(TargetRoot);

  Context := Default(TOperationContext);
  CheckStatus(Copier.Copy(Request, Context), osSucceeded, 'copy conflict keep both succeeds');
  Check((TFile.ReadAllText(Target, TEncoding.ASCII) = 'original') and
    TFile.Exists(Alternate) and (TFile.ReadAllText(Alternate, TEncoding.ASCII) = 'incoming') and
    TFile.Exists(Source), 'copy conflict keep both preserves both files and the source');
  CheckStatus(Copier.Copy(Request, Context), osSucceeded, 'copy conflict takes a new free name');
  Check(TFile.Exists(Third) and (TFile.ReadAllText(Third, TEncoding.ASCII) = 'incoming'),
    'repeated copy conflict skips taken renamed names');
  TFile.WriteAllText(Source, 'replacement', TEncoding.ASCII);

  Context.ConflictPolicy := cpReplace;
  CheckStatus(Copier.Copy(Request, Context), osSucceeded, 'copy conflict replace policy succeeds');
  Check((TFile.ReadAllText(Target, TEncoding.ASCII) = 'replacement') and TFile.Exists(Source),
    'replace policy overwrites the destination and keeps the copied source');
  TFile.WriteAllText(Source, 'blocked', TEncoding.ASCII);
  TFile.WriteAllText(Target, 'kept', TEncoding.ASCII);
  Context.ConflictPolicy := cpSkip;
  Progress := TProgressRecorder.Create;
  Context.ItemProgress := Progress;
  Outcome := Copier.Copy(Request, Context);
  CheckStatus(Outcome, osPartial, 'copy conflict skip returns a partial summary');
  Check(Outcome.MessageText.Contains('Skipped: 1') and
    (TFile.ReadAllText(Target, TEncoding.ASCII) = 'kept') and
    (TFile.ReadAllText(Source, TEncoding.ASCII) = 'blocked') and
    (Progress.SkippedCount = 1) and (Progress.Total = 1),
    'skip policy leaves both files and reports skipped items separately');
  Context.ItemProgress := nil;

  TFile.WriteAllText(Source, 'old source', TEncoding.ASCII);
  TFile.SetLastWriteTime(Source, Now - 2);
  TFile.SetLastWriteTime(Target, Now - 1);
  Context.ConflictPolicy := cpReplaceOlder;
  Outcome := Copier.Copy(Request, Context);
  CheckStatus(Outcome, osPartial, 'replace older skips an older source');
  Check((TFile.ReadAllText(Target, TEncoding.ASCII) = 'kept') and TFile.Exists(Source),
    'older source is preserved after skipping replacement');
  TFile.WriteAllText(Source, 'new source', TEncoding.ASCII);
  TFile.SetLastWriteTime(Source, Now);
  CheckStatus(Copier.Copy(Request, Context), osSucceeded, 'replace older copies a newer source');
  Check(TFile.ReadAllText(Target, TEncoding.ASCII) = 'new source',
    'newer source replaces the older destination');

  TFile.WriteAllText(Source, 'item override', TEncoding.ASCII);
  TFile.WriteAllText(Target, 'job limit', TEncoding.ASCII);
  Context.ConflictPolicy := cpSkip;
  Context.ItemPolicies := [cpReplace];
  CheckStatus(Copier.Copy(Request, Context), osSucceeded, 'item conflict policy overrides job policy');
  Check(TFile.ReadAllText(Target, TEncoding.ASCII) = 'item override',
    'item conflict policy replaces while job policy would skip');
  Context.ItemPolicies := nil;

  Source := TPath.Combine(SourceRoot, 'mix.txt');
  Target := TPath.Combine(TargetRoot, 'mix.txt');
  TFile.WriteAllText(Source, 'file content', TEncoding.ASCII);
  TDirectory.CreateDirectory(Target);
  Request.Sources := [LocalLocation(Source)];
  Context.ConflictPolicy := cpReplace;
  Outcome := Copier.Copy(Request, Context);
  CheckStatus(Outcome, osPartial, 'replace policy refuses a file over a folder');
  Check(TDirectory.Exists(Target) and TFile.Exists(Source),
    'file and folder stay intact when copy replace is refused');
  Context.ConflictPolicy := cpKeepBoth;
  CheckStatus(Copier.Copy(Request, Context), osSucceeded, 'keep both copies beside a colliding folder');
  Check(TFile.Exists(TPath.Combine(TargetRoot, 'mix (2).txt')),
    'file colliding with a folder is copied under a renamed name');
  Writeln('File Copy Conflict Tests Found: 18; Passed: 18');
end;

procedure CheckShellConflictPolicies(const ATempRoot: string);
var
  Settings: TShellSettings;
  Operations: TShellFileOperations;
  Mover: IFileMove;
  Copier: IFileCopy;
  Context: TOperationContext;
  SourceRoot, TargetRoot, Source, Target: string;
  Request: TCopyRequest;
  Outcome: TOperationOutcome;
begin
  Settings := Default(TShellSettings);
  Settings.UiMode := suInteractive;
  Settings.MutationRoot := ATempRoot;
  Operations := TShellFileOperations.Create(Settings);
  Mover := Operations;
  Copier := Operations;
  SourceRoot := TPath.Combine(ATempRoot, 'policy shell source');
  TargetRoot := TPath.Combine(ATempRoot, 'policy shell target');
  TDirectory.CreateDirectory(SourceRoot);
  TDirectory.CreateDirectory(TargetRoot);
  Source := TPath.Combine(SourceRoot, 'move.txt');
  Target := TPath.Combine(TargetRoot, 'move.txt');
  TFile.WriteAllText(Source, 'incoming', TEncoding.ASCII);
  TFile.WriteAllText(Target, 'original', TEncoding.ASCII);
  Context := Default(TOperationContext);
  Context.Unattended := True;
  Context.ConflictPolicy := cpSkip;
  Outcome := Mover.Move([LocalLocation(Source)], LocalLocation(TargetRoot), Context);
  CheckStatus(Outcome, osPartial, 'background move skip returns a partial summary');
  Check(Outcome.MessageText.Contains('Skipped: 1') and TFile.Exists(Source) and
    (TFile.ReadAllText(Target, TEncoding.ASCII) = 'original'),
    'background move skip keeps the source and the existing target');
  Context.ConflictPolicy := cpReplace;
  CheckStatus(Mover.Move([LocalLocation(Source)], LocalLocation(TargetRoot), Context),
    osSucceeded, 'background move replace policy succeeds');
  Check(not TFile.Exists(Source) and (TFile.ReadAllText(Target, TEncoding.ASCII) = 'incoming'),
    'background move replace overwrites the target and removes the source');

  TFile.WriteAllText(Source, 'older', TEncoding.ASCII);
  TFile.SetLastWriteTime(Source, Now - 2);
  TFile.SetLastWriteTime(Target, Now - 1);
  Context.ConflictPolicy := cpReplaceOlder;
  Outcome := Mover.Move([LocalLocation(Source)], LocalLocation(TargetRoot), Context);
  CheckStatus(Outcome, osPartial, 'background move replace older skips an older source');
  Check(TFile.Exists(Source) and (TFile.ReadAllText(Target, TEncoding.ASCII) = 'incoming'),
    'skipped move keeps the source and the existing target');
  TFile.WriteAllText(Source, 'newer', TEncoding.ASCII);
  TFile.SetLastWriteTime(Source, Now);
  CheckStatus(Mover.Move([LocalLocation(Source)], LocalLocation(TargetRoot), Context),
    osSucceeded, 'background move replace older moves a newer source');
  Check(not TFile.Exists(Source) and (TFile.ReadAllText(Target, TEncoding.ASCII) = 'newer'),
    'newer source replaces the older target on move');

  TFile.WriteAllText(Source, 'copy incoming', TEncoding.ASCII);
  TFile.WriteAllText(Target, 'copy original', TEncoding.ASCII);
  Request := Default(TCopyRequest);
  Request.Sources := [LocalLocation(Source)];
  Request.Destination := LocalLocation(TargetRoot);
  Context.ConflictPolicy := cpReplace;
  CheckStatus(Copier.Copy(Request, Context), osSucceeded, 'background shell copy replace succeeds');
  Check(TFile.Exists(Source) and (TFile.ReadAllText(Target, TEncoding.ASCII) = 'copy incoming'),
    'shell copy replace overwrites the target and keeps the source');
  Context.ConflictPolicy := cpKeepBoth;
  CheckStatus(Copier.Copy(Request, Context), osSucceeded, 'background shell copy keep both succeeds');
  Check(TFile.Exists(TPath.Combine(TargetRoot, 'move (2).txt')),
    'shell copy keep both writes a renamed copy');

  Source := TPath.Combine(SourceRoot, 'blocked.txt');
  Target := TPath.Combine(TargetRoot, 'blocked.txt');
  TFile.WriteAllText(Source, 'file', TEncoding.ASCII);
  TDirectory.CreateDirectory(Target);
  Context := Default(TOperationContext);
  Context.Unattended := True;
  Context.ConflictPolicy := cpReplace;
  Outcome := Mover.Move([LocalLocation(Source)], LocalLocation(TargetRoot), Context);
  CheckStatus(Outcome, osPartial, 'move replace refuses a file over a folder');
  Check(TFile.Exists(Source) and TDirectory.Exists(Target),
    'file and folder stay intact when move replace is refused');

  TFile.Delete(Source);
  Source := TPath.Combine(SourceRoot, 'foreground.txt');
  Target := TPath.Combine(TargetRoot, 'foreground.txt');
  TFile.WriteAllText(Source, 'foreground incoming', TEncoding.ASCII);
  TFile.WriteAllText(Target, 'foreground original', TEncoding.ASCII);
  Context := Default(TOperationContext);
  Context.SuppressProgressUi := True;
  Context.ConflictPolicy := cpKeepBoth;
  Context.ItemPolicies := [cpReplace];
  CheckStatus(Mover.Move([LocalLocation(Source)], LocalLocation(TargetRoot), Context),
    osSucceeded, 'foreground item policy move succeeds without a prompt');
  Check(not TFile.Exists(Source) and
    (TFile.ReadAllText(Target, TEncoding.ASCII) = 'foreground incoming'),
    'foreground item policy replaces the target during an interactive move');
  Writeln('Shell Conflict Policy Tests Found: 16; Passed: 16');
end;

procedure CheckGroupFileCommands(const ATempRoot: string);
var
  Settings: TShellSettings;
  Context: TOperationContext;
  Operations: TShellFileOperations;
  MoveCommand, DeleteCommand: IOperation<TFileCommandContext, TNoOutput>;
  Output: TNoOutput;
  Source, Destination, SourceA, SourceB, TargetA, TargetB: string;
  Progress: TProgressRecorder;
begin
  Settings := Default(TShellSettings);
  Settings.MutationRoot := ATempRoot;
  Context := Default(TOperationContext);
  Operations := TShellFileOperations.Create(Settings);
  MoveCommand := TMoveFiles.Create(Operations);
  DeleteCommand := TDeleteFiles.Create(Operations);
  Source := TPath.Combine(ATempRoot, 'group-source');
  Destination := TPath.Combine(ATempRoot, 'group-destination');
  TDirectory.CreateDirectory(Source);
  TDirectory.CreateDirectory(Destination);
  SourceA := TPath.Combine(Source, 'a.txt');
  SourceB := TPath.Combine(Source, 'b.txt');
  TargetA := TPath.Combine(Destination, 'a.txt');
  TargetB := TPath.Combine(Destination, 'b.txt');
  TFile.WriteAllText(SourceA, 'a', TEncoding.ASCII);
  TFile.WriteAllText(SourceB, 'b', TEncoding.ASCII);
  Progress := TProgressRecorder.Create;
  Context.ItemProgress := Progress;
  CheckStatus(MoveCommand.Execute(TFileCommandContext.Capture(LocalLocation(Source),
    LocalLocation(Destination), [LocalLocation(SourceA), LocalLocation(SourceB)]), Context, Output),
    osSucceeded, 'group move command');
  Check(not TFile.Exists(SourceA) and not TFile.Exists(SourceB) and
    TFile.Exists(TargetA) and TFile.Exists(TargetB) and
    (Progress.Processed = 2) and (Progress.Total = 2) and (Progress.SuccessCount = 2),
    'group move transfers both files and reports both completions');
  CheckStatus(DeleteCommand.Execute(TFileCommandContext.Capture(LocalLocation(Destination),
    Default(TFileLocation), [LocalLocation(TargetA), LocalLocation(TargetB)]), Context, Output),
    osSucceeded, 'group recycle command');
  Check(not TFile.Exists(TargetA) and not TFile.Exists(TargetB) and
    (Progress.Processed = 2) and (Progress.Total = 2) and (Progress.SuccessCount = 2),
    'group delete recycles both files and reports both completions');
end;

procedure CheckMutationScope(const ASmokeRoot: string);
var
  Settings: TShellSettings;
  Operations: TShellFileOperations;
  Deleter: IFileDelete;
  Mover: IFileMove;
  Source, Sibling: string;
  Outcome: TOperationOutcome;
begin
  Settings := Default(TShellSettings);
  Settings.MutationRoot := ASmokeRoot;
  Operations := TShellFileOperations.Create(Settings);
  Deleter := Operations;
  Mover := Operations;
  Outcome := Deleter.Delete([LocalLocation(ASmokeRoot)], ddPermanent, Default(TOperationContext));
  Check((Outcome.Status = osFailed) and TDirectory.Exists(ASmokeRoot),
    'test operations cannot remove the smoke root itself');

  Sibling := CreateSmokeRoot('guard-probe');
  try
    Source := TPath.Combine(ASmokeRoot, 'boundary.txt');
    TFile.WriteAllText(Source, 'isolated fixture', TEncoding.ASCII);
    Outcome := Mover.Move([LocalLocation(Source)],
      LocalLocation(TPath.Combine(ASmokeRoot, '..\' + ExtractFileName(Sibling))), Default(TOperationContext));
    Check((Outcome.Status = osFailed) and TFile.Exists(Source) and
      not TFile.Exists(TPath.Combine(Sibling, ExtractFileName(Source))),
      'test operations refuse a destination outside the smoke root after normalization');
    Outcome := Deleter.Delete([LocalLocation(TPath.Combine(Sibling, 'outside.txt'))],
      ddPermanent, Default(TOperationContext));
    Check((Outcome.Status = osFailed) and Outcome.MessageText.Contains('outside the test workspace'),
      'test operations reject deletion for a path outside the smoke root');
  finally
    RemoveSmokeRoot(Sibling);
  end;
end;

procedure CheckFileSearch(const ASmokeRoot: string);
var
  Query: TFileSearchRequest;
  Context: TOperationContext;
  Search: IOperation<TFileSearchRequest, TArray<TFileEntry>>;
  Found: TArray<TFileEntry>;
  Root, Nested, Deep, Expected: string;
  Filter: TSearchCriteriaInput;
  Criteria: TFileSearchCriteria;
  Progress: TRecordedSearchProgress;
begin
  Root := TPath.Combine(ASmokeRoot, 'search');
  Nested := TPath.Combine(Root, 'nested');
  TDirectory.CreateDirectory(Nested);
  Expected := TPath.Combine(Nested, 'match.txt');
  TFile.WriteAllText(Expected, 'Needle', TEncoding.UTF8);
  if not SetFileAttributesW(PWideChar(Expected), FILE_ATTRIBUTE_HIDDEN) then
    RaiseLastOSError;
  Deep := TPath.Combine(Nested, 'deeper');
  TDirectory.CreateDirectory(Deep);
  TFile.WriteAllText(TPath.Combine(Deep, 'match.txt'), 'Needle', TEncoding.UTF8);
  TFile.WriteAllText(TPath.Combine(Root, 'different.txt'), 'another line', TEncoding.UTF8);
  TFile.WriteAllText(TPath.Combine(Root, 'dup1.txt'), 'duplicate payload', TEncoding.UTF8);
  TFile.WriteAllText(TPath.Combine(Root, 'dup2.txt'), 'duplicate payload', TEncoding.UTF8);
  TFile.WriteAllText(TPath.Combine(Nested, 'masked.md'), 'Needle', TEncoding.UTF8);
  Search := TFileSearch.Create(TWindowsDirectoryReader.Create, TWindowsSearchText.Create);
  Query := Default(TFileSearchRequest);
  Query.Root := LocalLocation(Root);
  Query.NameMask := '*.txt';
  Query.Content := 'needle';
  Query.Recursive := True;
  Query.Criteria.MaxDepth := 1;
  Progress := TRecordedSearchProgress.Create;
  Query.Progress := Progress;
  Context := Default(TOperationContext);
  CheckStatus(Search.Execute(Query, Context, Found), osSucceeded, 'recursive content search');
  Check((Length(Found) = 1) and SameText(Found[0].Location.Path, Expected),
    'search combines name, content and recursion depth');
  Check((Progress.Matches = 1) and SameText(Progress.MatchedPath, Expected),
    'real content search reports the full file path before delivering its match');
  Query.Progress := nil;
  Query.Criteria.RequiredAttributes := [fatHidden];
  Query.Criteria.HasMaxBytes := True;
  Query.Criteria.MaxBytes := TFile.GetSize(Expected);
  Check((Search.Execute(Query, Context, Found).Status = osSucceeded) and (Length(Found) = 1),
    'search combines size and Windows attributes');
  Query.Criteria.MaxBytes := Query.Criteria.MaxBytes - 1;
  Check((Search.Execute(Query, Context, Found).Status = osSucceeded) and (Length(Found) = 0),
    'maximum size excludes a larger matching file');
  Query.Criteria.HasMaxBytes := False;
  Query.Criteria.ModifiedFrom := TFile.GetLastWriteTimeUtc(Expected) + 1;
  Check((Search.Execute(Query, Context, Found).Status = osSucceeded) and (Length(Found) = 0),
    'date cutoff excludes older matching files');
  Query.Criteria.ModifiedFrom := 0;
  Filter := Default(TSearchCriteriaInput);
  Filter.LastDay := '2026-02-29';
  Check(not TrySearchCriteria(Filter, Criteria), 'search rejects an invalid calendar date');
  Filter.LastDay := '2024-02-29';
  Filter.MinBytes := '0';
  Filter.Depth := '2';
  Check(TrySearchCriteria(Filter, Criteria) and (Criteria.MaxDepth = 2) and
    Criteria.HasMinBytes and (Criteria.ModifiedBefore > 0), 'valid criteria preserve a zero-byte limit');
  Filter := Default(TSearchCriteriaInput);
  Filter.DateMode := sdmNewer;
  Filter.DateValue := '2';
  Filter.DateUnit := sduDays;
  Check(TrySearchCriteria(Filter, Criteria) and (Criteria.ModifiedFrom > 0) and
    (Criteria.ModifiedBefore = 0), 'relative newer date criteria map to a modification cutoff');
  Filter := Default(TSearchCriteriaInput);
  Filter.DateMode := sdmOlder;
  Filter.DateValue := '3';
  Filter.DateUnit := sduDays;
  Check(TrySearchCriteria(Filter, Criteria) and (Criteria.ModifiedBefore > 0) and
    (Criteria.ModifiedFrom = 0), 'relative older date criteria map to a modification cutoff');
  Filter := Default(TSearchCriteriaInput);
  Filter.SizeOperator := ssoLess;
  Filter.SizeValue := '10';
  Filter.SizeUnit := ssuBytes;
  Check(TrySearchCriteria(Filter, Criteria) and Criteria.HasMaxBytes and
    (Criteria.MaxBytes = 9), 'size operator less maps to an exclusive maximum');
  Filter := Default(TSearchCriteriaInput);
  Filter.SizeOperator := ssoGreater;
  Filter.SizeValue := '1';
  Filter.SizeUnit := ssuKb;
  Check(TrySearchCriteria(Filter, Criteria) and Criteria.HasMinBytes and
    (Criteria.MinBytes = 1025), 'size operator greater maps from the selected unit');
  Query.MatchCase := True;
  CheckStatus(Search.Execute(Query, Context, Found), osSucceeded, 'case sensitive search');
  Check(Length(Found) = 0, 'search honors case sensitivity');
  Query.Criteria := Default(TFileSearchCriteria);
  Query.Criteria.MaxDepth := 1;
  Query.NameMask := '*.txt';
  Query.MatchCase := False;
  Query.Content := 'Needle';
  Query.ContentOptions := Default(TContentSearchOptions);
  Query.ContentOptions.Encodings := [steUtf8];
  CheckStatus(Search.Execute(Query, Context, Found), osSucceeded, 'content search with explicit UTF-8');
  Check((Length(Found) = 1) and SameText(Found[0].Location.Path, Expected),
    'content search accepts explicit UTF-8 encoding');
  Query.NameMask := '^match\.txt$';
  Query.NameRegex := True;
  CheckStatus(Search.Execute(Query, Context, Found), osSucceeded, 'regex file name search');
  Check((Length(Found) = 1) and SameText(Found[0].Location.Path, Expected),
    'regex file name search matches only the masked file');
  Query.NameMask := '*.txt';
  Query.NameRegex := False;
  Query.ContentOptions.WholeWords := True;
  Query.Content := 'Need';
  CheckStatus(Search.Execute(Query, Context, Found), osSucceeded, 'whole word search');
  Check(Length(Found) = 0, 'whole word search rejects a partial word');
  Query.Content := 'needle';
  CheckStatus(Search.Execute(Query, Context, Found), osSucceeded, 'whole word match');
  Check(Length(Found) = 1, 'whole word search accepts a complete word');
  Query.ContentOptions.WholeWords := False;
  Query.ContentOptions.UseRegex := True;
  Query.Content := 'N[aeiou]+dle';
  CheckStatus(Search.Execute(Query, Context, Found), osSucceeded, 'regex content search');
  Check(Length(Found) = 1, 'regex content search matches the file text');
  Query.ContentOptions.UseRegex := False;
  Query.ContentOptions.Hex := True;
  Query.Content := '4E6565646C65';
  CheckStatus(Search.Execute(Query, Context, Found), osSucceeded, 'hex content search');
  Check(Length(Found) = 1, 'hex content search matches the byte sequence');
  Query.ContentOptions.Hex := False;
  Query.ContentOptions.Exclude := True;
  Query.Content := 'Needle';
  Query.NameMask := 'different.txt';
  CheckStatus(Search.Execute(Query, Context, Found), osSucceeded, 'exclude content search');
  Check((Length(Found) = 1) and (ExtractFileName(Found[0].Location.Path) = 'different.txt'),
    'exclude content search keeps files without the text');
  Query.ContentOptions.Exclude := False;
  Query.NameMask := '*.txt';
  Query.Content := '';
  Query.ContentOptions := Default(TContentSearchOptions);
  Query.Recursive := False;
  Query.NameMask := 'dup*.txt';
  Query.DuplicateBySize := True;
  CheckStatus(Search.Execute(Query, Context, Found), osSucceeded, 'duplicate size search');
  Check(Length(Found) = 2, 'duplicate size search keeps files sharing a size');
  Query.DuplicateBySize := False;
  Query.DuplicateByName := False;
  Query.NameMask := '*.txt';
  Query.Recursive := True;
  Query.Criteria.MaxDepth := 1;
  Query.OnlySelected := True;
  Query.SelectedPaths := [Expected];
  CheckStatus(Search.Execute(Query, Context, Found), osSucceeded, 'selected-only search');
  Check((Length(Found) = 1) and SameText(Found[0].Location.Path, Expected),
    'selected-only search limits results to selected paths');
  Query.OnlySelected := False;
  Query.SelectedPaths := nil;
  Context.Cancellation := TCancelled.Create;
  Check((Search.Execute(Query, Context, Found).Status = osCancelled) and (Length(Found) = 0),
    'pre-cancelled search exits without opening files');
end;

procedure CheckSearchTemplates(const ARoot: string);
var
  FileName: string;
  Store: ISearchTemplateStore;
  Original, Loaded: TSearchTemplate;
  Names: TArray<string>;
begin
  FileName := TPath.Combine(ARoot, 'search-templates.ini');
  Store := TSearchTemplateIni.Create(FileName);
  Original := Default(TSearchTemplate);
  Original.Name := #$041F#$043E#$0438#$0441#$043A;
  Original.Path := ARoot;
  Original.Mask := '*.txt';
  Original.Content := 'needle';
  Original.Recursive := True;
  Original.MatchCase := True;
  Original.NameRegex := True;
  Original.ContentOptions.WholeWords := True;
  Original.ContentOptions.UseRegex := True;
  Original.ContentOptions.Hex := True;
  Original.ContentOptions.Exclude := True;
  Original.ContentOptions.OfficeXml := True;
  Original.ContentOptions.Encodings := [steAscii, steUtf16, steUtf8];
  Original.Criteria.DateMode := sdmOlder;
  Original.Criteria.DateValue := '4';
  Original.Criteria.DateUnit := sduWeeks;
  Original.Criteria.SizeOperator := ssoGreater;
  Original.Criteria.SizeValue := '2';
  Original.Criteria.SizeUnit := ssuMb;
  Original.Criteria.IncludeDirectories := True;
  Original.Criteria.DuplicateByName := True;
  Original.Criteria.DuplicateBySize := True;
  Original.Criteria.DuplicateByContent := True;
  Original.Criteria.MaxBytes := '0';
  Original.Criteria.LastDay := '2024-02-29';
  Original.Criteria.RequiredAttributes := [fatHidden, fatArchive];
  Store.Save(Original);
  Store := TSearchTemplateIni.Create(FileName);
  Names := Store.Names;
  Check((Length(Names) = 1) and (Names[0] = Original.Name) and
    Store.TryLoad(Original.Name, Loaded), 'named search template survives reopening the UTF-8 profile');
  Check((Loaded.Path = Original.Path) and (Loaded.Criteria.MaxBytes = '0') and
    (Loaded.Criteria.LastDay = '2024-02-29') and (Loaded.Criteria.RequiredAttributes =
      Original.Criteria.RequiredAttributes) and Loaded.Recursive and Loaded.MatchCase and
    (Loaded.Mask = '*.txt') and (Loaded.Content = 'needle'), 'search template preserves all active criteria');
  Check(Loaded.NameRegex and Loaded.ContentOptions.WholeWords and
    Loaded.ContentOptions.UseRegex and Loaded.ContentOptions.Hex and
    Loaded.ContentOptions.Exclude and Loaded.ContentOptions.OfficeXml and
    (Loaded.ContentOptions.Encodings = [steAscii, steUtf16, steUtf8]) and
    (Loaded.Criteria.DateMode = sdmOlder) and (Loaded.Criteria.DateValue = '4') and
    (Loaded.Criteria.DateUnit = sduWeeks) and
    (Loaded.Criteria.SizeOperator = ssoGreater) and (Loaded.Criteria.SizeValue = '2') and
    (Loaded.Criteria.SizeUnit = ssuMb) and Loaded.Criteria.IncludeDirectories and
    Loaded.Criteria.DuplicateByName and Loaded.Criteria.DuplicateBySize and
    Loaded.Criteria.DuplicateByContent, 'search template preserves extended options');
  Original.Mask := '*.md';
  Store.Save(Original);
  Check(Store.TryLoad(Original.Name, Loaded) and (Loaded.Mask = '*.md'),
    'saving the same named search updates its conditions');
  Store.Remove(Original.Name);
  Check(not Store.TryLoad(Original.Name, Loaded) and (Length(Store.Names) = 0),
    'removing a search template clears it from the profile');
  Store := TBundledSearchTemplateStore.Create(TSearchTemplateIni.Create(FileName));
  Check((Length(Store.Names) >= 13) and Store.TryLoad('VirtualBox', Loaded) and
    Loaded.Mask.Contains('*.vdi'), 'bundled search templates load alongside user templates');
end;

procedure CheckShellResultMapping;
var
  Context: TOperationContext;
  ProgressObject: TShellProgress;
  Progress: IFileOperationProgressSink;
  Outcome: TOperationOutcome;
  AccessDenied: HRESULT;
begin
  Context := Default(TOperationContext);
  ProgressObject := TShellProgress.Create(Context, True);
  Progress := ProgressObject;
  Progress.PostDeleteItem(0, nil, S_OK, nil);
  Outcome := ProgressObject.Outcome(S_OK, S_OK, True);
  Check(Outcome.Status = osPartial, 'unexpected permanent delete is not reported as recycled');

  ProgressObject := TShellProgress.Create(Context);
  Progress := ProgressObject;
  AccessDenied := HRESULT($80070005);
  Progress.PostCopyItem(0, nil, nil, nil, S_OK, nil);
  Progress.PostCopyItem(0, nil, nil, nil, AccessDenied, nil);
  Outcome := ProgressObject.Outcome(S_OK, S_OK, True);
  Check((Outcome.Status = osPartial) and (Outcome.MessageText <> ''),
    'shell callbacks report partial success and access denied');

  ProgressObject := TShellProgress.Create(Context);
  Progress := ProgressObject;
  Progress.PostCopyItem(0, nil, nil, nil, AccessDenied, nil);
  Outcome := ProgressObject.Outcome(S_OK, S_OK, True);
  Check((Outcome.Status = osFailed) and (Outcome.MessageText <> ''),
    'access denied is failure even if PerformOperations reports success');
end;

procedure CheckSearchCancellation;
var
  Jobs: TDeferredSearchJobs;
  View: TSearchViewFixture;
  JobsPort: ISearchJobs;
  ViewPort: ISearchView;
  Presenter: TSearchPresenter;
  Request: TFileSearchRequest;
  Entry: TFileEntry;
  Success: TOperationOutcome;
  Results: TArray<TFileEntry>;
begin
  Jobs := TDeferredSearchJobs.Create;
  JobsPort := Jobs;
  View := TSearchViewFixture.Create;
  ViewPort := View;
  Request := Default(TFileSearchRequest);
  Entry := Default(TFileEntry);
  Entry.Name := 'match.txt';
  Success := TOperationOutcome.Create(osSucceeded);
  Presenter := TSearchPresenter.Create(ViewPort, JobsPort);
  try
    Presenter.Run(Request);
    Jobs.Jobs[0].Progress.Visit('C:\fixture\first.txt');
    Check((View.Updates = 1) and (View.LatestPath = 'C:\fixture\first.txt'),
      'each visited path reaches the view immediately');
    Jobs.Jobs[0].Progress.Visit('C:\fixture\match.txt');
    Jobs.Jobs[0].Progress.Match(Entry);
    Check((View.Updates = 2) and (View.Finished = 0) and (View.MatchCount = 1) and
      (View.LatestPath = 'C:\fixture\match.txt'), 'each match reaches the view before completion');
    Presenter.Cancel;
    Jobs.Jobs[0].Progress.Visit('C:\fixture\cancelled.txt');
    Jobs.Jobs[0].Progress.Match(Entry);
    Check((View.Updates = 2) and (View.MatchCount = 1), 'Stop suppresses subsequent paths and matches');
    Check(Jobs.Jobs[0].Cancellation.IsCancellationRequested, 'Stop signals the running search job');
    Jobs.Jobs[0].Complete(Success, [Entry, Entry]);
    Results := Presenter.Results;
    Check((View.Finished = 1) and (View.Status = osCancelled) and (Length(Results) = 1) and
      (Results[0].Name = Entry.Name), 'Stop retains the shown match without applying the late completion');

    Presenter.Run(Request);
    Presenter.Run(Request);
    Jobs.Jobs[1].Complete(Success, [Entry]);
    Check(Jobs.Jobs[1].Cancellation.IsCancellationRequested and (View.Finished = 1) and
      (Length(Presenter.Results) = 0), 'a superseded search cannot overwrite a new request');
    Jobs.Jobs[2].Complete(Success, [Entry]);
    Results := Presenter.Results;
    Check((View.Started = 3) and (View.Finished = 2) and (View.Status = osSucceeded) and
      (Length(Results) = 1) and (Results[0].Name = Entry.Name),
      'a fresh search publishes its match after cancellation');

    Presenter.Run(Request);
  finally
    Presenter.Free;
  end;
  Jobs.Jobs[3].Complete(Success, [Entry]);
  Check(Jobs.Jobs[3].Cancellation.IsCancellationRequested and (View.Finished = 2),
    'closing a pending search cancels it and suppresses late notification');
  Writeln('Search Cancellation and Progress Tests Found: 8; Passed: 8');
end;

function TThreadedSearchFixture.Execute(const ARequest: TFileSearchRequest;
  const AContext: TOperationContext; out AResults: TArray<TFileEntry>): TOperationOutcome;
var
  Entry: TFileEntry;
begin
  WorkerThread := GetCurrentThreadId;
  Entry := Default(TFileEntry);
  Entry.Location := LocalLocation('C:\fixture\match.txt');
  ARequest.Progress.Visit(Entry.Location.Path);
  ARequest.Progress.Match(Entry);
  AResults := [Entry];
  Result := TOperationOutcome.Create(osSucceeded);
end;

procedure CheckThreadedSearchDelivery;
var
  Operation: TThreadedSearchFixture;
  OperationPort: IOperation<TFileSearchRequest, TArray<TFileEntry>>;
  View: TSearchViewFixture;
  ViewPort: ISearchView;
  Presenter: TSearchPresenter;
  Watch: TStopwatch;
  MainThread: Cardinal;
begin
  MainThread := GetCurrentThreadId;
  View := TSearchViewFixture.Create;
  ViewPort := View;
  Operation := TThreadedSearchFixture.Create;
  OperationPort := Operation;
  Presenter := TSearchPresenter.Create(ViewPort, TThreadSearchJobs.Create(OperationPort));
  try
    Presenter.Run(Default(TFileSearchRequest));
    Watch := TStopwatch.StartNew;
    while (View.Finished = 0) and (Watch.ElapsedMilliseconds < 5000) do
      CheckSynchronize(10);
    Check((View.Finished = 1) and (View.Status = osSucceeded) and
      (Operation.WorkerThread <> MainThread) and (View.VisitThread = MainThread) and
      (View.MatchThread = MainThread) and (View.Updates = 1) and (View.MatchCount = 1),
      'the worker scans off the UI thread and hands each search event to the main thread');
  finally
    Presenter.Free;
  end;
  Writeln('Threaded Search Delivery Tests Found: 1; Passed: 1');
end;

procedure CheckSearchHistory(const ARoot: string);
var
  Store: ISearchHistoryStore;
  Inputs: TSearchHistoryValues;
  Settings: string;
  History: TArray<string>;
  Index: Integer;
begin
  Settings := TPath.Combine(ARoot, 'search-history.ini');
  Store := TSearchHistoryIni.Create(Settings);
  Inputs[shRoot] := 'C:\look here\' + StringOfChar('x', 150);
  Inputs[shText] := StringOfChar('t', 150) + sLineBreak + 'second line';
  for Index := 1 to 26 do
  begin
    Inputs[shMask] := Format('*.x%d', [Index]);
    Store.Remember(Inputs);
  end;
  History := Store.Values(shMask);
  Check((Length(History) = 25) and (History[0] = '*.x26') and (History[24] = '*.x2'),
    'search history defaults to 25 newest distinct values');
  History := Store.Values(shRoot);
  Check((Length(History) = 1) and (History[0] = Inputs[shRoot]),
    'the Look in history keeps the whole long path and deduplicates repetitions');
  History := Store.Values(shText);
  Check((Length(History) = 1) and (History[0] = Inputs[shText]),
    'the Find text history round-trips long multiline text');

  TFile.WriteAllText(Settings, '[History]' + sLineBreak + 'Limit=2', TEncoding.UTF8);
  Inputs[shMask] := '*.txt';
  Inputs[shText] := ' Match ';
  Store.Remember(Inputs);
  Inputs[shText] := ' match ';
  Store.Remember(Inputs);
  Inputs[shText] := ' Match ';
  Store.Remember(Inputs);
  Store := TSearchHistoryIni.Create(Settings);
  History := Store.Values(shText);
  Check((Length(History) = 2) and (History[0] = ' Match ') and (History[1] = ' match '),
    'configured limit survives reopening and text preserves case and spaces');

  TFile.WriteAllText(Settings, '[History]' + sLineBreak + 'Limit=0', TEncoding.UTF8);
  Store.Remember(Inputs);
  Check((Length(Store.Values(shMask)) = 0) and (Length(Store.Values(shRoot)) = 0) and
    (Length(Store.Values(shText)) = 0), 'setting history length to zero disables all three histories');
  Writeln('Search History Tests Found: 5; Passed: 5');
end;

procedure CheckCommandLineHistory(const ARoot: string);
var
  Store: ICommandLineHistory;
  Settings, LongCommand: string;
  Values: TArray<string>;
begin
  Settings := TPath.Combine(ARoot, 'command-line-history.ini');
  LongCommand := 'Write-Output ' + QuotedStr(StringOfChar('x', 150));
  TFile.WriteAllText(Settings, '[History]' + sLineBreak + 'Limit=2', TEncoding.UTF8);
  Store := TCommandLineHistoryIni.Create(Settings);
  Store.Remember('Get-Item A');
  Store.Remember('Get-Item a');
  Values := Store.Values;
  Check((Length(Values) = 2) and (Values[0] = 'Get-Item a') and (Values[1] = 'Get-Item A'),
    'command history preserves case-distinct commands');
  Store.Remember(LongCommand);
  Store.Remember('Get-Item a');
  Store := TCommandLineHistoryIni.Create(Settings);
  Values := Store.Values;
  Check((Length(Values) = 2) and (Values[0] = 'Get-Item a') and (Values[1] = LongCommand),
    'command history keeps the configured count and restores complete long commands');
  Writeln('Command Line History Tests Found: 2; Passed: 2');
end;

procedure CheckExternalProgramLaunch(const ARoot: string);
var
  Launcher: IExternalProgramLauncher;
  ProgramPath, ProgramDirectory, FileName, Marker: string;
  Outcome: TOperationOutcome;
  Watch: TStopwatch;
  Captured: TArray<string>;
begin
  ProgramPath := ParamStr(0);
  ProgramDirectory := ExtractFileDir(ProgramPath);
  Launcher := TWindowsExternalProgramLauncher.Create(ProgramDirectory);
  FileName := TPath.Combine(ARoot, LaunchProbeName);
  Marker := FileName + LaunchMarkerSuffix;
  TFile.WriteAllText(FileName, 'FF2P launch fixture', TEncoding.ASCII);
  Outcome := Launcher.Launch(ExtractFileName(ProgramPath), LocalLocation(FileName));
  CheckStatus(Outcome, osSucceeded, 'launch the probe using a relative executable path');

  Watch := TStopwatch.StartNew;
  while not TFile.Exists(Marker) and (Watch.ElapsedMilliseconds < 6000) do
    Sleep(15);
  Check(TFile.Exists(Marker), 'a real child process receives the selected file');
  Captured := TFile.ReadAllLines(Marker, TEncoding.UTF8);
  Check((Length(Captured) = 2) and (Captured[0] = FileName),
    'Windows preserves spaces and Cyrillic in the single file argument');
  Check(SameText(Captured[1], ProgramDirectory), 'the child starts in the executable directory');

  Outcome := Launcher.Launch(TPath.Combine(ARoot, 'missing viewer.exe'), LocalLocation(FileName));
  Check((Outcome.Status = osFailed) and Outcome.MessageText.Contains('External program not found'),
    'a missing viewer returns a visible diagnostic');
  Outcome := Launcher.Launch(ProgramPath, LocalLocation(TPath.Combine(ARoot, 'missing file.txt')));
  Check((Outcome.Status = osFailed) and Outcome.MessageText.Contains('File not found'),
    'a missing file is rejected before launching the editor');
  Writeln('External Launch Tests Found: 5; Passed: 5');
end;

type
  TMenuWindow = class
    procedure Handle(var AMessage: TMessage);
  end;

procedure TMenuWindow.Handle(var AMessage: TMessage);
begin
  AMessage.Result := 0;
end;

procedure CheckShellMenu(const ARoot: string);
var
  Menu: ISystemContextMenu;
  Settings: TShellSettings;
  FilePath: string;
  Calls: Integer;
begin
  FilePath := TPath.Combine(ARoot, 'menu item.txt');
  TFile.WriteAllText(FilePath, 'menu');
  Settings := Default(TShellSettings);
  Settings.UiMode := suInteractive;
  InitCommonControls;
  var Owner := TMenuWindow.Create;
  Settings.OwnerWindow := AllocateHWnd(Owner.Handle);
  try
    Calls := 0;
    Menu := TWindowsShellContextMenu.Create(Settings,
      function(AMenu: HMENU; AX, AY: Integer; AOwner: HWND): UINT
      begin
        Inc(Calls);
        if Calls = 1 then
          raise EExternalException.Create('External exception E06D7363');
        Result := 0;
      end);
    var Outcome := Menu.Show([LocalLocation(FilePath)], False, 0, 0);
    Check((Outcome.Status = osUnavailable) and (Calls = 1),
      'a shell popup exception returns control for the FF2P fallback menu');
    Outcome := Menu.Show([LocalLocation(FilePath)], False, 0, 0);
    Check((Outcome.Status = osCancelled) and (Calls = 2),
      'the next Windows item menu opens and cancels normally');
    Outcome := Menu.Show([LocalLocation(ARoot)], True, 0, 0);
    Check((Outcome.Status = osCancelled) and (Calls = 3),
      'the native folder background menu builds and cancels');
  finally
    Menu := nil;
    DeallocateHWnd(Settings.OwnerWindow);
    Owner.Free;
  end;
end;

procedure CheckExplorerDrop(const ARoot: string);
const
  ShellUiObject: TGUID = '{3981E225-F559-11D3-8E3A-00C04F6837D5}';
  DropId: TGUID = '{00000122-0000-0000-C000-000000000046}';
var
  FilePath, Folder, Target: string;
  Data: IDataObject;
  Receiver: IDropTarget;
  Item: IShellItem;
  Format: TFormatEtc;
  Effect: Longint;
  Point: TPoint;
begin
  FilePath := TPath.Combine(ARoot, 'drag ' + #$042F + '.txt');
  Folder := TPath.Combine(ARoot, 'drop receiver');
  Target := TPath.Combine(Folder, ExtractFileName(FilePath));
  TFile.WriteAllText(FilePath, 'OLE copy');
  TDirectory.CreateDirectory(Folder);
  Check(Succeeded(OleInitialize(nil)), 'the file drag thread initializes OLE');
  try
    Data := CreateWindowsFileDragData([FilePath], wdeCopy);
    Format := Default(TFormatEtc);
    Format.dwAspect := DVASPECT_CONTENT;
    Format.tymed := TYMED_HGLOBAL;
    Format.lindex := -1;
    Format.cfFormat := CF_HDROP;
    Check(Data.QueryGetData(Format) = S_OK, 'real paths support the Windows file drop format');
    Format.cfFormat := RegisterClipboardFormat('Shell IDList Array');
    Check(Data.QueryGetData(Format) = S_OK, 'Explorer can request native Shell item identifiers');
    Item := ShellItem(LocalLocation(Folder));
    Check(Succeeded(Item.BindToHandler(nil, ShellUiObject, DropId, Receiver)) and Assigned(Receiver),
      'a real Windows folder provides a drop target');
    Point := Default(TPoint);
    Effect := DROPEFFECT_COPY;
    Check((Receiver.DragEnter(Data, MK_LBUTTON, Point, Effect) = S_OK) and
      (Effect = DROPEFFECT_COPY), 'Explorer accepts the first drag as a copy');
    Check((Receiver.Drop(Data, 0, Point, Effect) = S_OK) and TFile.Exists(FilePath) and
      TFile.Exists(Target) and (TFile.ReadAllText(Target) = 'OLE copy'),
      'Explorer copies a Unicode file without removing the source');
  finally
    Receiver := nil;
    Item := nil;
    Data := nil;
    OleUninitialize;
  end;
end;

procedure CheckFileDragData;
var
  Paths: TArray<string>;
  Data: IDataObject;
  FormatEnum: IEnumFormatEtc;
  Formats: array[0..3] of TFormatEtc;
  Fetched: Longint;
  FormatEtc: TFormatEtc;
  Medium: TStgMedium;
  PreferredFormat: UINT;
  Drop: HDROP;
  Locked: Pointer;
  Count, Index, PathLength: Integer;
  Path: string;
  Effect: DWORD;
begin
  Paths := ['C:\work\first file.txt',
    'C:\work\' + #$0424 + #$0430 + #$0439 + #$043B + '.txt'];

  Data := CreateWindowsFileDragData(Paths, wdeCopy);
  Check(Assigned(Data), 'file drag source creates an OLE data object');

  FormatEtc.cfFormat := CF_HDROP;
  FormatEtc.ptd := nil;
  FormatEtc.dwAspect := DVASPECT_CONTENT;
  FormatEtc.lindex := -1;
  FormatEtc.Tymed := TYMED_HGLOBAL;
  Check(Data.QueryGetData(FormatEtc) = S_OK,
    'file drag data object advertises CF_HDROP as TYMED_HGLOBAL');

  FormatEtc.cfFormat := CF_UNICODETEXT;
  Check(Data.QueryGetData(FormatEtc) <> S_OK,
    'file drag data object does not advertise text instead of files');

  FormatEtc.cfFormat := CF_HDROP;
  FillChar(Medium, SizeOf(Medium), 0);
  Check((Data.GetData(FormatEtc, Medium) = S_OK) and
    (Medium.Tymed = TYMED_HGLOBAL), 'file drag data object returns an HGLOBAL drop list');
  Count := 0;
  Locked := GlobalLock(Medium.HGLOBAL);
  try
    if Locked <> nil then
    begin
      Drop := HDROP(Locked);
      Count := DragQueryFileW(Drop, $FFFFFFFF, nil, 0);
      for Index := 0 to Count - 1 do
      begin
        PathLength := DragQueryFileW(Drop, Index, nil, 0);
        SetLength(Path, PathLength);
        if PathLength > 0 then
          DragQueryFileW(Drop, Index, PWideChar(Path), PathLength + 1);
        Check(SameText(Path, Paths[Index]),
          'file drag drop list keeps path ' + IntToStr(Index) + ' intact');
      end;
    end;
  finally
    GlobalUnlock(Medium.HGLOBAL);
  end;
  Check(Count = Length(Paths), 'file drag drop list contains all dragged paths');
  ReleaseStgMedium(Medium);

  PreferredFormat := RegisterClipboardFormat('Preferred DropEffect');
  FormatEtc.cfFormat := Word(PreferredFormat);
  FillChar(Medium, SizeOf(Medium), 0);
  Effect := 0;
  if Data.GetData(FormatEtc, Medium) = S_OK then
  begin
    Locked := GlobalLock(Medium.HGLOBAL);
    if Locked <> nil then
    begin
      Effect := PDWORD(Locked)^;
      GlobalUnlock(Medium.HGLOBAL);
    end;
    ReleaseStgMedium(Medium);
  end;
  Check(Effect = DROPEFFECT_COPY,
    'file drag data object reports the preferred copy effect');

  Check((Data.EnumFormatEtc(DATADIR_GET, FormatEnum) = S_OK) and
    (FormatEnum.Next(2, Formats, @Fetched) = S_OK) and (Fetched = 2) and
    (Formats[0].cfFormat = CF_HDROP) and
    (Formats[1].cfFormat = Word(PreferredFormat)),
    'file drag data object enumerates CF_HDROP and the preferred drop effect');
end;

procedure RunWindowsSmoke;
var
  Root: string;
begin
  Root := CreateSmokeRoot('Shell');
  try
    CheckDirectoryAndVolumes(Root);
    CheckExtendedPathsAndLargeDirectory(Root);
    CheckShellOperations(Root);
    CheckCopyRouter;
    CheckTransferOptions(Root);
    CheckBackgroundDirectoryCopy(Root);
    CheckBackgroundExcludedCopy(Root);
    CheckBackgroundCollisions(Root);
    CheckExplicitTransferNames(Root);
    CheckFileCopyConflictPolicies(Root);
    CheckShellConflictPolicies(Root);
    CheckGroupFileCommands(Root);
    CheckMutationScope(Root);
    CheckFileSearch(Root);
    CheckSearchTemplates(Root);
    CheckShellResultMapping;
    Writeln('A2 Tests Found: 55; Passed: 55');
    CheckFileDragData;
    CheckExplorerDrop(Root);
    CheckShellMenu(Root);
    Writeln('Windows Context Menu Tests Found: 3; Passed: 3');
    Writeln('Windows File Drag Tests Found: 15; Passed: 15');
    CheckExternalProgramLaunch(Root);
    CheckSearchCancellation;
    CheckThreadedSearchDelivery;
    CheckSearchHistory(Root);
    CheckCommandLineHistory(Root);
  finally
    RemoveSmokeRoot(Root);
  end;
end;

end.
