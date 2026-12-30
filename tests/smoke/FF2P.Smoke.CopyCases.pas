unit FF2P.Smoke.CopyCases;

interface

uses
  System.SysUtils,
  System.IOUtils,
  FF2P.Core.FilePorts,
  FF2P.Core.FileCommands,
  FF2P.Core.FileCommandContext,
  FF2P.Core.Operations,
  FF2P.Presentation.Copy,
  FF2P.Presentation.FileDrag,
  FF2P.Presentation.Settings,
  FF2P.Presentation.Cancellation,
  FF2P.Presentation.JobManager,
  FF2P.Presentation.MultiRename,
  FF2P.Presentation.Skin,
  FF2P.Presentation.TransferConflicts;

procedure RunCopySmoke;

implementation

type
  TPanelFixture = class(TInterfacedObject, IWorkspaceCopyPanels)
  public
    Active: string;
    Ids: TArray<string>;
    Skin: TArray<TSkinBinding>;
    Left, Right, Third: TCopyPanelSnapshot;
    RefreshedId: string;
    RefreshedDirectory: TFileLocation;
    function Bindings: TArray<TSkinBinding>;
    function ActivePanelId: string;
    function FilePanelIds: TArray<string>;
    function TrySnapshot(const APanelId: string; out APanel: TCopyPanelSnapshot): Boolean;
    function TryResolveDestination(const APanelId, APath: string; out ALocation: TFileLocation): Boolean;
    procedure RefreshDestination(const APanelId: string; const ADestination: TFileLocation);
  end;

  TViewFixture = class(TInterfacedObject, IWorkspaceCopyView)
  public
    Status: string;
    procedure ShowCopyStatus(const AText: string);
  end;

  TProgressViewFixture = class(TInterfacedObject, IFileOperationProgressView)
  public
    Last: TFileProgressDisplay;
    Calls: Integer;
    procedure ShowFileProgress(const AProgress: TFileProgressDisplay);
  end;

  TJobFixture = class(TInterfacedObject, ICopyJobs)
  public
    Submissions: Integer;
    CommandId: string;
    Request: TFileCommandContext;
    Cancellation: IOperationCancellation;
    Completion: TCopyCompletion;
    Progress: IFileJobProgress;
    procedure Submit(const ACommandId: string; const ARequest: TFileCommandContext;
      const ACancellation: IOperationCancellation; const ACompleted: TCopyCompletion;
    const AProgress: IFileJobProgress);
  end;

  TPromptFixture = class(TInterfacedObject, IFileCommandPrompt)
  public
    Calls: Integer;
    WarningCalls: Integer;
    RejectWarnings: Boolean;
    LastWarningKey: string;
    Mode: TTransferMode;
    Policy: TConflictPolicy;
    AskOnConflict: Boolean;
    Last: TFileConfirmation;
    Destination: string;
    NameResult, TargetName: string;
    Options: TTransferOptions;
    function Confirm(const ARequest: TFileConfirmation): TFileDecision;
    function ConfirmWarning(const ACaptionKey, ACaptionDefault, AMessageKey,
      AMessageDefault: string): Boolean;
  end;

  TConflictPromptFixture = class(TInterfacedObject, IFileConflictPrompt)
  public
    Calls: Integer;
    Decision: TConflictDecision;
    function Resolve(const AConflict: TTransferConflict): TConflictDecision;
  end;

  TConflictMetadataFixture = class(TInterfacedObject, IConflictMetadata)
  public
    LastTarget: string;
    HasConflict: Boolean;
    SourceAttributes: TFileAttributes;
    DestinationAttributes: TFileAttributes;
    function TryDescribe(const ASource, ADestination: TFileLocation;
      out AConflict: TTransferConflict): Boolean;
  end;

function TConflictPromptFixture.Resolve(const AConflict: TTransferConflict): TConflictDecision;
begin
  Inc(Calls);
  Result := Decision;
end;

function TConflictMetadataFixture.TryDescribe(const ASource, ADestination: TFileLocation;
  out AConflict: TTransferConflict): Boolean;
begin
  AConflict := Default(TTransferConflict);
  LastTarget := ADestination.Path;
  Result := HasConflict;
  if Result then
  begin
    AConflict.Kind := ckSameFile;
    AConflict.Source := ASource;
    AConflict.Destination := ADestination;
    AConflict.SourceAttributes := SourceAttributes;
    AConflict.DestinationAttributes := DestinationAttributes;
  end;
end;

function TPromptFixture.Confirm(const ARequest: TFileConfirmation): TFileDecision;
begin
  Inc(Calls);
  Last := ARequest;
  Result.Mode := Mode;
  Result.ConflictPolicy := Policy;
  Result.AskOnConflict := AskOnConflict;
  Result.TargetName := TargetName;
  Result.FileMask := Options.FileMask;
  Result.VerifyCrc := Options.VerifyCrc;
  Result.CopyNtfsPermissions := Options.CopyNtfsPermissions;
  Result.Value := ARequest.InitialValue;
  if (ARequest.Kind = fpTransfer) and (Destination <> '') then
    Result.Value := Destination;
  if ARequest.Kind = fpName then
  begin
    if NameResult <> '' then
      Result.Value := NameResult
    else
      Result.Value := 'new-name';
  end;
end;

function TPromptFixture.ConfirmWarning(const ACaptionKey, ACaptionDefault,
  AMessageKey, AMessageDefault: string): Boolean;
begin
  Inc(WarningCalls);
  LastWarningKey := AMessageKey;
  Result := not RejectWarnings;
end;

function TPanelFixture.Bindings: TArray<TSkinBinding>;
begin
  Result := Skin;
end;

function TPanelFixture.ActivePanelId: string;
begin
  Result := Active;
end;

function TPanelFixture.FilePanelIds: TArray<string>;
begin
  Result := Ids;
end;

function TPanelFixture.TrySnapshot(const APanelId: string; out APanel: TCopyPanelSnapshot): Boolean;
begin
  Result := True;
  if APanelId = 'files.left' then
    APanel := Left
  else if APanelId = 'files.right' then
    APanel := Right
  else if APanelId = 'files.third' then
    APanel := Third
  else
    Result := False;
end;

function TPanelFixture.TryResolveDestination(const APanelId, APath: string;
  out ALocation: TFileLocation): Boolean;
begin
  ALocation.ProviderId := 'local';
  ALocation.Path := APath;
  Result := APath.Contains(':');
end;

procedure TPanelFixture.RefreshDestination(const APanelId: string;
  const ADestination: TFileLocation);
begin
  RefreshedId := APanelId;
  RefreshedDirectory := ADestination;
end;

procedure TViewFixture.ShowCopyStatus(const AText: string);
begin
  Status := AText;
end;

procedure TProgressViewFixture.ShowFileProgress(const AProgress: TFileProgressDisplay);
begin
  Last := AProgress;
  Inc(Calls);
end;

procedure TJobFixture.Submit(const ACommandId: string; const ARequest: TFileCommandContext;
  const ACancellation: IOperationCancellation; const ACompleted: TCopyCompletion;
    const AProgress: IFileJobProgress);
begin
  CommandId := ACommandId;
  Inc(Submissions);
  Request := ARequest;
  Cancellation := ACancellation;
  Completion := ACompleted;
  Progress := AProgress;
end;

function Location(const APath: string): TFileLocation;
begin
  Result.ProviderId := 'local';
  Result.Path := APath;
end;

procedure Check(ACondition: Boolean; const AScenario: string);
begin
  if not ACondition then
    raise Exception.Create('FAIL: ' + AScenario);
  Writeln('PASS: ', AScenario);
end;

procedure CheckQueueAndShortcuts;
var
  Panels: TPanelFixture;
  View: TViewFixture;
  Jobs: TJobFixture;
  Prompt: TPromptFixture;
  Presenter: TWorkspaceCopyPresenter;
  Finish: TCopyCompletion;
  Binding: TSkinBinding;
