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
  FF2P.Storage.SearchTemplates,
  FF2P.Windows.Paths,
  FF2P.Windows.FileSources,
  FF2P.Windows.ShellFiles,
  FF2P.Windows.ShellProgress,
  FF2P.Windows.ShellSession;

procedure RunWindowsSmoke;

implementation

type
  TCancelled = class(TInterfacedObject, IOperationCancellation)
    function IsCancellationRequested: Boolean;
  end;

  TProgressRecorder = class(TInterfacedObject, IOperationProgress, IOperationItemProgress)
  public
    Received: Boolean;
    Processed, Total, SuccessCount: Integer;
    procedure ReportItems(AProcessed, ATotal, ASucceeded, ASkipped, AFailed: Integer);
    procedure Report(ACompleted, ATotal: Int64);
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
    (Volumes[0].Root.Path <> ''), 'Windows logical drive enumeration');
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
  TFile.WriteAllText(TPath.Combine(Nested, 'masked.md'), 'Needle', TEncoding.UTF8);
  Search := TFileSearch.Create(TWindowsDirectoryReader.Create, TWindowsSearchText.Create);
  Query := Default(TFileSearchRequest);
  Query.Root := LocalLocation(Root);
  Query.NameMask := '*.txt';
  Query.Content := 'needle';
  Query.Recursive := True;
  Query.Criteria.MaxDepth := 1;
  Context := Default(TOperationContext);
  CheckStatus(Search.Execute(Query, Context, Found), osSucceeded, 'recursive content search');
  Check((Length(Found) = 1) and SameText(Found[0].Location.Path, Expected),
    'search combines name, content and recursion depth');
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
  Query.MatchCase := True;
  CheckStatus(Search.Execute(Query, Context, Found), osSucceeded, 'case sensitive search');
  Check(Length(Found) = 0, 'search honors case sensitivity');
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
  Original.Mask := '*.md';
  Store.Save(Original);
  Check(Store.TryLoad(Original.Name, Loaded) and (Loaded.Mask = '*.md'),
    'saving the same named search updates its conditions');
  Store.Remove(Original.Name);
  Check(not Store.TryLoad(Original.Name, Loaded) and (Length(Store.Names) = 0),
    'removing a search template clears it from the profile');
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

procedure RunWindowsSmoke;
var
  Root: string;
begin
  Root := CreateSmokeRoot('Shell');
  try
    CheckDirectoryAndVolumes(Root);
    CheckShellOperations(Root);
    CheckGroupFileCommands(Root);
    CheckMutationScope(Root);
    CheckFileSearch(Root);
    CheckSearchTemplates(Root);
    CheckShellResultMapping;
    Writeln('A2 Tests Found: 38; Passed: 38');
  finally
    RemoveSmokeRoot(Root);
  end;
end;

end.
