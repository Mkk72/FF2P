unit FF2P.Presentation.Copy;

interface

uses
  System.SysUtils,
  System.IOUtils,
  System.Diagnostics,
  System.Math,
  System.Generics.Collections,
  FF2P.Core.FileSelection,
  FF2P.Core.FilePorts,
  FF2P.Core.FileCommands,
  FF2P.Core.FileCommandContext,
  FF2P.Core.Operations,
  FF2P.Presentation.Cancellation,
  FF2P.Presentation.Skin,
  FF2P.Presentation.Workspace,
  FF2P.Presentation.Language,
  FF2P.Presentation.TransferConflicts,
  FF2P.Presentation.FileDrag,
  FF2P.Presentation.JobManager,
  FF2P.Presentation.MultiRename,
  FF2P.Presentation.Settings;

type
  TCopyPanelSnapshot = record
    Directory: TFileLocation;
    Selected: TArray<TFileLocation>;
    CursorEntry: TFileEntry;
    SelectedEntries: TArray<TFileEntry>;
  end;

  IWorkspaceCopyPanels = interface
    function Bindings: TArray<TSkinBinding>;
    function ActivePanelId: string;
    function FilePanelIds: TArray<string>;
    function TrySnapshot(const APanelId: string; out APanel: TCopyPanelSnapshot): Boolean;
    function TryResolveDestination(const APanelId, APath: string; out ALocation: TFileLocation): Boolean;
    procedure RefreshDestination(const APanelId: string; const ADestination: TFileLocation);
  end;

  IWorkspaceCopyView = interface
    procedure ShowCopyStatus(const AText: string);
  end;

  TTransferMode = (tmCancel, tmForeground, tmBackground, tmQueue);

  TFilePromptKind = (fpTransfer, fpDelete, fpName, fpAttributes);

  TFileConfirmation = record
    Kind: TFilePromptKind;
    PermanentDelete: Boolean;
    CommandId, Caption, InitialValue, ItemName, SourceDirectory: string;
    Files, Folders: Integer;
    KnownBytes: Int64;
    Attributes: TFileAttributes;
    AttributeChanges: TAttributeChanges;
    ModifiedAt: TDateTime;
  end;

  TFileDecision = record
    Mode: TTransferMode;
    Value: string;
    Attributes: TFileAttributes;
    AttributeChanges: TAttributeChanges;
    Recursive: Boolean;
    SetModified: Boolean;
    ModifiedAt: TDateTime;
    ConflictPolicy: TConflictPolicy;
    AskOnConflict: Boolean;
    TargetName: string;
    CopyNtfsPermissions: Boolean;
    VerifyCrc: Boolean;
    FileMask: string;
  end;

  IFileNamePrompt = interface
    function AskName(const ACaption, AInitial: string; out AName: string): Boolean;
  end;

  IFileCommandPrompt = interface
    function Confirm(const ARequest: TFileConfirmation): TFileDecision;
    function ConfirmWarning(const ACaptionKey, ACaptionDefault, AMessageKey,
      AMessageDefault: string): Boolean;
  end;

  TFileCommandSpec = record
    Id, Caption, Running: string;
    PromptKind: TFilePromptKind;
    NeedsTarget, NeedsSelection, CursorOnly, RefreshSource, Pausable, Direct,
      PermanentDelete: Boolean;
  end;

  TFileJob = record
    Id: Integer;
    Spec: TFileCommandSpec;
    SourceId, TargetId: string;
    Request: TFileCommandContext;
    SourceSizes: TArray<Int64>;
    SourceIsDirectories: TArray<Boolean>;
    SourceRowIds: TArray<Integer>;
    ExcludedPaths: TArray<string>;
    AskOnConflict: Boolean;
  end;

  TFileProgressSnapshot = record
    WorkCompleted, WorkTotal: Int64;
    CurrentWorkCompleted, CurrentWorkTotal: Int64;
    CurrentFile: string;
    Processed, Total, Succeeded, Skipped, Failed: Integer;
    CompletedFiles: Integer;
    CompletedFilePaths: TArray<string>;
  end;

  IFileJobProgress = interface
    function WorkSink: IOperationProgress;
    function ItemSink: IOperationItemProgress;
    function FileSink: IOperationFileProgress;
    function Snapshot: TFileProgressSnapshot;
  end;

  TFileProgressDisplay = record
    Text: string;
    Percent: Single;
    HasPercent, Running, Paused, Pausable: Boolean;
  end;

  IFileOperationProgressView = interface
    procedure ShowFileProgress(const AProgress: TFileProgressDisplay);
  end;

  TCopyCompletion = reference to procedure(const AOutcome: TOperationOutcome);

  ICopyJobs = interface
    procedure Submit(const ACommandId: string; const ARequest: TFileCommandContext;
      const ACancellation: IOperationCancellation; const ACompleted: TCopyCompletion;
      const AProgress: IFileJobProgress);
  end;

  TWorkspaceCopyPresenter = class
  private
    FView: IWorkspaceCopyView;
    FPanels: IWorkspaceCopyPanels;
    FJobs: ICopyJobs;
    FPrompt: IFileCommandPrompt;
    FConfirmations: TConfirmationSettings;
    FConflictPrompt: IFileConflictPrompt;
    FMetadata: IConflictMetadata;
    FLanguage: IUiLanguage;
    FRequest: IPausableCancellation;
    FLifetime: ICancellationSource;
    FProgress: IFileJobProgress;
    FProgressView: IFileOperationProgressView;
    FLastBatchStatus, FFirstBatchIssue: string;
    FBatchTotal: Integer;
    FBatchOutcomes: array[TOperationStatus] of Integer;
    FInlineRenameName: string;
    FOpenCreatedFile: TProc<string>;
    FQueue: TList<TFileJob>;
    FQueueFolderCache: TDictionary<string, TArray<TQueueFileSnapshot>>;
    FQueueFileRowIds: TDictionary<string, Integer>;
    FNextJobId, FNextRowId, FActiveJobId: Integer;
    FActiveJob: TFileJob;
    FBatchTransferredFiles: Integer;
    FBatchTransferredBytes: Int64;
    FBatchCompletedFiles: Integer;
    FBatchCompletedBytes: Int64;
    FProgressWatch: TStopwatch;
    FLastWork, FLastMs: Int64;
    FSpeed: Double;
    function BatchSummary: string;
    procedure PrepareJobSources(var AJob: TFileJob; const AEntries: TArray<TFileEntry>);
    function BuildQueueRows(const AJob: TFileJob; AIndex: Integer;
      AState: TFileJobState; AActive, ARemovable: Boolean): TArray<TQueueFileSnapshot>;
    function RowIdForQueueFile(const AJob: TFileJob; const APath: string): Integer;
    procedure JobFileStats(const AJob: TFileJob; out ACount: Integer; out ABytes: Int64);
    procedure Start(const AJob: TFileJob);
    function ResolveQueuedConflicts(var AJob: TFileJob): Boolean;
    procedure Complete(const AOutcome: TOperationOutcome; const AJob: TFileJob);
  public
    constructor Create(const AView: IWorkspaceCopyView; const APanels: IWorkspaceCopyPanels;
      const AJobs: ICopyJobs; const APrompt: IFileCommandPrompt;
      const AProgressView: IFileOperationProgressView = nil;
      const AConflictPrompt: IFileConflictPrompt = nil;
      const AMetadata: IConflictMetadata = nil;
      const ALanguage: IUiLanguage = nil;
      const AOpenCreatedFile: TProc<string> = nil);
    destructor Destroy; override;
    procedure SetLanguage(const ALanguage: IUiLanguage);
    function InvokeKey(const AKey: string): Boolean;
    procedure Invoke(const ABinding: TSkinBinding);
    procedure InvokeInlineRename(const APanelId, ANewName: string);
    procedure PollProgress;
    procedure CancelCurrent;
    procedure PauseCurrent;
    procedure ResumeCurrent;
    function Paused: Boolean;
    function ActivePausable: Boolean;
    function JobSnapshots: TArray<TFileJobSnapshot>;
    function QueueFiles: TArray<TQueueFileSnapshot>;
    function TransferTotals: TQueueTransferTotals;
    function PauseJob(AId: Integer): Boolean;
    function ResumeJob(AId: Integer): Boolean;
    function CancelJob(AId: Integer): Boolean;
    function MoveJob(AId: Integer; ADelta: Integer): Boolean;
    function RemoveQueuedFiles(const ARowIds: TArray<Integer>): Boolean;
    procedure DropFiles(const ARequest: TFileDragRequest;
      const ATargetPanelId: string; const ADestination: TFileLocation);
    property Confirmations: TConfirmationSettings read FConfirmations
      write FConfirmations;
  end;

  TWorkspaceQueueControl = class(TInterfacedObject, IQueuePanelControl)
  private
    FPresenter: TWorkspaceCopyPresenter;
  public
    constructor Create(APresenter: TWorkspaceCopyPresenter);
    function JobSnapshots: TArray<TFileJobSnapshot>;
    function QueueFiles: TArray<TQueueFileSnapshot>;
    function TransferTotals: TQueueTransferTotals;
    function PauseJob(AId: Integer): Boolean;
    function ResumeJob(AId: Integer): Boolean;
    function CancelJob(AId: Integer): Boolean;
    function RemoveQueuedFiles(const ARowIds: TArray<Integer>): Boolean;
  end;

function CreateQueueControl(APresenter: TWorkspaceCopyPresenter): IQueuePanelControl;

