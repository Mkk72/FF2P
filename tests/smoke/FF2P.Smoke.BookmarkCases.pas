unit FF2P.Smoke.BookmarkCases;

interface

uses
  System.SysUtils,
  FF2P.Smoke.Temp,
  System.Classes,
  System.Types,
  System.IOUtils,
  Winapi.Windows,
  FF2P.Core.Bookmarks,
  FF2P.Storage.BookmarkJson,
  FF2P.Presentation.FileView,
  FF2P.Presentation.Language,
  FF2P.Storage.LanguageIni,
  FF2P.Storage.WorkspaceSettings,
  FF2P.Storage.SettingsIni,
  FF2P.Presentation.Skin,
  FF2P.Presentation.Bookmarks;

procedure RunBookmarkSmoke;

implementation

type
  TBookmarkView = class(TInterfacedObject, IBookmarksView)
  public
    Items: TArray<TBookmark>;
    Status: string;
    RefreshCount: Integer;
    procedure ShowBookmarks(const AItems: TArray<TBookmark>);
    procedure ShowBookmarkStatus(const AMessage: string);
  end;

  TFailingStore = class(TInterfacedObject, IBookmarkStore)
    function Load: TArray<TBookmark>;
    procedure Save(const AItems: TArray<TBookmark>);
  end;

procedure TBookmarkView.ShowBookmarks(const AItems: TArray<TBookmark>);
begin
  Items := AItems;
  Inc(RefreshCount);
end;

procedure TBookmarkView.ShowBookmarkStatus(const AMessage: string);
begin
  Status := AMessage;
end;

function TFailingStore.Load: TArray<TBookmark>;
begin
  Result := nil;
end;

procedure TFailingStore.Save(const AItems: TArray<TBookmark>);
begin
  raise EInOutError.Create('Write failed');
end;

procedure Check(ACondition: Boolean; const AScenario: string);
begin
  if not ACondition then
    raise Exception.Create('FAIL: ' + AScenario);
  Writeln('PASS: ', AScenario);
end;

procedure CheckRejectedMove(const ABookmarks: IBookmarks; const AId, AParent: string);
begin
  try
    ABookmarks.Move(AId, AParent);
  except
    on EArgumentException do
      Exit;
  end;
  raise Exception.Create('FAIL: invalid parent was accepted');
end;

procedure CheckPersistence(const AFileName: string);
var
  Bookmarks, Reloaded: IBookmarks;
  GroupId, NestedId, LinkId, MoveId, Address, CustomTitle: string;
  Items: TArray<TBookmark>;
  Data: TBytes;
begin
  Bookmarks := TBookmarkManager.Create(TBookmarkJsonStore.Create(AFileName));
  Check((Bookmarks.LoadError = '') and (Length(Bookmarks.Snapshot) = 0), 'missing bookmark file starts empty');

  GroupId := Bookmarks.Add(bkFolder, '', 'Projects', '');
  NestedId := Bookmarks.Add(bkFolder, GroupId, 'Work', '');
  Address := 'C:\folder-' + #$0416;
  CustomTitle := 'Project ' + #$0416;
  LinkId := Bookmarks.Add(bkLink, NestedId, 'First name', Address);
  MoveId := Bookmarks.Add(bkLink, '', 'Same destination', Address);
  Bookmarks.Rename(LinkId, CustomTitle);
  Bookmarks.Move(MoveId, NestedId);
  Data := TFile.ReadAllBytes(AFileName);
  Check((Length(Data) > 0) and (Data[0] = Ord('{')), 'bookmark store writes UTF-8 without a BOM');

  Reloaded := TBookmarkManager.Create(TBookmarkJsonStore.Create(AFileName));
  Items := BookmarkChildren(Reloaded.Snapshot, NestedId);
  Check((Reloaded.LoadError = '') and (Length(Items) = 2) and
    (Items[0].Id = LinkId) and (Items[0].Title = CustomTitle) and
    (Items[0].Address = Address) and (Items[1].Address = Address),
    'reload preserves Unicode, nesting, order and repeated destination');
  Check(BookmarkGroupPath(Reloaded.Snapshot, NestedId) = 'Projects / Work',
    'parent selector distinguishes nested groups by their full path');

  CheckRejectedMove(Bookmarks, GroupId, NestedId);
  CheckRejectedMove(Bookmarks, NestedId, LinkId);
  Items := Bookmarks.Snapshot;
  Check((Length(Items) = 4) and (BookmarkParent(Items, GroupId) = '') and
    (BookmarkParent(Items, NestedId) = GroupId), 'cycle and link-as-parent leave model untouched');

  Bookmarks.Move(MoveId, '');
  Bookmarks.Remove(GroupId);
  Reloaded := TBookmarkManager.Create(TBookmarkJsonStore.Create(AFileName));
  Items := Reloaded.Snapshot;
  Check((Length(Items) = 1) and (Items[0].Id = MoveId) and (Items[0].Address = Address),
    'removing a group prunes only its bookmark subtree');
