unit FF2P.Presentation.Bookmarks;

interface

uses
  System.SysUtils,
  System.Types,
  FF2P.Core.Bookmarks,
  FF2P.Presentation.Language,
  FF2P.Presentation.Skin;

const
  BookmarksAddCurrentCommandId = 'bookmarks.add-current';

type
  TBookmarkPinOutcome = (bpoAdded, bpoExists, bpoEmpty, bpoFailed);

  TBookmarkMenuSettings = record
    MaxWidth, MaxTopButtonWidth, MaxRows, RowHeight: Integer;
    PanelGap, ButtonGap: Integer;
    PaddingTop, PaddingBottom, PaddingLeft, PaddingRight: Integer;
    ButtonOutline: Boolean;
    PanelGlowColor, ButtonGlowColor: Cardinal;
    EditorButtonColor: Cardinal;
    PanelGlowWidth, ButtonGlowWidth: Single;
  end;

  TBookmarkDragGesture = record
  private
    FPath: string;
    FX, FY: Single;
  public
    procedure Arm(const APath: string; AX, AY: Single);
    function Take(AX, AY: Single): string;
  end;

  TBookmarkDropItem = record
    Id: string;
    Center: Single;
  end;

  TBookmarkDropAction = (bdaBefore, bdaAfter, bdaInto);

  IBookmarksView = interface
    procedure ShowBookmarks(const AItems: TArray<TBookmark>);
    procedure ShowBookmarkStatus(const AMessage: string);
  end;

  TBookmarkNavigation = TSkinOpenLocation;

  TBookmarkPresenter = class
  private
    FFrameId: string;
    FView: IBookmarksView;
    FBookmarks: IBookmarks;
    FNavigate: TBookmarkNavigation;
    FSubscription: Integer;
    FCopiedId: string;
    FPaste: TProc<string>;
    FLanguage: IUiLanguage;
    procedure Apply(const AChange: TProc);
    function DropParent(const AHoveredId: string): string;
  public
    constructor Create(const AFrameId: string; const AView: IBookmarksView;
      const ABookmarks: IBookmarks; const ANavigate: TBookmarkNavigation;
      const ALanguage: IUiLanguage = nil);
    destructor Destroy; override;
    procedure Refresh;
    procedure OpenLink(const AItem: TBookmark);
    function Select(const AItem: TBookmark): Boolean;
    procedure Add(AKind: TBookmarkKind; const AParentId, ATitle, AAddress: string);
    procedure Rename(const AId, ATitle: string);
    procedure Edit(const AId, ATitle, AAddress: string);
    procedure CopyBookmark(const AId: string);
    procedure CutBookmark(const AId: string);
    procedure CreateFolderAt(const ATarget, ATitle: string);
    function CanPaste: Boolean;
    procedure PasteBookmark(const ATarget: string);
    procedure Move(const AId, AParentId: string);
    procedure Reorder(const AId, AParentId: string; AIndex: Integer);
    procedure Remove(const AId: string);
    function PinFolder(const APath: string): TBookmarkPinOutcome;
    procedure DropFolder(const APath, AHoveredId: string; const AAlias: string = '');
    procedure RefuseGroupDrop;
    procedure DropLink(const AId, AHoveredId: string);
    function DraggableItem(const AId: string): string;
  end;

function DefaultBookmarkMenuSettings: TBookmarkMenuSettings;
function SameBookmarkMenuSettings(const ALeft, ARight: TBookmarkMenuSettings): Boolean;
function BookmarkTopButtonWidth(ATextWidth, ALeftMargin, ARightMargin, AMaximum: Single): Single;
function BookmarkTopButtonsSpan(const AWidths: TArray<Single>; const ASettings: TBookmarkMenuSettings): Single;
function BookmarkMenuWidth(ATextWidth, AMinimum, AMaximum: Single): Single;
function BookmarkRowWidth(AContainerWidth, ALeftPadding, ARightPadding: Single): Single;
function BookmarkVerticalStripWidth(AViewportWidth, AViewportHeight, AContentHeight,
  AScrollbarWidth: Single): Single;
function BookmarkMenuHeight(ARowHeight: Single; ACount, AMaxRows: Integer;
  AGap: Single = 0; APadding: Single = 12): Single;