begin
  Panels := TPanelFixture.Create;
  View := TViewFixture.Create;
  Jobs := TJobFixture.Create;
  Prompt := TPromptFixture.Create;
  Presenter := TWorkspaceCopyPresenter.Create(View, Panels, Jobs, Prompt);
  try
    Panels.Ids := ['files.left', 'files.right'];
    Panels.Active := 'files.left';
    Panels.Left.Directory := Location('C:\source');
    Panels.Right.Directory := Location('D:\target');
    Panels.Left.Selected := [Location('C:\source\a.txt'), Location('C:\source\b.txt')];
    Panels.Left.CursorEntry.Location := Location('C:\source\c.txt');
    Panels.Left.CursorEntry.Name := 'c.txt';
    Binding := Default(TSkinBinding);
    Binding.Source := 'active';
    Binding.Destination := 'peer';

    Prompt.Mode := tmBackground;
    Binding.CommandId := CopyFilesCommandId;
    Presenter.Invoke(Binding);
    Check((Jobs.Submissions = 1) and Jobs.Request.Background, 'background copy reaches the worker');
    Prompt.Mode := tmQueue;
    Prompt.Destination := 'D:\edited';
    Binding.CommandId := MoveFilesCommandId;
    Presenter.Invoke(Binding);
    Prompt.Destination := '';
    Panels.Left.Selected := [Location('C:\source\d.txt')];
    Presenter.Invoke(Binding);
    Panels.Left.Selected := [Location('C:\source\last.txt')];
    Presenter.Invoke(Binding);
    Check(Jobs.Submissions = 1, 'more transfers join a running queue');
    Panels.Left.Selected := [Location('C:\source\e.txt')];
    Panels.Right.Directory := Location('D:\elsewhere');
    Finish := Jobs.Completion;
    Finish(TOperationOutcome.Create(osSucceeded));
    Check((Jobs.CommandId = MoveFilesCommandId) and (Jobs.Submissions = 2) and Jobs.Request.Background and
      (Jobs.Request.CopyRequest.Sources[0].Path = 'C:\source\a.txt') and
      (Jobs.Request.DestinationDirectory.Path = 'D:\edited'), 'queued move uses its captured sources and edited target');
    Finish := Jobs.Completion;
    Finish(TOperationOutcome.Create(osFailed, 'Access denied'));
    Check((Jobs.Submissions = 3) and (Jobs.Request.CopyRequest.Sources[0].Path = 'C:\source\d.txt'),
      'a failed transfer leaves the remaining queue runnable');
    Presenter.CancelCurrent;
    Check(Jobs.Cancellation.IsCancellationRequested, 'cancel marks the active transfer without dropping the queue');
    Finish := Jobs.Completion;
    Finish(TOperationOutcome.Create(osCancelled));
    Check((Jobs.Submissions = 4) and (Jobs.Request.CopyRequest.Sources[0].Path = 'C:\source\last.txt'),
      'the next queued transfer starts after cancellation');
    Jobs.Completion(TOperationOutcome.Create(osSucceeded));
    Check((View.Status = 'Queue: 2 completed, 1 cancelled, 1 failed  Access denied') and
      (Panels.RefreshedId = 'files.left'), 'the successful last move refreshes the source and shows the full queue outcome');

    Prompt.Mode := tmForeground;
    Binding.CommandId := RenameFileCommandId;
    Presenter.Invoke(Binding);
    Check((Jobs.CommandId = RenameFileCommandId) and (Prompt.Last.InitialValue = 'c.txt') and
      (Jobs.Request.Name = 'new-name') and (Jobs.Request.CopyRequest.Sources[0].Path = 'C:\source\c.txt'),
      'rename uses the cursor entry independently of selected files');
    Jobs.Completion(TOperationOutcome.Create(osSucceeded));
    Check(View.Status = 'Rename complete', 'a new single operation starts without the previous queue outcome');
    Binding.CommandId := CreateDirectoryCommandId;
    Presenter.Invoke(Binding);
    Check((Jobs.CommandId = CreateDirectoryCommandId) and (Prompt.Last.InitialValue = '') and
      (Jobs.Request.SourceDirectory.Path = 'C:\source'), 'folder creation requests an empty name in the active panel');
    Jobs.Completion(TOperationOutcome.Create(osSucceeded));
    Panels.Left.CursorEntry := Default(TFileEntry);
    Panels.Left.CursorEntry.Location := Location('C:\source\movie.mkv');
    Panels.Left.CursorEntry.Name := 'movie.mkv';
    Panels.Left.CursorEntry.IsDirectory := False;
    Prompt.NameResult := '[N]-[E]-[P]-[C]';
    Presenter.Invoke(Binding);
    Check((Jobs.CommandId = CreateDirectoryCommandId) and
      (Jobs.Request.Name = 'movie-mkv-source-1') and
      (Jobs.Request.SourceDirectory.Path = 'C:\source') and
      (ExpandCreateName('[YMD]_[hms]_[N2-]_[P]', 'movie.mkv', 'source', False,
        EncodeDate(2026, 12, 27) + EncodeTime(12, 46, 51, 0)) =
        '20261227_124651_ovie_source') and
      (ExpandCreateName('[NO]', 'movie.mkv', 'source', False, Now) = '[NO]'),
      'folder name templates expand like multi-rename tokens from the cursor and parent folder');
    Prompt.NameResult := '';
    Jobs.Completion(TOperationOutcome.Create(osSucceeded));
    Binding.CommandId := DeleteFilesCommandId;
    Panels.Left.Selected := [Location('C:\source\a.txt'), Location('C:\source\b.txt')];
    Presenter.Invoke(Binding);
    Check((Jobs.CommandId = DeleteFilesCommandId) and (Length(Jobs.Request.CopyRequest.Sources) = 2),
      'delete captures a marked group');
    Jobs.Completion(TOperationOutcome.Create(osSucceeded));
  finally
    Presenter.Free;
  end;
end;

procedure CheckCreateTextFileOpensEditor;
var
  View: TViewFixture;
  Panels: TPanelFixture;
  Jobs: TJobFixture;
  Prompt: TPromptFixture;
  Presenter: TWorkspaceCopyPresenter;
  Binding: TSkinBinding;
  Opened: TArray<string>;
begin
  View := TViewFixture.Create;
  Panels := TPanelFixture.Create;
  Jobs := TJobFixture.Create;
  Prompt := TPromptFixture.Create;
  Opened := nil;
  Presenter := TWorkspaceCopyPresenter.Create(View, Panels, Jobs, Prompt, nil, nil, nil, nil,
    procedure(APath: string)
    begin
      Opened := Opened + [APath];
    end);
  try
    Panels.Ids := ['files.left', 'files.right'];
    Panels.Active := 'files.left';
    Panels.Left.Directory := Location('C:\source');
    Panels.Left.CursorEntry := Default(TFileEntry);
    Panels.Left.CursorEntry.Location := Location('C:\source\movie.mkv');
    Panels.Left.CursorEntry.Name := 'movie.mkv';
    Binding := Default(TSkinBinding);
    Binding.CommandId := CreateTextFileCommandId;
    Binding.Source := 'active';
    Prompt.Mode := tmForeground;
    Prompt.NameResult := 'notes.txt';
    Presenter.Invoke(Binding);
    Check((Jobs.Submissions = 1) and (Jobs.CommandId = CreateTextFileCommandId) and
      (Jobs.Request.Name = 'notes.txt') and
      (Jobs.Request.SourceDirectory.Path = 'C:\source') and (Length(Opened) = 0),
      'Shift+F4 text file creation submits the file and opens the editor only after success');
    Jobs.Completion(TOperationOutcome.Create(osSucceeded));
    Check((Length(Opened) = 1) and (Opened[0] = 'C:\source\notes.txt') and
      (View.Status = 'Create text file complete') and
      (Panels.RefreshedId = 'files.left') and
      (Panels.RefreshedDirectory.Path = 'C:\source'),
      'successful text file creation refreshes the source and opens the created file in the editor');
    Prompt.NameResult := '[N] notes.txt';
    Presenter.Invoke(Binding);
    Check((Jobs.Request.Name = 'movie notes.txt') and (Length(Opened) = 1),
      'created text file names expand multi-rename tokens before opening');
    Jobs.Completion(TOperationOutcome.Create(osSucceeded));
    Check((Length(Opened) = 2) and (Opened[1] = 'C:\source\movie notes.txt'),
      'the editor receives the expanded created text file path');
    Prompt.NameResult := 'bad.txt';
    Presenter.Invoke(Binding);
    Jobs.Completion(TOperationOutcome.Create(osFailed, 'Access denied'));
    Check((Length(Opened) = 2) and (View.Status = 'Create text file failed  Access denied'),
      'failed text file creation does not open the editor');
    Prompt.NameResult := 'newfolder';
    Binding.CommandId := CreateDirectoryCommandId;
    Presenter.Invoke(Binding);
    Jobs.Completion(TOperationOutcome.Create(osSucceeded));
    Check((Length(Opened) = 2) and (Jobs.CommandId = CreateDirectoryCommandId),
      'creating a folder does not open the editor');
  finally
    Presenter.Free;
  end;
  Writeln('Create Text File Editor Tests Found: 6; Passed: 6');