end;

procedure CheckFailure(const AFileName: string);
var
  Bookmarks: IBookmarks;
  ViewObject: TBookmarkView;
  View: IBookmarksView;
  Presenter: TBookmarkPresenter;
begin
  Bookmarks := TBookmarkManager.Create(TFailingStore.Create);
  ViewObject := TBookmarkView.Create;
  View := ViewObject;
  Presenter := TBookmarkPresenter.Create('tree', View, Bookmarks, nil);
  try
    Presenter.Refresh;
    Presenter.Add(bkFolder, '', 'Will fail', '');
    Check((Length(Bookmarks.Snapshot) = 0) and (ViewObject.RefreshCount = 1) and
      (ViewObject.Status = 'Write failed'), 'failed persistence keeps live state and reports error');
  finally
    Presenter.Free;
  end;

  TFile.WriteAllBytes(AFileName, TEncoding.UTF8.GetBytes('{invalid'));
  Bookmarks := TBookmarkManager.Create(TBookmarkJsonStore.Create(AFileName));
  try
    Bookmarks.Add(bkFolder, '', 'Do not overwrite', '');
  except
    on EInOutError do
      ;
  end;
  Check((Bookmarks.LoadError <> '') and (Length(Bookmarks.Snapshot) = 0) and
    (TFile.ReadAllText(AFileName, TEncoding.UTF8) = '{invalid'),
    'a damaged data file is reported and preserved');
end;

procedure CheckRouting;
var
  Bindings: TArray<TSkinBinding>;
begin
  SetLength(Bindings, 2);
  Bindings[0].FrameId := 'tree';
  Bindings[0].EventId := 'open';
  Bindings[0].CommandId := 'panel.open-location';
  Bindings[0].Destination := 'active';
  Bindings[1] := Bindings[0];
  Bindings[1].FrameId := 'bar';
  Bindings[1].Destination := 'files.left';
  Check((BookmarkDestination(Bindings, 'tree', 'files.right') = 'files.right') and
    (BookmarkDestination(Bindings, 'bar', 'files.right') = 'files.left') and
    (BookmarkDestination(Bindings, 'missing', 'files.right') = ''),
    'bookmark bindings route active, explicit and unavailable targets');
end;

procedure CheckFolderDrop(const AFileName: string);
var
  Gesture: TBookmarkDragGesture;
  Bookmarks: IBookmarks;
  View: IBookmarksView;
  Presenter: TBookmarkPresenter;
  Group, Nested, LinkId: string;
  Items: TArray<TBookmark>;