function BookmarkRectSpan(AItemSize: Single; ACount: Integer; AGap: Single): Single;
function BookmarkPopupSize(const AColumns: TArray<TSizeF>): TSizeF;
// Top of a submenu whose first row continues the folder row it was opened from.
// A menu that would cross the bottom of the screen moves up just enough to fit.
function BookmarkSubmenuTop(ARowTop, APaddingTop, AMenuHeight, AAvailableHeight: Single): Single;
function BookmarkDestination(const ABindings: TArray<TSkinBinding>;
  const AFrameId, AActiveId: string): string;

function BookmarkDragAlias(const ADirectory: string): string;
function BookmarkDropAction(const ABounds: TRectF; const APoint: TPointF;
  AVertical, AFolder: Boolean; AEdgeRatio: Single = 0.25): TBookmarkDropAction;
function BookmarkDropGap(const AItems: TArray<TBookmarkDropItem>; APointer: Single): Integer;
function BookmarkInsertIndex(const AItems: TArray<TBookmarkDropItem>; APointer: Single;
  const ADraggedId: string): Integer;
function BookmarkDropItems(const AIds: TArray<string>; const ABounds: TArray<TRectF>;
  AVertical: Boolean): TArray<TBookmarkDropItem>;
function BookmarkInsertLineRect(const AHost: TRectF; const AItemRects: TArray<TRectF>;
  AGap: Integer; AVertical: Boolean): TRectF;

implementation

uses
  System.Math;

function DefaultBookmarkMenuSettings: TBookmarkMenuSettings;
begin
  Result.MaxWidth := 420;
  Result.MaxTopButtonWidth := 180;
  Result.MaxRows := 30;
  Result.RowHeight := 27;
  Result.ButtonOutline := False;
  Result.PanelGap := 2;
  Result.ButtonGap := 2;
  Result.PaddingTop := 1;
  Result.PaddingBottom := 1;
  Result.PaddingLeft := 2;
  Result.PaddingRight := 2;
  Result.PanelGlowColor := $FF858585;
  Result.ButtonGlowColor := $FFFFD338;
  Result.EditorButtonColor := $FFFF8C00;
  Result.PanelGlowWidth := 0.55;
  Result.ButtonGlowWidth := 0.30;
end;

function SameBookmarkMenuSettings(const ALeft, ARight: TBookmarkMenuSettings): Boolean;
begin
  Result := (ALeft.MaxWidth = ARight.MaxWidth) and
    (ALeft.MaxTopButtonWidth = ARight.MaxTopButtonWidth) and
    (ALeft.MaxRows = ARight.MaxRows) and
    (ALeft.RowHeight = ARight.RowHeight) and
    (ALeft.PanelGap = ARight.PanelGap) and
    (ALeft.ButtonGap = ARight.ButtonGap) and
    (ALeft.PaddingTop = ARight.PaddingTop) and
    (ALeft.PaddingBottom = ARight.PaddingBottom) and
    (ALeft.PaddingLeft = ARight.PaddingLeft) and
    (ALeft.PaddingRight = ARight.PaddingRight) and
    (ALeft.ButtonOutline = ARight.ButtonOutline) and
    (ALeft.PanelGlowColor = ARight.PanelGlowColor) and
    (ALeft.ButtonGlowColor = ARight.ButtonGlowColor) and
    (ALeft.EditorButtonColor = ARight.EditorButtonColor) and
    (ALeft.PanelGlowWidth = ARight.PanelGlowWidth) and
    (ALeft.ButtonGlowWidth = ARight.ButtonGlowWidth);
end;

function BookmarkTopButtonWidth(ATextWidth, ALeftMargin, ARightMargin, AMaximum: Single): Single;
begin
  Result := EnsureRange(Ceil(ATextWidth + ALeftMargin + ARightMargin + 2), Min(24, AMaximum), AMaximum);
end;

function BookmarkTopButtonsSpan(const AWidths: TArray<Single>; const ASettings: TBookmarkMenuSettings): Single;
var
  Width: Single;
begin
  Result := BookmarkRectSpan(0, Length(AWidths), ASettings.ButtonGap) +
    ASettings.PaddingLeft + ASettings.PaddingRight;
  for Width in AWidths do
    Result := Result + Width;
end;

