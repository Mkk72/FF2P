unit FF2P.Presentation.Copy;

interface

uses
  System.SysUtils,
  System.Generics.Collections,
  FF2P.Core.FilePorts,
  FF2P.Core.FileCommands,
  FF2P.Core.FileCommandContext,
  FF2P.Core.Operations,
  FF2P.Presentation.Cancellation,
  FF2P.Presentation.Skin,
  FF2P.Presentation.Workspace;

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

  TFilePromptKind = (fpTransfer, fpDelete, fpName);

  TFileConfirmation = record
    Kind: TFilePromptKind;
    CommandId, Caption, InitialValue, ItemName, SourceDirectory: string;
    Files, Folders: Integer;
    KnownBytes: Int64;
  end;

  TFileDecision = record
    Mode: TTransferMode;
    Value: string;
  end;

  IFileNamePrompt = interface
    function AskName(const ACaption, AInitial: string; out AName: string): Boolean;
  end;

  IFileCommandPrompt = interface
    function Confirm(const ARequest: TFileConfirmation): TFileDecision;
  end;

  TFileCommandSpec = record
    Id, Caption, Running: string;
    PromptKind: TFilePromptKind;
    NeedsTarget, NeedsSelection, CursorOnly, RefreshSource: Boolean;
  end;

  TFileJob = record
    Spec: TFileCommandSpec;
    SourceId, TargetId: string;
    Request: TFileCommandContext;
  end;

  TFileProgressSnapshot = record
    WorkCompleted, WorkTotal: Int64;
    Processed, Total, Succeeded, Skipped, Failed: Integer;
  end;

  IFileJobProgress = interface
    function WorkSink: IOperationProgress;
    function ItemSink: IOperationItemProgress;
    function Snapshot: TFileProgressSnapshot;
  end;

  TFileProgressDisplay = record
    Text: string;
    Percent: Single;
    HasPercent, Running: Boolean;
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
    FRequest, FLifetime: ICancellationSource;
    FProgress: IFileJobProgress;
    FProgressView: IFileOperationProgressView;
    FLastBatchStatus, FFirstBatchIssue: string;
    FBatchTotal: Integer;
    FBatchOutcomes: array[TOperationStatus] of Integer;
    FQueue: TQueue<TFileJob>;
    function BatchSummary: string;
    procedure Start(const AJob: TFileJob);
    procedure Complete(const AOutcome: TOperationOutcome; const AJob: TFileJob);
  public
    constructor Create(const AView: IWorkspaceCopyView; const APanels: IWorkspaceCopyPanels;
      const AJobs: ICopyJobs; const APrompt: IFileCommandPrompt;
      const AProgressView: IFileOperationProgressView = nil);
    destructor Destroy; override;
    function InvokeKey(const AKey: string): Boolean;
    procedure Invoke(const ABinding: TSkinBinding);
    procedure PollProgress;
    procedure CancelCurrent;
  end;

const
  FileCommandSpecs: array[0..4] of TFileCommandSpec = (
    (Id: CopyFilesCommandId; Caption: 'Copy'; Running: 'Copying...'; PromptKind: fpTransfer; NeedsTarget: True; NeedsSelection: True;
      CursorOnly: False; RefreshSource: False),
    (Id: MoveFilesCommandId; Caption: 'Move'; Running: 'Moving...'; PromptKind: fpTransfer; NeedsTarget: True; NeedsSelection: True;
      CursorOnly: False; RefreshSource: True),
    (Id: DeleteFilesCommandId; Caption: 'Delete'; Running: 'Deleting...'; PromptKind: fpDelete; NeedsTarget: False; NeedsSelection: True;
      CursorOnly: False; RefreshSource: True),
    (Id: RenameFileCommandId; Caption: 'Rename'; Running: 'Renaming...'; PromptKind: fpName; NeedsTarget: False; NeedsSelection: True;
      CursorOnly: True; RefreshSource: True),
    (Id: CreateDirectoryCommandId; Caption: 'Create folder'; Running: 'Creating a folder...'; PromptKind: fpName; NeedsTarget: False; NeedsSelection: False;
      CursorOnly: False; RefreshSource: True));