const
  FileCommandSpecs: array[0..10] of TFileCommandSpec = (
    (Id: CopyFilesCommandId; Caption: 'Copy'; Running: 'Copying...'; PromptKind: fpTransfer; NeedsTarget: True; NeedsSelection: True;
      CursorOnly: False; RefreshSource: False; Pausable: True; Direct: False; PermanentDelete: False),
    (Id: MoveFilesCommandId; Caption: 'Move'; Running: 'Moving...'; PromptKind: fpTransfer; NeedsTarget: True; NeedsSelection: True;
      CursorOnly: False; RefreshSource: True; Pausable: False; Direct: False; PermanentDelete: False),
    (Id: DeleteFilesCommandId; Caption: 'Delete'; Running: 'Deleting...'; PromptKind: fpDelete; NeedsTarget: False; NeedsSelection: True;
      CursorOnly: False; RefreshSource: True; Pausable: False; Direct: False; PermanentDelete: False),
    (Id: DeletePermanentCommandId; Caption: 'Delete permanently'; Running: 'Deleting permanently...'; PromptKind: fpDelete; NeedsTarget: False; NeedsSelection: True;
      CursorOnly: False; RefreshSource: True; Pausable: False; Direct: False; PermanentDelete: True),
    (Id: RenameFileCommandId; Caption: 'Rename'; Running: 'Renaming...'; PromptKind: fpName; NeedsTarget: False; NeedsSelection: True;
      CursorOnly: True; RefreshSource: True; Pausable: False; Direct: False; PermanentDelete: False),
    (Id: CreateDirectoryCommandId; Caption: 'Create folder'; Running: 'Creating a folder...'; PromptKind: fpName; NeedsTarget: False; NeedsSelection: False;
      CursorOnly: False; RefreshSource: True; Pausable: False; Direct: False; PermanentDelete: False),
    (Id: CreateTextFileCommandId; Caption: 'Create text file'; Running: 'Creating a text file...'; PromptKind: fpName; NeedsTarget: False; NeedsSelection: False;
      CursorOnly: False; RefreshSource: True; Pausable: False; Direct: False; PermanentDelete: False),
    (Id: CreateShortcutCommandId; Caption: 'Create shortcut'; Running: 'Creating a shortcut...'; PromptKind: fpTransfer; NeedsTarget: True; NeedsSelection: True;
      CursorOnly: False; RefreshSource: False; Pausable: False; Direct: False; PermanentDelete: False),
    (Id: ShowPropertiesCommandId; Caption: 'Properties'; Running: 'Opening properties...'; PromptKind: fpTransfer; NeedsTarget: False; NeedsSelection: True;
      CursorOnly: False; RefreshSource: False; Pausable: False; Direct: True; PermanentDelete: False),
    (Id: SetAttributesCommandId; Caption: 'Attributes'; Running: 'Updating attributes...'; PromptKind: fpAttributes; NeedsTarget: False; NeedsSelection: True;
      CursorOnly: False; RefreshSource: True; Pausable: False; Direct: False; PermanentDelete: False),
    (Id: CopySameCommandId; Caption: 'Copy here'; Running: 'Copying...'; PromptKind: fpName; NeedsTarget: False; NeedsSelection: True;
      CursorOnly: False; RefreshSource: False; Pausable: False; Direct: False; PermanentDelete: False));

implementation

function JobKnownBytes(const AJob: TFileJob): Int64; forward;

type
  TFileJobProgress = class(TInterfacedObject, IFileJobProgress,
    IOperationProgress, IOperationItemProgress, IOperationFileProgress)
  private
    FSnapshot: TFileProgressSnapshot;
    FFileMode: Boolean;
    FBaseCompleted, FBaseTotal: Int64;
    FCurrentCompleted, FCurrentTotal: Int64;
    FCurrentFile: string;
    FCompletedFiles: Integer;
    FCompletedFilePaths: TArray<string>;
  public
    function WorkSink: IOperationProgress;
    function ItemSink: IOperationItemProgress;
    function FileSink: IOperationFileProgress;
    function Snapshot: TFileProgressSnapshot;
    procedure Report(ACompleted, ATotal: Int64);
    procedure ReportItems(AProcessed, ATotal, ASucceeded, ASkipped, AFailed: Integer);
    procedure ReportFile(const AName: string; ACompleted, ATotal: Int64);
  end;

function TFileJobProgress.WorkSink: IOperationProgress;
begin
  Result := Self;
end;

function TFileJobProgress.ItemSink: IOperationItemProgress;
begin
  Result := Self;
end;

function TFileJobProgress.FileSink: IOperationFileProgress;
begin
  Result := Self;
end;

function TFileJobProgress.Snapshot: TFileProgressSnapshot;
begin
  TMonitor.Enter(Self);
  try
    Result := FSnapshot;
  finally
    TMonitor.Exit(Self);
  end;
end;

procedure TFileJobProgress.Report(ACompleted, ATotal: Int64);
begin
  TMonitor.Enter(Self);
  try
    if not FFileMode then
    begin
      FSnapshot.WorkCompleted := ACompleted;
      FSnapshot.WorkTotal := ATotal;
    end;
  finally
    TMonitor.Exit(Self);
  end;
end;

procedure TFileJobProgress.ReportItems(AProcessed, ATotal, ASucceeded, ASkipped, AFailed: Integer);
begin
  TMonitor.Enter(Self);
  try
    FSnapshot.Processed := AProcessed;
    FSnapshot.Total := ATotal;
    FSnapshot.Succeeded := ASucceeded;
    FSnapshot.Skipped := ASkipped;
    FSnapshot.Failed := AFailed;
  finally
    TMonitor.Exit(Self);
  end;
end;

procedure TFileJobProgress.ReportFile(const AName: string; ACompleted, ATotal: Int64);
begin
  TMonitor.Enter(Self);
  try
    FFileMode := True;
    if (FCurrentFile = '') or (not SameText(FCurrentFile, AName)) then
    begin
      if FCurrentFile <> '' then
      begin
        Inc(FBaseCompleted, FCurrentCompleted);
        Inc(FBaseTotal, FCurrentTotal);
        if (FCurrentTotal > 0) and (FCurrentCompleted >= FCurrentTotal) then
        begin
          Inc(FCompletedFiles);
          FCompletedFilePaths := FCompletedFilePaths + [FCurrentFile];
        end;
      end;
      FCurrentFile := AName;
    end;
    FCurrentCompleted := ACompleted;
    FCurrentTotal := ATotal;
    FSnapshot.CompletedFiles := FCompletedFiles;
    FSnapshot.CompletedFilePaths := FCompletedFilePaths;
    FSnapshot.CurrentFile := FCurrentFile;
    FSnapshot.CurrentWorkCompleted := FCurrentCompleted;
    FSnapshot.CurrentWorkTotal := FCurrentTotal;
    FSnapshot.WorkCompleted := FBaseCompleted + FCurrentCompleted;
    FSnapshot.WorkTotal := FBaseTotal + FCurrentTotal;
  finally
    TMonitor.Exit(Self);
  end;
end;

function TryFileCommand(const AId: string; out ASpec: TFileCommandSpec): Boolean;
var
  Spec: TFileCommandSpec;
begin
  for Spec in FileCommandSpecs do
    if SameText(Spec.Id, AId) then
    begin
      ASpec := Spec;
      Exit(True);
    end;
  ASpec := Default(TFileCommandSpec);
  Result := False;
end;

const
  OutcomeText: array[TOperationStatus] of string =
    (' complete', ' cancelled', ' partially completed', ' failed', ' unavailable');
  OutcomeKeys: array[TOperationStatus] of string =
    ('operation.status.complete', 'operation.status.cancelled',
     'operation.status.partial', 'operation.status.failed',
     'operation.status.unavailable');



constructor TWorkspaceCopyPresenter.Create(const AView: IWorkspaceCopyView;
  const APanels: IWorkspaceCopyPanels; const AJobs: ICopyJobs; const APrompt: IFileCommandPrompt;
  const AProgressView: IFileOperationProgressView; const AConflictPrompt: IFileConflictPrompt;
  const AMetadata: IConflictMetadata; const ALanguage: IUiLanguage;
  const AOpenCreatedFile: TProc<string>);
begin
  inherited Create;
  FView := AView;
  FPanels := APanels;
  FJobs := AJobs;
  FPrompt := APrompt;
  FConfirmations := DefaultConfirmationSettings;
  FConflictPrompt := AConflictPrompt;
  FMetadata := AMetadata;
  FLanguage := ALanguage;
  FOpenCreatedFile := AOpenCreatedFile;
  FProgressView := AProgressView;
  FLifetime := TCancellationSource.Create;
  FQueue := TList<TFileJob>.Create;
  FQueueFolderCache := TDictionary<string, TArray<TQueueFileSnapshot>>.Create;
  FQueueFileRowIds := TDictionary<string, Integer>.Create;
  FNextJobId := 0;
  FActiveJobId := 0;
end;

procedure TWorkspaceCopyPresenter.SetLanguage(const ALanguage: IUiLanguage);
begin
  FLanguage := ALanguage;
end;

destructor TWorkspaceCopyPresenter.Destroy;
begin
  FLifetime.Cancel;
  CancelCurrent;
  FQueueFileRowIds.Free;
  FQueueFolderCache.Free;
  FQueue.Free;
  inherited;
end;

function TWorkspaceCopyPresenter.InvokeKey(const AKey: string): Boolean;
var
  Binding: TSkinBinding;
  Spec: TFileCommandSpec;
begin
  if AKey = '' then
    Exit(False);

  for Binding in FPanels.Bindings do
    if SameText(Binding.Key, AKey) and TryFileCommand(Binding.CommandId, Spec) then
    begin
      Invoke(Binding);
      Exit(True);
    end;
  Result := False;
end;

function DescribeFileCommand(const ASpec: TFileCommandSpec; const ASource: TCopyPanelSnapshot;
  const ADestination: string): TFileConfirmation;
