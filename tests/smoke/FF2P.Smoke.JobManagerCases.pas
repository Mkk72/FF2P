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
  FileIndex, Target, IdIndex, JobIndex, Count: Integer;
  Bytes: Int64;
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
  for JobIndex := High(Jobs) downto 0 do
  begin
    Count := 0;
    Bytes := 0;
    for FileIndex := 0 to High(Files) do
      if Files[FileIndex].JobId = Jobs[JobIndex].Id then
      begin
        Inc(Count);
        if not Files[FileIndex].IsDirectory and (Files[FileIndex].SizeBytes > 0) then
          Inc(Bytes, Files[FileIndex].SizeBytes);
      end;
    if (Jobs[JobIndex].State = jsQueued) and (Count = 0) then
    begin
      for Target := JobIndex to High(Jobs) - 1 do
        Jobs[Target] := Jobs[Target + 1];
      SetLength(Jobs, Length(Jobs) - 1);
    end
    else
    begin
      Jobs[JobIndex].FileTotal := Count;
      Jobs[JobIndex].FileBytesTotal := Bytes;
    end;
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

var
  CheckTotal: Integer = 0;

procedure Check(ACondition: Boolean; const AScenario: string);
begin
  Inc(CheckTotal);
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
  Active, Queued: TFileJobSnapshot;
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
  Active.FileTotal := 2;
  Active.FilesDone := 0;
  Active.FileBytesTotal := 2000;
  Active.FileBytesDone := 500;
  Queued := Snapshot(2, jsQueued, False, 'Copy', 'b.bin');
  Queued.FileTotal := 2;
  Queued.FileBytesTotal := 5000;
  Control.Jobs := [Active, Queued];
  Control.Totals.TransferredFiles := 1;
  Control.Totals.TransferredBytes := 100;
  Control.Totals.CompletedFiles := 1;
  Control.Totals.CompletedBytes := 100;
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
      (Abs(Presenter.State.CurrentFilePercent - 50) < 0.01) and
      Presenter.State.HasTotalPercent and
      (Abs(Presenter.State.TotalPercent - 8.4507) < 0.01),
      'active, current file and whole queue percentages are derived from reported work');
    Check((Presenter.State.Summary.TotalCount = 5) and
      (Presenter.State.Summary.DoneCount = 1) and
      (Presenter.State.Summary.RemainingCount = 4) and
      (Presenter.State.Summary.TotalBytes = 7100) and
      (Presenter.State.Summary.CopiedBytes = 600) and
      (Presenter.State.Summary.RemainingBytes = 6500) and
      Presenter.State.Summary.HasEstimate and
      (Abs(Presenter.State.Summary.EstimatedSeconds - 6.5) < 0.01),
      'queue summary separates total, done and remaining files and bytes');
    Check(Presenter.State.SummaryText =
      'Files in queue: 5 | size: 6.9 KB' + sLineBreak +
      'Done: 1 | files left: 4 | Marked: 0' + sLineBreak +
      'Left to copy: 6.3 KB | time left: 00:00:06',
      'summary text reports queue totals, done, left and estimated time without a copy-selection label');
    Check((Presenter.State.SummaryText.IndexOf('Selected:') < 0) and
      (Presenter.State.CurrentFileText = 'Current file: a.bin') and
      (Presenter.State.CurrentFileInfoText = 'Copied: 500 B of 1000 B (50%)') and
      (Presenter.State.TotalProgressText = 'Total copied: 600 B of 6.9 KB (8%)'),
      'summary drops the unused selection wording and labels current and total copying clearly');
    Check(Presenter.State.StatusText = 'Copying...   0.0 MB/s',
      'active job status carries its caption and speed without conflicting top-level counters');
    Check((Presenter.State.CursorIndex = 0) and
      (Length(Presenter.State.Selected) = 3) and not Presenter.State.Selected[0] and
      not Presenter.State.CanDelete,
      'queue starts with the cursor on the first file, no selection and no pending deletion');
  finally
    Presenter.Free;
  end;
end;

procedure CheckSelectionAndDelete;
var
  View: TQueueViewFixture;
  Control: TQueueControlFixture;
  Presenter: TQueuePanelPresenter;
  Active, Queued: TFileJobSnapshot;
