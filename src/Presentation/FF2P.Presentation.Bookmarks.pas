unit FF2P.Presentation.Bookmarks;

interface

uses
  System.SysUtils,
  System.Types,
  FF2P.Core.Bookmarks,
  FF2P.Presentation.Skin;

type
  TBookmarkMenuSettings = record
    MaxWidth, MaxTopButtonWidth, MaxRows, RowHeight: Integer;
    PanelGap, ButtonGap: Integer;
    PaddingTop, PaddingBottom, PaddingLeft, PaddingRight: Integer;
    ButtonOutline: Boolean;
    PanelGlowColor, ButtonGlowColor: Cardinal;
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
    procedure Apply(const AChange: TProc);
    function DropParent(const AHoveredId: string): string;
  public
    constructor Create(const AFrameId: string; const AView: IBookmarksView;
      const ABookmarks: IBookmarks; const ANavigate: TBookmarkNavigation);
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
    procedure Remove(const AId: string);
    procedure PinFolder(const APath: string);
    procedure DropFolder(const APath, AHoveredId: string; const AAlias: string = '');
    procedure RefuseGroupDrop;
    procedure DropLink(const AId, AHoveredId: string);
    function DraggableLink(const AId: string): string;
  end;

function DefaultBookmarkMenuSettings: TBookmarkMenuSettings;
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
function BookmarkDestination(const ABindings: TArray<TSkinBinding>;
  const AFrameId, AActiveId: string): string;

function BookmarkDragAlias(const ADirectory: string): string;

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
  Result.PaddingTop := 2;
  Result.PaddingBottom := 2;
  Result.PaddingLeft := 2;
  Result.PaddingRight := 2;
  Result.PanelGlowColor := $FF858585;
  Result.ButtonGlowColor := $FFFFD338;
  Result.PanelGlowWidth := 0.55;
  Result.ButtonGlowWidth := 0.30;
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
  const ABookmarks: IBookmarks; const ANavigate: TBookmarkNavigation);
begin
  inherited Create;
  FFrameId := AFrameId;
  FView := AView;
  FBookmarks := ABookmarks;
  FNavigate := ANavigate;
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
    FView.ShowBookmarkStatus('This bookmark has no available file panel');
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

function TBookmarkPresenter.DraggableLink(const AId: string): string;
var
  Items: TArray<TBookmark>;
  Index: Integer;
begin
  Result := '';
  Items := FBookmarks.Snapshot;
  Index := BookmarkIndex(Items, AId);
  if (Index >= 0) and (Items[Index].Kind = bkLink) then
    Result := AId;
end;

procedure TBookmarkPresenter.PinFolder(const APath: string);
var
  Item: TBookmark;
begin
  if APath = '' then
    Exit;
  for Item in FBookmarks.Snapshot do
    if (Item.Kind = bkLink) and SameText(ExcludeTrailingPathDelimiter(Item.Address),
      ExcludeTrailingPathDelimiter(APath)) then
      Exit;
  Add(bkLink, '', '', APath);
end;

procedure TBookmarkPresenter.DropFolder(const APath, AHoveredId, AAlias: string);
begin
  Add(bkLink, DropParent(AHoveredId), AAlias, APath);
end;

procedure TBookmarkPresenter.RefuseGroupDrop;
begin
  FView.ShowBookmarkStatus('Drag one file or folder to create a bookmark');
end;

procedure TBookmarkPresenter.DropLink(const AId, AHoveredId: string);
var
  ParentId: string;
begin
  if DraggableLink(AId) = '' then
    Exit;
  ParentId := DropParent(AHoveredId);
  if ParentId <> BookmarkParent(FBookmarks.Snapshot, AId) then
    Move(AId, ParentId);
end;

function BookmarkDragAlias(const ADirectory: string): string;
begin
  Result := ADirectory.Replace('\', '').Replace('/', '');
end;

end.
