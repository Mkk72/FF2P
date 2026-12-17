unit FF2P.Core.Bookmarks;

interface

uses
  System.SysUtils,
  System.Generics.Collections;

type
  TBookmarkKind = (bkFolder, bkLink);

  TBookmark = record
    Id: string;
    ParentId: string;
    Title: string;
    Address: string;
    Kind: TBookmarkKind;
  end;

  IBookmarkStore = interface
    function Load: TArray<TBookmark>;
    procedure Save(const AItems: TArray<TBookmark>);
  end;

  IBookmarks = interface
    function Snapshot: TArray<TBookmark>;
    function LoadError: string;
    function Subscribe(const AChanged: TProc): Integer;
    procedure Unsubscribe(AToken: Integer);
    function Add(AKind: TBookmarkKind; const AParentId, ATitle, AAddress: string): string;
    procedure Rename(const AId, ATitle: string);
    procedure Edit(const AId, ATitle, AAddress: string);
    procedure Move(const AId, AParentId: string);
    procedure MoveTo(const AId, AParentId: string; AIndex: Integer);
    procedure Remove(const AId: string);
    procedure CopyItems(const AIds: TArray<string>; const AParentId: string);
    procedure MoveItems(const AIds: TArray<string>; const AParentId: string);
    procedure RemoveItems(const AIds: TArray<string>);
  end;

  TBookmarkManager = class(TInterfacedObject, IBookmarks)
  private
    FStore: IBookmarkStore;
    FItems: TArray<TBookmark>;
    FLoadError: string;
    FNextToken: Integer;
    FListeners: TDictionary<Integer, TProc>;
    procedure Commit(const AItems: TArray<TBookmark>);
  public
    constructor Create(const AStore: IBookmarkStore);
    destructor Destroy; override;
    function Snapshot: TArray<TBookmark>;
    function LoadError: string;
    function Subscribe(const AChanged: TProc): Integer;
    procedure Unsubscribe(AToken: Integer);
    function Add(AKind: TBookmarkKind; const AParentId, ATitle, AAddress: string): string;
    procedure Rename(const AId, ATitle: string);
    procedure Edit(const AId, ATitle, AAddress: string);
    procedure Move(const AId, AParentId: string);
    procedure MoveTo(const AId, AParentId: string; AIndex: Integer);
    procedure Remove(const AId: string);
    procedure CopyItems(const AIds: TArray<string>; const AParentId: string);
    procedure MoveItems(const AIds: TArray<string>; const AParentId: string);
    procedure RemoveItems(const AIds: TArray<string>);
  end;

procedure EnsureWindowsDocumentBookmarks(const ABookmarks: IBookmarks;
  const AAccount, ADocuments, APublicDocuments: string);
function BookmarkCaption(const AItem: TBookmark): string;
function BookmarkGroupPath(const AItems: TArray<TBookmark>; const AGroupId: string): string;
function BookmarkParent(const AItems: TArray<TBookmark>; const AId: string): string;
function BookmarkIndex(const AItems: TArray<TBookmark>; const AId: string): Integer;
function BookmarkChildren(const AItems: TArray<TBookmark>; const AParentId: string): TArray<TBookmark>;

function BookmarkLinkName(const APath: string): string;

implementation

function EnsureBookmarkChild(const ABookmarks: IBookmarks; AKind: TBookmarkKind;
  const AParent, ATitle, AAddress: string): string;
var
  Item: TBookmark;
begin
  for Item in BookmarkChildren(ABookmarks.Snapshot, AParent) do
    if (Item.Kind = AKind) and SameText(Item.Title, ATitle) then
      Exit(Item.Id);
  Result := ABookmarks.Add(AKind, AParent, ATitle, AAddress);
end;

procedure EnsureWindowsDocumentBookmarks(const ABookmarks: IBookmarks;
  const AAccount, ADocuments, APublicDocuments: string);
var
  RootId, AccountId, PublicId: string;
