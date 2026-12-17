unit FF2P.Presentation.BookmarkEditor;

interface

uses
  System.SysUtils,
  System.Generics.Collections,
  FF2P.Core.Bookmarks;

type
  IBookmarkDirectoryView = interface
    procedure ShowBookmarkDirectory(const APath: string; const AItems: TArray<TBookmark>);
    procedure ShowBookmarkEditorStatus(const AText: string);
  end;

  TBookmarkDirectoryPresenter = class
  private
    FModel: IBookmarks;
    FView: IBookmarkDirectoryView;
    FGroup: string;
    FSubscription: Integer;
    FMarks: TDictionary<string, Byte>;
    procedure Apply(const AChange: TProc);
    function Find(const AId: string): TBookmark;
    function Selection(const AFallback: string): TArray<string>;
  public
    constructor Create(const AView: IBookmarkDirectoryView; const AModel: IBookmarks);
    destructor Destroy; override;
    procedure Refresh;
    procedure Reset;
    procedure Up;
    procedure Open(const AId: string);
    procedure Add(AKind: TBookmarkKind; const ATitle, AAddress: string);
    procedure Edit(const AId, ATitle, AAddress: string);
    procedure Move(const AId, ATargetGroup: string);
    procedure Reorder(const AId, AParentId: string; AIndex: Integer);
    procedure EditCell(const AId, AValue: string; AAddress: Boolean);
    procedure ToggleMark(const AId: string);
    function Marked(const AId: string): Boolean;
    procedure CopySelection(const AFallback, ATarget: string);
    procedure MoveSelection(const AFallback, ATarget: string);
    procedure RemoveSelection(const AFallback: string);
    function Item(const AId: string): TBookmark;
    property GroupId: string read FGroup;
  end;

implementation

constructor TBookmarkDirectoryPresenter.Create(const AView: IBookmarkDirectoryView;
  const AModel: IBookmarks);
begin
  inherited Create;
  FView := AView;
  FModel := AModel;
  FMarks := TDictionary<string, Byte>.Create;
  FSubscription := FModel.Subscribe(
    procedure
    begin
      Refresh;
    end);
end;

destructor TBookmarkDirectoryPresenter.Destroy;
begin
  FModel.Unsubscribe(FSubscription);
  FMarks.Free;
  inherited;
end;

function TBookmarkDirectoryPresenter.Find(const AId: string): TBookmark;
var
  Items: TArray<TBookmark>;
  Index: Integer;
begin
  Result := Default(TBookmark);
  Items := FModel.Snapshot;
  Index := BookmarkIndex(Items, AId);
  if Index >= 0 then
    Result := Items[Index];
end;

function TBookmarkDirectoryPresenter.Item(const AId: string): TBookmark;
begin
  Result := Find(AId);
end;

procedure TBookmarkDirectoryPresenter.Refresh;
var
  Items, Rows: TArray<TBookmark>;
  Parent: TBookmark;
begin
  Items := FModel.Snapshot;
  if (FGroup <> '') and (BookmarkIndex(Items, FGroup) < 0) then
    FGroup := '';
  Rows := BookmarkChildren(Items, FGroup);
  if FGroup <> '' then
  begin
    Parent := Default(TBookmark);
    Parent.Title := '..';
    Parent.Kind := bkFolder;
    Rows := [Parent] + Rows;
  end;
  FView.ShowBookmarkDirectory(BookmarkGroupPath(Items, FGroup), Rows);
end;

procedure TBookmarkDirectoryPresenter.Reset;
begin
  FGroup := '';
  FMarks.Clear;
  FView.ShowBookmarkEditorStatus('');
  Refresh;
end;

procedure TBookmarkDirectoryPresenter.Up;
begin
  FMarks.Clear;
  FGroup := BookmarkParent(FModel.Snapshot, FGroup);
  Refresh;
end;

procedure TBookmarkDirectoryPresenter.Open(const AId: string);
var
  Entry: TBookmark;
begin
  if AId = '' then
  begin
    Up;
    Exit;
  end;
  Entry := Find(AId);
  if (Entry.Id <> '') and (Entry.Kind = bkFolder) then
  begin
    FMarks.Clear;
    FGroup := Entry.Id;
    Refresh;
  end;
end;

procedure TBookmarkDirectoryPresenter.Apply(const AChange: TProc);
begin
  try
    AChange();
    FView.ShowBookmarkEditorStatus('');
  except
    on Error: Exception do
      FView.ShowBookmarkEditorStatus(Error.Message);
  end;
end;

procedure TBookmarkDirectoryPresenter.Add(AKind: TBookmarkKind; const ATitle, AAddress: string);
begin
  Apply(procedure
    begin
      FModel.Add(AKind, FGroup, ATitle, AAddress);
    end);
end;

procedure TBookmarkDirectoryPresenter.Edit(const AId, ATitle, AAddress: string);
begin
  if AId <> '' then
    Apply(procedure
      begin
        FModel.Edit(AId, ATitle, AAddress);
      end);
end;

procedure TBookmarkDirectoryPresenter.Move(const AId, ATargetGroup: string);
begin
  if AId <> '' then
    Apply(procedure
      begin
        FModel.Move(AId, ATargetGroup);
      end);
end;

procedure TBookmarkDirectoryPresenter.Reorder(const AId, AParentId: string; AIndex: Integer);
begin
  if AId <> '' then
    Apply(procedure
      begin
        FModel.MoveTo(AId, AParentId, AIndex);
      end);
end;

procedure TBookmarkDirectoryPresenter.EditCell(const AId, AValue: string; AAddress: Boolean);
var
  Entry: TBookmark;
begin
  Entry := Find(AId);
  if Entry.Id = '' then
    Exit;
  if AAddress then
  begin
    if Entry.Kind = bkLink then
      Edit(Entry.Id, Entry.Title, AValue);
    Exit;
  end;
  Edit(Entry.Id, AValue, Entry.Address);
end;

procedure TBookmarkDirectoryPresenter.ToggleMark(const AId: string);
begin
  if AId = '' then
    Exit;
  if Marked(AId) then
    FMarks.Remove(AId)
  else
    FMarks.Add(AId, 0);
  Refresh;
end;

function TBookmarkDirectoryPresenter.Marked(const AId: string): Boolean;
begin
  Result := FMarks.ContainsKey(AId);
end;

function TBookmarkDirectoryPresenter.Selection(const AFallback: string): TArray<string>;
var
  Entry: TBookmark;
  Ids: TList<string>;
begin
  Ids := TList<string>.Create;
  try
    for Entry in BookmarkChildren(FModel.Snapshot, FGroup) do
      if Marked(Entry.Id) then
        Ids.Add(Entry.Id);
    if (Ids.Count = 0) and (AFallback <> '') then
      Ids.Add(AFallback);
    Result := Ids.ToArray;
  finally
    Ids.Free;
  end;
end;

procedure TBookmarkDirectoryPresenter.CopySelection(const AFallback, ATarget: string);
begin
  Apply(procedure
    begin
      FModel.CopyItems(Selection(AFallback), ATarget);
    end);
end;

procedure TBookmarkDirectoryPresenter.MoveSelection(const AFallback, ATarget: string);
begin
  Apply(procedure
    begin
      FModel.MoveItems(Selection(AFallback), ATarget);
    end);
end;

procedure TBookmarkDirectoryPresenter.RemoveSelection(const AFallback: string);
begin
  Apply(procedure
    begin
      FModel.RemoveItems(Selection(AFallback));
    end);
end;

end.
