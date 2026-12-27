unit FF2P.Presentation.JobManager;

interface

uses
  System.SysUtils,
  FF2P.Presentation.Language;

type
  TFileJobState = (jsRunning, jsPaused, jsQueued);

  TFileJobSnapshot = record
    Id: Integer;
    Caption, ItemName, TargetPath, CurrentFile: string;
    Running: string;
    Background: Boolean;
    State: TFileJobState;
    Pausable: Boolean;
    Processed, Total, Succeeded, Skipped, Failed: Integer;
    WorkCompleted, WorkTotal: Int64;
    CurrentWorkCompleted, CurrentWorkTotal: Int64;
    Percent: Single;
    HasPercent: Boolean;
    SpeedBytesPerSecond: Double;
    FileTotal, FilesDone: Integer;
    FileBytesTotal, FileBytesDone: Int64;
  end;

  TQueueFileSnapshot = record
    RowId, JobId: Integer;
    Directory, SourcePath, Name: string;
    SizeBytes: Int64;
    IsDirectory, Active, Removable: Boolean;
    State: TFileJobState;
  end;

  TQueueTransferTotals = record
    TransferredFiles: Integer;
    TransferredBytes: Int64;
    CompletedFiles: Integer;
    CompletedBytes: Int64;
  end;

  IQueuePanelControl = interface
    function JobSnapshots: TArray<TFileJobSnapshot>;
    function QueueFiles: TArray<TQueueFileSnapshot>;
    function TransferTotals: TQueueTransferTotals;
    function PauseJob(AId: Integer): Boolean;
    function ResumeJob(AId: Integer): Boolean;
    function CancelJob(AId: Integer): Boolean;
    function RemoveQueuedFiles(const ARowIds: TArray<Integer>): Boolean;
  end;

  TQueuePanelSummary = record
    TotalCount, DoneCount, RemainingCount: Integer;
    TotalBytes, CopiedBytes, RemainingBytes: Int64;
    SelectedCount, DeleteCount: Integer;
    SelectedBytes, DeleteBytes: Int64;
    SpeedBytesPerSecond: Double;
    EstimatedSeconds: Double;
    HasEstimate: Boolean;
  end;

  TQueuePanelState = record
    Visible: Boolean;
    Files: TArray<TQueueFileSnapshot>;
    Selected: TArray<Boolean>;
    CursorIndex: Integer;
    HasActive: Boolean;
    Paused, Pausable, CanDelete: Boolean;
    ActiveCaption, CurrentFileName, CurrentFilePath: string;
    CurrentFileCompleted, CurrentFileTotal: Int64;
    HasCurrentFileBytes: Boolean;
    ActivePercent, CurrentFilePercent, TotalPercent: Single;
    HasActivePercent, HasCurrentFilePercent, HasTotalPercent: Boolean;
    Summary: TQueuePanelSummary;
    SummaryText, StatusText, CurrentFileText, CurrentFileInfoText,
    TotalProgressText: string;
  end;

  IQueuePanelView = interface
    procedure ShowQueue(const AState: TQueuePanelState);
  end;

  TQueuePanelPresenter = class
  private
    FView: IQueuePanelView;
    FControl: IQueuePanelControl;
    FFiles: TArray<TQueueFileSnapshot>;
    FSelectedIds: TArray<Integer>;
    FCursorRowId: Integer;
    FState: TQueuePanelState;
    FLanguage: IUiLanguage;
    function IndexOfRow(ARowId: Integer): Integer;
    function ActiveSnapshot: TFileJobSnapshot;
    function HasActiveSnapshot: Boolean;
    function RemovableSelectedIds: TArray<Integer>;
    procedure SetSelected(ARowId: Integer; AValue: Boolean);
  public
    constructor Create(const AView: IQueuePanelView; const AControl: IQueuePanelControl;
      const ALanguage: IUiLanguage = nil);
    procedure SetLanguage(const ALanguage: IUiLanguage);
    procedure Refresh;
    procedure Pause;
    procedure Resume;
    procedure Cancel;
    procedure SelectRow(ARowId: Integer; ACtrl, AShift: Boolean);
    procedure MoveCursor(ADelta: Integer; AExtend: Boolean);
    procedure SelectAll;
    procedure ClearSelection;
    function DeleteSelected: Boolean;
    function SelectedRowIds: TArray<Integer>;
    property State: TQueuePanelState read FState;
  end;

