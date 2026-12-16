unit FF2P.Smoke.JobManagerCases;

interface

procedure RunJobManagerSmoke;

implementation

uses
  System.SysUtils,
  FF2P.Core.Operations,
  FF2P.Presentation.Cancellation,
  FF2P.Presentation.JobManager;

type
  TQueueViewFixture = class(TInterfacedObject, IQueuePanelView)
  public
    State: TQueuePanelState;
    Shows: Integer;
    procedure ShowQueue(const AState: TQueuePanelState);
  end;

  TQueueControlFixture = class(TInterfacedObject, IQueuePanelControl)
  public
    Files: TArray<TQueueFileSnapshot>;
    Jobs: TArray<TFileJobSnapshot>;
    Totals: TQueueTransferTotals;
    PausedId, ResumedId, CancelledId: Integer;
    LastRemoved: TArray<Integer>;
    RemoveCalls: Integer;
    function JobSnapshots: TArray<TFileJobSnapshot>;
    function QueueFiles: TArray<TQueueFileSnapshot>;
    function TransferTotals: TQueueTransferTotals;
    function PauseJob(AId: Integer): Boolean;
    function ResumeJob(AId: Integer): Boolean;
    function CancelJob(AId: Integer): Boolean;
    function RemoveQueuedFiles(const ARowIds: TArray<Integer>): Boolean;
  end;

procedure TQueueViewFixture.ShowQueue(const AState: TQueuePanelState);
begin
  State := AState;
  Inc(Shows);
end;

function TQueueControlFixture.JobSnapshots: TArray<TFileJobSnapshot>;
begin
  Result := Jobs;
end;

function TQueueControlFixture.QueueFiles: TArray<TQueueFileSnapshot>;
begin
  Result := Files;
end;

function TQueueControlFixture.TransferTotals: TQueueTransferTotals;
begin
  Result := Totals;
end;

function TQueueControlFixture.PauseJob(AId: Integer): Boolean;
var
  Index: Integer;
begin
  PausedId := AId;
  Result := False;
  for Index := 0 to High(Jobs) do
    if (Jobs[Index].Id = AId) and (Jobs[Index].State = jsRunning) and Jobs[Index].Pausable then
    begin
      Jobs[Index].State := jsPaused;
      Result := True;
    end;
  for Index := 0 to High(Files) do
    if Files[Index].JobId = AId then
      Files[Index].State := jsPaused;
end;

function TQueueControlFixture.ResumeJob(AId: Integer): Boolean;
var
  Index: Integer;
begin
  ResumedId := AId;
  Result := False;
  for Index := 0 to High(Jobs) do
    if (Jobs[Index].Id = AId) and (Jobs[Index].State = jsPaused) then
    begin
      Jobs[Index].State := jsRunning;
      Result := True;
    end;
  for Index := 0 to High(Files) do
    if Files[Index].JobId = AId then
      Files[Index].State := jsRunning;
end;

function TQueueControlFixture.CancelJob(AId: Integer): Boolean;
var
  JobIndex, FileIndex, Target: Integer;
begin
  CancelledId := AId;
  Result := False;
  for JobIndex := 0 to High(Jobs) do
    if Jobs[JobIndex].Id = AId then
    begin
      for Target := JobIndex to High(Jobs) - 1 do
        Jobs[Target] := Jobs[Target + 1];
      SetLength(Jobs, Length(Jobs) - 1);
      Result := True;
      Break;
    end;
  for FileIndex := High(Files) downto 0 do
    if Files[FileIndex].JobId = AId then
    begin
      for Target := FileIndex to High(Files) - 1 do
        Files[Target] := Files[Target + 1];
      SetLength(Files, Length(Files) - 1);
    end;
end;

function TQueueControlFixture.RemoveQueuedFiles(const ARowIds: TArray<Integer>): Boolean;
var
  FileIndex, Target, IdIndex: Integer;
  Remove: Boolean;
begin
  Inc(RemoveCalls);
  LastRemoved := ARowIds;
  Result := False;
  for FileIndex := High(Files) downto 0 do
  begin
    Remove := False;
    for IdIndex := 0 to High(ARowIds) do
      if Files[FileIndex].RowId = ARowIds[IdIndex] then
      begin
        Remove := True;
        Break;
      end;
    if not Remove then
      Continue;
    for Target := FileIndex to High(Files) - 1 do
      Files[Target] := Files[Target + 1];
    SetLength(Files, Length(Files) - 1);
    Result := True;
  end;
end;

function Snapshot(AId: Integer; AState: TFileJobState; APausable: Boolean;
  const ACaption, AItem: string): TFileJobSnapshot;
begin
  Result := Default(TFileJobSnapshot);
  Result.Id := AId;
  Result.State := AState;
  Result.Pausable := APausable;
  Result.Caption := ACaption;
  Result.ItemName := AItem;
  Result.TargetPath := 'D:\target';
  Result.Background := True;