var
  Entry: TFileEntry;
  Attribute: TFileAttribute;
  Count: Integer;
begin
  Result := Default(TFileConfirmation);
  Result.Kind := ASpec.PromptKind;
  Result.PermanentDelete := ASpec.PermanentDelete;
  Result.CommandId := ASpec.Id;
  Result.Caption := ASpec.Caption;
  Result.Attributes := ASource.CursorEntry.Attributes;
  Result.ModifiedAt := ASource.CursorEntry.ModifiedAt;
  for Attribute in [fatReadOnly, fatHidden, fatSystem, fatArchive] do
  begin
    Count := 0;
    for Entry in ASource.SelectedEntries do
      if Attribute in Entry.Attributes then
        Inc(Count);
    if (Length(ASource.SelectedEntries) = 0) or (Count = 0) then
      Result.AttributeChanges[Attribute] := acClear
    else if Count = Length(ASource.SelectedEntries) then
      Result.AttributeChanges[Attribute] := acSet
    else
      Result.AttributeChanges[Attribute] := acUnchanged;
  end;
  Result.SourceDirectory := ASource.Directory.Path;
  Result.InitialValue := ADestination;
  if ASpec.PromptKind = fpName then
    Result.InitialValue := ASource.CursorEntry.Name;
  if ASpec.Id = CreateTextFileCommandId then
  begin
    Result.InitialValue := '';
    Result.ItemName := '';
  end;
  if Length(ASource.Selected) = 1 then
    Result.ItemName := ExtractFileName(ExcludeTrailingPathDelimiter(ASource.Selected[0].Path));
  for Entry in ASource.SelectedEntries do
    if Entry.IsDirectory then
      Inc(Result.Folders)
    else
    begin
      Inc(Result.Files);
      if (Entry.SizeBytes >= 0) and (Entry.SizeBytes <= High(Int64) - Result.KnownBytes) then
        Inc(Result.KnownBytes, Entry.SizeBytes);
    end;
end;

function EntriesHaveAttribute(const AEntries: TArray<TFileEntry>;
  const AAttributes: TFileAttributes): Boolean;
var
  Entry: TFileEntry;
begin
  for Entry in AEntries do
    if (Entry.Attributes * AAttributes) <> [] then
      Exit(True);
  Result := False;
end;

procedure TWorkspaceCopyPresenter.PrepareJobSources(var AJob: TFileJob;
  const AEntries: TArray<TFileEntry>);
var
  Sources: TArray<TFileLocation>;
  Entry: TFileEntry;
  Index, EntryIndex: Integer;
  Size: Int64;
  IsDirectory, Found: Boolean;
begin
  Sources := AJob.Request.CopyRequest.Sources;
  AJob.ExcludedPaths := nil;
  SetLength(AJob.SourceSizes, Length(Sources));
  SetLength(AJob.SourceIsDirectories, Length(Sources));
  SetLength(AJob.SourceRowIds, Length(Sources));
  for Index := 0 to High(Sources) do
  begin
    Size := -1;
    IsDirectory := False;
    Found := False;
    for EntryIndex := 0 to High(AEntries) do
    begin
      Entry := AEntries[EntryIndex];
      if SameText(ExcludeTrailingPathDelimiter(Entry.Location.Path),
        ExcludeTrailingPathDelimiter(Sources[Index].Path)) then
      begin
        IsDirectory := Entry.IsDirectory;
        if not IsDirectory then
          Size := Entry.SizeBytes;
        Found := True;
        Break;
      end;
    end;
    AJob.SourceSizes[Index] := Size;
    AJob.SourceIsDirectories[Index] := IsDirectory;
    Inc(FNextRowId);
    AJob.SourceRowIds[Index] := FNextRowId;
    if not Found then
    begin
      AJob.SourceSizes[Index] := -1;
      AJob.SourceIsDirectories[Index] := TDirectory.Exists(Sources[Index].Path);
    end;
  end;
  AJob.Request.ConfigureSources(Sources);
end;

procedure TWorkspaceCopyPresenter.Invoke(const ABinding: TSkinBinding);
var
  Active, Name: string;
  PanelIds: TArray<string>;
  Source, Target: TCopyPanelSnapshot;
  TemplateEntry: TFileEntry;
  Job: TFileJob;
  Decision: TFileDecision;
  Confirmation: TFileConfirmation;
  ReplaceConfirmed: Boolean;
  RenameConfirmed: Boolean;
  Kept: TArray<TFileLocation>;
  ItemPolicies, KeptPolicies: TArray<TConflictPolicy>;
  KeptNames: TArray<string>;
  ApplyAll: Boolean;
  SavedAction, ConflictAction: TConflictAction;
  ConflictDecision: TConflictDecision;
  Conflict: TTransferConflict;
  Destination, SourceLocation: TFileLocation;
  ItemName: string;