implementation

type
  TFileJobProgress = class(TInterfacedObject, IFileJobProgress,
    IOperationProgress, IOperationItemProgress)
  private
    FSnapshot: TFileProgressSnapshot;
  public
    function WorkSink: IOperationProgress;
    function ItemSink: IOperationItemProgress;
    function Snapshot: TFileProgressSnapshot;
    procedure Report(ACompleted, ATotal: Int64);
    procedure ReportItems(AProcessed, ATotal, ASucceeded, ASkipped, AFailed: Integer);
  end;

function TFileJobProgress.WorkSink: IOperationProgress;
begin
  Result := Self;
end;

function TFileJobProgress.ItemSink: IOperationItemProgress;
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
    FSnapshot.WorkCompleted := ACompleted;
    FSnapshot.WorkTotal := ATotal;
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



constructor TWorkspaceCopyPresenter.Create(const AView: IWorkspaceCopyView;
  const APanels: IWorkspaceCopyPanels; const AJobs: ICopyJobs; const APrompt: IFileCommandPrompt;
  const AProgressView: IFileOperationProgressView);
begin
  inherited Create;
  FView := AView;
  FPanels := APanels;
  FJobs := AJobs;
  FPrompt := APrompt;
  FProgressView := AProgressView;
  FLifetime := TCancellationSource.Create;
  FQueue := TQueue<TFileJob>.Create;
end;

destructor TWorkspaceCopyPresenter.Destroy;
begin
  FLifetime.Cancel;
  CancelCurrent;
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
begin
  Result := Default(TFileConfirmation);
  Result.Kind := ASpec.PromptKind;
  Result.CommandId := ASpec.Id;
  Result.Caption := ASpec.Caption;
  Result.SourceDirectory := ASource.Directory.Path;
  Result.InitialValue := ADestination;
  if ASpec.PromptKind = fpName then
    Result.InitialValue := ASource.CursorEntry.Name;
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

procedure TWorkspaceCopyPresenter.Invoke(const ABinding: TSkinBinding);
var
  Active, Name: string;
  PanelIds: TArray<string>;
  Source, Target: TCopyPanelSnapshot;
  Job: TFileJob;
  Decision: TFileDecision;
  Confirmation: TFileConfirmation;
begin
  if not TryFileCommand(ABinding.CommandId, Job.Spec) then
    Exit;

  Active := FPanels.ActivePanelId;
  PanelIds := FPanels.FilePanelIds;
  Job.SourceId := ResolvePanelRole(ABinding.Source, Active, PanelIds);
  if ABinding.Source = '' then
    Job.SourceId := Active;
  if not FPanels.TrySnapshot(Job.SourceId, Source) or (Source.Directory.Path = '') then
  begin
    FView.ShowCopyStatus('Open the source folder before starting the operation');
    Exit;
  end;

  Target := Default(TCopyPanelSnapshot);
  if Job.Spec.NeedsTarget then
  begin
    Job.TargetId := ResolvePanelRole(ABinding.Destination, Active, PanelIds);
    if not FPanels.TrySnapshot(Job.TargetId, Target) or (Target.Directory.Path = '') then
    begin
      FView.ShowCopyStatus('Open the destination folder before starting the transfer');
      Exit;
    end;
  end;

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
  else if Job.Spec.PromptKind = fpName then
  begin
    Source.CursorEntry := Default(TFileEntry);
    Source.Selected := nil;
    Source.SelectedEntries := nil;
  end;

  if Job.Spec.NeedsSelection and (Length(Source.Selected) = 0) then
  begin
    FView.ShowCopyStatus('Select a file or folder to ' + LowerCase(Job.Spec.Caption));
    Exit;
  end;

  if not Assigned(FPrompt) then
    Exit;
  Confirmation := DescribeFileCommand(Job.Spec, Source, Target.Directory.Path);
  Decision := FPrompt.Confirm(Confirmation);
  if Decision.Mode = tmCancel then
    Exit;

  if Assigned(FRequest) and ((Job.Spec.PromptKind <> fpTransfer) or (Decision.Mode <> tmQueue)) then
  begin
    FView.ShowCopyStatus('A file operation is already in progress');
    Exit;
  end;

  if Job.Spec.NeedsTarget and (Decision.Value <> Target.Directory.Path) then
  begin
    if (Decision.Value.Trim = '') or
      not FPanels.TryResolveDestination(Job.TargetId, Decision.Value, Target.Directory) then
    begin
      FView.ShowCopyStatus('Enter a valid destination directory');
      Exit;
    end;
  end;
  if Job.Spec.PromptKind = fpName then
  begin
    Name := Decision.Value.Trim;
    if Name = '' then
      Exit;
  end;

  Job.Request := TFileCommandContext.Capture(Source.Directory, Target.Directory, Source.Selected,
    Name, Decision.Mode <> tmForeground);
  if Assigned(FRequest) then
  begin
    FQueue.Enqueue(Job);
    Inc(FBatchTotal);
    PollProgress;
    Exit;
  end;
  FLastBatchStatus := '';
  FFirstBatchIssue := '';
  FBatchTotal := 1;
  FillChar(FBatchOutcomes, SizeOf(FBatchOutcomes), 0);
  Start(Job);