function BookmarkMenuWidth(ATextWidth, AMinimum, AMaximum: Single): Single;
begin
  Result := EnsureRange(ATextWidth + 36, AMinimum, AMaximum);
end;

function BookmarkRowWidth(AContainerWidth, ALeftPadding, ARightPadding: Single): Single;
begin
  Result := Max(0, AContainerWidth - ALeftPadding - ARightPadding);
end;

function BookmarkVerticalStripWidth(AViewportWidth, AViewportHeight, AContentHeight,
  AScrollbarWidth: Single): Single;
begin
  Result := AViewportWidth;
  if AContentHeight > AViewportHeight then
    Result := Max(0, Result - AScrollbarWidth);
end;

function BookmarkRectSpan(AItemSize: Single; ACount: Integer; AGap: Single): Single;
begin
  Result := AItemSize * ACount + AGap * Max(0, ACount - 1);
end;

function BookmarkMenuHeight(ARowHeight: Single; ACount, AMaxRows: Integer;
  AGap, APadding: Single): Single;
begin
  Result := BookmarkRectSpan(ARowHeight, EnsureRange(ACount, 1, AMaxRows), AGap) + APadding;
end;

function BookmarkPopupSize(const AColumns: TArray<TSizeF>): TSizeF;
var
  Column: TSizeF;
begin
  Result := Default(TSizeF);
  for Column in AColumns do
  begin
    Result.Width := Result.Width + Column.Width;
    Result.Height := Max(Result.Height, Column.Height);
  end;
end;

function BookmarkSubmenuTop(ARowTop, APaddingTop, AMenuHeight, AAvailableHeight: Single): Single;
begin
  Result := Max(0, Min(ARowTop - APaddingTop, AAvailableHeight - AMenuHeight));
end;

procedure TBookmarkDragGesture.Arm(const APath: string; AX, AY: Single);
begin
  FPath := APath;
  FX := AX;
  FY := AY;
end;

function TBookmarkDragGesture.Take(AX, AY: Single): string;
begin
  Result := '';
  if (FPath = '') or ((Abs(AX - FX) < 5) and (Abs(AY - FY) < 5)) then
    Exit;
  Result := FPath;
  FPath := '';
end;

function BookmarkDestination(const ABindings: TArray<TSkinBinding>;
  const AFrameId, AActiveId: string): string;
begin
  Result := OpenLocationDestination(ABindings, AFrameId, AActiveId);
end;

constructor TBookmarkPresenter.Create(const AFrameId: string; const AView: IBookmarksView;
  const ABookmarks: IBookmarks; const ANavigate: TBookmarkNavigation;
  const ALanguage: IUiLanguage);
begin
  inherited Create;
  FFrameId := AFrameId;
  FView := AView;
  FBookmarks := ABookmarks;
  FNavigate := ANavigate;
  FLanguage := ALanguage;
  FSubscription := FBookmarks.Subscribe(
    procedure
    begin
      Refresh;
    end);
end;

destructor TBookmarkPresenter.Destroy;
begin
  FBookmarks.Unsubscribe(FSubscription);
  inherited;
end;

procedure TBookmarkPresenter.Refresh;
begin
  FView.ShowBookmarks(FBookmarks.Snapshot);
  FView.ShowBookmarkStatus(FBookmarks.LoadError);
end;

procedure TBookmarkPresenter.OpenLink(const AItem: TBookmark);
begin
  if (AItem.Kind = bkLink) and Assigned(FNavigate) and not FNavigate(FFrameId, AItem.Address) then
    FView.ShowBookmarkStatus(UiText(FLanguage, 'bookmark.no_panel',
      'This bookmark has no available file panel'));
end;

function TBookmarkPresenter.Select(const AItem: TBookmark): Boolean;
begin
  Result := AItem.Kind = bkFolder;
  if not Result then
    OpenLink(AItem);
end;

procedure TBookmarkPresenter.Apply(const AChange: TProc);
begin
  try
    AChange();
  except
    on Error: Exception do
      FView.ShowBookmarkStatus(Error.Message);
  end;
end;

procedure TBookmarkPresenter.Add(AKind: TBookmarkKind; const AParentId, ATitle, AAddress: string);
begin
  Apply(procedure
    begin
      FBookmarks.Add(AKind, AParentId, ATitle, AAddress);
    end);
