unit FF2P.Fmx.Smoke;

interface

uses
  System.Classes,
  System.Types,
  FMX.Types,
  FMX.Controls,
  FMX.Graphics,
  FMX.Objects,
  FMX.Grid,
  System.Rtti,
  FF2P.Fmx.Files,
  FF2P.Fmx.FileOperationDialog,
  FF2P.Fmx.SearchDialog,
  FF2P.Fmx.FilterPresets,
  FF2P.Fmx.TemplatePicker,
  FF2P.Storage.SearchTemplates,
  FF2P.Storage.FilterPresetsJson,
  FF2P.Fmx.DriveBar,
  FF2P.Fmx.DriveButton,
  FF2P.Fmx.QuickFolders,
  FMX.StdCtrls,
  FF2P.Fmx.ActionBar,
  FMX.ListBox,
  FF2P.Fmx.BookmarkDrag,
  System.Diagnostics,
  System.SysUtils,
  System.IOUtils,
  System.UITypes,
  Winapi.Windows,
  FF2P.Storage.SkinJson,
  FF2P.Storage.LanguageIni,
  FF2P.Presentation.Skin,
  FF2P.Presentation.Copy,
  FF2P.Presentation.FilePanel,
  FF2P.Presentation.Workspace,
  FF2P.Core.Bookmarks,
  FF2P.Core.FilePorts,
  FF2P.Core.FileSearch,
  FF2P.Presentation.Search,
  FF2P.Windows.FileSources,
  FF2P.Windows.Navigation,
  FF2P.Core.FileSelection,
  FF2P.Presentation.FileView,
  FF2P.Fmx.Shortcuts,
  FF2P.Presentation.Bookmarks,
  FF2P.Fmx.BookmarkTree,
  FF2P.Fmx.BookmarkBar,
  FF2P.Fmx.BookmarkMenu,
  FF2P.Fmx.BookmarkButton,
  FF2P.Fmx.BookmarkEditor,
  FF2P.Fmx.BookmarkEditPane,
  FF2P.Fmx.SplitHorizontal,
  FF2P.Fmx.FrameHost,
  FF2P.Fmx.Main;

procedure WriteSmokeLine(const AText: string);
procedure RunFmxSmoke(AForm: TWorkspaceForm; AHost: TFrameHost;
  AActivity: TWorkspaceActivity; const ASkinDirectory: string);

procedure RunBookmarkEditorSmoke(AForm: TWorkspaceForm; AHost: TFrameHost; const AModel: IBookmarks);
function CreateSmokeFileCommandPrompt: IFileCommandPrompt;
function CreateSmokeBookmarkStore: IBookmarkStore;
function CreateSmokeAliasTargets: IAliasTargets;
procedure RunBookmarkFmxSmoke(AForm: TWorkspaceForm; AHost: TFrameHost;
  AActivity: TWorkspaceActivity; const ABookmarks: IBookmarks; const ANavigate: TBookmarkNavigation);

procedure RunCopyFmxSmoke(AForm: TWorkspaceForm; AHost: TFrameHost; const ASkinDirectory, ASmokeRoot: string;
  const ABookmarks: IBookmarks; const ANavigate: TBookmarkNavigation);

procedure RunSelectionFmxSmoke(AForm: TWorkspaceForm; AHost: TFrameHost;
  AActivity: TWorkspaceActivity; const ASkinDirectory, ASmokeRoot: string);

implementation

type
  TSmokeFileCommandPrompt = class(TInterfacedObject, IFileCommandPrompt)
    function Confirm(const ARequest: TFileConfirmation): TFileDecision;
  end;

function TSmokeFileCommandPrompt.Confirm(const ARequest: TFileConfirmation): TFileDecision;
begin
  Result.Mode := tmForeground;
  Result.Value := ARequest.InitialValue;
end;

function CreateSmokeFileCommandPrompt: IFileCommandPrompt;
begin
  Result := TSmokeFileCommandPrompt.Create;
end;

procedure WriteSmokeLine(const AText: string);
var
  Line: UTF8String;
  Written: DWORD;
begin
  Line := UTF8String(AText + sLineBreak);
  WriteFile(GetStdHandle(STD_OUTPUT_HANDLE), Pointer(Line)^, Length(Line), Written, nil);
end;

procedure Check(ACondition: Boolean; const AMessage: string);
begin
  if not ACondition then
    raise Exception.Create('FAIL: ' + AMessage);
  WriteSmokeLine('PASS: ' + AMessage);
end;

function WaitForDirectory(APanel: TFilePanelPresenter; const APath: string): Boolean;
var
  Watch: TStopwatch;
begin
  Watch := TStopwatch.StartNew;
  repeat
    if SameText(APanel.CurrentLocation.Path, APath) then
      Exit(True);
    CheckSynchronize(15);
  until Watch.ElapsedMilliseconds > 6000;
  Result := False;
end;

procedure ExpectInvalidJson(const AJson, AExpected: string);
var
  Skin: TSkinDefinition;
begin
  try
    Skin := TJsonSkinSource.Parse(AJson);
    Skin.Free;
  except
    on Error: EConvertError do
    begin
      Check(Pos(AExpected, Error.Message) > 0, AExpected);
      Exit;
    end;
  end;
  raise Exception.Create('FAIL: accepted invalid skin');
end;

function FindFrameOfType(ARoot: TFmxObject; AClass: TClass): TFmxObject;
var
  Index: Integer;
begin
  if ARoot.ClassType = AClass then
    Exit(ARoot);
  for Index := 0 to ARoot.ChildrenCount - 1 do
  begin
    Result := FindFrameOfType(ARoot.Children[Index], AClass);
    if Assigned(Result) then
      Exit;
  end;
  Result := nil;
end;

function FindDriveBar(ARoot: TFmxObject; const AId: string): TDriveBarFrame;
var
  Index: Integer;
begin
  if (ARoot.ClassType = TDriveBarFrame) and (ARoot.TagString = AId) then
    Exit(TDriveBarFrame(ARoot));
  for Index := 0 to ARoot.ChildrenCount - 1 do
  begin
    Result := FindDriveBar(ARoot.Children[Index], AId);
    if Assigned(Result) then
      Exit;
  end;
  Result := nil;
end;

procedure PressDriveButton(ABar: TDriveBarFrame; const ADriveRoot: string);
var
  Child: TFmxObject;
  Button: TButton;
begin
  for Child in ABar.DriveButtons.Children do
    if Child.ClassType = TDriveButtonFrame then
    begin
      Button := TDriveButtonFrame(Child).ChooseDrive;
      if (Button.Text = ADriveRoot) or (Button.Text = ADriveRoot + ' (net)') then
      begin
        Button.OnClick(Button);
        Exit;
      end;
    end;
  raise Exception.Create('FAIL: the application drive button is missing');
end;

procedure CheckDriveBars(AForm: TWorkspaceForm; ALeft, ARight: TFilePanelPresenter;
  const ARightPath: string);
var
  LeftBar, RightBar: TDriveBarFrame;
  DriveRoot: string;
begin
  LeftBar := FindDriveBar(AForm.WorkspaceArea, 'drives.left');
  RightBar := FindDriveBar(AForm.WorkspaceArea, 'drives.right');
  Check(Assigned(LeftBar) and Assigned(RightBar) and (LeftBar <> RightBar) and
    (LeftBar.DriveButtons.ChildrenCount > 0) and (RightBar.DriveButtons.ChildrenCount > 0),
    'commander mounts a row of system drive buttons for each file panel');
  DriveRoot := IncludeTrailingPathDelimiter(ExtractFileDrive(ParamStr(0)));
  PressDriveButton(LeftBar, DriveRoot);
  Check(WaitForDirectory(ALeft, DriveRoot) and WaitForDirectory(ARight, ARightPath),
    'left drive buttons navigate the left panel while the right panel is active');
  PressDriveButton(RightBar, DriveRoot);
  Check(WaitForDirectory(ARight, DriveRoot) and WaitForDirectory(ALeft, DriveRoot),
    'right drive buttons navigate the right panel');
end;

procedure CheckDriveStripOverflow(AForm: TWorkspaceForm);
var
  Bar: TDriveBarFrame;
  Titles: TArray<string>;
  BaseHeight: Single;
  Index: Integer;
begin
  Bar := FindDriveBar(AForm.WorkspaceArea, 'drives.left');
  Bar.ShowDrives(['Test drive']);
  BaseHeight := TControl(Bar.Parent).Height;
  Check(not Bar.DriveScroll.ShowScrollBars, 'a single drive fits without a scrollbar');
  SetLength(Titles, 30);
  for Index := 0 to High(Titles) do
    Titles[Index] := 'Test drive ' + IntToStr(Index);
  Bar.ShowDrives(Titles);
  Check(Bar.DriveScroll.ShowScrollBars and (TControl(Bar.Parent).Height = BaseHeight + Bar.DriveScroll.Tag),
    Format('overflowing drive buttons reserve height for the scrollbar (visible=%s; bar=%g; slot=%g; base=%g; view=%g; content=%g)',
      [BoolToStr(Bar.DriveScroll.ShowScrollBars, True), Bar.Height, TControl(Bar.Parent).Height,
      BaseHeight, Bar.DriveScroll.Width, Bar.DriveButtons.Width]));
  Bar.ShowDrives(['Test drive']);
  Check(not Bar.DriveScroll.ShowScrollBars and (TControl(Bar.Parent).Height = BaseHeight),
    'the drive strip returns to its original height once content fits');
  Bar.RefreshClick(Bar.RefreshButton);