begin
  Job := Default(TFileJob);
  if not TryFileCommand(ABinding.CommandId, Job.Spec) then
    Exit;

  Active := FPanels.ActivePanelId;
  PanelIds := FPanels.FilePanelIds;
  Job.SourceId := ResolvePanelRole(ABinding.Source, Active, PanelIds);
  if ABinding.Source = '' then
    Job.SourceId := Active;
  if not FPanels.TrySnapshot(Job.SourceId, Source) or (Source.Directory.Path = '') then
  begin
  FView.ShowCopyStatus(UiText(FLanguage, 'copy.source_required',
    'Open the source folder before starting the operation'));
    Exit;
  end;

  Target := Default(TCopyPanelSnapshot);
  if Job.Spec.NeedsTarget then
  begin
    Job.TargetId := ResolvePanelRole(ABinding.Destination, Active, PanelIds);
    if not FPanels.TrySnapshot(Job.TargetId, Target) or (Target.Directory.Path = '') then
    begin
  FView.ShowCopyStatus(UiText(FLanguage, 'copy.destination_required',
    'Open the destination folder before starting the transfer'));
      Exit;
    end;
  end;
  if Job.Spec.Id = CopySameCommandId then
    Target := Source;

  TemplateEntry := Source.CursorEntry;
  if Job.Spec.CursorOnly then
  begin
    Source.Selected := nil;
    Source.SelectedEntries := nil;
    if Source.CursorEntry.Location.Path <> '' then
    begin
      Source.Selected := [Source.CursorEntry.Location];
      Source.SelectedEntries := [Source.CursorEntry];
    end;
  end
  else if (Job.Spec.PromptKind = fpName) and not Job.Spec.NeedsSelection then
  begin
    Source.CursorEntry := Default(TFileEntry);
    Source.Selected := nil;
    Source.SelectedEntries := nil;
  end;

  if Job.Spec.NeedsSelection and (Length(Source.Selected) = 0) then
  begin
  FView.ShowCopyStatus(Format(UiText(FLanguage, 'copy.select_item',
    'Select a file or folder to %s'),
    [LowerCase(UiText(FLanguage, Job.Spec.Id, Job.Spec.Caption))]));
    Exit;
  end;

  if not Assigned(FPrompt) then
    Exit;
  Confirmation := DescribeFileCommand(Job.Spec, Source, Target.Directory.Path);
  if SameText(ABinding.Key, 'drop') or Job.Spec.Direct then
  begin
    Decision := Default(TFileDecision);
    Decision.Mode := tmForeground;
    Decision.Value := Target.Directory.Path;
  end
  else if (Job.Spec.Id = RenameFileCommandId) and (FInlineRenameName <> '') then
  begin
    Decision := Default(TFileDecision);
    Decision.Mode := tmForeground;
    Decision.Value := FInlineRenameName;
  end
  else if (Job.Spec.PromptKind = fpDelete) and
    not ShouldConfirmDelete(FConfirmations, Confirmation.PermanentDelete) then
  begin
    Decision := Default(TFileDecision);
    Decision.Mode := tmForeground;
  end
  else
    Decision := FPrompt.Confirm(Confirmation);
  if Decision.Mode = tmCancel then
    Exit;

  if Assigned(FRequest) and ((Decision.Mode = tmForeground) or
    not ((Job.Spec.PromptKind = fpTransfer) and Job.Spec.NeedsTarget)) then
  begin
  FView.ShowCopyStatus(UiText(FLanguage, 'copy.busy',
    'A file operation is already in progress'));
    Exit;
  end;

  if Job.Spec.PromptKind = fpTransfer then
  begin
    Decision.FileMask := Decision.FileMask.Trim;
    if (Decision.FileMask = '*.*') or (Decision.FileMask = '*') then
      Decision.FileMask := '';
    if Decision.FileMask <> '' then
    begin
      var Filter: TTransferMask;
      try
        Filter := TTransferMask.Create(Decision.FileMask);
      except
        on E: Exception do
        begin
          FView.ShowCopyStatus(E.Message);
          Exit;
        end;
      end;
      try
        Kept := Filter.SelectSources(Source.Selected, Source.SelectedEntries);
        if Length(Kept) = 0 then
        begin
          FView.ShowCopyStatus(UiText(FLanguage, 'copy.no_match', 'No files match the mask'));
          Exit;
        end;
        Source.Selected := Kept;
      finally
        Filter.Free;
      end;
    end;
  end;

  if Job.Spec.NeedsTarget and (Decision.Value <> Target.Directory.Path) then
  begin
    if (Decision.Value.Trim = '') or
      not FPanels.TryResolveDestination(Job.TargetId, Decision.Value, Target.Directory) then
    begin
  FView.ShowCopyStatus(UiText(FLanguage, 'copy.invalid_destination',
    'Enter a valid destination directory'));
      Exit;
    end;
  end;
  if Job.Spec.PromptKind = fpName then
  begin
    Name := Decision.Value.Trim;
    if Name = '' then
      Exit;
    if (Job.Spec.Id = CreateDirectoryCommandId) or
      (Job.Spec.Id = CreateTextFileCommandId) then
      Name := ExpandCreateName(Name, TemplateEntry.Name,
        ExtractFileName(ExcludeTrailingPathDelimiter(Source.Directory.Path)),
        TemplateEntry.IsDirectory, Now);
  end;

  if Job.Spec.PromptKind = fpDelete then
  begin
    if FConfirmations.ConfirmReadOnly and
      EntriesHaveAttribute(Source.SelectedEntries, [fatReadOnly]) then
      if not FPrompt.ConfirmWarning(Job.Spec.Id, Job.Spec.Caption,
        'confirmation.readonly.items',
        'The selection contains read-only items. Continue?') then
        Exit;
    if FConfirmations.ConfirmHiddenSystem and
      EntriesHaveAttribute(Source.SelectedEntries, [fatHidden, fatSystem]) then
      if not FPrompt.ConfirmWarning(Job.Spec.Id, Job.Spec.Caption,
        'confirmation.hidden_system.items',
        'The selection contains hidden or system items. Continue?') then
        Exit;
  end;

  ReplaceConfirmed := False;
  RenameConfirmed := False;
  ItemPolicies := nil;
  KeptNames := nil;
  if Assigned(FConflictPrompt) and Assigned(FMetadata) and Job.Spec.NeedsTarget and
    (Decision.Mode = tmForeground) then
  begin
    Kept := nil;
    KeptPolicies := nil;
    KeptNames := nil;
    ApplyAll := False;
    SavedAction := caCancel;
    for SourceLocation in Source.Selected do
    begin
      Destination := SourceLocation;
      Destination.Path := TPath.Combine(Target.Directory.Path,
        ExtractFileName(ExcludeTrailingPathDelimiter(SourceLocation.Path)));
      if (Decision.TargetName <> '') and (Length(Source.Selected) = 1) then
        Destination.Path := TPath.Combine(Target.Directory.Path, Decision.TargetName);
      if not FMetadata.TryDescribe(SourceLocation, Destination, Conflict) then
      begin
        Kept := Kept + [SourceLocation];
        KeptPolicies := KeptPolicies + [Decision.ConflictPolicy];
        KeptNames := KeptNames + [''];
        Continue;
      end;
      if FConfirmations.ConfirmReadOnly and
        ([fatReadOnly] * Conflict.DestinationAttributes <> []) then
        if not FPrompt.ConfirmWarning(Job.Spec.Id, Job.Spec.Caption,
          'confirmation.readonly.overwrite',
          'The destination file is read-only. Overwrite it?') then
          Continue;
      if FConfirmations.ConfirmHiddenSystem and
        ([fatHidden, fatSystem] * Conflict.DestinationAttributes <> []) then
        if not FPrompt.ConfirmWarning(Job.Spec.Id, Job.Spec.Caption,
          'confirmation.hidden_system.overwrite',
          'The destination file is hidden or system. Overwrite it?') then
          Continue;
      ItemName := '';
      if not FConfirmations.ConfirmOverwrite then
        ConflictAction := caReplace
      else if ApplyAll then
        ConflictAction := SavedAction
      else
      begin
        ConflictDecision := FConflictPrompt.Resolve(Conflict);
        ConflictAction := ConflictDecision.Action;
        if ConflictAction = caRename then
          ItemName := ConflictDecision.NewName;
        if ConflictDecision.ApplyToAll and (ConflictDecision.NewName = '') then
        begin
          ApplyAll := True;
          SavedAction := ConflictAction;
        end;
      end;
      if ConflictAction = caCancel then
      begin
  FView.ShowCopyStatus(UiText(FLanguage, 'copy.cancelled',
    'The transfer was cancelled'));
        Exit;
      end;
      if ConflictAction = caSkip then
        Continue;
      Kept := Kept + [SourceLocation];
      KeptPolicies := KeptPolicies + [ConflictActionToPolicy(ConflictAction)];
      KeptNames := KeptNames + [ItemName];
      if ConflictAction = caReplace then
        ReplaceConfirmed := True
      else if ConflictAction = caRename then
        RenameConfirmed := True;
    end;
    if Length(Kept) = 0 then
    begin
  FView.ShowCopyStatus(UiText(FLanguage, 'copy.nothing',
    'Nothing to transfer: every source was skipped'));
      Exit;
    end;
    Source.Selected := Kept;
    ItemPolicies := KeptPolicies;
  end;

  if (Decision.TargetName <> '') and (Length(Source.Selected) = 1) then
  begin
    if Length(KeptNames) = 0 then
      KeptNames := [Decision.TargetName]
    else if (not RenameConfirmed) and (KeptNames[0] = '') then
      KeptNames[0] := Decision.TargetName;
  end;

  Job.Request := TFileCommandContext.Capture(Source.Directory, Target.Directory, Source.Selected,
    Name, Decision.Mode <> tmForeground, ReplaceConfirmed,
    RenameConfirmed, Decision.Attributes);
  Job.Request.ConfigureConflicts(Decision.ConflictPolicy, ItemPolicies);
  Job.AskOnConflict := (Decision.Mode = tmQueue) and Decision.AskOnConflict;
  Job.Request.ConfigureItemNames(KeptNames);
  if Job.Spec.PromptKind = fpTransfer then
  begin
    var Options := Default(TTransferOptions);
    Options.FileMask := Decision.FileMask;
    Options.VerifyCrc := Decision.VerifyCrc;
    Options.CopyNtfsPermissions := Decision.CopyNtfsPermissions;
    Job.Request.Transfer := Options;
  end;
  if Job.Spec.Id = SetAttributesCommandId then
    Job.Request.ConfigureAttributes(Decision.AttributeChanges, Decision.Recursive,
      Decision.SetModified, Decision.ModifiedAt);
  PrepareJobSources(Job, Source.SelectedEntries);
  Inc(FNextJobId);
  Job.Id := FNextJobId;
  if Assigned(FRequest) then
  begin
    FQueue.Add(Job);
    Inc(FBatchTotal);
    PollProgress;
    Exit;
  end;
  FLastBatchStatus := '';
  FFirstBatchIssue := '';
  FBatchTotal := 1;
  FBatchTransferredFiles := 0;
  FBatchTransferredBytes := 0;
  FBatchCompletedFiles := 0;
  FBatchCompletedBytes := 0;
  FillChar(FBatchOutcomes, SizeOf(FBatchOutcomes), 0);
  Start(Job);
end;

procedure TWorkspaceCopyPresenter.InvokeInlineRename(const APanelId, ANewName: string);
var
  Binding: TSkinBinding;
begin
  Binding := Default(TSkinBinding);
  Binding.Key := 'F2';
  Binding.CommandId := RenameFileCommandId;
  Binding.Source := APanelId;
  FInlineRenameName := ANewName;
  try
    Invoke(Binding);
  finally
    FInlineRenameName := '';
  end;
end;

procedure TWorkspaceCopyPresenter.Start(const AJob: TFileJob);
var
  Job: TFileJob;
  Lifetime: ICancellationSource;
  Exclusions: ICopyExclusions;
  ExcludedPath: string;
begin
  Job := AJob;
  if Job.AskOnConflict and Assigned(FConflictPrompt) and Assigned(FMetadata) then
  begin
    if not ResolveQueuedConflicts(Job) then
    begin
      FActiveJobId := Job.Id;
      FActiveJob := Job;
      Complete(TOperationOutcome.Create(osCancelled), Job);
      Exit;
    end;
    Job.AskOnConflict := False;
  end;
  Exclusions := NewCopyExclusions;
  for ExcludedPath in Job.ExcludedPaths do
    Exclusions.Exclude(ExcludedPath);
  Job.Request.ConfigureExclusions(Exclusions);
  FActiveJobId := Job.Id;
  FActiveJob := Job;
  Lifetime := FLifetime;
  FRequest := TCancellationSource.Create;
  FProgress := TFileJobProgress.Create;
  FProgressWatch := TStopwatch.StartNew;
  FLastWork := 0;
  FLastMs := 0;
  FSpeed := 0;
  if not Job.Request.Background then
    FView.ShowCopyStatus('');
  PollProgress;
  try
    FJobs.Submit(Job.Spec.Id, Job.Request, FRequest,
      procedure(const Outcome: TOperationOutcome)
      begin
        if not Lifetime.IsCancellationRequested then
          Complete(Outcome, Job);
      end, FProgress);
  except
    on Error: Exception do
      Complete(TOperationOutcome.Create(osFailed, Error.Message), Job);
  end;
end;

function TWorkspaceCopyPresenter.ResolveQueuedConflicts(var AJob: TFileJob): Boolean;
var
  Sources, Kept: TArray<TFileLocation>;
  KeptPolicies: TArray<TConflictPolicy>;
  KeptNames: TArray<string>;
  KeptSizes: TArray<Int64>;
  KeptDirectories: TArray<Boolean>;
  KeptRowIds: TArray<Integer>;
  ApplyAll: Boolean;
  SavedAction, ConflictAction: TConflictAction;
  ConflictDecision: TConflictDecision;
  Conflict: TTransferConflict;
  Destination, SourceLocation: TFileLocation;
  ItemName: string;
  Index: Integer;

  procedure KeepSource(const ASourceLocation: TFileLocation;
    APolicy: TConflictPolicy; const AName: string);
  begin
    Kept := Kept + [ASourceLocation];
    KeptPolicies := KeptPolicies + [APolicy];
    KeptNames := KeptNames + [AName];
    if Index < Length(AJob.SourceSizes) then
      KeptSizes := KeptSizes + [AJob.SourceSizes[Index]]
    else
      KeptSizes := KeptSizes + [-1];
    if Index < Length(AJob.SourceIsDirectories) then
      KeptDirectories := KeptDirectories + [AJob.SourceIsDirectories[Index]]
    else
      KeptDirectories := KeptDirectories + [False];
    if Index < Length(AJob.SourceRowIds) then
      KeptRowIds := KeptRowIds + [AJob.SourceRowIds[Index]]
    else
      KeptRowIds := KeptRowIds + [0];
  end;