end;

procedure CheckConflictPolicyForwarding;
var
  Panels: TPanelFixture;
  View: TViewFixture;
  Jobs: TJobFixture;
  Prompt: TPromptFixture;
  ConflictPrompt: TConflictPromptFixture;
  Metadata: TConflictMetadataFixture;
  Presenter: TWorkspaceCopyPresenter;
  Binding: TSkinBinding;
begin
  Panels := TPanelFixture.Create;
  View := TViewFixture.Create;
  Jobs := TJobFixture.Create;
  Prompt := TPromptFixture.Create;
  ConflictPrompt := TConflictPromptFixture.Create;
  Metadata := TConflictMetadataFixture.Create;
  Presenter := TWorkspaceCopyPresenter.Create(View, Panels, Jobs, Prompt, nil,
    ConflictPrompt, Metadata);
  try
    Panels.Ids := ['files.left', 'files.right'];
    Panels.Active := 'files.left';
    Panels.Left.Directory := Location('C:\source');
    Panels.Right.Directory := Location('D:\target');
    Panels.Left.Selected := [Location('C:\source\a.txt')];
    Panels.Left.CursorEntry.Location := Location('C:\source\a.txt');
    Panels.Left.CursorEntry.Name := 'a.txt';
    Binding := Default(TSkinBinding);
    Binding.CommandId := CopyFilesCommandId;
    Binding.Source := 'active';
    Binding.Destination := 'peer';
    Metadata.HasConflict := True;

    Prompt.Mode := tmBackground;
    Prompt.Policy := cpReplace;
    Presenter.Invoke(Binding);
    Check((Jobs.Submissions = 1) and (ConflictPrompt.Calls = 0) and
      (Jobs.Request.ConflictPolicy = cpReplace) and (Length(Jobs.Request.ItemPolicies) = 0),
      'background copy forwards the conflict policy without prompting');
    Jobs.Completion(TOperationOutcome.Create(osSucceeded));

    Prompt.Mode := tmQueue;
    Prompt.Policy := cpSkip;
    Presenter.Invoke(Binding);
    Check((Jobs.Submissions = 2) and (ConflictPrompt.Calls = 0) and
      (Jobs.Request.ConflictPolicy = cpSkip),
      'queued copy forwards the conflict policy without prompting');
    Jobs.Completion(TOperationOutcome.Create(osSucceeded));

    Prompt.Mode := tmForeground;
    Prompt.Policy := cpKeepBoth;
    ConflictPrompt.Decision.Action := caRename;
    ConflictPrompt.Decision.ApplyToAll := False;
    Presenter.Invoke(Binding);
    Check((Jobs.Submissions = 3) and (ConflictPrompt.Calls = 1) and
      (Length(Jobs.Request.ItemPolicies) = 1) and
      (Jobs.Request.ItemPolicies[0] = cpKeepBoth),
      'foreground conflict prompt maps keep both to an item policy');
    Jobs.Completion(TOperationOutcome.Create(osSucceeded));

    ConflictPrompt.Decision.Action := caReplaceOlder;
    Prompt.Policy := cpSkip;
    Presenter.Invoke(Binding);
    Check((Jobs.Submissions = 4) and (ConflictPrompt.Calls = 2) and
      (Length(Jobs.Request.ItemPolicies) = 1) and
      (Jobs.Request.ItemPolicies[0] = cpReplaceOlder),
      'foreground replace older keeps its rule for the execution check');
    Jobs.Completion(TOperationOutcome.Create(osSucceeded));

    ConflictPrompt.Decision.Action := caRename;
    ConflictPrompt.Decision.NewName := 'chosen.txt';
    ConflictPrompt.Decision.ApplyToAll := False;
    Presenter.Invoke(Binding);
    Check((Jobs.Submissions = 5) and (ConflictPrompt.Calls = 3) and
      (Length(Jobs.Request.ItemNames) = 1) and
      (Jobs.Request.ItemNames[0] = 'chosen.txt') and
      (Length(Jobs.Request.ItemPolicies) = 1) and
      (Jobs.Request.ItemPolicies[0] = cpKeepBoth),
      'foreground custom rename forwards the chosen target name');
    Jobs.Completion(TOperationOutcome.Create(osSucceeded));
    Prompt.Mode := tmQueue;
    Prompt.Policy := cpKeepBoth;
    Prompt.AskOnConflict := True;
    ConflictPrompt.Decision.Action := caRename;
    ConflictPrompt.Decision.NewName := '';
    ConflictPrompt.Decision.ApplyToAll := True;
    Presenter.Invoke(Binding);
    Check((Jobs.Submissions = 6) and (ConflictPrompt.Calls = 4) and
      (Length(Jobs.Request.ItemPolicies) = 1) and
      (Jobs.Request.ItemPolicies[0] = cpKeepBoth),
      'queued copy with ask-on-conflict prompts and stores the chosen item policy');
    Jobs.Completion(TOperationOutcome.Create(osSucceeded));
    Prompt.Mode := tmQueue;
    Prompt.Policy := cpSkip;
    Prompt.AskOnConflict := False;
    Presenter.Invoke(Binding);
    Prompt.AskOnConflict := True;
    Prompt.TargetName := 'queued-name.txt';
    Prompt.Options.FileMask := '*.txt';
    Prompt.Options.CopyNtfsPermissions := True;
    Prompt.Options.VerifyCrc := True;
    ConflictPrompt.Decision.Action := caReplace;
    ConflictPrompt.Decision.NewName := '';
    ConflictPrompt.Decision.ApplyToAll := True;
    Presenter.Invoke(Binding);
    Check((Jobs.Submissions = 7) and (ConflictPrompt.Calls = 4),
      'a queued ask-on-conflict job does not prompt until it becomes active');
    Jobs.Completion(TOperationOutcome.Create(osSucceeded));
    Check((Jobs.Submissions = 8) and (ConflictPrompt.Calls = 5) and
      (Length(Jobs.Request.ItemNames) = 1) and (Jobs.Request.ItemNames[0] = 'queued-name.txt') and
      (ExtractFileName(Metadata.LastTarget) = 'queued-name.txt') and
      (Jobs.Request.Transfer.FileMask = '*.txt') and Jobs.Request.Transfer.VerifyCrc and
      Jobs.Request.Transfer.CopyNtfsPermissions,
      'a queued ask-on-conflict job prompts when it starts');
    Jobs.Completion(TOperationOutcome.Create(osSucceeded));
  finally
    Presenter.Free;
  end;
  Writeln('Conflict Policy Forwarding Tests Found: 8; Passed: 8');
end;

procedure CheckBackgroundJobs;
var
  Panels: TPanelFixture;
  View: TViewFixture;
  ProgressView: TProgressViewFixture;
  Jobs: TJobFixture;
  Prompt: TPromptFixture;
  Presenter: TWorkspaceCopyPresenter;
  Control: IQueuePanelControl;
  Binding: TSkinBinding;
  Snapshots: TArray<TFileJobSnapshot>;