end;

function QueueFile(ARowId, AJobId: Integer; const ADirectory, AName: string;
  ASize: Int64; AActive, ARemovable: Boolean; AState: TFileJobState): TQueueFileSnapshot;
begin
  Result := Default(TQueueFileSnapshot);
  Result.RowId := ARowId;
  Result.JobId := AJobId;
  Result.Directory := ADirectory;
  Result.SourcePath := ADirectory + '\' + AName;
  Result.Name := AName;
  Result.SizeBytes := ASize;
  Result.Active := AActive;
  Result.Removable := ARemovable;
  Result.State := AState;
end;

procedure Check(ACondition: Boolean; const AScenario: string);
begin
  if not ACondition then
    raise Exception.Create('FAIL: ' + AScenario);
  Writeln('PASS: ', AScenario);
end;

procedure CheckCancellationPause;
var
  Source: TCancellationSource;
  PauseControl: IOperationPause;
begin
  Source := TCancellationSource.Create;
  Check(not Source.IsPaused and not Source.IsCancellationRequested,
    'cancellation source starts active');
  Source.Pause;
  Check(Source.IsPaused and not Source.IsCancellationRequested,
    'pause blocks without cancelling');
  Source.Resume;
  Check(not Source.IsPaused, 'resume clears pause');
  Check(Supports(Source, IOperationPause, PauseControl), 'source exposes an operation pause control');
  PauseControl.Pause;
  Check(Source.IsPaused, 'operation pause control reaches the source');
  Source.Cancel;
  Check(Source.IsCancellationRequested and not Source.IsPaused,
    'cancel clears a paused source');
  Source.Pause;
  Check(not Source.IsPaused, 'a cancelled source cannot be paused again');
end;

procedure CheckSummaryAndProgress;
var
  View: TQueueViewFixture;
  Control: TQueueControlFixture;
  Presenter: TQueuePanelPresenter;
  Active: TFileJobSnapshot;
begin
  View := TQueueViewFixture.Create;
  Control := TQueueControlFixture.Create;
  Active := Snapshot(1, jsRunning, True, 'Copy', 'a.bin');
  Active.Running := 'Copying...';
  Active.Processed := 2;
  Active.Total := 4;
  Active.Succeeded := 2;
  Active.WorkCompleted := 500;
  Active.WorkTotal := 4000;
  Active.CurrentFile := 'C:\src\a.bin';
  Active.CurrentWorkCompleted := 500;
  Active.CurrentWorkTotal := 1000;
  Active.SpeedBytesPerSecond := 1000;
  Control.Jobs := [Active];
  Control.Totals.TransferredFiles := 1;
  Control.Totals.TransferredBytes := 100;
  Control.Files := [
    QueueFile(11, 1, 'C:\src', 'a.bin', 1000, True, False, jsRunning),
    QueueFile(12, 2, 'C:\src', 'b.bin', 2000, False, True, jsQueued),
    QueueFile(13, 2, 'C:\src', 'c.bin', 3000, False, True, jsQueued)
  ];
  Presenter := TQueuePanelPresenter.Create(View, Control);
  try
    Check(View.Shows = 1, 'creating the queue presenter shows the state immediately');
    Check(Presenter.State.Visible and Presenter.State.HasActive and
      not Presenter.State.Paused and Presenter.State.Pausable and
      (Presenter.State.ActiveCaption = 'Copy') and
      (Presenter.State.CurrentFileName = 'C:\src\a.bin'),
      'active job marks the queue panel visible and names the current file');
    Check(Presenter.State.HasActivePercent and
      (Abs(Presenter.State.ActivePercent - 12.5) < 0.01) and
      Presenter.State.HasCurrentFilePercent and
      (Abs(Presenter.State.CurrentFilePercent - 50) < 0.01),
      'active and current file percentages are derived from reported work');
    Check((Presenter.State.Summary.TransferredCount = 3) and
      (Presenter.State.Summary.TransferredBytes = 600) and
      (Presenter.State.Summary.RemainingCount = 3) and
      (Presenter.State.Summary.RemainingBytes = 5500) and
      Presenter.State.Summary.HasEstimate and
      (Abs(Presenter.State.Summary.EstimatedSeconds - 5.5) < 0.01),
      'summary totals combine finished batch totals with the active job');
    Check((Presenter.State.SummaryText =
      'Selected: 0 (0 B)   Transferred: 3 (600 B)   Remaining: 3 (5.4 KB)   ETA: 00:00:06'),
      'summary text reports selected, transferred, remaining and estimated time');
    Check(Presenter.State.StatusText =
      'Copying...   2 processed, 2 left (2 done, 0 skipped, 0 failed)   0.0 MB/s',
      'active job status carries caption, processed counters and speed');
    Check((Presenter.State.CursorIndex = 0) and
      (Length(Presenter.State.Selected) = 3) and not Presenter.State.Selected[0],
      'queue starts with the cursor on the first file and no selection');
  finally
    Presenter.Free;
  end;