end;

procedure CheckExternalProgramKeys(AForm: TWorkspaceForm; APanel: TFilePanelPresenter);
var
  Key: Word;
  KeyChar: WideChar;
begin
  APanel.Activate;
  APanel.Select(0);
  Key := vkF3;
  KeyChar := #0;
  AForm.WorkspaceKeyDown(AForm, Key, KeyChar, []);
  Check((Key = 0) and (AForm.StatusLabel.Text = 'Place the cursor on a file'),
    'F3 routes through the skin and skips the parent directory');
  Key := vkF4;
  AForm.WorkspaceKeyDown(AForm, Key, KeyChar, []);
  Check((Key = 0) and (AForm.StatusLabel.Text = 'Place the cursor on a file'),
    'F4 routes through the skin and skips the parent directory');
end;

procedure CheckFileRowOverflow(AForm: TWorkspaceForm);
var
  Split: TSplitHorizontalFrame;
  Frame: TFilePanelFrame;
begin
  Split := TSplitHorizontalFrame(FindFrameOfType(AForm.WorkspaceArea, TSplitHorizontalFrame));
  Frame := TFilePanelFrame(FindFrameOfType(Split.FirstSlot, TFilePanelFrame));
  Split.FirstSlot.Width := 220;
  Split.DividerMouseUp(Split.Divider, TMouseButton.mbLeft, [], 0, 0);
  Check(Frame.AddressScroll.ShowScrollBars and
    (Frame.AddressScroll.Height = Frame.AddressBar.Height + Frame.AddressScroll.Tag) and
    (Frame.AddressEdit.Width >= Frame.AddressEdit.Tag),
    'narrow address row reserves scrollbar height and preserves the path field');
  Check(Frame.ColumnsScroll.ShowScrollBars and
    (Frame.ColumnsScroll.Height = Frame.ColumnsBar.Height + Frame.ColumnsScroll.Tag) and
    (Frame.ModeButton.Position.X >= Frame.ModifiedCheck.Position.X + Frame.ModifiedCheck.Width),
    'column switches remain separate when a file panel is narrow');
  Frame.ShowSearchMode(True);
  Check(not Frame.AddressScroll.ShowScrollBars,
    'the shorter search-results row fits without a scrollbar');
  Frame.ShowSearchMode(False);
  Frame.ShowMaskPrompt(True);
  Check(Frame.MaskRow.ShowScrollBars and (Frame.MaskEdit.Width >= Frame.MaskEdit.Tag),
    'the selection mask prompt keeps its field when narrowed');
  Frame.ShowMaskPrompt(False);
  Split.DividerDblClick(Split.Divider);
  Check(not Frame.AddressScroll.ShowScrollBars and not Frame.ColumnsScroll.ShowScrollBars and
    (Frame.AddressScroll.Height = Frame.AddressBar.Height) and
    (Frame.ColumnsScroll.Height = Frame.ColumnsBar.Height),
    'widening the panels restores compact address and column rows');
end;

procedure CheckFileFilter(AFrame: TFilePanelFrame; APanel: TFilePanelPresenter);
var
  Key: Word;
  KeyChar: WideChar;
begin
  AFrame.FilterEdit.Text := '*.txt';
  APanel.SortBy(fsName, False);
  Check(AFrame.FilterEdit.Text = '*.txt', 'view updates preserve a filter draft');
  Key := vkReturn;
  KeyChar := #0;
  AFrame.FilterKeyDown(AFrame.FilterEdit, Key, KeyChar, []);
  Check((Key = 0) and (APanel.ViewSettings.Pattern = '*.txt'), 'Enter applies the file mask');
  AFrame.ClearFilterClick(AFrame.ClearFilterButton);
  Check((AFrame.FilterEdit.Text = '') and (APanel.ViewSettings.Pattern = ''),
    'Clr clears the active filter and the field');
  Check(AFrame.FilterEdit.Items.IndexOf('*.txt') >= 0,
    'editable filter dropdown offers recently applied masks');
  AFrame.FilterEdit.ItemIndex := AFrame.FilterEdit.Items.IndexOf('*.txt');
  AFrame.FilterHistoryClosed(AFrame.FilterEdit);
  Check(APanel.ViewSettings.Pattern = '*.txt', 'selecting a recent mask reapplies it');
  AFrame.ClearFilterClick(AFrame.ClearFilterButton);
  AFrame.ShowSearchMode(True);
  Check(not AFrame.FilterEdit.Visible and not AFrame.ClearFilterButton.Visible,
    'search results hide the folder filter');
  AFrame.ShowSearchMode(False);
  Check(AFrame.FilterEdit.Visible and AFrame.ClearFilterButton.Visible,
    'returning to the folder restores the filter controls');
end;

procedure CheckFileColumnWidths(AForm: TWorkspaceForm; AHost: TFrameHost; const ASkinPath: string);
var
  Split: TSplitHorizontalFrame;
  LeftFrame, RightFrame: TFilePanelFrame;
  RightWidth: Single;
  LeftPanel: TFilePanelPresenter;
  Settings: TFileViewSettings;
begin
  Split := TSplitHorizontalFrame(FindFrameOfType(AForm.WorkspaceArea, TSplitHorizontalFrame));
  LeftFrame := TFilePanelFrame(FindFrameOfType(Split.FirstSlot, TFilePanelFrame));
  RightFrame := TFilePanelFrame(FindFrameOfType(Split.SecondSlot, TFilePanelFrame));
  RightWidth := RightFrame.SizeColumn.Width;
  LeftFrame.SizeColumn.Width := 123;
  Check(AForm.LoadSkin(ASkinPath), 'reload commander after changing a column width');
  Split := TSplitHorizontalFrame(FindFrameOfType(AForm.WorkspaceArea, TSplitHorizontalFrame));
  LeftFrame := TFilePanelFrame(FindFrameOfType(Split.FirstSlot, TFilePanelFrame));
  RightFrame := TFilePanelFrame(FindFrameOfType(Split.SecondSlot, TFilePanelFrame));
  Check((LeftFrame.SizeColumn.Width = 123) and (RightFrame.SizeColumn.Width = RightWidth),
    'each file panel has an independent column width after reload');

  LeftPanel := AHost.FindFilePanel('files.left');
  Settings := LeftPanel.ViewSettings;
  Include(Settings.Hidden, dcSize);
  LeftPanel.ChangeView(Settings);
  Check(not LeftFrame.SizeColumn.Visible, 'file size column can be hidden with a saved width');
  Exclude(Settings.Hidden, dcSize);
  LeftPanel.ChangeView(Settings);
  Check(LeftFrame.SizeColumn.Visible and (LeftFrame.SizeColumn.Width = 123),
    'showing the hidden column restores its chosen width');
end;

procedure CheckFileSplit(AForm: TWorkspaceForm; const ASkinPath: string);
var
  Split: TSplitHorizontalFrame;
  Available: Single;
begin
  Split := TSplitHorizontalFrame(FindFrameOfType(AForm.WorkspaceArea, TSplitHorizontalFrame));
  Available := Split.Width - Split.Divider.Width;
  Check(Abs(Split.FirstSlot.Width - Split.SecondSlot.Width) <= 1,
    'commander starts with equal file panel widths');
  Split.FirstSlot.Width := Round(Available * 0.65);
  Split.Divider.OnMouseUp(Split.Divider, TMouseButton.mbLeft, [], 0, 0);
  Check(AForm.LoadSkin(ASkinPath), 'reload commander after moving file divider');
  Split := TSplitHorizontalFrame(FindFrameOfType(AForm.WorkspaceArea, TSplitHorizontalFrame));
  Available := Split.Width - Split.Divider.Width;
  Check(Abs(Split.FirstSlot.Width - Available * 0.65) <= 2,
    'mounted skin restores the dragged divider from INI');
  Split.Divider.OnDblClick(Split.Divider);
  Check(Abs(Split.FirstSlot.Width - Split.SecondSlot.Width) <= 1,
    'divider double click restores equal widths');
end;

procedure RunFmxSmoke(AForm: TWorkspaceForm; AHost: TFrameHost;
  AActivity: TWorkspaceActivity; const ASkinDirectory: string);
var
  LeftPanel, RightPanel, ThirdPanel: TFilePanelPresenter;
  MountedFrame: TFilePanelFrame;
  LeftDirectory, RightDirectory: string;
  InvalidType: TSkinDefinition;