end;

procedure TBookmarkPresenter.Rename(const AId, ATitle: string);
begin
  Apply(procedure
    begin
      FBookmarks.Rename(AId, ATitle);
    end);
end;

procedure TBookmarkPresenter.Move(const AId, AParentId: string);
begin
  Apply(procedure
    begin
      FBookmarks.Move(AId, AParentId);
    end);
end;

procedure TBookmarkPresenter.Reorder(const AId, AParentId: string; AIndex: Integer);
begin
  Apply(procedure
    begin
      FBookmarks.MoveTo(AId, AParentId, AIndex);
    end);
end;

procedure TBookmarkPresenter.Remove(const AId: string);
begin
  Apply(procedure
    begin
      FBookmarks.Remove(AId);
    end);
end;

procedure TBookmarkPresenter.Edit(const AId, ATitle, AAddress: string);
begin
  Apply(procedure
    begin
      FBookmarks.Edit(AId, ATitle, AAddress);
    end);
end;

procedure TBookmarkPresenter.CopyBookmark(const AId: string);
begin
  FCopiedId := AId;
  FPaste := procedure(AParentId: string)
    begin
      FBookmarks.CopyItems([FCopiedId], AParentId);
    end;
end;

procedure TBookmarkPresenter.CutBookmark(const AId: string);
begin
  FCopiedId := AId;
  FPaste := procedure(AParentId: string)
    begin
      FBookmarks.Move(FCopiedId, AParentId);
      FCopiedId := '';
    end;
end;

procedure TBookmarkPresenter.CreateFolderAt(const ATarget, ATitle: string);
begin
  Add(bkFolder, DropParent(ATarget), ATitle, '');
end;

function TBookmarkPresenter.CanPaste: Boolean;
begin
  Result := (FCopiedId <> '') and (BookmarkIndex(FBookmarks.Snapshot, FCopiedId) >= 0);
end;

procedure TBookmarkPresenter.PasteBookmark(const ATarget: string);
begin
  if CanPaste then
    Apply(procedure
      begin
        FPaste(DropParent(ATarget));
      end);
end;

function TBookmarkPresenter.DropParent(const AHoveredId: string): string;
var
  Items: TArray<TBookmark>;
  Index: Integer;
begin
  Items := FBookmarks.Snapshot;
  Index := BookmarkIndex(Items, AHoveredId);
  Result := '';
  if Index >= 0 then
  begin
    Result := Items[Index].Id;
    if Items[Index].Kind = bkLink then
      Result := Items[Index].ParentId;
  end;
end;

function TBookmarkPresenter.DraggableItem(const AId: string): string;
var
  Items: TArray<TBookmark>;
  Index: Integer;
begin
  Result := '';
  Items := FBookmarks.Snapshot;
  Index := BookmarkIndex(Items, AId);
  if Index >= 0 then
    Result := AId;
end;

function TBookmarkPresenter.PinFolder(const APath: string): TBookmarkPinOutcome;
var
  Item: TBookmark;
begin
  Result := bpoEmpty;
  if APath = '' then
    Exit;
  for Item in FBookmarks.Snapshot do
    if (Item.Kind = bkLink) and SameText(ExcludeTrailingPathDelimiter(Item.Address),
      ExcludeTrailingPathDelimiter(APath)) then
      Exit(bpoExists);
  try
    FBookmarks.Add(bkLink, '', '', APath);
    Result := bpoAdded;
  except
    on Error: Exception do
    begin
      FView.ShowBookmarkStatus(Error.Message);
      Result := bpoFailed;
    end;
  end;
end;

procedure TBookmarkPresenter.DropFolder(const APath, AHoveredId, AAlias: string);
begin
  Add(bkLink, DropParent(AHoveredId), AAlias, APath);
end;

procedure TBookmarkPresenter.RefuseGroupDrop;
begin
  FView.ShowBookmarkStatus(UiText(FLanguage, 'bookmark.drop_hint',
    'Drag one file or folder to create a bookmark'));
end;

procedure TBookmarkPresenter.DropLink(const AId, AHoveredId: string);
var
  ParentId: string;