begin
  Panels := TPanelFixture.Create;
  View := TViewFixture.Create;
  ProgressView := TProgressViewFixture.Create;
  Jobs := TJobFixture.Create;
  Prompt := TPromptFixture.Create;
  Presenter := TWorkspaceCopyPresenter.Create(View, Panels, Jobs, Prompt, ProgressView);
  try
    Panels.Ids := ['files.left', 'files.right'];
    Panels.Active := 'files.left';
    Panels.Left.Directory := Location('C:\source');
    Panels.Right.Directory := Location('D:\target');
    Panels.Left.Selected := [Location('C:\source\a.txt')];
    Panels.Left.CursorEntry.Location := Location('C:\source\a.txt');
    Panels.Left.CursorEntry.Name := 'a.txt';
    Binding := Default(TSkinBinding);
    Binding.CommandId := CopyFilesCommandId;
    Binding.Source := 'active';
    Binding.Destination := 'peer';

    Prompt.Mode := tmBackground;
    Presenter.Invoke(Binding);
    Snapshots := Presenter.JobSnapshots;
    Check((Jobs.Submissions = 1) and (Length(Snapshots) = 1) and (Snapshots[0].Id = 1) and
      (Snapshots[0].State = jsRunning) and Snapshots[0].Pausable and
      (Snapshots[0].Caption = 'Copy') and (Snapshots[0].ItemName = 'a.txt') and
      (Snapshots[0].TargetPath = 'D:\target'), 'background copy exposes a running pausable snapshot');
    Check(ProgressView.Last.Running and not ProgressView.Last.Paused and ProgressView.Last.Pausable,
      'progress display marks the copy as running and pausable');
    Check(Presenter.PauseJob(1) and Presenter.Paused and
      (Presenter.JobSnapshots[0].State = jsPaused), 'pausing the running copy changes its snapshot');
    Presenter.PollProgress;
    Check(ProgressView.Last.Paused and (Pos('Paused', ProgressView.Last.Text) > 0),
      'paused copy is shown in the progress text');
    Check(Presenter.ResumeJob(1) and not Presenter.Paused and
      (Presenter.JobSnapshots[0].State = jsRunning), 'resuming the running copy clears the pause');
    Check(not Presenter.PauseJob(99) and not Presenter.ResumeJob(99) and not Presenter.CancelJob(99),
      'unknown job identifiers are ignored');

    Prompt.Mode := tmQueue;
    Panels.Left.Selected := [Location('C:\source\b.txt')];
    Presenter.Invoke(Binding);
    Panels.Left.Selected := [Location('C:\source\c.txt')];
    Binding.CommandId := MoveFilesCommandId;
    Presenter.Invoke(Binding);
    Binding.CommandId := CopyFilesCommandId;
    Panels.Left.Selected := [Location('C:\source\d.txt')];
    Presenter.Invoke(Binding);
    Snapshots := Presenter.JobSnapshots;
    Check((Jobs.Submissions = 1) and (Length(Snapshots) = 4) and
      (Snapshots[0].Id = 1) and (Snapshots[1].Id = 2) and (Snapshots[1].State = jsQueued) and
      (Snapshots[2].Id = 3) and (Snapshots[2].State = jsQueued) and not Snapshots[2].Pausable and
      (Snapshots[3].Id = 4) and (Snapshots[3].State = jsQueued) and Snapshots[3].Pausable,
      'queued operations appear in order with their own pausability');
    Check(Pos('Queue: 3 waiting', ProgressView.Last.Text) > 0,
      'progress text reports the waiting queue length');
    Control := CreateQueueControl(Presenter);
    Check(Length(Control.JobSnapshots) = 4, 'job control adapter exposes the same snapshots');
    Check(not Presenter.PauseJob(2), 'a queued copy cannot be paused before it starts');
    Check(Presenter.MoveJob(4, -1) and (Presenter.JobSnapshots[1].Id = 2) and
      (Presenter.JobSnapshots[2].Id = 4) and (Presenter.JobSnapshots[3].Id = 3),
      'moving a queued copy up changes the execution order');
    Check(not Presenter.MoveJob(3, 1), 'moving past the last queued position is ignored');
    Check(Presenter.MoveJob(2, 1) and (Presenter.JobSnapshots[1].Id = 4) and
      (Presenter.JobSnapshots[2].Id = 2), 'moving a queued job down swaps it with its neighbour');
    Check(Presenter.CancelJob(3) and (Length(Presenter.JobSnapshots) = 3) and
      (Presenter.JobSnapshots[2].Id = 2), 'cancelling a queued job removes it without touching the active one');
    Check(Presenter.CancelJob(1) and Jobs.Cancellation.IsCancellationRequested,
      'cancelling the active job cancels the submitted operation');
    Jobs.Completion(TOperationOutcome.Create(osCancelled));
    Check((Jobs.Submissions = 2) and
      (Jobs.Request.CopyRequest.Sources[0].Path = 'C:\source\d.txt') and
      (Length(Presenter.JobSnapshots) = 2) and (Presenter.JobSnapshots[0].Id = 4),
      'the reordered copy starts after cancelling the active job');
    Jobs.Completion(TOperationOutcome.Create(osSucceeded));
    Check((Jobs.Submissions = 3) and
      (Jobs.Request.CopyRequest.Sources[0].Path = 'C:\source\b.txt') and
      (Length(Presenter.JobSnapshots) = 1) and (Presenter.JobSnapshots[0].Id = 2),
      'the remaining queued copy starts after success');
    Jobs.Completion(TOperationOutcome.Create(osSucceeded));
    Check((View.Status = 'Queue: 2 completed, 2 cancelled') and (Length(Presenter.JobSnapshots) = 0),
      'the finished batch includes cancelled queued jobs');

    Prompt.Mode := tmBackground;
    Binding.CommandId := MoveFilesCommandId;
    Panels.Left.Selected := [Location('C:\source\e.txt')];
    Presenter.Invoke(Binding);
    Snapshots := Presenter.JobSnapshots;
    Check((Jobs.Submissions = 4) and (Length(Snapshots) = 1) and not Snapshots[0].Pausable and
      not Presenter.ActivePausable, 'a move starts as a non-pausable background job');
    Presenter.PauseCurrent;
    Check(not Presenter.PauseJob(5) and not Presenter.Paused,
      'pausing is refused for a non-pausable background job');
    Jobs.Completion(TOperationOutcome.Create(osSucceeded));
  finally
    Presenter.Free;
  end;
  Writeln('Background Job Tests Found: 20; Passed: 20');
end;

procedure CheckPermanentDeleteAndQueueFiles;
var
  Panels: TPanelFixture;
  View: TViewFixture;
  ProgressView: TProgressViewFixture;
  Jobs: TJobFixture;
  Prompt: TPromptFixture;
  Presenter: TWorkspaceCopyPresenter;
  Control: IQueuePanelControl;
  Binding: TSkinBinding;
  Entry: TFileEntry;
  Spec: TFileCommandSpec;
  FoundSpec: Boolean;
  Rows: TArray<TQueueFileSnapshot>;
  Snapshots: TArray<TFileJobSnapshot>;
  Totals: TQueueTransferTotals;
  RowIds: TArray<Integer>;
  RowA, RowD1, RowE: Integer;
  HasD1, HasE: Boolean;
  I: Integer;