begin
  View := TQueueViewFixture.Create;
  Control := TQueueControlFixture.Create;
  Active := Snapshot(1, jsRunning, True, 'Copy', 'a.bin');
  Active.FileTotal := 1;
  Active.FileBytesTotal := 1000;
  Queued := Snapshot(2, jsQueued, False, 'Copy', 'b.bin');
  Queued.FileTotal := 2;
  Queued.FileBytesTotal := 5000;
  Control.Jobs := [Active, Queued];
  Control.Files := [
    QueueFile(11, 1, 'C:\src', 'a.bin', 1000, True, False, jsRunning),
    QueueFile(12, 2, 'C:\src', 'b.bin', 2000, False, True, jsQueued),
    QueueFile(13, 2, 'C:\src', 'c.bin', 3000, False, True, jsQueued)
  ];
  Presenter := TQueuePanelPresenter.Create(View, Control);
  try
    Check((Presenter.State.CursorIndex = 0) and
      (Presenter.State.Summary.SelectedCount = 0) and
      (Presenter.State.Summary.DeleteCount = 0) and not Presenter.State.CanDelete and
      Presenter.State.SummaryText.Contains('Marked: 0') and
      not Presenter.State.SummaryText.Contains('To delete:'),
      'an unmarked queue starts with Marked: 0 and a protected cursor row cannot be deleted');
    Presenter.SelectRow(11, False, False);
    Check(not Presenter.State.Selected[0] and
      (Presenter.State.Summary.SelectedCount = 0) and
      not Presenter.State.CanDelete and Presenter.State.SummaryText.Contains('Marked: 0'),
      'clicking a protected row moves the cursor without marking it');
    Presenter.SelectRow(12, True, False);
    Check(not Presenter.State.Selected[0] and Presenter.State.Selected[1] and
      (Presenter.State.Summary.SelectedCount = 1) and
      (Presenter.State.Summary.SelectedBytes = 2000) and
      (Presenter.State.Summary.DeleteCount = 1) and
      (Presenter.State.Summary.DeleteBytes = 2000) and
      Presenter.State.CanDelete and
      Presenter.State.SummaryText.Contains('Marked: 1 (2.0 KB)') and
      not Presenter.State.SummaryText.Contains('To delete:'),
      'ctrl click marks a queued row and reports the marked count');
    Presenter.SelectRow(11, True, False);
    Check(not Presenter.State.Selected[0] and Presenter.State.Selected[1] and
      (Presenter.State.CursorIndex = 0) and Presenter.State.CanDelete and
      (Presenter.State.Summary.SelectedCount = 1),
      'ctrl click on a protected row keeps the existing marks and only moves the cursor');
    Presenter.SelectRow(12, True, False);
    Check((Presenter.State.Summary.SelectedCount = 0) and
      (Presenter.State.Summary.DeleteCount = 0) and
      (Presenter.State.CursorIndex = 1) and Presenter.State.CanDelete and
      Presenter.State.SummaryText.Contains('Marked: 0'),
      'unmarking the cursor row leaves cursor-only deletion enabled with Marked: 0');
    Presenter.SelectRow(11, False, False);
    Presenter.SelectRow(13, False, True);
    Check(not Presenter.State.Selected[0] and Presenter.State.Selected[1] and
      Presenter.State.Selected[2] and
      (Presenter.State.Summary.SelectedCount = 2) and
      (Presenter.State.Summary.SelectedBytes = 5000) and
      (Presenter.State.Summary.DeleteCount = 2) and
      Presenter.State.SummaryText.Contains('Marked: 2 (4.9 KB)'),
      'shift click marks only removable rows in the range');
    Presenter.SelectRow(12, True, False);
    Check(not Presenter.State.Selected[1] and Presenter.State.Selected[2] and
      (Presenter.State.Summary.SelectedCount = 1) and
      (Presenter.State.Summary.DeleteCount = 1),
      'ctrl click removes the middle row from a range selection');
    Presenter.SelectAll;
    Check((Presenter.State.Summary.SelectedCount = 2) and
      (Presenter.State.Summary.SelectedBytes = 5000) and
      (Presenter.State.Summary.DeleteCount = 2) and
      not Presenter.State.Selected[0] and Presenter.State.Selected[1] and
      Presenter.State.Selected[2],
      'select all marks every removable row and leaves the protected row out');
    Presenter.ClearSelection;
    Check((Presenter.State.Summary.SelectedCount = 0) and
      (Presenter.State.Summary.DeleteCount = 0) and
      (Presenter.State.CursorIndex = 1) and Presenter.State.CanDelete and
      Presenter.State.SummaryText.Contains('Marked: 0') and
      not Presenter.State.SummaryText.Contains('To delete:'),
      'clearing marks keeps Marked: 0 and allows deleting the removable cursor row');
    Check(Presenter.DeleteSelected and (Control.RemoveCalls = 1) and
      (Length(Control.LastRemoved) = 1) and (Control.LastRemoved[0] = 12) and
      (Length(Presenter.State.Files) = 2) and
      (Presenter.State.CursorIndex = 1) and
      (Presenter.State.Files[Presenter.State.CursorIndex].Name = 'c.bin') and
      (Presenter.State.Summary.SelectedCount = 0) and
      Presenter.State.SummaryText.Contains('Marked: 0') and
      Presenter.State.CanDelete and
      (Presenter.State.Summary.RemainingCount = 2),
      'Delete with nothing marked removes the file under the cursor and keeps Marked at zero');
    Check(Presenter.DeleteSelected and (Control.RemoveCalls = 2) and
      (Length(Control.LastRemoved) = 1) and (Control.LastRemoved[0] = 13) and
      (Length(Presenter.State.Files) = 1) and
      (Presenter.State.CursorIndex = 0) and
      not Presenter.State.CanDelete and
      (Presenter.State.Summary.SelectedCount = 0) and
      Presenter.State.SummaryText.Contains('Marked: 0'),
      'repeated Delete keeps removing cursor files one by one while Marked stays zero');
    Presenter.SelectRow(11, False, False);
    Check(not Presenter.DeleteSelected and (Control.RemoveCalls = 2),
      'delete never removes the protected active row, marked or under the cursor');

    Presenter.Pause;
    Check((Control.PausedId = 1) and Presenter.State.Paused and
      Presenter.State.Pausable and not Presenter.State.CanDelete and
      Presenter.State.StatusText.StartsWith('Paused') and
      (Presenter.State.Files[0].State = jsPaused),
      'pause button pauses the active job and reports the paused state');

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
  Job, Queued: TFileJobSnapshot;