end;

procedure CheckSelectionAndDelete;
var
  View: TQueueViewFixture;
  Control: TQueueControlFixture;
  Presenter: TQueuePanelPresenter;
  Active: TFileJobSnapshot;
begin
  View := TQueueViewFixture.Create;
  Control := TQueueControlFixture.Create;
  Active := Snapshot(1, jsRunning, True, 'Copy', 'a.bin');
  Control.Jobs := [Active];
  Control.Files := [
    QueueFile(11, 1, 'C:\src', 'a.bin', 1000, True, False, jsRunning),
    QueueFile(12, 2, 'C:\src', 'b.bin', 2000, False, True, jsQueued),
    QueueFile(13, 2, 'C:\src', 'c.bin', 3000, False, True, jsQueued)
  ];
  Presenter := TQueuePanelPresenter.Create(View, Control);
  try
    Presenter.SelectRow(11, False, False);
    Check(Presenter.State.Selected[0] and not Presenter.State.Selected[1] and
      (Presenter.State.Summary.SelectedCount = 1) and
      (Presenter.State.Summary.SelectedBytes = 1000) and
      Presenter.State.SummaryText.Contains('Selected: 1 (1000 B)'),
      'mouse click selects a single row and updates selected size');
    Presenter.SelectRow(12, True, False);
    Check(Presenter.State.Selected[0] and Presenter.State.Selected[1] and
      (Presenter.State.Summary.SelectedCount = 2) and
      (Presenter.State.Summary.SelectedBytes = 3000),
      'ctrl click adds a row to the multiselect');
    Presenter.SelectRow(11, True, False);
    Check(not Presenter.State.Selected[0] and Presenter.State.Selected[1],
      'ctrl click toggles an already selected row off');
    Presenter.SelectRow(11, False, False);
    Presenter.SelectRow(13, False, True);
    Check(Presenter.State.Selected[0] and Presenter.State.Selected[1] and
      Presenter.State.Selected[2],
      'shift click selects the range from the cursor to the clicked row');
    Presenter.SelectRow(12, True, False);
    Check(Presenter.State.Selected[0] and not Presenter.State.Selected[1] and
      Presenter.State.Selected[2],
      'ctrl click removes the middle row from a range selection');
    Presenter.ClearSelection;
    Check(Presenter.State.Summary.SelectedCount = 0, 'clear selection resets the summary');
    Presenter.MoveCursor(-MaxInt, False);
    Check((Presenter.State.CursorIndex = 0) and Presenter.State.Selected[0] and
      not Presenter.State.Selected[1], 'keyboard home moves the cursor and selects only it');
    Presenter.MoveCursor(1, True);
    Check((Presenter.State.CursorIndex = 1) and Presenter.State.Selected[0] and
      Presenter.State.Selected[1], 'shift down extends selection with the cursor');
    Presenter.SelectAll;
    Check((Presenter.State.Summary.SelectedCount = 3) and
      (Presenter.State.Summary.SelectedBytes = 6000),
      'select all selects every queued and active file');

    Check(not Presenter.State.Paused and not Presenter.State.CanDelete,
      'deleting queue files is unavailable while the queue is running');
    Presenter.SelectRow(12, False, False);
    Check(not Presenter.DeleteSelected and (Control.RemoveCalls = 0),
      'delete is ignored while the queue is running');

    Presenter.Pause;
    Check((Control.PausedId = 1) and Presenter.State.Paused and
      Presenter.State.Pausable and Presenter.State.CanDelete and
      Presenter.State.StatusText.StartsWith('Paused') and
      (Presenter.State.Files[0].State = jsPaused),
      'pause button pauses the active job and enables queue file removal');
    Check(Presenter.DeleteSelected and (Control.RemoveCalls = 1) and
      (Length(Control.LastRemoved) = 1) and (Control.LastRemoved[0] = 12) and
      (Length(Presenter.State.Files) = 2) and (Presenter.State.Summary.SelectedCount = 0),
      'delete removes only the selected removable queued file');
    Presenter.SelectRow(11, False, False);
    Check(not Presenter.DeleteSelected and (Control.RemoveCalls = 1),
      'delete never removes the active job row');
    Presenter.SelectRow(13, False, False);
    Presenter.SelectRow(11, True, False);
    Check((Presenter.State.Summary.SelectedCount = 2) and Presenter.State.CanDelete,
      'active and queued rows can be selected together while paused');
    Check(Presenter.DeleteSelected and (Control.RemoveCalls = 2) and
      (Length(Control.LastRemoved) = 1) and (Control.LastRemoved[0] = 13),
      'delete passes only removable ids from a mixed selection');

    Presenter.Resume;
    Check((Control.ResumedId = 1) and not Presenter.State.Paused and
      (Presenter.State.Files[0].State = jsRunning),
      'resume button restarts the paused job');
    Presenter.Cancel;
    Check((Control.CancelledId = 1) and not Presenter.State.HasActive and
      (Length(Presenter.State.Files) = 0) and not Presenter.State.Visible,
      'cancel removes the active job and hides the empty queue panel');
  finally
    Presenter.Free;
  end;