begin
  Result := True;
  Sources := AJob.Request.CopyRequest.Sources;
  Kept := nil;
  KeptPolicies := nil;
  KeptNames := nil;
  KeptSizes := nil;
  KeptDirectories := nil;
  KeptRowIds := nil;
  ApplyAll := False;
  SavedAction := caCancel;
  for Index := 0 to High(Sources) do
  begin
    SourceLocation := Sources[Index];
    ItemName := '';
    if Index < Length(AJob.Request.ItemNames) then
      ItemName := AJob.Request.ItemNames[Index];
    Destination := SourceLocation;
    var TargetName := ItemName;
    if TargetName = '' then
      TargetName := ExtractFileName(ExcludeTrailingPathDelimiter(SourceLocation.Path));
    Destination.Path := TPath.Combine(AJob.Request.DestinationDirectory.Path, TargetName);
    if not FMetadata.TryDescribe(SourceLocation, Destination, Conflict) then
    begin
      KeepSource(SourceLocation, AJob.Request.ConflictPolicy, ItemName);
      Continue;
    end;
    if FConfirmations.ConfirmReadOnly and
      ([fatReadOnly] * Conflict.DestinationAttributes <> []) then
      if not FPrompt.ConfirmWarning(AJob.Spec.Id, AJob.Spec.Caption,
        'confirmation.readonly.overwrite',
        'The destination file is read-only. Overwrite it?') then
        Continue;
    if FConfirmations.ConfirmHiddenSystem and
      ([fatHidden, fatSystem] * Conflict.DestinationAttributes <> []) then
      if not FPrompt.ConfirmWarning(AJob.Spec.Id, AJob.Spec.Caption,
        'confirmation.hidden_system.overwrite',
        'The destination file is hidden or system. Overwrite it?') then
        Continue;
    if not FConfirmations.ConfirmOverwrite then
      ConflictAction := caReplace
    else if ApplyAll then
      ConflictAction := SavedAction
    else
    begin
      ConflictDecision := FConflictPrompt.Resolve(Conflict);
      ConflictAction := ConflictDecision.Action;
      if (ConflictAction = caRename) and (ConflictDecision.NewName <> '') then
        ItemName := ConflictDecision.NewName;
      if ConflictDecision.ApplyToAll and (ConflictDecision.NewName = '') then
      begin
        ApplyAll := True;
        SavedAction := ConflictAction;
      end;
    end;
    if ConflictAction = caCancel then
      Exit(False);
    if ConflictAction = caSkip then
      Continue;
    KeepSource(SourceLocation, ConflictActionToPolicy(ConflictAction), ItemName);
  end;
  if Length(Kept) = 0 then
  begin
    FView.ShowCopyStatus(UiText(FLanguage, 'copy.nothing',
      'Nothing to transfer: every source was skipped'));
    Exit(False);
  end;
  AJob.Request.ConfigureSources(Kept);
  AJob.Request.ConfigureConflicts(AJob.Request.ConflictPolicy, KeptPolicies);
  AJob.Request.ConfigureItemNames(KeptNames);
  AJob.SourceSizes := KeptSizes;
  AJob.SourceIsDirectories := KeptDirectories;
  AJob.SourceRowIds := KeptRowIds;
end;

function TWorkspaceCopyPresenter.BatchSummary: string;
const
  Labels: array[TOperationStatus] of string =
    ('completed', 'cancelled', 'partial', 'failed', 'unavailable');
  LabelKeys: array[TOperationStatus] of string =
    ('operation.batch.completed', 'operation.batch.cancelled',
     'operation.batch.partial', 'operation.batch.failed',
     'operation.batch.unavailable');
var
  Status: TOperationStatus;
  Counts: TArray<string>;
begin
  for Status := Low(TOperationStatus) to High(TOperationStatus) do
    if FBatchOutcomes[Status] > 0 then
      Counts := Counts + [Format('%d %s', [FBatchOutcomes[Status],
        UiText(FLanguage, LabelKeys[Status], Labels[Status])])];
  Result := UiText(FLanguage, 'operation.batch.queue', 'Queue: ') +
    string.Join(', ', Counts);
  if FFirstBatchIssue <> '' then
    Result := Result + '  ' + FFirstBatchIssue;
end;

procedure TWorkspaceCopyPresenter.Complete(const AOutcome: TOperationOutcome; const AJob: TFileJob);
var
  MessageText: string;
  NextJob: TFileJob;
  ProgressSnapshot: TFileProgressSnapshot;
  FileCount, DoneFiles: Integer;
  FileBytes: Int64;
  CurrentJob: TFileJob;
begin
  CurrentJob := AJob;
  if (FActiveJobId = AJob.Id) and (FActiveJob.Id = AJob.Id) then
    CurrentJob := FActiveJob;
  if Assigned(FProgress) then
  begin
    ProgressSnapshot := FProgress.Snapshot;
    Inc(FBatchTransferredFiles, ProgressSnapshot.Succeeded);
    Inc(FBatchTransferredBytes, ProgressSnapshot.WorkCompleted);
    JobFileStats(CurrentJob, FileCount, FileBytes);
    DoneFiles := ProgressSnapshot.CompletedFiles;
    if (ProgressSnapshot.CurrentFile <> '') and
      (ProgressSnapshot.CurrentWorkTotal > 0) and
      (ProgressSnapshot.CurrentWorkCompleted >= ProgressSnapshot.CurrentWorkTotal) then
      Inc(DoneFiles);
    if AOutcome.Status = osSucceeded then
      DoneFiles := FileCount
    else
      DoneFiles := EnsureRange(DoneFiles, 0, FileCount);
    Inc(FBatchCompletedFiles, DoneFiles);
    if AOutcome.Status in [osSucceeded, osPartial] then
      Inc(FBatchCompletedBytes, Max(FileBytes, ProgressSnapshot.WorkCompleted))
    else
      Inc(FBatchCompletedBytes, ProgressSnapshot.WorkCompleted);
  end;
  FRequest := nil;
  FActiveJobId := 0;
  FActiveJob := Default(TFileJob);
  MessageText := UiText(FLanguage, AJob.Spec.Id, AJob.Spec.Caption) +
    UiText(FLanguage, OutcomeKeys[AOutcome.Status], OutcomeText[AOutcome.Status]);
  if AOutcome.MessageText <> '' then
    MessageText := MessageText + '  ' + AOutcome.MessageText;
  Inc(FBatchOutcomes[AOutcome.Status]);
  if (AOutcome.Status <> osSucceeded) and (AOutcome.Status <> osCancelled) and (FFirstBatchIssue = '') then
    FFirstBatchIssue := AOutcome.MessageText;
  if (FQueue.Count = 0) and (FBatchTotal > 1) then
    MessageText := BatchSummary;
  FView.ShowCopyStatus(MessageText);
  PollProgress;
  FProgress := nil;
  if (AOutcome.Status = osSucceeded) or (AOutcome.Status = osPartial) then
  begin
    if AJob.Spec.NeedsTarget then
      FPanels.RefreshDestination(AJob.TargetId, AJob.Request.DestinationDirectory);
    if AJob.Spec.RefreshSource then
      FPanels.RefreshDestination(AJob.SourceId, AJob.Request.SourceDirectory);
    if (AOutcome.Status = osSucceeded) and
      (AJob.Spec.Id = CreateTextFileCommandId) and Assigned(FOpenCreatedFile) and
      (CurrentJob.Request.Name <> '') then
      FOpenCreatedFile(TPath.Combine(CurrentJob.Request.SourceDirectory.Path,
        CurrentJob.Request.Name));
  end;
  if FQueue.Count > 0 then
  begin
    NextJob := FQueue[0];
    FQueue.Delete(0);
    FLastBatchStatus := MessageText;
    Start(NextJob);
  end
  else
    FLastBatchStatus := '';
end;

procedure TWorkspaceCopyPresenter.PollProgress;
var
  Snapshot: TFileProgressSnapshot;
  Display: TFileProgressDisplay;
  Elapsed: Int64;
  TotalWork: Int64;