begin
  View := TQueueViewFixture.Create;
  Control := TQueueControlFixture.Create;
  Job := Snapshot(5, jsPaused, False, 'Move', 'a.bin');
  Job.CurrentFile := '';
  Job.WorkTotal := 0;
  Job.CurrentWorkTotal := 0;
  Queued := Snapshot(6, jsQueued, False, 'Copy', 'folder');
  Queued.FileTotal := 1;
  Control.Jobs := [Job, Queued];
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
      Presenter.State.SummaryText.Contains('time left: --') and
      (Presenter.State.Summary.TotalCount = 2) and
      (Presenter.State.Summary.RemainingCount = 2) and
      (Presenter.State.Summary.TotalBytes = 0) and
      (Presenter.State.CurrentFileText = 'Current file: a.bin'),
      'unknown speed produces an unavailable estimate');
    Check((Length(Presenter.State.Files) = 2) and
      (QueueFileSizeText(Presenter.State.Files[0]) = '') and
      (QueueFileSizeText(Presenter.State.Files[1]) = '<Folder>'),
      'queue file size text shows files, unknown sizes and folders');
    Presenter.SelectRow(21, False, False);
    Check(not Presenter.State.CanDelete and not Presenter.DeleteSelected,
      'an active row cannot be deleted while paused');
    Presenter.SelectRow(22, False, False);
    Check(Presenter.State.CanDelete,
      'a selected queued row can be deleted');
    Presenter.Pause;
    Check((Control.PausedId = 5) and Presenter.State.Paused,
      'pause is forwarded to the active job even when it is not pausable');
    Control.Jobs := nil;
    Control.Files := nil;
    Presenter.Refresh;
    Check(not Presenter.State.Visible and (Presenter.State.CursorIndex = -1) and
      not Presenter.State.HasActive and not Presenter.State.Paused and
      not Presenter.State.CanDelete and (Presenter.State.Summary.RemainingCount = 0) and
      (Presenter.State.Summary.TotalCount = 0),
      'an empty queue hides the panel and clears active flags');
    Check(Presenter.State.SummaryText =
      'Files in queue: 0 | size: 0 B' + sLineBreak +
      'Done: 0 | files left: 0 | Marked: 0' + sLineBreak +
      'Left to copy: 0 B | time left: --',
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

procedure CheckTotalsUpdateWhenQueueGrows;
var
  View: TQueueViewFixture;
  Control: TQueueControlFixture;
  Presenter: TQueuePanelPresenter;
  Active, Queued: TFileJobSnapshot;
begin
  View := TQueueViewFixture.Create;
  Control := TQueueControlFixture.Create;
  Active := Snapshot(1, jsRunning, True, 'Copy', 'a.bin');
  Active.FileTotal := 1;
  Active.FileBytesTotal := 1000;
  Active.FilesDone := 0;
  Active.FileBytesDone := 250;
  Control.Jobs := [Active];
  Control.Files := [
    QueueFile(11, 1, 'C:\src', 'a.bin', 1000, True, False, jsRunning)
  ];
  Presenter := TQueuePanelPresenter.Create(View, Control);
  try
    Check((Presenter.State.Summary.TotalCount = 1) and
      (Presenter.State.Summary.DoneCount = 0) and
      (Presenter.State.Summary.RemainingCount = 1) and
      (Presenter.State.Summary.TotalBytes = 1000) and
      (Presenter.State.Summary.CopiedBytes = 250) and
      (Presenter.State.Summary.RemainingBytes = 750),
      'queue totals start from the active job files and bytes');

    Queued := Snapshot(2, jsQueued, False, 'Copy', 'b.bin');
    Queued.FileTotal := 2;
    Queued.FileBytesTotal := 3000;
    Control.Jobs := [Active, Queued];
    Control.Files := Control.Files + [
      QueueFile(12, 2, 'C:\src', 'b.bin', 1000, False, True, jsQueued),
      QueueFile(13, 2, 'C:\src', 'c.bin', 2000, False, True, jsQueued)
    ];
    Presenter.Refresh;
    Check((Presenter.State.Summary.TotalCount = 3) and
      (Presenter.State.Summary.RemainingCount = 3) and
      (Presenter.State.Summary.TotalBytes = 4000) and
      (Presenter.State.Summary.CopiedBytes = 250) and
      (Presenter.State.Summary.RemainingBytes = 3750) and
      Presenter.State.SummaryText.Contains('Files in queue: 3') and
      Presenter.State.SummaryText.Contains('size: 3.9 KB') and
      Presenter.State.SummaryText.Contains('files left: 3') and
      (Presenter.State.TotalProgressText = 'Total copied: 250 B of 3.9 KB (6%)'),
      'adding files while copying updates queue totals, size, remaining bytes and total progress');

    Control.Totals.CompletedFiles := 2;
    Control.Totals.CompletedBytes := 5000;
    Control.Totals.TransferredBytes := 4800;
    Presenter.Refresh;
    Check((Presenter.State.Summary.TotalCount = 5) and
      (Presenter.State.Summary.DoneCount = 2) and
      (Presenter.State.Summary.RemainingCount = 3) and
      (Presenter.State.Summary.TotalBytes = 9000) and
      (Presenter.State.Summary.CopiedBytes = 5050) and
      (Presenter.State.Summary.RemainingBytes = 3950),
      'completed batch files and bytes are included in the total, done and copied figures');
  finally
    Presenter.Free;
  end;
end;

procedure CheckTotalsRecalculateOnDeleteAndProgress;
var
  View: TQueueViewFixture;
  Control: TQueueControlFixture;
  Presenter: TQueuePanelPresenter;
  Active: TFileJobSnapshot;
begin
  View := TQueueViewFixture.Create;
  Control := TQueueControlFixture.Create;
  Active := Snapshot(1, jsRunning, True, 'Copy', 'a.bin');
  Active.WorkCompleted := 500;
  Active.WorkTotal := 2000;
  Active.CurrentFile := 'C:\src\a.bin';
  Active.CurrentWorkCompleted := 500;
  Active.CurrentWorkTotal := 1000;
  Active.SpeedBytesPerSecond := 500;
  Active.FileTotal := 2;
  Active.FilesDone := 0;
  Active.FileBytesTotal := 2000;
  Active.FileBytesDone := 500;
  Control.Jobs := [Active];
  Control.Files := [
    QueueFile(11, 1, 'C:\src', 'a.bin', 1000, True, False, jsRunning),
    QueueFile(14, 1, 'C:\src', 'pending.bin', 1000, True, True, jsRunning)
  ];
  Presenter := TQueuePanelPresenter.Create(View, Control);
  try
    Check((Presenter.State.Summary.TotalBytes = 2000) and
      (Presenter.State.Summary.CopiedBytes = 500) and
      (Presenter.State.Summary.RemainingBytes = 1500) and
      Presenter.State.HasTotalPercent and
      (Abs(Presenter.State.TotalPercent - 25) < 0.01) and
      (Presenter.State.TotalProgressText = 'Total copied: 500 B of 2.0 KB (25%)') and
      (Abs(Presenter.State.Summary.EstimatedSeconds - 3) < 0.01),
      'initial total copied percent and ETA derive from the full queue and copied bytes');
    Presenter.MoveCursor(1, False);
    Check((Presenter.State.CursorIndex = 1) and
      (Presenter.State.Summary.SelectedCount = 0) and Presenter.State.CanDelete and
      Presenter.State.SummaryText.Contains('Marked: 0'),
      'the cursor can reach a pending file without marking it');
    Check(Presenter.DeleteSelected and (Control.RemoveCalls = 1) and
      (Length(Control.LastRemoved) = 1) and (Control.LastRemoved[0] = 14),
      'deleting the cursor file removes the pending file from the list');
    Check((Presenter.State.Summary.TotalCount = 1) and
      (Presenter.State.Summary.TotalBytes = 1000) and
      (Presenter.State.Summary.CopiedBytes = 500) and
      (Presenter.State.Summary.RemainingBytes = 500) and
      (Abs(Presenter.State.TotalPercent - 50) < 0.01) and
      (Presenter.State.TotalProgressText = 'Total copied: 500 B of 1000 B (50%)') and
      (Presenter.State.SummaryText =
        'Files in queue: 1 | size: 1000 B' + sLineBreak +
        'Done: 0 | files left: 1 | Marked: 0' + sLineBreak +
        'Left to copy: 500 B | time left: 00:00:01'),
      'deleting a pending file recalculates total size, copied percent, remaining bytes and ETA');
    Control.Jobs[0].FileBytesDone := 800;
    Control.Jobs[0].FilesDone := 0;
    Control.Jobs[0].CurrentWorkCompleted := 800;
    Control.Jobs[0].CurrentWorkTotal := 1000;
    Control.Jobs[0].WorkCompleted := 800;
    Presenter.Refresh;
    Check((Presenter.State.Summary.TotalBytes = 1000) and
      (Presenter.State.Summary.CopiedBytes = 800) and
      (Presenter.State.Summary.RemainingBytes = 200) and
      (Abs(Presenter.State.TotalPercent - 80) < 0.01) and
      (Presenter.State.TotalProgressText = 'Total copied: 800 B of 1000 B (80%)') and
      (Presenter.State.CurrentFileInfoText = 'Copied: 800 B of 1000 B (80%)') and
      (Abs(Presenter.State.Summary.EstimatedSeconds - 0.4) < 0.01),
      'advancing total copied progress recalculates the bar, remaining bytes, current file info and ETA');
    Control.Jobs[0].FileBytesDone := 1000;
    Control.Jobs[0].FilesDone := 1;
    Control.Jobs[0].CurrentWorkCompleted := 1000;
    Control.Jobs[0].WorkCompleted := 1000;
    Presenter.Refresh;
    Check((Presenter.State.Summary.DoneCount = 1) and
      (Presenter.State.Summary.RemainingCount = 0) and
      (Presenter.State.Summary.RemainingBytes = 0) and
      (Abs(Presenter.State.TotalPercent - 100) < 0.01) and
      (Presenter.State.TotalProgressText = 'Total copied: 1000 B of 1000 B (100%)'),
      'finishing every remaining file fills total copied progress to 100 percent');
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
  CheckTotal := 0;
  CheckCancellationPause;
  CheckSummaryAndProgress;
  CheckSelectionAndDelete;
  CheckEdgeStates;
  CheckTotalsUpdateWhenQueueGrows;
  CheckTotalsRecalculateOnDeleteAndProgress;
  CheckFormatting;
  Writeln(Format('Queue Panel Headless Tests Found: %d; Passed: %d',
    [CheckTotal, CheckTotal]));
end;

end.