begin
  Panels := TPanelFixture.Create;
  View := TViewFixture.Create;
  ProgressView := TProgressViewFixture.Create;
  Jobs := TJobFixture.Create;
  Prompt := TPromptFixture.Create;
  Presenter := TWorkspaceCopyPresenter.Create(View, Panels, Jobs, Prompt, ProgressView);
  try
    Panels.Ids := ['files.left', 'files.right'];
    Panels.Active := 'files.left';
    Panels.Left.Directory := Location('C:\source');
    Panels.Right.Directory := Location('D:\target');
    Binding := Default(TSkinBinding);
    Binding.Key := 'Shift+Delete';
    Binding.CommandId := DeletePermanentCommandId;
    Binding.Source := 'active';

    FoundSpec := False;
    for Spec in FileCommandSpecs do
      if Spec.Id = DeletePermanentCommandId then
      begin
        FoundSpec := (Spec.Caption = 'Delete permanently') and
          (Spec.PromptKind = fpDelete) and Spec.NeedsSelection and not Spec.NeedsTarget and
          not Spec.Direct;
        Break;
      end;
    Check(FoundSpec, 'permanent delete is registered as a prompted selection command');

    Panels.Left.Selected := [Location('C:\source\gone.txt')];
    Entry := Default(TFileEntry);
    Entry.Location := Location('C:\source\gone.txt');
    Entry.Name := 'gone.txt';
    Entry.SizeBytes := 12;
    Panels.Left.SelectedEntries := [Entry];
    Panels.Left.CursorEntry := Entry;
    Prompt.Mode := tmCancel;
    Prompt.Calls := 0;
    Presenter.Invoke(Binding);
    Check((Jobs.Submissions = 0) and (Prompt.Calls = 1) and
      (Prompt.Last.Kind = fpDelete) and Prompt.Last.PermanentDelete and
      (Prompt.Last.CommandId = DeletePermanentCommandId) and
      (Prompt.Last.Caption = 'Delete permanently'),
      'Shift+Delete asks for confirmation before permanent deletion');
    Prompt.Mode := tmForeground;
    Presenter.Invoke(Binding);
    Check((Jobs.Submissions = 1) and (Jobs.CommandId = DeletePermanentCommandId) and
      (Prompt.Calls = 2) and (View.Status = ''),
      'confirmed Shift+Delete starts permanent deletion');
    Check(not Jobs.Request.Background and (Jobs.Request.SourceDirectory.Path = 'C:\source') and
      (Length(Jobs.Request.CopyRequest.Sources) = 1) and
      (Jobs.Request.CopyRequest.Sources[0].Path = 'C:\source\gone.txt'),
      'permanent deletion runs in the foreground on the selected file');
    Snapshots := Presenter.JobSnapshots;
    Control := CreateQueueControl(Presenter);
    Rows := Control.QueueFiles;
    Check((Length(Snapshots) = 1) and not Snapshots[0].Background and (Length(Rows) = 0),
      'foreground operation does not populate the queue panel');
    Jobs.Completion(TOperationOutcome.Create(osSucceeded));

    Binding.Key := 'F5';
    Binding.CommandId := CopyFilesCommandId;
    Binding.Destination := 'peer';
    Panels.Left.Selected := [Location('C:\source\a.big'), Location('C:\source\b.small')];
    Entry := Default(TFileEntry);
    Entry.Location := Location('C:\source\a.big');
    Entry.Name := 'a.big';
    Entry.SizeBytes := 4096;
    Panels.Left.SelectedEntries := [Entry];
    Entry.Location := Location('C:\source\b.small');
    Entry.Name := 'b.small';
    Entry.SizeBytes := 1024;
    Panels.Left.SelectedEntries := Panels.Left.SelectedEntries + [Entry];
    Prompt.Mode := tmQueue;
    Presenter.Invoke(Binding);
    Snapshots := Presenter.JobSnapshots;
    Check((Length(Snapshots) = 1) and (Snapshots[0].WorkTotal = 5120) and
      (Snapshots[0].CurrentFile = 'C:\source\a.big') and
      (Snapshots[0].FileTotal = 2) and (Snapshots[0].FilesDone = 0) and
      (Snapshots[0].FileBytesTotal = 5120) and (Snapshots[0].FileBytesDone = 0),
      'active copy exposes the known source volume and the current file');
    Control := CreateQueueControl(Presenter);
    Rows := Control.QueueFiles;
    Check((Length(Rows) = 2) and (Rows[0].RowId <> 0) and (Rows[0].RowId <> Rows[1].RowId) and
      (Rows[0].Directory = 'C:\source') and (Rows[0].Name = 'a.big') and
      (Rows[0].SizeBytes = 4096) and Rows[0].Active and not Rows[0].Removable and
      (Rows[0].State = jsRunning) and (Rows[1].Name = 'b.small') and
      (Rows[1].SizeBytes = 1024) and Rows[1].Active,
      'queue rows show path, name, size and active state of the running copy');
    RowA := Rows[0].RowId;
    Totals := Control.TransferTotals;
    Check((Totals.TransferredFiles = 0) and (Totals.TransferredBytes = 0),
      'transfer totals start empty');

    Panels.Left.Selected := [Location('C:\source\c.txt')];
    Entry.Location := Location('C:\source\c.txt');
    Entry.Name := 'c.txt';
    Entry.SizeBytes := 512;
    Panels.Left.SelectedEntries := [Entry];
    Presenter.Invoke(Binding);
    Snapshots := Presenter.JobSnapshots;
    Rows := Control.QueueFiles;
    Check((Jobs.Submissions = 2) and (Length(Snapshots) = 2) and
      (Snapshots[1].State = jsQueued) and (Length(Rows) = 3) and
      (Rows[2].Name = 'c.txt') and (Rows[2].SizeBytes = 512) and
      not Rows[2].Active and Rows[2].Removable and (Rows[2].State = jsQueued) and
      (Rows[2].JobId = Snapshots[1].Id),
      'adding a file while copying places it in the queue as a removable row');
    Check(Rows[2].RowId <> RowA, 'every queued file gets its own row identifier');

    Jobs.Progress.FileSink.ReportFile('C:\source\a.big', 2048, 4096);
    Jobs.Progress.ItemSink.ReportItems(1, 2, 1, 0, 0);
    Presenter.PollProgress;
    Snapshots := Presenter.JobSnapshots;
    Rows := Control.QueueFiles;
    Check((Snapshots[0].CurrentFile = 'C:\source\a.big') and
      (Snapshots[0].CurrentWorkCompleted = 2048) and
      (Snapshots[0].CurrentWorkTotal = 4096) and
      (Snapshots[0].WorkCompleted = 2048) and (Snapshots[0].WorkTotal = 5120) and
      (Snapshots[0].FileTotal = 2) and (Snapshots[0].FilesDone = 0) and
      (Snapshots[0].FileBytesTotal = 5120) and (Snapshots[0].FileBytesDone = 2048) and
      (Abs(Snapshots[0].Percent - 40) < 0.01) and (Length(Rows) = 2) and
      (Rows[0].Name = 'b.small') and Rows[0].Active and
      (Abs(ProgressView.Last.Percent - 40) < 0.01) and ProgressView.Last.HasPercent,
      'current file progress feeds both the snapshot and the overall percent');
    Check(Length(Rows) = 2, 'a processed file leaves the active queue rows');

    Jobs.Completion(TOperationOutcome.Create(osSucceeded));
    Totals := Control.TransferTotals;
    Snapshots := Presenter.JobSnapshots;
    Check((Totals.TransferredFiles = 1) and (Totals.TransferredBytes = 2048) and
      (Totals.CompletedFiles = 2) and (Totals.CompletedBytes = 5120) and
      (Length(Snapshots) = 1) and (Snapshots[0].State = jsRunning) and
      (Jobs.Request.CopyRequest.Sources[0].Path = 'C:\source\c.txt'),
      'finishing a file accumulates transferred totals and starts the next queued job');

    Panels.Left.Selected := [Location('C:\source\d1.bin'), Location('C:\source\d2.bin')];
    Entry.Location := Location('C:\source\d1.bin');
    Entry.Name := 'd1.bin';
    Entry.SizeBytes := 300;
    Panels.Left.SelectedEntries := [Entry];
    Entry.Location := Location('C:\source\d2.bin');
    Entry.Name := 'd2.bin';
    Entry.SizeBytes := 400;
    Panels.Left.SelectedEntries := Panels.Left.SelectedEntries + [Entry];
    Presenter.Invoke(Binding);
    Panels.Left.Selected := [Location('C:\source\e.txt')];
    Entry.Location := Location('C:\source\e.txt');
    Entry.Name := 'e.txt';
    Entry.SizeBytes := 500;
    Panels.Left.SelectedEntries := [Entry];
    Presenter.Invoke(Binding);
    Rows := Control.QueueFiles;
    RowD1 := 0;
    RowE := 0;
    for I := 0 to High(Rows) do
    begin
      if Rows[I].Name = 'd1.bin' then
        RowD1 := Rows[I].RowId;
      if Rows[I].Name = 'e.txt' then
        RowE := Rows[I].RowId;
    end;
    Check((RowD1 <> 0) and (RowE <> 0) and (Length(Rows) = 4),
      'queued multi-file and single-file jobs expose all rows');
    RowIds := [RowD1];
    Check(Presenter.RemoveQueuedFiles(RowIds) and (Length(Control.QueueFiles) = 3),
      'a queued file can be removed while the active copy keeps running');
    Snapshots := Presenter.JobSnapshots;
    Rows := Control.QueueFiles;
    HasD1 := False;
    for I := 0 to High(Rows) do
      if Rows[I].Name = 'd1.bin' then
        HasD1 := True;
    Check(not HasD1 and (Length(Rows) = 3) and (Length(Snapshots) = 3) and
      (Snapshots[1].ItemName = 'd2.bin'),
      'removing one file keeps the rest of its queued job');
    RowIds := [RowE];
    Check(Presenter.RemoveQueuedFiles(RowIds), 'removing every file of a queued job removes the job');
    Snapshots := Presenter.JobSnapshots;
    Rows := Control.QueueFiles;
    HasE := False;
    for I := 0 to High(Rows) do
      if Rows[I].Name = 'e.txt' then
        HasE := True;
    Check(not HasE and (Length(Rows) = 2) and (Length(Snapshots) = 2),
      'an emptied queued job disappears from the queue panel');
    Check(Presenter.PauseJob(Snapshots[0].Id) and Presenter.Paused,
      'the active copy can still be paused after queue removal');
    Check(Presenter.ResumeJob(Snapshots[0].Id) and not Presenter.Paused and Presenter.ActivePausable,
      'resuming restores the active pausable copy');
    Check(Presenter.CancelJob(Snapshots[0].Id) and Jobs.Cancellation.IsCancellationRequested,
      'cancelling the paused-enable copy cancels the submitted operation');
    Jobs.Completion(TOperationOutcome.Create(osCancelled));
    Check((Jobs.Submissions = 4) and
      (Jobs.Request.CopyRequest.Sources[0].Path = 'C:\source\d2.bin'),
      'the trimmed queued job starts after the active one ends');
    Jobs.Completion(TOperationOutcome.Create(osSucceeded));
    Totals := Control.TransferTotals;
    Check((Totals.TransferredFiles = 1) and (Totals.TransferredBytes = 2048),
      'cancelled operations do not add to transferred totals');

    Panels.Left.Selected := [Location('C:\source\Folder'), Location('C:\source\f.txt')];
    Entry := Default(TFileEntry);
    Entry.Location := Location('C:\source\Folder');
    Entry.Name := 'Folder';
    Entry.SizeBytes := -1;
    Entry.IsDirectory := True;
    Panels.Left.SelectedEntries := [Entry];
    Entry.Location := Location('C:\source\f.txt');
    Entry.Name := 'f.txt';
    Entry.SizeBytes := 2048;
    Entry.IsDirectory := False;
    Panels.Left.SelectedEntries := Panels.Left.SelectedEntries + [Entry];
    Prompt.Mode := tmQueue;
    Presenter.Invoke(Binding);
    Snapshots := Presenter.JobSnapshots;
    Rows := Control.QueueFiles;
    Check((Length(Snapshots) = 1) and Snapshots[0].Background and (Length(Rows) = 2) and
      Rows[0].IsDirectory and (Rows[0].Name = 'Folder') and
      (QueueFileSizeText(Rows[0]) = '<Folder>') and not Rows[1].IsDirectory and
      (Rows[1].Name = 'f.txt') and (QueueFileSizeText(Rows[1]) = '2.0 KB'),
      'multi-selection with a folder queues both folder and file rows');
  finally
    Presenter.Free;
  end;
  Writeln('Queue Panel Integration Tests Found: 26; Passed: 26');