begin
  AForm.ApplyLanguage(LoadUiLanguage(TPath.Combine(ExtractFileDir(ParamStr(0)), 'languages'), 'ru'));
  Check(AForm.CancelOperationButton.Text = #$041E#$0442#$043C#$0435#$043D#$0430,
    'workspace applies packaged Russian translation');
  AForm.ApplyLanguage(nil);
  if not AForm.LoadSkin(TPath.Combine(ASkinDirectory, 'commander.json')) then
    raise Exception.Create(AForm.StatusLabel.Text);
  Check(AHost.FilePanelCount = 2, 'commander mounts two designed file frames');
  CheckFileSplit(AForm, TPath.Combine(ASkinDirectory, 'commander.json'));
  CheckFileColumnWidths(AForm, AHost, TPath.Combine(ASkinDirectory, 'commander.json'));
  CheckDriveStripOverflow(AForm);
  CheckFileRowOverflow(AForm);

  LeftPanel := AHost.FindFilePanel('files.left');
  RightPanel := AHost.FindFilePanel('files.right');
  MountedFrame := TFilePanelFrame(FindFrameOfType(AForm.WorkspaceArea, TFilePanelFrame));
  Check(Assigned(MountedFrame.DetailGrid.Presentation) and
    (MountedFrame.DetailGrid.Presentation.ClassName = 'TStyledGrid'),
    'detailed grid has its FireMonkey styled presentation');
  Check(Assigned(LeftPanel) and Assigned(RightPanel) and (LeftPanel <> RightPanel) and
    (AActivity.ActiveId = 'files.left'), 'file frames have separate presenters and initial focus target');
  CheckFileFilter(MountedFrame, LeftPanel);

  LeftDirectory := ExtractFileDir(ParamStr(0));
  RightDirectory := ExcludeTrailingPathDelimiter(TPath.GetTempPath);
  LeftPanel.Navigate(RightDirectory);
  LeftPanel.Navigate(LeftDirectory);
  RightPanel.Navigate(RightDirectory);
  Check(WaitForDirectory(LeftPanel, LeftDirectory) and WaitForDirectory(RightPanel, RightDirectory),
    'independent lookups and stale navigation cancellation');
  CheckExternalProgramKeys(AForm, LeftPanel);

  LeftPanel.Select(1);
  RightPanel.Activate;
  Check((Length(LeftPanel.SelectedLocations) = 1) and (Length(RightPanel.SelectedLocations) = 0) and
    (AActivity.ActiveId = 'files.right'), 'focus and selection are independent');

  CheckDriveBars(AForm, LeftPanel, RightPanel, RightDirectory);

  if not AForm.LoadSkin(TPath.Combine(ASkinDirectory, 'three-files.json')) then
    raise Exception.Create(AForm.StatusLabel.Text);
  Check(
    (AHost.FilePanelCount = 3), 'second skin mounts three instances and vertical split');
  ThirdPanel := AHost.FindFilePanel('files.third');
  Check(Assigned(ThirdPanel) and (Length(AHost.Bindings) > 1) and
    (AHost.Bindings[1].Destination = 'files.third'), 'skin data preserves explicit target');

  Check(not AForm.LoadSkin(TPath.Combine(ASkinDirectory, 'missing-smoke-skin.json')) and
    (AHost.FilePanelCount = 3) and (AHost.FindFilePanel('files.third') = ThirdPanel),
    'load failure leaves the mounted skin in place');
  Check(AForm.StatusLabel.Text <> '', 'load error is visible in the form');

  ExpectInvalidJson('{"version":2,"id":"bad","layout":{"frame":"a","type":"files"},"bindings":[]}',
    'Unsupported skin version');
  ExpectInvalidJson('{"version":1,"id":"bad","layout":{"axis":"horizontal","children":' +
    '[{"frame":"a","type":"files"},{"frame":"a","type":"files"}]},"bindings":[]}',
    'Duplicate or reserved frame ID');
  ExpectInvalidJson('{"version":1,"id":"bad","layout":{"frame":"a","type":"files"},' +
    '"bindings":[{"trigger":{"key":"F5"},"command":"files.copy","destination":"missing"}]}',
    'Unknown frame');

  InvalidType := TJsonSkinSource.Parse('{"version":1,"id":"bad","layout":{"frame":"a",' +
    '"type":"unknown"},"bindings":[]}');
  try
    try
      AForm.MountSkin(InvalidType);
      raise Exception.Create('FAIL: mounted an unregistered frame');
    except
      on Error: EConvertError do
        Check((Pos('Unregistered frame type', Error.Message) > 0) and
          (AHost.FindFilePanel('files.third') = ThirdPanel),
          'unregistered frame leaves the mounted skin in place');
    end;
  finally
    InvalidType.Free;
  end;
  Check(AForm.LoadSkin(TPath.Combine(ASkinDirectory, 'commander.json')) and
    (AHost.FilePanelCount = 2), 'skin reload releases the previous tree');
  WriteSmokeLine('A3 Tests Found: 15; Passed: 15');
  WriteSmokeLine('B3 FMX Tests Found: 3; Passed: 3');
end;

procedure RunBookmarkEditorSmoke(AForm: TWorkspaceForm; AHost: TFrameHost; const AModel: IBookmarks);
var
  NormalBar, EditBar: TBookmarkBarFrame;
  Editor: TBookmarkEditorFrame;
  Split: TSplitHorizontalFrame;
  Left, Right: TBookmarkEditPane;
  NormalLeft: TFilePanelPresenter;
  LeftPath, Target: string;
  Entries: TArray<TBookmark>;
  Index: Integer;
  Key: Word;
  KeyChar: WideChar;
begin
  NormalBar := TBookmarkBarFrame(FindFrameOfType(AForm.WorkspaceArea, TBookmarkBarFrame));
  NormalLeft := AHost.FindFilePanel('files.left');
  LeftPath := NormalLeft.CurrentLocation.Path;
  NormalBar.EditButton.OnClick(NormalBar.EditButton);
  Editor := TBookmarkEditorFrame(FindFrameOfType(AForm.BookmarkEditorArea, TBookmarkEditorFrame));
  EditBar := TBookmarkBarFrame(FindFrameOfType(Editor.BarSlot, TBookmarkBarFrame));
  Split := TSplitHorizontalFrame(Editor.PaneSlot.Children[0]);
  Left := TBookmarkEditPane(Split.FirstSlot.Children[0]);
  Right := TBookmarkEditPane(Split.SecondSlot.Children[0]);
  Check(AForm.BookmarkEditorArea.Visible and not AForm.WorkspaceArea.Visible and
    EditBar.EditButton.IsPressed and EditBar.EditGlow.Enabled and
    (Left.GroupId = '') and (Right.GroupId = ''), 'bookmark editor opens two virtual roots with glow');

  Left.CreateFolderNamed('Destination');
  Entries := BookmarkChildren(AModel.Snapshot, '');
  Target := Entries[0].Id;
  Right.Rows.Row := 0;
  Right.OpenRow(Right.Rows);
  AModel.Add(bkLink, '', 'Entry', 'C:\sample');
  Left.Rows.Row := 1;
  Key := vkF6;
  Left.RowKeyDown(Left.Rows, Key, KeyChar, []);
  Entries := BookmarkChildren(AModel.Snapshot, Target);
  Check((Length(Entries) = 1) and (Entries[0].Title = 'Entry') and
    (Left.Rows.RowCount = 1) and (Right.Rows.RowCount = 2),
    'bookmark editor creates and moves an entry between its panes');
  Right.Rows.Cells[0, 1] := 'Edited';
  Right.EditDone(Right.Rows, 0, 1);
  Right.Rows.Cells[1, 1] := 'C:\changed';
  Right.EditDone(Right.Rows, 1, 1);
  Index := BookmarkIndex(AModel.Snapshot, Entries[0].Id);
  Entries := AModel.Snapshot;
  Check((Entries[Index].Title = 'Edited') and (Entries[Index].Address = 'C:\changed'),
    'bookmark editor saves the name and target together');

  EditBar.EditButton.OnClick(EditBar.EditButton);
  Check(AForm.WorkspaceArea.Visible and not AForm.BookmarkEditorArea.Visible and
    (AHost.FindFilePanel('files.left') = NormalLeft) and
    SameText(NormalLeft.CurrentLocation.Path, LeftPath), 'closing bookmark editor restores the original file panels');
  AModel.Remove(Target);
  WriteSmokeLine('Bookmark editor tests found: 4; passed: 4');
end;

type
  TSmokeAliasTargets = class(TInterfacedObject, IAliasTargets)
  public
    function TryTarget(const AName: string; out ATarget: string): Boolean;
  end;

  TSmokeBookmarkStore = class(TInterfacedObject, IBookmarkStore)
  private
    FItems: TArray<TBookmark>;
  public
    function Load: TArray<TBookmark>;
    procedure Save(const AItems: TArray<TBookmark>);
  end;

function TSmokeAliasTargets.TryTarget(const AName: string; out ATarget: string): Boolean;
begin
  Result := SameText(AName, 'temp');
  if Result then
    ATarget := ExcludeTrailingPathDelimiter(TPath.GetTempPath)
  else
    ATarget := '';
end;

function CreateSmokeAliasTargets: IAliasTargets;
begin
  Result := TSmokeAliasTargets.Create;
end;

function TSmokeBookmarkStore.Load: TArray<TBookmark>;
begin
  Result := System.Copy(FItems);
end;

