unit FF2P.Fmx.BookmarkEditPane;

interface

uses
  System.Classes,
  System.Generics.Collections,
  System.Rtti,
  System.SysUtils,
  System.Types,
  System.UITypes,
  FMX.Types,
  FMX.Controls,
  FMX.Forms,
  FMX.StdCtrls,
  FMX.Grid,
  FMX.Graphics,
  FMX.Objects,
  FF2P.Presentation.FileView,
  FF2P.Presentation.Language,
  FF2P.Presentation.Copy,
  FF2P.Core.Bookmarks,
  FF2P.Presentation.BookmarkEditor,
  FF2P.Presentation.Bookmarks,
  FF2P.Fmx.BookmarkDrag;

type
  TBookmarkEditPane = class(TFrame, IBookmarkDirectoryView)
    PathLabel: TLabel;
    Rows: TStringGrid;
    AliasColumn: TStringColumn;
    AddressColumn: TStringColumn;
    StatusLabel: TLabel;
    InsertLine: TRectangle;
    procedure OpenRow(Sender: TObject);
    procedure RowKeyDown(Sender: TObject; var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
    procedure EditDone(Sender: TObject; const ACol, ARow: Integer);
    procedure DrawBackground(Sender: TObject; const Canvas: TCanvas; const Column: TColumn;
      const Bounds: TRectF; const Row: Integer; const Value: TValue; const State: TGridDrawStates);
    procedure DropOver(Sender: TObject; const Data: TDragObject; const Point: TPointF;
      var Operation: TDragOperation);
    procedure DropItem(Sender: TObject; const Data: TDragObject; const Point: TPointF);
    procedure GridMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Single);
    procedure GridMouseMove(Sender: TObject; Shift: TShiftState; X, Y: Single);
    procedure GridDragLeave(Sender: TObject);
  private
    FPresenter: TBookmarkDirectoryPresenter;
    FPeerGroup: TFunc<string>;
    FItems: TArray<TBookmark>;
    FPrompt: IFileNamePrompt;
    FAppearance: TFilePanelAppearance;
    FUpdating: Boolean;
    FLanguage: IUiLanguage;
    FKeys: TDictionary<Word, TProc>;
    FGesture: TBookmarkDragGesture;
    FPendingDragId: string;
    procedure BeginPendingDrag;
    procedure ClearInsertLine;
    procedure ShowRowInsertLine(const ALineRect: TRectF);
    function ItemBounds(out AIds: TArray<string>; out ABounds: TArray<TRectF>): Boolean;
    procedure EditCurrentCell;
    function IdAt(ARow: Integer): string;
    function SelectedId: string;
    procedure CreateFolder;
  public
    destructor Destroy; override;
    procedure CreateFolderNamed(const AName: string);
    procedure Attach(APresenter: TBookmarkDirectoryPresenter;
      const AAppearance: TFilePanelAppearance; const ALanguage: IUiLanguage = nil);
    procedure ApplyLanguage(const ALanguage: IUiLanguage);
    procedure SetPeer(const APeer: TFunc<string>);
    procedure Reset;
    function GroupId: string;
    procedure ShowBookmarkDirectory(const APath: string; const AItems: TArray<TBookmark>);
    procedure ShowBookmarkEditorStatus(const AText: string);
  end;

implementation

uses
  FMX.Grid.Style, FF2P.Fmx.FileOperationDialog;

{$R *.fmx}

destructor TBookmarkEditPane.Destroy;
begin
  TThread.RemoveQueuedEvents(nil, BeginPendingDrag);
  FKeys.Free;
  FPresenter.Free;
  inherited;
end;

procedure TBookmarkEditPane.Attach(APresenter: TBookmarkDirectoryPresenter;
  const AAppearance: TFilePanelAppearance; const ALanguage: IUiLanguage);