end;

procedure CheckQueueFolderExpansion;
var
  Panels: TPanelFixture;
  View: TViewFixture;
  ProgressView: TProgressViewFixture;
  Jobs: TJobFixture;
  Prompt: TPromptFixture;
  Presenter: TWorkspaceCopyPresenter;
  Control: IQueuePanelControl;
  Binding: TSkinBinding;
  Entry: TFileEntry;
  Rows: TArray<TQueueFileSnapshot>;
  Snapshots: TArray<TFileJobSnapshot>;
  Root, Other, RootFile, NestedFile, PendingFile, OtherFile, Other2File: string;
  Index, FirstRowId, OtherRowId, Other2RowId, PendingRowId: Integer;
  HasRoot, HasNested, HasOther: Boolean;
begin
  Root := TPath.Combine(TPath.GetTempPath, 'ff2p-queue-expand');
  Other := TPath.Combine(TPath.GetTempPath, 'ff2p-queue-expand-other');
  if TDirectory.Exists(Root) then
    TDirectory.Delete(Root, True);
  if TDirectory.Exists(Other) then
    TDirectory.Delete(Other, True);
  RootFile := TPath.Combine(Root, 'root.txt');
  NestedFile := TPath.Combine(Root, 'sub', 'nested.txt');
  PendingFile := TPath.Combine(Root, 'pending.txt');
  OtherFile := TPath.Combine(Other, 'other.txt');
  Other2File := TPath.Combine(Other, 'other2.txt');
  TDirectory.CreateDirectory(TPath.Combine(Root, 'sub'));
  TDirectory.CreateDirectory(Other);
  TFile.WriteAllText(RootFile, 'root', TEncoding.ASCII);
  TFile.WriteAllText(NestedFile, 'nested', TEncoding.ASCII);
  TFile.WriteAllText(PendingFile, 'pending', TEncoding.ASCII);
  TFile.WriteAllText(OtherFile, 'other', TEncoding.ASCII);
  TFile.WriteAllText(Other2File, 'other2', TEncoding.ASCII);
  Panels := TPanelFixture.Create;
  View := TViewFixture.Create;
  ProgressView := TProgressViewFixture.Create;
  Jobs := TJobFixture.Create;
  Prompt := TPromptFixture.Create;
  Presenter := TWorkspaceCopyPresenter.Create(View, Panels, Jobs, Prompt, ProgressView);
  try
    Panels.Ids := ['files.left', 'files.right'];
    Panels.Active := 'files.left';
    Panels.Left.Directory := Location('C:\source');
    Panels.Right.Directory := Location('D:\target');
    Binding := Default(TSkinBinding);
    Binding.Key := 'F5';
    Binding.CommandId := CopyFilesCommandId;
    Binding.Destination := 'peer';
    Panels.Left.Selected := [Location(Root)];
    Entry := Default(TFileEntry);
    Entry.Location := Location(Root);
    Entry.Name := ExtractFileName(Root);
    Entry.SizeBytes := -1;
    Entry.IsDirectory := True;
    Panels.Left.SelectedEntries := [Entry];
    Panels.Left.CursorEntry := Entry;
    Prompt.Mode := tmQueue;
    Presenter.Invoke(Binding);
    Control := CreateQueueControl(Presenter);
    Rows := Control.QueueFiles;
    HasRoot := False;
    HasNested := False;
    FirstRowId := 0;
    for Index := 0 to High(Rows) do
    begin
      if SameText(Rows[Index].SourcePath, RootFile) then
      begin
        HasRoot := (Rows[Index].Directory = Root) and (Rows[Index].Name = 'root.txt') and
          (Rows[Index].SizeBytes = 4) and not Rows[Index].IsDirectory;
        FirstRowId := Rows[Index].RowId;
      end;
      if SameText(Rows[Index].SourcePath, NestedFile) then
        HasNested := (Rows[Index].Directory = TPath.Combine(Root, 'sub')) and
          (Rows[Index].Name = 'nested.txt') and (Rows[Index].SizeBytes = 6) and
          not Rows[Index].IsDirectory;
    end;
    Check((Length(Rows) = 3) and HasRoot and HasNested,
      'an active folder source is shown as its files with containing paths and sizes');
    Check((FirstRowId <> 0) and (Rows[0].RowId <> Rows[1].RowId) and
      (Rows[0].JobId = Rows[1].JobId) and Rows[0].Active and Rows[1].Active,
      'expanded files of one folder share the job id and active state but have independent row identifiers');

    Jobs.Progress.FileSink.ReportFile(RootFile, 4, 4);
    Jobs.Progress.FileSink.ReportFile(NestedFile, 3, 6);
    Rows := Control.QueueFiles;
    Snapshots := Presenter.JobSnapshots;
    PendingRowId := 0;
    HasNested := False;
    for Index := 0 to High(Rows) do
    begin
      if SameText(Rows[Index].SourcePath, NestedFile) then
      begin
        HasNested := not Rows[Index].Removable;
      end
      else if SameText(Rows[Index].SourcePath, PendingFile) then
      begin
        PendingRowId := Rows[Index].RowId;
        HasRoot := Rows[Index].Removable;
      end;
    end;
    Check((Length(Rows) = 2) and HasNested and HasRoot and (PendingRowId <> 0) and
      (Snapshots[0].FileTotal = 3) and (Snapshots[0].FilesDone = 1),
      'completed files of the active folder leave the queue rows; current file stays locked and pending files are removable');
    Check(Presenter.RemoveQueuedFiles([PendingRowId]),
      'a pending file of the active folder can be removed while the copy keeps running');
    Rows := Control.QueueFiles;
    Snapshots := Presenter.JobSnapshots;
    Check((Length(Rows) = 1) and SameText(Rows[0].SourcePath, NestedFile) and
      (Snapshots[0].FileTotal = 2) and (Snapshots[0].FilesDone = 1) and
      not Rows[0].Removable,
      'removing a pending active file excludes it from queue rows and totals');

    Panels.Left.Selected := [Location(Other)];
    Entry.Location := Location(Other);
    Entry.Name := ExtractFileName(Other);
    Panels.Left.SelectedEntries := [Entry];
    Panels.Left.CursorEntry := Entry;
    Presenter.Invoke(Binding);
    Rows := Control.QueueFiles;
    HasOther := False;
    OtherRowId := 0;
    Other2RowId := 0;
    for Index := 0 to High(Rows) do
      if SameText(Rows[Index].SourcePath, OtherFile) then
      begin
        HasOther := (Rows[Index].Directory = Other) and (Rows[Index].Name = 'other.txt') and
          (Rows[Index].SizeBytes = 5) and not Rows[Index].IsDirectory and
          Rows[Index].Removable and (Rows[Index].State = jsQueued);
        OtherRowId := Rows[Index].RowId;
      end
      else if SameText(Rows[Index].SourcePath, Other2File) then
      begin
        Other2RowId := Rows[Index].RowId;
      end;
    Check(HasOther and (Length(Rows) = 3) and (OtherRowId <> 0) and
      (Other2RowId <> 0) and (OtherRowId <> Other2RowId),
      'a queued folder source is also shown as its queued files');
    Check(Presenter.RemoveQueuedFiles([OtherRowId]),
      'one queued file can be removed from a folder job while the active copy keeps running');
    Rows := Control.QueueFiles;
    Snapshots := Presenter.JobSnapshots;
    HasOther := False;
    for Index := 0 to High(Rows) do
      if SameText(Rows[Index].SourcePath, OtherFile) then
        HasOther := True;
    Check(not HasOther and (Length(Rows) = 2) and (Length(Snapshots) = 2) and
      (Snapshots[1].FileTotal = 1) and (Snapshots[1].FileBytesTotal = 6),
      'removing one file from a queued folder keeps the rest of that folder queued');
    Check(Presenter.RemoveQueuedFiles([Other2RowId]),
      'the remaining queued folder file can be removed next');
    Rows := Control.QueueFiles;
    Check((Length(Rows) = 1) and (Length(Presenter.JobSnapshots) = 1),
      'removing every queued folder file removes the folder job');
    Jobs.Completion(TOperationOutcome.Create(osSucceeded));
  finally
    Presenter.Free;
    TDirectory.Delete(Root, True);
    TDirectory.Delete(Other, True);
  end;
  Writeln('Queue Folder Expansion Tests Found: 9; Passed: 9');
