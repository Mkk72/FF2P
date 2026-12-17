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
    CancelButton: TButton;
    ResumeButton: TButton;
    PauseButton: TButton;
    SummaryPanel: TLayout;
    SummaryLabel: TLabel;
    ProgressPanel: TLayout;
    CurrentFileLabel: TLabel;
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

uses
  FMX.TextLayout;

constructor TQueuePanelFrame.Create(AOwner: TComponent);
begin
  inherited;
  FUpdating := False;
  QueueGrid.OnMouseDown := GridMouseDown;
  QueueGrid.OnMouseMove := GridMouseMove;
  QueueGrid.OnKeyDown := GridKeyDown;
  QueueGrid.ShowHint := True;
end;

destructor TQueuePanelFrame.Destroy;
begin
  FreeAndNil(FPresenter);
  inherited;
end;

procedure TQueuePanelFrame.ApplyLanguage;
begin
  QueueTitleLabel.Text := UiText(FLanguage, 'jobs.title', 'Background operations');
  PauseButton.Text := UiText(FLanguage, 'jobs.pause', 'Pause');
  ResumeButton.Text := UiText(FLanguage, 'jobs.resume', 'Resume');
  CancelButton.Text := UiText(FLanguage, 'jobs.cancel_job', 'Cancel job');
  CurrentFileLabel.Text := UiText(FLanguage, 'jobs.current_file', 'Current file');
  TotalProgressLabel.Text := UiText(FLanguage, 'jobs.total_progress', 'Total copying');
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

  CurrentFileProgress.Visible := AState.HasCurrentFilePercent;
  if AState.HasCurrentFilePercent then
    CurrentFileProgress.Value := AState.CurrentFilePercent;
  if AState.CurrentFileName <> '' then
    CurrentFileLabel.Text := UiText(FLanguage, 'jobs.current_file', 'Current file') + ': ' +
      ExtractFileName(ExcludeTrailingPathDelimiter(AState.CurrentFileName))
  else
    CurrentFileLabel.Text := UiText(FLanguage, 'jobs.current_file', 'Current file');

  TotalProgress.Visible := AState.HasActivePercent;
  if AState.HasActivePercent then
    TotalProgress.Value := AState.ActivePercent;
  TotalProgressLabel.Text := UiText(FLanguage, 'jobs.total_progress', 'Total copying');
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
var
  Text: string;
  Layout: TTextLayout;
  Width: Single;
begin
  Result := '';
  Text := CellText(AColumn, ARow);
  if (Text = '') or (AColumn < 0) or (AColumn >= QueueGrid.ColumnCount) then
    Exit;
  Layout := TTextLayoutManager.DefaultTextLayout.Create;
  try
    Layout.Font.Assign(QueueGrid.TextSettings.Font);
    Layout.WordWrap := False;
    Layout.Text := Text;
    Width := Layout.TextWidth;
  finally
    Layout.Free;
  end;
  if Width > QueueGrid.Columns[AColumn].Width - 8 then
    Result := Text;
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
