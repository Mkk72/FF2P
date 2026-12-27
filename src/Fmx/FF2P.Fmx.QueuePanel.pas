unit FF2P.Fmx.QueuePanel;

interface

uses
  System.Classes,
  System.SysUtils,
  System.Types,
  System.Rtti,
  System.UITypes,
  FMX.Types,
  FMX.Controls,
  FMX.Forms,
  FMX.Grid,
  FMX.Graphics,
  FMX.StdCtrls,
  FMX.Layouts,
  FF2P.Presentation.Language,
  FF2P.Presentation.JobManager;

type
  TQueuePanelFrame = class(TFrame, IQueuePanelView)
    QueueHeader: TLayout;
    QueueTitleLabel: TLabel;
    QueueButtons: TLayout;
    CancelButton: TButton;
    ResumeButton: TButton;
    PauseButton: TButton;
    DeleteButton: TButton;
    SummaryPanel: TLayout;
    SummaryLabel: TLabel;
    ProgressPanel: TLayout;
    CurrentFileLabel: TLabel;
    CurrentFileInfoLabel: TLabel;
    CurrentFileProgress: TProgressBar;
    TotalProgressLabel: TLabel;
    TotalProgress: TProgressBar;
    JobStatusLabel: TLabel;
    QueueGrid: TStringGrid;
    PathColumn: TStringColumn;
    NameColumn: TStringColumn;
    SizeColumn: TStringColumn;
    RefreshTimer: TTimer;
    procedure PauseClick(Sender: TObject);
    procedure ResumeClick(Sender: TObject);
    procedure CancelClick(Sender: TObject);
    procedure DeleteClick(Sender: TObject);
    procedure TimerTick(Sender: TObject);
    procedure GridBackground(Sender: TObject; const Canvas: TCanvas; const Column: TColumn;
      const Bounds: TRectF; const Row: Integer; const Value: TValue; const State: TGridDrawStates);
    procedure GridMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Single);
    procedure GridMouseMove(Sender: TObject; Shift: TShiftState; X, Y: Single);
    procedure GridKeyDown(Sender: TObject; var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
  private
    FPresenter: TQueuePanelPresenter;
    FFiles: TArray<TQueueFileSnapshot>;
    FSelected: TArray<Boolean>;
    FUpdating: Boolean;
    FLanguage: IUiLanguage;
    FOnVisibleChanged: TProc<Boolean>;
    procedure ApplyLanguage;
    function ColumnAt(AX: Single): Integer;
    function CellText(AColumn, ARow: Integer): string;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Attach(const AControl: IQueuePanelControl; const ALanguage: IUiLanguage);
    procedure SetLanguage(const ALanguage: IUiLanguage);
    procedure ShowQueue(const AState: TQueuePanelState);
    property OnVisibleChanged: TProc<Boolean> read FOnVisibleChanged write FOnVisibleChanged;
    procedure Refresh;
    function CellHint(AColumn, ARow: Integer): string;
  end;

implementation

{$R *.fmx}

function SplitButtonCaption(const AText: string): string;
var
  P: Integer;
begin
  P := LastDelimiter(' ', AText);
  if P > 0 then
    Result := Copy(AText, 1, P - 1) + sLineBreak + Copy(AText, P + 1, MaxInt)
  else
    Result := AText;
end;

constructor TQueuePanelFrame.Create(AOwner: TComponent);
begin
  inherited;
  FUpdating := False;
  QueueGrid.OnMouseDown := GridMouseDown;
  QueueGrid.OnMouseMove := GridMouseMove;
  QueueGrid.OnKeyDown := GridKeyDown;
  QueueGrid.ShowHint := True;
  CancelButton.TextSettings.WordWrap := True;
  PauseButton.TextSettings.WordWrap := True;
  ResumeButton.TextSettings.WordWrap := True;
  DeleteButton.TextSettings.WordWrap := True;
  CancelButton.ShowHint := True;
  PauseButton.ShowHint := True;
  ResumeButton.ShowHint := True;
  DeleteButton.ShowHint := True;
  CurrentFileLabel.ShowHint := True;
  CurrentFileInfoLabel.ShowHint := True;
end;

destructor TQueuePanelFrame.Destroy;
begin
  FreeAndNil(FPresenter);
  inherited;
end;

procedure TQueuePanelFrame.ApplyLanguage;
begin
  QueueTitleLabel.Text := UiText(FLanguage, 'jobs.title', 'Background operations');
  PauseButton.Text := SplitButtonCaption(UiText(FLanguage, 'jobs.pause', 'Pause'));
  ResumeButton.Text := SplitButtonCaption(UiText(FLanguage, 'jobs.resume', 'Resume'));
  CancelButton.Text := SplitButtonCaption(UiText(FLanguage, 'jobs.cancel_job',
    'Cancel job'));
  DeleteButton.Text := SplitButtonCaption(UiText(FLanguage, 'jobs.delete_selected',
    'Delete'));
  PauseButton.Hint := UiText(FLanguage, 'jobs.pause', 'Pause');
  ResumeButton.Hint := UiText(FLanguage, 'jobs.resume', 'Resume');
  CancelButton.Hint := UiText(FLanguage, 'jobs.cancel_job', 'Cancel job');
  DeleteButton.Hint := UiText(FLanguage, 'jobs.delete_hint',
    'Remove marked files or the file under the cursor (Delete)');
  CurrentFileLabel.Text := UiText(FLanguage, 'jobs.current_file', 'Current file');
  CurrentFileInfoLabel.Text := '';
  TotalProgressLabel.Text := UiText(FLanguage, 'jobs.total_progress_zero',
    'Total copied: 0 B');
  PathColumn.Header := UiText(FLanguage, 'jobs.path', 'Path');
  NameColumn.Header := UiText(FLanguage, 'jobs.name', 'Name');
  SizeColumn.Header := UiText(FLanguage, 'jobs.size', 'Size');
end;

procedure TQueuePanelFrame.Attach(const AControl: IQueuePanelControl;
  const ALanguage: IUiLanguage);
begin
  SetLanguage(ALanguage);
  FPresenter := TQueuePanelPresenter.Create(Self, AControl, FLanguage);
  RefreshTimer.Enabled := True;
  Refresh;
end;

procedure TQueuePanelFrame.SetLanguage(const ALanguage: IUiLanguage);
begin
  FLanguage := ALanguage;
  ApplyLanguage;
  if Assigned(FPresenter) then
    FPresenter.SetLanguage(ALanguage);
  Refresh;
end;

procedure TQueuePanelFrame.Refresh;
begin
  if Assigned(FPresenter) then
    FPresenter.Refresh;
end;

procedure TQueuePanelFrame.ShowQueue(const AState: TQueuePanelState);
var
  Index: Integer;
begin
  FFiles := AState.Files;
  FSelected := AState.Selected;
  FUpdating := True;
  try
    QueueGrid.BeginUpdate;
    try
      QueueGrid.RowCount := Length(FFiles);
      for Index := 0 to High(FFiles) do
      begin
        QueueGrid.Cells[0, Index] := FFiles[Index].Directory;
        QueueGrid.Cells[1, Index] := FFiles[Index].Name;
        QueueGrid.Cells[2, Index] := QueueFileSizeText(FFiles[Index]);
      end;
      if (AState.CursorIndex >= 0) and (AState.CursorIndex < Length(FFiles)) then
        QueueGrid.Row := AState.CursorIndex
      else
        QueueGrid.Row := -1;
    finally
      QueueGrid.EndUpdate;
    end;
  finally
    FUpdating := False;
  end;

  PauseButton.Enabled := AState.HasActive and AState.Pausable and not AState.Paused;
  ResumeButton.Enabled := AState.Paused;
  CancelButton.Enabled := AState.HasActive;
  DeleteButton.Enabled := AState.CanDelete;

  CurrentFileProgress.Visible := AState.HasCurrentFilePercent;
  if AState.HasCurrentFilePercent then
    CurrentFileProgress.Value := AState.CurrentFilePercent;
  if AState.CurrentFileText <> '' then
    CurrentFileLabel.Text := AState.CurrentFileText
  else if AState.CurrentFileName <> '' then
    CurrentFileLabel.Text := UiText(FLanguage, 'jobs.current_file', 'Current file') +
      ': ' + ExtractFileName(ExcludeTrailingPathDelimiter(AState.CurrentFileName))
  else
    CurrentFileLabel.Text := UiText(FLanguage, 'jobs.current_file', 'Current file');
  CurrentFileInfoLabel.Text := AState.CurrentFileInfoText;
  CurrentFileInfoLabel.Visible := AState.CurrentFileInfoText <> '';
  CurrentFileLabel.Hint := AState.CurrentFilePath;
  CurrentFileInfoLabel.Hint := AState.CurrentFilePath;

  TotalProgress.Visible := AState.HasTotalPercent;
  if AState.HasTotalPercent then
    TotalProgress.Value := AState.TotalPercent;
  if AState.TotalProgressText <> '' then
    TotalProgressLabel.Text := AState.TotalProgressText
  else
    TotalProgressLabel.Text := UiText(FLanguage, 'jobs.total_progress_zero',
      'Total copied: 0 B');
  JobStatusLabel.Text := AState.StatusText;
  JobStatusLabel.Visible := AState.StatusText <> '';

  SummaryLabel.Text := AState.SummaryText;
  Visible := AState.Visible;
  if Assigned(FOnVisibleChanged) then
    FOnVisibleChanged(AState.Visible);
  if not FUpdating then
    QueueGrid.Repaint;
end;

procedure TQueuePanelFrame.PauseClick(Sender: TObject);
begin
  if Assigned(FPresenter) then
    FPresenter.Pause;
end;

procedure TQueuePanelFrame.ResumeClick(Sender: TObject);
begin
  if Assigned(FPresenter) then
    FPresenter.Resume;
end;

procedure TQueuePanelFrame.CancelClick(Sender: TObject);
begin
  if Assigned(FPresenter) then
    FPresenter.Cancel;
end;

procedure TQueuePanelFrame.DeleteClick(Sender: TObject);
begin
  if Assigned(FPresenter) then
    FPresenter.DeleteSelected;
end;

procedure TQueuePanelFrame.TimerTick(Sender: TObject);
begin
  Refresh;
end;

function TQueuePanelFrame.ColumnAt(AX: Single): Integer;
var
  Index: Integer;
  Left: Single;
begin
  Left := 0;
  for Index := 0 to QueueGrid.ColumnCount - 1 do
  begin
    if (AX >= Left) and (AX < Left + QueueGrid.Columns[Index].Width) then
      Exit(Index);
    Left := Left + QueueGrid.Columns[Index].Width;
  end;
  Result := -1;
end;

function TQueuePanelFrame.CellText(AColumn, ARow: Integer): string;
begin
  if (ARow >= 0) and (ARow < Length(FFiles)) and
    (AColumn >= 0) and (AColumn < QueueGrid.ColumnCount) then
    Result := QueueGrid.Cells[AColumn, ARow]
  else
    Result := '';
end;

function TQueuePanelFrame.CellHint(AColumn, ARow: Integer): string;
begin
  Result := '';
  if (ARow < 0) or (ARow >= Length(FFiles)) or
    (AColumn < 0) or (AColumn >= QueueGrid.ColumnCount) then
    Exit;
  case AColumn of
    0:
      begin
        Result := FFiles[ARow].SourcePath;
        if Result = '' then
          Result := FFiles[ARow].Directory;
      end;
    1: Result := FFiles[ARow].Name;
    2: Result := QueueFileSizeText(FFiles[ARow]);
  end;
end;

procedure TQueuePanelFrame.GridBackground(Sender: TObject; const Canvas: TCanvas;
  const Column: TColumn; const Bounds: TRectF; const Row: Integer; const Value: TValue;
  const State: TGridDrawStates);
var
  Saved: TCanvasSaveState;
  Color: TAlphaColor;
begin
  if (Row < 0) or (Row >= Length(FFiles)) then
    Exit;
  Color := 0;
  if (Row < Length(FSelected)) and FSelected[Row] then
    Color := TAlphaColorRec.Skyblue
  else if (Row = QueueGrid.Row) and (QueueGrid.IsFocused or QueueGrid.IsMouseOver) then
    Color := TAlphaColorRec.Lightgray;
  if Color = 0 then
    Exit;
  Saved := Canvas.SaveState;
  try
    Canvas.Fill.Kind := TBrushKind.Solid;
    Canvas.Fill.Color := Color;
    Canvas.FillRect(Bounds, 0, 0, [], 1);
  finally
    Canvas.RestoreState(Saved);
  end;
end;

procedure TQueuePanelFrame.GridMouseDown(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Single);
var
  Row: Integer;
begin
  if not Assigned(FPresenter) or (Button <> TMouseButton.mbLeft) then
    Exit;
  Row := QueueGrid.RowByPoint(X, Y);
  if (Row >= 0) and (Row < Length(FFiles)) then
    FPresenter.SelectRow(FFiles[Row].RowId, ssCtrl in Shift, ssShift in Shift);
end;

procedure TQueuePanelFrame.GridMouseMove(Sender: TObject; Shift: TShiftState; X, Y: Single);
var
  Row, Column: Integer;
  HintText: string;
begin
  Row := QueueGrid.RowByPoint(X, Y);
  Column := ColumnAt(X);
  HintText := CellHint(Column, Row);
  QueueGrid.Hint := HintText;
end;

procedure TQueuePanelFrame.GridKeyDown(Sender: TObject; var Key: Word;
  var KeyChar: WideChar; Shift: TShiftState);
var
  Cursor: Integer;
begin
  if not Assigned(FPresenter) then
    Exit;
  case Key of
    vkUp:
      begin
        FPresenter.MoveCursor(-1, ssShift in Shift);
        Key := 0;
        KeyChar := #0;
      end;
    vkDown:
      begin
        FPresenter.MoveCursor(1, ssShift in Shift);
        Key := 0;
        KeyChar := #0;
      end;
    vkHome:
      begin
        FPresenter.MoveCursor(-MaxInt, ssShift in Shift);
        Key := 0;
        KeyChar := #0;
      end;
    vkEnd:
      begin
        FPresenter.MoveCursor(MaxInt, ssShift in Shift);
        Key := 0;
        KeyChar := #0;
      end;
    vkSpace:
      begin
        Cursor := FPresenter.State.CursorIndex;
        if (Cursor >= 0) and (Cursor < Length(FFiles)) then
          FPresenter.SelectRow(FFiles[Cursor].RowId, True, False);
        Key := 0;
        KeyChar := #0;
      end;
    vkDelete:
      begin
        FPresenter.DeleteSelected;
        Key := 0;
        KeyChar := #0;
      end;
    vkEscape:
      begin
        FPresenter.ClearSelection;
        Key := 0;
        KeyChar := #0;
      end;
  else
    if (Key = Ord('A')) and (ssCtrl in Shift) then
    begin
      FPresenter.SelectAll;
      Key := 0;
      KeyChar := #0;
    end;
  end;
end;

end.