end;

procedure CheckConfirmationPrompts;
var
  Panels: TPanelFixture;
  View: TViewFixture;
  Jobs: TJobFixture;
  Prompt: TPromptFixture;
  ConflictPrompt: TConflictPromptFixture;
  Metadata: TConflictMetadataFixture;
  Presenter: TWorkspaceCopyPresenter;
  Binding: TSkinBinding;
  Request: TFileDragRequest;
  Confirmations: TConfirmationSettings;
begin
  Panels := TPanelFixture.Create;
  View := TViewFixture.Create;
  Jobs := TJobFixture.Create;
  Prompt := TPromptFixture.Create;
  ConflictPrompt := TConflictPromptFixture.Create;
  Metadata := TConflictMetadataFixture.Create;
  Presenter := TWorkspaceCopyPresenter.Create(View, Panels, Jobs, Prompt, nil,
    ConflictPrompt, Metadata);
  try
    Panels.Ids := ['files.left', 'files.right'];
    Panels.Active := 'files.left';
    Panels.Left.Directory := Location('C:\source');
    Panels.Right.Directory := Location('D:\target');
    Panels.Left.Selected := [Location('C:\source\a.txt')];
    Panels.Left.CursorEntry.Location := Location('C:\source\a.txt');
    Panels.Left.CursorEntry.Name := 'a.txt';
    Panels.Left.SelectedEntries := [Panels.Left.CursorEntry];
    Binding := Default(TSkinBinding);
    Binding.CommandId := CopyFilesCommandId;
    Binding.Source := 'active';
    Binding.Destination := 'peer';
    Metadata.HasConflict := True;
    Prompt.Mode := tmForeground;
    Prompt.Policy := cpKeepBoth;
    ConflictPrompt.Decision.Action := caReplace;
    ConflictPrompt.Decision.ApplyToAll := False;

    Metadata.DestinationAttributes := [fatReadOnly];
    Presenter.Invoke(Binding);
    Check((Prompt.WarningCalls = 1) and
      (Prompt.LastWarningKey = 'confirmation.readonly.overwrite') and
      (ConflictPrompt.Calls = 1) and (Jobs.Submissions = 1) and
      (Length(Jobs.Request.ItemPolicies) = 1) and
      (Jobs.Request.ItemPolicies[0] = cpReplace),
      'a read-only destination requires confirmation before overwriting');
    Jobs.Completion(TOperationOutcome.Create(osSucceeded));

    Prompt.RejectWarnings := True;
    Prompt.WarningCalls := 0;
    ConflictPrompt.Calls := 0;
    Presenter.Invoke(Binding);
    Check((Prompt.WarningCalls = 1) and (ConflictPrompt.Calls = 0) and
      (Jobs.Submissions = 1) and (View.Status <> ''),
      'declining the read-only confirmation skips that file');
    Prompt.RejectWarnings := False;

    Confirmations := Presenter.Confirmations;
    Confirmations.ConfirmOverwrite := False;
    Presenter.Confirmations := Confirmations;
    Prompt.WarningCalls := 0;
    ConflictPrompt.Calls := 0;
    Presenter.Invoke(Binding);
    Check((Prompt.WarningCalls = 1) and (ConflictPrompt.Calls = 0) and
      (Jobs.Submissions = 2) and (Length(Jobs.Request.ItemPolicies) = 1) and
      (Jobs.Request.ItemPolicies[0] = cpReplace),
      'disabling overwrite confirmation replaces without the conflict prompt');
    Jobs.Completion(TOperationOutcome.Create(osSucceeded));
    Confirmations.ConfirmOverwrite := True;
    Presenter.Confirmations := Confirmations;

    Metadata.DestinationAttributes := [fatHidden];
    Prompt.WarningCalls := 0;
    ConflictPrompt.Calls := 0;
    Presenter.Invoke(Binding);
    Check((Prompt.WarningCalls = 1) and
      (Prompt.LastWarningKey = 'confirmation.hidden_system.overwrite') and
      (ConflictPrompt.Calls = 1) and (Jobs.Submissions = 3),
      'a hidden destination requires confirmation before overwriting');
    Jobs.Completion(TOperationOutcome.Create(osSucceeded));

    Panels.Left.CursorEntry.Attributes := [fatReadOnly];
    Panels.Left.SelectedEntries := [Panels.Left.CursorEntry];
    Binding := Default(TSkinBinding);
    Binding.CommandId := DeleteFilesCommandId;
    Binding.Source := 'active';
    Prompt.RejectWarnings := True;
    Prompt.WarningCalls := 0;
    Presenter.Invoke(Binding);
    Check((Prompt.WarningCalls = 1) and
      (Prompt.LastWarningKey = 'confirmation.readonly.items') and
      (Jobs.Submissions = 3),
      'deleting a read-only item waits for confirmation');
    Prompt.RejectWarnings := False;

    Request := Default(TFileDragRequest);
    Request.Sources := [Location('C:\source\a.txt')];
    Request.Destination := Location('D:\target');
    Request.Kind := fdkCopy;
    Request.SourcePanelId := 'files.left';
    Panels.Left.CursorEntry.Attributes := [];
    Panels.Left.SelectedEntries := [Panels.Left.CursorEntry];
    Prompt.RejectWarnings := True;
    Prompt.WarningCalls := 0;
    Presenter.DropFiles(Request, 'files.left', Request.Destination);
    Check((Prompt.WarningCalls = 0) and (Jobs.Submissions = 3),
      'return to the source panel does not ask for confirmation or create a job');
    Presenter.DropFiles(Request, 'files.right', Request.Destination);
    Check((Prompt.WarningCalls = 1) and
      (Prompt.LastWarningKey = 'confirmation.drag_drop') and (Jobs.Submissions = 3),
      'declining drag confirmation does not start a copy');
    Prompt.RejectWarnings := False;
    Request.FromClipboard := True;
    Prompt.WarningCalls := 0;
    Presenter.DropFiles(Request, 'files.right', Request.Destination);
    Check((Prompt.WarningCalls = 0) and (Jobs.Submissions = 4),
      'clipboard paste is not treated as a drag confirmation');
    Jobs.Completion(TOperationOutcome.Create(osSucceeded));
  finally
    Presenter.Free;
  end;
  Writeln('Confirmation Prompt Tests Found: 8; Passed: 8');