begin
  FPresenter := APresenter;
  FAppearance := AAppearance;
  FLanguage := ALanguage;
  Rows.RowHeight := AAppearance.RowHeight;
  FPrompt := TFileCommandPrompt.Create(Self, ALanguage);
  Rows.OnDblClick := OpenRow;
  Rows.OnKeyDown := RowKeyDown;
  Rows.OnMouseDown := GridMouseDown;
  Rows.OnMouseMove := GridMouseMove;
  Rows.AutoCapture := True;
  Rows.OnDragOver := DropOver;
  Rows.OnDragDrop := DropItem;
  Rows.OnDragLeave := GridDragLeave;
  FKeys := TDictionary<Word, TProc>.Create;
  FKeys.Add(vkReturn,
    procedure begin OpenRow(Rows); end);
  FKeys.Add(vkBack,
    procedure begin FPresenter.Up; end);
  FKeys.Add(vkInsert,
    procedure begin FPresenter.ToggleMark(SelectedId); end);
  FKeys.Add(vkF2,
    procedure begin EditCurrentCell; end);
  FKeys.Add(vkF5,
    procedure begin FPresenter.CopySelection(SelectedId, FPeerGroup()); end);
  FKeys.Add(vkF6,
    procedure begin FPresenter.MoveSelection(SelectedId, FPeerGroup()); end);
  FKeys.Add(vkF7,
    procedure begin CreateFolder; end);
  FKeys.Add(vkF8,
    procedure begin FPresenter.RemoveSelection(SelectedId); end);
  FKeys.Add(vkDelete, FKeys[vkF8]);
end;

procedure TBookmarkEditPane.ApplyLanguage(const ALanguage: IUiLanguage);
begin
  FLanguage := ALanguage;
  AliasColumn.Header := UiText(ALanguage, 'bookmark.alias', 'Alias');
  AddressColumn.Header := UiText(ALanguage, 'bookmark.target_path', 'Target path');
  if Assigned(FPrompt) then
    FPrompt := TFileCommandPrompt.Create(Self, ALanguage);
  if Assigned(FPresenter) then
    FPresenter.Refresh;
end;

procedure TBookmarkEditPane.SetPeer(const APeer: TFunc<string>);
begin
  FPeerGroup := APeer;
end;

procedure TBookmarkEditPane.Reset;
begin
  FPresenter.Reset;
end;

function TBookmarkEditPane.GroupId: string;
begin
  Result := FPresenter.GroupId;
end;

function TBookmarkEditPane.IdAt(ARow: Integer): string;
begin
  if (ARow >= 0) and (ARow < Length(FItems)) then
    Exit(FItems[ARow].Id);
  Result := '';
end;

function TBookmarkEditPane.SelectedId: string;
begin
  Result := IdAt(Rows.Row);
end;

procedure TBookmarkEditPane.ShowBookmarkDirectory(const APath: string; const AItems: TArray<TBookmark>);
var
  Index, Cursor: Integer;
  Previous: string;
begin
  ClearInsertLine;
  Previous := SelectedId;
  Cursor := Rows.Row;
  FItems := AItems;
  PathLabel.Text := APath;
  if APath = '' then
    PathLabel.Text := UiText(FLanguage, 'bookmark.title', 'Bookmarks');
  FUpdating := True;
  Rows.BeginUpdate;
  try
    Rows.RowCount := Length(AItems);
    for Index := 0 to High(AItems) do
    begin
      Rows.Cells[0, Index] := AItems[Index].Title;
      Rows.Cells[1, Index] := AItems[Index].Address;
      if AItems[Index].Id = Previous then
        Cursor := Index;
    end;
    if Rows.RowCount > 0 then
    begin
      if (Cursor < 0) or (Cursor >= Rows.RowCount) then
        Cursor := 0;
      Rows.Row := Cursor;
    end;
  finally
    Rows.EndUpdate;
    FUpdating := False;
  end;
end;

procedure TBookmarkEditPane.ShowBookmarkEditorStatus(const AText: string);
begin
  StatusLabel.Text := AText;
end;

procedure TBookmarkEditPane.OpenRow(Sender: TObject);
begin
  if Rows.Row >= 0 then
    FPresenter.Open(SelectedId);
end;

procedure TBookmarkEditPane.RowKeyDown(Sender: TObject; var Key: Word; var KeyChar: WideChar;
  Shift: TShiftState);