begin
  RootId := EnsureBookmarkChild(ABookmarks, bkFolder, '', 'win', '');
  AccountId := EnsureBookmarkChild(ABookmarks, bkFolder, RootId, AAccount, '');
  PublicId := EnsureBookmarkChild(ABookmarks, bkFolder, RootId, 'public', '');
  EnsureBookmarkChild(ABookmarks, bkLink, AccountId, 'Documents', ADocuments);
  EnsureBookmarkChild(ABookmarks, bkLink, PublicId, 'Documents', APublicDocuments);
end;

function BookmarkLinkName(const APath: string): string;
var
  Path: string;
  Index: Integer;
begin
  Path := APath.Trim;
  Index := Length(Path);
  while (Index > 0) and CharInSet(Path[Index], ['/', '\']) do
    Dec(Index);
  if Index = 0 then
    Exit(Path);
  SetLength(Path, Index);
  while (Index > 0) and not CharInSet(Path[Index], ['/', '\']) do
    Dec(Index);
  Result := Copy(Path, Index + 1, MaxInt);
end;

function BookmarkIndex(const AItems: TArray<TBookmark>; const AId: string): Integer;
var
  Index: Integer;
begin
  for Index := 0 to High(AItems) do
    if AItems[Index].Id = AId then
      Exit(Index);
  Result := -1;
end;

function BookmarkCaption(const AItem: TBookmark): string;
begin
  Result := AItem.Title;
end;

function BookmarkParent(const AItems: TArray<TBookmark>; const AId: string): string;
var
  Index: Integer;
begin
  Index := BookmarkIndex(AItems, AId);
  if Index < 0 then
    Exit('');
  Result := AItems[Index].ParentId;
end;

function BookmarkGroupPath(const AItems: TArray<TBookmark>; const AGroupId: string): string;
var
  Id: string;
  Index: Integer;
begin
  Result := '';
  Id := AGroupId;
  while Id <> '' do
  begin
    Index := BookmarkIndex(AItems, Id);
    if Index < 0 then
      Exit;
    if Result = '' then
      Result := AItems[Index].Title
    else
      Result := AItems[Index].Title + ' / ' + Result;
    Id := AItems[Index].ParentId;
  end;
end;

function RequireBookmark(const AItems: TArray<TBookmark>; const AId: string): Integer;
begin
  Result := BookmarkIndex(AItems, AId);
  if Result < 0 then
    raise EArgumentException.CreateFmt('Unknown bookmark: %s', [AId]);
end;

function BookmarkChildren(const AItems: TArray<TBookmark>; const AParentId: string): TArray<TBookmark>;
var
  Items: TList<TBookmark>;
  Item: TBookmark;
begin
  Items := TList<TBookmark>.Create;
  try
    for Item in AItems do
      if Item.ParentId = AParentId then
        Items.Add(Item);
    Result := Items.ToArray;
  finally
    Items.Free;
  end;
end;

procedure Validate(const AItems: TArray<TBookmark>);
var
  Item: TBookmark;
  Ids: TDictionary<string, Integer>;
  Index, ParentIndex, Depth: Integer;
  ParentId: string;
begin
  Ids := TDictionary<string, Integer>.Create;
  try
    for Index := 0 to High(AItems) do
    begin
      Item := AItems[Index];
      if (Item.Id = '') or not Ids.TryAdd(Item.Id, Index) then
        raise EArgumentException.Create('A bookmark requires a unique ID');
      if Item.Title.Trim = '' then
        raise EArgumentException.Create('Enter a name');
      if (Item.Kind = bkLink) and (Item.Address.Trim = '') then
        raise EArgumentException.Create('Enter a folder path');
      if (Item.Kind = bkFolder) and (Item.Address <> '') then
        raise EArgumentException.Create('A bookmark group cannot have a file-system path');
    end;

    for Item in AItems do
    begin
      ParentId := Item.ParentId;
      Depth := 0;
      while ParentId <> '' do
      begin
        if (ParentId = Item.Id) or (Depth >= Ids.Count) then
          raise EArgumentException.Create('A group cannot be moved into itself or its descendants');
        if not Ids.TryGetValue(ParentId, ParentIndex) or (AItems[ParentIndex].Kind <> bkFolder) then
          raise EArgumentException.Create('Choose an existing bookmark group');
        ParentId := AItems[ParentIndex].ParentId;
        Inc(Depth);
      end;
    end;
  finally
    Ids.Free;
  end;
end;

constructor TBookmarkManager.Create(const AStore: IBookmarkStore);
var
  Loaded: TArray<TBookmark>;
begin
  inherited Create;
  FStore := AStore;
  FListeners := TDictionary<Integer, TProc>.Create;
  try
    Loaded := FStore.Load;
    Validate(Loaded);
    FItems := Loaded;
  except
    on Error: Exception do
      FLoadError := Error.Message;
  end;
end;

destructor TBookmarkManager.Destroy;
begin
  FListeners.Free;
  inherited;
end;

function TBookmarkManager.Snapshot: TArray<TBookmark>;
begin
  Result := System.Copy(FItems);
end;

function TBookmarkManager.LoadError: string;
begin
  Result := FLoadError;
end;

function TBookmarkManager.Subscribe(const AChanged: TProc): Integer;
begin
  Inc(FNextToken);
  Result := FNextToken;
  FListeners.Add(Result, AChanged);
end;

procedure TBookmarkManager.Unsubscribe(AToken: Integer);
begin
  FListeners.Remove(AToken);
end;

procedure TBookmarkManager.Commit(const AItems: TArray<TBookmark>);
var
  Token: Integer;
  Listener: TProc;
begin
  if FLoadError <> '' then
    raise EInOutError.Create(FLoadError);
  Validate(AItems);
  FStore.Save(AItems);
  FItems := AItems;
  for Token in FListeners.Keys.ToArray do
    if FListeners.TryGetValue(Token, Listener) then
      Listener();
end;

function NewBookmarkId: string;
var
  Id: TGUID;
begin
  if CreateGUID(Id) <> 0 then
    raise EInOutError.Create('Cannot generate bookmark ID');
  Result := GUIDToString(Id);
end;

function TBookmarkManager.Add(AKind: TBookmarkKind; const AParentId, ATitle, AAddress: string): string;
var
  Item: TBookmark;
begin
  Item.Id := NewBookmarkId;
  Item.Kind := AKind;
  Item.ParentId := AParentId;
  Item.Title := ATitle.Trim;
  Item.Address := AAddress.Trim;
  if (AKind = bkLink) and (Item.Title = '') then
    Item.Title := BookmarkLinkName(Item.Address);
  Commit(FItems + [Item]);
  Result := Item.Id;
end;

procedure TBookmarkManager.Rename(const AId, ATitle: string);
var
  Items: TArray<TBookmark>;
begin
  Items := Snapshot;
  Items[RequireBookmark(Items, AId)].Title := ATitle.Trim;
  Commit(Items);
end;

procedure TBookmarkManager.Edit(const AId, ATitle, AAddress: string);
var
  Items: TArray<TBookmark>;
  Index: Integer;
begin
  Items := Snapshot;
  Index := RequireBookmark(Items, AId);
  Items[Index].Title := ATitle.Trim;
  if Items[Index].Kind = bkLink then
    Items[Index].Address := AAddress.Trim;
  Commit(Items);
end;

procedure TBookmarkManager.CopyItems(const AIds: TArray<string>; const AParentId: string);
var
  Original: TArray<TBookmark>;
  Items: TList<TBookmark>;
  Id: string;

  procedure CopySubtree(const AId, ATarget: string);
  var
    Item, Child: TBookmark;
  begin
    Item := Original[RequireBookmark(Original, AId)];
    Item.Id := NewBookmarkId;
    Item.ParentId := ATarget;
    Items.Add(Item);
    for Child in Original do
      if Child.ParentId = AId then
        CopySubtree(Child.Id, Item.Id);
  end;

begin
  if Length(AIds) = 0 then
    Exit;
  Original := Snapshot;
  Items := TList<TBookmark>.Create;
  try
    Items.AddRange(Original);
    for Id in AIds do
      CopySubtree(Id, AParentId);
    Commit(Items.ToArray);
  finally
    Items.Free;
  end;
end;

procedure TBookmarkManager.Move(const AId, AParentId: string);
begin
  MoveItems([AId], AParentId);
end;

procedure TBookmarkManager.MoveTo(const AId, AParentId: string; AIndex: Integer);
var
  Items, Reordered: TArray<TBookmark>;
  Siblings: TArray<string>;
  Item: TBookmark;
  SourceIndex, SiblingCount, Position, Index: Integer;

  function IndexInReordered(const AId: string): Integer;
  begin
    for Result := 0 to High(Reordered) do
      if Reordered[Result].Id = AId then
        Exit;
    Result := -1;
  end;

  procedure InsertAt(APosition: Integer);
  var
    I: Integer;
  begin
    SetLength(Items, Length(Reordered) + 1);
    for I := 0 to APosition - 1 do
      Items[I] := Reordered[I];
    Items[APosition] := Item;
    for I := APosition to High(Reordered) do
      Items[I + 1] := Reordered[I];
  end;

begin
  Items := Snapshot;
  SourceIndex := RequireBookmark(Items, AId);
  Item := Items[SourceIndex];
  Item.ParentId := AParentId;

  SetLength(Reordered, Length(Items) - 1);
  Position := 0;
  for Index := 0 to High(Items) do
    if Index <> SourceIndex then
    begin
      Reordered[Position] := Items[Index];
      Inc(Position);
    end;

  for Index := 0 to High(Reordered) do
    if Reordered[Index].ParentId = AParentId then
      Siblings := Siblings + [Reordered[Index].Id];

  SiblingCount := Length(Siblings);
  if AIndex < 0 then
    AIndex := 0;
  if AIndex > SiblingCount then
    AIndex := SiblingCount;

  if SiblingCount = 0 then
    Position := Length(Reordered)
  else if AIndex = 0 then
    Position := IndexInReordered(Siblings[0])
  else
    Position := IndexInReordered(Siblings[AIndex - 1]) + 1;

  InsertAt(Position);
  Commit(Items);
end;

procedure TBookmarkManager.MoveItems(const AIds: TArray<string>; const AParentId: string);
var
  Items: TArray<TBookmark>;
  Id: string;
begin
  if Length(AIds) = 0 then
    Exit;
  Items := Snapshot;
  for Id in AIds do
    Items[RequireBookmark(Items, Id)].ParentId := AParentId;
  Commit(Items);
end;

procedure TBookmarkManager.Remove(const AId: string);
begin
  RemoveItems([AId]);
end;

procedure TBookmarkManager.RemoveItems(const AIds: TArray<string>);
var
  Items: TList<TBookmark>;
  Item: TBookmark;
  ParentId, Id: string;
  Removed: TDictionary<string, Byte>;
begin
  if Length(AIds) = 0 then
    Exit;
  Removed := TDictionary<string, Byte>.Create;
  Items := TList<TBookmark>.Create;
  try
    for Id in AIds do
    begin
      RequireBookmark(FItems, Id);
      Removed.AddOrSetValue(Id, 0);
    end;
    for Item in FItems do
    begin
      ParentId := Item.Id;
      while (ParentId <> '') and not Removed.ContainsKey(ParentId) do
        ParentId := FItems[RequireBookmark(FItems, ParentId)].ParentId;
      if ParentId = '' then
        Items.Add(Item);
    end;
    Commit(Items.ToArray);
  finally
    Items.Free;
    Removed.Free;
  end;
end;

end.