function FormatByteRate(ABytesPerSecond: Double): string;
function QueueFileSizeText(const AFile: TQueueFileSnapshot): string;
function QueueSummaryText(const ASummary: TQueuePanelSummary;
  const ALanguage: IUiLanguage = nil): string;
function QueueJobStatusText(const AJob: TFileJobSnapshot;
  const ALanguage: IUiLanguage = nil): string;
function FormatEstimate(const ASeconds: Double): string;
function QueueFolderFiles(const APath: string): TArray<TQueueFileSnapshot>;

implementation

uses
  System.Math,
  System.IOUtils,
  System.Generics.Collections;

type
  TByteUnit = record
    Limit: Int64;
    Display: string;
  end;

const
  ByteUnits: array[0..3] of TByteUnit = (
    (Limit: 1099511627776; Display: '%.2f TB'),
    (Limit: 1073741824; Display: '%.2f GB'),
    (Limit: 1048576; Display: '%.1f MB'),
    (Limit: 1024; Display: '%.1f KB')
  );

function DotFormat(const AFormat: string; const AArgs: array of const): string;
var
  Settings: TFormatSettings;
begin
  Settings := TFormatSettings.Create;
  Settings.DecimalSeparator := '.';
  Result := Format(AFormat, AArgs, Settings);
end;

function FormatBytes(const ABytes: Int64): string;
var
  UnitInfo: TByteUnit;
begin
  for UnitInfo in ByteUnits do
    if ABytes >= UnitInfo.Limit then
      Exit(DotFormat(UnitInfo.Display, [ABytes / UnitInfo.Limit]));
  Result := Format('%d B', [ABytes]);
end;

function FormatByteRate(ABytesPerSecond: Double): string;
begin
  Result := DotFormat('%.1f MB/s', [ABytesPerSecond / 1048576]);
end;

function QueueFileSizeText(const AFile: TQueueFileSnapshot): string;
begin
  if AFile.IsDirectory then
    Result := '<Folder>'
  else if AFile.SizeBytes < 0 then
    Result := ''
  else
    Result := FormatBytes(AFile.SizeBytes);
end;

function QueueFolderFiles(const APath: string): TArray<TQueueFileSnapshot>;
var
  Paths: TArray<string>;
  Path: string;
  Snapshot: TQueueFileSnapshot;
  Size: Int64;
  Count: Integer;
begin
  Result := nil;
  if (APath = '') or not TDirectory.Exists(APath) then
    Exit;
  try
    Paths := TDirectory.GetFiles(APath, '*', TSearchOption.soAllDirectories);
  except
    Exit;
  end;
  if Length(Paths) = 0 then
    Exit;
  TArray.Sort<string>(Paths);
  SetLength(Result, Length(Paths));
  Count := 0;
  for Path in Paths do
  begin
    Snapshot := Default(TQueueFileSnapshot);
    Snapshot.SourcePath := Path;
    Snapshot.Directory := ExtractFileDir(Path);
    Snapshot.Name := ExtractFileName(Path);
    try
      Size := TFile.GetSize(Path);
    except
      Size := -1;
    end;
    Snapshot.SizeBytes := Size;
    Result[Count] := Snapshot;
    Inc(Count);
  end;
  SetLength(Result, Count);
end;

function FormatEstimate(const ASeconds: Double): string;
var
  TotalSeconds: Int64;
begin
  if ASeconds < 0 then
    Exit('--');
  TotalSeconds := Round(ASeconds);
  if TotalSeconds < 0 then
    TotalSeconds := 0;
  if TotalSeconds >= 360000 then
    Result := Format('%dh %02dm', [TotalSeconds div 3600, (TotalSeconds mod 3600) div 60])
  else
    Result := Format('%.2d:%.2d:%.2d', [TotalSeconds div 3600,
      (TotalSeconds mod 3600) div 60, TotalSeconds mod 60]);