var
  Action: TProc;
begin
  if Rows.EditorMode or (Shift <> []) or not FKeys.TryGetValue(Key, Action) then
    Exit;
  Action();
  Key := 0;
  KeyChar := #0;
end;

procedure TBookmarkEditPane.EditCurrentCell;
begin
  if (SelectedId <> '') and ((Rows.Col = 0) or (FPresenter.Item(SelectedId).Kind = bkLink)) then
    Rows.EditorMode := True;
end;

procedure TBookmarkEditPane.CreateFolder;
var
  Name: string;
begin
  if FPrompt.AskName(UiText(FLanguage, 'bookmark.create_folder_prompt',
    'Create bookmark folder'), '', Name) then
    CreateFolderNamed(Name);
end;

procedure TBookmarkEditPane.CreateFolderNamed(const AName: string);
begin
  FPresenter.Add(bkFolder, AName, '');
end;

procedure TBookmarkEditPane.EditDone(Sender: TObject; const ACol, ARow: Integer);
var
  Id: string;
begin
  if FUpdating then
    Exit;
  Id := IdAt(ARow);
  FPresenter.EditCell(Id, Rows.Cells[ACol, ARow], ACol = 1);
  FPresenter.Refresh;
end;

procedure TBookmarkEditPane.DrawBackground(Sender: TObject; const Canvas: TCanvas;
  const Column: TColumn; const Bounds: TRectF; const Row: Integer; const Value: TValue;
  const State: TGridDrawStates);
var
  Color: TAlphaColor;
  Saved: TCanvasSaveState;
begin
  if not Assigned(FPresenter) or (Row < 0) or (Row >= Length(FItems)) then
    Exit;
  Color := FileRowBackground(0, FPresenter.Marked(FItems[Row].Id), Rows.Row = Row, FAppearance);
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

procedure TBookmarkEditPane.DropOver(Sender: TObject; const Data: TDragObject; const Point: TPointF;
  var Operation: TDragOperation);
var
  Drag: TBookmarkDrop;
  Row, Gap: Integer;
  Target: TBookmark;
  Rect: TRect;
  AbsPoint: TPointF;
  Ids: TArray<string>;
  Bounds: TArray<TRectF>;
  Items: TArray<TBookmarkDropItem>;
  LineRect: TRectF;
begin
  Operation := TDragOperation.None;
  ClearInsertLine;
  if not TryBookmarkDrag(Data, Drag) or (Drag.LinkId = '') then
    Exit;
  Operation := TDragOperation.Move;
  AbsPoint := Rows.LocalToAbsolute(Point);
  Row := Rows.RowByPoint(Point.X, Point.Y);
  if Row >= 0 then
  begin
    Target := FPresenter.Item(IdAt(Row));
    if (Target.Id <> '') and (Target.Kind = bkFolder) then
    begin
      Rect := Rows.CellRect(0, Row);
      if BookmarkDropAction(TRectF.Create(Rect.Left, Rect.Top, Rect.Right, Rect.Bottom),
        Point, True, True) = bdaInto then
        Exit;
    end;
  end;
  if not ItemBounds(Ids, Bounds) then
    Exit;
  Items := BookmarkDropItems(Ids, Bounds, True);
  Gap := BookmarkDropGap(Items, AbsPoint.Y);
  LineRect := BookmarkInsertLineRect(Rows.AbsoluteRect, Bounds, Gap, True);
  ShowRowInsertLine(LineRect);
end;

procedure TBookmarkEditPane.DropItem(Sender: TObject; const Data: TDragObject; const Point: TPointF);
var
  Drag: TBookmarkDrop;
  Row, Gap: Integer;
  Target: TBookmark;
  Action: TBookmarkDropAction;
  Parent: string;
  Rect: TRect;
  AbsPoint: TPointF;
  Ids: TArray<string>;
  Bounds: TArray<TRectF>;
  Items: TArray<TBookmarkDropItem>;