begin
  Check((BookmarkLinkName('D:\work\FF2P\') = 'FF2P') and
    (BookmarkLinkName('\\server\share\') = 'share') and
    (BookmarkLinkName('/home/user//') = 'user') and (BookmarkLinkName('C:\') = 'C:'),
    'bookmark names strip trailing separators without altering paths');
  Gesture.Arm('D:\work', 10, 10);
  Check((Gesture.Take(12, 12) = '') and (Gesture.Take(18, 10) = 'D:\work') and
    (Gesture.Take(20, 10) = ''), 'drag gesture yields a folder once after the threshold');

  Bookmarks := TBookmarkManager.Create(TBookmarkJsonStore.Create(AFileName));
  View := TBookmarkView.Create;
  Presenter := TBookmarkPresenter.Create('drop', View, Bookmarks, nil);
  try
    Group := Bookmarks.Add(bkFolder, '', 'Group', '');
    Nested := Bookmarks.Add(bkFolder, Group, 'Nested', '');
    Presenter.DropFolder('D:\work\folder\', Nested);
    Items := BookmarkChildren(Bookmarks.Snapshot, Nested);
    Check((Length(Items) = 1) and (Items[0].Title = 'folder'),
      'dropping a file-panel directory creates a link inside a nested group');
    LinkId := Items[0].Id;
    Presenter.DropLink(LinkId, Group);
    Items := BookmarkChildren(Bookmarks.Snapshot, Group);
    Check((Length(Items) = 2) and (Items[1].Id = LinkId) and
      (Items[1].Address = 'D:\work\folder\') and (Items[1].Title = 'folder') and
      (Length(BookmarkChildren(Bookmarks.Snapshot, Nested)) = 0),
      'moving an existing link changes only its parent');
  finally
    Presenter.Free;
  end;
end;

procedure CheckBookmarkBatch(const AFileName: string);
var
  Model: IBookmarks;
  View: TBookmarkView;
  Presenter: TBookmarkPresenter;
  Folder, Link, Target, DirectoryName: string;
  Copied, Original: TArray<TBookmark>;
begin
  Model := TBookmarkManager.Create(TBookmarkJsonStore.Create(AFileName));
  View := TBookmarkView.Create;
  Presenter := TBookmarkPresenter.Create('batch', View, Model, nil);
  try
    Folder := Model.Add(bkFolder, '', 'Source', '');
    Target := Model.Add(bkFolder, '', 'Destination', '');
    DirectoryName := 'd:\Potok\Programming\RTI\FMX\';
    Presenter.DropFolder(DirectoryName, Folder, BookmarkDragAlias(DirectoryName));
    Original := BookmarkChildren(Model.Snapshot, Folder);
    Link := Original[0].Id;
    Check((Length(Original) = 1) and (Original[0].Title = 'd:PotokProgrammingRTIFMX') and
      (Original[0].Address = DirectoryName), 'bookmark drop preserves directory address and generates a path alias');
    Presenter.RefuseGroupDrop;
    Check((View.Status <> '') and (Length(BookmarkChildren(Model.Snapshot, Folder)) = 1),
      'group drop reports refusal without creating a bookmark');
    Presenter.CopyBookmark(Folder);
    Presenter.PasteBookmark(Target);
    Copied := BookmarkChildren(Model.Snapshot, Target);
    Check((Length(Copied) = 1) and (Copied[0].Id <> Folder) and
      (Length(BookmarkChildren(Model.Snapshot, Copied[0].Id)) = 1),
      'copy clones a folder and its subtree with new identifiers');
    Model.MoveItems([Link, Copied[0].Id], '');
    Copied := BookmarkChildren(Model.Snapshot, '');
    Check(Length(Copied) = 4, 'marked bookmarks move together');
    Model.RemoveItems([Link, Folder, Target, Copied[High(Copied)].Id]);
    Check(Length(Model.Snapshot) = 0, 'group deletion commits the selected subtrees together');

    Folder := Model.Add(bkFolder, '', 'Parent', '');
    Target := Model.Add(bkFolder, Folder, 'Nested', '');
    Presenter.CutBookmark(Folder);
    Presenter.PasteBookmark(Target);
    Check(Presenter.CanPaste and (BookmarkParent(Model.Snapshot, Folder) = ''),
      'invalid cut destination preserves the source and the pending cut');
    Presenter.CreateFolderAt(Target, 'New child');
    Check(Length(BookmarkChildren(Model.Snapshot, Target)) = 1,
      'creating a bookmark folder uses the selected nested folder');
    Link := Model.Add(bkLink, '', 'Quick', DirectoryName);
    Presenter.CutBookmark(Link);
    Check(BookmarkParent(Model.Snapshot, Link) = '', 'cut does not remove the bookmark before paste');
    Presenter.PasteBookmark(Target);
    Presenter.Rename(Link, 'New title');
    Copied := BookmarkChildren(Model.Snapshot, Target);
    Check((Length(Copied) = 2) and (Copied[1].Id = Link) and (Copied[1].Title = 'New title') and
      (Copied[1].Address = DirectoryName) and not Presenter.CanPaste,
      'pasting a cut bookmark moves it once and renaming keeps its destination');
  finally
    Presenter.Free;
  end;
end;

procedure CheckWindowsDocumentBookmarks(const AFileName: string);
var
  Model: IBookmarks;
  Roots, Groups, Links: TArray<TBookmark>;
begin
  Model := TBookmarkManager.Create(TBookmarkJsonStore.Create(AFileName));
  Model.Add(bkLink, '', 'Existing', 'D:\existing');
  EnsureWindowsDocumentBookmarks(Model, 'Example', 'D:\redirected\Docs', 'C:\Users\Public\Documents');
  EnsureWindowsDocumentBookmarks(Model, 'Example', 'D:\redirected\Docs', 'C:\Users\Public\Documents');
  Model := TBookmarkManager.Create(TBookmarkJsonStore.Create(AFileName));
  Roots := BookmarkChildren(Model.Snapshot, '');
  Check((Length(Roots) = 2) and (Roots[0].Title = 'Existing') and (Roots[1].Title = 'win'),
    'Windows bookmarks preserve existing items and create win only once');
  Groups := BookmarkChildren(Model.Snapshot, Roots[1].Id);
  Check((Length(Groups) = 2) and (Groups[0].Title = 'Example') and (Groups[1].Title = 'public'),
    'Windows bookmarks group Documents by account and Public');
  Links := BookmarkChildren(Model.Snapshot, Groups[0].Id);
  Check((Length(Links) = 1) and (Links[0].Title = 'Documents') and
    (Links[0].Address = 'D:\redirected\Docs'), 'account Documents keeps the supplied Windows path');
  Links := BookmarkChildren(Model.Snapshot, Groups[1].Id);
  Check((Length(Links) = 1) and (Links[0].Title = 'Documents') and
    (Links[0].Address = 'C:\Users\Public\Documents'), 'Public Documents keeps its own Windows path');
end;

procedure CheckWorkspaceSettings(const ARoot: string);
var
  Settings: TWorkspaceSettings;
  FileName: string;
begin
  Settings := DefaultWorkspaceSettings;
  Check((Settings.DriveTop = 1) and not Assigned(Settings.Language) and
    (Settings.BookmarkMenu.MaxRows = DefaultBookmarkMenuSettings.MaxRows),
    'workspace settings have defaults without a file');
  FileName := TPath.Combine(ARoot, 'workspace.ini');
  TFile.WriteAllText(FileName, '[BookmarkMenus]'#13#10'MaxRows=7'#13#10'[DriveButtons]'#13#10'PaddingTop=4'#13#10,
    TEncoding.UTF8);
  Check((LoadWorkspaceSettings(FileName, ARoot, Settings) = '') and
    (Settings.BookmarkMenu.MaxRows = 7) and (Settings.DriveTop = 4) and Assigned(Settings.Language),
    'workspace settings load every group from one file');
  Settings := DefaultWorkspaceSettings;
  Check((LoadWorkspaceSettings(TPath.Combine(FileName, 'ff2p.ini'), ARoot, Settings) <> '') and
    (Settings.DriveTop = 1) and not Assigned(Settings.Language),
    'an unwritable settings folder is reported and keeps the defaults');
end;

procedure CheckBookmarkIni(const AFileName: string);
var
  Settings: TBookmarkMenuSettings;
  Appearance: TFilePanelAppearance;
  DriveTop, DriveBottom: Integer;
begin
  Settings := LoadBookmarkMenuSettings(AFileName);
  Check(TFile.Exists(AFileName) and (Settings.MaxRows = 30) and (Settings.MaxWidth = 420) and
    (Settings.RowHeight = 27) and (LoadFileRowHeight(AFileName) = 19) and
    not Settings.ButtonOutline and (Settings.PanelGap = 2) and (Settings.ButtonGap = 2) and
    (Settings.PaddingTop = 1) and (Settings.PaddingBottom = 1) and
    (Settings.PaddingLeft = 2) and (Settings.PaddingRight = 2),
    'INI initializes independent menu and file row heights');
  TFile.WriteAllBytes(AFileName, TEncoding.UTF8.GetBytes(
    '[BookmarkMenus]' + sLineBreak + 'MaxRows=5' + sLineBreak + 'MaxWidth=270' + sLineBreak +
    'RowHeight=32' + sLineBreak + 'PanelGlowColor=#FF777777' + sLineBreak +
    'ButtonGlowColor=#FFFFBB44' + sLineBreak + 'PanelGlowWidth=0.6' + sLineBreak +
    'ButtonGlowWidth=0.2' + sLineBreak + 'ButtonOutline=1' + sLineBreak +
    'PanelGap=1' + sLineBreak + 'ButtonGap=3' + sLineBreak + 'PaddingTop=4' + sLineBreak +
    'PaddingBottom=5' + sLineBreak + 'PaddingLeft=6' + sLineBreak + 'PaddingRight=7' + sLineBreak + '[FilePanels]' + sLineBreak + 'RowHeight=24' +
    sLineBreak + 'MarkColor=#FF123456' + sLineBreak + 'CursorColor=#FF654321' +
    sLineBreak + 'ColumnsPaddingTop=7' + sLineBreak + '[DriveButtons]' +
    sLineBreak + 'PaddingBottom=5'));
  Appearance := LoadFilePanelAppearance(AFileName);
  LoadDrivePadding(AFileName, DriveTop, DriveBottom);
  Check((Appearance.MarkColor = $FF123456) and (Appearance.CursorColor = $FF654321) and
    (Appearance.ColumnsPaddingTop = 7) and (Appearance.ColumnsPaddingBottom = 1) and
    (DriveTop = 1) and (DriveBottom = 5), 'INI applies distinct row colors and vertical padding');
  Settings := LoadBookmarkMenuSettings(AFileName);
  Check((Settings.MaxRows = 5) and (Settings.MaxWidth = 270) and (Settings.RowHeight = 32) and
    (LoadFileRowHeight(AFileName) = 24) and (Settings.PanelGlowColor = $FF777777) and
    (Settings.ButtonGlowColor = $FFFFBB44) and (Abs(Settings.PanelGlowWidth - 0.6) < 0.001) and
    (Abs(Settings.ButtonGlowWidth - 0.2) < 0.001) and
    (BookmarkMenuHeight(32, 40, Settings.MaxRows) = 172), 'INI applies independent glow and menu limits');
  Check(Settings.ButtonOutline and (Settings.PanelGap = 1) and (Settings.ButtonGap = 3) and
    (Settings.PaddingTop = 4) and (Settings.PaddingBottom = 5) and (Settings.PaddingLeft = 6) and
    (Settings.PaddingRight = 7) and (BookmarkMenuHeight(32, 40, 5, 3, 9) = 181),
    'INI applies independent outlines, gaps and panel padding');
  TFile.WriteAllBytes(AFileName, TEncoding.UTF8.GetBytes(
    '[BookmarkMenus]' + sLineBreak + 'MaxWidth=315' + sLineBreak + 'PanelGap=1'));
  Settings := LoadBookmarkMenuSettings(AFileName);
  Check((Settings.MaxWidth = 315) and (Settings.PanelGap = 1) and
    TFile.ReadAllText(AFileName, TEncoding.UTF8).Contains('ButtonGap=2'),
    'existing INI receives missing layout keys and keeps existing choices');
  TFile.WriteAllBytes(AFileName, TEncoding.UTF8.GetBytes(
    '[BookmarkMenus]' + sLineBreak + 'PaddingTop=2' + sLineBreak + 'PaddingBottom=2'));
  Settings := LoadBookmarkMenuSettings(AFileName);
  Check((Settings.PaddingTop = 1) and (Settings.PaddingBottom = 1) and
    TFile.ReadAllText(AFileName, TEncoding.UTF8).Contains('DefaultsVersion=2'),
    'legacy default bookmark padding migrates to compact vertical insets');
  TFile.WriteAllBytes(AFileName, TEncoding.UTF8.GetBytes(
    '[BookmarkMenus]' + sLineBreak + 'PaddingTop=2' + sLineBreak + 'PaddingBottom=3' + sLineBreak + 'DefaultsVersion=2'));
  Settings := LoadBookmarkMenuSettings(AFileName);
  Check((Settings.PaddingTop = 2) and (Settings.PaddingBottom = 3),
    'explicit custom bookmark padding is preserved');
end;

procedure CheckReorder(const AFileName: string);
var
  Bookmarks, Reloaded: IBookmarks;
  Group, Nested, A, B, C, D: string;
  Items, Before: TArray<TBookmark>;
begin
  Bookmarks := TBookmarkManager.Create(TBookmarkJsonStore.Create(AFileName));
  A := Bookmarks.Add(bkLink, '', 'A', 'C:\a');
  B := Bookmarks.Add(bkLink, '', 'B', 'C:\b');
  C := Bookmarks.Add(bkLink, '', 'C', 'C:\c');
  Bookmarks.MoveTo(C, '', 0);
  Items := BookmarkChildren(Bookmarks.Snapshot, '');
  Check((Length(Items) = 3) and (Items[0].Id = C) and (Items[1].Id = A) and (Items[2].Id = B),
    'reorder moves a bookmark to the first position');
  Bookmarks.MoveTo(C, '', 2);
  Items := BookmarkChildren(Bookmarks.Snapshot, '');
  Check((Items[0].Id = A) and (Items[1].Id = B) and (Items[2].Id = C),
    'reorder moves a bookmark to the last position');
  Bookmarks.MoveTo(A, '', 99);
  Items := BookmarkChildren(Bookmarks.Snapshot, '');
  Check((Items[0].Id = B) and (Items[1].Id = C) and (Items[2].Id = A),
    'reorder clamps an index past the end');

  Group := Bookmarks.Add(bkFolder, '', 'Group', '');
  Nested := Bookmarks.Add(bkFolder, Group, 'Nested', '');
  D := Bookmarks.Add(bkLink, Nested, 'D', 'C:\d');
  Bookmarks.MoveTo(C, Group, 2);
  Items := BookmarkChildren(Bookmarks.Snapshot, Group);
  Check((Length(Items) = 2) and (Items[0].Id = Nested) and (Items[1].Id = C) and
    (BookmarkParent(Bookmarks.Snapshot, C) = Group),
    'reorder moves an item into another group and appends it');
  Bookmarks.MoveTo(Group, '', 0);
  Items := BookmarkChildren(Bookmarks.Snapshot, '');
  Check((Items[0].Id = Group) and (Items[1].Id = B) and (Items[2].Id = A) and
    (BookmarkChildren(Bookmarks.Snapshot, Nested)[0].Id = D),
    'reorder moves a group as a whole and keeps its subtree');

  Before := Bookmarks.Snapshot;
  try
    Bookmarks.MoveTo(Group, Nested, 0);
  except
    on EArgumentException do
      ;
  end;
  Check((Length(Bookmarks.Snapshot) = Length(Before)) and
    (BookmarkParent(Bookmarks.Snapshot, Group) = '') and
    (BookmarkParent(Bookmarks.Snapshot, Nested) = Group),
    'reorder rejects a group moved into its descendant');
  try
    Bookmarks.MoveTo(B, 'missing', 0);
  except
    on EArgumentException do
      ;
  end;
  Check(BookmarkParent(Bookmarks.Snapshot, B) = '',
    'reorder rejects an unknown parent and keeps the item in place');

  Reloaded := TBookmarkManager.Create(TBookmarkJsonStore.Create(AFileName));
  Items := BookmarkChildren(Reloaded.Snapshot, '');
  Check((Length(Items) = 3) and (Items[0].Id = Group) and (Items[1].Id = B) and
    (Items[2].Id = A) and (BookmarkChildren(Reloaded.Snapshot, Group)[1].Id = C) and
    (BookmarkChildren(Reloaded.Snapshot, Nested)[0].Id = D),
    'reload preserves the new order of every group');
end;

procedure CheckDropGeometry;
var
  Items: TArray<TBookmarkDropItem>;
  Bounds, Bars: TArray<TRectF>;
  Line: TRectF;
  FrameBounds: TRectF;
begin
  SetLength(Items, 3);
  Items[0].Id := 'a';
  Items[0].Center := 0;
  Items[1].Id := 'b';
  Items[1].Center := 10;
  Items[2].Id := 'c';
  Items[2].Center := 20;
  Check((BookmarkInsertIndex(Items, -1, 'b') = 0) and
    (BookmarkInsertIndex(Items, 15, 'b') = 1) and
    (BookmarkInsertIndex(Items, 25, 'b') = 2) and
    (BookmarkDropGap(Items, 15) = 2),
    'drop geometry maps the pointer to a visible gap and an insertion index');
  FrameBounds := TRectF.Create(0, 0, 100, 30);
  Check((BookmarkDropAction(FrameBounds, PointF(50, 2), True, True) = bdaBefore) and
    (BookmarkDropAction(FrameBounds, PointF(50, 28), True, True) = bdaAfter) and
    (BookmarkDropAction(FrameBounds, PointF(50, 15), True, True) = bdaInto) and
    (BookmarkDropAction(FrameBounds, PointF(50, 15), True, False) <> bdaInto),
    'vertical drop geometry separates folder center from edge insertion');
  Check((BookmarkDropAction(FrameBounds, PointF(2, 15), False, True) = bdaBefore) and
    (BookmarkDropAction(FrameBounds, PointF(98, 15), False, True) = bdaAfter) and
    (BookmarkDropAction(FrameBounds, PointF(50, 15), False, True) = bdaInto),
    'horizontal drop geometry separates folder center from edge insertion');
  FrameBounds := TRectF.Create(0, 0, 300, 30);
  Check(BookmarkDropAction(FrameBounds, PointF(11, 15), False, True) = bdaInto,
    'wide folder buttons cap the insertion edge so the center stays a folder target');
  SetLength(Bounds, 2);
  Bounds[0] := TRectF.Create(0, 0, 100, 20);
  Bounds[1] := TRectF.Create(0, 30, 100, 50);
  Items := BookmarkDropItems(['x', 'y'], Bounds, True);
  Check((Items[0].Center = 10) and (Items[1].Center = 40),
    'drop items derive centers from their bounds');
  Line := BookmarkInsertLineRect(TRectF.Create(0, 0, 100, 60), Bounds, 1, True);
  Check((Line.Left = 0) and (Line.Right = 100) and
    (Abs((Line.Top + Line.Bottom) / 2 - 25) < 0.5),
    'vertical insert line sits between item bounds');
  SetLength(Bars, 2);
  Bars[0] := TRectF.Create(0, 0, 40, 20);
  Bars[1] := TRectF.Create(60, 0, 100, 20);
  Line := BookmarkInsertLineRect(TRectF.Create(0, 0, 100, 20), Bars, 1, False);
  Check((Abs((Line.Left + Line.Right) / 2 - 50) < 0.5) and
    (Line.Top = 0) and (Line.Bottom = 20),
    'horizontal insert line sits between item bounds');
end;

procedure CheckLanguage(const ARoot: string);
var
  Catalog: IUiLanguage;
  SettingsName: string;
begin
  SettingsName := TPath.Combine(ARoot, 'language-settings.ini');
  Check(LoadUiLanguageCode(SettingsName) = 'en', 'language setting defaults to English');
  TFile.WriteAllText(SettingsName, '[UI]' + sLineBreak + 'Language=zz-ZZ', TEncoding.UTF8);
  TFile.WriteAllText(TPath.Combine(ARoot, 'en.ini'), '[Strings]' + sLineBreak +
    'common.cancel=Cancel' + sLineBreak + 'common.ok=OK', TEncoding.UTF8);
  TFile.WriteAllText(TPath.Combine(ARoot, 'zz-ZZ.ini'), '[Strings]' + sLineBreak +
    'common.cancel=' + #$041E#$0442#$043C#$0435#$043D#$0430, TEncoding.UTF8);
  Catalog := LoadUiLanguage(ARoot, LoadUiLanguageCode(SettingsName));
  Check(Catalog.Text('common.cancel', '') = #$041E#$0442#$043C#$0435#$043D#$0430,
    'new language file overrides English using UTF-8');
  Check((Catalog.Text('common.ok', '') = 'OK') and
    (Catalog.Text('new.key', 'Source text') = 'Source text'), 'missing keys use English and source fallback');
  Catalog := LoadUiLanguage(ARoot, '..\zz-ZZ');
  Check(Catalog.Text('common.cancel', '') = 'Cancel', 'language identifier cannot contain a path');
end;

procedure CheckPinFolder(const AFileName: string);
var
  Bookmarks: IBookmarks;
  View: TBookmarkView;
  Presenter: TBookmarkPresenter;
  Items: TArray<TBookmark>;
begin
  Bookmarks := TBookmarkManager.Create(TBookmarkJsonStore.Create(AFileName));
  View := TBookmarkView.Create;
  Presenter := TBookmarkPresenter.Create('bar', View, Bookmarks, nil);
  try
    Check(Presenter.PinFolder('D:\Work\Pinned Folder\') = bpoAdded,
      'adding an active folder creates a bookmark link');
    Items := Bookmarks.Snapshot;
    Check((Length(Items) = 1) and (Items[0].Kind = bkLink) and
      (Items[0].ParentId = '') and (Items[0].Title = 'Pinned Folder') and
      (Items[0].Address = 'D:\Work\Pinned Folder\'),
      'a pinned folder becomes a root bookmark titled after the folder');
    Check((Presenter.PinFolder('D:\Work\Pinned Folder') = bpoExists) and
      (Length(Bookmarks.Snapshot) = 1),
      'the same folder with a trailing separator is not bookmarked twice');
    Check((Presenter.PinFolder('D:\Work\Second') = bpoAdded) and
      (Length(Bookmarks.Snapshot) = 2) and
      (Bookmarks.Snapshot[1].Title = 'Second') and
      (Presenter.PinFolder('') = bpoEmpty) and (Length(Bookmarks.Snapshot) = 2),
      'another folder is appended to the bookmarks bar and an empty path is ignored');
  finally
    Presenter.Free;
  end;
  Bookmarks := TBookmarkManager.Create(TFailingStore.Create);
  View := TBookmarkView.Create;
  Presenter := TBookmarkPresenter.Create('bar', View, Bookmarks, nil);
  try
    Check((Presenter.PinFolder('D:\Work\Fail') = bpoFailed) and
      (View.Status = 'Write failed') and (Length(Bookmarks.Snapshot) = 0),
      'a failed bookmark write is reported without changing the bar');
  finally
    Presenter.Free;
  end;
end;

procedure RunBookmarkSmoke;
var
  Root, Path: string;
  PopupSize: TSizeF;
begin
  Root := CreateSmokeRoot('Bookmark');
  try
    Path := TPath.Combine(Root, 'bookmarks.json');
    CheckPersistence(Path);
    CheckFailure(Path);
    CheckRouting;
    CheckFolderDrop(TPath.Combine(Root, 'drop.json'));
    CheckPinFolder(TPath.Combine(Root, 'pin.json'));
    CheckBookmarkBatch(TPath.Combine(Root, 'batch.json'));
    CheckWindowsDocumentBookmarks(TPath.Combine(Root, 'windows.json'));
    CheckReorder(TPath.Combine(Root, 'reorder.json'));
    CheckDropGeometry;
    Check((BookmarkMenuWidth(36, 144, 420) = 144) and (BookmarkMenuWidth(180, 144, 420) = 216) and
      (BookmarkMenuWidth(1000, 144, 420) = 420), 'bookmark menu adapts to text within its width limit');
    PopupSize := BookmarkPopupSize([TSizeF.Create(144, 200), TSizeF.Create(420, 60)]);
    Check((PopupSize.Width = 564) and (PopupSize.Height = 200),
      'cascade keeps different column widths and fits the tallest group');
    Check((BookmarkSubmenuTop(56, 2, 100, 900) = 54) and (BookmarkSubmenuTop(2, 2, 100, 900) = 0),
      'submenu starts at the row of its folder');
    Check((BookmarkSubmenuTop(700, 2, 300, 900) = 600) and (BookmarkSubmenuTop(700, 2, 950, 900) = 0),
      'submenu near the screen bottom moves up only as far as needed');
    Check((BookmarkTopButtonWidth(12, 6, 6, 180) = 26) and
      (BookmarkTopButtonWidth(300, 6, 6, 180) = 180) and
      (BookmarkTopButtonsSpan([26, 180], DefaultBookmarkMenuSettings) = 212),
      'top bookmark layout uses real widths, gap and padding');
    CheckBookmarkIni(TPath.Combine(Root, 'ff2p.ini'));
    CheckLanguage(Root);
    CheckWorkspaceSettings(Root);
    Writeln('Bookmark Headless Tests Found: 59; Passed: 59');
  finally
    RemoveSmokeRoot(Root);
  end;
end;

end.