end;

procedure TWorkspaceCopyPresenter.Start(const AJob: TFileJob);
var
  Job: TFileJob;
  Lifetime: ICancellationSource;
begin
  Job := AJob;
  Lifetime := FLifetime;
  FRequest := TCancellationSource.Create;
  FProgress := TFileJobProgress.Create;
  FView.ShowCopyStatus(Job.Spec.Running);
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

function TWorkspaceCopyPresenter.BatchSummary: string;
const
  Labels: array[TOperationStatus] of string =
    ('completed', 'cancelled', 'partial', 'failed', 'unavailable');
var
  Status: TOperationStatus;
  Counts: TArray<string>;
begin
  for Status := Low(TOperationStatus) to High(TOperationStatus) do
    if FBatchOutcomes[Status] > 0 then
      Counts := Counts + [Format('%d %s', [FBatchOutcomes[Status], Labels[Status]])];
  Result := 'Queue: ' + string.Join(', ', Counts);
  if FFirstBatchIssue <> '' then
    Result := Result + '  ' + FFirstBatchIssue;
end;

procedure TWorkspaceCopyPresenter.Complete(const AOutcome: TOperationOutcome; const AJob: TFileJob);
var
  MessageText: string;
begin
  FRequest := nil;
  MessageText := AJob.Spec.Caption + OutcomeText[AOutcome.Status];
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
  end;
  if FQueue.Count > 0 then
  begin
    FLastBatchStatus := MessageText;
    Start(FQueue.Dequeue);
  end
  else
    FLastBatchStatus := '';
end;

procedure TWorkspaceCopyPresenter.PollProgress;
var
  Snapshot: TFileProgressSnapshot;
  Display: TFileProgressDisplay;
begin
  if not Assigned(FProgress) or not Assigned(FProgressView) then
    Exit;
  Snapshot := FProgress.Snapshot;
  Display := Default(TFileProgressDisplay);
  Display.Running := Assigned(FRequest);
  Display.HasPercent := Display.Running and (Snapshot.WorkTotal > 0);
  if Display.HasPercent then
    Display.Percent := 100 * Snapshot.WorkCompleted / Snapshot.WorkTotal;
  if Snapshot.Total > 0 then
    Display.Text := Format('%d processed, %d left (%d done, %d skipped, %d failed)',
      [Snapshot.Processed, Snapshot.Total - Snapshot.Processed, Snapshot.Succeeded,
       Snapshot.Skipped, Snapshot.Failed]);
  if FQueue.Count > 0 then
    Display.Text := Display.Text + Format('   Queue: %d waiting', [FQueue.Count]);
  if Display.Running and (FLastBatchStatus <> '') then
    Display.Text := Display.Text + '   ' + FLastBatchStatus;
  FProgressView.ShowFileProgress(Display);
end;

procedure TWorkspaceCopyPresenter.CancelCurrent;
begin
  if Assigned(FRequest) then
    FRequest.Cancel;
end;

end.