begin
  if not Assigned(FProgress) then
    Exit;
  Snapshot := FProgress.Snapshot;
  if Assigned(FRequest) and FProgressWatch.IsRunning then
  begin
    Elapsed := FProgressWatch.ElapsedMilliseconds;
    if Elapsed - FLastMs >= 500 then
    begin
      if Snapshot.WorkCompleted >= FLastWork then
        FSpeed := (Snapshot.WorkCompleted - FLastWork) * 1000 / (Elapsed - FLastMs);
      FLastWork := Snapshot.WorkCompleted;
      FLastMs := Elapsed;
    end;
  end;
  if not Assigned(FProgressView) then
    Exit;
  Display := Default(TFileProgressDisplay);
  Display.Running := Assigned(FRequest);
  Display.Paused := Display.Running and FRequest.IsPaused;
  Display.Pausable := ActivePausable;
  TotalWork := Snapshot.WorkTotal;
  if (FActiveJobId <> 0) and (JobKnownBytes(FActiveJob) > TotalWork) then
    TotalWork := JobKnownBytes(FActiveJob);
  Display.HasPercent := Display.Running and (TotalWork > 0);
  if Display.HasPercent then
    Display.Percent := 100 * Snapshot.WorkCompleted / TotalWork;
  if Snapshot.Total > 0 then
    Display.Text := Format(UiText(FLanguage, 'operation.progress.counters',
      '%d processed, %d left (%d done, %d skipped, %d failed)'),
      [Snapshot.Processed, Snapshot.Total - Snapshot.Processed, Snapshot.Succeeded,
       Snapshot.Skipped, Snapshot.Failed]);
  if Display.Paused then
    Display.Text := Display.Text + '   ' +
      UiText(FLanguage, 'operation.progress.paused', 'Paused');
  if FQueue.Count > 0 then
    Display.Text := Display.Text + '   ' +
      Format(UiText(FLanguage, 'operation.progress.queue', 'Queue: %d waiting'),
        [FQueue.Count]);
  if Display.Running and (FSpeed > 0) then
    Display.Text := Display.Text + '   ' + FormatByteRate(FSpeed);
  if Display.Running and (FLastBatchStatus <> '') then
    Display.Text := Display.Text + '   ' + FLastBatchStatus;
  FProgressView.ShowFileProgress(Display);
end;

procedure TWorkspaceCopyPresenter.CancelCurrent;
begin
  if Assigned(FRequest) then
    FRequest.Cancel;
end;

procedure TWorkspaceCopyPresenter.PauseCurrent;
begin
  if ActivePausable and Assigned(FRequest) then
    FRequest.Pause;
end;

procedure TWorkspaceCopyPresenter.ResumeCurrent;
begin
  if Assigned(FRequest) then
    FRequest.Resume;
end;

function TWorkspaceCopyPresenter.Paused: Boolean;
begin
  Result := Assigned(FRequest) and FRequest.IsPaused;
end;

function TWorkspaceCopyPresenter.ActivePausable: Boolean;
begin
  Result := Assigned(FRequest) and (FActiveJobId <> 0) and FActiveJob.Spec.Pausable;
end;

function JobItemName(const AJob: TFileJob): string;
var
  Sources: TArray<TFileLocation>;
begin
  Sources := AJob.Request.CopyRequest.Sources;
  if Length(Sources) = 1 then
    Result := ExtractFileName(ExcludeTrailingPathDelimiter(Sources[0].Path))
  else if Length(Sources) > 1 then
    Result := Format('%d items', [Length(Sources)])
  else
    Result := ExtractFileName(ExcludeTrailingPathDelimiter(AJob.Request.SourceDirectory.Path));
end;

function JobKnownBytes(const AJob: TFileJob): Int64;
var
  Size: Int64;
begin
  Result := 0;
  for Size in AJob.SourceSizes do
  begin
    if Size < 0 then
      Exit(0);
    Inc(Result, Size);
  end;
end;

function QueuePathMatches(const ALeft, ARight: string): Boolean;
var
  LeftPath, RightPath: string;