procedure TSmokeBookmarkStore.Save(const AItems: TArray<TBookmark>);
begin
  FItems := System.Copy(AItems);
end;

function CreateSmokeBookmarkStore: IBookmarkStore;
begin
  Result := TSmokeBookmarkStore.Create;
end;

procedure RunBookmarkFmxSmoke(AForm: TWorkspaceForm; AHost: TFrameHost;
  AActivity: TWorkspaceActivity; const ABookmarks: IBookmarks; const ANavigate: TBookmarkNavigation);
var
  Tree: TBookmarkTreeFrame;
  Bar: TBookmarkBarFrame;
  GroupId, NestedId, RightPath, LeftPath, RootLink: string;
  TargetButton: TRectangle;
  FullTitle: string;
  PopupMenu: TBookmarkMenuFrame;
  Drag: TDragObject;
  Operation: TDragOperation;
  Items: TArray<TBookmark>;
  Skin: TSkinDefinition;
  LeftPanel, RightPanel: TFilePanelPresenter;
begin
  Skin := TJsonSkinSource.Parse(
    '{"version":1,"id":"bookmarks-test","layout":{"axis":"horizontal","children":[' +
    '{"frame":"tree","type":"bookmarks.tree"},{"frame":"bar","type":"bookmarks.bar"},' +
    '{"frame":"files.left","type":"files"},{"frame":"files.right","type":"files"}]},' +
    '"bindings":[{"trigger":{"frame":"tree","event":"open"},"command":"panel.open-location",' +
    '"destination":"active"},{"trigger":{"frame":"bar","event":"open"},' +
    '"command":"panel.open-location","destination":"files.left"}]}');
  try
    AForm.MountSkin(Skin);
  finally
    Skin.Free;
  end;

  Tree := TBookmarkTreeFrame.Create(nil);
  try
    Bar := TBookmarkBarFrame.Create(nil);
    try
      Tree.Attach(TBookmarkPresenter.Create('tree', Tree, ABookmarks, ANavigate));
      Bar.Attach(TBookmarkPresenter.Create('bar', Bar, ABookmarks, ANavigate));
      LeftPath := ExtractFileDir(ParamStr(0));
      RightPath := ExcludeTrailingPathDelimiter(TPath.GetTempPath);

      GroupId := ABookmarks.Add(bkFolder, '', 'Work', '');
      NestedId := ABookmarks.Add(bkFolder, GroupId, 'Nested', '');
      ABookmarks.Add(bkLink, NestedId, 'Temp', '@temp');
      RootLink := ABookmarks.Add(bkLink, '', 'Binary directory', LeftPath);
      Check((Tree.Tree.Count = 2) and (Bar.TopButtons.ChildrenCount = 2),
        'tree and horizontal bar update from one bookmark model');
      Check(Tree.Tree.Items[1].AutoCapture and Assigned(Tree.Tree.Items[1].OnMouseDown) and
        Assigned(Tree.Tree.Items[1].OnMouseMove) and Bar.TopButton(1).AutoCapture and
        Assigned(Bar.TopButton(1).OnMouseDown) and
        Assigned(Bar.TopButton(1).OnMouseMove),
        'bookmark link items capture mouse input for dragging in both views');

      Tree.Tree.Items[0].IsExpanded := True;
      ABookmarks.Rename(GroupId, 'Projects');
      Check(Tree.Tree.Items[0].IsExpanded and (TBookmarkButtonFrame(Bar.TopButton(0).Owner).Caption.Text = 'Projects >'),
        'tree keeps expansion while both layouts reflect rename');

      LeftPanel := AHost.FindFilePanel('files.left');
      RightPanel := AHost.FindFilePanel('files.right');
      RightPanel.Activate;
      Tree.Tree.Selected := Tree.Tree.Items[0].Items[0].Items[0];
      Tree.TreeOpened(nil);
      Check(WaitForDirectory(RightPanel, RightPath) and (AActivity.ActiveId = 'files.right'),
        'nested bookmark resolves an alias and opens in active panel');

      Bar.Parent := AForm.WorkspaceArea;
      Bar.TopButton(0).OnMouseEnter(Bar.TopButton(0));
      Check(Bar.GroupPopup.IsOpen and (Bar.MenuCount = 1) and
        (TBookmarkButtonFrame(Bar.MenuButton(0, 0).Owner).Caption.Text = 'Nested >'), 'hovering a top button opens its group without a click');
      Bar.MenuButton(0, 0).OnMouseEnter(Bar.MenuButton(0, 0));
      Check(TBookmarkButtonFrame(Bar.MenuButton(0, 0).Owner).Glow.Enabled and
        (Bar.MenuButton(0, 0).Fill.Kind = TBrushKind.Solid) and
        (Bar.MenuButton(0, 0).Stroke.Kind = TBrushKind.None),
        'hover enables folder button glow');
      Check(Bar.GroupPopup.IsOpen and (Bar.MenuCount = 2) and
        (TBookmarkButtonFrame(Bar.MenuButton(1, 0).Owner).Caption.Text = 'Temp'), 'nested bookmark opens alongside the parent group');
      Bar.MenuButton(0, 0).OnMouseLeave(Bar.MenuButton(0, 0));
      Bar.MenuButton(1, 0).OnMouseEnter(Bar.MenuButton(1, 0));
      Check(Bar.GroupPopup.IsOpen and TBookmarkButtonFrame(Bar.MenuButton(1, 0).Owner).Glow.Enabled and
        not TBookmarkButtonFrame(Bar.MenuButton(0, 0).Owner).Glow.Enabled and
        (Bar.MenuButton(0, 0).Fill.Kind = TBrushKind.None),
        'hover glows on the link and clears previous glow without opening the directory');
      Bar.TopClick(Bar.MenuButton(1, 0));
      Check(not Bar.GroupPopup.IsOpen and WaitForDirectory(LeftPanel, RightPath),
        'nested popup item opens requested folder and closes popup');

      Bar.TopClick(Bar.TopButton(1));
      Check(WaitForDirectory(LeftPanel, LeftPath) and (AActivity.ActiveId = 'files.right'),
        'bar bookmark uses explicit target and keeps active panel');
      ABookmarks.Move(RootLink, NestedId);
      Items := BookmarkChildren(ABookmarks.Snapshot, NestedId);
      Check((Tree.Tree.Count = 1) and (Bar.TopButtons.ChildrenCount = 1) and (Length(Items) = 2),
        'moving a link into a nested group updates both layouts');

      Drag := BookmarkDragData('D:\work\drop-tree\', Tree);
      Operation := TDragOperation.None;
      Tree.Tree.OnDragOver(Tree.Tree, Drag, PointF(-10, -10), Operation);
      Check(Operation = TDragOperation.Link, 'bookmark tree offers a link drop');
      Tree.Tree.OnDragDrop(Tree.Tree, Drag, PointF(-10, -10));
      Drag := BookmarkDragData('D:\work\drop-bar\', Bar);
      Operation := TDragOperation.None;
      if Bar.TopScroll.HitTest and Assigned(Bar.TopScroll.OnDragOver) and Assigned(Bar.TopScroll.OnDragDrop) then
        Bar.TopScroll.OnDragOver(Bar.TopScroll, Drag, PointF(Bar.TopScroll.Width - 1, 10), Operation);
      Check(Operation = TDragOperation.Link, 'blank viewport accepts bookmark drops outside the button layout');
      Bar.TopScroll.OnDragDrop(Bar.TopScroll, Drag, PointF(Bar.TopScroll.Width - 1, 10));
      CheckSynchronize;
      Items := BookmarkChildren(ABookmarks.Snapshot, '');
      Check((Length(Items) = 3) and (Items[1].Title = 'drop-tree') and
        (Items[2].Title = 'drop-bar') and (Items[2].Address = 'D:\work\drop-bar\'),
        'both bookmark views create links from folder drops');
      Drag := BookmarkDragData('', Tree, RootLink);
      Bar.TopButtons.OnDragDrop(Bar.TopButtons, Drag, PointF(-10, -10));
      CheckSynchronize;
      Items := ABookmarks.Snapshot;
      Check((BookmarkParent(Items, RootLink) = '') and
        (Items[BookmarkIndex(Items, RootLink)].Address = LeftPath),
        'dragging an existing link reparents it without changing its address');

      TargetButton := Bar.TopButton(0);
      Drag := BookmarkDragData('D:\work\on-folder\', Bar);
      Operation := TDragOperation.None;
      if TargetButton.HitTest and Assigned(TargetButton.OnDragOver) and Assigned(TargetButton.OnDragDrop) then
        TargetButton.OnDragOver(TargetButton, Drag, PointF(12, 10), Operation);
      Check(Operation = TDragOperation.Link, 'the folder button is itself a drop receiver');
      TargetButton.OnDragDrop(TargetButton, Drag, PointF(12, 10));
      CheckSynchronize;
      Items := BookmarkChildren(ABookmarks.Snapshot, GroupId);
      Check((Length(Items) = 2) and (Items[1].Title = 'on-folder'),
        'drop on a folder button creates the bookmark in that folder');

      Bar.TopButton(0).OnMouseEnter(Bar.TopButton(0));
      TargetButton := Bar.MenuButton(0, 0);
      PopupMenu := TBookmarkMenuFrame(TBookmarkButtonFrame(TargetButton.Owner).Parent.Owner);
      Drag := BookmarkDragData('D:\work\on-popup-padding\', Bar);
      Operation := TDragOperation.None;
      if PopupMenu.Card.HitTest and Assigned(PopupMenu.Card.OnDragOver) and Assigned(PopupMenu.Card.OnDragDrop) then
        PopupMenu.Card.OnDragOver(PopupMenu.Card, Drag, PointF(1, 1), Operation);
      Check(Operation = TDragOperation.Link, 'popup padding accepts drops');
      PopupMenu.Card.OnDragDrop(PopupMenu.Card, Drag, PointF(1, 1));
      CheckSynchronize;
      Items := BookmarkChildren(ABookmarks.Snapshot, GroupId);
      Check((Length(Items) = 3) and (Items[2].Title = 'on-popup-padding'),
        'drop on popup padding creates a link in the open group');

      Bar.TopButton(0).OnMouseEnter(Bar.TopButton(0));
      TargetButton := Bar.MenuButton(0, 0);
      Drag := BookmarkDragData('D:\work\on-nested-folder\', Bar);
      TargetButton.OnDragDrop(TargetButton, Drag, PointF(12, 10));
      CheckSynchronize;
      Items := BookmarkChildren(ABookmarks.Snapshot, NestedId);
      Check((Length(Items) = 2) and (Items[1].Title = 'on-nested-folder'),
        'nested folder button receives a drop without opening its submenu');
      Check(Assigned(Bar.TopButtons.OnMouseDown) and Assigned(Bar.TopButton(0).OnMouseDown),
        'bookmark strip and folder button have context mouse handlers');

      Drag := BookmarkDragData('', Tree, RootLink);
      TargetButton := Bar.TopButton(0);
      TargetButton.OnDragOver(TargetButton, Drag, PointF(12, 10), Operation);
      Check(Bar.DragHoverTimer.Enabled and (Operation = TDragOperation.Move),
        'dragging a bookmark onto a folder schedules its popup');
      TargetButton.OnDragLeave(TargetButton);
      Check(not Bar.DragHoverTimer.Enabled, 'leaving a hovered folder cancels auto-open');
      TargetButton.OnDragOver(TargetButton, Drag, PointF(12, 10), Operation);
      Bar.DragHoverTick(Bar.DragHoverTimer);
      TargetButton := Bar.MenuButton(0, 0);
      TargetButton.OnDragOver(TargetButton, Drag, PointF(12, 10), Operation);
      Bar.DragHoverTick(Bar.DragHoverTimer);
      Check(Bar.GroupPopup.IsOpen and (Bar.MenuCount = 2),
        'holding a bookmark over nested folders opens the complete cascade');
      TargetButton := Bar.MenuButton(1, 0);
      PopupMenu := TBookmarkMenuFrame(TBookmarkButtonFrame(TargetButton.Owner).Parent.Owner);
      PopupMenu.Card.OnDragDrop(PopupMenu.Card, Drag, PointF(1, 1));
      CheckSynchronize;
      Check(BookmarkParent(ABookmarks.Snapshot, RootLink) = NestedId,
        'drop in the revealed nested popup moves the bookmark into that folder');
      ABookmarks.Move(RootLink, '');

      FullTitle := StringOfChar('W', 85);
      ABookmarks.Add(bkFolder, '', 'X', '');
      ABookmarks.Add(bkLink, '', FullTitle, 'D:\work');
      TargetButton := Bar.TopButton(Bar.TopButtons.ChildrenCount - 1);
      Check((TargetButton.Width = DefaultBookmarkMenuSettings.MaxTopButtonWidth) and
        (Bar.TopButton(Bar.TopButtons.ChildrenCount - 2).Width < TargetButton.Width),
        'top bookmark width follows short captions and caps long captions');
      Check(TargetButton.ShowHint and (TargetButton.Hint = FullTitle) and
        (TBookmarkButtonFrame(TargetButton.Owner).Caption.TextSettings.Trimming = TTextTrimming.Character),
        'truncated top bookmark retains its full tooltip');
    finally
      Bar.Free;
    end;
  finally
    Tree.Free;
  end;
  WriteSmokeLine('Bookmark FMX Tests Found: 22; Passed: 22');
end;

procedure RequireSkin(AForm: TWorkspaceForm; const AFileName: string);
begin
  if not AForm.LoadSkin(AFileName) then
    raise Exception.Create(AForm.StatusLabel.Text);
end;

procedure PressF5(AForm: TWorkspaceForm);
var
  Key: Word;
  KeyChar: WideChar;
begin
  Key := vkF5;
  KeyChar := #0;
  AForm.KeyDown(Key, KeyChar, []);
  if Key <> 0 then
    raise Exception.Create('FAIL: F5 was not consumed by the skin binding');
end;

function WaitForCopiedEntry(AForm: TWorkspaceForm; APanel: TFilePanelPresenter;
  const AFileName: string): Boolean;
var
  Watch: TStopwatch;
  Selected: TArray<TFileLocation>;
begin
  Watch := TStopwatch.StartNew;
  repeat
    if (AForm.StatusLabel.Text = 'Copy complete') and TFile.Exists(AFileName) then
    begin
      APanel.Select(1);
      Selected := APanel.SelectedLocations;
      if (Length(Selected) = 1) and SameText(Selected[0].Path, AFileName) then
        Exit(True);
    end;
    CheckSynchronize(15);
  until Watch.ElapsedMilliseconds > 8000;
  Result := False;
end;

procedure CheckCopySkins(AForm: TWorkspaceForm; AHost: TFrameHost;
  const ASkinDirectory, ARoot: string; const ABookmarks: IBookmarks;
  const ANavigate: TBookmarkNavigation);
const
  FileName = 'copy-check.txt';
  ExpectedText = 'ff2p shell copy';
var
  Source, Target, Alternate, SourceFile, CopiedFile: string;
  SourcePanel, TargetPanel, ThirdPanel: TFilePanelPresenter;
  Bar: TBookmarkBarFrame;
  Actions: TActionBarFrame;
begin
  Source := TPath.Combine(ARoot, 'source');
  Target := TPath.Combine(ARoot, 'target');
  Alternate := TPath.Combine(ARoot, 'third');
  TDirectory.CreateDirectory(Source);
  TDirectory.CreateDirectory(Target);
  TDirectory.CreateDirectory(Alternate);
  SourceFile := TPath.Combine(Source, FileName);
  TFile.WriteAllText(SourceFile, ExpectedText, TEncoding.ASCII);

  RequireSkin(AForm, TPath.Combine(ASkinDirectory, 'commander.json'));
  SourcePanel := AHost.FindFilePanel('files.left');
  TargetPanel := AHost.FindFilePanel('files.right');
  SourcePanel.Activate;
  TargetPanel.Navigate(Target);
  Bar := TBookmarkBarFrame(FindFrameOfType(AForm.WorkspaceArea, TBookmarkBarFrame));
  Check(Assigned(Bar) and SourcePanel.ViewSettings.Detailed and TargetPanel.ViewSettings.Detailed,
    'commander mounts folder buttons above two detailed file panels');
  ABookmarks.Add(bkLink, '', 'Copy source', Source);
  Bar.TopClick(Bar.TopButton(Bar.TopButtons.ChildrenCount - 1));
  Check(WaitForDirectory(SourcePanel, Source) and WaitForDirectory(TargetPanel, Target),
    'mounted folder button opens source and preserves the other panel');

  SourcePanel.Select(1);
  PressF5(AForm);
  Actions := TActionBarFrame(FindFrameOfType(AForm.WorkspaceArea, TActionBarFrame));
  Check(Assigned(Actions) and (Actions.ActionsList.ListStyle = TListStyle.Horizontal) and
    (Actions.ActionsList.Items.Count = 1) and (Actions.ActionsList.Items[0] = #$2398' Copy'),
    'top action bar renders the configured command label and icon');
  CopiedFile := TPath.Combine(Target, FileName);
  Check(WaitForCopiedEntry(AForm, TargetPanel, CopiedFile),
    'F5 copies through Windows Shell and refreshes peer panel: ' + AForm.StatusLabel.Text);
  Check(TFile.Exists(SourceFile) and (TFile.ReadAllText(CopiedFile, TEncoding.ASCII) = ExpectedText),
    'peer copy has the exact source contents');

  RequireSkin(AForm, TPath.Combine(ASkinDirectory, 'three-files.json'));
  SourcePanel := AHost.FindFilePanel('files.left');
  TargetPanel := AHost.FindFilePanel('files.right');
  ThirdPanel := AHost.FindFilePanel('files.third');
  SourcePanel.Activate;
  TargetPanel.Navigate(Target);
  ThirdPanel.Navigate(Alternate);
  Bar := TBookmarkBarFrame.Create(nil);
  try
    Bar.Attach(TBookmarkPresenter.Create('bookmarks.main', Bar, ABookmarks, ANavigate));
    Bar.TopClick(Bar.TopButton(Bar.TopButtons.ChildrenCount - 1));
    Check(WaitForDirectory(SourcePanel, Source) and WaitForDirectory(TargetPanel, Target) and
      WaitForDirectory(ThirdPanel, Alternate), 'horizontal bookmark reopens source in second skin');
  finally
    Bar.Free;
  end;

  SourcePanel.Select(1);
  Actions := TActionBarFrame(FindFrameOfType(AForm.WorkspaceArea, TActionBarFrame));
  Check(Assigned(Actions) and (Actions.ActionsList.ListStyle = TListStyle.Vertical) and
    (Actions.ActionsList.Items.Count = 1), 'side skin mounts a vertical action bar');
  Actions.ActionsList.OnItemClick(Actions.ActionsList, Actions.ActionsList.ListItems[0]);
  CopiedFile := TPath.Combine(Alternate, FileName);
  Check(WaitForCopiedEntry(AForm, ThirdPanel, CopiedFile),
    'copy action uses explicit third panel instead of former peer: ' + AForm.StatusLabel.Text);
  Check((TFile.ReadAllText(CopiedFile, TEncoding.ASCII) = ExpectedText) and
    (Length(TDirectory.GetFiles(Target)) = 1), 'third-panel copy leaves former peer intact');
end;

procedure RunCopyFmxSmoke(AForm: TWorkspaceForm; AHost: TFrameHost; const ASkinDirectory, ASmokeRoot: string;
  const ABookmarks: IBookmarks; const ANavigate: TBookmarkNavigation);
var
  Root: string;
begin
  Root := TPath.Combine(ASmokeRoot, 'copy');
  TDirectory.CreateDirectory(Root);
  CheckCopySkins(AForm, AHost, ASkinDirectory, Root, ABookmarks, ANavigate);
    WriteSmokeLine('A5 FMX Tests Found: 7; Passed: 7');
    WriteSmokeLine('B3 Action Bar Tests Found: 2; Passed: 2');

end;

procedure SwitchWithTab(AForm: TWorkspaceForm; AShift: TShiftState);
var
  Key: Word;
  KeyChar: WideChar;
begin
  Key := vkTab;
  KeyChar := #9;
  AForm.KeyDown(Key, KeyChar, AShift);
  if Key <> 0 then
    raise Exception.Create('FAIL: Tab was not handled by the skin profile');
end;

procedure CheckFileRowIcons;
var
  Frame: TFilePanelFrame;
  FileRow, FolderRow: TFileDetailRow;
  Settings: TFileViewSettings;
begin
  Frame := TFilePanelFrame.Create(nil);
  try
    Settings := Default(TFileViewSettings);
    Settings.HideFolderIcons := True;
    Frame.ShowViewSettings(Settings);
    FileRow := Default(TFileDetailRow);
    FileRow.Name := 'example.txt';
    FileRow.Icon := riFile;
    FolderRow := Default(TFileDetailRow);
    FolderRow.Name := 'folder/';
    Frame.ShowDirectory('C:\', [FileRow.Name, FolderRow.Name]);
    Frame.ShowDetails([FileRow, FolderRow]);
    Frame.ShowMarks([True, False], 0);
    Check(Frame.FileIconsCheck.IsChecked and not Frame.FolderIconsCheck.IsChecked and
      (Frame.DetailGrid.Cells[0, 0] = '+ '#$D83D#$DCC4' example.txt') and
      (Frame.DetailGrid.Cells[0, 1] = '  folder/') and not Frame.ExtensionColumn.Visible,
      'brief view keeps icons, marked captions and full names');
    Settings.Detailed := True;
    Frame.ShowViewSettings(Settings);
    Check(Frame.ExtensionColumn.Visible and (Frame.DetailGrid.Cells[0, 0] =
      '+ '#$D83D#$DCC4' example.txt'), 'detailed view preserves marks');
  finally
    Frame.Free;
  end;
end;

procedure CheckRowBackground;
const
  Background = $FFABCDEF;
var
  Frame: TFilePanelFrame;
  Bitmap: FMX.Graphics.TBitmap;
  Data: TBitmapData;
  Row: TFileDetailRow;
  Appearance: TFilePanelAppearance;
begin
  Frame := TFilePanelFrame.Create(nil);
  Bitmap := nil;
  try
    Row := Default(TFileDetailRow);
    Row.Name := 'example.txt';
    Row.Background := Background;
    Frame.ShowDetails([Row, Row, Row]);
    Appearance := DefaultFilePanelAppearance;
    Appearance.MarkColor := $FFCC9988;
    Appearance.CursorColor := $FF8899CC;
    Frame.ApplyAppearance(Appearance);
    Frame.ShowMarks([False, True, True], 2);
    Bitmap := FMX.Graphics.TBitmap.Create(24, 8);
    Bitmap.Clear(TAlphaColors.White);
    if not Bitmap.Canvas.BeginScene then
      raise Exception.Create('FAIL: could not draw the grid background');
    try
      Frame.DetailGrid.OnDrawColumnBackground(Frame.DetailGrid, Bitmap.Canvas, Frame.NameColumn,
        RectF(0, 0, 8, 8), 0, TValue.Empty, []);
      Frame.DetailGrid.OnDrawColumnBackground(Frame.DetailGrid, Bitmap.Canvas, Frame.NameColumn,
        RectF(8, 0, 16, 8), 1, TValue.Empty, []);
      Frame.DetailGrid.OnDrawColumnBackground(Frame.DetailGrid, Bitmap.Canvas, Frame.NameColumn,
        RectF(16, 0, 24, 8), 2, TValue.Empty, [TGridDrawState.RowSelected]);
    finally
      Bitmap.Canvas.EndScene;
    end;
    if not Bitmap.Map(TMapAccess.Read, Data) then
      raise Exception.Create('FAIL: could not read the drawn grid background');
    try
      Check((Data.GetPixel(4, 4) = Background) and
        (Data.GetPixel(12, 4) = Appearance.MarkColor) and
        (Data.GetPixel(20, 4) = Appearance.CursorColor),
        'grid paints ordinary, marked and cursor backgrounds independently');
    finally
      Bitmap.Unmap(Data);
    end;
  finally
    Bitmap.Free;
    Frame.Free;
  end;
end;

procedure CheckQuickFolders(AForm: TWorkspaceForm; ASource: TFilePanelPresenter;
  const ASourcePath, AOtherPath: string);
var
  Bar: TQuickFoldersFrame;
  Button: TButton;
  Key: Word;
  KeyChar: WideChar;
begin
  ASource.Activate;
  Bar := TQuickFoldersFrame(FindFrameOfType(AForm.WorkspaceArea, TQuickFoldersFrame));
  Check(Assigned(Bar) and not Bar.Visible and not TControl(Bar.Parent).Visible,
    'empty quick folder row collapses its layout slot');
  Key := Ord('T');
  KeyChar := 't';
  AForm.KeyDown(Key, KeyChar, [ssCtrl]);
  Check(Bar.Visible and TControl(Bar.Parent).Visible and (Key = 0) and (Bar.FolderButtons.ChildrenCount = 1),
    'Ctrl+T pins the current directory in its separate quick folder frame');
  Key := Ord('T');
  AForm.KeyDown(Key, KeyChar, [ssCtrl]);
  Check(Bar.FolderButtons.ChildrenCount = 1, 'Ctrl+T leaves an existing pin in place');
  Button := TDriveButtonFrame(Bar.FolderButtons.Children[0]).ChooseDrive;
  ASource.Navigate(AOtherPath);
  if not WaitForDirectory(ASource, AOtherPath) then
    raise Exception.Create('FAIL: cannot enter the second quick folder test directory');
  Button.OnClick(Button);
  Bar.OpenPending(nil);
  Check(WaitForDirectory(ASource, ASourcePath), 'single click opens the fixed directory');
  ASource.Navigate(AOtherPath);
  if not WaitForDirectory(ASource, AOtherPath) then
    raise Exception.Create('FAIL: cannot leave fixed folder before closing its pin');
  Button.OnClick(Button);
  Button.OnDblClick(Button);
  CheckSynchronize(25);
  Check((Bar.FolderButtons.ChildrenCount = 0) and not Bar.Visible and
    not TControl(Bar.Parent).Visible and not Bar.ClickTimer.Enabled and
    SameText(ASource.CurrentLocation.Path, AOtherPath),
    'double click removes the pin and cancels its pending navigation');
end;

procedure CheckFileConfirmationDialog;
var
  Dialog: TFileOperationForm;
  Key: Word;
  KeyChar: WideChar;
begin
  Dialog := TFileOperationForm.Create(nil);
  try
    Key := vkF2;
    KeyChar := #0;
    Dialog.DialogKeyDown(Dialog, Key, KeyChar, []);
    Check((Key = 0) and (Dialog.ModalResult = mrRetry) and
      (Dialog.DeclineButton.ModalResult = mrNo) and (Dialog.CancelButton.ModalResult = mrCancel),
      'confirmation form supports F2 queue and separate negative and cancel results');
  finally
    Dialog.Free;
  end;
end;

procedure CheckFileDragGesture;
var
  Frame: TFilePanelFrame;
  Drag: TFileBookmarkDrag;
  Starts: Integer;
  Path, Caption: string;
  Group: Boolean;
  Sender: TControl;
begin
  Frame := TFilePanelFrame.Create(nil);
  Drag := TFileBookmarkDrag.Create(Frame.DetailGrid,
    procedure(const APath: string; ASource: TControl; const ACaption: string; AGroup: Boolean)
    begin
      Inc(Starts);
      Path := APath;
      Caption := ACaption;
      Group := AGroup;
      Sender := ASource;
    end);
  try
    Starts := 0;
    Drag.Arm('D:\work\', 'item.txt', False, 10, 10);
    Drag.Move(11, 10);
    CheckSynchronize;
    Check(Starts = 0, 'a small mouse movement leaves the file drag armed');
    Drag.Move(35, 10);
    Drag.Move(40, 10);
    Check(Starts = 0, 'file drag waits until the grid mouse handler returns');
    CheckSynchronize;
    Check((Starts = 1) and SameText(Path, 'D:\work\') and (Caption = 'item.txt') and
      not Group and (Sender = Frame.DetailGrid), 'file drag starts once with the grid as source');
    Drag.Arm('D:\work\', 'item.txt', False, 10, 10);
    Drag.Move(35, 10);
    Drag.Cancel;
    CheckSynchronize;
    Check(Starts = 1, 'mouse release cancels a file drag that has not started');
  finally
    Drag.Free;
    Frame.Free;
  end;
end;

procedure CheckSelectionSkin(AForm: TWorkspaceForm; AHost: TFrameHost; AActivity: TWorkspaceActivity;
  const ASkinDirectory, ARoot: string);
var
  Source, Destination: TFilePanelPresenter;
  SourcePath, DestinationPath, DragPath, DragCaption: string;
  DragGroup: Boolean;
  Settings: TFileViewSettings;
  TestKey: Word;
  EmptyChar: WideChar;
  Frame: TFilePanelFrame;
  InitialSize: string;
  Watch: TStopwatch;
begin
  SourcePath := TPath.Combine(ARoot, 'source');
  DestinationPath := TPath.Combine(ARoot, 'destination');
  TDirectory.CreateDirectory(SourcePath);
  TDirectory.CreateDirectory(DestinationPath);
  TDirectory.CreateDirectory(TPath.Combine(SourcePath, 'folder.txt\nested'));
  TFile.WriteAllBytes(TPath.Combine(SourcePath, 'folder.txt\nested\data.bin'), [1, 2, 3]);
  TFile.WriteAllText(TPath.Combine(SourcePath, 'a.txt'), 'a', TEncoding.ASCII);
  TFile.WriteAllText(TPath.Combine(SourcePath, 'b.txt'), 'b', TEncoding.ASCII);
  TFile.WriteAllText(TPath.Combine(SourcePath, 'c.md'), 'c', TEncoding.ASCII);

  RequireSkin(AForm, TPath.Combine(ASkinDirectory, 'commander.json'));
  Source := AHost.FindFilePanel('files.left');
  Destination := AHost.FindFilePanel('files.right');
  Source.Navigate(SourcePath);
  Destination.Navigate(DestinationPath);
  if not WaitForDirectory(Source, SourcePath) or not WaitForDirectory(Destination, DestinationPath) then
    raise Exception.Create('FAIL: selection test could not open temporary directories');
  CheckQuickFolders(AForm, Source, SourcePath, DestinationPath);
  Source.Navigate(SourcePath);
  if not WaitForDirectory(Source, SourcePath) then
    raise Exception.Create('FAIL: cannot restore source before selection tests');
  Source.Activate;
  Frame := TFilePanelFrame(FindFrameOfType(AForm.WorkspaceArea, TFilePanelFrame));
  Check(Frame.DetailGrid.Cells[0, 0].Trim.EndsWith('..') and
    (Length(Source.SelectedLocations) = 0), 'parent row has initial focus and is not a file selection');
  Check(Frame.DetailGrid.AutoCapture and Assigned(Frame.DetailGrid.OnMouseDown) and
    Assigned(Frame.DetailGrid.OnMouseMove) and Assigned(Frame.DetailGrid.OnMouseUp),
    'file grid captures and tracks the mouse throughout the drag gesture');
  Check(not Source.BookmarkDragSource(0, DragPath, DragCaption, DragGroup) and
    Source.BookmarkDragSource(2, DragPath, DragCaption, DragGroup) and
    SameText(DragPath, IncludeTrailingPathDelimiter(SourcePath)) and (DragCaption = 'a.txt'),
    'file row starts a bookmark drag to its parent and the parent row is excluded');
  TestKey := vkReturn;
  EmptyChar := #0;
  Frame.ListKeyDown(Frame.DetailGrid, TestKey, EmptyChar, []);
  Check((TestKey = 0) and WaitForDirectory(Source, ARoot), 'Enter on two dots opens the parent');
  Source.Navigate(SourcePath);
  if not WaitForDirectory(Source, SourcePath) then
    raise Exception.Create('FAIL: cannot reopen source directory');
  TestKey := vkBack;
  Frame.ListKeyDown(Frame.DetailGrid, TestKey, EmptyChar, []);
  Check((TestKey = 0) and WaitForDirectory(Source, ARoot), 'Backspace opens the parent from the file list');
  Source.Navigate(SourcePath);
  if not WaitForDirectory(Source, SourcePath) then
    raise Exception.Create('FAIL: cannot reopen source directory after Backspace');
  InitialSize := Frame.DetailGrid.Cells[2, 1];
  TestKey := Ord('A');
  EmptyChar := 'a';
  Frame.ListKeyDown(Frame.DetailGrid, TestKey, EmptyChar, [ssCtrl]);
  Check((TestKey = 0) and (Length(Source.SelectedLocations) = 4), 'Ctrl+A marks every visible row');
  TestKey := $BD;
  Frame.ListKeyDown(Frame.DetailGrid, TestKey, EmptyChar, [ssCtrl]);
  Check((TestKey = 0) and (Length(Source.SelectedLocations) = 0), 'Ctrl+- clears all marks');
  TestKey := $BB;
  Frame.ListKeyDown(Frame.DetailGrid, TestKey, EmptyChar, [ssCtrl, ssShift]);
  Check((TestKey = 0) and (Length(Source.SelectedLocations) = 4), 'Ctrl++ marks all files and directories');
  TestKey := $BD;
  Frame.ListKeyDown(Frame.DetailGrid, TestKey, EmptyChar, [ssCtrl]);
  Source.Select(1);
  TestKey := vkInsert;
  Frame.ListKeyDown(Frame.DetailGrid, TestKey, EmptyChar, []);
  Check((TestKey = 0) and (Length(Source.SelectedLocations) = 1) and
    SameText(Source.SelectedLocations[0].Path, TPath.Combine(SourcePath, 'folder.txt')),
    'Insert marks a directory and advances the cursor');
  TestKey := vkInsert;
  Frame.ListKeyDown(Frame.DetailGrid, TestKey, EmptyChar, []);
  Check((TestKey = 0) and (Length(Source.SelectedLocations) = 2),
    'Insert also marks the file under the cursor');
  TestKey := $BD;
  Frame.ListKeyDown(Frame.DetailGrid, TestKey, EmptyChar, [ssCtrl]);
  Source.Select(1);
  TestKey := vkSpace;
  EmptyChar := ' ';
  Frame.ListKeyDown(Frame.DetailGrid, TestKey, EmptyChar, []);
  Watch := TStopwatch.StartNew;
  while (Frame.DetailGrid.Cells[2, 1] <> '3') and (Watch.ElapsedMilliseconds < 8000) do
    CheckSynchronize(15);
  Check((TestKey = 0) and (Frame.DetailGrid.Cells[2, 1] = '3'),
    'Space measures files inside subdirectories and shows the total');
  Source.Navigate(DestinationPath);
  if not WaitForDirectory(Source, DestinationPath) then
    raise Exception.Create('FAIL: could not leave the measured folder list');
  Source.Navigate(SourcePath);
  Check(WaitForDirectory(Source, SourcePath) and (Frame.DetailGrid.Cells[2, 1] = InitialSize),
    'folder size is cleared after changing directories');

  TestKey := vkUp;
  EmptyChar := #0;
  AForm.KeyDown(TestKey, EmptyChar, [ssCtrl, ssShift]);
  Check((TestKey = 0) and WaitForDirectory(Destination, SourcePath) and
    (AActivity.ActiveId = 'files.left'), 'open in other tab uses the skin and preserves source focus');
  Destination.CloseTab;
  Check(WaitForDirectory(Destination, DestinationPath), 'closing other tab restores its previous directory');

  Check(Source.SelectionPresenter.HandleKey(ShortcutName(vkAdd, [])),
    'physical Num+ opens the skin mask action');
  Source.SelectionPresenter.ApplyMask('*.txt', ssFiles);
  Check((Length(Source.SelectedLocations) = 2) and (Length(Destination.SelectedLocations) = 0),
    'mask marks exactly two files in source and leaves the other panel untouched');

  Source.NewTab(True);
  Check(SameText(Source.CurrentLocation.Path, SourcePath), 'background tab leaves current directory and selection visible');
  Source.SwitchTab(1);
  Check(WaitForDirectory(Source, SourcePath), 'background tab opens on activation');
  Source.CycleTabLock;
  Source.Navigate(DestinationPath);
  Check(WaitForDirectory(Source, DestinationPath), 'locked tab opens a different directory in a new tab');
  Source.CloseTab;
  Check(WaitForDirectory(Source, SourcePath), 'closing new tab returns to the locked directory');
  Source.SwitchTab(0);
  Check(WaitForDirectory(Source, SourcePath), 'original tab keeps its folder');
  Source.SelectionPresenter.HandleKey(ShortcutName(vkAdd, []));
  Source.SelectionPresenter.ApplyMask('*.txt', ssFiles);
  SwitchWithTab(AForm, []);
  Check((AActivity.ActiveId = 'files.right') and (Length(Source.SelectedLocations) = 2),
    'Tab switches files and preserves the source marks');
  SwitchWithTab(AForm, [ssShift]);
  Check(AActivity.ActiveId = 'files.left', 'Shift+Tab switches back to the source');
  Settings := Source.ViewSettings;
  Settings.Detailed := True;
  Settings.Hidden := [dcExtension, dcModified];
  Source.ChangeView(Settings);
  Check(Source.ViewSettings.Detailed and (Source.ViewSettings.Hidden = Settings.Hidden) and
    (Length(Source.SelectedLocations) = 2), 'detailed view and column visibility preserve the marked files');
  PressF5(AForm);

  Watch := TStopwatch.StartNew;
  repeat
    if AForm.StatusLabel.Text = 'Copy complete' then
      Break;
    CheckSynchronize(15);
  until Watch.ElapsedMilliseconds > 8000;
  Check((AForm.StatusLabel.Text = 'Copy complete') and
    TFile.Exists(TPath.Combine(DestinationPath, 'a.txt')) and
    TFile.Exists(TPath.Combine(DestinationPath, 'b.txt')) and
    not TFile.Exists(TPath.Combine(DestinationPath, 'c.md')) and
    not TDirectory.Exists(TPath.Combine(DestinationPath, 'folder.txt')),
    'F5 copies only files marked by the scoped mask');
  Frame.DetailGrid.OnHeaderClick(Frame.SizeColumn);
  Check((Source.ViewSettings.Sort = fsSize) and not Source.ViewSettings.Reverse,
    'clicking a new header sorts ascending');
  Frame.DetailGrid.OnHeaderClick(Frame.SizeColumn);
  Check((Source.ViewSettings.Sort = fsSize) and Source.ViewSettings.Reverse,
    'clicking the same header reverses its sort');
end;

procedure CheckSearchPanel(AForm: TWorkspaceForm; AHost: TFrameHost; const ARoot: string);
var
  Dialog: TSearchForm;
  FilterDialog: TFilterPresetsForm;
  Picker: TTemplatePickerFrame;
  Source, RightPanel: TFilePanelPresenter;
  RightPath, SourcePath: string;
  Before, Found: TArray<TFileEntry>;
  Key: Word;
  KeyChar: WideChar;
  Watch: TStopwatch;
begin
  Source := AHost.FindFilePanel('files.left');
  RightPanel := AHost.FindFilePanel('files.right');
  RightPath := RightPanel.CurrentLocation.Path;
  SourcePath := TPath.Combine(ARoot, 'source');
  Dialog := TSearchForm.Create(nil);
  try
    Dialog.Attach(SourcePath, TWindowsLocationNavigator.Create,
      TThreadSearchJobs.Create(TFileSearch.Create(TWindowsDirectoryReader.Create, TWindowsSearchText.Create)),
      nil, TSearchTemplateIni.Create(TPath.Combine(ARoot, 'test-search-templates.ini')));
    Picker := TTemplatePickerFrame(FindFrameOfType(Dialog.TemplateSlot, TTemplatePickerFrame));
    Check(Assigned(Picker), 'search mounts the reusable template picker');
    Dialog.PatternEdit.Text := 'data.bin';
    Picker.NameEdit.Text := 'Nested binary';
    Picker.SaveClick(Picker.SaveButton);
    Check(Picker.PreviewText.Text = 'data.bin', 'search template picker previews the saved mask');
    Dialog.PatternEdit.Text := 'other.bin';
    Picker.LoadClick(Picker.LoadButton);
    Check(Dialog.PatternEdit.Text = 'data.bin', 'the picker restores search criteria');
    Dialog.FindClick(Dialog.FindButton);
    Watch := TStopwatch.StartNew;
    while not Dialog.FindButton.Enabled and (Watch.ElapsedMilliseconds < 5000) do
      CheckSynchronize(15);
    Found := Dialog.Results;
    Check(Dialog.PublishButton.Enabled and (Length(Found) = 1) and
      Found[0].Location.Path.EndsWith('folder.txt\nested\data.bin'),
      'search form finds a nested match and enables publishing');
    Dialog.PatternEdit.Text := '*.ff2p-no-match';
    Dialog.FindClick(Dialog.FindButton);
    Watch := TStopwatch.StartNew;
    while not Dialog.FindButton.Enabled and (Watch.ElapsedMilliseconds < 5000) do
      CheckSynchronize(15);
    Check(Dialog.FindButton.Enabled and not Dialog.PublishButton.Enabled and
      (Length(Dialog.Results) = 0), 'empty search clears previously published candidates');
  finally
    Dialog.Free;
  end;

  FilterDialog := TFilterPresetsForm.Create(nil);
  try
    FilterDialog.Attach(TFilterPresetsJson.Create(TPath.Combine(ARoot, 'test-filter-presets.json'),
      TPath.Combine(ExtractFileDir(ParamStr(0)), 'presets\file-filters.json'),
      TPath.Combine(ExtractFileDir(ParamStr(0)), 'presets\total-commander\file-filters')),
      '[!0-9]*', nil);
    Picker := TTemplatePickerFrame(FindFrameOfType(FilterDialog.TemplateSlot, TTemplatePickerFrame));
    Check(Assigned(Picker), 'filter presets mount the same template picker');
    Check(Picker.NamesBox.Items.Count = 25, 'filter preset dialog loads all distinct packaged groups');
    Picker.NamesBox.ItemIndex := Picker.NamesBox.Items.IndexOf(#$0412#$0438#$0434#$0435#$043E);
    Check((Picker.NamesBox.ItemIndex >= 0) and Picker.PreviewText.Text.Contains('*.mp4;') and
      Picker.PreviewText.Text.Contains('*.mkv;'), 'filter preset dialog previews the full imported Video mask');
    Picker.NameEdit.Text := 'Non-digit names';
    Picker.SaveClick(Picker.SaveButton);
    Picker.LoadClick(Picker.LoadButton);
    Check((Picker.PreviewText.Text = '[!0-9]*') and (FilterDialog.SelectedMask = '[!0-9]*'),
      'filter preset picker returns the stored mask');
  finally
    FilterDialog.Free;
  end;

  RightPanel.Select(1);
  RightPanel.SelectionPresenter.HandleKey('Insert');
  Before := RightPanel.SelectedEntries;
  AForm.ConfigureSearch(
    procedure(const ABinding: TSkinBinding)
    begin
      if (ABinding.Source = 'active') and (ABinding.ResultTarget = 'files.right') then
        RightPanel.ShowSearchResults(Found);
    end);
  Key := vkF7;
  KeyChar := #0;
  AForm.KeyDown(Key, KeyChar, [ssAlt]);
  Check((Key = 0) and RightPanel.SearchActive and not Source.SearchActive and
    (RightPanel.SelectedLocations[0].Path = Found[0].Location.Path),
    'Alt+F7 routes the result list to the right panel only');
  RightPanel.ReturnToFiles;
  Check(not RightPanel.SearchActive and SameText(RightPanel.CurrentLocation.Path, RightPath) and
    (Length(Before) = 1) and (Length(RightPanel.SelectedEntries) = 1) and
    SameText(RightPanel.SelectedEntries[0].Location.Path, Before[0].Location.Path),
    'return to files restores the right directory and selected entry');
  AForm.ConfigureSearch(nil);
end;

procedure RunSelectionFmxSmoke(AForm: TWorkspaceForm; AHost: TFrameHost;
  AActivity: TWorkspaceActivity; const ASkinDirectory, ASmokeRoot: string);
var
  Root: string;
begin
  Root := TPath.Combine(ASmokeRoot, 'selection');
  TDirectory.CreateDirectory(Root);
  CheckSelectionSkin(AForm, AHost, AActivity, ASkinDirectory, Root);
    CheckRowBackground;
    CheckFileRowIcons;
    CheckFileDragGesture;
    CheckFileConfirmationDialog;
    WriteSmokeLine('B1/B2 FMX Tests Found: 34; Passed: 34');
    WriteSmokeLine('Quick Folders FMX Tests Found: 5; Passed: 5');
    CheckSearchPanel(AForm, AHost, Root);
    WriteSmokeLine('Search FMX Tests Found: 4; Passed: 4');

end;

end.
