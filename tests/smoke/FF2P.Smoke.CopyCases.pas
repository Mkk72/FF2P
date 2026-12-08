unit FF2P.Smoke.CopyCases;

interface

uses
  System.SysUtils,
  FF2P.Core.FilePorts,
  FF2P.Core.FileCommands,
  FF2P.Core.FileCommandContext,
  FF2P.Core.Operations,
  FF2P.Presentation.Copy,
  FF2P.Presentation.Skin;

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

  TJobFixture = class(TInterfacedObject, ICopyJobs)
  public
    Submissions: Integer;
    CommandId: string;
    Request: TFileCommandContext;
    Cancellation: IOperationCancellation;
    Completion: TCopyCompletion;
    procedure Submit(const ACommandId: string; const ARequest: TFileCommandContext;
      const ACancellation: IOperationCancellation; const ACompleted: TCopyCompletion;
    const AProgress: IFileJobProgress);
  end;

  TPromptFixture = class(TInterfacedObject, IFileCommandPrompt)
  public
    Mode: TTransferMode;
    Last: TFileConfirmation;
    Destination: string;
    function Confirm(const ARequest: TFileConfirmation): TFileDecision;
  end;

function TPromptFixture.Confirm(const ARequest: TFileConfirmation): TFileDecision;
begin
  Last := ARequest;
  Result.Mode := Mode;
  Result.Value := ARequest.InitialValue;
  if (ARequest.Kind = fpTransfer) and (Destination <> '') then
    Result.Value := Destination;
  if ARequest.Kind = fpName then
    Result.Value := 'new-name';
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

procedure TJobFixture.Submit(const ACommandId: string; const ARequest: TFileCommandContext;
  const ACancellation: IOperationCancellation; const ACompleted: TCopyCompletion;
    const AProgress: IFileJobProgress);
begin
  CommandId := ACommandId;
  Inc(Submissions);
  Request := ARequest;
  Cancellation := ACancellation;
  Completion := ACompleted;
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
        (View.Status = 'Copying...') and (Prompt.Last.ItemName = 'first.txt') and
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
    finally
      Presenter.Free;
    end;
    Check(Jobs.Cancellation.IsCancellationRequested, 'closing the presenter cancels the active copy');
    Jobs.Completion(TOperationOutcome.Create(osSucceeded));
    Check(View.Status = 'Copying...', 'late copy completion does not call the destroyed presenter');
  finally
    ViewLifetime := nil;
    JobLifetime := nil;
  end;
  CheckQueueAndShortcuts;
  Writeln('A5 Headless Tests Found: 27; Passed: 27');
end;

end.