begin
  if DraggableItem(AId) = '' then
    Exit;
  ParentId := DropParent(AHoveredId);
  if ParentId <> BookmarkParent(FBookmarks.Snapshot, AId) then
    Move(AId, ParentId);
end;

function BookmarkDragAlias(const ADirectory: string): string;
begin
  Result := ADirectory.Replace('\', '').Replace('/', '');
end;

function BookmarkDropAction(const ABounds: TRectF; const APoint: TPointF;
  AVertical, AFolder: Boolean; AEdgeRatio: Single): TBookmarkDropAction;
var
  Edge, Middle: Single;
begin
  if AVertical then
  begin
    Edge := Min(ABounds.Height * AEdgeRatio, 10);
    if APoint.Y < ABounds.Top + Edge then
      Exit(bdaBefore);
    if APoint.Y > ABounds.Bottom - Edge then
      Exit(bdaAfter);
    if AFolder then
      Exit(bdaInto);
    Middle := (ABounds.Top + ABounds.Bottom) / 2;
    if APoint.Y < Middle then
      Result := bdaBefore
    else
      Result := bdaAfter;
    Exit;
  end;
  Edge := Min(ABounds.Width * AEdgeRatio, 10);
  if APoint.X < ABounds.Left + Edge then
    Exit(bdaBefore);
  if APoint.X > ABounds.Right - Edge then
    Exit(bdaAfter);
  if AFolder then
    Exit(bdaInto);
  Middle := (ABounds.Left + ABounds.Right) / 2;
  if APoint.X < Middle then
    Result := bdaBefore
  else
    Result := bdaAfter;
end;

function BookmarkDropGap(const AItems: TArray<TBookmarkDropItem>; APointer: Single): Integer;
var
  Item: TBookmarkDropItem;
begin
  Result := 0;
  for Item in AItems do
    if Item.Center < APointer then
      Inc(Result);
end;

function BookmarkInsertIndex(const AItems: TArray<TBookmarkDropItem>; APointer: Single;
  const ADraggedId: string): Integer;
var
  Item: TBookmarkDropItem;
begin
  Result := 0;
  for Item in AItems do
    if (Item.Id <> ADraggedId) and (Item.Center < APointer) then
      Inc(Result);
end;

function BookmarkDropItems(const AIds: TArray<string>; const ABounds: TArray<TRectF>;
  AVertical: Boolean): TArray<TBookmarkDropItem>;
var
  Index: Integer;
begin
  if Length(AIds) <> Length(ABounds) then
    raise EArgumentException.Create('Bookmark drop items need matching identifiers and bounds');
  SetLength(Result, Length(AIds));
  for Index := 0 to High(Result) do
  begin
    Result[Index].Id := AIds[Index];
    if AVertical then
      Result[Index].Center := (ABounds[Index].Top + ABounds[Index].Bottom) / 2
    else
      Result[Index].Center := (ABounds[Index].Left + ABounds[Index].Right) / 2;
  end;
end;

function BookmarkInsertLineRect(const AHost: TRectF; const AItemRects: TArray<TRectF>;
  AGap: Integer; AVertical: Boolean): TRectF;
const
  LineThickness = 2;
var
  Count: Integer;
  Position: Single;
begin
  Result := RectF(0, 0, 0, 0);
  Count := Length(AItemRects);
  if Count = 0 then
    Exit;
  if AGap < 0 then
    AGap := 0;
  if AGap > Count then
    AGap := Count;
  if AVertical then
  begin
    if AGap = 0 then
      Position := AItemRects[0].Top
    else if AGap >= Count then
      Position := AItemRects[Count - 1].Bottom
    else
      Position := (AItemRects[AGap - 1].Bottom + AItemRects[AGap].Top) / 2;
    Result := TRectF.Create(AHost.Left, Position - LineThickness / 2,
      AHost.Right, Position + LineThickness / 2);
  end
  else
  begin
    if AGap = 0 then
      Position := AItemRects[0].Left
    else if AGap >= Count then
      Position := AItemRects[Count - 1].Right
    else
      Position := (AItemRects[AGap - 1].Right + AItemRects[AGap].Left) / 2;
    Result := TRectF.Create(Position - LineThickness / 2, AItemRects[0].Top,
      Position + LineThickness / 2, AItemRects[0].Bottom);
  end;
end;

end.