end;

procedure CheckEdgeStates;
var
  View: TQueueViewFixture;
  Control: TQueueControlFixture;
  Presenter: TQueuePanelPresenter;
  Job: TFileJobSnapshot;
begin
  View := TQueueViewFixture.Create;
  Control := TQueueControlFixture.Create;
  Job := Snapshot(5, jsPaused, False, 'Move', 'a.bin');
  Job.CurrentFile := '';
  Job.WorkTotal := 0;
  Job.CurrentWorkTotal := 0;
  Control.Jobs := [Job];
  Control.Files := [
    QueueFile(21, 5, 'C:\src', 'a.bin', -1, True, False, jsPaused),
    QueueFile(22, 6, 'C:\src', 'folder', -1, False, True, jsQueued)
  ];
  Control.Files[1].IsDirectory := True;
  Presenter := TQueuePanelPresenter.Create(View, Control);
  try
    Check(Presenter.State.Paused and not Presenter.State.Pausable and
      not Presenter.State.HasActivePercent and not Presenter.State.HasCurrentFilePercent,
      'paused non-pausable job hides percentages and offers no pause');
    Check(not Presenter.State.Summary.HasEstimate and
      Presenter.State.SummaryText.Contains('ETA: --'),
      'unknown speed produces an unavailable estimate');
    Check((Length(Presenter.State.Files) = 2) and
      (QueueFileSizeText(Presenter.State.Files[0]) = '') and
      (QueueFileSizeText(Presenter.State.Files[1]) = '<Folder>'),
      'queue file size text shows files, unknown sizes and folders');
    Presenter.SelectRow(21, False, False);
    Check(not Presenter.State.CanDelete and not Presenter.DeleteSelected,
      'an active row cannot be deleted while paused');
    Presenter.SelectRow(22, False, False);
    Check(Presenter.State.CanDelete, 'a selected queued row can be deleted while paused');
    Presenter.Pause;
    Check((Control.PausedId = 5) and Presenter.State.Paused,
      'pause is forwarded to the active job even when it is not pausable');
    Control.Jobs := nil;
    Control.Files := nil;
    Presenter.Refresh;
    Check(not Presenter.State.Visible and (Presenter.State.CursorIndex = -1) and
      not Presenter.State.HasActive and not Presenter.State.Paused and
      not Presenter.State.CanDelete and (Presenter.State.Summary.RemainingCount = 0),
      'an empty queue hides the panel and clears active flags');
    Check(Presenter.State.SummaryText =
      'Selected: 0 (0 B)   Transferred: 0 (0 B)   Remaining: 0 (0 B)   ETA: --',
      'empty queue summary shows zero counts and no estimate');
    Job := Snapshot(6, jsRunning, True, 'Copy', 'foreground.bin');
    Job.Background := False;
    Job.Running := 'Copying...';
    Control.Jobs := [Job];
    Control.Files := nil;
    Presenter.Refresh;
    Check(not Presenter.State.Visible and not Presenter.State.HasActive and
      (Presenter.State.StatusText = ''),
      'foreground operation stays out of the queue panel');
  finally
    Presenter.Free;
  end;
end;

procedure CheckFormatting;
begin
  Check((QueueFileSizeText(QueueFile(1, 1, 'C:\src', 'a.bin', 1536, False, True, jsQueued)) = '1.5 KB') and
    (QueueFileSizeText(QueueFile(1, 1, 'C:\src', 'a.bin', 1048576, False, True, jsQueued)) = '1.0 MB') and
    (QueueFileSizeText(QueueFile(1, 1, 'C:\src', 'a.bin', 0, False, True, jsQueued)) = '0 B'),
    'queue file sizes use binary units');
  Check((FormatByteRate(2097152) = '2.0 MB/s') and
    (FormatEstimate(0) = '00:00:00') and (FormatEstimate(65) = '00:01:05') and
    (FormatEstimate(-1) = '--'),
    'rate and estimate formatting keeps stable decimal separators');
end;

procedure RunJobManagerSmoke;
begin
  CheckCancellationPause;
  CheckSummaryAndProgress;
  CheckSelectionAndDelete;
  CheckEdgeStates;
  CheckFormatting;
  Writeln('Queue Panel Headless Tests Found: 43; Passed: 43');
end;

end.