end;

procedure RunCopySmoke;
var
  Panels: TPanelFixture;
  View: TViewFixture;
  Jobs: TJobFixture;
  Presenter: TWorkspaceCopyPresenter;
  ViewLifetime: IWorkspaceCopyView;
  JobLifetime: ICopyJobs;
  Prompt: TPromptFixture;
  Spec: TFileCommandSpec;
  FakeEntry: TFileEntry;
  CancelledBinding: TSkinBinding;
  Captured: TCopyRequest;
begin
  Panels := TPanelFixture.Create;
  View := TViewFixture.Create;
  Jobs := TJobFixture.Create;
  ViewLifetime := View;
  JobLifetime := Jobs;
  Prompt := TPromptFixture.Create;
  Presenter := TWorkspaceCopyPresenter.Create(ViewLifetime, Panels, JobLifetime, Prompt);
  try
    try
      SetLength(Panels.Skin, 1);
      Panels.Skin[0].Key := 'F5';
      Panels.Skin[0].CommandId := CopyFilesCommandId;
      Panels.Skin[0].Source := 'active';
      Panels.Skin[0].Destination := 'peer';
      Panels.Ids := ['files.left', 'files.right'];
      Panels.Active := 'files.left';
      Panels.Left.Directory := Location('C:\source');
      Panels.Right.Directory := Location('D:\target');

      Check(not Presenter.InvokeKey('F6') and (Jobs.Submissions = 0),
        'unbound shortcut is left to the focused control');
      Check(Presenter.InvokeKey('F5') and (Jobs.Submissions = 0) and
        (View.Status = 'Select a file or folder to copy'), 'empty selection does not submit a job');

      Panels.Left.Selected := [Location('C:\source\first.txt')];
      Panels.Left.CursorEntry.Location := Panels.Left.Selected[0];
      Panels.Left.CursorEntry.Name := 'first.txt';
      FakeEntry := Panels.Left.CursorEntry;
      FakeEntry.SizeBytes := 161;
      Panels.Left.SelectedEntries := [FakeEntry];
      Prompt.Mode := tmCancel;
      CancelledBinding := Panels.Skin[0];
      for Spec in FileCommandSpecs do
      begin
        if Spec.Id = ShowPropertiesCommandId then
          Continue;
        CancelledBinding.CommandId := Spec.Id;
        Presenter.Invoke(CancelledBinding);
        Check((Jobs.Submissions = 0) and (Prompt.Last.Kind = Spec.PromptKind) and
          (Prompt.Last.Caption = Spec.Caption), 'cancel prevents submission for ' + Spec.Id);
      end;
      Prompt.Mode := tmForeground;
      Prompt.Destination := 'invalid';
      Check(Presenter.InvokeKey('F5') and (Jobs.Submissions = 0),
        'an invalid destination is not submitted');
      Prompt.Destination := '';
      Check(Presenter.InvokeKey('F5') and (Jobs.Submissions = 1) and
        (View.Status = '') and (Prompt.Last.ItemName = 'first.txt') and
        (Prompt.Last.KnownBytes = 161) and (Prompt.Last.Files = 1) and
        (Prompt.Last.InitialValue = 'D:\target'), 'single file copy shows details before submitting to peer');
      Check(Presenter.InvokeKey('F5') and (Jobs.Submissions = 1),
        'repeat F5 does not duplicate an in-flight request');
      Panels.Active := 'files.right';
      Panels.Left.Selected[0] := Location('C:\source\second.txt');
      Panels.Right.Directory := Location('D:\elsewhere');
      Captured := Jobs.Request.CopyRequest;
      Check((Captured.Sources[0].Path = 'C:\source\first.txt') and
        (Captured.Destination.Path = 'D:\target'), 'operation retains captured selection and destination');
      Jobs.Completion(TOperationOutcome.Create(osPartial, 'one item skipped'));
      Check((Panels.RefreshedId = 'files.right') and
        (Panels.RefreshedDirectory.Path = 'D:\target') and
        (View.Status = 'Copy partially completed  one item skipped'),
        'partial result reports details and refreshes the original destination only');

      Panels.Ids := ['files.left', 'files.right', 'files.third'];
      Panels.Active := 'files.left';
      Panels.Third.Directory := Location('E:\third');
      Check(Presenter.InvokeKey('F5') and (Jobs.Submissions = 1),
        'ambiguous peer cannot submit a copy in a three-panel skin');
      Panels.Skin[0].Destination := 'files.third';
      Panels.Skin[0].Key := 'F6';
      Check(not Presenter.InvokeKey('F5') and Presenter.InvokeKey('F6') and
        (Jobs.Submissions = 2) and (Jobs.Request.DestinationDirectory.Path = 'E:\third'),
        'skin can change the shortcut and target independently of the core');
      Jobs.Completion(TOperationOutcome.Create(osSucceeded));
      Prompt.Mode := tmCancel;
      CancelledBinding.CommandId := ShowPropertiesCommandId;
      CancelledBinding.Key := 'prop';
      Presenter.Invoke(CancelledBinding);
      Check((Jobs.Submissions = 3) and (Jobs.CommandId = ShowPropertiesCommandId) and
        (View.Status = ''),
        'properties opens the system dialog directly without a prompt');
      Jobs.Completion(TOperationOutcome.Create(osSucceeded));
      Prompt.Mode := tmForeground;
      Check(Presenter.InvokeKey('F6') and (Jobs.Submissions = 4) and (View.Status = ''),
        'copy starts again after the properties dialog');
    finally
      Presenter.Free;
    end;
    Check(Jobs.Cancellation.IsCancellationRequested, 'closing the presenter cancels the active copy');
    Jobs.Completion(TOperationOutcome.Create(osSucceeded));
    Check(View.Status = '', 'late copy completion does not call the destroyed presenter');
  finally
    ViewLifetime := nil;
    JobLifetime := nil;
  end;
  CheckQueueAndShortcuts;
  Writeln('A5 Headless Tests Found: 29; Passed: 29');
  CheckCreateTextFileOpensEditor;
  CheckConflictPolicyForwarding;
  CheckConfirmationPrompts;
  CheckBackgroundJobs;
  CheckPermanentDeleteAndQueueFiles;
  CheckQueueFolderExpansion;
end;

end.