begin
  ClearInsertLine;
  if not TryBookmarkDrag(Data, Drag) or (Drag.LinkId = '') then
    Exit;
  Parent := FPresenter.GroupId;
  AbsPoint := Rows.LocalToAbsolute(Point);
  Row := Rows.RowByPoint(Point.X, Point.Y);
  if Row >= 0 then
  begin
    Target := FPresenter.Item(IdAt(Row));
    if (Target.Id <> '') and (Target.Kind = bkFolder) then
    begin
      Rect := Rows.CellRect(0, Row);
      Action := BookmarkDropAction(TRectF.Create(Rect.Left, Rect.Top, Rect.Right, Rect.Bottom),
        Point, True, True);
      if Action = bdaInto then
      begin
        FPresenter.Reorder(Drag.LinkId, Target.Id, MaxInt);
        Exit;
      end;
    end;
  end;
  ItemBounds(Ids, Bounds);
  Items := BookmarkDropItems(Ids, Bounds, True);
  Gap := BookmarkInsertIndex(Items, AbsPoint.Y, Drag.LinkId);
  FPresenter.Reorder(Drag.LinkId, Parent, Gap);
end;

procedure TBookmarkEditPane.GridMouseDown(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Single);
var
  Row: Integer;
begin
  FGesture.Arm('', X, Y);
  if Button = TMouseButton.mbLeft then
  begin
    Row := Rows.RowByPoint(X, Y);
    FGesture.Arm(IdAt(Row), X, Y);
  end;
end;

procedure TBookmarkEditPane.GridMouseMove(Sender: TObject; Shift: TShiftState; X, Y: Single);
var
  Id: string;
begin
  if not (ssLeft in Shift) then
  begin
    FGesture.Arm('', X, Y);
    Exit;
  end;
  Id := FGesture.Take(X, Y);
  if (Id = '') or (FPendingDragId <> '') then
    Exit;
  FPendingDragId := Id;
  TThread.ForceQueue(nil, BeginPendingDrag);
end;

procedure TBookmarkEditPane.BeginPendingDrag;
var
  Id: string;
begin
  Id := FPendingDragId;
  FPendingDragId := '';
  if Id <> '' then
    StartLinkDrag(Id, Rows);
end;

procedure TBookmarkEditPane.GridDragLeave(Sender: TObject);
begin
  ClearInsertLine;
end;

procedure TBookmarkEditPane.ClearInsertLine;
begin
  if Assigned(InsertLine) then
    InsertLine.Visible := False;
end;

procedure TBookmarkEditPane.ShowRowInsertLine(const ALineRect: TRectF);
var
  Local: TPointF;
begin
  if not Assigned(InsertLine) then
    Exit;
  Local := Self.AbsoluteToLocal(PointF(ALineRect.Left, ALineRect.Top));
  InsertLine.Position.X := Local.X;
  InsertLine.Position.Y := Local.Y;
  InsertLine.Width := ALineRect.Width;
  InsertLine.Height := ALineRect.Height;
  InsertLine.Visible := True;
  InsertLine.BringToFront;
end;

function TBookmarkEditPane.ItemBounds(out AIds: TArray<string>;
  out ABounds: TArray<TRectF>): Boolean;
var
  Index, Count: Integer;
  Rect: TRect;
  TopLeft, BottomRight: TPointF;
begin
  SetLength(AIds, Length(FItems));
  SetLength(ABounds, Length(FItems));
  Count := 0;
  for Index := 0 to High(FItems) do
    if FItems[Index].Id <> '' then
    begin
      Rect := Rows.CellRect(0, Index);
      TopLeft := Rows.LocalToAbsolute(PointF(Rect.Left, Rect.Top));
      BottomRight := Rows.LocalToAbsolute(PointF(Rect.Right, Rect.Bottom));
      AIds[Count] := FItems[Index].Id;
      ABounds[Count] := TRectF.Create(TopLeft.X, TopLeft.Y, BottomRight.X, BottomRight.Y);
      Inc(Count);
    end;
  SetLength(AIds, Count);
  SetLength(ABounds, Count);
  Result := Count > 0;
end;

end.