end;

function QueueSummaryText(const ASummary: TQueuePanelSummary;
  const ALanguage: IUiLanguage): string;
var
  Estimate: string;
  Lines: TArray<string>;
  Marked: string;
begin
  if ASummary.HasEstimate then
    Estimate := FormatEstimate(ASummary.EstimatedSeconds)
  else
    Estimate := '--';
  Lines := [
    Format(UiText(ALanguage, 'jobs.summary_queue',
      'Files in queue: %d | size: %s'),
      [ASummary.TotalCount, FormatBytes(ASummary.TotalBytes)]),
    Format(UiText(ALanguage, 'jobs.summary_done',
      'Done: %d | files left: %d'), [ASummary.DoneCount, ASummary.RemainingCount]),
    Format(UiText(ALanguage, 'jobs.summary_remaining',
      'Left to copy: %s | time left: %s'),
      [FormatBytes(ASummary.RemainingBytes), Estimate])
  ];
  Marked := Format(UiText(ALanguage, 'jobs.summary_marked', 'Marked: %d'),
    [ASummary.SelectedCount]);
  if ASummary.SelectedCount > 0 then
    Marked := Marked + ' (' + FormatBytes(ASummary.SelectedBytes) + ')';
  Lines[1] := Lines[1] + ' | ' + Marked;
  Result := string.Join(#13#10, Lines);
end;

function QueueJobStatusText(const AJob: TFileJobSnapshot;
  const ALanguage: IUiLanguage): string;
var
  Caption: string;
begin
  if AJob.State = jsPaused then
    Caption := UiText(ALanguage, 'jobs.paused', 'Paused')
  else if AJob.Running <> '' then
    Caption := AJob.Running
  else
    Caption := AJob.Caption;
  Result := Caption;
  if AJob.SpeedBytesPerSecond > 0 then
  begin
    if Result <> '' then
      Result := Result + '   ';
    Result := Result + FormatByteRate(AJob.SpeedBytesPerSecond);
  end;
end;

constructor TQueuePanelPresenter.Create(const AView: IQueuePanelView;
  const AControl: IQueuePanelControl; const ALanguage: IUiLanguage);
begin
  inherited Create;
  FView := AView;
  FControl := AControl;
  FLanguage := ALanguage;
  FCursorRowId := 0;
  Refresh;
end;

procedure TQueuePanelPresenter.SetLanguage(const ALanguage: IUiLanguage);
begin
  FLanguage := ALanguage;
  Refresh;
end;

function TQueuePanelPresenter.IndexOfRow(ARowId: Integer): Integer;
var
  Index: Integer;
begin
  for Index := 0 to High(FFiles) do
    if FFiles[Index].RowId = ARowId then
      Exit(Index);
  Result := -1;
end;

function TQueuePanelPresenter.ActiveSnapshot: TFileJobSnapshot;
var
  Jobs: TArray<TFileJobSnapshot>;
begin
  Result := Default(TFileJobSnapshot);
  if not Assigned(FControl) then
    Exit;
  Jobs := FControl.JobSnapshots;
  if (Length(Jobs) > 0) and Jobs[0].Background and
    (Jobs[0].State in [jsRunning, jsPaused]) then
    Result := Jobs[0];
end;

function TQueuePanelPresenter.HasActiveSnapshot: Boolean;
begin
  Result := ActiveSnapshot.Id <> 0;
end;

procedure TQueuePanelPresenter.SetSelected(ARowId: Integer; AValue: Boolean);
var
  Index, Target: Integer;
begin
  Index := -1;
  for Target := 0 to High(FSelectedIds) do
    if FSelectedIds[Target] = ARowId then
    begin
      Index := Target;
      Break;
    end;
  if AValue then
  begin
    if Index < 0 then
      FSelectedIds := FSelectedIds + [ARowId];
  end
  else if Index >= 0 then
  begin
    for Target := Index to High(FSelectedIds) - 1 do
      FSelectedIds[Target] := FSelectedIds[Target + 1];
    SetLength(FSelectedIds, Length(FSelectedIds) - 1);
  end;
end;

function TQueuePanelPresenter.RemovableSelectedIds: TArray<Integer>;
var
  Id: Integer;
  Index: Integer;
begin
  Result := nil;
  for Index := 0 to High(FFiles) do
    if FFiles[Index].Removable then
      for Id in FSelectedIds do
        if Id = FFiles[Index].RowId then
        begin
          Result := Result + [Id];
          Break;
        end;
end;

function TQueuePanelPresenter.SelectedRowIds: TArray<Integer>;
begin
  Result := FSelectedIds;
end;

function FallbackJobFileTotal(const AJob: TFileJobSnapshot;
  const AFiles: TArray<TQueueFileSnapshot>): Integer;
var
  Index: Integer;
begin
  Result := 0;
  for Index := 0 to High(AFiles) do
    if AFiles[Index].JobId = AJob.Id then
      Inc(Result);
end;

function JobFileTotalOf(const AJob: TFileJobSnapshot;
  const AFiles: TArray<TQueueFileSnapshot>): Integer;
begin
  if AJob.FileTotal > 0 then
    Result := AJob.FileTotal
  else
    Result := FallbackJobFileTotal(AJob, AFiles);
end;

function JobFileBytesTotalOf(const AJob: TFileJobSnapshot;
  const AFiles: TArray<TQueueFileSnapshot>): Int64;
var
  Index: Integer;
begin
  if AJob.FileTotal > 0 then
    Exit(AJob.FileBytesTotal);
  Result := 0;
  for Index := 0 to High(AFiles) do
    if (AFiles[Index].JobId = AJob.Id) and not AFiles[Index].IsDirectory and
      (AFiles[Index].SizeBytes > 0) then
      Inc(Result, AFiles[Index].SizeBytes);
end;

procedure TQueuePanelPresenter.Refresh;
var
  Files: TArray<TQueueFileSnapshot>;
  Jobs: TArray<TFileJobSnapshot>;
  Totals: TQueueTransferTotals;
  Active: TFileJobSnapshot;
  HasActive: Boolean;
  Index, J, Cursor, JobTotal, JobDone: Integer;
  Keep: TArray<Integer>;
  Selected: TArray<Boolean>;
  Summary: TQueuePanelSummary;
  JobBytes: Int64;
  Found: Boolean;
  Id: Integer;
  Percent: Double;
  CurrentPath, DisplayName: string;
begin
  if not Assigned(FControl) then
    Exit;
  Files := FControl.QueueFiles;
  Jobs := FControl.JobSnapshots;
  Totals := FControl.TransferTotals;
  FFiles := Files;
  HasActive := (Length(Jobs) > 0) and Jobs[0].Background and
    (Jobs[0].State in [jsRunning, jsPaused]);
  Active := Default(TFileJobSnapshot);
  if HasActive then
    Active := Jobs[0];

  Keep := nil;
  for Index := 0 to High(FSelectedIds) do
  begin
    Found := False;
    for J := 0 to High(Files) do
      if Files[J].RowId = FSelectedIds[Index] then
      begin
        Found := True;
        Break;
      end;
    if Found then
      Keep := Keep + [FSelectedIds[Index]];
  end;
  FSelectedIds := Keep;

  Cursor := IndexOfRow(FCursorRowId);
  if (Cursor < 0) and (Length(Files) > 0) then
  begin
    FCursorRowId := Files[0].RowId;
    Cursor := 0;
  end;
  if Length(Files) = 0 then
  begin
    FCursorRowId := 0;
    Cursor := -1;
  end;

  SetLength(Selected, Length(Files));
  for Index := 0 to High(Files) do
  begin
    Selected[Index] := False;
    for Id in FSelectedIds do
      if Id = Files[Index].RowId then
      begin
        Selected[Index] := True;
        Break;
      end;
  end;

  Summary := Default(TQueuePanelSummary);
  for Index := 0 to High(Files) do
  begin
    if Selected[Index] then
      Inc(Summary.SelectedCount);
    if Selected[Index] and not Files[Index].IsDirectory and
      (Files[Index].SizeBytes > 0) then
      Inc(Summary.SelectedBytes, Files[Index].SizeBytes);
    if Selected[Index] and Files[Index].Removable then
    begin
      Inc(Summary.DeleteCount);
      if not Files[Index].IsDirectory and (Files[Index].SizeBytes > 0) then
        Inc(Summary.DeleteBytes, Files[Index].SizeBytes);
    end;
  end;
  Summary.TotalCount := Totals.CompletedFiles;
  Summary.DoneCount := Totals.CompletedFiles;
  Summary.TotalBytes := Totals.CompletedBytes;
  Summary.CopiedBytes := Totals.TransferredBytes;
  for J := 0 to High(Jobs) do
  begin
    if not Jobs[J].Background then
      Continue;
    JobTotal := JobFileTotalOf(Jobs[J], Files);
    JobBytes := JobFileBytesTotalOf(Jobs[J], Files);
    if Jobs[J].State in [jsRunning, jsPaused] then
    begin
      JobDone := EnsureRange(Jobs[J].FilesDone, 0, JobTotal);
      Inc(Summary.TotalCount, JobTotal);
      Inc(Summary.DoneCount, JobDone);
      Inc(Summary.TotalBytes, JobBytes);
      Inc(Summary.CopiedBytes, Max(0, Jobs[J].FileBytesDone));
    end
    else if Jobs[J].State = jsQueued then
    begin
      Inc(Summary.TotalCount, JobTotal);
      Inc(Summary.TotalBytes, JobBytes);
    end;
  end;
  if Summary.TotalCount < 0 then
    Summary.TotalCount := 0;
  if Summary.TotalBytes < 0 then
    Summary.TotalBytes := 0;
  if Summary.CopiedBytes < 0 then
    Summary.CopiedBytes := 0;
  if Summary.CopiedBytes > Summary.TotalBytes then
    Summary.CopiedBytes := Summary.TotalBytes;
  Summary.DoneCount := EnsureRange(Summary.DoneCount, 0, Summary.TotalCount);
  Summary.RemainingCount := Summary.TotalCount - Summary.DoneCount;
  Summary.RemainingBytes := Summary.TotalBytes - Summary.CopiedBytes;
  if HasActive then
    Summary.SpeedBytesPerSecond := Active.SpeedBytesPerSecond;
  if Summary.SpeedBytesPerSecond > 0 then
  begin
    Summary.HasEstimate := True;
    if Summary.RemainingBytes <= 0 then
      Summary.EstimatedSeconds := 0
    else
      Summary.EstimatedSeconds := Summary.RemainingBytes / Summary.SpeedBytesPerSecond;
  end;

  FState := Default(TQueuePanelState);
  FState.Visible := (Length(Files) > 0) or HasActive;
  if not FState.Visible then
    Summary := Default(TQueuePanelSummary);
  FState.Files := Files;
  FState.Selected := Selected;
  FState.CursorIndex := Cursor;
  FState.HasActive := HasActive;
  FState.Paused := HasActive and (Active.State = jsPaused);
  FState.Pausable := HasActive and Active.Pausable;
  FState.CanDelete := (Summary.DeleteCount > 0) or
    ((Cursor >= 0) and (Cursor < Length(Files)) and Files[Cursor].Removable);

  if HasActive then
  begin
    FState.ActiveCaption := Active.Caption;
    CurrentPath := Active.CurrentFile;
    if CurrentPath = '' then
      for Index := 0 to High(Files) do
        if Files[Index].Active then
        begin
          CurrentPath := Files[Index].SourcePath;
          if CurrentPath = '' then
            CurrentPath := Files[Index].Name;
          Break;
        end;
    FState.CurrentFileName := CurrentPath;
    FState.CurrentFilePath := CurrentPath;
    if CurrentPath <> '' then
      DisplayName := ExtractFileName(ExcludeTrailingPathDelimiter(CurrentPath))
    else
      DisplayName := '';
    if DisplayName <> '' then
      FState.CurrentFileText := Format(UiText(FLanguage, 'jobs.current_file_value',
        'Current file: %s'), [DisplayName])
    else
      FState.CurrentFileText := UiText(FLanguage, 'jobs.current_file_none',
        'Current file: -');
    FState.CurrentFileCompleted := Max(0, Active.CurrentWorkCompleted);
    FState.CurrentFileTotal := Max(0, Active.CurrentWorkTotal);
    FState.HasCurrentFileBytes := Active.CurrentWorkTotal > 0;
    if FState.HasCurrentFileBytes then
    begin
      Percent := 100 * Active.CurrentWorkCompleted / Active.CurrentWorkTotal;
      if Percent < 0 then
        Percent := 0
      else if Percent > 100 then
        Percent := 100;
      FState.CurrentFilePercent := Percent;
      FState.HasCurrentFilePercent := True;
      FState.CurrentFileInfoText := Format(UiText(FLanguage,
        'jobs.current_file_progress', 'Copied: %s of %s (%d%%)'),
        [FormatBytes(FState.CurrentFileCompleted),
         FormatBytes(FState.CurrentFileTotal), Round(Percent)]);
    end
    else if FState.CurrentFileCompleted > 0 then
      FState.CurrentFileInfoText := Format(UiText(FLanguage,
        'jobs.current_file_copied', 'Copied: %s'),
        [FormatBytes(FState.CurrentFileCompleted)]);
    FState.HasActivePercent := Active.WorkTotal > 0;
    if FState.HasActivePercent then
    begin
      Percent := 100 * Active.WorkCompleted / Active.WorkTotal;
      if Percent < 0 then
        Percent := 0
      else if Percent > 100 then
        Percent := 100;
      FState.ActivePercent := Percent;
    end;
  end
  else
    FState.CurrentFileText := UiText(FLanguage, 'jobs.current_file_none',
      'Current file: -');

  if Summary.TotalBytes > 0 then
  begin
    FState.HasTotalPercent := True;
    Percent := 100 * Summary.CopiedBytes / Summary.TotalBytes;
    if Percent < 0 then
      Percent := 0
    else if Percent > 100 then
      Percent := 100;
    FState.TotalPercent := Percent;
    FState.TotalProgressText := Format(UiText(FLanguage,
      'jobs.total_progress_line', 'Total copied: %s of %s (%d%%)'),
      [FormatBytes(Summary.CopiedBytes), FormatBytes(Summary.TotalBytes),
       Round(Percent)]);
  end
  else
    FState.TotalProgressText := UiText(FLanguage, 'jobs.total_progress_zero',
      'Total copied: 0 B');

  FState.Summary := Summary;
  FState.SummaryText := QueueSummaryText(Summary, FLanguage);
  if HasActive then
    FState.StatusText := QueueJobStatusText(Active, FLanguage);
  if Assigned(FView) then
    FView.ShowQueue(FState);
end;

procedure TQueuePanelPresenter.Pause;
var
  Active: TFileJobSnapshot;
begin
  if not Assigned(FControl) then
    Exit;
  Active := ActiveSnapshot;
  if Active.Id <> 0 then
    FControl.PauseJob(Active.Id);
  Refresh;
end;

procedure TQueuePanelPresenter.Resume;
var
  Active: TFileJobSnapshot;
begin
  if not Assigned(FControl) then
    Exit;
  Active := ActiveSnapshot;
  if Active.Id <> 0 then
    FControl.ResumeJob(Active.Id);
  Refresh;
end;

procedure TQueuePanelPresenter.Cancel;
var
  Active: TFileJobSnapshot;
begin
  if not Assigned(FControl) then
    Exit;
  Active := ActiveSnapshot;
  if Active.Id <> 0 then
    FControl.CancelJob(Active.Id);
  Refresh;
end;

procedure TQueuePanelPresenter.SelectRow(ARowId: Integer; ACtrl, AShift: Boolean);
var
  Index, Cursor, First, Last: Integer;
begin
  Index := IndexOfRow(ARowId);
  if Index < 0 then
    Exit;
  if AShift then
  begin
    Cursor := IndexOfRow(FCursorRowId);
    if Cursor < 0 then
      Cursor := Index;
    if not ACtrl then
      FSelectedIds := nil;
    First := Cursor;
    Last := Index;
    if First > Last then
    begin
      First := Index;
      Last := Cursor;
    end;
    for Cursor := First to Last do
      if FFiles[Cursor].Removable then
        SetSelected(FFiles[Cursor].RowId, True);
    FCursorRowId := ARowId;
  end
  else if ACtrl then
  begin
    if FFiles[Index].Removable then
      SetSelected(ARowId, not FState.Selected[Index]);
    FCursorRowId := ARowId;
  end
  else
  begin
    if FFiles[Index].Removable then
      FSelectedIds := [ARowId]
    else
      FSelectedIds := nil;
    FCursorRowId := ARowId;
  end;
  Refresh;
end;

procedure TQueuePanelPresenter.MoveCursor(ADelta: Integer; AExtend: Boolean);
var
  Index, NewIndex, OldRowId: Integer;
begin
  if Length(FFiles) = 0 then
    Exit;
  Index := IndexOfRow(FCursorRowId);
  if Index < 0 then
    Index := 0;
  NewIndex := Index + ADelta;
  if NewIndex < 0 then
    NewIndex := 0;
  if NewIndex > High(FFiles) then
    NewIndex := High(FFiles);
  OldRowId := FFiles[Index].RowId;
  FCursorRowId := FFiles[NewIndex].RowId;
  if AExtend then
  begin
    if FFiles[Index].Removable then
      SetSelected(OldRowId, True);
    if FFiles[NewIndex].Removable then
      SetSelected(FCursorRowId, True);
  end;
  Refresh;
end;

procedure TQueuePanelPresenter.SelectAll;
var
  Index: Integer;
begin
  FSelectedIds := nil;
  for Index := 0 to High(FFiles) do
    if FFiles[Index].Removable then
      FSelectedIds := FSelectedIds + [FFiles[Index].RowId];
  Refresh;
end;

procedure TQueuePanelPresenter.ClearSelection;
begin
  FSelectedIds := nil;
  Refresh;
end;

function TQueuePanelPresenter.DeleteSelected: Boolean;
var
  Ids: TArray<Integer>;
  Index, Cursor, NewCursor, J: Integer;
  NewFiles: TArray<TQueueFileSnapshot>;
  CursorId: Integer;
  Found: Boolean;
begin
  Result := False;
  if not Assigned(FControl) then
    Exit;
  Ids := RemovableSelectedIds;
  Cursor := IndexOfRow(FCursorRowId);
  if Length(Ids) = 0 then
  begin
    if (Cursor >= 0) and (Cursor < Length(FFiles)) and FFiles[Cursor].Removable then
      Ids := [FFiles[Cursor].RowId];
  end;
  if Length(Ids) = 0 then
    Exit;
  if not FControl.RemoveQueuedFiles(Ids) then
    Exit;
  NewFiles := FControl.QueueFiles;
  NewCursor := -1;
  if Cursor >= 0 then
  begin
    for Index := Cursor to High(FFiles) do
    begin
      CursorId := FFiles[Index].RowId;
      Found := False;
      for J := 0 to High(Ids) do
        if Ids[J] = CursorId then
        begin
          Found := True;
          Break;
        end;
      if Found then
        Continue;
      for J := 0 to High(NewFiles) do
        if NewFiles[J].RowId = CursorId then
        begin
          NewCursor := J;
          Break;
        end;
      if NewCursor >= 0 then
        Break;
    end;
    if NewCursor < 0 then
      for Index := Cursor - 1 downto 0 do
      begin
        CursorId := FFiles[Index].RowId;
        Found := False;
        for J := 0 to High(Ids) do
          if Ids[J] = CursorId then
          begin
            Found := True;
            Break;
          end;
        if Found then
          Continue;
        for J := 0 to High(NewFiles) do
          if NewFiles[J].RowId = CursorId then
          begin
            NewCursor := J;
            Break;
          end;
        if NewCursor >= 0 then
          Break;
      end;
  end;
  FSelectedIds := nil;
  if NewCursor < 0 then
    NewCursor := 0;
  if (NewCursor >= 0) and (NewCursor < Length(NewFiles)) then
    FCursorRowId := NewFiles[NewCursor].RowId
  else
    FCursorRowId := 0;
  Result := True;
  Refresh;
end;

end.
