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
  FF2P.Presentation.FileView,
  FF2P.Presentation.Copy,
  FF2P.Core.Bookmarks,
  FF2P.Presentation.BookmarkEditor,
  FF2P.Fmx.BookmarkDrag;

type
  TBookmarkEditPane = class(TFrame, IBookmarkDirectoryView)
    PathLabel: TLabel;
    Rows: TStringGrid;
    AliasColumn: TStringColumn;
    AddressColumn: TStringColumn;
    StatusLabel: TLabel;
    procedure OpenRow(Sender: TObject);
    procedure RowKeyDown(Sender: TObject; var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
    procedure EditDone(Sender: TObject; const ACol, ARow: Integer);
    procedure DrawBackground(Sender: TObject; const Canvas: TCanvas; const Column: TColumn;
      const Bounds: TRectF; const Row: Integer; const Value: TValue; const State: TGridDrawStates);
    procedure DropOver(Sender: TObject; const Data: TDragObject; const Point: TPointF;
      var Operation: TDragOperation);
    procedure DropItem(Sender: TObject; const Data: TDragObject; const Point: TPointF);
  private
    FPresenter: TBookmarkDirectoryPresenter;
    FPeerGroup: TFunc<string>;
    FItems: TArray<TBookmark>;
    FPrompt: IFileNamePrompt;
    FAppearance: TFilePanelAppearance;
    FUpdating: Boolean;
    FKeys: TDictionary<Word, TProc>;
    procedure EditCurrentCell;
    function IdAt(ARow: Integer): string;
    function SelectedId: string;
    procedure CreateFolder;
  public
    destructor Destroy; override;
    procedure CreateFolderNamed(const AName: string);
    procedure Attach(APresenter: TBookmarkDirectoryPresenter; const AAppearance: TFilePanelAppearance);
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
  FKeys.Free;
  FPresenter.Free;
  inherited;
end;

procedure TBookmarkEditPane.Attach(APresenter: TBookmarkDirectoryPresenter;
  const AAppearance: TFilePanelAppearance);
begin
  FPresenter := APresenter;
  FAppearance := AAppearance;
  Rows.RowHeight := AAppearance.RowHeight;
  FPrompt := TFileCommandPrompt.Create(Self);
  Rows.OnDblClick := OpenRow;
  Rows.OnKeyDown := RowKeyDown;
  Rows.OnDragOver := DropOver;
  Rows.OnDragDrop := DropItem;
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
  Previous := SelectedId;
  Cursor := Rows.Row;
  FItems := AItems;
  PathLabel.Text := APath;
  if APath = '' then
    PathLabel.Text := 'Bookmarks';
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
  if FPrompt.AskName('Create bookmark folder', '', Name) then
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
begin
  Operation := TDragOperation.None;
  if TryBookmarkDrag(Data, Drag) and (Drag.LinkId <> '') then
    Operation := TDragOperation.Move;
end;

procedure TBookmarkEditPane.DropItem(Sender: TObject; const Data: TDragObject; const Point: TPointF);
var
  Drag: TBookmarkDrop;
  Row: Integer;
  Target: TBookmark;
  Parent: string;
begin
  if not TryBookmarkDrag(Data, Drag) or (Drag.LinkId = '') then
    Exit;
  Parent := FPresenter.GroupId;
  Row := Rows.RowByPoint(Point.X, Point.Y);
  if Row >= 0 then
  begin
    Target := FPresenter.Item(IdAt(Row));
    if (Target.Id <> '') and (Target.Kind = bkFolder) then
      Parent := Target.Id;
  end;
  FPresenter.Move(Drag.LinkId, Parent);
end;

end.
