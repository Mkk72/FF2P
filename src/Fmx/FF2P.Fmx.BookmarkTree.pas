unit FF2P.Fmx.BookmarkTree;

interface

uses
  System.Classes,
  System.Types,
  FF2P.Fmx.BookmarkDrag,
  System.Generics.Collections,
  System.SysUtils,
  System.UITypes,
  FMX.Types,
  FMX.Controls,
  FMX.Controls.Presentation,
  FMX.Forms,
  FMX.Layouts,
  FMX.StdCtrls,
  FMX.Edit,
  FMX.ListBox,
  FMX.TreeView,
  FF2P.Core.Bookmarks,
  FF2P.Presentation.Language,
  FF2P.Presentation.Bookmarks;

type
  TBookmarkTreeFrame = class(TFrame, IBookmarksView)
    Heading: TLabel;
    Tree: TTreeView;
    Details: TLayout;
    NameEdit: TEdit;
    AddressEdit: TEdit;
    ParentLabel: TLabel;
    ParentEdit: TComboBox;
    AddRow: TLayout;
    GroupButton: TButton;
    LinkButton: TButton;
    ChangeRow: TLayout;
    RenameButton: TButton;
    MoveButton: TButton;
    DeleteButton: TButton;
    StatusText: TLabel;
    procedure TreeChanged(Sender: TObject);
    procedure TreeOpened(Sender: TObject);
    procedure TreeKeyDown(Sender: TObject; var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
    procedure AddGroup(Sender: TObject);
    procedure AddLink(Sender: TObject);
    procedure RenameItem(Sender: TObject);
    procedure MoveItem(Sender: TObject);
    procedure DeleteItem(Sender: TObject);
  private
    FPresenter: TBookmarkPresenter;
    FLinkDrag: TBookmarkLinkDrag;
    FItems: TArray<TBookmark>;
    FParents: TArray<string>;
    FNodes: TDictionary<string, TTreeViewItem>;
    FUpdating: Boolean;
    FLanguage: IUiLanguage;
    function Selected: TBookmark;
    function Destination: string;
    procedure RenderBranch(const AParentId: string; AContainer: TFmxObject;
      AExpanded: TDictionary<string, Byte>);
    function DropTarget(Sender: TObject; const APoint: TPointF): string;
    procedure FolderDragOver(Sender: TObject; const Data: TDragObject; const Point: TPointF;
      var Operation: TDragOperation);
    procedure FolderDropped(Sender: TObject; const Data: TDragObject; const Point: TPointF);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Attach(APresenter: TBookmarkPresenter);
    procedure ShowBookmarks(const AItems: TArray<TBookmark>);
    procedure ShowBookmarkStatus(const AMessage: string);
    procedure ApplyLanguage(const ALanguage: IUiLanguage);
  end;

implementation

{$R *.fmx}

constructor TBookmarkTreeFrame.Create(AOwner: TComponent);
begin
  inherited;
  FNodes := TDictionary<string, TTreeViewItem>.Create;
end;

destructor TBookmarkTreeFrame.Destroy;
begin
  FLinkDrag.Free;
  FPresenter.Free;
  FPresenter := nil;
  FNodes.Free;
  inherited;
end;

procedure TBookmarkTreeFrame.Attach(APresenter: TBookmarkPresenter);
begin
  FPresenter := APresenter;
  FLinkDrag := TBookmarkLinkDrag.Create(Tree);
  Tree.OnDragOver := FolderDragOver;
  Tree.OnDragDrop := FolderDropped;
  FPresenter.Refresh;
end;

procedure TBookmarkTreeFrame.ApplyLanguage(const ALanguage: IUiLanguage);
begin
  FLanguage := ALanguage;
  Heading.Text := UiText(ALanguage, 'bookmark.title', 'Bookmarks');
  NameEdit.TextPrompt := UiText(ALanguage, 'bookmark.name_prompt', 'Name');
  AddressEdit.TextPrompt := UiText(ALanguage, 'bookmark.path_prompt', 'Folder path');
  ParentLabel.Text := UiText(ALanguage, 'bookmark.parent_group', 'Parent group');
  GroupButton.Text := UiText(ALanguage, 'bookmark.new_group', 'New group');
  LinkButton.Text := UiText(ALanguage, 'bookmark.new_link', 'New link');
  RenameButton.Text := UiText(ALanguage, 'bookmark.rename', 'Rename');
  MoveButton.Text := UiText(ALanguage, 'bookmark.move', 'Move');
  DeleteButton.Text := UiText(ALanguage, 'bookmark.remove', 'Remove');
  if Assigned(FPresenter) then
    FPresenter.Refresh;
end;

function TBookmarkTreeFrame.Selected: TBookmark;
var
  Index: Integer;
begin
  Result := Default(TBookmark);
  if not Assigned(Tree.Selected) then
    Exit;
  Index := BookmarkIndex(FItems, Tree.Selected.TagString);
  if Index >= 0 then
    Result := FItems[Index];
end;

function TBookmarkTreeFrame.Destination: string;
begin
  if (ParentEdit.ItemIndex < 0) or (ParentEdit.ItemIndex >= Length(FParents)) then
    Exit('');
  Result := FParents[ParentEdit.ItemIndex];
end;

procedure TBookmarkTreeFrame.RenderBranch(const AParentId: string; AContainer: TFmxObject;
  AExpanded: TDictionary<string, Byte>);
var
  Entry: TBookmark;
  Node: TTreeViewItem;
begin
  for Entry in BookmarkChildren(FItems, AParentId) do
  begin
    Node := TTreeViewItem.Create(Tree);
    Node.TagString := Entry.Id;
    Node.Text := Entry.Title;
    Node.Parent := AContainer;
    FNodes.Add(Entry.Id, Node);
    if Entry.Kind = bkLink then
      FLinkDrag.AttachRow(Node, Entry.Id);
    if Entry.Kind = bkFolder then
    begin
      RenderBranch(Entry.Id, Node, AExpanded);
      Node.IsExpanded := AExpanded.ContainsKey(Entry.Id);
    end;
  end;
end;

procedure TBookmarkTreeFrame.ShowBookmarks(const AItems: TArray<TBookmark>);
var
  Expanded: TDictionary<string, Byte>;
  Pair: TPair<string, TTreeViewItem>;
  Entry: TBookmark;
  SelectedId: string;
  SelectedNode: TTreeViewItem;
begin
  SelectedId := Selected.Id;
  Expanded := TDictionary<string, Byte>.Create;
  FUpdating := True;
  Tree.BeginUpdate;
  ParentEdit.Items.BeginUpdate;
  try
    for Pair in FNodes do
      if Pair.Value.IsExpanded then
        Expanded.Add(Pair.Key, 0);
    Tree.Clear;
    FNodes.Clear;
    FItems := AItems;
    RenderBranch('', Tree, Expanded);

    ParentEdit.Items.Clear;
    ParentEdit.Items.Add(UiText(FLanguage, 'bookmark.root_group', 'Root'));
    FParents := [''];
    for Entry in FItems do
      if Entry.Kind = bkFolder then
      begin
        FParents := FParents + [Entry.Id];
        ParentEdit.Items.Add(BookmarkGroupPath(FItems, Entry.Id));
      end;
    ParentEdit.ItemIndex := 0;
  finally
    ParentEdit.Items.EndUpdate;
    Tree.EndUpdate;
    FUpdating := False;
    Expanded.Free;
  end;
  if FNodes.TryGetValue(SelectedId, SelectedNode) then
    Tree.Selected := SelectedNode
  else
    TreeChanged(nil);
end;

procedure TBookmarkTreeFrame.ShowBookmarkStatus(const AMessage: string);
begin
  StatusText.Text := AMessage;
end;

procedure TBookmarkTreeFrame.TreeChanged(Sender: TObject);
var
  Entry: TBookmark;
  Index: Integer;
begin
  if FUpdating then
    Exit;
  Entry := Selected;
  NameEdit.Text := Entry.Title;
  AddressEdit.Text := Entry.Address;
  ParentEdit.ItemIndex := 0;
  for Index := 0 to High(FParents) do
    if FParents[Index] = Entry.ParentId then
    begin
      ParentEdit.ItemIndex := Index;
      Break;
    end;
end;

procedure TBookmarkTreeFrame.TreeOpened(Sender: TObject);
begin
  if Assigned(FPresenter) then
    FPresenter.OpenLink(Selected);
end;

procedure TBookmarkTreeFrame.TreeKeyDown(Sender: TObject; var Key: Word; var KeyChar: WideChar;
  Shift: TShiftState);
begin
  if Key = vkReturn then
  begin
    TreeOpened(Sender);
    Key := 0;
    KeyChar := #0;
  end;
end;

procedure TBookmarkTreeFrame.AddGroup(Sender: TObject);
begin
  FPresenter.Add(bkFolder, Destination, NameEdit.Text, '');
end;

procedure TBookmarkTreeFrame.AddLink(Sender: TObject);
begin
  FPresenter.Add(bkLink, Destination, NameEdit.Text, AddressEdit.Text);
end;

procedure TBookmarkTreeFrame.RenameItem(Sender: TObject);
begin
  FPresenter.Rename(Selected.Id, NameEdit.Text);
end;

procedure TBookmarkTreeFrame.MoveItem(Sender: TObject);
begin
  FPresenter.Move(Selected.Id, Destination);
end;

procedure TBookmarkTreeFrame.DeleteItem(Sender: TObject);
begin
  FPresenter.Remove(Selected.Id);
end;

function TBookmarkTreeFrame.DropTarget(Sender: TObject; const APoint: TPointF): string;
var
  Item: TTreeViewItem;
begin
  Result := '';
  Item := Tree.ItemByPoint(APoint.X, APoint.Y);
  if Assigned(Item) then
    Result := Item.TagString;
end;

procedure TBookmarkTreeFrame.FolderDragOver(Sender: TObject; const Data: TDragObject; const Point: TPointF;
  var Operation: TDragOperation);
var
  Drop: TBookmarkDrop;
begin
  Operation := TDragOperation.None;
  if TryBookmarkDrag(Data, Drop) then
  begin
    if Drop.LinkId <> '' then
      Operation := TDragOperation.Move
    else
      Operation := TDragOperation.Link;
  end;
end;

procedure TBookmarkTreeFrame.FolderDropped(Sender: TObject; const Data: TDragObject; const Point: TPointF);
var
  Drop: TBookmarkDrop;
  Target: string;
begin
  if not TryBookmarkDrag(Data, Drop) then
    Exit;
  Target := DropTarget(Sender, Point);
  if Drop.Group then
    FPresenter.RefuseGroupDrop
  else if Drop.LinkId <> '' then
    FPresenter.DropLink(Drop.LinkId, Target)
  else
    FPresenter.DropFolder(Drop.Path, Target, Drop.Alias);
end;

end.