begin
  LeftPath := ExcludeTrailingPathDelimiter(ALeft.Trim.Replace('/', '\'));
  RightPath := ExcludeTrailingPathDelimiter(ARight.Trim.Replace('/', '\'));
  if LeftPath.StartsWith('\\?\UNC\') then
    LeftPath := '\\' + Copy(LeftPath, 9, MaxInt)
  else if LeftPath.StartsWith('\\?\') then
    LeftPath := Copy(LeftPath, 5, MaxInt);
  if RightPath.StartsWith('\\?\UNC\') then
    RightPath := '\\' + Copy(RightPath, 9, MaxInt)
  else if RightPath.StartsWith('\\?\') then
    RightPath := Copy(RightPath, 5, MaxInt);
  Result := SameText(LeftPath, RightPath);
  if not Result then
    Result := SameText(ExtractFileName(LeftPath), ExtractFileName(RightPath)) and
      SameText(ExtractFileDir(LeftPath), ExtractFileDir(RightPath));
end;

function PathIsExcluded(const APaths: TArray<string>; const APath: string): Boolean;
var
  Index: Integer;
begin
  for Index := 0 to High(APaths) do
    if QueuePathMatches(APaths[Index], APath) then
      Exit(True);
  Result := False;
end;

function IsRowSelected(const ARowIds: TArray<Integer>; ARowId: Integer): Boolean;
var
  Index: Integer;
begin
  for Index := 0 to High(ARowIds) do
    if ARowIds[Index] = ARowId then
      Exit(True);
  Result := False;
end;

function JobSourceAt(const AJob: TFileJob; AIndex: Integer): TFileLocation;
var
  Sources: TArray<TFileLocation>;
begin
  Sources := AJob.Request.CopyRequest.Sources;
  if (AIndex >= 0) and (AIndex < Length(Sources)) then
    Result := Sources[AIndex]
  else
    Result := Default(TFileLocation);
end;

function BuildQueueFile(const AJob: TFileJob; AIndex: Integer;
  AState: TFileJobState; AActive, ARemovable: Boolean): TQueueFileSnapshot;
var
  SourcePath, Trimmed: string;
begin
  Result := Default(TQueueFileSnapshot);
  SourcePath := JobSourceAt(AJob, AIndex).Path;
  Trimmed := ExcludeTrailingPathDelimiter(SourcePath);
  Result.RowId := 0;
  if AIndex < Length(AJob.SourceRowIds) then
    Result.RowId := AJob.SourceRowIds[AIndex];
  Result.JobId := AJob.Id;
  Result.SourcePath := SourcePath;
  Result.Directory := ExtractFileDir(Trimmed);
  Result.Name := ExtractFileName(Trimmed);
  Result.IsDirectory := (AIndex < Length(AJob.SourceIsDirectories)) and AJob.SourceIsDirectories[AIndex];
  if (not Result.IsDirectory) and (AIndex < Length(AJob.SourceSizes)) then
    Result.SizeBytes := AJob.SourceSizes[AIndex]
  else
    Result.SizeBytes := -1;
  Result.State := AState;
  Result.Active := AActive;
  Result.Removable := ARemovable;
end;

function TWorkspaceCopyPresenter.BuildQueueRows(const AJob: TFileJob; AIndex: Integer;
  AState: TFileJobState; AActive, ARemovable: Boolean): TArray<TQueueFileSnapshot>;
var
  Base: TQueueFileSnapshot;
  Files: TArray<TQueueFileSnapshot>;
  CacheKey: string;
  Index: Integer;
  FileSnapshot: TQueueFileSnapshot;
  Visible: TArray<TQueueFileSnapshot>;
begin
  Base := BuildQueueFile(AJob, AIndex, AState, AActive, ARemovable);
  if PathIsExcluded(AJob.ExcludedPaths, Base.SourcePath) then
    Exit(nil);
  Result := [Base];
  if not Base.IsDirectory or not TDirectory.Exists(Base.SourcePath) then
    Exit;
  CacheKey := Format('%d|%s', [AJob.Id, Base.SourcePath]);
  if not FQueueFolderCache.TryGetValue(CacheKey, Files) then
  begin
    Files := QueueFolderFiles(Base.SourcePath);
    FQueueFolderCache.Add(CacheKey, Files);
  end;
  if Length(Files) = 0 then
    Exit;
  Visible := nil;
  for Index := 0 to High(Files) do
  begin
    if PathIsExcluded(AJob.ExcludedPaths, Files[Index].SourcePath) then
      Continue;
    FileSnapshot := Files[Index];
    if AJob.Spec.Id = CopyFilesCommandId then
      FileSnapshot.RowId := RowIdForQueueFile(AJob, FileSnapshot.SourcePath)
    else
      FileSnapshot.RowId := Base.RowId;
    FileSnapshot.JobId := Base.JobId;
    FileSnapshot.State := AState;
    FileSnapshot.Active := AActive;
    FileSnapshot.Removable := ARemovable;
    Visible := Visible + [FileSnapshot];
  end;
  Result := Visible;
end;

function TWorkspaceCopyPresenter.RowIdForQueueFile(const AJob: TFileJob;
  const APath: string): Integer;
var
  Key: string;
begin
  Key := IntToStr(AJob.Id) + '|' + APath.ToLowerInvariant;
  if not FQueueFileRowIds.TryGetValue(Key, Result) then
  begin
    Inc(FNextRowId);
    Result := FNextRowId;
    FQueueFileRowIds.Add(Key, Result);
  end;
end;

procedure TWorkspaceCopyPresenter.JobFileStats(const AJob: TFileJob;
  out ACount: Integer; out ABytes: Int64);
var
  Index, RowIndex: Integer;
  Rows: TArray<TQueueFileSnapshot>;
begin
  ACount := 0;
  ABytes := 0;
  for Index := 0 to High(AJob.Request.CopyRequest.Sources) do
  begin
    Rows := BuildQueueRows(AJob, Index, jsQueued, False, True);
    Inc(ACount, Length(Rows));
    for RowIndex := 0 to High(Rows) do
      if not Rows[RowIndex].IsDirectory and (Rows[RowIndex].SizeBytes > 0) then
        Inc(ABytes, Rows[RowIndex].SizeBytes);
  end;
end;

function TWorkspaceCopyPresenter.JobSnapshots: TArray<TFileJobSnapshot>;
var
  Snapshot: TFileJobSnapshot;
  Progress: TFileProgressSnapshot;
  Job: TFileJob;
  KnownTotal: Int64;
  CurrentIndex, FileCount, ActiveDone: Integer;
  CurrentSource: TFileLocation;
  FileBytes: Int64;
begin
  Result := nil;
  if (FActiveJobId <> 0) and Assigned(FRequest) then
  begin
    Snapshot := Default(TFileJobSnapshot);
    Snapshot.Id := FActiveJobId;
    Snapshot.Caption := UiText(FLanguage, FActiveJob.Spec.Id,
      FActiveJob.Spec.Caption);
    Snapshot.Running := UiText(FLanguage, FActiveJob.Spec.Id + '.running',
      FActiveJob.Spec.Running);
    Snapshot.Background := FActiveJob.Request.Background;
    Snapshot.ItemName := JobItemName(FActiveJob);
    Snapshot.TargetPath := FActiveJob.Request.DestinationDirectory.Path;
    if FRequest.IsPaused then
      Snapshot.State := jsPaused
    else
      Snapshot.State := jsRunning;
    Snapshot.Pausable := FActiveJob.Spec.Pausable;
    JobFileStats(FActiveJob, FileCount, FileBytes);
    Snapshot.FileTotal := FileCount;
    Snapshot.FileBytesTotal := FileBytes;
    if Assigned(FProgress) then
    begin
      Progress := FProgress.Snapshot;
      Snapshot.Processed := Progress.Processed;
      Snapshot.Total := Progress.Total;
      Snapshot.Succeeded := Progress.Succeeded;
      Snapshot.Skipped := Progress.Skipped;
      Snapshot.Failed := Progress.Failed;
      Snapshot.WorkCompleted := Progress.WorkCompleted;
      Snapshot.WorkTotal := Progress.WorkTotal;
      Snapshot.CurrentFile := Progress.CurrentFile;
      Snapshot.CurrentWorkCompleted := Progress.CurrentWorkCompleted;
      Snapshot.CurrentWorkTotal := Progress.CurrentWorkTotal;
      KnownTotal := JobKnownBytes(FActiveJob);
      if KnownTotal > Snapshot.WorkTotal then
        Snapshot.WorkTotal := KnownTotal;
      if Snapshot.CurrentFile = '' then
      begin
        CurrentIndex := Progress.Processed;
        CurrentSource := JobSourceAt(FActiveJob, CurrentIndex);
        Snapshot.CurrentFile := CurrentSource.Path;
      end;
      Snapshot.HasPercent := Snapshot.WorkTotal > 0;
      if Snapshot.HasPercent then
        Snapshot.Percent := 100 * Snapshot.WorkCompleted / Snapshot.WorkTotal;
      ActiveDone := Progress.CompletedFiles;
      if (Progress.CurrentFile <> '') and (Progress.CurrentWorkTotal > 0) and
        (Progress.CurrentWorkCompleted >= Progress.CurrentWorkTotal) then
        Inc(ActiveDone);
      Snapshot.FilesDone := EnsureRange(ActiveDone, 0, Snapshot.FileTotal);
    end;
    Snapshot.FileBytesDone := Max(0, Snapshot.WorkCompleted);
    Snapshot.SpeedBytesPerSecond := FSpeed;
    Result := Result + [Snapshot];
  end;
  for Job in FQueue do
  begin
    Snapshot := Default(TFileJobSnapshot);
    Snapshot.Id := Job.Id;
    Snapshot.Caption := UiText(FLanguage, Job.Spec.Id, Job.Spec.Caption);
    Snapshot.Running := UiText(FLanguage, Job.Spec.Id + '.running',
      Job.Spec.Running);
    Snapshot.Background := Job.Request.Background;
    Snapshot.ItemName := JobItemName(Job);
    Snapshot.TargetPath := Job.Request.DestinationDirectory.Path;
    Snapshot.State := jsQueued;
    Snapshot.Pausable := Job.Spec.Pausable;
    JobFileStats(Job, FileCount, FileBytes);
    Snapshot.FileTotal := FileCount;
    Snapshot.FileBytesTotal := FileBytes;
    Result := Result + [Snapshot];
  end;
end;

function TWorkspaceCopyPresenter.QueueFiles: TArray<TQueueFileSnapshot>;
var
  Index, RowIndex: Integer;
  Job: TFileJob;
  Sources: TArray<TFileLocation>;
  Processed: Integer;
  State: TFileJobState;
  Progress: TFileProgressSnapshot;
  DonePaths: TArray<string>;
  Rows: TArray<TQueueFileSnapshot>;
  DonePath: string;
  IsDone: Boolean;
  CurrentPath: string;
begin
  Result := nil;
  if (FActiveJobId <> 0) and Assigned(FRequest) and FActiveJob.Request.Background then
  begin
    Processed := 0;
    DonePaths := nil;
    CurrentPath := '';
    if Assigned(FProgress) then
    begin
      Progress := FProgress.Snapshot;
      Processed := FProgress.Snapshot.Processed;
      CurrentPath := Progress.CurrentFile;
      DonePaths := Copy(Progress.CompletedFilePaths);
      if (Progress.CurrentFile <> '') and (Progress.CurrentWorkTotal > 0) and
        (Progress.CurrentWorkCompleted >= Progress.CurrentWorkTotal) then
        DonePaths := DonePaths + [Progress.CurrentFile];
    end;
    if FRequest.IsPaused then
      State := jsPaused
    else
      State := jsRunning;
    Sources := FActiveJob.Request.CopyRequest.Sources;
    for Index := 0 to High(Sources) do
    begin
      if (Index < Processed) and not ((Index < Length(FActiveJob.SourceIsDirectories)) and
        FActiveJob.SourceIsDirectories[Index]) then
        Continue;
      Rows := BuildQueueRows(FActiveJob, Index, State, True, False);
      for RowIndex := 0 to High(Rows) do
      begin
        IsDone := False;
        for DonePath in DonePaths do
          if QueuePathMatches(Rows[RowIndex].SourcePath, DonePath) then
          begin
            IsDone := True;
            Break;
          end;
        if not IsDone then
        begin
          if (CurrentPath <> '') and (FActiveJob.Spec.Id = CopyFilesCommandId) then
            Rows[RowIndex].Removable :=
              not QueuePathMatches(Rows[RowIndex].SourcePath, CurrentPath)
          else
            Rows[RowIndex].Removable := False;
          Result := Result + [Rows[RowIndex]];
        end;
      end;
    end;
  end;
  for Job in FQueue do
  begin
    Sources := Job.Request.CopyRequest.Sources;
    for Index := 0 to High(Sources) do
      Result := Result + BuildQueueRows(Job, Index, jsQueued, False, True);
  end;
end;

function TWorkspaceCopyPresenter.TransferTotals: TQueueTransferTotals;
begin
  Result := Default(TQueueTransferTotals);
  Result.TransferredFiles := FBatchTransferredFiles;
  Result.TransferredBytes := FBatchTransferredBytes;
  Result.CompletedFiles := FBatchCompletedFiles;
  Result.CompletedBytes := FBatchCompletedBytes;
end;

function TWorkspaceCopyPresenter.PauseJob(AId: Integer): Boolean;
begin
  Result := False;
  if (AId = 0) or (AId <> FActiveJobId) or not Assigned(FRequest) then
    Exit;
  if not FActiveJob.Spec.Pausable then
    Exit;
  FRequest.Pause;
  Result := True;
end;

function TWorkspaceCopyPresenter.ResumeJob(AId: Integer): Boolean;
begin
  Result := False;
  if (AId = 0) or (AId <> FActiveJobId) or not Assigned(FRequest) then
    Exit;
  FRequest.Resume;
  Result := True;
end;

function TWorkspaceCopyPresenter.CancelJob(AId: Integer): Boolean;
var
  Index: Integer;
begin
  Result := False;
  if AId = 0 then
    Exit;
  if (AId = FActiveJobId) and Assigned(FRequest) then
  begin
    FRequest.Cancel;
    Exit(True);
  end;
  for Index := 0 to FQueue.Count - 1 do
    if FQueue[Index].Id = AId then
    begin
      FQueue.Delete(Index);
      Inc(FBatchOutcomes[osCancelled]);
      PollProgress;
      Exit(True);
    end;
end;

function TWorkspaceCopyPresenter.MoveJob(AId: Integer; ADelta: Integer): Boolean;
var
  Index, NewIndex: Integer;
  Job: TFileJob;
begin
  Result := False;
  if (AId = 0) or (ADelta = 0) then
    Exit;
  for Index := 0 to FQueue.Count - 1 do
    if FQueue[Index].Id = AId then
    begin
      NewIndex := Index + ADelta;
      if NewIndex < 0 then
        NewIndex := 0;
      if NewIndex >= FQueue.Count then
        NewIndex := FQueue.Count - 1;
      if NewIndex = Index then
        Exit;
      Job := FQueue[Index];
      FQueue.Delete(Index);
      FQueue.Insert(NewIndex, Job);
      PollProgress;
      Exit(True);
    end;
end;

function TWorkspaceCopyPresenter.RemoveQueuedFiles(const ARowIds: TArray<Integer>): Boolean;
var
  JobIndex, Index, RowIndex: Integer;
  Job, TempJob: TFileJob;
  Sources: TArray<TFileLocation>;
  Rows: TArray<TQueueFileSnapshot>;
  KeepLocations: TArray<TFileLocation>;
  KeepNames: TArray<string>;
  KeepPolicies: TArray<TConflictPolicy>;
  KeepSizes: TArray<Int64>;
  KeepDirectories: TArray<Boolean>;
  KeepRowIds: TArray<Integer>;
  KeepExcluded, NewExcluded: TArray<string>;
  Removed, Changed, FolderChanged: Boolean;
  ActiveChanged: Boolean;
  ActiveCurrent: string;
begin
  Result := False;
  if (Length(ARowIds) = 0) then
    Exit;
  if (FActiveJobId <> 0) and Assigned(FRequest) and FActiveJob.Request.Background and
    (FActiveJob.Spec.Id = CopyFilesCommandId) then
  begin
    ActiveChanged := False;
    ActiveCurrent := '';
    if Assigned(FProgress) then
      ActiveCurrent := FProgress.Snapshot.CurrentFile;
    Sources := FActiveJob.Request.CopyRequest.Sources;
    for Index := 0 to High(Sources) do
    begin
      if (Index < Length(FActiveJob.SourceRowIds)) and
        IsRowSelected(ARowIds, FActiveJob.SourceRowIds[Index]) then
      begin
        if (ActiveCurrent = '') or not QueuePathMatches(Sources[Index].Path, ActiveCurrent) then
        begin
          if not PathIsExcluded(FActiveJob.ExcludedPaths, Sources[Index].Path) then
            FActiveJob.ExcludedPaths := FActiveJob.ExcludedPaths + [Sources[Index].Path];
          if Assigned(FActiveJob.Request.Exclusions) then
            FActiveJob.Request.Exclusions.Exclude(Sources[Index].Path);
          ActiveChanged := True;
        end;
        Continue;
      end;
      if (Index < Length(FActiveJob.SourceIsDirectories)) and
        FActiveJob.SourceIsDirectories[Index] and TDirectory.Exists(Sources[Index].Path) then
      begin
        Rows := BuildQueueRows(FActiveJob, Index, jsRunning, True, False);
        for RowIndex := 0 to High(Rows) do
          if IsRowSelected(ARowIds, Rows[RowIndex].RowId) and
            ((ActiveCurrent = '') or not QueuePathMatches(Rows[RowIndex].SourcePath, ActiveCurrent)) then
          begin
            if not PathIsExcluded(FActiveJob.ExcludedPaths, Rows[RowIndex].SourcePath) then
              FActiveJob.ExcludedPaths := FActiveJob.ExcludedPaths +
                [Rows[RowIndex].SourcePath];
            if Assigned(FActiveJob.Request.Exclusions) then
              FActiveJob.Request.Exclusions.Exclude(Rows[RowIndex].SourcePath);
            ActiveChanged := True;
          end;
      end;
    end;
    if ActiveChanged then
      Result := True;
  end;
  for JobIndex := FQueue.Count - 1 downto 0 do
  begin
    Job := FQueue[JobIndex];
    Sources := Job.Request.CopyRequest.Sources;
    KeepLocations := nil;
    KeepNames := nil;
    KeepPolicies := nil;
    KeepSizes := nil;
    KeepDirectories := nil;
    KeepRowIds := nil;
    KeepExcluded := Job.ExcludedPaths;
    Changed := False;
    for Index := 0 to High(Sources) do
    begin
      Removed := (Index < Length(Job.SourceRowIds)) and
        IsRowSelected(ARowIds, Job.SourceRowIds[Index]);
      if Removed then
      begin
        Changed := True;
        Continue;
      end;
      if (Job.Spec.Id = CopyFilesCommandId) and
        (Index < Length(Job.SourceIsDirectories)) and Job.SourceIsDirectories[Index] and
        TDirectory.Exists(Sources[Index].Path) then
      begin
        Rows := BuildQueueRows(Job, Index, jsQueued, False, True);
        NewExcluded := KeepExcluded;
        FolderChanged := False;
        for RowIndex := 0 to High(Rows) do
          if not Rows[RowIndex].IsDirectory and
            IsRowSelected(ARowIds, Rows[RowIndex].RowId) then
          begin
            NewExcluded := NewExcluded + [Rows[RowIndex].SourcePath];
            FolderChanged := True;
          end;
        if FolderChanged then
        begin
          Changed := True;
          TempJob := Job;
          TempJob.ExcludedPaths := NewExcluded;
          if Length(BuildQueueRows(TempJob, Index, jsQueued, False, True)) = 0 then
            Continue;
          KeepExcluded := NewExcluded;
        end;
      end;
      KeepLocations := KeepLocations + [Sources[Index]];
      if Index < Length(Job.Request.ItemNames) then
        KeepNames := KeepNames + [Job.Request.ItemNames[Index]];
      if Index < Length(Job.Request.ItemPolicies) then
        KeepPolicies := KeepPolicies + [Job.Request.ItemPolicies[Index]];
      if Index < Length(Job.SourceSizes) then
        KeepSizes := KeepSizes + [Job.SourceSizes[Index]];
      if Index < Length(Job.SourceIsDirectories) then
        KeepDirectories := KeepDirectories + [Job.SourceIsDirectories[Index]];
      if Index < Length(Job.SourceRowIds) then
        KeepRowIds := KeepRowIds + [Job.SourceRowIds[Index]];
    end;
    if not Changed then
      Continue;
    Result := True;
    if Length(KeepLocations) = 0 then
    begin
      FQueue.Delete(JobIndex);
      Inc(FBatchOutcomes[osCancelled]);
    end
    else
    begin
      Job.Request.ConfigureSources(KeepLocations);
      Job.Request.ConfigureItemNames(KeepNames);
      Job.Request.ConfigureConflicts(Job.Request.ConflictPolicy, KeepPolicies);
      Job.Request.ConfigureExcludedPaths(KeepExcluded);
      Job.SourceSizes := KeepSizes;
      Job.SourceIsDirectories := KeepDirectories;
      Job.SourceRowIds := KeepRowIds;
      Job.ExcludedPaths := KeepExcluded;
      FQueue[JobIndex] := Job;
    end;
  end;
  if Result then
    PollProgress;
end;

procedure TWorkspaceCopyPresenter.DropFiles(const ARequest: TFileDragRequest;
  const ATargetPanelId: string; const ADestination: TFileLocation);
var
  Job: TFileJob;
  Spec: TFileCommandSpec;
  Source: TCopyPanelSnapshot;
  SourceDirectory: TFileLocation;
  SourcePath, PanelId: string;
begin
  if not ARequest.FromClipboard and not CanDropInPanel(ARequest, ATargetPanelId, ADestination) then
    Exit;
  if Length(ARequest.Sources) = 0 then
    Exit;
  Job := Default(TFileJob);
  if Assigned(FRequest) then
  begin
  FView.ShowCopyStatus(UiText(FLanguage, 'copy.busy',
    'A file operation is already in progress'));
    Exit;
  end;
  if ARequest.Kind = fdkMove then
    TryFileCommand(MoveFilesCommandId, Spec)
  else if ARequest.Kind = fdkShortcut then
    TryFileCommand(CreateShortcutCommandId, Spec)
  else
    TryFileCommand(CopyFilesCommandId, Spec);
  if not ARequest.FromClipboard and FConfirmations.ConfirmDrag and Assigned(FPrompt) then
    if not FPrompt.ConfirmWarning(Spec.Id, Spec.Caption, 'confirmation.drag_drop',
      'Perform this drag and drop operation?') then
      Exit;
  Job.Spec := Spec;
  Job.SourceId := ARequest.SourcePanelId;
  Job.TargetId := ATargetPanelId;
  SourceDirectory := Default(TFileLocation);
  if (Job.SourceId <> '') and FPanels.TrySnapshot(Job.SourceId, Source) then
    SourceDirectory := Source.Directory
  else if ARequest.SourcePanelId = '' then
  begin
    // Clipboard paste has no panel id; find the panel that shows the source folder
    // so it is refreshed after the move.
    SourcePath := ExtractFileDir(ExcludeTrailingPathDelimiter(ARequest.Sources[0].Path));
    for PanelId in FPanels.FilePanelIds do
      if FPanels.TrySnapshot(PanelId, Source) and
        SameText(ExcludeTrailingPathDelimiter(Source.Directory.Path), SourcePath) then
      begin
        Job.SourceId := PanelId;
        SourceDirectory := Source.Directory;
        Break;
      end;
  end;
  Job.Request := TFileCommandContext.Capture(SourceDirectory, ADestination, ARequest.Sources,
    '', False);
  PrepareJobSources(Job, nil);
  Inc(FNextJobId);
  Job.Id := FNextJobId;
  FLastBatchStatus := '';
  FFirstBatchIssue := '';
  FBatchTotal := 1;
  FBatchTransferredFiles := 0;
  FBatchTransferredBytes := 0;
  FBatchCompletedFiles := 0;
  FBatchCompletedBytes := 0;
  FillChar(FBatchOutcomes, SizeOf(FBatchOutcomes), 0);
  Start(Job);
end;

constructor TWorkspaceQueueControl.Create(APresenter: TWorkspaceCopyPresenter);
begin
  inherited Create;
  FPresenter := APresenter;
end;

function TWorkspaceQueueControl.JobSnapshots: TArray<TFileJobSnapshot>;
begin
  Result := FPresenter.JobSnapshots;
end;

function TWorkspaceQueueControl.QueueFiles: TArray<TQueueFileSnapshot>;
begin
  Result := FPresenter.QueueFiles;
end;

function TWorkspaceQueueControl.TransferTotals: TQueueTransferTotals;
begin
  Result := FPresenter.TransferTotals;
end;

function TWorkspaceQueueControl.PauseJob(AId: Integer): Boolean;
begin
  Result := FPresenter.PauseJob(AId);
end;

function TWorkspaceQueueControl.ResumeJob(AId: Integer): Boolean;
begin
  Result := FPresenter.ResumeJob(AId);
end;

function TWorkspaceQueueControl.CancelJob(AId: Integer): Boolean;
begin
  Result := FPresenter.CancelJob(AId);
end;

function TWorkspaceQueueControl.RemoveQueuedFiles(const ARowIds: TArray<Integer>): Boolean;
begin
  Result := FPresenter.RemoveQueuedFiles(ARowIds);
end;

function CreateQueueControl(APresenter: TWorkspaceCopyPresenter): IQueuePanelControl;
begin
  Result := TWorkspaceQueueControl.Create(APresenter);
end;

end.
