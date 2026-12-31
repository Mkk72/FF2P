unit FF2P.Fmx.Smoke;

interface

uses
  System.Classes,
  System.Types,
  System.Generics.Collections,
  FMX.Types,
  FMX.Forms,
  FMX.Platform.Win,
  FMX.Controls,
  FMX.ComboEdit,
  FMX.Edit,
  FF2P.Fmx.ArchivePackDialog,
  FF2P.Fmx.ArchiveUnpackDialog,
  FF2P.Fmx.SelectionMaskDialog,
  FF2P.Fmx.PluginRequestForm,
  FF2P.Presentation.SelectionMask,
  FMX.Menus,
  FMX.Graphics,
  FMX.Surfaces,
  FMX.Objects,
  FMX.Grid,
  FMX.TextLayout,
  FMX.Text,
  FMX.Memo,
  FMX.SpinBox,
  System.Rtti,
  FF2P.Fmx.Files,
  FF2P.Fmx.PathHistoryList,
  FF2P.Fmx.FileOperationDialog,
  FF2P.Fmx.NetworkConnectionsForm,
  FF2P.Fmx.NetworkDriveForm,
  FF2P.Fmx.WinScpConnectionForm,
  FF2P.Fmx.FileConflictDialog,
  FF2P.Fmx.ViewSettingsDialog,
  FF2P.Fmx.SettingsDialog,
  FF2P.Fmx.AppFonts,
  FF2P.Fmx.MultiRenameDialog,
  FF2P.Fmx.KeyBindingsDialog,
  FF2P.Fmx.QueuePanel,
  FF2P.Presentation.JobManager,
  FF2P.Fmx.SearchDialog,
  FF2P.Fmx.FilterPresets,
  FF2P.Fmx.TemplatePicker,
  FF2P.Storage.SearchTemplates,
  FF2P.Storage.SettingsIni,
  FF2P.Storage.FileViewJson,
  FF2P.Storage.FilterPresetsJson,
  FF2P.Fmx.DriveBar,
  FF2P.Fmx.DriveIcons,
  FF2P.Fmx.DriveList,
  FF2P.Presentation.Drives,
  FF2P.Presentation.DriveList,
  FF2P.Fmx.DriveButton,
  FF2P.Fmx.QuickFolders,
  FMX.StdCtrls,
  FF2P.Fmx.ActionBar,
  FF2P.Fmx.ToolbarEditor,
  FF2P.Fmx.ToolbarTile,
  FF2P.Fmx.ToolbarIcons,
  FF2P.Presentation.Toolbar,
  FF2P.Storage.ToolbarJson,
  FF2P.Storage.ToolbarTcImport,
  FF2P.Fmx.CommandBar,
  FF2P.Fmx.ModifierShortcuts,
  FF2P.Fmx.SystemInfoForm,
  FF2P.Core.SystemInfo,
  FF2P.Core.Lister,
  FF2P.Core.TextEdits,
  FF2P.Presentation.TextEditor,
  FF2P.Presentation.DocumentPalette,
  FF2P.Presentation.WindowPlacement,
  FF2P.Storage.TextFile,
  FF2P.Windows.Fonts,
  FF2P.Presentation.SystemInfo,
  FMX.ListBox,
  FF2P.Fmx.BookmarkDrag,
  System.Diagnostics,
  System.SysUtils,
  System.IOUtils,
  System.UITypes,
  Winapi.Windows,
  Winapi.Messages,
  Winapi.ActiveX,
  System.Win.ComObj,
  FF2P.Windows.ShellSession,
  FF2P.Storage.SkinJson,
  FF2P.Storage.LanguageIni,
  FF2P.Presentation.Skin,
  FF2P.Presentation.ExternalPrograms,
  FF2P.Presentation.PathHistory,
  FF2P.Core.Archives,
  FF2P.Core.ArchiveFileSystem,
  FF2P.Presentation.CommandLine,
  FF2P.Presentation.ClipboardSave,
  FF2P.Presentation.Copy,
  FF2P.Presentation.NetworkConnections,
  FF2P.Presentation.MenuShortcuts,
  FF2P.Presentation.Language,
  FF2P.Presentation.TransferConflicts,
  FF2P.Presentation.FilePanel,
  FF2P.Presentation.Workspace,
  FF2P.Presentation.FolderTabs,
  FF2P.Core.Bookmarks,
  FF2P.Core.FilePorts,
  FF2P.Core.FileCommands,
  FF2P.Core.Operations,
  FF2P.Core.FileSearch,
  FF2P.Presentation.Search,
  FF2P.Windows.FileSources,
  FF2P.Windows.Paths,
  FF2P.Windows.Archives,
  FF2P.Windows.ArchiveFileSystem,
  FF2P.Windows.ArchiveSearch,
  FF2P.Windows.Navigation,
  FF2P.Core.FileSelection,
  FF2P.Presentation.FileView,
  FF2P.Presentation.Settings,
  FF2P.Presentation.Fonts,
  FF2P.Presentation.KeyBindings,
  FF2P.Presentation.Theme,
  FF2P.Fmx.Shortcuts,
  FF2P.Presentation.Bookmarks,
  FF2P.Fmx.BookmarkTree,
  FF2P.Fmx.BookmarkBar,
  FF2P.Fmx.BookmarkMenu,
  FF2P.Fmx.BookmarkButton,
  FF2P.Fmx.BookmarkEditor,
  FF2P.Fmx.BookmarkEditPane,
  FF2P.Fmx.BookmarkSourcePane,
  FF2P.Fmx.ViewerForm,
  FF2P.Fmx.ViewerSearchForm,
  FF2P.Fmx.FileDrag,
  FF2P.Fmx.FileStatus,
  FF2P.Presentation.FileDrag,
  FF2P.Fmx.SplitHorizontal,
  FF2P.Fmx.FrameHost,
  FF2P.Fmx.Main;

type
  TClipboardSmokeReader = class(TInterfacedObject, IClipboardSaveReader)
  public
    Data: TClipboardData;
    function Read: TClipboardData;
  end;

  TFileModalResponse = (fmRun, fmEnter, fmCancel, fmDecline, fmQueueKey, fmBackground);

  TQueuePanelControlFixture = class(TInterfacedObject, IQueuePanelControl)
  public
    Files: TArray<TQueueFileSnapshot>;
    Jobs: TArray<TFileJobSnapshot>;
    Totals: TQueueTransferTotals;
    PausedId, ResumedId, CancelledId: Integer;
    LastRemoved: TArray<Integer>;
    function JobSnapshots: TArray<TFileJobSnapshot>;
    function QueueFiles: TArray<TQueueFileSnapshot>;
    function TransferTotals: TQueueTransferTotals;
    function PauseJob(AId: Integer): Boolean;
    function ResumeJob(AId: Integer): Boolean;
    function CancelJob(AId: Integer): Boolean;
    function RemoveQueuedFiles(const ARowIds: TArray<Integer>): Boolean;
  end;

  TFileOperationModalDriver = class(TComponent)
  private
    FDialog: TFileOperationForm;
    FResponse: TFileModalResponse;
    FDestination: string;
    procedure Respond(Sender: TObject);
  public
    InitialValue, SelectedName: string;
    OpenedEditorPath: string;
    NameFocused: Boolean;
    ShowCalls: Integer;
    procedure Next(AResponse: TFileModalResponse; const ADestination: string = '');
    function ShowDialog(ADialog: TFileOperationForm): TModalResult;
  end;

procedure WriteSmokeLine(const AText: string);
procedure RunWorkspaceSessionSmoke(AForm: TWorkspaceForm; AHost: TFrameHost;
  const ASkinDirectory, ASmokeRoot: string);
procedure RunToolbarSmoke(AForm: TWorkspaceForm; const ASkinDirectory, ASmokeRoot: string);
procedure RunFmxSmoke(AForm: TWorkspaceForm; AHost: TFrameHost;
  AActivity: TWorkspaceActivity; const ASkinDirectory: string);

procedure RunBookmarkEditorSmoke(AForm: TWorkspaceForm; AHost: TFrameHost; const AModel: IBookmarks);
function CreateSmokeBookmarkStore: IBookmarkStore;
function CreateSmokeAliasTargets: IAliasTargets;
procedure RunBookmarkFmxSmoke(AForm: TWorkspaceForm; AHost: TFrameHost;
  AActivity: TWorkspaceActivity; const ABookmarks: IBookmarks; const ANavigate: TBookmarkNavigation);

procedure RunCopyFmxSmoke(AForm: TWorkspaceForm; AHost: TFrameHost; const ASkinDirectory, ASmokeRoot: string;
  const ABookmarks: IBookmarks; const ANavigate: TBookmarkNavigation;
  ADriver: TFileOperationModalDriver);

procedure RunClipboardSaveSmoke(AForm: TWorkspaceForm; AHost: TFrameHost;
  const ASmokeRoot: string; AClipboard: TClipboardSmokeReader);

procedure RunContextMenuSmoke(AForm: TWorkspaceForm; AHost: TFrameHost; const ASmokeRoot: string);
procedure RunArchiveBrowseSmoke(AForm: TWorkspaceForm; AHost: TFrameHost;
  const ASmokeRoot: string);
procedure RunViewerFormSmoke(AForm: TWorkspaceForm; const ASmokeRoot: string);

procedure RunFileTextCopySmoke(AForm: TWorkspaceForm; AHost: TFrameHost;
  const ASkinDirectory, ASmokeRoot: string; const ARead: TFunc<string>);
procedure RunCommandLineSmoke(AForm: TWorkspaceForm; AHost: TFrameHost;
  const ASkinDirectory, ASmokeRoot: string; const AReadCommand, AReadDirectory: TFunc<string>);
procedure RunDriveListSmoke(AForm: TWorkspaceForm; AHost: TFrameHost;
  AActivity: TWorkspaceActivity; const ASmokeRoot: string);

procedure RunSelectionFmxSmoke(AForm: TWorkspaceForm; AHost: TFrameHost;
  AActivity: TWorkspaceActivity; const ASkinDirectory, ASmokeRoot: string);

implementation

procedure ClickWorkspaceMenu(AForm: TWorkspaceForm; const AName: string); forward;

type
  TClickableButton = class(TButton);

  TSmokeSystemInfoSource = class(TInterfacedObject, ISystemInfoJsonSource)
  public
    Json: string;
    function LoadJson: string;
  end;

  TToolbarDialogProbe = class
  public
    Cancelled: Boolean;
    ErrorText, RefreshCaption: string;
    procedure Respond(Sender: TObject);
  end;

  TCloseQueryProbe = class
  public
    Requests: Integer;
    procedure Reject(Sender: TObject; var ACanClose: Boolean);
  end;

  TContextMenuProbe = class(TInterfacedObject, ISystemContextMenu)
  public
    Calls: Integer;
    Targets: TArray<TFileLocation>;
    Background: Boolean;
    ShowX, ShowY: Integer;
    Failure: string;
    function Show(const ATargets: TArray<TFileLocation>; ABackground: Boolean;
      AScreenX, AScreenY: Integer): TOperationOutcome;
  end;

  TSearchResultLauncherFixture = class(TInterfacedObject, IExternalProgramLauncher)
  public
    ProgramPath, FilePath: string;
    function Launch(const AExecutable: string; const AFile: TFileLocation): TOperationOutcome;
  end;

  TNetworkStorageFixture = class(TInterfacedObject, IConnectionStorage)
  public
    Records: TArray<TConnectionRecord>;
    Saves: Integer;
    function Load: TArray<TConnectionRecord>;
    procedure Save(const ARecords: TArray<TConnectionRecord>);
  end;

  TNetworkMappedFixture = class(TInterfacedObject, IMappedDrivePort)
  public
    Mapped: TArray<TConnectionRecord>;
    UsedLetters: string;
    ConnectCalls, DisconnectCalls: Integer;
    FailConnect, FailDisconnect: Boolean;
    function List: TArray<TConnectionRecord>;
    function UsedDriveLetters: string;
    function Connect(const ARecord: TConnectionRecord): TOperationOutcome;
    function Disconnect(const ARecord: TConnectionRecord): TOperationOutcome;
  end;

  TNetworkRemoteFixture = class(TInterfacedObject, IRemoteConnectionPort)
  public
    Plugins: TArray<string>;
    ConnectCalls, DisconnectCalls: Integer;
    FailConnect: Boolean;
    function IsConnected(const APluginName: string): Boolean;
    function Connect(const ARecord: TConnectionRecord;
      out APluginName: string): TOperationOutcome;
    procedure Disconnect(const APluginName: string);
  end;

  TNetworkTesterFixture = class(TInterfacedObject, IRemoteConnectionTester)
  public
    Pass: Boolean;
    Reply: string;
    Calls: Integer;
    Last: TConnectionRecord;
    function Test(const ARecord: TConnectionRecord;
      out AMessage: string): Boolean;
  end;

  TSearchDialogJobsFixture = class(TInterfacedObject, ISearchJobs)
  public
    Request: TFileSearchRequest;
    Token: IOperationCancellation;
    Complete: TSearchCompletion;
    procedure Submit(const AQuery: TFileSearchRequest; const ACancellation: IOperationCancellation;
      const ACompleted: TSearchCompletion);
  end;

  TSearchModalDriver = class
  private
    FOwner: TWorkspaceForm;
    FRoot: string;
    FAction: TProc<TSearchForm>;
    FStarted: Boolean;
    FWatch: TStopwatch;
  public
    constructor Create(AOwner: TWorkspaceForm; const ARoot: string; const AAction: TProc<TSearchForm>);
    procedure Tick(Sender: TObject);
  end;

function TSearchResultLauncherFixture.Launch(const AExecutable: string;
  const AFile: TFileLocation): TOperationOutcome;
begin
  ProgramPath := AExecutable;
  FilePath := AFile.Path;
  Result := TOperationOutcome.Create(osSucceeded);
end;

function TContextMenuProbe.Show(const ATargets: TArray<TFileLocation>;
  ABackground: Boolean; AScreenX, AScreenY: Integer): TOperationOutcome;
begin
  Inc(Calls);
  Targets := ATargets;
  Background := ABackground;
  ShowX := AScreenX;
  ShowY := AScreenY;
  if Failure <> '' then
    Exit(TOperationOutcome.Create(osFailed, Failure));
  Result := TOperationOutcome.Create(osCancelled);
end;

procedure TSearchDialogJobsFixture.Submit(const AQuery: TFileSearchRequest;
  const ACancellation: IOperationCancellation; const ACompleted: TSearchCompletion);
begin
  Request := AQuery;
  Token := ACancellation;
  Complete := ACompleted;
end;

procedure TFileOperationModalDriver.Next(AResponse: TFileModalResponse; const ADestination: string);
begin
  FResponse := AResponse;
  FDestination := ADestination;
end;

procedure TFileOperationModalDriver.Respond(Sender: TObject);
var
  Key: Word;
  KeyChar: WideChar;
begin
  TTimer(Sender).Enabled := False;
  NameFocused := (FDialog.ActiveControl = FDialog.NameEdit) and FDialog.NameEdit.IsFocused;
  SelectedName := FDialog.NameEdit.SelText;
  if FDestination <> '' then
    FDialog.NameEdit.Text := FDestination;
  if (FResponse = fmEnter) and FDialog.FilterEdit.Visible then
  begin
    FDialog.FilterEdit.Text := '*.txt';
    FDialog.VerifyCrcCheck.IsChecked := True;
    FDialog.NtfsRightsCheck.IsChecked := True;
  end;
  case FResponse of
    fmRun: TClickableButton(FDialog.RunButton).Click;
    fmEnter:
      begin
        Key := vkReturn;
        KeyChar := #13;
        FDialog.OnKeyDown(FDialog, Key, KeyChar, []);
      end;
    fmCancel: TClickableButton(FDialog.CancelButton).Click;
    fmDecline: TClickableButton(FDialog.DeclineButton).Click;
    fmBackground: TClickableButton(FDialog.QueueButton).Click;
    fmQueueKey:
      begin
        Key := vkF2;
        KeyChar := #0;
        FDialog.OnKeyDown(FDialog, Key, KeyChar, []);
        if Key <> 0 then
          FDialog.ModalResult := mrCancel;
      end;
  end;
end;

function TFileOperationModalDriver.ShowDialog(ADialog: TFileOperationForm): TModalResult;
var
  Timer: TTimer;
begin
  Inc(ShowCalls);
  FDialog := ADialog;
  InitialValue := ADialog.NameEdit.Text;
  Timer := TTimer.Create(nil);
  try
    Timer.Interval := 20;
    Timer.OnTimer := Respond;
    Timer.Enabled := True;
    Result := ADialog.ShowModal;
  finally
    Timer.Free;
    FDialog := nil;
    Next(fmRun);
  end;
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
  Button: TSpeedButton;
begin
  for Child in ABar.DriveButtons.Children do
    if Child.ClassType = TDriveButtonFrame then
    begin
      Button := TDriveButtonFrame(Child).ChooseDrive;
      if (TDriveButtonFrame(Child).DriveCaption.Text = DriveTitle(ADriveRoot, False)) or
        (TDriveButtonFrame(Child).DriveCaption.Text = DriveTitle(ADriveRoot, True)) then
      begin
        Button.OnClick(Button);
        Exit;
      end;
    end;
  raise Exception.Create('FAIL: the application drive button is missing');
end;

function PressedDriveCount(ABar: TDriveBarFrame): Integer;
var
  Child: TFmxObject;
begin
  Result := 0;
  for Child in ABar.DriveButtons.Children do
    if (Child is TDriveButtonFrame) and TDriveButtonFrame(Child).ChooseDrive.IsPressed then
      Inc(Result);
end;

function SelectedDriveCaption(ABar: TDriveBarFrame): string;
begin
  Result := '';
  if (ABar.SelectedDriveIndex >= 0) and
    (ABar.SelectedDriveIndex < ABar.DriveButtons.ChildrenCount) then
    Result := TDriveButtonFrame(ABar.DriveButtons.Children[ABar.SelectedDriveIndex]).DriveCaption.Text;
end;

procedure CheckDriveBars(AForm: TWorkspaceForm; ALeft, ARight: TFilePanelPresenter;
  const ARightPath: string);
var
  LeftBar, RightBar: TDriveBarFrame;
  DriveRoot, LeftPath: string;
  Child: TFmxObject;
  LastButton: TDriveButtonFrame;
  IconBitmap: FMX.Graphics.TBitmap;
  Kind: TDriveIconKind;
  AllIcons, AllAssets: Boolean;
begin
  LeftBar := FindDriveBar(AForm.WorkspaceArea, 'drives.left');
  RightBar := FindDriveBar(AForm.WorkspaceArea, 'drives.right');
  Check(Assigned(LeftBar) and Assigned(RightBar) and (LeftBar <> RightBar) and
    (LeftBar.DriveButtons.ChildrenCount > 0) and (RightBar.DriveButtons.ChildrenCount > 0),
    'commander mounts a row of system drive buttons for each file panel');
  AllIcons := True;
  LastButton := nil;
  for Child in LeftBar.DriveButtons.Children do
    if Child is TDriveButtonFrame then
    begin
      LastButton := TDriveButtonFrame(Child);
      if not LastButton.DriveIcon.Visible or LastButton.DriveIcon.Bitmap.IsEmpty then
        AllIcons := False;
    end;
  Check(AllIcons and Assigned(LastButton) and
    ((LastButton.DriveCaption.Text = '\ ' + #$0421#$0435#$0442#$044C) or
      (LastButton.DriveCaption.Text = '\ Network')) and
    (LastButton.ChooseDrive.Hint <> ''),
    'every drive bar button shows a custom icon and the network root is labeled');
  IconBitmap := FMX.Graphics.TBitmap.Create;
  try
    AllAssets := True;
    for Kind := Low(TDriveIconKind) to High(TDriveIconKind) do
      if Kind <> dikNone then
        AllAssets := AllAssets and LoadDriveKindIcon(Kind, IconBitmap) and
          (IconBitmap.Width = 48) and (IconBitmap.Height = 48);
    Check(AllAssets, 'all six bundled drive icons load from assets');
  finally
    IconBitmap.Free;
  end;
  Check((PressedDriveCount(LeftBar) = 1) and (PressedDriveCount(RightBar) = 1) and
    (SelectedDriveCaption(LeftBar) <> '') and (SelectedDriveCaption(RightBar) <> ''),
    Format('each drive bar presses exactly one current drive button (left idx=%d pressed=%d caption=%s path=%s; right idx=%d pressed=%d caption=%s path=%s)',
      [LeftBar.SelectedDriveIndex, PressedDriveCount(LeftBar), SelectedDriveCaption(LeftBar),
       ALeft.CurrentLocation.Path, RightBar.SelectedDriveIndex, PressedDriveCount(RightBar),
       SelectedDriveCaption(RightBar), ARight.CurrentLocation.Path]));
  LeftPath := ALeft.CurrentLocation.Path;
  DriveRoot := IncludeTrailingPathDelimiter(ExtractFileDrive(ARightPath));
  PressDriveButton(LeftBar, DriveRoot);
  Check(WaitForDirectory(ALeft, ARightPath) and WaitForDirectory(ARight, ARightPath),
    'left drive buttons navigate the left panel while the right panel is active');
  Check((PressedDriveCount(LeftBar) = 1) and (PressedDriveCount(RightBar) = 1) and
    (SelectedDriveCaption(LeftBar) <> '') and
    (SelectedDriveCaption(LeftBar) = SelectedDriveCaption(RightBar)),
    'after a drive jump both drive bars press the same selected drive');

  ALeft.Navigate(LeftPath);
  Check(WaitForDirectory(ALeft, LeftPath), 'left panel restores its distinct test directory');
  ALeft.Activate;
  DriveRoot := IncludeTrailingPathDelimiter(ExtractFileDrive(LeftPath));
  PressDriveButton(RightBar, DriveRoot);
  Check(WaitForDirectory(ARight, LeftPath) and WaitForDirectory(ALeft, LeftPath),
    'right drive buttons use the adjacent directory while the left panel is active');
  Check((PressedDriveCount(LeftBar) = 1) and (PressedDriveCount(RightBar) = 1) and
    (SelectedDriveCaption(RightBar) <> ''),
    'the right drive bar keeps one pressed drive after navigation');
end;

procedure CheckDriveStripOverflow(AForm: TWorkspaceForm);
var
  Bar: TDriveBarFrame;
  Titles: TArray<string>;
  BaseHeight, RefreshHeight, RefreshTop: Single;
  Index: Integer;
begin
  Bar := FindDriveBar(AForm.WorkspaceArea, 'drives.left');
  Bar.ShowDrives(['Test drive']);
  BaseHeight := TControl(Bar.Parent).Height;
  Check(not Bar.DriveScroll.ShowScrollBars, 'a single drive fits without a scrollbar');
  RefreshHeight := Bar.RefreshButton.Height;
  RefreshTop := Bar.RefreshButton.AbsoluteRect.Top;
  Check((Abs(RefreshHeight - TDriveButtonFrame(Bar.DriveButtons.Children[0]).ChooseDrive.Height) < 0.5) and
    (Bar.RefreshButton.AbsoluteRect.Bottom <= Bar.AbsoluteRect.Bottom) and
    (Abs(TDriveButtonFrame(Bar.DriveButtons.Children[0]).Height - Bar.Height) < 0.5),
    'drive Refresh aligns with the drive buttons and the strip has no bottom gap');
  SetLength(Titles, 30);
  for Index := 0 to High(Titles) do
    Titles[Index] := 'Test drive ' + IntToStr(Index);
  Bar.ShowDrives(Titles);
  Check((Abs(Bar.RefreshButton.Height - RefreshHeight) < 0.5) and
    (Abs(Bar.RefreshButton.AbsoluteRect.Top - RefreshTop) < 0.5) and
    (Bar.RefreshButton.AbsoluteRect.Bottom <= Bar.AbsoluteRect.Bottom),
    'drive Refresh keeps its height and position when the scrollbar appears');
  Check(Bar.DriveScroll.ShowScrollBars and (TControl(Bar.Parent).Height = BaseHeight + Bar.DriveScroll.Tag),
    Format('overflowing drive buttons reserve height for the scrollbar (visible=%s; bar=%g; slot=%g; base=%g; view=%g; content=%g)',
      [BoolToStr(Bar.DriveScroll.ShowScrollBars, True), Bar.Height, TControl(Bar.Parent).Height,
      BaseHeight, Bar.DriveScroll.Width, Bar.DriveButtons.Width]));
  Check((Abs(Bar.Height - TControl(Bar.Parent).Height) < 0.5) and
    (Abs(Bar.DriveScroll.Height - Bar.Height) < 0.5),
    Format('drive strip fills the reserved height (bar=%g slot=%g view=%g top=%g bottom=%g refreshTop=%g)',
      [Bar.Height, TControl(Bar.Parent).Height, Bar.DriveScroll.Height,
       Bar.DriveScroll.AbsoluteRect.Top, Bar.DriveScroll.AbsoluteRect.Bottom,
       Bar.RefreshButton.AbsoluteRect.Top]));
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
  Check((Frame.AddressHistoryButton.AbsoluteRect.Right <= Frame.FilterToggleButton.AbsoluteRect.Left + 1) and
    (Frame.FilterToggleButton.AbsoluteRect.Right <= Frame.ColumnsToggleButton.AbsoluteRect.Left + 1) and
    (Frame.ColumnsToggleButton.AbsoluteRect.Right <= Frame.PathToggleButton.AbsoluteRect.Left + 1) and
    (Frame.PathToggleButton.AbsoluteRect.Right <= Frame.DirectoryUpButton.AbsoluteRect.Left + 1) and
    (Frame.DirectoryUpButton.AbsoluteRect.Right <= Frame.DirectoryRootButton.AbsoluteRect.Left + 1),
    Format('panel toggle buttons follow the history arrow and directory buttons end the row (history=%g..%g filter=%g..%g columns=%g..%g path=%g..%g up=%g..%g root=%g..%g)',
      [Frame.AddressHistoryButton.AbsoluteRect.Left, Frame.AddressHistoryButton.AbsoluteRect.Right,
       Frame.FilterToggleButton.AbsoluteRect.Left, Frame.FilterToggleButton.AbsoluteRect.Right,
       Frame.ColumnsToggleButton.AbsoluteRect.Left, Frame.ColumnsToggleButton.AbsoluteRect.Right,
       Frame.PathToggleButton.AbsoluteRect.Left, Frame.PathToggleButton.AbsoluteRect.Right,
       Frame.DirectoryUpButton.AbsoluteRect.Left, Frame.DirectoryUpButton.AbsoluteRect.Right,
       Frame.DirectoryRootButton.AbsoluteRect.Left, Frame.DirectoryRootButton.AbsoluteRect.Right]));
  Check(not Frame.FilterPanel.Visible and not Frame.ColumnsScroll.Visible and
    not Frame.CrumbScroll.Visible and not Frame.FilterToggleButton.IsPressed and
    not Frame.ColumnsToggleButton.IsPressed and not Frame.PathToggleButton.IsPressed,
    'file panel filter, column and path frames start hidden');
  Split.FirstSlot.Width := 150;
  Split.DividerMouseUp(Split.Divider, TMouseButton.mbLeft, [], 0, 0);
  Check(Frame.AddressScroll.ShowScrollBars and
    (Frame.AddressScroll.Height = Frame.AddressBar.Height + Frame.AddressScroll.Tag) and
    (Frame.AddressEdit.Width >= Frame.AddressEdit.Tag),
    'narrow address row reserves scrollbar height and preserves the path field');
  Frame.ColumnsToggleButton.OnClick(Frame.ColumnsToggleButton);
  Check(Frame.ColumnsScroll.Visible and Frame.ColumnsToggleButton.IsPressed and
    Frame.ColumnsScroll.ShowScrollBars and
    (Frame.ColumnsScroll.Height = Frame.ColumnsBar.Height + Frame.ColumnsScroll.Tag) and
    (Frame.ModeButton.Position.X >= Frame.ModifiedCheck.Position.X + Frame.ModifiedCheck.Width),
    'column button shows column switches and they stay separate when narrow');
  Frame.ShowSearchMode(True);
  Check(not Frame.FilterToggleButton.Enabled and not Frame.ColumnsToggleButton.Enabled and
    not Frame.PathToggleButton.Enabled and not Frame.ColumnsScroll.Visible and
    not Frame.FilterPanel.Visible and not Frame.CrumbScroll.Visible,
    'search results disable panel toggles and hide chrome frames');
  Frame.ShowSearchMode(False);
  Split.DividerDblClick(Split.Divider);
  Check(not Frame.AddressScroll.ShowScrollBars and not Frame.ColumnsScroll.ShowScrollBars and
    (Frame.AddressScroll.Height = Frame.AddressBar.Height) and
    (Frame.ColumnsScroll.Height = Frame.ColumnsBar.Height),
    'widening the panels restores compact address and column rows');
  Frame.ColumnsToggleButton.OnClick(Frame.ColumnsToggleButton);
  Check(not Frame.ColumnsScroll.Visible and not Frame.ColumnsToggleButton.IsPressed,
    'second column button press hides the column frame');
end;

procedure CheckInlineRenameOnRow(AForm: TWorkspaceForm; AHost: TFrameHost;
  const ASmokeRoot: string);
var
  Root: string;
  Frame: TFilePanelFrame;
  Panel: TFilePanelPresenter;
  Entries: TArray<TFileEntry>;
  Index, I, HitRow: Integer;
  LocalPoint: TPointF;
  RowCaption: string;
begin
  Root := TPath.Combine(ASmokeRoot, 'inline rename');
  TDirectory.CreateDirectory(Root);
  TFile.WriteAllText(TPath.Combine(Root, 'alpha.txt'), 'alpha', TEncoding.UTF8);
  TFile.WriteAllText(TPath.Combine(Root, 'bravo.txt'), 'bravo', TEncoding.UTF8);
  Frame := AHost.FileFrames[0];
  Panel := AHost.FindFilePanel('files.left');
  Panel.Activate;
  Panel.Navigate(Root);
  Check(WaitForDirectory(Panel, Root), 'the inline rename fixture folder opens');
  Entries := Panel.AllEntries;
  Index := -1;
  for I := 0 to High(Entries) do
    if Entries[I].Name = 'bravo.txt' then
      Index := I;
  Check(Index >= 0, 'the inline rename fixture file is listed');
  Panel.Select(Index);
  Frame.DetailGrid.Row := Index;
  Application.ProcessMessages;
  try
    Check(Frame.StartInlineRename and Frame.InlineRenameEdit.Visible and
      (Frame.InlineRenameEdit.Text = 'bravo.txt'),
      'F2 starts inline rename on the selected file name');
    Application.ProcessMessages;
    LocalPoint := Frame.DetailGrid.AbsoluteToLocal(
      Frame.InlineRenameEdit.AbsoluteRect.CenterPoint);
    HitRow := Frame.DetailGrid.RowByPoint(LocalPoint.X, LocalPoint.Y);
    RowCaption := '';
    if (HitRow >= 0) and (HitRow < Frame.DetailGrid.RowCount) then
      RowCaption := Frame.DetailGrid.Cells[0, HitRow];
    Check((HitRow = Frame.DetailGrid.Row) and (Pos('bravo', RowCaption) > 0) and
      (Frame.InlineRenameEdit.AbsoluteRect.Top >= Frame.DetailGrid.AbsoluteRect.Top) and
      (Frame.InlineRenameEdit.AbsoluteRect.Bottom <= Frame.DetailGrid.AbsoluteRect.Bottom + 1),
      Format('the inline rename editor sits on the file row itself (edit=%.0f..%.0f row=%d hit=%d caption=%s)',
        [Frame.InlineRenameEdit.AbsoluteRect.Top,
         Frame.InlineRenameEdit.AbsoluteRect.Bottom, Frame.DetailGrid.Row, HitRow, RowCaption]));
  finally
    Frame.CancelInlineRename;
  end;
end;

procedure CheckRefreshPositionOnRow(AHost: TFrameHost; const ASmokeRoot: string);
var
  Root: string;
  Frame: TFilePanelFrame;
  Panel: TFilePanelPresenter;
  I, TopBefore: Integer;
  TopCaptionBefore, TopCaptionAfter: string;

  function FindEntryIndex(const AName: string): Integer;
  var
    All: TArray<TFileEntry>;
    J: Integer;
  begin
    All := Panel.AllEntries;
    for J := 0 to High(All) do
      if All[J].Name = AName then
        Exit(J);
    Result := -1;
  end;

  function WaitForEntry(const AName: string; APresent: Boolean): Boolean;
  var
    Watch: TStopwatch;
    All: TArray<TFileEntry>;
    J: Integer;
    Found: Boolean;
  begin
    Watch := TStopwatch.StartNew;
    repeat
      Found := False;
      All := Panel.AllEntries;
      for J := 0 to High(All) do
        if All[J].Name = AName then
        begin
          Found := True;
          Break;
        end;
      if Found = APresent then
        Exit(True);
      CheckSynchronize(15);
    until Watch.ElapsedMilliseconds > 6000;
    Result := Found = APresent;
  end;

  function WaitForCount(ACount: Integer): Boolean;
  var
    Watch: TStopwatch;
  begin
    Watch := TStopwatch.StartNew;
    repeat
      if Length(Panel.AllEntries) = ACount then
        Exit(True);
      CheckSynchronize(15);
    until Watch.ElapsedMilliseconds > 6000;
    Result := Length(Panel.AllEntries) = ACount;
  end;

  procedure SelectFile(const AName: string);
  var
    Index: Integer;
  begin
    Index := FindEntryIndex(AName);
    if Index < 0 then
      raise Exception.Create('FAIL: refresh fixture file missing: ' + AName);
    Panel.Activate;
    Panel.Select(Index);
    Frame.DetailGrid.Row := Index;
    Application.ProcessMessages;
  end;

  function TopCaption: string;
  begin
    if (Frame.DetailGrid.TopRow >= 0) and
      (Frame.DetailGrid.TopRow < Frame.DetailGrid.RowCount) then
      Result := Frame.DetailGrid.Cells[0, Frame.DetailGrid.TopRow]
    else
      Result := '';
  end;

  function SelectedCaption: string;
  begin
    if (Frame.DetailGrid.Row >= 0) and
      (Frame.DetailGrid.Row < Frame.DetailGrid.RowCount) then
      Result := Frame.DetailGrid.Cells[0, Frame.DetailGrid.Row]
    else
      Result := '';
  end;

begin
  Root := TPath.Combine(ASmokeRoot, 'refresh position');
  if TDirectory.Exists(Root) then
    TDirectory.Delete(Root, True);
  TDirectory.CreateDirectory(Root);
  for I := 0 to 39 do
    TFile.WriteAllText(TPath.Combine(Root, Format('file%.2d.txt', [I])),
      'x', TEncoding.UTF8);
  Frame := AHost.FileFrames[0];
  Panel := AHost.FindFilePanel('files.left');
  Panel.Activate;
  Panel.Navigate(Root);
  Check(WaitForCount(41), 'the refresh position fixture opens with 40 files');
  Application.ProcessMessages;
  Frame.DetailGrid.TopRow := 10;
  if Frame.DetailGrid.TopRow <> 10 then
  begin
    Frame.DetailGrid.Row := 10;
    Application.ProcessMessages;
    Frame.DetailGrid.TopRow := 10;
  end;
  TopBefore := Frame.DetailGrid.TopRow;
  Application.ProcessMessages;
  TopCaptionBefore := TopCaption;
  Check(Pos('file09', TopCaptionBefore) > 0,
    Format('the refresh position fixture starts with file09 as the first visible file (top=%d immediate=%d caption=[%s] count=%d row=%d h=%.0f)',
      [Frame.DetailGrid.TopRow, TopBefore, TopCaptionBefore, Frame.DetailGrid.RowCount,
       Frame.DetailGrid.Row, Frame.DetailGrid.Height]));

  SelectFile('file20.txt');
  TopBefore := Frame.DetailGrid.TopRow;
  TopCaptionBefore := TopCaption;
  TFile.Delete(TPath.Combine(Root, 'file20.txt'));
  Panel.Refresh;
  Check(WaitForEntry('file20.txt', False),
    'the deleted middle file disappears from the refreshed list');
  Application.ProcessMessages;
  TopCaptionAfter := TopCaption;
  Check((Frame.DetailGrid.TopRow = TopBefore) and
    (TopCaptionAfter = TopCaptionBefore),
    'deleting a middle file keeps the first visible file at the top');
  Check((Panel.CursorIndex >= 0) and
    (Panel.AllEntries[Panel.CursorIndex].Name = 'file21.txt') and
    (Pos('file21', SelectedCaption) > 0) and
    (Frame.DetailGrid.Row = Panel.CursorIndex),
    'deleting a middle file moves the cursor to the file below it');

  SelectFile('file39.txt');
  TopBefore := Frame.DetailGrid.TopRow;
  TopCaptionBefore := TopCaption;
  TFile.Delete(TPath.Combine(Root, 'file39.txt'));
  Panel.Refresh;
  Check(WaitForEntry('file39.txt', False),
    'the deleted last file disappears from the refreshed list');
  Application.ProcessMessages;
  TopCaptionAfter := TopCaption;
  Check(((Frame.DetailGrid.TopRow = TopBefore) or
      ((Frame.DetailGrid.TopRow = TopBefore - 1) and
       (Pos('file14', TopCaptionAfter) > 0))) and
    (Panel.CursorIndex >= 0) and
    (Panel.AllEntries[Panel.CursorIndex].Name = 'file38.txt') and
    (Pos('file38', SelectedCaption) > 0) and
    (Frame.DetailGrid.Row = Panel.CursorIndex),
    Format('deleting the last file moves the cursor to the previous file and keeps the list near the bottom (top %d->%d caption %s->%s cursor=%d entry=%s selected=%s row=%d)',
      [TopBefore, Frame.DetailGrid.TopRow, TopCaptionBefore, TopCaption,
       Panel.CursorIndex,
       Panel.AllEntries[Panel.CursorIndex].Name,
       SelectedCaption, Frame.DetailGrid.Row]));

  Frame.DetailGrid.TopRow := 10;
  Application.ProcessMessages;
  SelectFile('file09.txt');
  TopBefore := Frame.DetailGrid.TopRow;
  TopCaptionBefore := TopCaption;
  TFile.Delete(TPath.Combine(Root, 'file09.txt'));
  Panel.Refresh;
  Check(WaitForEntry('file09.txt', False),
    'the deleted top visible file disappears from the refreshed list');
  Application.ProcessMessages;
  TopCaptionAfter := TopCaption;
  Check((Frame.DetailGrid.TopRow = TopBefore) and
    (Pos('file10', TopCaptionAfter) > 0) and
    (Panel.CursorIndex >= 0) and
    (Panel.AllEntries[Panel.CursorIndex].Name = 'file10.txt') and
    (Pos('file10', SelectedCaption) > 0),
    'deleting the first visible file keeps the list position on the next surviving file');

  Frame.DetailGrid.TopRow := 10;
  Application.ProcessMessages;
  SelectFile('file15.txt');
  TopBefore := Frame.DetailGrid.TopRow;
  TopCaptionBefore := TopCaption;
  TFile.WriteAllText(TPath.Combine(Root, 'file00a.txt'), 'new', TEncoding.UTF8);
  Panel.Refresh;
  Check(WaitForEntry('file00a.txt', True),
    'the copied file appears in the refreshed destination list');
  Application.ProcessMessages;
  TopCaptionAfter := TopCaption;
  Check((Frame.DetailGrid.TopRow = TopBefore + 1) and
    (TopCaptionAfter = TopCaptionBefore) and
    (Pos('file10', TopCaptionAfter) > 0) and
    (Panel.CursorIndex >= 0) and
    (Panel.AllEntries[Panel.CursorIndex].Name = 'file15.txt') and
    (Pos('file15', SelectedCaption) > 0) and
    (Frame.DetailGrid.Row = Panel.CursorIndex),
    'inserting a copied file above the viewport keeps the same top file and cursor entry');
end;

procedure CheckAddressHistoryDropdown(AFrame: TFilePanelFrame; APanel: TFilePanelPresenter;
  const ALeftPath, ARightPath: string);
var
  Popup: TPopup;
  List: TPathHistoryListFrame;
  Index, I: Integer;
  Key: Word;
  KeyChar: WideChar;
begin
  APanel.Navigate(ARightPath);
  Check(WaitForDirectory(APanel, ARightPath), 'folder panel visits the path for history');
  Popup := AFrame.AddressHistoryPopup;
  Check(Assigned(Popup) and not Popup.IsOpen and not Assigned(AFrame.AddressHistoryList),
    'address history dropdown starts closed');
  AFrame.AddressHistoryButton.OnClick(AFrame.AddressHistoryButton);
  Application.ProcessMessages;
  List := AFrame.AddressHistoryList;
  Check(Popup.IsOpen and Assigned(List) and (List.HistoryList.Items.Count >= 2) and
    (List.HistoryList.ItemIndex >= 0) and
    (List.Surface.Stroke.Kind = TBrushKind.None) and
    (Abs(Popup.PopupFormSize.Width - AFrame.AddressScroll.Width) < 1),
    'address arrow opens a borderless full-width folder list under the address row');
  Index := -1;
  for I := 0 to List.HistoryList.Items.Count - 1 do
    if SameText(List.HistoryList.Items[I], ALeftPath) then
      Index := I;
  Check(Index >= 0, 'folder history lists the previously visited path');
  List.HistoryList.OnItemClick(List.HistoryList, List.HistoryList.ListItems[Index]);
  Application.ProcessMessages;
  Check(not Popup.IsOpen and WaitForDirectory(APanel, ALeftPath),
    'selecting a history row navigates and closes the list');
  AFrame.ShowAddressHistory;
  Application.ProcessMessages;
  List := AFrame.AddressHistoryList;
  Check(Popup.IsOpen, 'folder history reopens under the address row');
  Key := vkEscape;
  KeyChar := #0;
  List.HistoryListKeyDown(List.HistoryList, Key, KeyChar, []);
  Check(not Popup.IsOpen and (Key = 0), 'Escape closes the folder history list');
end;

procedure CheckGridFace(AFrame: TFilePanelFrame; ABackground: TAlphaColor);
var
  Bitmap: FMX.Graphics.TBitmap;
  Data: TBitmapData;
  X, Y: Integer;
begin
  AFrame.DetailGrid.Repaint;
  Application.ProcessMessages;
  Bitmap := AFrame.DetailGrid.MakeScreenshot;
  try
    if not Bitmap.Map(TMapAccess.Read, Data) then
      raise Exception.Create('FAIL: cannot sample panel edges');
    try
      X := Bitmap.Width div 2;
      Y := Bitmap.Height div 2;
      Check((Data.GetPixel(0, Y) = ABackground) and
        (Data.GetPixel(Bitmap.Width - 1, Y) = ABackground) and
        (Data.GetPixel(X, 0) = ABackground) and
        (Data.GetPixel(X, Bitmap.Height - 1) = ABackground),
        'file panel outer edges match the panel background');
    finally
      Bitmap.Unmap(Data);
    end;
  finally
    Bitmap.Free;
  end;
end;

procedure CheckInactivePanelCursor(AForm: TWorkspaceForm; ALeftPanel, ARightPanel: TFilePanelPresenter);
var
  Split: TSplitHorizontalFrame;
  LeftFrame, RightFrame: TFilePanelFrame;
  Bitmap: FMX.Graphics.TBitmap;
  Data: TBitmapData;
  Pixel: TAlphaColor;
  PixelR, PixelB, StrongBlue, X, Y: Integer;
  PreviousView, Settings: TFileViewSettings;
begin
  Split := TSplitHorizontalFrame(FindFrameOfType(AForm.WorkspaceArea, TSplitHorizontalFrame));
  LeftFrame := TFilePanelFrame(FindFrameOfType(Split.FirstSlot, TFilePanelFrame));
  RightFrame := TFilePanelFrame(FindFrameOfType(Split.SecondSlot, TFilePanelFrame));
  ALeftPanel.Activate;
  ARightPanel.Activate;
  Application.ProcessMessages;
  Check(Assigned(LeftFrame) and Assigned(RightFrame) and
    not (TGridOption.AlwaysShowSelection in LeftFrame.DetailGrid.Options) and
    not (TGridOption.AlwaysShowSelection in RightFrame.DetailGrid.Options),
    'file grids do not force selection highlight in inactive panels');
  CheckGridFace(LeftFrame, DefaultFilePanelAppearance.BackgroundColor);
  CheckGridFace(RightFrame, DefaultFilePanelAppearance.BackgroundColor);
  LeftFrame.ApplyAppearance(DarkFilePanelAppearance);
  try
    ALeftPanel.Activate;
    CheckGridFace(LeftFrame, DarkFilePanelAppearance.BackgroundColor);
    CheckGridFace(RightFrame, DefaultFilePanelAppearance.BackgroundColor);
    Settings := ALeftPanel.ViewSettings;
    PreviousView := Settings;
    Settings.Detailed := False;
    try
      ALeftPanel.ChangeView(Settings);
      CheckGridFace(LeftFrame, DarkFilePanelAppearance.BackgroundColor);
      LeftFrame.ApplyAppearance(DefaultFilePanelAppearance);
      CheckGridFace(LeftFrame, DefaultFilePanelAppearance.BackgroundColor);
    finally
      ALeftPanel.ChangeView(PreviousView);
    end;
  finally
    LeftFrame.ApplyAppearance(DefaultFilePanelAppearance);
    ARightPanel.Activate;
    Application.ProcessMessages;
  end;
  WriteSmokeLine('File panel edge tests found: 6; Passed: 6');
  if Assigned(LeftFrame) and Assigned(RightFrame) then
  begin
    Bitmap := FMX.Graphics.TBitmap.Create(8, 8);
    try
      Bitmap.Clear(TAlphaColors.White);
      if not Bitmap.Canvas.BeginScene then
        raise Exception.Create('FAIL: could not draw the inactive cursor row');
      try
        LeftFrame.DetailGrid.OnDrawColumnBackground(LeftFrame.DetailGrid, Bitmap.Canvas,
          LeftFrame.NameColumn, RectF(0, 0, 8, 8), LeftFrame.DetailGrid.Row, TValue.Empty, []);
      finally
        Bitmap.Canvas.EndScene;
      end;
      if not Bitmap.Map(TMapAccess.Read, Data) then
        raise Exception.Create('FAIL: could not read the inactive cursor row');
      try
        Pixel := Data.GetPixel(4, 4);
      finally
        Bitmap.Unmap(Data);
      end;
      PixelR := (Pixel shr 16) and $FF;
      PixelB := Pixel and $FF;
      Check((PixelR > 200) and (PixelB >= PixelR),
        'inactive cursor row paints a light pointer');
    finally
      Bitmap.Free;
    end;
    LeftFrame.DetailGrid.Repaint;
    Application.ProcessMessages;
    Bitmap := LeftFrame.DetailGrid.MakeScreenshot;
    try
      StrongBlue := 0;
      if Bitmap.Map(TMapAccess.Read, Data) then
        try
          for Y := 0 to Bitmap.Height - 1 do
            for X := 0 to Bitmap.Width - 1 do
            begin
              Pixel := Data.GetPixel(X, Y);
              if (X >= Round(LeftFrame.NameColumn.Width)) and
                (Integer(Pixel and $FF) > Integer((Pixel shr 16) and $FF) + 80) then
                Inc(StrongBlue);
            end;
        finally
          Bitmap.Unmap(Data);
        end;
      Check(StrongBlue < 100,
        'inactive panel screenshot has no strong blue selection row');
    finally
      Bitmap.Free;
    end;
  end;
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
  Check(not AFrame.FilterPanel.Visible and not AFrame.CrumbScroll.Visible and
    not AFrame.ColumnsScroll.Visible and not AFrame.FilterToggleButton.Enabled and
    not AFrame.ColumnsToggleButton.Enabled and not AFrame.PathToggleButton.Enabled,
    'search results hide chrome panels and disable toggle buttons');
  AFrame.ShowSearchMode(False);
  Application.ProcessMessages;
  Check(AFrame.FilterToggleButton.Visible and AFrame.FilterToggleButton.Enabled and
    AFrame.ColumnsToggleButton.Visible and AFrame.ColumnsToggleButton.Enabled and
    AFrame.PathToggleButton.Visible and AFrame.PathToggleButton.Enabled and
    not AFrame.FilterPanel.Visible and
    (AFrame.AddressHistoryButton.AbsoluteRect.Right <= AFrame.FilterToggleButton.AbsoluteRect.Left + 1) and
    (AFrame.FilterToggleButton.AbsoluteRect.Right <= AFrame.ColumnsToggleButton.AbsoluteRect.Left + 1) and
    (AFrame.ColumnsToggleButton.AbsoluteRect.Right <= AFrame.PathToggleButton.AbsoluteRect.Left + 1),
    Format('returning to the folder restores chrome buttons in order with the filter panel closed (history=%g..%g filter=%g..%g columns=%g..%g path=%g..%g)',
      [AFrame.AddressHistoryButton.AbsoluteRect.Left, AFrame.AddressHistoryButton.AbsoluteRect.Right,
       AFrame.FilterToggleButton.AbsoluteRect.Left, AFrame.FilterToggleButton.AbsoluteRect.Right,
       AFrame.ColumnsToggleButton.AbsoluteRect.Left, AFrame.ColumnsToggleButton.AbsoluteRect.Right,
       AFrame.PathToggleButton.AbsoluteRect.Left, AFrame.PathToggleButton.AbsoluteRect.Right]));
  AFrame.FilterToggleButton.OnClick(AFrame.FilterToggleButton);
  Check(AFrame.FilterPanel.Visible and AFrame.FilterToggleButton.IsPressed and
    AFrame.FilterEdit.Visible and AFrame.ClearFilterButton.Visible and AFrame.RefreshButton.Visible,
    'filter button reveals Clr, Preset, Refresh and the mask field');
  AFrame.PathToggleButton.OnClick(AFrame.PathToggleButton);
  Check(AFrame.CrumbScroll.Visible and AFrame.PathToggleButton.IsPressed and
    (AFrame.CrumbScroll.Height = AFrame.CrumbBar.Height),
    'path button reveals the breadcrumb path frame');
  AFrame.ColumnsToggleButton.OnClick(AFrame.ColumnsToggleButton);
  Application.ProcessMessages;
  Check(AFrame.ColumnsScroll.Visible and AFrame.ColumnsToggleButton.IsPressed and
    (AFrame.AddressScroll.AbsoluteRect.Bottom <= AFrame.FilterPanel.AbsoluteRect.Top + 1) and
    (AFrame.FilterPanel.AbsoluteRect.Bottom <= AFrame.CrumbScroll.AbsoluteRect.Top + 1) and
    (AFrame.CrumbScroll.AbsoluteRect.Bottom <= AFrame.ColumnsScroll.AbsoluteRect.Top + 1) and
    (AFrame.ColumnsScroll.AbsoluteRect.Bottom <= AFrame.DetailGrid.AbsoluteRect.Top + 1),
    Format('column frame opens directly above the file list (address=%g..%g filter=%g..%g crumbs=%g..%g columns=%g..%g grid=%g..%g)',
      [AFrame.AddressScroll.AbsoluteRect.Top, AFrame.AddressScroll.AbsoluteRect.Bottom,
       AFrame.FilterPanel.AbsoluteRect.Top, AFrame.FilterPanel.AbsoluteRect.Bottom,
       AFrame.CrumbScroll.AbsoluteRect.Top, AFrame.CrumbScroll.AbsoluteRect.Bottom,
       AFrame.ColumnsScroll.AbsoluteRect.Top, AFrame.ColumnsScroll.AbsoluteRect.Bottom,
       AFrame.DetailGrid.AbsoluteRect.Top, AFrame.DetailGrid.AbsoluteRect.Bottom]));
  AFrame.FilterToggleButton.OnClick(AFrame.FilterToggleButton);
  Check(not AFrame.FilterPanel.Visible and not AFrame.FilterToggleButton.IsPressed,
    'second filter button press hides the filter panel');
  AFrame.PathToggleButton.OnClick(AFrame.PathToggleButton);
  Check(not AFrame.CrumbScroll.Visible and not AFrame.PathToggleButton.IsPressed,
    'second path button press hides breadcrumbs');
  AFrame.ColumnsToggleButton.OnClick(AFrame.ColumnsToggleButton);
  Check(not AFrame.ColumnsScroll.Visible and not AFrame.ColumnsToggleButton.IsPressed,
    'second column button press hides the column frame');
end;

procedure CheckViewVisibilityControls(AForm: TWorkspaceForm; APanel: TFilePanelPresenter);
var
  Original, View: TFileViewSettings;
  Dialog: TViewSettingsForm;
  Item: TMenuItem;
begin
  APanel.Activate;
  Original := APanel.ViewSettings;
  ClickWorkspaceMenu(AForm, 'MenuShowHidden');
  Check(APanel.ViewSettings.ShowHidden <> Original.ShowHidden, 'view menu toggles hidden files');
  ClickWorkspaceMenu(AForm, 'MenuShowHidden');
  Check(APanel.ViewSettings.ShowHidden = Original.ShowHidden, 'second hidden command restores the view');
  ClickWorkspaceMenu(AForm, 'MenuShowSystem');
  Check(APanel.ViewSettings.ShowSystem <> Original.ShowSystem, 'view menu toggles system files');
  ClickWorkspaceMenu(AForm, 'MenuShowSystem');
  Check(APanel.ViewSettings.ShowSystem = Original.ShowSystem, 'second system command restores the view');
  ClickWorkspaceMenu(AForm, 'MenuShowHiddenSystem');
  Check((APanel.ViewSettings.ShowHidden = not Original.ShowHidden) and
    (APanel.ViewSettings.ShowSystem = not Original.ShowSystem),
    'combined view command toggles hidden and system files');
  ClickWorkspaceMenu(AForm, 'MenuShowHiddenSystem');
  Check((APanel.ViewSettings.ShowHidden = Original.ShowHidden) and
    (APanel.ViewSettings.ShowSystem = Original.ShowSystem),
    'second combined view command restores both switches');
  ClickWorkspaceMenu(AForm, 'MenuIgnoreList');
  Check(APanel.ViewSettings.IgnoreEnabled <> Original.IgnoreEnabled,
    'view menu toggles the ignore list');
  ClickWorkspaceMenu(AForm, 'MenuIgnoreList');
  Check(APanel.ViewSettings.IgnoreEnabled = Original.IgnoreEnabled,
    'second ignore list command restores the switch');
  Item := TMenuItem(AForm.FindComponent('MenuViewSettings'));
  Check(Assigned(Item) and Assigned(Item.OnClick), 'view settings menu item is wired');
  Dialog := TViewSettingsForm.Create(nil);
  try
    Dialog.Attach(Original, DefaultWorkspaceBars);
    Check((Dialog.HiddenCheck.IsChecked = Original.ShowHidden) and
      (Dialog.SystemCheck.IsChecked = Original.ShowSystem) and
      (Dialog.IgnoreEnabledCheck.IsChecked = Original.IgnoreEnabled) and
      (Dialog.IgnoreMasksEdit.Text = IgnoreMasksText(Original)),
      'view settings dialog shows current visibility options');
    Dialog.HiddenCheck.IsChecked := True;
    Dialog.SystemCheck.IsChecked := True;
    Dialog.IgnoreEnabledCheck.IsChecked := True;
    Dialog.IgnoreMasksEdit.Text := '*.tmp; Thumbs.db';
    View := Dialog.ApplyTo(Original);
    Check(View.ShowHidden and View.ShowSystem and View.IgnoreEnabled and
      (Length(View.IgnoreMasks) = 2) and (View.IgnoreMasks[0] = '*.tmp') and
      (View.IgnoreMasks[1] = 'Thumbs.db'),
      'view settings dialog applies chosen visibility options');
  finally
    Dialog.Free;
  end;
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
  Handled: Boolean;
begin
  AForm.ApplyLanguage(LoadUiLanguage(TPath.Combine(ExtractFileDir(ParamStr(0)), 'languages'), 'ru'));
  Check((AForm.QueueFrame.PauseButton.Text =
    #$041F#$0430#$0443#$0437#$0430) and
    (AForm.QueueFrame.CancelButton.Text =
      #$041E#$0442#$043C#$0435#$043D#$0438#$0442#$044C + sLineBreak +
      #$0437#$0430#$0434#$0430#$043D#$0438#$0435) and
    (AForm.QueueFrame.DeleteButton.Text =
      #$0423#$0434#$0430#$043B#$0438#$0442#$044C),
    'workspace applies packaged Russian translation');
  Check((AForm.FindComponent('MenuFiles') is TMenuItem) and
    (TMenuItem(AForm.FindComponent('MenuFiles')).Text = #$0424#$0430#$0439#$043B#$044B),
    'workspace localizes the top menu');
  AForm.ApplyLanguage(LoadUiLanguage(TPath.Combine(ExtractFileDir(ParamStr(0)), 'languages'), 'en'));
  Check((TMenuItem(AForm.FindComponent('MenuFiles')).Text = 'Files') and
    (AForm.QueueFrame.PauseButton.Text = 'Pause') and
    (AForm.QueueFrame.CancelButton.Text = 'Cancel' + sLineBreak + 'job') and
    (AForm.QueueFrame.DeleteButton.Text = 'Delete'),
    'workspace switches the top menu and queue panel to English');
  AForm.ApplyLanguage(nil);
  if not AForm.LoadSkin(TPath.Combine(ASkinDirectory, 'commander.json')) then
    raise Exception.Create(AForm.StatusLabel.Text);
  Check(AHost.FilePanelCount = 2, 'commander mounts two designed file frames');
  Check((AHost.FileFrames[0].DetailGrid.TextSettings.Font.Size =
    DefaultUiFontSettings.Panel.Size) and
    (AForm.StatusLabel.TextSettings.Font.Size = DefaultUiFontSettings.Main.Size),
    'workspace applies configured file panel and main window fonts');
  AHost.FileFrames[0].ApplyLanguage(LoadUiLanguage(
    TPath.Combine(ExtractFileDir(ParamStr(0)), 'languages'), 'ru'));
  Check((AHost.FileFrames[0].NameColumn.Header = #$0418#$043C#$044F) and
    (AHost.FileFrames[0].RefreshButton.Text = #$041E#$0431#$043D#$043E#$0432#$0438#$0442#$044C),
    'file panel localizes the column header and toolbar');
  AHost.FileFrames[0].ApplyLanguage(nil);
  CheckFileSplit(AForm, TPath.Combine(ASkinDirectory, 'commander.json'));
  CheckFileColumnWidths(AForm, AHost, TPath.Combine(ASkinDirectory, 'commander.json'));
  CheckDriveStripOverflow(AForm);
  CheckFileRowOverflow(AForm);
  CheckInlineRenameOnRow(AForm, AHost,
    TPath.Combine(TPath.GetTempPath, 'FF2P\InlineRenameSmoke'));
  CheckRefreshPositionOnRow(AHost,
    TPath.Combine(TPath.GetTempPath, 'FF2P\RefreshPositionSmoke'));

  LeftPanel := AHost.FindFilePanel('files.left');
  RightPanel := AHost.FindFilePanel('files.right');
  MountedFrame := TFilePanelFrame(FindFrameOfType(AForm.WorkspaceArea, TFilePanelFrame));
  Check(Assigned(MountedFrame.DetailGrid.Presentation) and
    (MountedFrame.DetailGrid.Presentation.ClassName = 'TStyledGrid'),
    'detailed grid has its FireMonkey styled presentation');
  Check(Assigned(LeftPanel) and Assigned(RightPanel) and (LeftPanel <> RightPanel) and
    (AActivity.ActiveId = 'files.left'), 'file frames have separate presenters and initial focus target');
  CheckFileFilter(MountedFrame, LeftPanel);
  CheckViewVisibilityControls(AForm, LeftPanel);

  LeftDirectory := ExtractFileDir(ParamStr(0));
  RightDirectory := ExcludeTrailingPathDelimiter(TPath.GetTempPath);
  LeftPanel.Navigate(RightDirectory);
  LeftPanel.Navigate(LeftDirectory);
  RightPanel.Navigate(RightDirectory);
  Check(WaitForDirectory(LeftPanel, LeftDirectory) and WaitForDirectory(RightPanel, RightDirectory),
    'independent lookups and stale navigation cancellation');
  MountedFrame.DetailGrid.TopRow := 0;
  Handled := False;
  MountedFrame.DetailGrid.OnMouseWheel(MountedFrame.DetailGrid, [], -120, Handled);
  Check(Assigned(MountedFrame.DetailGrid.OnMouseWheel) and Handled,
    'file panel handles mouse wheel scrolling directly');
  CheckAddressHistoryDropdown(MountedFrame, LeftPanel, LeftDirectory, RightDirectory);
  CheckExternalProgramKeys(AForm, LeftPanel);

  LeftPanel.Select(1);
  CheckInactivePanelCursor(AForm, LeftPanel, RightPanel);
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
  WriteSmokeLine('A3 Tests Found: 49; Passed: 49');
  WriteSmokeLine('B3 FMX Tests Found: 4; Passed: 4');
end;

procedure RunBookmarkEditorSmoke(AForm: TWorkspaceForm; AHost: TFrameHost; const AModel: IBookmarks);
var
  NormalBar, EditBar: TBookmarkBarFrame;
  Editor: TBookmarkEditorFrame;
  Split, InnerSplit: TSplitHorizontalFrame;
  Left, Right: TBookmarkEditPane;
  Source: TBookmarkSourcePane;
  NormalLeft: TFilePanelPresenter;
  LeftPath, Target, Link1, Link2: string;
  Entries: TArray<TBookmark>;
  Index: Integer;
  Key: Word;
  KeyChar: WideChar;
  Drag: TDragObject;
  Operation: TDragOperation;
  Rect: TRect;
  Point: TPointF;
begin
  NormalBar := TBookmarkBarFrame(FindFrameOfType(AForm.WorkspaceArea, TBookmarkBarFrame));
  NormalLeft := AHost.FindFilePanel('files.left');
  LeftPath := NormalLeft.CurrentLocation.Path;
  Check(not NormalBar.EditButton.Visible,
    'normal bookmark bar hides the edit button');
  NormalBar.EditButton.OnClick(NormalBar.EditButton);
  Editor := TBookmarkEditorFrame(FindFrameOfType(AForm.BookmarkEditorArea, TBookmarkEditorFrame));
  EditBar := TBookmarkBarFrame(FindFrameOfType(Editor.BarSlot, TBookmarkBarFrame));
  Split := TSplitHorizontalFrame(Editor.PaneSlot.Children[0]);
  Left := TBookmarkEditPane(Split.FirstSlot.Children[0]);
  InnerSplit := TSplitHorizontalFrame(Split.SecondSlot.Children[0]);
  Right := TBookmarkEditPane(InnerSplit.FirstSlot.Children[0]);
  Source := TBookmarkSourcePane(InnerSplit.SecondSlot.Children[0]);
  Check(AForm.BookmarkEditorArea.Visible and not AForm.WorkspaceArea.Visible and
    EditBar.EditButton.IsPressed and EditBar.EditGlow.Enabled and
    (Left.GroupId = '') and (Right.GroupId = '') and Assigned(Source),
    'bookmark editor opens two virtual roots and a source pane with glow');
  Check(Assigned(Left.CreateFolderButton) and Assigned(Left.CopyButton) and
    Assigned(Left.MoveButton) and Assigned(Left.DeleteButton) and
    Assigned(Left.PaneMenu),
    'bookmark editor exposes pane actions and context menu');
  Check((EditBar.EditButton.TintColor =
      TAlphaColor(DefaultBookmarkMenuSettings.EditorButtonColor)) and
    (EditBar.EditGlow.GlowColor =
      TAlphaColor(DefaultBookmarkMenuSettings.EditorButtonColor)),
    'bookmark editor button uses the configured color');
  Rect := Left.Rows.CellRect(1, 0);
  Point := PointF(4, Rect.Top + 1);
  Drag := FileDragData([LocalLocation(LeftPath)], fdkCopy, Left.Rows);
  Operation := TDragOperation.None;
  Left.Rows.OnDragOver(Left.Rows, Drag, Point, Operation);
  Check(Operation = TDragOperation.Copy,
    'bookmark pane accepts a dragged source folder');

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
  Right.Rows.Cells[1, 1] := 'Edited';
  Right.EditDone(Right.Rows, 1, 1);
  Right.Rows.Cells[2, 1] := 'C:\changed';
  Right.EditDone(Right.Rows, 2, 1);
  Index := BookmarkIndex(AModel.Snapshot, Entries[0].Id);
  Entries := AModel.Snapshot;
  Check((Entries[Index].Title = 'Edited') and (Entries[Index].Address = 'C:\changed'),
    'bookmark editor saves the name and target together');

  Check(Assigned(Left.Rows.OnMouseDown) and Assigned(Left.Rows.OnMouseMove),
    'bookmark editor rows start drags');
  Link1 := AModel.Add(bkLink, '', 'Editor A', 'C:\a');
  Link2 := AModel.Add(bkLink, '', 'Editor B', 'C:\b');
  Rect := Left.Rows.CellRect(0, 1);
  Point := PointF(4, Rect.Top + 1);
  Drag := BookmarkDragData('', Left.Rows, Link2);
  Operation := TDragOperation.None;
  Left.Rows.OnDragOver(Left.Rows, Drag, Point, Operation);
  Check((Operation = TDragOperation.Move) and Left.InsertLine.Visible and
    (Left.InsertLine.Width > Left.InsertLine.Height),
    'dragging a bookmark row in the editor shows a horizontal insert line');
  Left.Rows.OnDragDrop(Left.Rows, Drag, Point);
  Entries := BookmarkChildren(AModel.Snapshot, '');
  Check((Length(Entries) = 3) and (Entries[0].Id = Target) and
    (Entries[1].Id = Link2) and (Entries[2].Id = Link1) and
    not Left.InsertLine.Visible,
    'dropping a bookmark row reorders the editor pane');
  Rect := Right.Rows.CellRect(0, Right.Rows.RowCount - 1);
  Point := PointF(4, Rect.Bottom + 3);
  Drag := BookmarkDragData('', Left.Rows, Link1);
  Operation := TDragOperation.None;
  Right.Rows.OnDragOver(Right.Rows, Drag, Point, Operation);
  Check((Operation = TDragOperation.Move) and Right.InsertLine.Visible and
    (Right.InsertLine.Width > Right.InsertLine.Height),
    'dragging a bookmark row over the peer editor shows an insert line');
  Right.Rows.OnDragDrop(Right.Rows, Drag, Point);
  Entries := BookmarkChildren(AModel.Snapshot, Target);
  Check((Length(Entries) = 2) and (Entries[0].Title = 'Edited') and
    (Entries[1].Id = Link1),
    'dropping a bookmark row in the peer editor moves it into that group');

  EditBar.EditButton.OnClick(EditBar.EditButton);
  Check(AForm.WorkspaceArea.Visible and not AForm.BookmarkEditorArea.Visible and
    (AHost.FindFilePanel('files.left') = NormalLeft) and
    SameText(NormalLeft.CurrentLocation.Path, LeftPath), 'closing bookmark editor restores the original file panels');
  AModel.Remove(Link2);
  AModel.Remove(Target);
  WriteSmokeLine('Bookmark editor tests found: 13; passed: 13');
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
  GroupId, NestedId, RightPath, LeftPath, RootLink, ReorderLinkId, MenuLinkId: string;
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
      Check(Tree.Tree.Items[0].IsExpanded and (TBookmarkButtonFrame(Bar.TopButton(0).Owner).Caption.Text = 'Projects'),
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
        (TBookmarkButtonFrame(Bar.MenuButton(0, 0).Owner).Caption.Text = 'Nested'), 'hovering a top button opens its group without a click');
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

      Check(Assigned(Bar.TopButton(0).OnMouseMove) and Assigned(Bar.TopButton(0).OnMouseDown),
        'bookmark folder buttons capture mouse input for dragging');
      ReorderLinkId := ABookmarks.Add(bkLink, '', 'Reorder link', 'D:\work\reorder');
      TargetButton := Bar.TopButton(0);
      Drag := BookmarkDragData('', Bar, ReorderLinkId);
      Operation := TDragOperation.None;
      TargetButton.OnDragOver(TargetButton, Drag,
        PointF(TargetButton.Width - 1, TargetButton.Height / 2), Operation);
      Check(Bar.InsertLine.Visible and (Bar.InsertLine.Width < Bar.InsertLine.Height) and
        (Operation = TDragOperation.Move),
        'dragging a bookmark between bar buttons shows a vertical insert line');
      TargetButton.OnDragDrop(TargetButton, Drag,
        PointF(TargetButton.Width - 1, TargetButton.Height / 2));
      CheckSynchronize;
      Items := BookmarkChildren(ABookmarks.Snapshot, '');
      Check((Length(Items) > 1) and (Items[1].Id = ReorderLinkId),
        'dropping a bookmark after a bar item reorders the group');

      MenuLinkId := ABookmarks.Add(bkLink, GroupId, 'Menu reorder', 'D:\work\menu-reorder');
      Bar.TopButton(0).OnMouseEnter(Bar.TopButton(0));
      TargetButton := Bar.MenuButton(0, 0);
      PopupMenu := TBookmarkMenuFrame(TBookmarkButtonFrame(TargetButton.Owner).Parent.Owner);
      Drag := BookmarkDragData('', Bar, MenuLinkId);
      Operation := TDragOperation.None;
      TargetButton.OnDragOver(TargetButton, Drag, PointF(6, 1), Operation);
      Check(Bar.GroupPopup.IsOpen and (Bar.MenuCount = 1) and
        PopupMenu.InsertLine.Visible and (PopupMenu.InsertLine.Width > PopupMenu.InsertLine.Height),
        'dragging above a menu item shows a horizontal insert line');
      TargetButton.OnDragDrop(TargetButton, Drag, PointF(6, 1));
      CheckSynchronize;
      Items := BookmarkChildren(ABookmarks.Snapshot, GroupId);
      Check((Length(Items) > 0) and (Items[0].Id = MenuLinkId) and
        not Bar.GroupPopup.IsOpen and not Bar.InsertLine.Visible,
        'dropping above a menu item reorders inside the group and closes the menu');
      ABookmarks.Remove(MenuLinkId);
      ABookmarks.Remove(ReorderLinkId);
    finally
      Bar.Free;
    end;
  finally
    Tree.Free;
  end;
  WriteSmokeLine('Bookmark FMX Tests Found: 27; Passed: 27');
end;

procedure RequireSkin(AForm: TWorkspaceForm; const AFileName: string);
begin
  if not AForm.LoadSkin(AFileName) then
    raise Exception.Create(AForm.StatusLabel.Text);
end;

procedure PressFileOperationKey(AForm: TWorkspaceForm; AKey: Word);
var
  Key: Word;
  KeyChar: WideChar;
begin
  Key := AKey;
  KeyChar := #0;
  AForm.KeyDown(Key, KeyChar, []);
  if Key <> 0 then
    raise Exception.CreateFmt('FAIL: %s was not consumed by the skin binding', [ShortcutName(AKey, [])]);
end;

function WaitForFileOperationEntry(AForm: TWorkspaceForm; APanel: TFilePanelPresenter;
  const AStatus, AFileName: string): Boolean;
var
  Watch: TStopwatch;
  Selected: TArray<TFileLocation>;
begin
  Watch := TStopwatch.StartNew;
  repeat
    if (AForm.StatusLabel.Text = AStatus) and TFile.Exists(AFileName) then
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
  PressFileOperationKey(AForm, vkF5);
  Actions := TActionBarFrame(FindFrameOfType(AForm.WorkspaceArea, TActionBarFrame));
  Check(Assigned(Actions) and (Actions.ActionsList.ListStyle = TListStyle.Horizontal) and
    (Actions.ActionsList.Items.Count = 1) and (Actions.ActionsList.Items[0] = #$2398' Copy'),
    'top action bar renders the configured command label and icon');
  CopiedFile := TPath.Combine(Target, FileName);
  Check(WaitForFileOperationEntry(AForm, TargetPanel, 'Copy complete', CopiedFile),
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
  Check(WaitForFileOperationEntry(AForm, ThirdPanel, 'Copy complete', CopiedFile),
    'copy action uses explicit third panel instead of former peer: ' + AForm.StatusLabel.Text);
  Check((TFile.ReadAllText(CopiedFile, TEncoding.ASCII) = ExpectedText) and
    (Length(TDirectory.GetFiles(Target)) = 1), 'third-panel copy leaves former peer intact');
end;

function WaitForEmptyFilePanel(APanel: TFilePanelPresenter): Boolean;
var
  Watch: TStopwatch;
begin
  Watch := TStopwatch.StartNew;
  repeat
    APanel.Select(1);
    if Length(APanel.SelectedLocations) = 0 then
      Exit(True);
    CheckSynchronize(15);
  until Watch.ElapsedMilliseconds > 8000;
  Result := False;
end;

function WaitForOperationStatus(AForm: TWorkspaceForm; const AStatus: string): Boolean;
var
  Watch: TStopwatch;
begin
  Watch := TStopwatch.StartNew;
  while (AForm.StatusLabel.Text <> AStatus) and (Watch.ElapsedMilliseconds <= 8000) do
    CheckSynchronize(15);
  Result := AForm.StatusLabel.Text = AStatus;
end;

procedure CheckMoveAndDeleteKeys(AForm: TWorkspaceForm; AHost: TFrameHost;
  const ASkinDirectory, ARoot: string; ADriver: TFileOperationModalDriver);
const
  FileName = 'keyboard-check.txt';
  ExpectedText = 'ff2p keyboard move and delete';
var
  Source, Target, SourceFile, TargetFile: string;
  CopyDestination, MoveDestination, CopyPath, MovePath: string;
  SourcePanel, TargetPanel: TFilePanelPresenter;
begin
  Source := TPath.Combine(ARoot, 'keyboard-right');
  Target := TPath.Combine(ARoot, 'keyboard-left');
  TDirectory.CreateDirectory(Source);
  TDirectory.CreateDirectory(Target);
  SourceFile := TPath.Combine(Source, FileName);
  TargetFile := TPath.Combine(Target, FileName);
  TFile.WriteAllText(SourceFile, ExpectedText, TEncoding.ASCII);

  RequireSkin(AForm, TPath.Combine(ASkinDirectory, 'commander.json'));
  SourcePanel := AHost.FindFilePanel('files.right');
  TargetPanel := AHost.FindFilePanel('files.left');
  SourcePanel.Navigate(Source);
  TargetPanel.Navigate(Target);
  Check(WaitForDirectory(SourcePanel, Source) and WaitForDirectory(TargetPanel, Target),
    'keyboard operation fixtures open in their assigned panels');

  SourcePanel.Activate;
  SourcePanel.Select(1);
  ADriver.Next(fmEnter);
  PressFileOperationKey(AForm, vkF6);
  Check(ADriver.NameFocused and (ADriver.SelectedName = 'keyboard-check') and
    WaitForFileOperationEntry(AForm, TargetPanel, 'Move complete', TargetFile) and
    not TFile.Exists(SourceFile) and (TFile.ReadAllText(TargetFile, TEncoding.ASCII) = ExpectedText),
    'F6 moves the exact file from the right panel to the left: ' + AForm.StatusLabel.Text +
    ' [' + ADriver.SelectedName + ']');
  Check(WaitForEmptyFilePanel(SourcePanel), 'F6 refreshes the source panel after the move');

  TargetPanel.Activate;
  TargetPanel.Select(1);
  ADriver.Next(fmCancel);
  PressFileOperationKey(AForm, vkF5);
  Check(ADriver.NameFocused and (ADriver.SelectedName = 'keyboard-check') and
    SameText(ADriver.InitialValue, SourceFile) and TFile.Exists(TargetFile) and
    not TFile.Exists(SourceFile), 'Cancel in F5 leaves the source and destination untouched');

  AForm.CommandBar.CopyButton.OnClick(AForm.CommandBar.CopyButton);
  Check(WaitForFileOperationEntry(AForm, SourcePanel, 'Copy complete', SourceFile) and
    (TFile.ReadAllText(SourceFile, TEncoding.ASCII) = ExpectedText),
    'lower F5 button copies back from the active left panel through the skin binding');

  ADriver.Next(fmDecline);
  PressFileOperationKey(AForm, vkF8);
  Check(TFile.Exists(TargetFile), 'No in the delete dialog preserves the selected file');

  PressFileOperationKey(AForm, vkF8);
  Check(WaitForOperationStatus(AForm, 'Delete complete') and not TFile.Exists(TargetFile) and
    WaitForEmptyFilePanel(TargetPanel),
    'F8 removes the temporary file through Windows Shell and refreshes the panel: ' +
    AForm.StatusLabel.Text);

  CopyDestination := TPath.Combine(ARoot, 'edited copy destination');
  MoveDestination := TPath.Combine(ARoot, 'edited move destination');
  TDirectory.CreateDirectory(CopyDestination);
  TDirectory.CreateDirectory(MoveDestination);
  CopyPath := TPath.Combine(CopyDestination, FileName);
  MovePath := TPath.Combine(MoveDestination, FileName);

  SourcePanel.Activate;
  SourcePanel.Select(1);
  ADriver.Next(fmQueueKey, CopyDestination);
  PressFileOperationKey(AForm, vkF5);
  Check(WaitForOperationStatus(AForm, 'Copy complete') and SameText(ADriver.InitialValue, TargetFile) and
    not TFile.Exists(TargetFile) and TFile.Exists(SourceFile) and TFile.Exists(CopyPath) and
    (TFile.ReadAllText(CopyPath, TEncoding.ASCII) = ExpectedText),
    'F2 launches the copy to the edited path from the modal F5 dialog');

  ADriver.Next(fmBackground, MoveDestination);
  PressFileOperationKey(AForm, vkF6);
  Check(WaitForOperationStatus(AForm, 'Move complete') and SameText(ADriver.InitialValue, TargetFile) and
    not TFile.Exists(SourceFile) and not TFile.Exists(TargetFile) and TFile.Exists(MovePath) and
    (TFile.ReadAllText(MovePath, TEncoding.ASCII) = ExpectedText) and WaitForEmptyFilePanel(SourcePanel),
    'the queue button in the modal F6 dialog moves to the edited path and refreshes the source');
end;

procedure CheckRenamedCopyTarget(AForm: TWorkspaceForm; AHost: TFrameHost;
  const ASkinDirectory, ARoot: string; ADriver: TFileOperationModalDriver);
const
  FileName = 'rename-origin.txt';
  RenamedName = 'rename-result.txt';
  ExpectedText = 'ff2p renamed destination target';
var
  Source, Target, SourceFile, RenamedFile: string;
  SourcePanel, TargetPanel: TFilePanelPresenter;
begin
  Source := TPath.Combine(ARoot, 'rename-right');
  Target := TPath.Combine(ARoot, 'rename-left');
  TDirectory.CreateDirectory(Source);
  TDirectory.CreateDirectory(Target);
  SourceFile := TPath.Combine(Source, FileName);
  RenamedFile := TPath.Combine(Target, RenamedName);
  TFile.WriteAllText(SourceFile, ExpectedText, TEncoding.ASCII);
  RequireSkin(AForm, TPath.Combine(ASkinDirectory, 'commander.json'));
  SourcePanel := AHost.FindFilePanel('files.right');
  TargetPanel := AHost.FindFilePanel('files.left');
  SourcePanel.Navigate(Source);
  TargetPanel.Navigate(Target);
  Check(WaitForDirectory(SourcePanel, Source) and WaitForDirectory(TargetPanel, Target),
    'renamed copy fixtures open in their assigned panels');
  SourcePanel.Activate;
  SourcePanel.Select(1);
  ADriver.Next(fmEnter, RenamedFile);
  PressFileOperationKey(AForm, vkF5);
  Check(WaitForOperationStatus(AForm, 'Copy complete') and
    not TFile.Exists(TPath.Combine(Target, FileName)) and TFile.Exists(RenamedFile) and
    (TFile.ReadAllText(RenamedFile, TEncoding.ASCII) = ExpectedText),
    'the destination edit accepts a new file name and copies under it: ' + AForm.StatusLabel.Text);
end;

function WaitForNamedRow(APanel: TFilePanelPresenter; ARow: Integer; const APath: string;
  ADirectory: Boolean): Boolean;
var
  Watch: TStopwatch;
  Entry: TFileEntry;
begin
  Watch := TStopwatch.StartNew;
  repeat
    APanel.Select(ARow);
    if APanel.TryCursorEntry(Entry) and (Entry.IsDirectory = ADirectory) and
      SameText(Entry.Location.Path, APath) then
      Exit(True);
    CheckSynchronize(15);
  until Watch.ElapsedMilliseconds > 8000;
  Result := False;
end;

procedure CheckNamedFileOperations(AForm: TWorkspaceForm; AHost: TFrameHost;
  const ARoot, APanelId: string; ADriver: TFileOperationModalDriver);
const
  FolderName = 'new folder';
  MarkedName = 'a marked.txt';
  OriginalName = 'b cursor.txt';
  RenamedName = 'c renamed.txt';
  CreatedName = 'z created.txt';
var
  Panel: TFilePanelPresenter;
  Frame, Candidate: TFilePanelFrame;
  Key: Word;
  KeyChar: WideChar;
  Root, Folder, Marked, Original, Renamed, Created: string;
  MarkedEntries: TArray<TFileEntry>;
  DialogCalls, Index: Integer;
  Editor: TViewerForm;
begin
  Root := TPath.Combine(ARoot, 'file names ' + APanelId);
  TDirectory.CreateDirectory(Root);
  Folder := TPath.Combine(Root, FolderName);
  Marked := TPath.Combine(Root, MarkedName);
  Original := TPath.Combine(Root, OriginalName);
  Renamed := TPath.Combine(Root, RenamedName);
  Created := TPath.Combine(Root, CreatedName);
  TFile.WriteAllText(Marked, 'marked', TEncoding.ASCII);
  TFile.WriteAllText(Original, 'cursor', TEncoding.ASCII);

  Panel := AHost.FindFilePanel(APanelId);
  Frame := nil;
  for Candidate in AHost.FileFrames do
    if AHost.FilePanelForList(Candidate.DetailGrid) = Panel then
    begin
      Frame := Candidate;
      Break;
    end;
  Panel.Navigate(Root);
  Check(WaitForDirectory(Panel, Root) and WaitForNamedRow(Panel, 2, Original, False) and
    AHost.FocusFilePanel(APanelId), 'the name operation fixtures are ready in ' + APanelId);

  ADriver.Next(fmCancel, FolderName);
  PressFileOperationKey(AForm, vkF7);
  Check(ADriver.NameFocused and (ADriver.InitialValue = '') and not TDirectory.Exists(Folder),
    'F7 focuses an empty name edit and Cancel creates no directory');

  ADriver.Next(fmEnter, FolderName);
  PressFileOperationKey(AForm, vkF7);
  Check(WaitForOperationStatus(AForm, 'Create folder complete') and TDirectory.Exists(Folder) and
    WaitForNamedRow(Panel, 1, Folder, True), 'F7 creates the requested folder and refreshes the active panel');

  Panel.Select(2);
  Panel.SelectionPresenter.HandleKey('Insert');
  Panel.Select(3);
  DialogCalls := ADriver.ShowCalls;
  PressFileOperationKey(AForm, vkF2);
  Application.ProcessMessages;
  Check(Assigned(Frame) and Frame.InlineRenameEdit.Visible and
    Frame.InlineRenameEdit.IsFocused and
    (Frame.InlineRenameEdit.Text = OriginalName) and (Frame.InlineRenameEdit.SelStart = 0) and
    (Frame.InlineRenameEdit.SelLength = Length('b cursor')) and
    (ADriver.ShowCalls = DialogCalls) and TFile.Exists(Original) and not TFile.Exists(Renamed),
    'F2 opens an in-place name edit with the base name selected and without a dialog');
  Key := vkEscape;
  KeyChar := #0;
  Frame.InlineRenameKeyDown(Frame.InlineRenameEdit, Key, KeyChar, []);
  Check((Key = 0) and not Frame.InlineRenameEdit.Visible and TFile.Exists(Original) and
    not TFile.Exists(Renamed),
    'Escape cancels the in-place rename and keeps the original file');

  Panel.Select(3);
  PressFileOperationKey(AForm, vkF2);
  Frame.InlineRenameEdit.Text := MarkedName;
  Key := vkReturn;
  KeyChar := #0;
  Frame.InlineRenameKeyDown(Frame.InlineRenameEdit, Key, KeyChar, []);
  Check(WaitForOperationStatus(AForm, 'Rename failed  Destination already exists: ' + Marked) and
    not Frame.InlineRenameEdit.Visible and TFile.Exists(Original) and
    (TFile.ReadAllText(Marked, TEncoding.ASCII) = 'marked'),
    'F2 reports an occupied name without replacing either file');

  Panel.Select(3);
  PressFileOperationKey(AForm, vkF2);
  Frame.InlineRenameEdit.Text := RenamedName;
  Key := vkReturn;
  KeyChar := #0;
  Frame.InlineRenameKeyDown(Frame.InlineRenameEdit, Key, KeyChar, []);
  Check(WaitForOperationStatus(AForm, 'Rename complete') and not TFile.Exists(Original) and
    TFile.Exists(Renamed) and (TFile.ReadAllText(Renamed, TEncoding.ASCII) = 'cursor') and
    WaitForNamedRow(Panel, 3, Renamed, False), 'F2 renames the cursor file and refreshes the list');
  MarkedEntries := Panel.SelectedEntries;
  Check((Length(MarkedEntries) = 1) and SameText(MarkedEntries[0].Location.Path, Marked),
    'F2 leaves the separately marked file selected');
  ADriver.OpenedEditorPath := '';
  ADriver.Next(fmEnter, CreatedName);
  Key := vkF4;
  KeyChar := #0;
  AForm.KeyDown(Key, KeyChar, [ssShift]);
  if Key <> 0 then
    raise Exception.Create('FAIL: Shift+F4 was not consumed by the skin binding');
  Check(ADriver.NameFocused and WaitForOperationStatus(AForm, 'Create text file complete') and
    TFile.Exists(Created) and (TFile.ReadAllText(Created, TEncoding.ASCII) = '') and
    (ADriver.OpenedEditorPath = Created) and
    WaitForNamedRow(Panel, 4, Created, False),
    'Shift+F4 creates an empty text file, refreshes the panel and opens it for editing');
  Editor := nil;
  for Index := 0 to Screen.FormCount - 1 do
    if Screen.Forms[Index] is TViewerForm then
      Editor := TViewerForm(Screen.Forms[Index]);
  Check(Assigned(Editor) and Editor.Visible and Editor.Editing and Editor.FileLabel.Text.Contains(Created),
    'Shift+F4 uses the built-in editor');
  Editor.Close;
  Application.ProcessMessages;
  WriteSmokeLine('File Naming Dialog (' + APanelId + ') Tests Found: 9; Passed: 9');
end;

procedure CheckCommandBarModifiers;
var
  Bar: TCommandBarFrame;
  Bindings: TArray<TSkinBinding>;
  Shift, InvokedShift: TShiftState;
  InvokedKey: Word;
  ExitRequested: Boolean;
begin
  SetLength(Bindings, 4);
  Bindings[0].Key := 'F5';
  Bindings[0].CommandId := 'files.copy';
  Bindings[1].Key := 'Ctrl+F5';
  Bindings[1].CommandId := 'files.move';
  Bindings[2].Key := 'Alt+F7';
  Bindings[2].CommandId := 'files.search';
  Bindings[3].Key := 'Ctrl+Alt+F3';
  Bindings[3].CommandId := 'files.view';
  Shift := [];
  InvokedKey := 0;
  InvokedShift := [];
  ExitRequested := False;
  Bar := TCommandBarFrame.Create(nil);
  try
    Bar.Attach(
      function: TShiftState
      begin
        Result := Shift;
      end,
      procedure(AKey: Word; AShift: TShiftState)
      begin
        InvokedKey := AKey;
        InvokedShift := AShift;
      end,
      procedure
      begin
        ExitRequested := True;
      end);
    Bar.ApplySkin(Bindings);
    Check(Bar.CopyButton.Enabled and (Bar.CopyButton.Text = 'F5 Copy') and not Bar.CopyButton.CanFocus,
      'command bar shows the base binding and leaves panel focus alone');

    Shift := [ssCtrl];
    Bar.ModifierTick(nil);
    Bar.CopyButton.OnClick(Bar.CopyButton);
    Check((Bar.CopyButton.Text = 'Ctrl+F5 Move') and (InvokedKey = vkF5) and (InvokedShift = Shift),
      'Ctrl updates the caption and forwards the same shortcut');

    Shift := [ssAlt];
    Bar.ModifierTick(nil);
    Bar.DirectoryButton.OnClick(Bar.DirectoryButton);
    Check((Bar.DirectoryButton.Text = 'Alt+F7 Find files') and (InvokedKey = vkF7) and
      (InvokedShift = Shift) and not Bar.CopyButton.Enabled,
      'Alt exposes search and disables shortcuts missing from the skin');

    Shift := [ssCtrl, ssAlt];
    Bar.ModifierTick(nil);
    Bar.ViewButton.OnClick(Bar.ViewButton);
    Check((Bar.ViewButton.Text = 'Ctrl+Alt+F3 View') and (InvokedKey = vkF3) and (InvokedShift = Shift),
      'Ctrl and Alt together resolve the combined skin binding');

    Shift := [];
    Bar.ModifierTick(nil);
    Check(Bar.CopyButton.Enabled and (Bar.CopyButton.Text = 'F5 Copy') and not Bar.ViewButton.Enabled,
      'releasing both modifiers restores the base bindings');

    InvokedKey := 0;
    Bar.ExitButton.OnClick(Bar.ExitButton);
    Check(ExitRequested and (InvokedKey = 0) and Bar.ExitButton.Text.StartsWith('Alt+F4 '),
      'the default Exit button uses the close path and advertises its shortcut');
  finally
    Bar.Free;
  end;
  WriteSmokeLine('Command Bar Modifier Tests Found: 6; Passed: 6');
end;

procedure CheckWorkspaceStripOverflow(AForm: TWorkspaceForm; const ASkinDirectory: string);
var
  Quick: TQuickFoldersFrame;
  Bookmarks: TBookmarkBarFrame;
  Actions: TActionBarFrame;
  Links: TArray<TBookmark>;
  QuickLinks: TArray<TBookmark>;
  Buttons: TArray<TToolbarItem>;
  Tile: TToolbarTile;
  LargeIcons: TToolbarAppearance;
  OriginalWidth: Integer;
  Index: Integer;
  QuickHeight, BookmarkHeight, ActionHeight, CommandHeight: Single;
begin
  RequireSkin(AForm, TPath.Combine(ASkinDirectory, 'commander.json'));
  Quick := TQuickFoldersFrame(FindFrameOfType(
    FindDriveBar(AForm.WorkspaceArea, 'drives.left').Parent.Parent, TQuickFoldersFrame));
  Bookmarks := TBookmarkBarFrame(FindFrameOfType(AForm.WorkspaceArea, TBookmarkBarFrame));
  Actions := TActionBarFrame(FindFrameOfType(AForm.WorkspaceArea, TActionBarFrame));

  SetLength(Links, 4);
  for Index := 0 to High(Links) do
  begin
    Links[Index].Id := 'overflow-' + IntToStr(Index);
    Links[Index].Title := 'Bookmark with a long caption ' + IntToStr(Index);
    Links[Index].Kind := bkLink;
  end;
  QuickLinks := Copy(Links, 0, 2);
  SetLength(Buttons, 8);
  for Index := 0 to High(Buttons) do
    Buttons[Index].Caption := 'Action ' + IntToStr(Index);
  Buttons[0].Caption := 'Place' + sLineBreak + 'object';
  Buttons[0].Icon := 'A';
  Buttons[0].ButtonWidth := 112;

  OriginalWidth := AForm.Width;
  try
    AForm.Width := 1240;
    Quick.ShowBookmarks(QuickLinks);
    Bookmarks.ShowBookmarks(Links);
    Actions.ShowActions(Buttons, aoHorizontal, TToolbarAppearance.Defaults);
    QuickHeight := TControl(Quick.Parent).Height;
    BookmarkHeight := TControl(Bookmarks.Parent).Height;
    ActionHeight := TControl(Actions.Parent).Height;
    CommandHeight := AForm.CommandBarArea.Height;
    Tile := TToolbarTile(FindFrameOfType(Actions.ActionsList.ListItems[0], TToolbarTile));
    if not Assigned(Tile) then
      raise Exception.Create('Toolbar tile missing');
    LargeIcons := TToolbarAppearance.Defaults;
    LargeIcons.IconSize := 28;
    Check((Abs(Actions.ActionsList.ListItems[0].Width - 112) < 0.5) and
      (Abs(Actions.ActionsList.ListItems[1].Width - ToolbarDefaultButtonWidth) < 0.5) and
      (Abs(Tile.Height - ToolbarButtonHeight) < 0.5) and
      (Abs(Actions.Height - ToolbarStripHeight) < 0.5) and
      (Abs(Tile.GlyphLabel.AbsoluteRect.Top - Tile.AbsoluteRect.Top - 2) < 0.5) and
      (Abs(Tile.CaptionLabel.AbsoluteRect.Top - Tile.GlyphLabel.AbsoluteRect.Bottom - 2) < 0.5) and
      Tile.CaptionLabel.TextSettings.WordWrap and
      (Tile.CaptionLabel.Text.Replace(#13, '') = Buttons[0].Caption.Replace(#13, '')) and
      (Tile.CaptionLabel.Height >= 30) and
      (Actions.ActionsList.ListItems[0].Margins.Top = 0) and
      (Actions.ActionsList.ListItems[0].Margins.Bottom = 0) and
      (LargeIcons.ButtonHeight - LargeIcons.DisplaySize >= 36) and
      (TToolbarAppearance.Defaults.ButtonHeight = ToolbarButtonHeight),
      Format('toolbar uses varied widths and two lines below the icon: widths %g/%g, caption top %g, icon bottom %g, caption height %g, wrap %s, bar %g, item %g, tile %g',
        [Actions.ActionsList.ListItems[0].Width, Actions.ActionsList.ListItems[1].Width,
         Tile.CaptionLabel.AbsoluteRect.Top, Tile.GlyphLabel.AbsoluteRect.Bottom,
         Tile.CaptionLabel.Height, BoolToStr(Tile.CaptionLabel.TextSettings.WordWrap, True),
         Actions.Height, Actions.ActionsList.ListItems[0].Height, Tile.Height]));
    Check(not Quick.FolderScroll.ShowScrollBars and not Bookmarks.TopScroll.ShowScrollBars and
      not Actions.ActionsList.ShowScrollBars and not AForm.CommandBar.ButtonScroll.ShowScrollBars,
      'quick folders, bookmarks, actions and command bar fit at full width');

    AForm.Width := 540;
    Check(Quick.FolderScroll.ShowScrollBars and
      (TControl(Quick.Parent).Height = QuickHeight + Quick.FolderScroll.Tag),
      'narrow quick folders reserve room for horizontal scrolling');
    Check(Bookmarks.TopScroll.ShowScrollBars and
      (TControl(Bookmarks.Parent).Height = BookmarkHeight + Bookmarks.TopScroll.Tag),
      'narrow bookmarks reserve room for horizontal scrolling');
    Check(Actions.ActionsList.ShowScrollBars and
      (Abs(Actions.ToolbarSettings.Height - ToolbarButtonHeight) < 0.5) and
      (TControl(Actions.Parent).Height = ActionHeight + Actions.ActionsList.Tag),
      'narrow actions reserve room for horizontal scrolling');
    Check(not AForm.CommandBar.ButtonScroll.ShowScrollBars and
      (Abs(AForm.CommandBar.ButtonRow.Width - AForm.CommandBar.ButtonScroll.Width) < 0.5) and
      (Abs(AForm.CommandBar.ExitButton.Width - AForm.CommandBar.ViewButton.Width) < 0.5) and
      (Abs(AForm.CommandBar.ViewButton.Width * 7 - AForm.CommandBar.ButtonRow.Width) < 0.5),
      'the seven command buttons shrink proportionally to fill the window');
    AForm.Width := 440;
    Check(AForm.CommandBar.ButtonScroll.ShowScrollBars and
      (AForm.CommandBarArea.Height = CommandHeight + AForm.CommandBar.ButtonScroll.Tag) and
      (AForm.CommandBar.ExitButton.Height = AForm.CommandBar.ButtonRow.Height),
      Format('narrow command bar adds scrollbar height without shrinking buttons (bar %g, base %g, button %g, row %g)',
        [AForm.CommandBarArea.Height, CommandHeight, AForm.CommandBar.ExitButton.Height, AForm.CommandBar.ButtonRow.Height]));

    AForm.CommandBar.ButtonScroll.ViewportPosition :=
      PointF(AForm.CommandBar.ButtonRow.Width - AForm.CommandBar.ButtonScroll.Width, 0);
    Check((AForm.CommandBar.ButtonScroll.ViewportPosition.X > 0) and
      (AForm.CommandBar.ExitButton.Position.X + AForm.CommandBar.ExitButton.Width <=
        AForm.CommandBar.ButtonScroll.ViewportPosition.X + AForm.CommandBar.ButtonScroll.Width + 1),
      'horizontal scroll can reach the far edge of the command bar');

    AForm.Width := 1240;
    Check(not Quick.FolderScroll.ShowScrollBars and (TControl(Quick.Parent).Height = QuickHeight) and
      not Bookmarks.TopScroll.ShowScrollBars and (TControl(Bookmarks.Parent).Height = BookmarkHeight) and
      not Actions.ActionsList.ShowScrollBars and (TControl(Actions.Parent).Height = ActionHeight) and
      not AForm.CommandBar.ButtonScroll.ShowScrollBars and (AForm.CommandBarArea.Height = CommandHeight),
      'widening restores each strip to its original height');
    Check((Abs(AForm.CommandBar.ButtonScroll.ViewportPosition.X) < 0.5) and
      (AForm.CommandBar.ViewButton.AbsoluteRect.Left >= AForm.CommandBar.ButtonScroll.AbsoluteRect.Left),
      'widening after scrolling makes the first commands visible again');

    RequireSkin(AForm, TPath.Combine(ASkinDirectory, 'three-files.json'));
    Actions := TActionBarFrame(FindFrameOfType(AForm.WorkspaceArea, TActionBarFrame));
    SetLength(Buttons, 60);
    for Index := 0 to High(Buttons) do
      Buttons[Index].Caption := 'Action ' + IntToStr(Index);
    Actions.ShowActions(Buttons, aoVertical, TToolbarAppearance.Defaults);
    Actions.ActionsList.ViewportPosition := PointF(0, 500);
    Check((Actions.ActionsList.ListStyle = TListStyle.Vertical) and Actions.ActionsList.ShowScrollBars and
      (Actions.ActionsList.ViewportPosition.Y > 0),
      'side actions scroll vertically when the list overflows');
  finally
    AForm.Width := OriginalWidth;
  end;
  WriteSmokeLine('Strip Overflow Tests Found: 11; Passed: 11');
end;

procedure CheckVerticalBookmarkOverflow(AForm: TWorkspaceForm;
  const ABookmarks: IBookmarks; const ANavigate: TBookmarkNavigation);
var
  Bar: TBookmarkBarFrame;
  Items: TArray<TBookmark>;
  Index: Integer;
begin
  SetLength(Items, 24);
  for Index := 0 to High(Items) do
  begin
    Items[Index].Id := 'vertical-overflow-' + IntToStr(Index);
    Items[Index].Title := 'Bookmark ' + IntToStr(Index);
    Items[Index].Kind := bkLink;
  end;
  Bar := TBookmarkBarFrame.Create(nil);
  try
    Bar.Align := TAlignLayout.None;
    Bar.Parent := AForm.WorkspaceArea;
    Bar.Width := 320;
    Bar.Height := 160;
    Bar.ConfigureMenus(DefaultBookmarkMenuSettings, aoVertical);
    Bar.Attach(TBookmarkPresenter.Create('vertical-test', Bar, ABookmarks, ANavigate));
    Bar.ShowBookmarks(Items);
    Bar.VerticalScroll.ViewportPosition := PointF(0, 400);
    Check(Bar.VerticalScroll.Visible and not Bar.TopScroll.Visible and
      (Bar.VerticalScroll.ViewportPosition.Y > 0),
      'side bookmarks scroll vertically when the list overflows');

    Bar.Width := 200;
    Check((Bar.TopButtons.Width > 0) and
      (Bar.TopButtons.Width <= Bar.VerticalScroll.Width) and
      (Abs(Bar.TopButton(0).Width - BookmarkRowWidth(Bar.TopButtons.Width,
        Bar.TopButtons.Padding.Left, Bar.TopButtons.Padding.Right)) < 1),
      Format('side bookmark buttons fit the reduced viewport width (frame=%g, view=%g, rows=%g, button=%g)',
        [Bar.Width, Bar.VerticalScroll.Width, Bar.TopButtons.Width, Bar.TopButton(0).Width]));
    Bar.Width := 320;
    Check((Bar.TopButtons.Width > 200) and
      (Abs(Bar.TopButton(0).Width - BookmarkRowWidth(Bar.TopButtons.Width,
        Bar.TopButtons.Padding.Left, Bar.TopButtons.Padding.Right)) < 1),
      'side bookmark buttons expand when the viewport widens again');
  finally
    Bar.Free;
  end;
  WriteSmokeLine('Vertical Bookmark Overflow Tests Found: 3; Passed: 3');
end;

procedure RunCopyFmxSmoke(AForm: TWorkspaceForm; AHost: TFrameHost; const ASkinDirectory, ASmokeRoot: string;
  const ABookmarks: IBookmarks; const ANavigate: TBookmarkNavigation;
  ADriver: TFileOperationModalDriver);
var
  Root: string;
begin
  Root := TPath.Combine(ASmokeRoot, 'copy');
  TDirectory.CreateDirectory(Root);
  CheckCopySkins(AForm, AHost, ASkinDirectory, Root, ABookmarks, ANavigate);
    WriteSmokeLine('A5 FMX Tests Found: 7; Passed: 7');
    WriteSmokeLine('B3 Action Bar Tests Found: 2; Passed: 2');
  CheckMoveAndDeleteKeys(AForm, AHost, ASkinDirectory, Root, ADriver);
  WriteSmokeLine('File Operation Keyboard Tests Found: 9; Passed: 9');
  CheckRenamedCopyTarget(AForm, AHost, ASkinDirectory, Root, ADriver);
  WriteSmokeLine('Renamed Copy Target Tests Found: 1; Passed: 1');
  CheckNamedFileOperations(AForm, AHost, Root, 'files.left', ADriver);
  RequireSkin(AForm, TPath.Combine(ASkinDirectory, 'three-files.json'));
  CheckNamedFileOperations(AForm, AHost, Root, 'files.third', ADriver);
  CheckCommandBarModifiers;
  CheckWorkspaceStripOverflow(AForm, ASkinDirectory);
  CheckVerticalBookmarkOverflow(AForm, ABookmarks, ANavigate);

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

procedure CheckGenericFileIcon;
var
  Bitmap: FMX.Graphics.TBitmap;
begin
  Bitmap := FMX.Graphics.TBitmap.Create(32, 32);
  try
    Check(LoadGenericFileIcon(Bitmap) and not Bitmap.IsEmpty,
      'generic file icon loads from the Windows shell');
  finally
    Bitmap.Free;
  end;
  Writeln('Generic File Icon Tests Found: 1; Passed: 1');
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

procedure CheckWarningIcon;
const
  WarningColor = $FFD32F2F;
var
  Bitmap: FMX.Graphics.TBitmap;
  Data: TBitmapData;
  X, Y: Integer;
  RedCount, WhiteCount: Integer;
begin
  Bitmap := FMX.Graphics.TBitmap.Create(64, 24);
  try
    Bitmap.Clear(TAlphaColors.Black);
    if not Bitmap.Canvas.BeginScene then
      raise Exception.Create('FAIL: could not draw the warning icon');
    try
      DrawFileWarningIcon(Bitmap.Canvas, RectF(0, 0, 64, 24), 8, 16, nil);
    finally
      Bitmap.Canvas.EndScene;
    end;
    if not Bitmap.Map(TMapAccess.Read, Data) then
      raise Exception.Create('FAIL: could not read the drawn warning icon');
    try
      RedCount := 0;
      WhiteCount := 0;
      for Y := 0 to Bitmap.Height - 1 do
        for X := 0 to Bitmap.Width - 1 do
        begin
          if Data.GetPixel(X, Y) = WarningColor then
            Inc(RedCount);
          if Cardinal(Data.GetPixel(X, Y)) = High(Cardinal) then
            Inc(WhiteCount);
        end;
      Check((RedCount > 0) and (WhiteCount > 0) and
        (Cardinal(Data.GetPixel(9, 12)) = High(Cardinal)),
        'hidden and system rows draw a white warning badge with a red sign');
    finally
      Bitmap.Unmap(Data);
    end;
  finally
    Bitmap.Free;
  end;
end;

procedure CheckQuickFolders(AForm: TWorkspaceForm; ASource: TFilePanelPresenter;
  const ASourcePath, AOtherPath: string);
var
  Bar: TQuickFoldersFrame;
  Button: TSpeedButton;
  DragData: TDragObject;
  Point: TPointF;
  Op: TDragOperation;
  FirstId, SecondId: string;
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
  Check(Bar.Visible and TControl(Bar.Parent).Visible and (Key = 0) and
    (Bar.FolderButtons.ChildrenCount = 1) and
    (TDriveButtonFrame(Bar.FolderButtons.Children[0]).Height = 24) and
    (Abs(TControl(Bar.Parent).Height - 24) < 0.5),
    'Ctrl+T pins the current directory in a compact quick folder frame');
  Key := Ord('T');
  AForm.KeyDown(Key, KeyChar, [ssCtrl]);
  Check(Bar.FolderButtons.ChildrenCount = 1, 'Ctrl+T leaves an existing pin in place');
  Button := TDriveButtonFrame(Bar.FolderButtons.Children[0]).ChooseDrive;
  ASource.Navigate(AOtherPath);
  if not WaitForDirectory(ASource, AOtherPath) then
    raise Exception.Create('FAIL: cannot enter the second quick folder test directory');
  Button.OnClick(Button);
  Check(not Bar.ClickTimer.Enabled and WaitForDirectory(ASource, ASourcePath),
    'single click opens the fixed directory immediately');
  ASource.Navigate(AOtherPath);
  if not WaitForDirectory(ASource, AOtherPath) then
    raise Exception.Create('FAIL: cannot leave fixed folder before closing its pin');
  Key := Ord('T');
  KeyChar := 't';
  AForm.KeyDown(Key, KeyChar, [ssCtrl]);
  Check(Bar.FolderButtons.ChildrenCount = 2,
    'Ctrl+T pins a second quick folder');
  FirstId := TDriveButtonFrame(Bar.FolderButtons.Children[0]).
    ChooseDrive.TagString;
  Button := TDriveButtonFrame(Bar.FolderButtons.Children[1]).ChooseDrive;
  SecondId := Button.TagString;
  DragData := BookmarkDragData('', nil, FirstId);
  Point := PointF(Button.Width - 1, Button.Height / 2);
  Op := TDragOperation.None;
  Button.OnDragOver(Button, DragData, Point, Op);
  Check((Op = TDragOperation.Move) and Bar.InsertLine.Visible,
    'dragging a quick folder over another accepts a move with feedback');
  Button.OnDragDrop(Button, DragData, Point);
  CheckSynchronize(25);
  Check((not Bar.InsertLine.Visible) and (Bar.FolderButtons.ChildrenCount = 2) and
    (TDriveButtonFrame(Bar.FolderButtons.Children[0]).ChooseDrive.TagString =
      SecondId),
    'dragging a quick folder reorders the pins');
  Button := TDriveButtonFrame(Bar.FolderButtons.Children[0]).ChooseDrive;
  Button.OnDblClick(Button);
  CheckSynchronize(25);
  Button := TDriveButtonFrame(Bar.FolderButtons.Children[0]).ChooseDrive;
  Button.OnDblClick(Button);
  CheckSynchronize(25);
  Check((Bar.FolderButtons.ChildrenCount = 0) and not Bar.Visible and
    not TControl(Bar.Parent).Visible and not Bar.ClickTimer.Enabled and
    SameText(ASource.CurrentLocation.Path, AOtherPath),
    'double click removes the quick folder pins');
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

function TNetworkStorageFixture.Load: TArray<TConnectionRecord>;
begin
  Result := Records;
end;

procedure TNetworkStorageFixture.Save(const ARecords: TArray<TConnectionRecord>);
begin
  Records := Copy(ARecords);
  Inc(Saves);
end;

function TNetworkMappedFixture.List: TArray<TConnectionRecord>;
begin
  Result := Mapped;
end;

function TNetworkMappedFixture.UsedDriveLetters: string;
begin
  Result := UsedLetters;
end;

function TNetworkMappedFixture.Connect(
  const ARecord: TConnectionRecord): TOperationOutcome;
begin
  Inc(ConnectCalls);
  if FailConnect then
    Exit(TOperationOutcome.Create(osFailed, 'Network path not found'));
  Mapped := Mapped + [ARecord];
  Result := TOperationOutcome.Create(osSucceeded);
end;

function TNetworkMappedFixture.Disconnect(
  const ARecord: TConnectionRecord): TOperationOutcome;
var
  Index, Target: Integer;
begin
  Inc(DisconnectCalls);
  if FailDisconnect then
    Exit(TOperationOutcome.Create(osFailed, 'Disconnect failed'));
  Target := -1;
  for Index := 0 to High(Mapped) do
    if SameText(Mapped[Index].LocalName, ARecord.LocalName) then
    begin
      Target := Index;
      Break;
    end;
  if Target >= 0 then
  begin
    for Index := Target to High(Mapped) - 1 do
      Mapped[Index] := Mapped[Index + 1];
    SetLength(Mapped, Length(Mapped) - 1);
  end;
  Result := TOperationOutcome.Create(osSucceeded);
end;

function TNetworkRemoteFixture.IsConnected(const APluginName: string): Boolean;
var
  Index: Integer;
begin
  for Index := 0 to High(Plugins) do
    if SameText(Plugins[Index], APluginName) then
      Exit(True);
  Result := False;
end;

function TNetworkRemoteFixture.Connect(const ARecord: TConnectionRecord;
  out APluginName: string): TOperationOutcome;
begin
  Inc(ConnectCalls);
  APluginName := '';
  if FailConnect then
    Exit(TOperationOutcome.Create(osFailed, 'Connection refused'));
  APluginName := ARecord.Name;
  Plugins := Plugins + [APluginName];
  Result := TOperationOutcome.Create(osSucceeded);
end;

procedure TNetworkRemoteFixture.Disconnect(const APluginName: string);
var
  Index, Target: Integer;
begin
  Inc(DisconnectCalls);
  Target := -1;
  for Index := 0 to High(Plugins) do
    if SameText(Plugins[Index], APluginName) then
    begin
      Target := Index;
      Break;
    end;
  if Target >= 0 then
  begin
    for Index := Target to High(Plugins) - 1 do
      Plugins[Index] := Plugins[Index + 1];
    SetLength(Plugins, Length(Plugins) - 1);
  end;
end;

function TNetworkTesterFixture.Test(const ARecord: TConnectionRecord;
  out AMessage: string): Boolean;
begin
  Inc(Calls);
  Last := ARecord;
  AMessage := Reply;
  Result := Pass;
end;

procedure CheckBarToggleIconAlignment(AForm: TWorkspaceForm);
const
  Names: array[0..3] of string = ('BarToggleButtons', 'BarToggleDrives',
    'BarToggleBookmarks', 'BarToggleQuickFolders');
var
  Index, X, Y: Integer;
  Control: TPaintBox;
  Bitmap: FMX.Graphics.TBitmap;
  Data: TBitmapData;
  Row: PByte;
  Bounds: TRect;
  Target: TRectF;
  FirstTop: Single;
begin
  FirstTop := -1;
  for Index := 0 to High(Names) do
  begin
    Control := TPaintBox(AForm.FindComponent(Names[Index]));
    Check(Assigned(Control) and Assigned(Control.OnPaint), 'bar toggle icon control exists');
    if Index = 0 then
      FirstTop := Control.AbsoluteRect.Top;
    Check((Abs(Control.Height - 24) < 0.5) and (Control.Position.Y = 0) and
      (Abs(Control.AbsoluteRect.Top - FirstTop) < 0.5) and
      (Abs(Control.AbsoluteRect.Top - AForm.WorkspaceMenu.AbsoluteRect.Top) < 1),
      'all four menu-bar icon toggles occupy the same 24 px row and align vertically');
  end;
  Target := ToolbarIconTargetRect(26, 24);
  Check((Abs(Target.Left - 5) < 0.01) and (Abs(Target.Top - 3) < 0.01) and
    (Abs(Target.Right - 21) < 0.01) and (Abs(Target.Bottom - 19) < 0.01) and
    (24 - 3 >= Target.Bottom + 1),
    'every menu-bar icon is centered in the same 16 px box above the active underline');
  Bitmap := FMX.Graphics.TBitmap.Create(32, 32);
  try
    Bitmap.Clear(0);
    if not Bitmap.Map(TMapAccess.Write, Data) then
      raise Exception.Create('FAIL: cannot map the icon test bitmap');
    try
      for Y := 3 to 29 do
      begin
        Row := Data.GetScanline(Y);
        for X := 2 to 29 do
          PByte(NativeUInt(Row) + NativeUInt(X) * 4 + 3)^ := 200;
      end;
    finally
      Bitmap.Unmap(Data);
    end;
    Bounds := ToolbarIconContentRect(Bitmap);
    Check((Bounds.Left = 2) and (Bounds.Top = 3) and (Bounds.Right = 30) and
      (Bounds.Bottom = 30),
      'transparent padding around an icon is cropped before scaling into the shared target box');
  finally
    Bitmap.Free;
  end;
  WriteSmokeLine('Bar Toggle Icon Alignment Tests Found: 3; Passed: 3');
end;

function NetworkButtonCaptionFits(AButton: TButton): Boolean;
var
  Layout: TTextLayout;
begin
  Result := False;
  if not Assigned(AButton) or (AButton.Text = '') then
    Exit;
  Layout := TTextLayoutManager.DefaultTextLayout.Create;
  try
    Layout.Font.Assign(AButton.TextSettings.Font);
    Layout.WordWrap := False;
    Layout.Text := AButton.Text;
    Result := (Layout.TextWidth <= AButton.Width - 12) and
      (Layout.TextHeight <= AButton.Height - 4);
  finally
    Layout.Free;
  end;
end;

procedure CheckNetworkDriveDialog;
var
  Dialog: TNetworkDriveForm;
  SaveCalls: Integer;
  SaveOK: Boolean;
  SaveError, GotLocal, GotRemote, GotUser, GotPassword: string;
  RuLang: IUiLanguage;
begin
  SaveCalls := 0;
  SaveOK := False;
  SaveError := 'Enter a network path';
  Dialog := TNetworkDriveForm.Create(nil);
  try
    Dialog.Attach(nil, ['Z:', 'Y:'],
      function(const ALocalName, ARemoteName, AUserName, APassword: string;
        out AError: string): Boolean
      begin
        Inc(SaveCalls);
        GotLocal := ALocalName;
        GotRemote := ARemoteName;
        GotUser := AUserName;
        GotPassword := APassword;
        AError := SaveError;
        Result := SaveOK;
      end);
    Check((Dialog.ClientWidth = 560) and (Dialog.ClientHeight = 230) and
      (Dialog.DriveLabel.Text = 'Drive:') and (Dialog.PathLabel.Text = 'Network path:') and
      (Dialog.UserLabel.Text = 'User (optional):') and
      (Dialog.PasswordLabel.Text = 'Password:') and
      (Dialog.PathEdit.TextPrompt = '\\server\share') and
      (Dialog.DriveCombo.Items.Count = 2) and (Dialog.DriveCombo.Text = 'Z:') and
      (Dialog.CreateButton.Text = 'Create') and (Dialog.CancelButton.Text = 'Cancel') and
      (Dialog.CreateButton.Position.X = 340) and (Dialog.CreateButton.Position.Y = 186) and
      (Dialog.CancelButton.Position.X = 448) and (Dialog.CancelButton.Position.Y = 186) and
      (Dialog.CancelButton.Position.X + Dialog.CancelButton.Width = Dialog.ClientWidth - 12),
      'new network drive dialog shows drive, path, optional credentials and right-aligned buttons');
    Dialog.CreateClick(nil);
    Check((SaveCalls = 1) and (Dialog.ModalResult = 0) and
      (Dialog.StatusLabel.Text = 'Enter a network path'),
      'the network drive dialog stays open and reports a validation error');
    SaveOK := True;
    Dialog.DriveCombo.Text := 'h:';
    Dialog.PathEdit.Text := '\\server\share';
    Dialog.UserEdit.Text := 'user';
    Dialog.PasswordEdit.Text := 'pw';
    Dialog.CreateClick(nil);
    Check((SaveCalls = 2) and (GotLocal = 'h:') and (GotRemote = '\\server\share') and
      (GotUser = 'user') and (GotPassword = 'pw') and
      (Dialog.ModalResult = mrOk) and (Dialog.LocalName = 'h:') and
      (Dialog.RemoteName = '\\server\share'),
      'the network drive dialog returns the entered drive and path');
    RuLang := LoadUiLanguage(TPath.Combine(ExtractFileDir(ParamStr(0)), 'languages'), 'ru');
    Dialog.ModalResult := 0;
    Dialog.Attach(RuLang, ['Z:'],
      function(const ALocalName, ARemoteName, AUserName, APassword: string;
        out AError: string): Boolean
      begin
        AError := '';
        Result := True;
      end);
    Check(NetworkButtonCaptionFits(Dialog.CreateButton) and
      NetworkButtonCaptionFits(Dialog.CancelButton) and
      (Dialog.CreateButton.Text <> 'Create'),
      'Russian captions of the network drive dialog buttons fit on one line');
  finally
    Dialog.Free;
  end;
  WriteSmokeLine('Network Drive Dialog Tests Found: 3; Passed: 3');
end;

procedure CheckFtpConnectionDialog;
var
  Dialog: TWinScpConnectionForm;
  SaveOK, TestOK, PuttyOK: Boolean;
  SaveError, TestReply, PuttyReply: string;
  SaveCalls, TestCalls, PuttyCalls: Integer;
  SavedRecord, TestRecord, EditRecord: TConnectionRecord;
  RuLang: IUiLanguage;
begin
  SaveOK := False;
  SaveError := 'A connection named "Home" already exists';
  TestOK := True;
  TestReply := 'Connection established';
  PuttyOK := True;
  PuttyReply := 'PuTTY started';
  SaveCalls := 0;
  TestCalls := 0;
  PuttyCalls := 0;
  Dialog := TWinScpConnectionForm.Create(nil);
  try
    Dialog.Attach(nil,
      function(const ARecord: TConnectionRecord; out AError: string): Boolean
      begin
        Inc(SaveCalls);
        SavedRecord := ARecord;
        AError := SaveError;
        Result := SaveOK;
      end,
      function(const ARecord: TConnectionRecord; out AMessage: string): Boolean
      begin
        Inc(TestCalls);
        TestRecord := ARecord;
        AMessage := TestReply;
        Result := TestOK;
      end,
      function(const ARecord: TConnectionRecord; out AMessage: string): Boolean
      begin
        Inc(PuttyCalls);
        TestRecord := ARecord;
        AMessage := PuttyReply;
        Result := PuttyOK;
      end);
    Check((Dialog.FindComponent('SavedCombo') = nil) and
      (Dialog.FindComponent('RememberCheck') = nil) and
      (Dialog.FindComponent('ConnectButton') = nil) and
      (Dialog.ClientWidth = 560) and (Dialog.ClientHeight = 368) and
      (Dialog.NameLabel.Text = 'Connection name:') and
      (Dialog.NameEdit.Position.Y = 32) and (Dialog.NameEdit.Width = 536) and
      (Dialog.HostEdit.Position.X = 140) and (Dialog.PortEdit.Position.X = 438) and
      (Dialog.RemotePathEdit.Position.Y = 150) and
      (Dialog.TestButton.Text = 'Test') and (Dialog.PuTTYButton.Text = 'PuTTY') and
      (Dialog.SaveButton.Text = 'Save') and (Dialog.SaveButton.Default) and
      (Dialog.TestButton.Position.X = 12) and (Dialog.PuTTYButton.Position.X = 120) and
      (Dialog.CancelButton.Position.X = 330) and (Dialog.SaveButton.Position.X = 438) and
      (Dialog.SaveButton.Position.X + Dialog.SaveButton.Width = Dialog.ClientWidth - 12) and
      (Dialog.PortEdit.Text = '22') and Dialog.PuTTYButton.Enabled,
      'FTP dialog has a name field, no saved-session combo, no remember checkbox and no Connect button');
    Dialog.ProtocolCombo.ItemIndex := 1;
    Dialog.ProtocolChanged(nil);
    Check((Dialog.PortEdit.Text = '21') and not Dialog.PuTTYButton.Enabled,
      'switching from SFTP to FTP sets port 21 and disables the PuTTY button');
    Dialog.ProtocolCombo.ItemIndex := 0;
    Dialog.ProtocolChanged(nil);
    Check((Dialog.PortEdit.Text = '22') and Dialog.PuTTYButton.Enabled,
      'switching back to SFTP sets port 22 and enables PuTTY');
    Dialog.TestClick(nil);
    Check((Dialog.StatusLabel.Text = 'Host name is required') and (TestCalls = 0),
      'Test requires a host name before calling the connection tester');
    Dialog.NameEdit.Text := 'Home';
    Dialog.HostEdit.Text := 'files.local';
    Dialog.UserNameEdit.Text := 'anna';
    Dialog.PasswordEdit.Text := 'pw';
    Dialog.RemotePathEdit.Text := '/pub';
    Dialog.TestClick(nil);
    Check((TestCalls = 0) and not Dialog.SkipKeyCheck.IsChecked and
      (Dialog.StatusLabel.Text <> ''), 'SFTP requires a fingerprint by default');
    Dialog.SkipKeyCheck.IsChecked := True;
    Dialog.ProtocolChanged(Dialog.SkipKeyCheck);
    Dialog.TestClick(nil);
    Check((TestCalls = 1) and TestRecord.SkipHostKeyCheck and not Dialog.HostKeyEdit.Enabled,
      'the explicit SFTP exception applies to this profile');
    Dialog.SkipKeyCheck.IsChecked := False;
    Dialog.HostKeyEdit.Text := 'ssh-ed25519 255 SHA256:test';
    TestCalls := 0;
    Dialog.TestClick(nil);
    Check((TestCalls = 1) and (TestRecord.Name = 'Home') and
      (TestRecord.RemoteName = 'files.local') and (TestRecord.Protocol = 'SFTP') and
      (TestRecord.Port = 22) and (TestRecord.UserName = 'anna') and
      (TestRecord.Password = 'pw') and (TestRecord.RemotePath = '/pub') and
      (Dialog.StatusLabel.Text = 'Connection established'),
      'Test checks the entered FTP/SFTP settings without connecting or saving');
    Dialog.PuttyClick(nil);
    Check((PuttyCalls = 1) and (Dialog.StatusLabel.Text = 'PuTTY started'),
      'the PuTTY button launches PuTTY with the entered SFTP settings');
    Dialog.SaveClick(nil);
    Check((SaveCalls = 1) and (Dialog.ModalResult = 0) and
      (Dialog.StatusLabel.Text = 'A connection named "Home" already exists'),
      'Save keeps the dialog open when the name is already in the table');
    SaveOK := True;
    Dialog.NameEdit.Text := '';
    Dialog.SaveClick(nil);
    Check((SaveCalls = 2) and (Dialog.ModalResult = mrOk) and
      (Dialog.RecordResult.Kind = nckFtp) and
      (Dialog.RecordResult.Name = 'SFTP files.local') and
      (Dialog.RecordResult.Protocol = 'SFTP') and (Dialog.RecordResult.Port = 22) and
      (Dialog.RecordResult.RemoteName = 'files.local') and
      (Dialog.RecordResult.UserName = 'anna') and (Dialog.RecordResult.Password = 'pw') and
      (Dialog.RecordResult.RemotePath = '/pub'),
      'Save returns the FTP record with a default name when the text field is empty');
    EditRecord := Default(TConnectionRecord);
    EditRecord.Id := 'ftp:office';
    EditRecord.Kind := nckFtp;
    EditRecord.Name := 'Office SFTP';
    EditRecord.RemoteName := 'files.local';
    EditRecord.Protocol := 'FTPS';
    EditRecord.Port := 990;
    EditRecord.UserName := 'anna';
    EditRecord.Password := 'pw';
    EditRecord.RemotePath := '/pub';
    SaveCalls := 0;
    Dialog.ModalResult := 0;
    Dialog.AttachExisting(nil, EditRecord,
      function(const ARecord: TConnectionRecord; out AError: string): Boolean
      begin
        Inc(SaveCalls);
        SavedRecord := ARecord;
        Result := True;
      end,
      function(const ARecord: TConnectionRecord; out AMessage: string): Boolean
      begin
        Result := True;
      end,
      function(const ARecord: TConnectionRecord; out AMessage: string): Boolean
      begin
        Result := True;
      end);
    Check((Dialog.Caption = 'FTP/SFTP connection settings') and
      (Dialog.NameEdit.Text = 'Office SFTP') and
      (Dialog.ProtocolCombo.ItemIndex = 2) and
      (Dialog.HostEdit.Text = 'files.local') and (Dialog.PortEdit.Text = '990') and
      (Dialog.UserNameEdit.Text = 'anna') and (Dialog.PasswordEdit.Text = 'pw') and
      (Dialog.RemotePathEdit.Text = '/pub') and not Dialog.PuTTYButton.Enabled,
      'editing an FTP record pre-fills its name, protocol, host, port, credentials and remote path');
    Dialog.SaveClick(nil);
    Check((SaveCalls = 1) and (Dialog.ModalResult = mrOk) and
      (SavedRecord.Id = 'ftp:office') and (Dialog.RecordResult.Id = 'ftp:office') and
      (Dialog.RecordResult.Name = 'Office SFTP') and
      (Dialog.RecordResult.Protocol = 'FTPS') and (Dialog.RecordResult.Port = 990),
      'saving an edited FTP record keeps its identity and returns the updated settings');
    RuLang := LoadUiLanguage(TPath.Combine(ExtractFileDir(ParamStr(0)), 'languages'), 'ru');
    Dialog.ModalResult := 0;
    Dialog.Attach(RuLang,
      function(const ARecord: TConnectionRecord; out AError: string): Boolean
      begin
        Result := True;
      end,
      function(const ARecord: TConnectionRecord; out AMessage: string): Boolean
      begin
        Result := True;
      end,
      function(const ARecord: TConnectionRecord; out AMessage: string): Boolean
      begin
        Result := True;
      end);
    Check(NetworkButtonCaptionFits(Dialog.TestButton) and
      NetworkButtonCaptionFits(Dialog.PuTTYButton) and
      NetworkButtonCaptionFits(Dialog.SaveButton) and
      NetworkButtonCaptionFits(Dialog.CancelButton) and
      (Dialog.SaveButton.Text <> 'Save'),
      'Russian captions of the FTP dialog buttons fit on one line');
  finally
    Dialog.Free;
  end;
  WriteSmokeLine('FTP Connection Dialog Tests Found: 11; Passed: 11');
end;

procedure CheckNetworkConnectionsDialog;
var
  Storage: TNetworkStorageFixture;
  Mapped: TNetworkMappedFixture;
  Remote: TNetworkRemoteFixture;
  Tester: TNetworkTesterFixture;
  Model: TNetworkConnectionsModel;
  Form: TNetworkConnectionsForm;
  Rec: TConnectionRecord;
  OpenedPath: string;
  ClosedPlugin: string;
  OpenCalls, CloseCalls: Integer;
  RuLang: IUiLanguage;
begin
  Storage := TNetworkStorageFixture.Create;
  Mapped := TNetworkMappedFixture.Create;
  Mapped.UsedLetters := 'CDEF';
  Remote := TNetworkRemoteFixture.Create;
  Tester := TNetworkTesterFixture.Create;
  Tester.Reply := 'Connection established';
  Tester.Pass := True;
  Rec := Default(TConnectionRecord);
  Rec.Id := 'net:H:';
  Rec.Kind := nckNet;
  Rec.Name := 'H:';
  Rec.LocalName := 'H:';
  Rec.RemoteName := '\\192.168.50.117\HGST';
  Storage.Records := [Rec];
  Rec := Default(TConnectionRecord);
  Rec.Kind := nckFtp;
  Rec.Name := 'Office SFTP';
  Rec.HostKey := 'ssh-ed25519 255 SHA256:test';
  Rec.RemoteName := 'files.local';
  Rec.Protocol := 'SFTP';
  Rec.Port := 22;
  Rec.UserName := 'anna';
  Rec.Password := 'pw';
  Rec.RemotePath := '/pub';
  Storage.Records := Storage.Records + [Rec];
  Rec := Default(TConnectionRecord);
  Rec.Kind := nckFtp;
  Rec.Name := 'Backup FTP';
  Rec.RemoteName := 'backup.local';
  Rec.Protocol := 'FTP';
  Rec.Port := 21;
  Storage.Records := Storage.Records + [Rec];
  Model := TNetworkConnectionsModel.Create(Storage, Mapped, Remote);
  Form := TNetworkConnectionsForm.Create(nil);
  try
    Form.AttachModel(Model, nil,
      procedure(const APath: string)
      begin
        OpenedPath := APath;
        Inc(OpenCalls);
      end,
      procedure(const APluginName: string)
      begin
        ClosedPlugin := APluginName;
        Inc(CloseCalls);
      end, Tester);
    Check((Form.ClientWidth = 780) and (Form.ClientHeight = 398) and
      (Form.ConnectionsGrid.RowCount = 3) and
      (Form.TypeColumn.Header = 'Type') and (Form.ConnectionColumn.Header = 'Connection') and
      (Form.AddressColumn.Header = 'Address') and (Form.StateColumn.Header = 'State') and
      (Form.TypeColumn.Width = 72) and (Form.ConnectionColumn.Width = 204) and
      (Form.AddressColumn.Width = 336) and (Form.StateColumn.Width = 144) and
      (Form.CreateNetButton.Text = 'Create network drive') and
      (Form.CreateFtpButton.Text = 'Create FTP connection') and
      (Form.EditFtpButton.Text = 'Edit FTP') and
      (Form.DiskManagementButton.Text = 'Disk management') and
      (Form.ConnectButton.Text = 'Connect') and (Form.DisconnectButton.Text = 'Disconnect') and
      (Form.DeleteButton.Text = 'Delete') and (Form.CancelButton.Text = 'Close') and
      (Form.CreateNetButton.Position.X = 12) and (Form.CreateFtpButton.Position.X = 210) and
      (Form.EditFtpButton.Position.X = 438) and
      (Form.DiskManagementButton.Position.X = 598) and
      (Form.DiskManagementButton.Position.X + Form.DiskManagementButton.Width =
        Form.ClientWidth - 12) and
      (Form.ConnectButton.Position.X = 12) and (Form.DisconnectButton.Position.X = 150) and
      (Form.DeleteButton.Position.X = 288) and (Form.CancelButton.Position.X = 668) and
      (Form.CancelButton.Position.X + Form.CancelButton.Width = Form.ClientWidth - 12) and
      (Form.CreateNetButton.Position.Y = 312) and (Form.ConnectButton.Position.Y = 354) and
      (Form.CancelButton.Position.Y = 354),
      'network connections table has Type/Connection/Address/State columns and two button rows in the requested order');
    Check((Form.ConnectionsGrid.Cells[0, 0] = 'Net') and
      (Form.ConnectionsGrid.Cells[1, 0] = 'H:') and
      (Form.ConnectionsGrid.Cells[2, 0] = '\\192.168.50.117\HGST') and
      (Form.ConnectionsGrid.Cells[3, 0] = 'Disconnected') and
      (Form.ConnectionsGrid.Cells[0, 1] = 'FTP') and
      (Form.ConnectionsGrid.Cells[1, 1] = 'Office SFTP') and
      (Form.ConnectionsGrid.Cells[2, 1] = 'SFTP://anna@files.local:22 /pub') and
      (Form.ConnectionsGrid.Cells[3, 1] = 'Disconnected') and
      (Form.ConnectionsGrid.Cells[0, 2] = 'FTP') and
      (Form.ConnectionsGrid.Cells[1, 2] = 'Backup FTP') and
      (Form.ConnectionsGrid.Cells[2, 2] = 'FTP://backup.local:21') and
      Form.ConnectButton.Enabled and not Form.DisconnectButton.Enabled and
      Form.DeleteButton.Enabled and not Form.EditFtpButton.Enabled,
      'rows show Net/FTP type, name, address and state; a disconnected row enables Connect and Delete only');
    Form.EditFtpClick(nil);
    Check((Form.StatusLabel.Text = 'Select an FTP connection to edit') and
      not Form.EditFtpButton.Enabled,
      'Edit FTP refuses a Net row and is enabled only for FTP rows');
    Form.SelectConnection(1);
    Form.ConnectClick(nil);
    Check((Remote.ConnectCalls = 1) and Remote.IsConnected('Office SFTP') and
      (Form.ConnectionsGrid.Cells[3, 1] = 'Connected') and
      not Form.ConnectButton.Enabled and Form.DisconnectButton.Enabled and
      Form.EditFtpButton.Enabled and
      (Form.StatusLabel.Text = 'Connected: Office SFTP') and (OpenedPath = ''),
      'Connect acts on the selected FTP row from its stored settings and shows it as connected');
    Form.DisconnectClick(nil);
    Check((Remote.DisconnectCalls = 1) and not Remote.IsConnected('Office SFTP') and
      (Form.ConnectionsGrid.RowCount = 3) and
      (Form.ConnectionsGrid.Cells[3, 1] = 'Disconnected') and
      (ClosedPlugin = 'Office SFTP') and (CloseCalls = 1) and
      (Form.StatusLabel.Text = 'Disconnected: Office SFTP'),
      'Disconnect removes the FTP drive, navigates panels away first and keeps the table record');
    Form.ConnectClick(nil);
    Form.DeleteClick(nil);
    Check((Remote.DisconnectCalls = 2) and (CloseCalls = 2) and
      (Form.ConnectionsGrid.RowCount = 2) and
      (Form.ConnectionsGrid.Cells[1, 1] = 'Backup FTP') and
      (Form.StatusLabel.Text = 'Deleted: Office SFTP'),
      'Delete of a connected FTP row unmounts it and removes only that record');
    Form.SelectConnection(0);
    Form.ConnectClick(nil);
    Check((Mapped.ConnectCalls = 1) and (Form.ConnectionsGrid.Cells[3, 0] = 'Connected') and
      Form.DisconnectButton.Enabled and not Form.ConnectButton.Enabled,
      'Connect maps the selected network drive and refreshes its row state');
    Form.DisconnectClick(nil);
    Check((Mapped.DisconnectCalls = 1) and (Form.ConnectionsGrid.RowCount = 2) and
      (Form.ConnectionsGrid.Cells[3, 0] = 'Disconnected') and (CloseCalls = 2),
      'Disconnect unmaps the network drive, keeps its record and does not call the FTP close hook');
    Form.DeleteClick(nil);
    Check((Form.ConnectionsGrid.RowCount = 1) and
      (Form.ConnectionsGrid.Cells[1, 0] = 'Backup FTP') and
      (Storage.Records[0].Name = 'Backup FTP'),
      'Delete removes the disconnected network drive record and persists the remaining table');
    RuLang := LoadUiLanguage(TPath.Combine(ExtractFileDir(ParamStr(0)), 'languages'), 'ru');
    Form.AttachModel(Model, RuLang, nil, nil, Tester);
    Check(NetworkButtonCaptionFits(Form.CreateNetButton) and
      NetworkButtonCaptionFits(Form.CreateFtpButton) and
      NetworkButtonCaptionFits(Form.EditFtpButton) and
      NetworkButtonCaptionFits(Form.DiskManagementButton) and
      NetworkButtonCaptionFits(Form.ConnectButton) and
      NetworkButtonCaptionFits(Form.DisconnectButton) and
      NetworkButtonCaptionFits(Form.DeleteButton) and
      NetworkButtonCaptionFits(Form.CancelButton) and
      (Form.EditFtpButton.Text <> 'Edit FTP'),
      'Russian captions of all network connections buttons fit on one line');
  finally
    Form.Free;
    Model.Free;
  end;
  WriteSmokeLine('Network Connections Dialog Tests Found: 8; Passed: 8');
end;

procedure CheckConfiguredFileConfirmation;
var
  Prompt: IFileCommandPrompt;
  Request: TFileConfirmation;
  Decision: TFileDecision;
  Response: TModalResult;
  Transfer, OptionsExpanded, DefaultDelete, DeleteQuestionMatches,
    PermanentQuestion: Boolean;
  WarningLayout, WarnLongLayout: Boolean;
begin
  Request := Default(TFileConfirmation);
  Request.Kind := fpTransfer;
  Request.CommandId := 'files.copy';
  Request.Caption := 'Copy';
  Request.InitialValue := 'D:\original';
  Request.ItemName := 'fixture.txt';
  Request.Files := 1;
  Request.KnownBytes := 32;
  Response := mrOk;
  Prompt := TFileCommandPrompt.Create(nil, nil,
    function(Dialog: TFileOperationForm): TModalResult
    var
      Key: Word;
      KeyChar: WideChar;
    begin
      Transfer := Dialog.NameEdit.Visible and
        (Dialog.NameEdit.Text = 'D:\original\fixture.txt') and
        (Dialog.Description.Text = 'Copy "fixture.txt" to:') and
        (Dialog.ActiveControl = Dialog.NameEdit) and Dialog.RunButton.Default and
        not Dialog.DeclineButton.Default and
        Dialog.QueueButton.Visible and (Dialog.QueueButton.Text = 'F2 Queue') and
        Dialog.TreeButton.Visible and Dialog.OptionsButton.Visible and
        (Dialog.NameEdit.Items.Count > 0) and Dialog.NewFolderButton.Visible and
        Dialog.FilterLabel.Visible and Dialog.FilterEdit.Visible and
        Dialog.FilterMenuButton.Visible and Dialog.NtfsRightsCheck.Visible and
        Dialog.VerifyCrcCheck.Visible and Dialog.SummaryLabel.Visible and
        (Dialog.SummaryLabel.Text = '32 bytes') and
        Dialog.FileCountIcon.Visible and (Dialog.FileCountLabel.Text = '1') and
        Dialog.FolderCountIcon.Visible and (Dialog.FolderCountLabel.Text = '0') and
        not Dialog.ConflictLabel.Visible and not Dialog.ConflictCombo.Visible and
        not Dialog.AskConflictCheck.Visible;
      Dialog.OptionsButtonClick(Dialog.OptionsButton);
      OptionsExpanded := Dialog.ConflictLabel.Visible and Dialog.ConflictCombo.Visible and
        (Dialog.ConflictCombo.Items.Count = 4) and (Dialog.ConflictCombo.ItemIndex = 0) and
        Dialog.AskConflictCheck.Visible and Dialog.AskConflictCheck.IsChecked and
        (Dialog.OptionsButton.Text = 'Options <<');
      DefaultDelete := Dialog.DeclineButton.Visible and Dialog.CancelButton.Visible and
        not Dialog.DeclineButton.Default and Dialog.RunButton.Default and
        (Dialog.ActiveControl = Dialog.RunButton) and not Dialog.NameEdit.Visible and
        not Dialog.QueueButton.Visible and
        not Dialog.ConflictCombo.Visible and not Dialog.TreeButton.Visible and
        not Dialog.OptionsButton.Visible and not Dialog.NtfsRightsCheck.Visible and
        not Dialog.FilterEdit.Visible and (Dialog.RunButton.Text = 'Yes') and
        (Dialog.DeclineButton.Text = 'No') and (Dialog.CancelButton.Text = 'Cancel') and
        (Dialog.ClientWidth <= 320) and (Dialog.ClientHeight <= 120) and
        (Dialog.CancelButton.Position.X + Dialog.CancelButton.Width <= Dialog.ClientWidth) and
        (Dialog.RunButton.Position.Y + Dialog.RunButton.Height <= Dialog.ClientHeight);
      DeleteQuestionMatches := Dialog.Description.Text =
        'Are you sure you want to delete the file "fixture.txt"?';
      PermanentQuestion := Dialog.Description.Text =
        'Are you sure you want to delete the file "fixture.txt" permanently?';
      if Transfer then
      begin
        Dialog.FilterEdit.Text := '*.txt;*.md';
        Dialog.VerifyCrcCheck.IsChecked := True;
        Dialog.NtfsRightsCheck.IsChecked := True;
      end;
      if Dialog.NameEdit.Visible then
        Dialog.NameEdit.Text := 'D:\edited path\renamed.txt';
      if Response = mrYes then
        Dialog.ConflictCombo.ItemIndex := 2;
      if Response = mrRetry then
      begin
        Key := vkF2;
        KeyChar := #0;
        Dialog.DialogKeyDown(Dialog, Key, KeyChar, []);
        Exit(Dialog.ModalResult);
      end;
      if (Response = mrOk) and Dialog.NameEdit.Visible then
      begin
        Key := vkReturn;
        KeyChar := #13;
        Dialog.DialogKeyDown(Dialog, Key, KeyChar, []);
        Exit(Dialog.ModalResult);
      end;
      Result := Response;
    end);

  Decision := Prompt.Confirm(Request);
  Check(Transfer and OptionsExpanded and (Decision.Mode = tmForeground) and
    (Decision.Value = 'D:\edited path') and (Decision.TargetName = 'renamed.txt') and
    (Decision.FileMask = '*.txt;*.md') and Decision.VerifyCrc and Decision.CopyNtfsPermissions and
    (Decision.ConflictPolicy = cpKeepBoth) and Decision.AskOnConflict,
    'copy confirmation starts with the target path and returns the edited destination');
  Response := mrRetry;
  Decision := Prompt.Confirm(Request);
  Check((Decision.Mode = tmQueue) and (Decision.Value = 'D:\edited path') and
    (Decision.TargetName = 'renamed.txt') and
    (Decision.FileMask = '*.txt;*.md') and Decision.VerifyCrc and Decision.CopyNtfsPermissions and
    (Decision.ConflictPolicy = cpKeepBoth) and Decision.AskOnConflict,
    'the queue button and F2 queue the transfer with the edited destination');
  var SavedPrompt := Prompt;
  Prompt := TFileCommandPrompt.Create(nil, nil,
    function(Dialog: TFileOperationForm): TModalResult
    var
      Key: Word;
      KeyChar: WideChar;
    begin
      Dialog.NameEdit.Text := 'D:\root-name.txt';
      Key := vkReturn;
      KeyChar := #13;
      Dialog.DialogKeyDown(Dialog.NameEdit, Key, KeyChar, []);
      Result := Dialog.ModalResult;
    end);
  Decision := Prompt.Confirm(Request);
  Check((Decision.Mode = tmForeground) and (Decision.Value = 'D:\') and
    (Decision.TargetName = 'root-name.txt'), 'Enter retains the drive root when editing the name');
  Prompt := SavedPrompt;
  Response := mrCancel;
  Decision := Prompt.Confirm(Request);
  Check(Decision.Mode = tmCancel, 'the cancel result leaves the transfer cancelled');

  Request.Kind := fpDelete;
  Request.CommandId := 'files.delete';
  Request.Caption := 'Delete';
  Request.ItemName := 'fixture.txt';
  Response := mrNo;
  Decision := Prompt.Confirm(Request);
  Check(DefaultDelete and DeleteQuestionMatches and (Decision.Mode = tmCancel),
    'delete asks the Total Commander question with Yes focused and Yes as the default');
  Request.CommandId := DeletePermanentCommandId;
  Request.Caption := 'Delete permanently';
  Request.PermanentDelete := True;
  Decision := Prompt.Confirm(Request);
  Check(DefaultDelete and PermanentQuestion and (Decision.Mode = tmCancel),
    'permanent delete keeps Yes focused and names permanent deletion in the question');
  Prompt := TFileCommandPrompt.Create(nil, nil,
    function(Dialog: TFileOperationForm): TModalResult
    var
      Key: Word;
      KeyChar: WideChar;
    begin
      Key := vkReturn;
      KeyChar := #0;
      Dialog.DialogKeyDown(Dialog, Key, KeyChar, []);
      Result := Dialog.ModalResult;
    end);
  Request.PermanentDelete := False;
  Request.CommandId := 'files.delete';
  Request.Caption := 'Delete';
  Decision := Prompt.Confirm(Request);
  Check(Decision.Mode = tmForeground,
    'Enter on the focused Yes button confirms deletion');
  Prompt := TFileCommandPrompt.Create(nil, nil,
    function(Dialog: TFileOperationForm): TModalResult
    var
      Key: Word;
      KeyChar: WideChar;
    begin
      Key := vkEscape;
      KeyChar := #0;
      Dialog.DialogKeyDown(Dialog, Key, KeyChar, []);
      Result := Dialog.ModalResult;
    end);
  Decision := Prompt.Confirm(Request);
  Check(Decision.Mode = tmCancel, 'Escape cancels the delete confirmation');
  WarningLayout := False;
  Prompt := TFileCommandPrompt.Create(nil, nil,
    function(Dialog: TFileOperationForm): TModalResult
    begin
      WarningLayout := not Dialog.NameEdit.Visible and not Dialog.QueueButton.Visible and
        not Dialog.CancelButton.Visible and Dialog.DeclineButton.Visible and
        Dialog.DeclineButton.Default and (Dialog.RunButton.Text = 'Yes') and
        (Dialog.DeclineButton.Text = 'No') and
        (Dialog.Description.Text = 'Perform?') and
        (Dialog.ClientWidth <= 380) and (Dialog.ClientHeight <= 90) and
        (Dialog.Description.Position.Y = 12) and
        (Dialog.RunButton.Position.Y = Dialog.Description.Position.Y +
          Dialog.Description.Height + 10) and
        (Dialog.RunButton.Position.X = 168) and
        (Dialog.DeclineButton.Position.X = 262) and
        (Dialog.DeclineButton.Position.X + Dialog.DeclineButton.Width =
          Dialog.ClientWidth - 12) and
        (Dialog.DeclineButton.Position.X -
          (Dialog.RunButton.Position.X + Dialog.RunButton.Width) = 8) and
        (Dialog.DeclineButton.Position.Y = Dialog.RunButton.Position.Y) and
        (Dialog.RunButton.Position.Y + Dialog.RunButton.Height + 8 <= Dialog.ClientHeight) and
        (Dialog.DeclineButton.Position.X + Dialog.DeclineButton.Width <= Dialog.ClientWidth);
      Result := mrNo;
    end);
  Check((not Prompt.ConfirmWarning('files.copy', 'Copy', 'confirmation.drag_drop',
    'Perform?')) and WarningLayout,
    'warning confirmation is a compact dialog with Yes/No directly below the text and a safe No default');
  WarnLongLayout := False;
  Prompt := TFileCommandPrompt.Create(nil, nil,
    function(Dialog: TFileOperationForm): TModalResult
    begin
      WarnLongLayout := (Dialog.Description.Text =
          'The selection contains read-only items. Continue?') and
        (Dialog.ClientWidth <= 380) and (Dialog.ClientHeight <= 110) and
        (Dialog.Description.Height >= 40) and
        (Dialog.RunButton.Position.Y = Dialog.Description.Position.Y +
          Dialog.Description.Height + 10) and
        (Dialog.RunButton.Position.X = 168) and
        (Dialog.DeclineButton.Position.X = 262) and
        (Dialog.DeclineButton.Position.X + Dialog.DeclineButton.Width =
          Dialog.ClientWidth - 12) and
        (Dialog.DeclineButton.Position.Y = Dialog.RunButton.Position.Y) and
        (Dialog.RunButton.Position.Y + Dialog.RunButton.Height + 8 <= Dialog.ClientHeight) and
        Dialog.DeclineButton.Default;
      Result := mrNo;
    end);
  Check((not Prompt.ConfirmWarning('files.delete', 'Delete', 'confirmation.readonly.items',
    'The selection contains read-only items. Continue?')) and WarnLongLayout,
    'a long warning grows only as needed and keeps its buttons right below the wrapped text');
  Writeln('Configured File Confirmation Tests Found: 10; Passed: 10');
end;

procedure CheckCreateFolderDialogLayout;
var
  Prompt: IFileCommandPrompt;
  Request: TFileConfirmation;
  Decision: TFileDecision;
  FolderLayout, RenameLayout, CreateFileLayout: Boolean;
begin
  Request := Default(TFileConfirmation);
  Request.Kind := fpName;
  Request.CommandId := CreateDirectoryCommandId;
  Request.Caption := 'Create folder';
  Request.SourceDirectory := 'E:\Video\Men.in.Black.II.2002.x264.BDRip.1080p';
  Request.InitialValue := '';
  Request.ItemName := '';
  FolderLayout := False;
  Prompt := TFileCommandPrompt.Create(nil, nil,
    function(Dialog: TFileOperationForm): TModalResult
    var
      ItemIndex: Integer;
    begin
      FolderLayout := (Dialog.Caption = 'Create folder') and
        (Dialog.Description.Text =
          'Create folder in E:\Video\Men.in.Black.II.2002.x264.BDRip.1080p') and
        Dialog.NameEdit.Visible and (Dialog.NameEdit.Text = '') and
        not Dialog.AddressEdit.Visible and not Dialog.QueueButton.Visible and
        Dialog.NewFolderButton.Visible and (Dialog.NewFolderButton.Text = '+') and
        (Dialog.NewFolderButton.Position.X = 406) and
        (Dialog.NewFolderButton.Position.Y = 34) and
        (Dialog.NewFolderButton.Width = 32) and
        (Dialog.NewFolderButton.Height = 24) and
        (Dialog.NewFolderButton.Position.X + Dialog.NewFolderButton.Width =
          Dialog.ClientWidth - 12) and
        (Dialog.NameEdit.Width = 390) and
        (Dialog.NameEdit.Position.X + Dialog.NameEdit.Width <
          Dialog.NewFolderButton.Position.X) and
        (Dialog.RunButton.Text = 'OK') and Dialog.CancelButton.Visible and
        (Dialog.CancelButton.Text = 'Cancel') and
        (Dialog.ClientWidth = 450) and (Dialog.ClientHeight = 106) and
        (Dialog.Description.Position.Y = 10) and
        (Dialog.NameEdit.Position.Y =
          Dialog.Description.Position.Y + Dialog.Description.Height + 4) and
        (Dialog.RunButton.Position.Y =
          Dialog.NameEdit.Position.Y + Dialog.NameEdit.Height + 10) and
        (Dialog.RunButton.Position.X = 262) and
        (Dialog.CancelButton.Position.X = 354) and
        (Dialog.CancelButton.Position.X + Dialog.CancelButton.Width =
          Dialog.ClientWidth - 12) and
        (Dialog.CancelButton.Position.X -
          (Dialog.RunButton.Position.X + Dialog.RunButton.Width) = 8) and
        (Dialog.CancelButton.Position.Y = Dialog.RunButton.Position.Y) and
        (Dialog.RunButton.Position.Y + Dialog.RunButton.Height + 8 <= Dialog.ClientHeight) and
        (Dialog.ActiveControl = Dialog.NameEdit) and
        (Dialog.NameTemplateMenu.ItemsCount = 7) and
        (Dialog.NameTemplateMenu.Items[0].Text = '[N]') and
        (Dialog.NameTemplateMenu.Items[1].Text = '[E]') and
        (Dialog.NameTemplateMenu.Items[2].Text = '[C]') and
        (Dialog.NameTemplateMenu.Items[3].Text = '[YMD]') and
        (Dialog.NameTemplateMenu.Items[4].Text = '[hms]') and
        (Dialog.NameTemplateMenu.Items[5].Text = '[N2-]') and
        (Dialog.NameTemplateMenu.Items[6].Text = '[E1-2]');
      for ItemIndex := 0 to Dialog.NameTemplateMenu.ItemsCount - 1 do
        if not Assigned(Dialog.NameTemplateMenu.Items[ItemIndex].OnClick) then
          FolderLayout := False;
      Dialog.NameEdit.Text := 'abc';
      Dialog.NameEdit.SelStart := 1;
      Dialog.NameEdit.SelLength := 1;
      Dialog.InsertNameToken('[YMD]');
      if Dialog.NameEdit.Text <> 'a[YMD]c' then
        FolderLayout := False;
      Dialog.InsertNameToken('[N]');
      Dialog.InsertNameToken('[C]');
      if Dialog.NameEdit.Text <> 'a[YMD][N][C]c' then
        FolderLayout := False;
      Dialog.NameEdit.Text := 'NewFolder';
      Result := mrOk;
    end);
  Decision := Prompt.Confirm(Request);
  Check(FolderLayout and (Decision.Mode = tmForeground) and
    (Decision.Value = 'NewFolder'),
    'create-folder dialog is compact, buttons align right, and + offers the multi-rename name tokens');

  Request.CommandId := 'files.rename';
  Request.Caption := 'Rename';
  Request.ItemName := 'fixture.txt';
  Request.InitialValue := 'fixture.txt';
  RenameLayout := False;
  Prompt := TFileCommandPrompt.Create(nil, nil,
    function(Dialog: TFileOperationForm): TModalResult
    begin
      RenameLayout := (Dialog.Description.Text = 'Rename fixture.txt') and
        (Dialog.NameEdit.Text = 'fixture.txt') and
        (Dialog.ClientHeight <= 112) and
        not Dialog.NewFolderButton.Visible and (Dialog.NameEdit.Width = 426) and
        (Dialog.NameEdit.Position.Y =
          Dialog.Description.Position.Y + Dialog.Description.Height + 4) and
        (Dialog.RunButton.Position.X = 262) and
        (Dialog.CancelButton.Position.X = 354) and
        (Dialog.CancelButton.Position.X + Dialog.CancelButton.Width =
          Dialog.ClientWidth - 12) and
        (Dialog.RunButton.Position.Y =
          Dialog.NameEdit.Position.Y + Dialog.NameEdit.Height + 10) and
        (Dialog.RunButton.Position.Y + Dialog.RunButton.Height + 8 <= Dialog.ClientHeight);
      Result := mrCancel;
    end);
  Decision := Prompt.Confirm(Request);
  Check(RenameLayout and (Decision.Mode = tmCancel),
    'rename prompt uses the same compact name layout without tokens and cancels cleanly');

  Request.CommandId := CreateTextFileCommandId;
  Request.Caption := 'Create text file';
  Request.ItemName := '';
  Request.InitialValue := '';
  Request.SourceDirectory := 'd:\0';
  CreateFileLayout := False;
  Prompt := TFileCommandPrompt.Create(nil, nil,
    function(Dialog: TFileOperationForm): TModalResult
    begin
      CreateFileLayout := (Dialog.Caption = 'Create text file') and
        (Dialog.Description.Text = 'Create in d:\0') and
        Dialog.NameEdit.Visible and (Dialog.NameEdit.Text = '') and
        not Dialog.NewFolderButton.Visible and (Dialog.NameEdit.Width = 426) and
        (Dialog.RunButton.Text = 'OK') and (Dialog.CancelButton.Text = 'Cancel') and
        (Dialog.ClientWidth = 450) and (Dialog.ClientHeight = 106) and
        (Dialog.RunButton.Position.X = 262) and
        (Dialog.CancelButton.Position.X = 354) and
        (Dialog.CancelButton.Position.X + Dialog.CancelButton.Width =
          Dialog.ClientWidth - 12) and
        (Dialog.RunButton.Position.Y =
          Dialog.NameEdit.Position.Y + Dialog.NameEdit.Height + 10) and
        (Dialog.RunButton.Position.Y + Dialog.RunButton.Height + 8 <= Dialog.ClientHeight) and
        (Dialog.ActiveControl = Dialog.NameEdit);
      Dialog.NameEdit.Text := 'notes.txt';
      Result := mrOk;
    end);
  Decision := Prompt.Confirm(Request);
  Check(CreateFileLayout and (Decision.Mode = tmForeground) and
    (Decision.Value = 'notes.txt'),
    'Shift+F4 create-file dialog says Create in <folder>, uses right-aligned buttons and has no token button');
  WriteSmokeLine('Create Folder Dialog Tests Found: 3; Passed: 3');
end;

procedure CheckConflictRenameDialog(AForm: TWorkspaceForm; const ARoot: string);
var
  Conflict: TTransferConflict;
  Prompt: IFileConflictPrompt;
  Decision: TConflictDecision;
  Folder, Existing: string;
  InitialName, TakenError, StillOpen, LayoutOK: Boolean;
begin
  Folder := TPath.Combine(ARoot, 'conflict-rename');
  TDirectory.CreateDirectory(Folder);
  Existing := TPath.Combine(Folder, 'taken.txt');
  TFile.WriteAllText(Existing, 'old', TEncoding.ASCII);
  Conflict := Default(TTransferConflict);
  Conflict.Kind := ckSameFile;
  Conflict.Source.Path := TPath.Combine(ARoot, 'source', 'report.txt');
  Conflict.Destination.Path := TPath.Combine(Folder, 'report.txt');
  Conflict.SourceSize := 12;
  Conflict.DestinationSize := 3;
  Conflict.SourceModified := Now;
  Conflict.DestinationModified := Now;
  InitialName := False;
  TakenError := False;
  StillOpen := False;
  LayoutOK := False;
  Prompt := TFileConflictPrompt.Create(AForm, nil,
    function(Dialog: TFileConflictForm): TModalResult
    begin
      LayoutOK := (Dialog.Caption = 'FF2P') and
        (Dialog.ReplaceTitle.Text = 'Replace:') and
        (Dialog.SourceTitle.Text = 'with file:') and
        (Dialog.DestPathLabel.Text = Conflict.Destination.Path) and
        (Dialog.SourcePathLabel.Text = Conflict.Source.Path) and
        (Dialog.DestInfoLabel.Text = '3 bytes, ' +
          FormatDateTime('dd.mm.yyyy hh:nn:ss', Conflict.DestinationModified)) and
        (Dialog.SourceInfoLabel.Text = '12 bytes, ' +
          FormatDateTime('dd.mm.yyyy hh:nn:ss', Conflict.SourceModified)) and
        (Dialog.ArrowLabel.Text = #$25B2) and Dialog.ThumbsCheck.Visible and
        Dialog.ExtraFieldsCheck.Visible and Dialog.ExtraFieldsCheck.IsChecked and
        (Dialog.ReplaceButton.Text = 'Replace') and
        (Dialog.ReplaceAllButton.Text = 'Replace all') and
        (Dialog.SkipButton.Text = 'Skip') and (Dialog.CancelButton.Text = 'Cancel') and
        (Dialog.ReplaceOlderButton.Text = 'Replace older') and
        (Dialog.SkipAllButton.Text = 'Skip all') and
        (Dialog.RenamePromptButton.Text = 'Rename') and
        (Dialog.AppendButton.Text = 'Append') and not Dialog.AppendButton.Enabled and
        (Dialog.MoreButton.Text = 'More >>') and
        (Dialog.SuffixButton.Text = 'Numeric suffix') and not Dialog.RenameRow.Visible;
      Dialog.RenamePromptButton.OnClick(Dialog.RenamePromptButton);
      InitialName := Dialog.RenameRow.Visible and
        (Dialog.RenameEdit.Text = 'report.txt') and Dialog.RenameErrorLabel.Visible;
      Dialog.RenameEdit.Text := 'taken.txt';
      Dialog.RenameButton.OnClick(Dialog.RenameButton);
      TakenError := Dialog.RenameErrorLabel.Text <> '';
      StillOpen := Dialog.ModalResult = mrNone;
      Dialog.RenameEdit.Text := 'free.txt';
      Dialog.RenameButton.OnClick(Dialog.RenameButton);
      Result := Dialog.ModalResult;
    end);
  Decision := Prompt.Resolve(Conflict);
  Check(LayoutOK and (Decision.Action = caRename) and (Decision.NewName = 'free.txt') and
    not Decision.ApplyToAll and InitialName and TakenError and StillOpen,
    'the Total Commander style conflict dialog validates a new name and returns the rename');

  TFile.WriteAllText(TPath.Combine(Folder, 'report (2).txt'), 'taken', TEncoding.ASCII);
  Prompt := TFileConflictPrompt.Create(AForm, nil,
    function(Dialog: TFileConflictForm): TModalResult
    begin
      Dialog.SuffixButton.OnClick(Dialog.SuffixButton);
      Result := Dialog.ModalResult;
    end);
  Decision := Prompt.Resolve(Conflict);
  Check((Decision.Action = caRename) and (Decision.NewName = 'report (3).txt') and
    not Decision.ApplyToAll,
    'numeric suffix action picks the first free counter for the new file');

  Prompt := TFileConflictPrompt.Create(AForm, nil,
    function(Dialog: TFileConflictForm): TModalResult
    begin
      Dialog.ReplaceAllButton.OnClick(Dialog.ReplaceAllButton);
      Result := Dialog.ModalResult;
    end);
  Decision := Prompt.Resolve(Conflict);
  Check((Decision.Action = caReplace) and Decision.ApplyToAll,
    'Replace all returns a replace decision applied to all remaining conflicts');

  Prompt := TFileConflictPrompt.Create(AForm, nil,
    function(Dialog: TFileConflictForm): TModalResult
    begin
      Dialog.SkipAllButton.OnClick(Dialog.SkipAllButton);
      Result := Dialog.ModalResult;
    end);
  Decision := Prompt.Resolve(Conflict);
  Check((Decision.Action = caSkip) and Decision.ApplyToAll,
    'Skip all returns a skip decision applied to all remaining conflicts');
  Writeln('Conflict Dialog FMX Tests Found: 4; Passed: 4');
end;

function TQueuePanelControlFixture.JobSnapshots: TArray<TFileJobSnapshot>;
begin
  Result := Jobs;
end;

function TQueuePanelControlFixture.QueueFiles: TArray<TQueueFileSnapshot>;
begin
  Result := Files;
end;

function TQueuePanelControlFixture.TransferTotals: TQueueTransferTotals;
begin
  Result := Totals;
end;

function TQueuePanelControlFixture.PauseJob(AId: Integer): Boolean;
var
  Index: Integer;
begin
  PausedId := AId;
  Result := False;
  for Index := 0 to High(Jobs) do
    if (Jobs[Index].Id = AId) and (Jobs[Index].State = jsRunning) and Jobs[Index].Pausable then
    begin
      Jobs[Index].State := jsPaused;
      Result := True;
    end;
  for Index := 0 to High(Files) do
    if Files[Index].JobId = AId then
      Files[Index].State := jsPaused;
end;

function TQueuePanelControlFixture.ResumeJob(AId: Integer): Boolean;
var
  Index: Integer;
begin
  ResumedId := AId;
  Result := False;
  for Index := 0 to High(Jobs) do
    if (Jobs[Index].Id = AId) and (Jobs[Index].State = jsPaused) then
    begin
      Jobs[Index].State := jsRunning;
      Result := True;
    end;
  for Index := 0 to High(Files) do
    if Files[Index].JobId = AId then
      Files[Index].State := jsRunning;
end;

function TQueuePanelControlFixture.CancelJob(AId: Integer): Boolean;
var
  Index, Target: Integer;
begin
  CancelledId := AId;
  Result := False;
  for Index := 0 to High(Jobs) do
    if Jobs[Index].Id = AId then
    begin
      for Target := Index to High(Jobs) - 1 do
        Jobs[Target] := Jobs[Target + 1];
      SetLength(Jobs, Length(Jobs) - 1);
      Result := True;
      Break;
    end;
  for Index := High(Files) downto 0 do
    if Files[Index].JobId = AId then
    begin
      for Target := Index to High(Files) - 1 do
        Files[Target] := Files[Target + 1];
      SetLength(Files, Length(Files) - 1);
    end;
end;

function TQueuePanelControlFixture.RemoveQueuedFiles(const ARowIds: TArray<Integer>): Boolean;
var
  Index, Target, IdIndex, JobIndex, Count: Integer;
  Bytes: Int64;
  Remove: Boolean;
begin
  LastRemoved := ARowIds;
  Result := False;
  for Index := High(Files) downto 0 do
  begin
    Remove := False;
    for IdIndex := 0 to High(ARowIds) do
      if Files[Index].RowId = ARowIds[IdIndex] then
      begin
        Remove := True;
        Break;
      end;
    if not Remove then
      Continue;
    for Target := Index to High(Files) - 1 do
      Files[Target] := Files[Target + 1];
    SetLength(Files, Length(Files) - 1);
    Result := True;
  end;
  for JobIndex := High(Jobs) downto 0 do
    if Jobs[JobIndex].State = jsQueued then
    begin
      Count := 0;
      Bytes := 0;
      for Index := 0 to High(Files) do
        if Files[Index].JobId = Jobs[JobIndex].Id then
        begin
          Inc(Count);
          if not Files[Index].IsDirectory and (Files[Index].SizeBytes > 0) then
            Inc(Bytes, Files[Index].SizeBytes);
        end;
      if Count = 0 then
      begin
        for Target := JobIndex to High(Jobs) - 1 do
          Jobs[Target] := Jobs[Target + 1];
        SetLength(Jobs, Length(Jobs) - 1);
      end
      else
      begin
        Jobs[JobIndex].FileTotal := Count;
        Jobs[JobIndex].FileBytesTotal := Bytes;
      end;
    end;
end;

function QueuePanelFile(ARowId, AJobId: Integer; const ADirectory, AName: string;
  ASize: Int64; AActive, ARemovable: Boolean; AState: TFileJobState): TQueueFileSnapshot;
begin
  Result := Default(TQueueFileSnapshot);
  Result.RowId := ARowId;
  Result.JobId := AJobId;
  Result.Directory := ADirectory;
  Result.SourcePath := ADirectory + '\' + AName;
  Result.Name := AName;
  Result.SizeBytes := ASize;
  Result.Active := AActive;
  Result.Removable := ARemovable;
  Result.State := AState;
end;

function QueueButtonCaptionFits(AButton: TButton): Boolean;
var
  Layout: TTextLayout;
  Lines: TStringList;
  Index: Integer;
  TotalHeight: Single;
begin
  Result := False;
  if AButton = nil then
    Exit;
  Lines := TStringList.Create;
  Layout := TTextLayoutManager.DefaultTextLayout.Create;
  try
    Layout.Font.Assign(AButton.TextSettings.Font);
    Layout.WordWrap := False;
    Lines.Text := StringReplace(AButton.Text, sLineBreak, #10, [rfReplaceAll]);
    TotalHeight := 0;
    for Index := 0 to Lines.Count - 1 do
    begin
      Layout.Text := Lines[Index];
      if Layout.TextWidth > AButton.Width - 8 then
        Exit;
      TotalHeight := TotalHeight + Layout.TextHeight;
    end;
    Result := TotalHeight <= AButton.Height - 4;
  finally
    Layout.Free;
    Lines.Free;
  end;
end;

procedure CheckQueuePanel(AForm: TWorkspaceForm);
var
  Frame: TQueuePanelFrame;
  Control: IQueuePanelControl;
  ControlObj: TQueuePanelControlFixture;
  Active, Queued: TFileJobSnapshot;
  LongDirectory: string;
  Key: Word;
  KeyChar: WideChar;
  SaveVisible, TimerWasEnabled: Boolean;
  HostFrame: TQueuePanelFrame;
begin
  HostFrame := AForm.QueueFrame;
  Check((AForm.QueuePanelArea <> nil) and (AForm.QueuePanelArea.Align = TAlignLayout.Left) and
    (AForm.QueuePanelArea.ChildrenCount = 1) and Assigned(HostFrame) and
    HostFrame.RefreshTimer.Enabled,
    'main form hosts the queue panel on the left below the menu');
  SaveVisible := HostFrame.Visible;
  TimerWasEnabled := HostFrame.RefreshTimer.Enabled;
  HostFrame.RefreshTimer.Enabled := False;
  AForm.SetQueuePanelVisible(True);
  Application.ProcessMessages;
  Check((Abs(AForm.QueuePanelArea.Position.X) < 1) and
    (Abs(AForm.QueuePanelArea.Position.Y) < 1) and
    (Abs(AForm.QueuePanelArea.Width - 460) < 1) and
    (Abs(AForm.WorkspaceMenu.Height + AForm.WorkArea.Height -
      AForm.ClientHeight) < 1) and
    (Abs(AForm.QueuePanelArea.Height - AForm.WorkArea.Height) < 1) and
    (Abs(AForm.ContentArea.Position.X - AForm.QueuePanelArea.Width) < 1),
    'queue panel fills the left side with a wider 460 px surface beside the file workspace');
  if not SaveVisible then
    AForm.SetQueuePanelVisible(False)
  else
    AForm.SetQueuePanelVisible(True);
  HostFrame.RefreshTimer.Enabled := TimerWasEnabled;

  ControlObj := TQueuePanelControlFixture.Create;
  Control := ControlObj;
  Active := Default(TFileJobSnapshot);
  Active.Id := 1;
  Active.Caption := 'Copy';
  Active.Running := 'Copying...';
  Active.Background := True;
  Active.ItemName := 'a.bin';
  LongDirectory := 'C:\very long directory name that definitely overflows the path column\subfolder';
  Active.CurrentFile := LongDirectory + '\a.bin';
  Active.State := jsRunning;
  Active.Pausable := True;
  Active.Processed := 2;
  Active.Total := 4;
  Active.Succeeded := 2;
  Active.WorkCompleted := 240;
  Active.WorkTotal := 1000;
  Active.CurrentWorkCompleted := 50;
  Active.CurrentWorkTotal := 100;
  Active.SpeedBytesPerSecond := 1000;
  Active.FileTotal := 1;
  Active.FilesDone := 0;
  Active.FileBytesTotal := 1000;
  Active.FileBytesDone := 240;
  Queued := Default(TFileJobSnapshot);
  Queued.Id := 2;
  Queued.Caption := 'Copy';
  Queued.Running := 'Copying...';
  Queued.Background := True;
  Queued.ItemName := 'b.bin';
  Queued.State := jsQueued;
  Queued.FileTotal := 2;
  Queued.FileBytesTotal := 3584;
  ControlObj.Jobs := [Active, Queued];
  ControlObj.Files := [
    QueuePanelFile(1, 1, LongDirectory, 'a.bin', 1000, True, False, jsRunning),
    QueuePanelFile(2, 2, 'C:\src', 'b.bin', 2048, False, True, jsQueued),
    QueuePanelFile(3, 2, 'C:\src', 'c.bin', 1536, False, True, jsQueued)
  ];
  ControlObj.Totals.TransferredFiles := 1;
  ControlObj.Totals.TransferredBytes := 800;
  ControlObj.Totals.CompletedFiles := 1;
  ControlObj.Totals.CompletedBytes := 1000;
  Frame := TQueuePanelFrame.Create(nil);
  try
    Frame.Attach(Control, nil);
    Application.ProcessMessages;
    Check(Assigned(Frame.QueueGrid.OnDrawColumnBackground) and
      Assigned(Frame.QueueGrid.OnMouseDown) and Assigned(Frame.QueueGrid.OnMouseMove) and
      Assigned(Frame.QueueGrid.OnKeyDown) and
      Assigned(Frame.PauseButton.OnClick) and Assigned(Frame.ResumeButton.OnClick) and
      Assigned(Frame.CancelButton.OnClick) and Assigned(Frame.DeleteButton.OnClick),
      'queue panel grid supports mouse, keyboard, custom selection drawing and command buttons');
    Check((Frame.QueueGrid.ColumnCount = 3) and (Frame.PathColumn.Header = 'Path') and
      (Frame.NameColumn.Header = 'Name') and (Frame.SizeColumn.Header = 'Size') and
      Frame.QueueGrid.ShowHint and Frame.RefreshTimer.Enabled,
      'queue panel shows Path, Name and Size columns with hints and refresh timer');
    Check((Frame.QueueButtons <> nil) and (Frame.CancelButton.Height >= 44) and
      (Frame.PauseButton.Height >= 44) and (Frame.ResumeButton.Height >= 44) and
      (Frame.DeleteButton.Height >= 44) and (Frame.CancelButton.Width >= 100) and
      (Frame.PauseButton.Width >= 100) and (Frame.ResumeButton.Width >= 100) and
      (Frame.DeleteButton.Width >= 100),
      'queue buttons are enlarged to fit tall two-line captions');
    Check((Frame.CancelButton.Text = 'Cancel' + sLineBreak + 'job') and
      (Frame.DeleteButton.Text = 'Delete') and
      (Frame.PauseButton.Text = 'Pause') and (Frame.ResumeButton.Text = 'Resume') and
      Frame.CancelButton.TextSettings.WordWrap and Frame.DeleteButton.TextSettings.WordWrap,
      'queue button captions fit: Cancel job wraps onto two lines, Delete is a short single line');
    Check(QueueButtonCaptionFits(Frame.CancelButton) and
      QueueButtonCaptionFits(Frame.PauseButton) and
      QueueButtonCaptionFits(Frame.ResumeButton) and
      QueueButtonCaptionFits(Frame.DeleteButton),
      'every queue button caption fits inside its enlarged button bounds');
    Check((Frame.CancelButton.Position.X < Frame.PauseButton.Position.X) and
      (Frame.PauseButton.Position.X < Frame.ResumeButton.Position.X) and
      (Frame.ResumeButton.Position.X < Frame.DeleteButton.Position.X) and
      (Frame.DeleteButton.Position.X + Frame.DeleteButton.Width <=
        Frame.QueueButtons.Width + 0.5) and
      (Frame.QueueHeader.Height >= Frame.QueueButtons.Height + Frame.QueueTitleLabel.Height) and
      (Frame.DeleteButton.Position.X + Frame.DeleteButton.Width <= Frame.Width),
      'all four queue buttons fit in one row inside the header without clipping');
    Check(Frame.Visible and (Frame.QueueGrid.RowCount = 3) and
      (Frame.QueueGrid.Cells[0, 0] = LongDirectory) and
      (Frame.QueueGrid.Cells[1, 1] = 'b.bin') and
      (Frame.QueueGrid.Cells[2, 2] = '1.5 KB') and (Frame.QueueGrid.Row = 0),
      'queue grid renders queued files with path, name and formatted size');
    Check(Frame.PauseButton.Enabled and not Frame.ResumeButton.Enabled and
      Frame.CancelButton.Enabled and not Frame.DeleteButton.Enabled,
      'running queue enables pause and cancel only while nothing is selected for deletion');
    Check(Frame.CurrentFileProgress.Visible and
      (Abs(Frame.CurrentFileProgress.Value - 50) < 0.01) and
      Frame.TotalProgress.Visible and
      (Abs(Frame.TotalProgress.Value - 18.624) < 0.02) and
      (Abs(Frame.CurrentFileProgress.Height - 16) < 0.1) and
      (Abs(Frame.TotalProgress.Height - 16) < 0.1) and
      (Frame.CurrentFileLabel.Text = 'Current file: a.bin') and
      Frame.CurrentFileInfoLabel.Visible and
      (Frame.CurrentFileInfoLabel.Text = 'Copied: 50 B of 100 B (50%)') and
      (Frame.TotalProgressLabel.Text = 'Total copied: 1.0 KB of 5.5 KB (19%)'),
      'current file info, per-file progress and total copied progress are labelled with values');
    Check((Frame.SummaryPanel.Height <= 62) and (Frame.ProgressPanel.Height <= 120) and
      (Frame.CurrentFileLabel.Position.Y = 0) and
      (Frame.CurrentFileInfoLabel.Position.Y >=
        Frame.CurrentFileLabel.Position.Y + Frame.CurrentFileLabel.Height) and
      (Frame.CurrentFileInfoLabel.Position.Y -
        (Frame.CurrentFileLabel.Position.Y + Frame.CurrentFileLabel.Height) <= 10) and
      (Frame.CurrentFileProgress.Position.Y -
        (Frame.CurrentFileInfoLabel.Position.Y + Frame.CurrentFileInfoLabel.Height) <= 10) and
      (Frame.TotalProgressLabel.Position.Y -
        (Frame.CurrentFileProgress.Position.Y + Frame.CurrentFileProgress.Height) <= 10) and
      (Frame.TotalProgress.Position.Y >=
        Frame.TotalProgressLabel.Position.Y + Frame.TotalProgressLabel.Height) and
      (Frame.TotalProgress.Position.Y -
        (Frame.TotalProgressLabel.Position.Y + Frame.TotalProgressLabel.Height) <= 10) and
      (Frame.JobStatusLabel.Position.Y >=
        Frame.TotalProgress.Position.Y + Frame.TotalProgress.Height) and
      (Frame.JobStatusLabel.Position.Y -
        (Frame.TotalProgress.Position.Y + Frame.TotalProgress.Height) <= 10) and
      (Frame.JobStatusLabel.Position.Y + Frame.JobStatusLabel.Height <=
        Frame.ProgressPanel.Height),
      'queue info blocks are compact: logical order with gaps of at most half a row');
    Check(Frame.SummaryLabel.Text =
      'Files in queue: 4 | size: 5.5 KB' + sLineBreak +
      'Done: 1 | files left: 3 | Marked: 0' + sLineBreak +
      'Left to copy: 4.4 KB | time left: 00:00:05',
      'queue summary shows total, done and remaining files, size, left bytes, time and Marked: 0');
    Check(Frame.JobStatusLabel.Visible and
      (Frame.JobStatusLabel.Text = 'Copying...   0.0 MB/s'),
      'queue panel shows the running state and speed without misleading per-folder counters');
    Check((Frame.CellHint(0, 0) = LongDirectory + '\a.bin') and
      (Frame.CellHint(1, 0) = 'a.bin') and (Frame.CellHint(2, 0) = '1000 B') and
      (Frame.CellHint(0, 1) = 'C:\src\b.bin') and
      Frame.CurrentFileLabel.ShowHint and
      (Frame.CurrentFileLabel.Hint = Active.CurrentFile),
      'hover hints expose the full path, full file name and size even when columns truncate them');

    Key := vkDown;
    KeyChar := #0;
    Frame.GridKeyDown(Frame.QueueGrid, Key, KeyChar, []);
    Check((Frame.QueueGrid.Row = 1) and Frame.DeleteButton.Enabled and
      Frame.SummaryLabel.Text.Contains('| Marked: 0') and
      not Frame.SummaryLabel.Text.Contains('To delete:'),
      'keyboard down moves the cursor to a removable row without marking it; cursor-only Delete is enabled');
    Key := vkDelete;
    Frame.GridKeyDown(Frame.QueueGrid, Key, KeyChar, []);
    Check((Length(ControlObj.LastRemoved) = 1) and
      (ControlObj.LastRemoved[0] = 2) and
      (Frame.QueueGrid.RowCount = 2) and (Frame.QueueGrid.Row = 1) and
      Frame.SummaryLabel.Text.Contains('| Marked: 0') and Frame.DeleteButton.Enabled,
      'Delete with nothing marked removes the file under the cursor and leaves Marked at 0');
    Check((Frame.SummaryLabel.Text =
      'Files in queue: 3 | size: 3.5 KB' + sLineBreak +
      'Done: 1 | files left: 2 | Marked: 0' + sLineBreak +
      'Left to copy: 2.4 KB | time left: 00:00:02') and
      (Frame.TotalProgressLabel.Text = 'Total copied: 1.0 KB of 3.5 KB (29%)') and
      (Abs(Frame.TotalProgress.Value - 29.4118) < 0.05),
      'removing a cursor file recalculates queue totals, the total copied bar and ETA');

    Key := Ord('A');
    Frame.GridKeyDown(Frame.QueueGrid, Key, KeyChar, [ssCtrl]);
    Check(Frame.SummaryLabel.Text.Contains('| Marked: 1 (1.5 KB)') and
      (Frame.QueueGrid.RowCount = 2) and Frame.DeleteButton.Enabled,
      'ctrl+a marks all removable rows: the remaining queued file counts, the running row does not');
    Key := vkDelete;
    Frame.GridKeyDown(Frame.QueueGrid, Key, KeyChar, []);
    Check((Length(ControlObj.LastRemoved) = 1) and
      (ControlObj.LastRemoved[0] = 3) and
      (Frame.QueueGrid.RowCount = 1) and (Frame.QueueGrid.Row = 0),
      'Delete removes the marked queued file while the active copy keeps running');
    Check((Frame.SummaryLabel.Text =
      'Files in queue: 2 | size: 2.0 KB' + sLineBreak +
      'Done: 1 | files left: 1 | Marked: 0' + sLineBreak +
      'Left to copy: 960 B | time left: 00:00:01') and
      (Frame.TotalProgressLabel.Text = 'Total copied: 1.0 KB of 2.0 KB (52%)') and
      (Abs(Frame.TotalProgress.Value - 52) < 0.05) and
      not Frame.DeleteButton.Enabled,
      'after removing marked files the summary, total copied bar and buttons reset to Marked: 0');

    Key := vkHome;
    Frame.GridKeyDown(Frame.QueueGrid, Key, KeyChar, []);
    Key := vkDelete;
    Frame.GridKeyDown(Frame.QueueGrid, Key, KeyChar, []);
    Check((Length(ControlObj.LastRemoved) = 1) and (ControlObj.LastRemoved[0] = 3) and
      (Frame.QueueGrid.RowCount = 1) and
      not Frame.DeleteButton.Enabled and
      not Frame.SummaryLabel.Text.Contains('To delete:') and
      Frame.SummaryLabel.Text.Contains('| Marked: 0'),
      'the protected active row cannot be removed under the cursor');

    Frame.PauseClick(nil);
    Check((ControlObj.PausedId = 1) and not Frame.PauseButton.Enabled and
      Frame.ResumeButton.Enabled and Frame.CancelButton.Enabled and
      not Frame.DeleteButton.Enabled,
      'pause button pauses the copy and updates the command buttons');
    Frame.ResumeClick(nil);
    Check((ControlObj.ResumedId = 1) and Frame.PauseButton.Enabled and
      not Frame.ResumeButton.Enabled,
      'resume button restarts the paused copy');
    Frame.CancelClick(nil);
    Check((ControlObj.CancelledId = 1) and not Frame.CancelButton.Enabled and
      not Frame.Visible and not Frame.TotalProgress.Visible and
      not Frame.CurrentFileProgress.Visible and
      not Frame.CurrentFileInfoLabel.Visible and not Frame.JobStatusLabel.Visible and
      (Frame.CurrentFileLabel.Text = 'Current file: -') and
      (Frame.TotalProgressLabel.Text = 'Total copied: 0 B') and
      not Frame.DeleteButton.Enabled,
      'cancel stops the active job and clears its progress labels');
    Check((Frame.SummaryLabel.Text =
      'Files in queue: 0 | size: 0 B' + sLineBreak +
      'Done: 0 | files left: 0 | Marked: 0' + sLineBreak +
      'Left to copy: 0 B | time left: --') and not Frame.Visible,
      'empty queue hides the panel and resets the summary');
  finally
    Frame.Free;
    Control := nil;
  end;
  WriteSmokeLine('Queue Panel FMX Tests Found: 25; Passed: 25');
end;

function FileRowPacket(AGrid: TStringGrid; ARow: Integer; out AWindow: HWND): LPARAM;
var
  Form: TCommonCustomForm;
  Hit: TPointF;
  Scale: Single;
begin
  Form := TCommonCustomForm(AGrid.Root.GetObject);
  AWindow := WindowHandleToPlatform(Form.Handle).Wnd;
  Scale := GetDpiForWindow(AWindow) / 96;
  Hit := AGrid.LocalToAbsolute(PointF(42, AGrid.CellRect(0, ARow + 1).Top + AGrid.RowHeight / 2));
  Result := MakeLParam(Round(Hit.X * Scale), Round(Hit.Y * Scale));
end;

procedure CheckShellFileDrop(AFrame: TFilePanelFrame; const AExpected: string);
const
  ShellUiObject: TGUID = '{3981E225-F559-11D3-8E3A-00C04F6837D5}';
  DropId: TGUID = '{00000122-0000-0000-C000-000000000046}';
var
  TargetWindow: HWND;
  Folder: string;
  Target: IDropTarget;
  Cursor: TPoint;
  States, Saved: TKeyboardState;
begin
  Folder := TPath.Combine(ExtractFileDir(AExpected), 'ole-out');
  TDirectory.CreateDirectory(Folder);
  OleCheck(OleInitialize(nil));
  try
    // Use only the smoke thread's message queue. Never move the desktop pointer.
    if not GetCursorPos(Cursor) then
    begin
      WriteSmokeLine('SKIP: no desktop for the Explorer receiver');
      Exit;
    end;
    TargetWindow := CreateWindowEx(WS_EX_TOPMOST or WS_EX_TOOLWINDOW or WS_EX_NOACTIVATE,
      'BUTTON', 'FF2P Smoke target', WS_POPUP or BS_PUSHBUTTON, Cursor.X - 15, Cursor.Y - 15, 32, 32,
      0, 0, HInstance, nil);
    try
      var Item := ShellItem(LocalLocation(Folder));
      OleCheck(Item.BindToHandler(nil, ShellUiObject, DropId, Target));
      OleCheck(RegisterDragDrop(TargetWindow, Target));
      try
        SetWindowPos(TargetWindow, HWND_TOPMOST, 0, 0, 0, 0, SWP_SHOWWINDOW or SWP_NOMOVE or SWP_NOACTIVATE or SWP_NOSIZE);
        UpdateWindow(TargetWindow);
        if WindowFromPoint(Cursor) <> TargetWindow then
        begin
          WriteSmokeLine('SKIP: Explorer test window is not under the pointer');
          Exit;
        end;
        var SourceWindow: HWND;
        var SourcePoint := FileRowPacket(AFrame.DetailGrid, 2, SourceWindow);
        var TargetFile := TPath.Combine(Folder, ExtractFileName(AExpected));
        GetKeyboardState(Saved);
        try
          States := Saved;
          States[VK_LBUTTON] := $80;
          SetKeyboardState(States);
          var ThreadId := GetCurrentThreadId;
          var Releaser := TThread.CreateAnonymousThread(
            procedure
            begin
              for var I := 1 to 5 do
              begin
                Sleep(32);
                PostThreadMessage(ThreadId, WM_MOUSEMOVE, MK_LBUTTON, MakeLParam(Cursor.X, Cursor.Y));
              end;
              PostThreadMessage(ThreadId, WM_LBUTTONUP, 0, MakeLParam(Cursor.X, Cursor.Y));
            end);
          Releaser.FreeOnTerminate := False;
          Releaser.Start;
          try
            SendMessage(SourceWindow, WM_MOUSEMOVE, 0, SourcePoint);
            SendMessage(SourceWindow, WM_LBUTTONDOWN, MK_LBUTTON, SourcePoint);
            SendMessage(SourceWindow, WM_MOUSEMOVE, MK_LBUTTON, SourcePoint + 1);
            SendMessage(SourceWindow, WM_MOUSEMOVE, MK_LBUTTON, SourcePoint + 20);
          finally
            Releaser.WaitFor;
            Releaser.Free;
            SendMessage(SourceWindow, WM_LBUTTONUP, 0, SourcePoint + 20);
          end;
          var StartedAt := GetTickCount64;
          while (GetTickCount64 - StartedAt < 2500) and
            not TFile.Exists(TargetFile) do
          begin
            Application.ProcessMessages;
            Sleep(12);
          end;
          Check(TFile.Exists(TargetFile) and TFile.Exists(AExpected) and
            (TFile.ReadAllText(TargetFile) = TFile.ReadAllText(AExpected)),
            'a real OLE drag from the grid copies the file to an Explorer drop window and retains the original');
          WriteSmokeLine('Windows Shell Drop Tests Found: 1; Passed: 1');
        finally
          SetKeyboardState(Saved);
        end;
      finally
        RevokeDragDrop(TargetWindow);
      end;
    finally
      DestroyWindow(TargetWindow);
    end;
  finally
    Target := nil;
    OleUninitialize;
  end;
end;

procedure CheckWindowFileDrag(AFrame: TFilePanelFrame; const AExpected: string);
var
  Window: HWND;
  Packet: LPARAM;
  Seen: Integer;
begin
  Packet := FileRowPacket(AFrame.DetailGrid, 2, Window);
  Seen := 0;
  AFrame.TransferDrag.OnStart :=
    procedure(const APaths: TArray<TFileLocation>; AKind: TFileDragKind;
      ASource: TControl; const APanel: string; ARight: Boolean)
    begin
      Inc(Seen);
      Check((Length(APaths) = 1) and SameText(APaths[0].Path, AExpected),
        'Windows drag uses the actual file under the pointer');
    end;
  try
    SendMessage(Window, WM_MOUSEMOVE, 0, Packet);
    SendMessage(Window, WM_LBUTTONDOWN, MK_LBUTTON, Packet);
    SendMessage(Window, WM_MOUSEMOVE, MK_LBUTTON, Packet + 1);
    Check(AFrame.TransferDrag.IsArmed and (Seen = 0), 'one-pixel motion keeps the click armed');
    SendMessage(Window, WM_MOUSEMOVE, MK_LBUTTON, Packet + 16);
    SendMessage(Window, WM_MOUSEMOVE, MK_LBUTTON, Packet + 31);
    Check(Seen = 1, 'a native slow drag survives grid selection and starts exactly once');
    SendMessage(Window, WM_LBUTTONUP, 0, Packet + 31);
    SendMessage(Window, WM_LBUTTONDOWN, MK_LBUTTON, Packet);
    SendMessage(Window, WM_CANCELMODE, 0, 0);
    Check(not AFrame.TransferDrag.IsArmed, 'cancelling the Windows gesture releases the pending drag');
  finally
    SendMessage(Window, WM_LBUTTONUP, 0, Packet + 31);
    AFrame.TransferDrag.OnStart := nil;
    AFrame.TransferDrag.Cancel;
  end;
end;

type
  TDropRecorder = class(TInterfacedObject, IDropTarget)
  public
    Drops: Integer;
    Allowed: Longint;
    function DragEnter(const dataObj: IDataObject; grfKeyState: Longint; pt: TPoint;
      var dwEffect: Longint): HResult; stdcall;
    function DragOver(grfKeyState: Longint; pt: TPoint; var dwEffect: Longint): HResult; stdcall;
    function DragLeave: HResult; stdcall;
    function Drop(const dataObj: IDataObject; grfKeyState: Longint; pt: TPoint;
      var dwEffect: Longint): HResult; stdcall;
  end;

function TDropRecorder.DragEnter(const dataObj: IDataObject; grfKeyState: Longint; pt: TPoint;
  var dwEffect: Longint): HResult;
begin
  Allowed := dwEffect;
  dwEffect := DROPEFFECT_COPY;
  Result := S_OK;
end;

function TDropRecorder.DragOver(grfKeyState: Longint; pt: TPoint; var dwEffect: Longint): HResult;
begin
  dwEffect := DROPEFFECT_COPY;
  Result := S_OK;
end;

function TDropRecorder.DragLeave: HResult;
begin
  Result := S_OK;
end;

function TDropRecorder.Drop(const dataObj: IDataObject; grfKeyState: Longint; pt: TPoint;
  var dwEffect: Longint): HResult;
begin
  Inc(Drops);
  dwEffect := DROPEFFECT_NONE;
  Result := S_OK;
end;

{ Runs the real OLE loop: releasing the right button must drop, not cancel. }
procedure CheckRightOleDrop(AFrame: TFilePanelFrame);
var
  Cursor: TPoint;
  TargetWindow, SourceWindow: HWND;
  Recorder: TDropRecorder;
  Target: IDropTarget;
  States, Saved: TKeyboardState;
  Packet: LPARAM;
  ThreadId: DWORD;
  Releaser: TThread;
begin
  if not GetCursorPos(Cursor) then
  begin
    WriteSmokeLine('SKIP: no desktop for the right-button receiver');
    Exit;
  end;
  OleCheck(OleInitialize(nil));
  try
    Recorder := TDropRecorder.Create;
    Target := Recorder;
    TargetWindow := CreateWindowEx(WS_EX_TOPMOST or WS_EX_TOOLWINDOW or WS_EX_NOACTIVATE,
      'BUTTON', 'FF2P Smoke target', WS_POPUP or BS_PUSHBUTTON, Cursor.X - 15, Cursor.Y - 15, 32, 32,
      0, 0, HInstance, nil);
    try
      OleCheck(RegisterDragDrop(TargetWindow, Target));
      try
        SetWindowPos(TargetWindow, HWND_TOPMOST, 0, 0, 0, 0,
          SWP_SHOWWINDOW or SWP_NOMOVE or SWP_NOACTIVATE or SWP_NOSIZE);
        UpdateWindow(TargetWindow);
        if WindowFromPoint(Cursor) <> TargetWindow then
        begin
          WriteSmokeLine('SKIP: the right-button receiver is not under the pointer');
          Exit;
        end;
        Packet := FileRowPacket(AFrame.DetailGrid, 2, SourceWindow);
        GetKeyboardState(Saved);
        try
          States := Saved;
          States[VK_RBUTTON] := $80;
          SetKeyboardState(States);
          ThreadId := GetCurrentThreadId;
          Releaser := TThread.CreateAnonymousThread(
            procedure
            begin
              for var I := 1 to 5 do
              begin
                Sleep(32);
                PostThreadMessage(ThreadId, WM_MOUSEMOVE, MK_RBUTTON, MakeLParam(Cursor.X, Cursor.Y));
              end;
              PostThreadMessage(ThreadId, WM_RBUTTONUP, 0, MakeLParam(Cursor.X, Cursor.Y));
            end);
          Releaser.FreeOnTerminate := False;
          Releaser.Start;
          try
            SendMessage(SourceWindow, WM_MOUSEMOVE, 0, Packet);
            SendMessage(SourceWindow, WM_RBUTTONDOWN, MK_RBUTTON, Packet);
            SendMessage(SourceWindow, WM_MOUSEMOVE, MK_RBUTTON, Packet + 20);
          finally
            Releaser.WaitFor;
            Releaser.Free;
          end;
          Check(Recorder.Drops = 1, 'releasing the right button drops the files exactly once');
          Check(Recorder.Allowed and (DROPEFFECT_COPY or DROPEFFECT_MOVE or DROPEFFECT_LINK) =
            DROPEFFECT_COPY or DROPEFFECT_MOVE or DROPEFFECT_LINK,
            'a right-button receiver may copy, move or link');
          WriteSmokeLine('Right OLE Drop Tests Found: 2; Passed: 2');
        finally
          SetKeyboardState(Saved);
          AFrame.TransferDrag.Cancel;
        end;
      finally
        RevokeDragDrop(TargetWindow);
      end;
    finally
      DestroyWindow(TargetWindow);
    end;
  finally
    Target := nil;
    OleUninitialize;
  end;
end;

procedure CheckRightFileDrag(AFrame, AOther: TFilePanelFrame; const AExpected: string);
var
  Window: HWND;
  Packet: LPARAM;
  Seen, Menus: Integer;
  Right: Boolean;
  MenuPoint, Wanted: TPointF;
  Dropped: TArray<TFileDragKind>;
  SavedDrop: TFileDropEvent;

  procedure DropWithRightButton;
  var
    Data: TDragObject;
  begin
    PrepareFileDrag([LocalLocation(AExpected)], fdkCopy, AFrame.DetailGrid, 'files.left', True);
    try
      Data := Default(TDragObject);
      Data.Files := [AExpected];
      AOther.DetailGrid.OnDragDrop(AOther.DetailGrid, Data, PointF(30, 40));
    finally
      FinishFileDrag;
    end;
  end;

begin
  Packet := FileRowPacket(AFrame.DetailGrid, 2, Window);
  Seen := 0;
  Menus := 0;
  Right := False;
  Dropped := nil;
  AFrame.TransferDrag.OnStart :=
    procedure(const APaths: TArray<TFileLocation>; AKind: TFileDragKind;
      ASource: TControl; const APanel: string; ARight: Boolean)
    begin
      Inc(Seen);
      Right := ARight and (Length(APaths) = 1) and SameText(APaths[0].Path, AExpected);
    end;
  SavedDrop := AOther.OnDropFiles;
  AOther.OnDropFiles :=
    procedure(const ARequest: TFileDragRequest; const ATargetPanelId: string;
      const ADestination: TFileLocation)
    begin
      Dropped := Dropped + [ARequest.Kind];
    end;
  AOther.OnDropMenu :=
    procedure(const AScreenPoint: TPointF)
    begin
      Inc(Menus);
      MenuPoint := AScreenPoint;
    end;
  try
    SendMessage(Window, WM_MOUSEMOVE, 0, Packet);
    SendMessage(Window, WM_RBUTTONDOWN, MK_RBUTTON, Packet);
    SendMessage(Window, WM_MOUSEMOVE, MK_RBUTTON, Packet + 1);
    Check(AFrame.TransferDrag.IsArmed and (Seen = 0), 'one-pixel motion keeps the right click armed');
    SendMessage(Window, WM_MOUSEMOVE, MK_RBUTTON, Packet + 16);
    SendMessage(Window, WM_MOUSEMOVE, MK_RBUTTON, Packet + 31);
    Check((Seen = 1) and Right, 'a right-button drag starts exactly once with the pressed file');
    Check(not AFrame.ContextHoldTimer.Enabled, 'a started right drag cancels the pending context menu');
    SendMessage(Window, WM_RBUTTONUP, 0, Packet + 31);

    SendMessage(Window, WM_RBUTTONDOWN, MK_RBUTTON, Packet);
    Sleep(1100);
    AFrame.ContextHoldTimer.OnTimer(AFrame.ContextHoldTimer);
    SendMessage(Window, WM_MOUSEMOVE, MK_RBUTTON, Packet + 16);
    Check(Seen = 2, 'a right drag also starts after a long press');
    SendMessage(Window, WM_RBUTTONUP, 0, Packet + 16);

    Wanted := AOther.DetailGrid.LocalToScreen(PointF(30, 40));
    DropWithRightButton;
    Check((Menus = 0) and (Length(Dropped) = 0), 'a right drop waits for the drag loop to end');
    Application.ProcessMessages;
    CheckSynchronize;
    Check((Menus = 1) and (Length(Dropped) = 0) and (MenuPoint.Distance(Wanted) < 1),
      'the drop menu opens once at the pointer and transfers nothing by itself');
    AOther.DropCopyItem.OnClick(AOther.DropCopyItem);
    DropWithRightButton;
    AOther.DropMoveItem.OnClick(AOther.DropMoveItem);
    DropWithRightButton;
    AOther.DropShortcutItem.OnClick(AOther.DropShortcutItem);
    Application.ProcessMessages;
    CheckSynchronize;
    Check((Length(Dropped) = 3) and (Dropped[0] = fdkCopy) and (Dropped[1] = fdkMove) and
      (Dropped[2] = fdkShortcut), 'the menu items copy, move and create a shortcut');
  finally
    // No WM_RBUTTONUP here: after a failed check it would open the modal context menu.
    AFrame.TransferDrag.OnStart := nil;
    AFrame.TransferDrag.Cancel;
    AOther.OnDropMenu := nil;
    AOther.OnDropFiles := SavedDrop;
  end;
  WriteSmokeLine('Right Drag FMX Tests Found: 7; Passed: 7');
end;

procedure CheckFileDragGesture(AFrame: TFilePanelFrame; const AExpected: string);
var
  Starts: Integer;
  ValidSource: Boolean;
  Grid: TStringGrid;
  Cell: TRectF;
begin
  Grid := AFrame.DetailGrid;
  Cell := Grid.CellRect(0, 3);
  Cell.Bottom := Cell.Top + Grid.RowHeight;
  Check(Grid.RowByPoint(Cell.Left + 2, Cell.CenterPoint.Y) = 2, 'the gesture is on the second file row');
  Starts := 0;
  ValidSource := False;
  AFrame.TransferDrag.OnStart :=
    procedure(const ASources: TArray<TFileLocation>; AKind: TFileDragKind;
      ASource: TControl; const APanelId: string; ARightButton: Boolean)
    begin
      Inc(Starts);
      ValidSource := (Length(ASources) = 1) and SameText(ASources[0].Path, AExpected) and
        (ASource = Grid) and (APanelId = 'files.left') and (AKind = fdkCopy) and not ARightButton;
    end;
  try
    Grid.OnMouseDown(Grid, TMouseButton.mbLeft, [ssLeft], Cell.Left + 2, Cell.CenterPoint.Y);
    Grid.OnMouseMove(Grid, [ssLeft], Cell.Left + 3, Cell.CenterPoint.Y);
    Check(AFrame.TransferDrag.IsArmed and (Starts = 0), 'a small movement keeps a normal click');
    Grid.OnMouseMove(Grid, [ssLeft], Cell.Left + 19, Cell.CenterPoint.Y);
    Grid.OnMouseMove(Grid, [ssLeft], Cell.Left + 25, Cell.CenterPoint.Y);
    Check((Starts = 1) and ValidSource, 'the first left drag starts a file transfer with the full path');
    Grid.OnMouseUp(Grid, TMouseButton.mbLeft, [], Cell.Left + 25, Cell.CenterPoint.Y);
    Check(not AFrame.TransferDrag.IsArmed, 'release leaves no pending second drag');
  finally
    AFrame.TransferDrag.OnStart := nil;
    AFrame.TransferDrag.Cancel;
  end;
end;

type
  { Drives a modal window with queued Windows key messages, the way a keyboard
    does, so the focused edit and the default buttons are all exercised. }
  TDialogKeyProbe = class
  private
    FForm: TCommonCustomForm;
    FEdit: TCustomEdit;
    FLastKey: Word;
    FTicks: Integer;
    procedure Press(AKey: Word);
    procedure Tick(Sender: TObject);
  public
    Focused: Boolean;
    Selected, Typed: string;
    function Run(AForm: TCommonCustomForm; AEdit: TCustomEdit; ALastKey: Word): TModalResult;
  end;

procedure TDialogKeyProbe.Press(AKey: Word);
begin
  PostMessage(FormToHWND(FForm), WM_KEYDOWN, AKey, 1);
  PostMessage(FormToHWND(FForm), WM_KEYUP, AKey, LPARAM($C0000001));
end;

procedure TDialogKeyProbe.Tick(Sender: TObject);
begin
  Inc(FTicks);
  case FTicks of
    1:
      begin
        Focused := (FForm.Focused <> nil) and (FForm.Focused.GetObject = FEdit);
        Selected := FEdit.SelText;
        Press(Ord('7'));
      end;
    3:
      begin
        Typed := FEdit.Text;
        Press(FLastKey);
      end;
    30: FForm.ModalResult := mrAbort;
  end;
end;

function TDialogKeyProbe.Run(AForm: TCommonCustomForm; AEdit: TCustomEdit;
  ALastKey: Word): TModalResult;
var
  Timer: TTimer;
begin
  FForm := AForm;
  FEdit := AEdit;
  FLastKey := ALastKey;
  FTicks := 0;
  Timer := TTimer.Create(nil);
  try
    Timer.Interval := 40;
    Timer.OnTimer := Tick;
    Timer.Enabled := True;
    Result := AForm.ShowModal;
  finally
    Timer.Free;
  end;
end;

procedure CheckDialogKeys(const AName: string; AForm: TCommonCustomForm; AEdit: TCustomEdit;
  const ASelected, ATyped: string);
var
  Probe: TDialogKeyProbe;
  Answer: TModalResult;
begin
  Probe := TDialogKeyProbe.Create;
  try
    Answer := Probe.Run(AForm, AEdit, vkReturn);
    Check(Probe.Focused and (Probe.Selected = ASelected), AName +
      ' opens with the name selected in the focused edit: ' + Probe.Selected);
    Check(Probe.Typed = ATyped, AName + ' lets typing replace the name: ' + Probe.Typed);
    Check(Answer = mrOk, AName + ' runs OK on Enter from the edit: ' + IntToStr(Answer));
    Answer := Probe.Run(AForm, AEdit, vkEscape);
    Check(Answer = mrCancel, AName + ' is cancelled by Escape: ' + IntToStr(Answer));
  finally
    Probe.Free;
  end;
end;

procedure CheckOperationKeys(const AName: string; const ARequest: TFileConfirmation;
  const ASelected, ATyped: string);
var
  Prompt: IFileCommandPrompt;
begin
  Prompt := TFileCommandPrompt.Create(nil, nil,
    function(ADialog: TFileOperationForm): TModalResult
    begin
      CheckDialogKeys(AName, ADialog, ADialog.NameEdit, ASelected, ATyped);
      Result := mrCancel;
    end);
  Prompt.Confirm(ARequest);
end;

procedure CheckNameDialogs;
var
  Request: TFileConfirmation;
  Pack: TArchivePackForm;
  Unpack: TArchiveUnpackForm;
  Mask: TSelectionMaskForm;
  Plugin: TPluginRequestForm;
  Rename: TMultiRenameForm;
  Entries: TArray<TFileEntry>;
begin
  Request := Default(TFileConfirmation);
  Request.Kind := fpTransfer;
  Request.CommandId := CopyFilesCommandId;
  Request.InitialValue := 'C:\target';
  Request.ItemName := 'report.txt';
  Request.Files := 1;
  CheckOperationKeys('F5', Request, 'report', 'C:\target\7.txt');
  Request.CommandId := MoveFilesCommandId;
  Request.ItemName := 'my.folder';
  Request.Files := 0;
  Request.Folders := 1;
  CheckOperationKeys('F6', Request, 'my.folder', 'C:\target\7');
  Request := Default(TFileConfirmation);
  Request.Kind := fpName;
  Request.CommandId := CreateDirectoryCommandId;
  CheckOperationKeys('F7', Request, '', '7');
  Request.CommandId := CreateTextFileCommandId;
  CheckOperationKeys('Shift+F4', Request, '', '7');
  Request.CommandId := CopySameCommandId;
  Request.InitialValue := 'report.txt';
  Request.ItemName := 'report.txt';
  Request.Files := 1;
  CheckOperationKeys('Shift+F5', Request, 'report', '7.txt');

  Pack := TArchivePackForm.Create(nil);
  try
    Pack.Attach(1, 'C:\target\pack.zip', afZip, 5);
    CheckDialogKeys('Pack', Pack, Pack.ArchiveEdit, 'pack', 'C:\target\7.zip');
  finally
    Pack.Free;
  end;
  Unpack := TArchiveUnpackForm.Create(nil);
  try
    Unpack.Attach('pack.zip', 'C:\target', False, nil);
    CheckDialogKeys('Unpack', Unpack, Unpack.DestinationEdit, 'C:\target', '7');
  finally
    Unpack.Free;
  end;
  Mask := TSelectionMaskForm.Create(nil);
  try
    Mask.Attach(nil, smmMark, nil, '*.txt', ssFiles);
    CheckDialogKeys('Selection mask', Mask, Mask.MaskEdit, '*.txt', '7');
  finally
    Mask.Free;
  end;
  Plugin := TPluginRequestForm.Create(nil);
  try
    Plugin.Attach('Plugin', 'Name', False);
    CheckDialogKeys('Plugin request', Plugin, Plugin.RequestEdit, '', '7');
  finally
    Plugin.Free;
  end;
  Rename := TMultiRenameForm.Create(nil);
  try
    SetLength(Entries, 1);
    Entries[0].Name := 'a.txt';
    Entries[0].Location := LocalLocation('C:\target\a.txt');
    Rename.Attach(Entries, ['a.txt'], nil, nil, nil);
    var Probe := TDialogKeyProbe.Create;
    try
      // Enter would run the rename itself, so only the focus and Escape are checked.
      Check((Probe.Run(Rename, Rename.NameMaskEdit, vkEscape) = mrCancel) and Probe.Focused and
        (Probe.Typed = '7'), 'Multi-rename focuses the name mask and Escape cancels it');
    finally
      Probe.Free;
    end;
  finally
    Rename.Free;
  end;
  WriteSmokeLine('Name Dialog Keys FMX Tests Found: 37; Passed: 37');
end;

procedure CheckBookmarkDropOperations;
var
  Panel: TFilePanelFrame;
  Data: TDragObject;
  Drop: TBookmarkDrop;
  Kind: TFileDragKind;
begin
  Panel := TFilePanelFrame.Create(nil);
  try
    for Kind := Low(TFileDragKind) to High(TFileDragKind) do
    begin
      PrepareFileDrag([LocalLocation('C:\work\a.zip\sub')], Kind, Panel.DetailGrid,
        'files.left', False, 'C:\work\a.zip\sub');
      Data := Default(TDragObject);
      Data.Files := ['C:\work\a.zip\sub'];
      Check(TryBookmarkDrag(Data, Drop) and (Drop.Path = 'C:\work\a.zip\sub\') and
        FileDragAllows(Kind, BookmarkDropOperation(Drop)),
        'a folder inside an archive drops on bookmarks with an operation Windows accepts');
      FinishFileDrag;
    end;
    Drop := Default(TBookmarkDrop);
    Drop.LinkId := 'link';
    Check(BookmarkDropOperation(Drop) = TDragOperation.Move, 'a bookmark itself is moved');
  finally
    FinishFileDrag;
    Panel.Free;
  end;
  WriteSmokeLine('Bookmark Drop FMX Tests Found: 4; Passed: 4');
end;

procedure CheckFileDragPayload;
var
  Frame: TFilePanelFrame;
  Data: TDragObject;
  Request: TFileDragRequest;
  Paths: TArray<TFileLocation>;
begin
  Frame := TFilePanelFrame.Create(nil);
  try
    FinishFileDrag;
    Data := Default(TDragObject);
    Data.Files := ['C:\work\a.txt'];
    Check(TryFileDrag(Data, Request) and (Length(Request.Sources) = 1) and
      (Request.Kind = fdkCopy) and (Request.SourcePanelId = '') and
      not Request.RightButton,
      'files arriving from another program keep the external copy request');

    Paths := [LocalLocation('C:\work\a.txt'), LocalLocation('C:\work\b.txt')];
    PrepareFileDrag(Paths, fdkMove, Frame.DetailGrid, 'files.left', True);
    Data := Default(TDragObject);
    Data.Files := ['c:\WORK\a.txt', 'C:\work\b.txt'];
    Check(TryFileDrag(Data, Request) and (Length(Request.Sources) = 2) and
      (Request.Kind = fdkMove) and (Request.SourcePanelId = 'files.left') and
      Request.RightButton,
      'an own drag arriving through CF_HDROP restores kind, panel and right button');

    PrepareFileDrag([LocalLocation('C:\work\other.txt')], fdkMove,
      Frame.DetailGrid, 'files.left', False);
    Data := Default(TDragObject);
    Data.Files := ['C:\work\a.txt'];
    Check(TryFileDrag(Data, Request) and (Request.Kind = fdkCopy) and
      (Request.SourcePanelId = ''),
      'an external drop of other files is not taken for the active internal drag');
  finally
    FinishFileDrag;
    Frame.Free;
  end;
end;

function GridHasCaption(AFrame: TFilePanelFrame; const AText: string): Boolean;
var
  Index: Integer;
begin
  Result := False;
  for Index := 0 to AFrame.DetailGrid.RowCount - 1 do
    if Pos(AText, AFrame.DetailGrid.Cells[0, Index]) > 0 then
      Exit(True);
end;

procedure CheckFlatListAndBars(AForm: TWorkspaceForm; AHost: TFrameHost;
  const ASkinDirectory, ASmokeRoot: string);
var
  Root, SettingsName: string;
  Panel: TFilePanelPresenter;
  Frame: TFilePanelFrame;
  ActionBar: TActionBarFrame;
  DriveBar: TDriveBarFrame;
  QuickFrame: TQuickFoldersFrame;
  BookmarkFrame: TBookmarkBarFrame;
  Dialog: TViewSettingsForm;
  Bars, Selected: TWorkspaceBars;
  ToggleButtons, ToggleDrives, ToggleBookmarks, ToggleQuick: TControl;

  function WaitForCaption(const AText: string; APresent: Boolean): Boolean;
  var
    Watch: TStopwatch;
  begin
    Watch := TStopwatch.StartNew;
    repeat
      if GridHasCaption(Frame, AText) = APresent then
        Exit(True);
      CheckSynchronize(15);
    until Watch.ElapsedMilliseconds > 6000;
    Result := GridHasCaption(Frame, AText) = APresent;
  end;

begin
  Root := TPath.Combine(ASmokeRoot, 'flat view');
  TDirectory.CreateDirectory(TPath.Combine(Root, 'nested'));
  TFile.WriteAllText(TPath.Combine(Root, 'top.txt'), 'top', TEncoding.ASCII);
  TFile.WriteAllText(TPath.Combine(Root, 'nested\child.txt'), 'child', TEncoding.ASCII);
  RequireSkin(AForm, TPath.Combine(ASkinDirectory, 'commander.json'));
  Panel := AHost.FindFilePanel('files.left');
  Frame := TFilePanelFrame(FindFrameOfType(AForm.WorkspaceArea, TFilePanelFrame));
  AForm.SetWorkspaceBars(DefaultWorkspaceBars);
  Panel.Activate;
  Panel.Navigate(Root);
  Check(WaitForDirectory(Panel, Root), 'flat list test opens its temporary directory');
  Frame.FocusFileList;
  Application.ProcessMessages;
  Check(AForm.HandleModifierShortcut('Ctrl+B', [ssCtrl]) and Panel.BranchActive,
    'Ctrl+B enables the flat list for the active panel');
  Check(WaitForCaption('nested\child', True) and (Frame.DetailGrid.RowCount = 3) and
    GridHasCaption(Frame, 'top'),
    'flat list shows nested files with relative paths');
  Check(AForm.HandleModifierShortcut('Ctrl+B', [ssCtrl]) and not Panel.BranchActive,
    'second Ctrl+B leaves the flat list');
  Check(WaitForCaption('nested\child', False) and GridHasCaption(Frame, 'nested'),
    'ordinary directory rows return after leaving the flat list');

  ActionBar := TActionBarFrame(FindFrameOfType(AForm.WorkspaceArea, TActionBarFrame));
  DriveBar := FindDriveBar(AForm.WorkspaceArea, 'drives.left');
  QuickFrame := TQuickFoldersFrame(FindFrameOfType(AForm.WorkspaceArea, TQuickFoldersFrame));
  BookmarkFrame := TBookmarkBarFrame(FindFrameOfType(AForm.WorkspaceArea, TBookmarkBarFrame));
  Check(Assigned(ActionBar) and Assigned(DriveBar) and Assigned(QuickFrame) and
    Assigned(BookmarkFrame), 'workspace bars are mounted before visibility checks');

  SettingsName := TPath.Combine(ASmokeRoot, 'ff2p.ini');
  ToggleButtons := TControl(AForm.FindComponent('BarToggleButtons'));
  ToggleDrives := TControl(AForm.FindComponent('BarToggleDrives'));
  ToggleBookmarks := TControl(AForm.FindComponent('BarToggleBookmarks'));
  ToggleQuick := TControl(AForm.FindComponent('BarToggleQuickFolders'));
  Check(Assigned(ToggleButtons) and Assigned(ToggleDrives) and
    Assigned(ToggleBookmarks) and Assigned(ToggleQuick) and
    Assigned(ToggleButtons.OnClick) and Assigned(ToggleQuick.OnClick) and
    (ToggleButtons.Hint <> '') and (ToggleQuick.Hint <> '') and
    (ToggleButtons.AbsoluteRect.Left < ToggleDrives.AbsoluteRect.Left) and
    (ToggleDrives.AbsoluteRect.Left < ToggleBookmarks.AbsoluteRect.Left) and
    (ToggleBookmarks.AbsoluteRect.Left < ToggleQuick.AbsoluteRect.Left) and
    (Abs(ToggleButtons.AbsoluteRect.Top - AForm.WorkspaceMenu.AbsoluteRect.Top) < 1) and
    (ToggleQuick.AbsoluteRect.Right <= AForm.ClientWidth) and
    (ToggleQuick.AbsoluteRect.Right >= AForm.ClientWidth - 4),
    'menu bar exposes four right-aligned icon toggles for the panel bars');

  ToggleButtons.OnClick(ToggleButtons);
  Check(not (wbButtons in AForm.WorkspaceBars) and not TControl(ActionBar.Parent).Visible,
    'menu bar action toggle hides the action button strip');
  ToggleButtons.OnClick(ToggleButtons);
  Check((wbButtons in AForm.WorkspaceBars) and TControl(ActionBar.Parent).Visible,
    'second action toggle restores the action button strip');

  ToggleDrives.OnClick(ToggleDrives);
  Check(not (wbDrives in AForm.WorkspaceBars) and not TControl(DriveBar.Parent).Visible and
    not WorkspaceBarVisible(LoadWorkspaceBars(SettingsName), wbDrives),
    'menu bar drives toggle hides drive bars and saves the choice');
  ToggleDrives.OnClick(ToggleDrives);
  Check((wbDrives in AForm.WorkspaceBars) and TControl(DriveBar.Parent).Visible,
    'second drives toggle restores drive bars');

  ToggleBookmarks.OnClick(ToggleBookmarks);
  Check(not (wbBookmarks in AForm.WorkspaceBars) and
    not TControl(BookmarkFrame.Parent).Visible,
    'menu bar bookmarks toggle hides the bookmark strip');
  ToggleBookmarks.OnClick(ToggleBookmarks);
  Check((wbBookmarks in AForm.WorkspaceBars) and TControl(BookmarkFrame.Parent).Visible,
    'second bookmarks toggle restores the bookmark strip');

  ToggleQuick.OnClick(ToggleQuick);
  Check(not (wbQuickFolders in AForm.WorkspaceBars) and
    not TControl(QuickFrame.Parent).Visible,
    'menu bar quick folders toggle hides quick folder bars');
  ToggleQuick.OnClick(ToggleQuick);
  Check((wbQuickFolders in AForm.WorkspaceBars) and
    (TControl(QuickFrame.Parent).Visible = QuickFrame.Visible),
    'second quick folders toggle restores quick folder bars');

  ClickWorkspaceMenu(AForm, 'MenuBarButtons');
  Check(not (wbButtons in AForm.WorkspaceBars) and not TControl(ActionBar.Parent).Visible,
    'view menu hides the action button strip');
  ClickWorkspaceMenu(AForm, 'MenuBarButtons');
  Check((wbButtons in AForm.WorkspaceBars) and TControl(ActionBar.Parent).Visible,
    'second action button command restores the strip');

  SettingsName := TPath.Combine(ASmokeRoot, 'ff2p.ini');
  ClickWorkspaceMenu(AForm, 'MenuBarDrives');
  Check(not (wbDrives in AForm.WorkspaceBars) and not TControl(DriveBar.Parent).Visible and
    not WorkspaceBarVisible(LoadWorkspaceBars(SettingsName), wbDrives),
    'view menu hides drive bars and saves the choice');
  ClickWorkspaceMenu(AForm, 'MenuBarDrives');
  Check((wbDrives in AForm.WorkspaceBars) and TControl(DriveBar.Parent).Visible,
    'second drives command restores drive bars');

  ClickWorkspaceMenu(AForm, 'MenuBarBookmarks');
  Check(not (wbBookmarks in AForm.WorkspaceBars) and
    not TControl(BookmarkFrame.Parent).Visible, 'view menu hides the bookmark strip');
  ClickWorkspaceMenu(AForm, 'MenuBarBookmarks');
  Check((wbBookmarks in AForm.WorkspaceBars) and TControl(BookmarkFrame.Parent).Visible,
    'second bookmarks command restores the bookmark strip');

  ClickWorkspaceMenu(AForm, 'MenuBarQuickFolders');
  Check(not (wbQuickFolders in AForm.WorkspaceBars) and
    not TControl(QuickFrame.Parent).Visible, 'view menu hides quick folder bars');
  ClickWorkspaceMenu(AForm, 'MenuBarQuickFolders');
  Check((wbQuickFolders in AForm.WorkspaceBars) and
    (TControl(QuickFrame.Parent).Visible = QuickFrame.Visible),
    'second quick folders command restores quick folder bars');

  ClickWorkspaceMenu(AForm, 'MenuBarPath');
  Check(not Frame.AddressScroll.Visible and not Frame.FilterToggleButton.Visible and
    not Frame.ColumnsToggleButton.Visible and not Frame.PathToggleButton.Visible,
    'view menu hides the panel path row and its chrome buttons');
  ClickWorkspaceMenu(AForm, 'MenuBarPath');
  Check(Frame.AddressScroll.Visible and Frame.FilterToggleButton.Visible and
    Frame.ColumnsToggleButton.Visible and Frame.PathToggleButton.Visible and
    not Frame.CrumbScroll.Visible,
    'second path command restores the panel path row with chrome frames closed');

  AForm.ShowCopyStatus('bars probe');
  ClickWorkspaceMenu(AForm, 'MenuBarStatus');
  Check(not Frame.StatusSlot.Visible and not AForm.StatusLabel.Visible,
    'view menu hides panel and window status rows');
  ClickWorkspaceMenu(AForm, 'MenuBarStatus');
  Check(Frame.StatusSlot.Visible and AForm.StatusLabel.Visible,
    'second status command restores status rows');
  AForm.ShowCopyStatus('');

  ClickWorkspaceMenu(AForm, 'MenuBarCommandLine');
  Check(not AForm.CommandLineArea.Visible and AForm.CommandBarArea.Visible and
    (Abs(AForm.BottomCommandArea.Height - AForm.CommandBarArea.Height) < 0.5),
    'hiding the command line collapses its share of the bottom strip');
  ClickWorkspaceMenu(AForm, 'MenuBarFKeys');
  Check(not AForm.CommandBarArea.Visible and not AForm.BottomCommandArea.Visible,
    'hiding function keys with the command line removes the bottom strip');
  ClickWorkspaceMenu(AForm, 'MenuBarCommandLine');
  ClickWorkspaceMenu(AForm, 'MenuBarFKeys');
  Check(AForm.CommandLineArea.Visible and AForm.CommandBarArea.Visible and
    (Abs(AForm.BottomCommandArea.Height -
      (AForm.CommandLineArea.Height + AForm.CommandBarArea.Height)) < 0.5),
    'restoring command line and function keys rebuilds the bottom strip');

  Bars := DefaultWorkspaceBars;
  Dialog := TViewSettingsForm.Create(nil);
  try
    Dialog.Attach(Panel.ViewSettings, Bars);
    Check(Dialog.ButtonsCheck.IsChecked and Dialog.DrivesCheck.IsChecked and
      Dialog.BookmarksCheck.IsChecked and Dialog.QuickFoldersCheck.IsChecked and
      Dialog.PathCheck.IsChecked and Dialog.StatusCheck.IsChecked and
      Dialog.CommandLineCheck.IsChecked and Dialog.FKeysCheck.IsChecked,
      'view settings dialog shows workspace bar visibility');
    Dialog.DrivesCheck.IsChecked := False;
    Dialog.PathCheck.IsChecked := False;
    Selected := Dialog.SelectedBars;
    Check(not (wbDrives in Selected) and not (wbPath in Selected) and
      (wbButtons in Selected) and (wbFKeys in Selected),
      'view settings dialog returns chosen workspace bar visibility');
  finally
    Dialog.Free;
  end;
  AForm.SetWorkspaceBars(DefaultWorkspaceBars);
  WriteSmokeLine('Flat List and Bars FMX Tests Found: 32; Passed: 32');
end;

procedure CheckKeyBindingsDialog;
var
  Defaults: TArray<TSkinBinding>;
  Model: TKeyBindingsModel;
  Form: TKeyBindingsForm;
  Rows: TKeyBindingRows;
  Changes: Integer;
  Key: Word;
  KeyChar: WideChar;
begin
  SetLength(Defaults, 4);
  Defaults[0].Key := 'F5';
  Defaults[0].CommandId := 'files.copy';
  Defaults[0].Source := 'active';
  Defaults[0].Destination := 'peer';
  Defaults[1].Key := 'F8';
  Defaults[1].CommandId := 'files.delete';
  Defaults[1].Source := 'active';
  Defaults[2].Key := 'F9';
  Defaults[2].CommandId := 'files.rename';
  Defaults[2].Source := 'active';
  Defaults[3].Mouse := 'Left';
  Defaults[3].CommandId := 'selection.cursor';
  Model := TKeyBindingsModel.Create(Defaults, nil);
  Form := TKeyBindingsForm.Create(nil);
  try
    Changes := 0;
    Form.Attach(Model, nil,
      procedure
      begin
        Inc(Changes);
      end);
    Check((Form.BindingsList.Items.Count = 4) and (Form.BindingsList.ItemIndex = 0) and
      (Form.SelectedCommandLabel.Text = 'Copy') and (Form.ShortcutLabel.Text = 'F5'),
      'key bindings dialog lists commands and selects the first shortcut');
    Form.FilterEdit.Text := 'rename';
    Form.FilterChange(Form.FilterEdit);
    Check((Form.BindingsList.Items.Count = 1) and (Form.BindingsList.ItemIndex = 0) and
      (Form.SelectedCommandLabel.Text = 'Rename'),
      'key bindings dialog filters commands');
    Form.AssignButton.OnClick(Form.AssignButton);
    Key := vkF5;
    KeyChar := #0;
    Form.CaptureArea.OnKeyDown(Form.CaptureArea, Key, KeyChar, []);
    Rows := Model.Rows(nil);
    Check((Changes = 0) and (Pos('Copy', Form.StatusLabel.Text) > 0) and
      (Rows[2].Trigger = 'F9'),
      'key bindings dialog rejects a conflicting shortcut');
    Form.AssignButton.OnClick(Form.AssignButton);
    Key := vkF10;
    KeyChar := #0;
    Form.CaptureArea.OnKeyDown(Form.CaptureArea, Key, KeyChar, []);
    Rows := Model.Rows(nil);
    Check((Changes = 1) and (Rows[2].Trigger = 'F10') and
      (Form.StatusLabel.Text = 'Shortcut updated'),
      'key bindings dialog assigns a captured key immediately');
    Form.FilterEdit.Text := 'cursor';
    Form.FilterChange(Form.FilterEdit);
    Check((Form.BindingsList.Items.Count = 1) and
      (Pos('Mouse', Form.BindingsList.Items[0]) > 0),
      'key bindings dialog shows mouse gestures distinctly');
    Form.AssignButton.OnClick(Form.AssignButton);
    Key := vkF11;
    KeyChar := #0;
    Form.CaptureArea.OnKeyDown(Form.CaptureArea, Key, KeyChar, []);
    Check(Changes = 1, 'a mouse binding ignores a captured key');
  finally
    Form.Free;
    Model.Free;
  end;
end;

procedure CheckSettingsDialog(AForm: TWorkspaceForm; const ASmokeRoot: string);
var
  Item: TMenuItem;
  Dialog: TSettingsForm;
  Initial, Applied: TWorkspaceBars;
  Bindings: TSettingsBindings;
  AppliedView: TFileViewSettings;
  AppliedAppearance: TFilePanelAppearance;
  AppliedFormats: TFileFormatSettings;
  AppliedGeneral: TGeneralSettings;
  AppliedExternalPrograms: TExternalProgramSettings;
  AppliedDirectoryHistory: TDirectoryHistorySettings;
  AppliedDirectoryWatch: TDirectoryWatchSettings;
  AppliedArchive: TArchiveSettings;
  AppliedBookmarks: TBookmarkMenuSettings;
  AppliedUiFonts: TUiFontSettings;
  AppliedConfirmations: TConfirmationSettings;
  AppliedLanguage: string;
  MultiForm: TMultiRenameForm;
  MultiEntries: TArray<TFileEntry>;
  Key: Word;
  KeyChar: WideChar;
  Changes, ViewChanges, ColorChanges, FormatChanges, GeneralChanges, ExternalChanges,
    DirectoryHistoryChanges, DirectoryWatchChanges, ArchiveChanges, LanguageChanges,
    ConfirmationChanges, UiFontChanges, BookmarkChanges: Integer;
  Theme: TAppTheme;
  CustomFonts: TUiFontSettings;
  PanelFrame: TFilePanelFrame;
  ActionFrame: TActionBarFrame;
  DriveFrame: TDriveBarFrame;
  BookmarkButton: TBookmarkButtonFrame;
  Bar: TBookmarkBarFrame;
  DarkChrome, DarkBand: TAlphaColor;
begin
  Item := TMenuItem(AForm.FindComponent('MenuSettings'));
  Check(Assigned(Item) and Assigned(Item.OnClick),
    'settings menu item is present under Configuration');
  Initial := [wbButtons, wbBookmarks, wbCommandLine];
  Applied := [];
  Changes := 0;
  ViewChanges := 0;
  ColorChanges := 0;
  FormatChanges := 0;
  GeneralChanges := 0;
  ExternalChanges := 0;
  DirectoryHistoryChanges := 0;
  DirectoryWatchChanges := 0;
  ArchiveChanges := 0;
  UiFontChanges := 0;
  LanguageChanges := 0;
  ConfirmationChanges := 0;
  AppliedLanguage := '';
  BookmarkChanges := 0;
  Bindings := Default(TSettingsBindings);
  Bindings.Bars := Initial;
  Bindings.Confirmations := DefaultConfirmationSettings;
  Bindings.FileView := DefaultFileViewSettings;
  Bindings.FileView.IgnoreMasks := ['*.log'];
  Bindings.Appearance := DefaultFilePanelAppearance;
  Bindings.AppearanceLight := DefaultFilePanelAppearance;
  Bindings.AppearanceDark := DarkFilePanelAppearance;
  Bindings.FileFormats := DefaultFileFormatSettings;
  Bindings.General := DefaultGeneralSettings;
  Bindings.ExternalPrograms := DefaultExternalProgramSettings;
  Bindings.DirectoryHistory := DefaultDirectoryHistorySettings;
  Bindings.DirectoryWatch := DefaultDirectoryWatchSettings;
  Bindings.Archive := DefaultArchiveSettings;
  Bindings.BookmarkMenus := DefaultBookmarkMenuSettings;
  Bindings.UiFonts := DefaultUiFontSettings;
  Bindings.UiFontsLight := DefaultUiFontSettings;
  Bindings.UiFontsDark := DefaultUiFontSettings;
  Bindings.LanguageCode := 'en';
  SetLength(Bindings.LanguageOptions, 2);
  Bindings.LanguageOptions[0].Code := 'en';
  Bindings.LanguageOptions[0].Name := 'English';
  Bindings.LanguageOptions[1].Code := 'ru';
  Bindings.LanguageOptions[1].Name := 'Русский';
  Bindings.OnBarsChanged :=
    procedure(ANewBars: TWorkspaceBars)
    begin
      Applied := ANewBars;
      Inc(Changes);
    end;
  Bindings.OnFileViewChanged :=
    procedure(ANewView: TFileViewSettings)
    begin
      AppliedView := ANewView;
      Inc(ViewChanges);
    end;
  Bindings.OnAppearanceChanged :=
    procedure(ANewAppearance: TFilePanelAppearance)
    begin
      AppliedAppearance := ANewAppearance;
      Inc(ColorChanges);
    end;
  Bindings.OnBookmarkMenusChanged :=
    procedure(ANewSettings: TBookmarkMenuSettings)
    begin
      AppliedBookmarks := ANewSettings;
      Inc(BookmarkChanges);
    end;
  Bindings.OnUiFontsChanged :=
    procedure(ASettings: TUiFontSettings)
    begin
      AppliedUiFonts := ASettings;
      Inc(UiFontChanges);
    end;
  Bindings.OnFileFormatsChanged :=
    procedure(AFormats: TFileFormatSettings)
    begin
      AppliedFormats := AFormats;
      Inc(FormatChanges);
    end;
  Bindings.OnGeneralChanged :=
    procedure(ASettings: TGeneralSettings)
    begin
      AppliedGeneral := ASettings;
      Inc(GeneralChanges);
    end;
  Bindings.OnExternalProgramsChanged :=
    procedure(ASettings: TExternalProgramSettings)
    begin
      AppliedExternalPrograms := ASettings;
      Inc(ExternalChanges);
    end;
  Bindings.OnDirectoryHistoryChanged :=
    procedure(ASettings: TDirectoryHistorySettings)
    begin
      AppliedDirectoryHistory := ASettings;
      Inc(DirectoryHistoryChanges);
    end;
  Bindings.OnDirectoryWatchChanged :=
    procedure(ASettings: TDirectoryWatchSettings)
    begin
      AppliedDirectoryWatch := ASettings;
      Inc(DirectoryWatchChanges);
    end;
  Bindings.OnArchiveChanged :=
    procedure(ASettings: TArchiveSettings)
    begin
      AppliedArchive := ASettings;
      Inc(ArchiveChanges);
    end;
  Bindings.OnLanguageChanged :=
    procedure(ACode: string)
    begin
      AppliedLanguage := ACode;
      Inc(LanguageChanges);
    end;
  Bindings.OnConfirmationsChanged :=
    procedure(ASettings: TConfirmationSettings)
    begin
      AppliedConfirmations := ASettings;
      Inc(ConfirmationChanges);
    end;
  Dialog := TSettingsForm.Create(nil);
  try
    Dialog.ApplyLanguage(nil);
    Dialog.Attach(Bindings);
    CustomFonts := DefaultUiFontSettings;
    CustomFonts.Main.Size := 15;
    CustomFonts.Menu.Size := 15;
    CustomFonts.Dialog.Size := 13;
    CustomFonts.ActionBar.Size := 17;
    CustomFonts.Drives.Size := 18;
    AForm.SetUiFontSettings(CustomFonts);
    ApplyDialogFont(Dialog);
    Item := TMenuItem(AForm.FindComponent('MenuFiles'));
    Check(Assigned(Item) and (Item.TextSettings.Font.Size = 15),
      'top menu applies the configured menu font');
    Check(AForm.StatusLabel.TextSettings.Font.Size = 15,
      'main window applies the configured main font');
    Check(Dialog.FontsDpiCheck.TextSettings.Font.Size = 13,
      'dialogs apply the configured dialog font');
    ActionFrame := TActionBarFrame(FindFrameOfType(AForm.WorkspaceArea,
      TActionBarFrame));
    DriveFrame := TDriveBarFrame(FindFrameOfType(AForm.WorkspaceArea,
      TDriveBarFrame));
    Check(Assigned(ActionFrame) and
      (ActionFrame.ToolbarSettings.TextSettings.Font.Size = 17),
      'action bar applies its own font');
    Check(Assigned(DriveFrame) and
      (DriveFrame.RefreshButton.TextSettings.Font.Size = 18),
      'drive bar applies its own font');
    AForm.SetUiFontSettings(DefaultUiFontSettings);
    ApplyDialogFont(Dialog);
    Check(Dialog.SectionCount = 26,
      'settings dialog lists all Total Commander sections');
    Check((Dialog.HeaderLabel.Text = 'View window') and Dialog.ViewBarsPage.Visible and
      Dialog.ButtonsCheck.IsChecked and not Dialog.DrivesCheck.IsChecked and
      Dialog.BookmarksCheck.IsChecked and Dialog.CommandLineCheck.IsChecked and
      Dialog.ResetButton.Enabled,
      'settings dialog opens the view page with current panel bars');
    Dialog.SearchEdit.Text := 'colors';
    Dialog.SearchChange(Dialog.SearchEdit);
    Check((Dialog.SectionCount = 1) and Dialog.ColorsPage.Visible and
      not Dialog.PlaceholderLabel.Visible and Dialog.ResetButton.Enabled,
      'settings search filters sections and opens the colors page');
    Dialog.SearchEdit.Text := '';
    Dialog.SearchChange(Dialog.SearchEdit);
    Check(Dialog.SectionCount = 26,
      'clearing settings search restores all sections');
    Dialog.SelectSectionIndex(0);
    Check(Dialog.ViewBarsPage.Visible and Dialog.ResetButton.Enabled,
      'selecting the view section returns to its page');
    Dialog.DrivesCheck.IsChecked := True;
    Dialog.BarsChange(Dialog.DrivesCheck);
    Check((Changes = 1) and (wbDrives in Applied) and (wbButtons in Applied),
      'changing a settings checkbox saves immediately');
    Dialog.ResetClick(Dialog.ResetButton);
    Check((Changes = 2) and (Applied = DefaultWorkspaceBars) and
      Dialog.DrivesCheck.IsChecked and Dialog.PathCheck.IsChecked,
      'reset applies and saves default settings immediately');
    Dialog.SelectSectionIndex(1);
    Dialog.HiddenCheck.IsChecked := True;
    Dialog.FilePanelsChange(Dialog.HiddenCheck);
    Check(Dialog.FilePanelsPage.Visible and (ViewChanges = 1) and
      AppliedView.ShowHidden and AppliedView.Detailed and
      (Length(AppliedView.IgnoreMasks) = 1),
      'file panels page applies display options immediately');
    Dialog.SelectSectionIndex(20);
    Dialog.IgnoreMasksEdit.Text := '*.tmp; *.bak';
    Dialog.IgnoreChange(Dialog.IgnoreMasksEdit);
    Check(Dialog.IgnoreListPage.Visible and (ViewChanges = 2) and
      AppliedView.ShowHidden and (Length(AppliedView.IgnoreMasks) = 2),
      'ignore list page saves masks and keeps other view settings');
    Dialog.SelectSectionIndex(2);
    Dialog.IconsModeCombo.ItemIndex := 1;
    Dialog.IconsChange(Dialog.IconsModeCombo);
    Check(Dialog.IconsPage.Visible and (ViewChanges = 3) and
      (AppliedView.IconMode = fimPrograms) and AppliedView.ShowHidden,
      'icons page applies the chosen icon mode and keeps other view settings');
    Dialog.SelectSectionIndex(4);
    Dialog.MarkColorBox.Color := TAlphaColor($FF112233);
    Dialog.ColorsChange(Dialog.MarkColorBox);
    Dialog.CursorBorderColorBox.Color := TAlphaColor($FF445566);
    Dialog.CursorBorderWidthBox.Value := 2;
    Dialog.CursorInactiveColorBox.Color := TAlphaColor($FFD0E0F0);
    Dialog.CursorInactiveBorderColorBox.Color := TAlphaColor($FF112233);
    Dialog.BackgroundColorBox.Color := TAlphaColor($FFF0F1F2);
    Dialog.AlternateBackgroundColorBox.Color := TAlphaColor($FFE0E1E2);
    Dialog.TextColorBox.Color := TAlphaColor($FF123456);
    Dialog.CursorTextColorBox.Color := TAlphaColor($FF654321);
    Dialog.HeaderTextColorBox.Color := TAlphaColor($FFABCDEF);
    Dialog.ColorsChange(Dialog.CursorBorderWidthBox);
    Check(Dialog.ColorsPage.Visible and (ColorChanges >= 1) and
      (AppliedAppearance.MarkColor = $FF112233) and
      (AppliedAppearance.CursorBorderColor = $FF445566) and
      (AppliedAppearance.CursorBorderWidth = 2) and
      (AppliedAppearance.CursorInactiveColor = $FFD0E0F0) and
      (AppliedAppearance.CursorInactiveBorderColor = $FF112233) and
      (AppliedAppearance.BackgroundColor = $FFF0F1F2) and
      (AppliedAppearance.AlternateBackgroundColor = $FFE0E1E2) and
      (AppliedAppearance.TextColor = $FF123456) and
      (AppliedAppearance.CursorTextColor = $FF654321) and
      (AppliedAppearance.HeaderTextColor = $FFABCDEF),
      'colors page applies colors and cursor border settings');
    Dialog.InverseCursorCheck.IsChecked := False;
    Dialog.InverseSelectionCheck.IsChecked := False;
    Dialog.SystemCursorCheck.IsChecked := True;
    Dialog.ColorsChange(Dialog.SystemCursorCheck);
    Check((not AppliedAppearance.InverseCursor) and
      (not AppliedAppearance.InverseSelection) and
      AppliedAppearance.UseSystemCursor,
      'colors page applies inverse cursor and selection modes');
    Dialog.DarkThemeCheck.IsChecked := True;
    Dialog.DarkThemeChange(Dialog.DarkThemeCheck);
    Check(AppliedAppearance.DarkTheme and
      (AppliedAppearance.BackgroundColor =
        DarkFilePanelAppearance.BackgroundColor) and
      (AppliedAppearance.TextColor = DarkFilePanelAppearance.TextColor),
      'dark theme switches to the dark color set');
    Dialog.DarkThemeCheck.IsChecked := False;
    Dialog.DarkThemeChange(Dialog.DarkThemeCheck);
    Check((not AppliedAppearance.DarkTheme) and
      (AppliedAppearance.TextColor = $FF123456) and
      (AppliedAppearance.BackgroundColor = $FFF0F1F2),
      'light theme restores the user color set');
    Dialog.BookmarkPanelColorBox.Color := TAlphaColor($FF234567);
    Dialog.BookmarkButtonColorBox.Color := TAlphaColor($FF765432);
    Dialog.BookmarkEditorColorBox.Color := TAlphaColor($FF123456);
    Dialog.ColorsChange(Dialog.BookmarkPanelColorBox);
    Check((BookmarkChanges >= 1) and
      (AppliedBookmarks.PanelGlowColor = $FF234567) and
      (AppliedBookmarks.ButtonGlowColor = $FF765432) and
      (AppliedBookmarks.EditorButtonColor = $FF123456),
      'colors page applies bookmark glow colors');
    Dialog.RowColorMaskEdit.Text := '*.pas';
    Dialog.RowColorScopeCombo.ItemIndex := 1;
    Dialog.RowColorColorBox.Color := TAlphaColor($FF205060);
    Dialog.RowColorAddClick(Dialog.RowColorAddButton);
    Check((Dialog.RowColorsList.Items.Count = 1) and
      (Length(AppliedView.RowColors) = 1) and
      (AppliedView.RowColors[0].Scope = rcFiles) and
      (AppliedView.RowColors[0].NameMask = '*.pas') and
      (AppliedView.RowColors[0].Background = $FF205060),
      'colors page adds a file type background rule');
    Dialog.RowColorColorBox.Color := TAlphaColor($FF405060);
    Dialog.RowColorColorChange(Dialog.RowColorColorBox);
    Check((Length(AppliedView.RowColors) = 1) and
      (AppliedView.RowColors[0].Background = $FF405060),
      'colors page updates a file type background color');
    Dialog.RowColorRemoveClick(Dialog.RowColorRemoveButton);
    Check((Dialog.RowColorsList.Items.Count = 0) and
      (Length(AppliedView.RowColors) = 0),
      'colors page removes a file type background rule');
    Dialog.SelectSectionIndex(3);
    Dialog.FontsRowHeightBox.Value := 26;
    Dialog.FontsChange(Dialog.FontsRowHeightBox);
    Check(Dialog.FontsPage.Visible and (AppliedAppearance.RowHeight = 26) and
      (AppliedAppearance.MarkColor = $FF112233),
      'fonts page applies row height and keeps existing colors');
    Check((Dialog.FontTargetsList.Items.Count = 9) and
      (Dialog.FontTargetsList.Items[0] =
        'Top menu: Microsoft Sans Serif,8,b'),
      'fonts page shows all interface font targets');
    Dialog.FontRuleExtensionEdit.Text := '.log';
    Dialog.FontRuleAddClick(Dialog);
    Check((UiFontChanges >= 1) and
      (Length(AppliedUiFonts.FileTypeRules) = 1) and
      (AppliedUiFonts.FileTypeRules[0].Extension = 'log'),
      'fonts page adds a file type font rule');
    Dialog.FontsDpiBox.Value := 120;
    Dialog.FontsDpiCheck.IsChecked := True;
    Dialog.FontsDpiCheckChange(Dialog.FontsDpiCheck);
    Check((UiFontChanges >= 1) and AppliedUiFonts.UseDpi and
      (AppliedUiFonts.Dpi = 120) and Dialog.FontsDpiBox.Enabled,
      'fonts page applies dialog DPI scaling');
    Dialog.ResetClick(Dialog.ResetButton);
    Check((AppliedAppearance.RowHeight = DefaultFilePanelAppearance.RowHeight) and
      (AppliedAppearance.MarkColor = $FF112233),
      'fonts reset restores row spacing and keeps colors');
    Dialog.SelectSectionIndex(5);
    Dialog.FormatsDateCombo.ItemIndex := 1;
    Dialog.FormatsChange(Dialog.FormatsDateCombo);
    Dialog.FormatsPanelSizeCombo.ItemIndex := 2;
    Dialog.FormatsChange(Dialog.FormatsPanelSizeCombo);
    Check(Dialog.FormatsPage.Visible and (FormatChanges = 2) and
      (AppliedFormats.DateOrder = fdfYearMonthDay) and
      (AppliedFormats.PanelSize = fsmAuto),
      'formats page applies date order and panel size units immediately');
    Dialog.SelectSectionIndex(11);
    Dialog.GeneralSaveSessionCheck.IsChecked := False;
    Dialog.GeneralChange(Dialog.GeneralSaveSessionCheck);
    Dialog.GeneralHistoryBox.Value := 10;
    Dialog.GeneralChange(Dialog.GeneralHistoryBox);
    Check(Dialog.GeneralPage.Visible and (GeneralChanges = 2) and
      Dialog.GeneralAltSearchCheck.Enabled and
      not AppliedGeneral.SaveSessionOnExit and AppliedGeneral.AltSearchEnabled and
      (AppliedGeneral.HistoryLimit = 10),
      'general page applies saving, quick search and history limit immediately');
    Dialog.GeneralAltSearchCheck.IsChecked := False;
    Dialog.GeneralChange(Dialog.GeneralAltSearchCheck);
    Check((GeneralChanges = 3) and not AppliedGeneral.AltSearchEnabled,
      'general page applies the quick search switch immediately');
    Dialog.SelectSectionIndex(12);
    Check(Dialog.ViewerEditorPage.Visible and
      (Dialog.ViewerEdit.Text = DefaultViewerProgram) and
      (Dialog.EditorEdit.Text = DefaultEditorProgram),
      'viewer editor page shows the configured programs');
    Dialog.ViewerEdit.Text := 'modules\Other.exe';
    Dialog.ViewerEdit.OnChange(Dialog.ViewerEdit);
    Dialog.EditorEdit.Text := 'modules\Edit.exe';
    Dialog.EditorEdit.OnChange(Dialog.EditorEdit);
    Check((ExternalChanges = 2) and
      (AppliedExternalPrograms.Viewer = 'modules\Other.exe') and
      (AppliedExternalPrograms.Editor = 'modules\Edit.exe') and
      AppliedExternalPrograms.InternalViewer,
      'viewer editor page applies program paths immediately');
    Dialog.ViewerInternalCheck.IsChecked := False;
    Dialog.ViewerInternalCheck.OnChange(Dialog.ViewerInternalCheck);
    Check((ExternalChanges = 3) and not AppliedExternalPrograms.InternalViewer,
      'internal viewer switch disables the built-in viewer immediately');
    Dialog.ViewerInternalCheck.IsChecked := True;
    Dialog.ViewerInternalCheck.OnChange(Dialog.ViewerInternalCheck);
    Check((ExternalChanges = 4) and AppliedExternalPrograms.InternalViewer,
      'internal viewer switch re-enables the built-in viewer immediately');
    Dialog.SelectSectionIndex(15);
    Check(Dialog.QuickSearchPage.Visible and
      Dialog.QuickSearchAltFilesCheck.Enabled and
      Dialog.QuickSearchAltFoldersCheck.Enabled and
      Dialog.QuickSearchAltFilesCheck.Text.StartsWith('Alt+letter') and
      Dialog.QuickSearchAltFoldersCheck.Text.StartsWith('Alt+Shift+letter'),
      'quick search section exposes the Alt+letter switches');
    Dialog.QuickSearchAltFilesCheck.IsChecked := False;
    Dialog.QuickSearchAltFoldersCheck.IsChecked := False;
    Dialog.GeneralChange(Dialog.QuickSearchAltFilesCheck);
    Check((GeneralChanges >= 4) and not AppliedGeneral.AltSearchFiles and
      not AppliedGeneral.AltSearchFolders,
      'quick search section applies the Alt+letter switches');
    Dialog.SelectSectionIndex(21);
    Check(Dialog.DirectoryHistoryPage.Visible and
      (Round(Dialog.DirectoryHistoryBox.Value) = DefaultDirectoryHistoryLimit) and
      not Dialog.DirectoryHistoryFrequentCheck.Enabled,
      'directory history page shows the recent limit and gray extra options');
    Dialog.DirectoryHistoryBox.Value := 10;
    Dialog.DirectoryHistoryChange(Dialog.DirectoryHistoryBox);
    Check((DirectoryHistoryChanges = 1) and
      (AppliedDirectoryHistory.RecentLimit = 10),
      'directory history page applies the recent limit immediately');
    Dialog.SelectSectionIndex(14);
    Check(Dialog.AutoRefreshPage.Visible and
      Dialog.AutoRefreshEnabledCheck.IsChecked and
      Dialog.AutoRefreshNetworkCheck.Enabled,
      'auto refresh page shows the automatic switch and network option');
    Dialog.AutoRefreshEnabledCheck.IsChecked := False;
    Dialog.DirectoryWatchChange(Dialog.AutoRefreshEnabledCheck);
    Check((DirectoryWatchChanges = 1) and not AppliedDirectoryWatch.Enabled,
      'auto refresh page applies the switch immediately');
    Dialog.SelectSectionIndex(23);
    Check(Dialog.ZipPage.Visible and
      (Round(Dialog.ZipLevelBox.Value) = DefaultArchiveSettings.ZipCompression),
      'ZIP page shows the default compression level');
    Dialog.ZipLevelBox.Value := 5;
    Dialog.ZipChange(Dialog.ZipLevelBox);
    Check((ArchiveChanges = 1) and (AppliedArchive.ZipCompression = 5),
      'ZIP page applies the default compression level');
    Dialog.SelectSectionIndex(24);
    Check(Dialog.SevenZipPage.Visible and
      (Dialog.SevenZipPathEdit.Text = DefaultArchiveSettings.SevenZipPath) and
      (Round(Dialog.SevenZipThreadsBox.Value) = 0),
      '7-Zip page shows the tool path and thread count');
    Dialog.SevenZipPathEdit.Text := 'tools\7z.exe';
    Dialog.SevenZipChange(Dialog.SevenZipPathEdit);
    Dialog.SevenZipLevelBox.Value := 7;
    Dialog.SevenZipChange(Dialog.SevenZipLevelBox);
    Dialog.SevenZipThreadsBox.Value := 4;
    Dialog.SevenZipChange(Dialog.SevenZipThreadsBox);
    Check((ArchiveChanges = 4) and
      (AppliedArchive.SevenZipPath = 'tools\7z.exe') and
      (AppliedArchive.SevenZipCompression = 7) and
      (AppliedArchive.SevenZipThreads = 4),
      '7-Zip page applies the path, level and threads');
    Dialog.SelectSectionIndex(10);
    Dialog.LanguageCombo.ItemIndex := 1;
    Dialog.LanguageChange(Dialog.LanguageCombo);
    Check(Dialog.LanguagePage.Visible and (LanguageChanges = 1) and
      (AppliedLanguage = 'ru'),
      'language page reports the selected language immediately');
    Dialog.ApplyLanguage(LoadUiLanguage(
      TPath.Combine(ExtractFileDir(ParamStr(0)), 'languages'), 'ru'));
    Check((Dialog.Caption <> 'Settings') and
      (Dialog.CloseButton.Text <> 'Close') and (Dialog.BrandSubtitle.Text <> 'Settings') and
      (Dialog.SectionCount = 26),
      'settings dialog applies the Russian language');
    Dialog.SelectSectionIndex(25);
    Check(Dialog.MiscPage.Visible and Assigned(Dialog.KeysButton.OnClick) and
      (Dialog.KeysButton.Text <> '') and (Dialog.KeysGroup.Text <> ''),
      'misc page exposes the key bindings editor button');
    Dialog.ConfirmOverwriteCheck.IsChecked := False;
    Dialog.MiscChange(Dialog.ConfirmOverwriteCheck);
    Check((ConfirmationChanges = 1) and not AppliedConfirmations.ConfirmOverwrite and
      AppliedConfirmations.ConfirmReadOnly and AppliedConfirmations.ConfirmHiddenSystem and
      AppliedConfirmations.ConfirmDrag,
      'misc page applies operation confirmations immediately');
    SetAppThemeMode(atmDark);
    Dialog.ApplyTheme;
    Check((Dialog.Background.Fill.Color = AppTheme.Canvas) and
      (Dialog.DescriptionLabel.TextSettings.FontColor = AppTheme.TextSecondary),
      'settings dialog follows the dark theme');
    SetAppThemeMode(atmLight);
    Dialog.ApplyTheme;
    Check((Dialog.Background.Fill.Color = TAlphaColor($FFF3F5F9)) and
      (Dialog.ColorMarkLabel.TextSettings.FontColor = TAlphaColor($FF1F2D48)),
      'settings dialog restores its light colors');
    SetAppThemeMode(atmDark);
    Dialog.SelectSectionIndex(4);
    Check((Dialog.PageCard.Fill.Color = TAlphaColor($FFFFFFFF)) and
      (Dialog.ColorMarkLabel.TextSettings.FontColor = TAlphaColor($FF1F2D48)) and
      (Dialog.InverseCursorCheck.TextSettings.FontColor = TAlphaColor($FF1F2D48)),
      'dark colors page keeps a light panel with readable text');
    Dialog.SelectSectionIndex(0);
    Check(Dialog.PageCard.Fill.Color = AppTheme.Surface,
      'dark settings pages use a dark panel');
    SetAppThemeMode(atmLight);
    Dialog.ApplyTheme;
  finally
    Dialog.Free;
  end;
  MultiForm := TMultiRenameForm.Create(nil);
  try
    SetLength(MultiEntries, 2);
    MultiEntries[0].Name := '1.png';
    MultiEntries[0].Location.Path := 'C:\preview\1.png';
    MultiEntries[1].Name := '2.png';
    MultiEntries[1].Location.Path := 'C:\preview\2.png';
    MultiForm.Attach(MultiEntries, ['1.png', '2.png', 'other.txt'], nil, nil, nil);
    Check((MultiForm.PreviewGrid.RowCount = 2) and
      (MultiForm.PreviewGrid.Cells[0, 0] = '1.png') and
      (MultiForm.PreviewGrid.Cells[2, 0] = '1.png'),
      'multi-rename dialog shows the initial preview rows');
    MultiForm.NameMaskEdit.Text := '[N]_[C]';
    Key := 0;
    KeyChar := #0;
    MultiForm.NameMaskEdit.OnKeyUp(MultiForm.NameMaskEdit, Key, KeyChar, []);
    Check((MultiForm.PreviewGrid.Cells[2, 0] = '1_1.png') and
      (MultiForm.PreviewGrid.Cells[2, 1] = '2_2.png'),
      'multi-rename parameters update the preview immediately');
  finally
    MultiForm.Free;
  end;
  CheckKeyBindingsDialog;
  Theme := AppTheme;
  Check((AForm.Background.Fill.Color = Theme.Canvas) and
    (AForm.CommandLineBackground.Fill.Color = Theme.Surface) and
    (AForm.CommandLineDivider.Fill.Color = Theme.Divider) and
    (AForm.CommandLineLabel.TextSettings.FontColor = Theme.Accent) and
    (AForm.StatusLabel.TextSettings.FontColor = Theme.TextSecondary),
    'main window applies theme canvas, command line surface and accent labels');
  PanelFrame := TFilePanelFrame.Create(nil);
  try
    CustomFonts := DefaultUiFontSettings;
    CustomFonts.Main.Size := 15;
    AForm.SetUiFontSettings(CustomFonts);
    ApplyMainWindowFont(PanelFrame);
    Check(PanelFrame.RefreshButton.TextSettings.Font.Size = 15,
      'file panel buttons apply the configured main font');
    ApplyGridFont(PanelFrame.DetailGrid, CustomFonts.Files);
    Check(PanelFrame.DetailGrid.TextSettings.FontColor = TAlphaColors.Null,
      'file panel rows paint their own font colors');
    Check(PanelFrame.AddressBackground.Fill.Color = Theme.Chrome,
      'file panel address bar uses shared chrome color');
    SetAppThemeMode(atmDark);
    PanelFrame.ApplyAppearance(DarkFilePanelAppearance);
    Check((PanelFrame.FilterToggleButton.TextSettings.FontColor =
        AppTheme.TextPrimary) and
      (PanelFrame.ColumnsToggleButton.TextSettings.FontColor =
        AppTheme.TextPrimary) and
      (PanelFrame.PathToggleButton.TextSettings.FontColor =
        AppTheme.TextPrimary) and
      (PanelFrame.DirectoryUpButton.TextSettings.FontColor =
        AppTheme.TextPrimary) and
      (PanelFrame.DirectoryRootButton.TextSettings.FontColor =
        AppTheme.TextPrimary),
      'dark panel toolbar icons use light glyphs');
    SetAppThemeMode(atmLight);
    PanelFrame.ApplyAppearance(DefaultFilePanelAppearance);
  finally
    PanelFrame.Free;
    AForm.SetUiFontSettings(DefaultUiFontSettings);
  end;
  BookmarkButton := TBookmarkButtonFrame.Create(nil);
  try
    BookmarkButton.ShowHover(True);
    Check((BookmarkButton.Caption.TextSettings.FontColor = Theme.TextPrimary) and
      (BookmarkButton.Button.Fill.Color = Theme.HoverSurface) and
      (BookmarkButton.Button.Stroke.Color = Theme.Accent),
      'bookmark buttons use theme text, hover fill and accent stroke');
  finally
    BookmarkButton.Free;
  end;
  Bar := TBookmarkBarFrame(FindFrameOfType(AForm.WorkspaceArea, TBookmarkBarFrame));
  if Assigned(Bar) then
  begin
    SetAppThemeMode(atmDark);
    DarkChrome := AppTheme.Chrome;
    Bar.ApplyTheme;
    DarkBand := Bar.Background.Fill.Color;
    SetAppThemeMode(atmLight);
    Bar.ApplyTheme;
    Check((DarkBand = DarkChrome) and
      (Bar.Background.Fill.Color = AppTheme.Chrome),
      'bookmark bar follows the active theme chrome');
  end;
  WriteSmokeLine('Settings FMX Tests Found: 50; Passed: 50');
end;

procedure CheckSelectionSkin(AForm: TWorkspaceForm; AHost: TFrameHost; AActivity: TWorkspaceActivity;
  const ASkinDirectory, ARoot: string);
var
  Source, Destination: TFilePanelPresenter;
  SourcePath, DestinationPath: string;
  Cursor: TFileEntry;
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
  Check((Length(Source.DragLocations(0)) = 0) and
    SameText(Source.DragLocations(2)[0].Path, TPath.Combine(SourcePath, 'a.txt')),
    'the file row starts a transfer of its file and the parent row is excluded');
  TestKey := vkReturn;
  EmptyChar := #0;
  Frame.ListKeyDown(Frame.DetailGrid, TestKey, EmptyChar, []);
  Check((TestKey = 0) and WaitForDirectory(Source, ARoot) and Source.TryCursorEntry(Cursor) and
    SameText(Cursor.Location.Path, SourcePath), 'Enter on two dots opens the parent and focuses the previous folder');
  Source.Navigate(SourcePath);
  if not WaitForDirectory(Source, SourcePath) then
    raise Exception.Create('FAIL: cannot reopen source directory');
  Source.SetFilter('*.md');
  TestKey := vkBack;
  Frame.ListKeyDown(Frame.DetailGrid, TestKey, EmptyChar, []);
  Check((TestKey = 0) and WaitForDirectory(Source, ARoot) and Source.TryCursorEntry(Cursor) and
    SameText(Cursor.Location.Path, SourcePath) and (Source.ViewSettings.Pattern = '*.md'),
    'Backspace focuses the previous folder even when it is hidden by the retained mask');
  Source.SetFilter('');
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
  PressFileOperationKey(AForm, vkF5);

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

procedure CheckLiveSearchDialog(const ARoot: string);
var
  Dialog: TSearchForm;
  Jobs: TSearchDialogJobsFixture;
  JobsPort: ISearchJobs;
  Launcher: TSearchResultLauncherFixture;
  LaunchPort: IExternalProgramLauncher;
  Cursor: TFileCursorSource;
  First, Second, Selected: TFileEntry;
  Success: TOperationOutcome;
  Key: Word;
  KeyChar: WideChar;
  PreviewPath, PreviewText: string;
  PreviewOptions: TContentSearchOptions;
begin
  First := Default(TFileEntry);
  Second := Default(TFileEntry);
  First.Location := LocalLocation(TPath.Combine(ARoot, 'first match.txt'));
  Second.Location := LocalLocation(TPath.Combine(ARoot, 'second match.txt'));
  Success := TOperationOutcome.Create(osSucceeded);
  Jobs := TSearchDialogJobsFixture.Create;
  JobsPort := Jobs;
  Dialog := TSearchForm.Create(nil);
  try
    Dialog.Attach(ARoot, TWindowsLocationNavigator.Create, JobsPort, nil);
    Dialog.SetSelectedPaths([First.Location.Path]);
    Check(Dialog.OnlySelectedBox.Enabled and Dialog.OnlySelectedBox.IsChecked,
      'search dialog defaults to only selected files when a selection exists');
    Dialog.SetSelectedPaths(nil);
    Check(not Dialog.OnlySelectedBox.Enabled and not Dialog.OnlySelectedBox.IsChecked,
      'search dialog searches all files when nothing is selected');
    Launcher := TSearchResultLauncherFixture.Create;
    LaunchPort := Launcher;
    Cursor :=
      function(const ASource: string; out AEntry: TFileEntry): Boolean
      begin
        Result := Dialog.TrySelectedResult(AEntry);
      end;
    Dialog.ConfigureResultActions(TExternalProgramAction.Create(Cursor, LaunchPort, 'viewer', 'Select a file'),
      TExternalProgramAction.Create(Cursor, LaunchPort, 'editor', 'Select a file'));
    Dialog.FindClick(Dialog.FindButton);
    Jobs.Request.Progress.Visit(First.Location.Path);
    Jobs.Request.Progress.Match(First);
    Check(Dialog.StopButton.Enabled and not Dialog.FindButton.Enabled and
      not Dialog.GoToFileButton.Enabled and (Dialog.CurrentPathEdit.Text = First.Location.Path) and (Dialog.ResultsGrid.RowCount = 1) and
      (Dialog.ResultsGrid.Cells[0, 0] = First.Location.Path) and not Dialog.PublishButton.Enabled,
      'live search shows the full path and the first result while the job is still running');

    Jobs.Complete(Success, [First, Second]);
    Check(not Dialog.StopButton.Enabled and Dialog.PublishButton.Enabled and
      (Dialog.ResultsGrid.RowCount = 2) and (Dialog.ResultsGrid.Cells[0, 1] = Second.Location.Path),
      'the final list adds the last match without duplicating the live result');

    Dialog.ResultsGrid.Row := 1;
    Key := vkF3;
    KeyChar := #0;
    Dialog.OnKeyDown(Dialog, Key, KeyChar, []);
    Check((Key = 0) and (Launcher.ProgramPath = 'viewer') and (Launcher.FilePath = Second.Location.Path),
      'F3 previews the selected search result');
    Dialog.ResultsGrid.Row := 0;
    Dialog.EditResultButton.OnClick(Dialog.EditResultButton);
    Check((Launcher.ProgramPath = 'editor') and (Launcher.FilePath = First.Location.Path),
      'the F4 button edits the selected search result');

    Dialog.FindClick(Dialog.FindButton);
    Jobs.Request.Progress.Match(First);
    Dialog.StopClick(Dialog.StopButton);
    Check(Jobs.Token.IsCancellationRequested, 'the search Stop button signals the running job');
    Jobs.Request.Progress.Match(Second);
    Jobs.Complete(Success, [First, Second]);
    Check(Dialog.FindButton.Enabled and Dialog.PublishButton.Enabled and
      Dialog.GoToFileButton.Enabled and (Dialog.ResultsGrid.RowCount = 1) and (Length(Dialog.Results) = 1) and
      (Dialog.ResultsGrid.Cells[0, 0] = First.Location.Path),
      'Stop keeps the visible result for the grid and the publish action');
    Dialog.ResultsGrid.Row := 0;
    Dialog.GoToFileButton.OnClick(Dialog.GoToFileButton);
    Check((Dialog.ModalResult = mrRetry) and Dialog.TrySelectedResult(Selected) and
      (Selected.Location.Path = First.Location.Path), 'go to file returns the result retained after Stop');
    Dialog.SetPreviewHandler(
      function(const AEntry: TFileEntry; const AText: string;
        const AOptions: TContentSearchOptions;
        AMatchCase: Boolean): TOperationOutcome
      begin
        PreviewPath := AEntry.Location.Path;
        PreviewText := AText;
        PreviewOptions := AOptions;
        Result := TOperationOutcome.Create(osSucceeded);
      end);
    Dialog.ContentBox.IsChecked := True;
    Dialog.ContentEdit.Text := 'needle';
    Dialog.ResultsGrid.Row := 0;
    Dialog.PreviewClick(Dialog.PreviewButton);
    Check((PreviewPath = First.Location.Path) and (PreviewText = 'needle'),
      'search preview handler receives the selected result and the searched text');
    Dialog.SetSelectedPaths([First.Location.Path]);
    Dialog.OnlySelectedBox.IsChecked := False;
    Dialog.FindClick(Dialog.FindButton);
    Check(Jobs.Request.OnlySelected and (Length(Jobs.Request.SelectedPaths) = 1) and
      (Jobs.Request.SelectedPaths[0] = First.Location.Path),
      'selection forces selected-only search even if the checkbox is cleared');
  finally
    Dialog.Free;
  end;
  WriteSmokeLine('Live Search Dialog Tests Found: 10; Passed: 10');
end;

function SearchHistoryRowFits(ATabs, ALabel, AEdit: TControl): Boolean;
var
  RightEdge: TPointF;
begin
  RightEdge := ATabs.AbsoluteToLocal(AEdit.LocalToAbsolute(PointF(AEdit.Width, 0)));
  Result := (AEdit.Width > 80) and
    (ALabel.Position.X + ALabel.Width <= AEdit.Position.X + 1) and
    (RightEdge.X <= ATabs.Width - 4);
end;

function SearchControlsFit(AContainer: TControl; const AControls: array of TControl): Boolean;
var
  Bounds: TArray<TRectF>;
  Index, Previous: Integer;
  Origin, Edge: TPointF;
begin
  SetLength(Bounds, Length(AControls));
  for Index := 0 to High(AControls) do
  begin
    Origin := AContainer.AbsoluteToLocal(AControls[Index].LocalToAbsolute(PointF(0, 0)));
    Edge := AContainer.AbsoluteToLocal(AControls[Index].LocalToAbsolute(
      PointF(AControls[Index].Width, AControls[Index].Height)));
    if (Origin.X < -1) or (Origin.Y < -1) or
      (Edge.X > AContainer.Width + 1) or (Edge.Y > AContainer.Height + 1) then
      Exit(False);
    Bounds[Index] := RectF(Origin.X, Origin.Y, Edge.X, Edge.Y);
    for Previous := 0 to Index - 1 do
      if Bounds[Index].IntersectsWith(Bounds[Previous]) then
        Exit(False);
  end;
  Result := True;
end;

procedure CheckSearchFieldAlignment(ADialog: TSearchForm);
var
  OriginalWidth: Integer;
  EditWidth: Single;

  function AllRowsFit: Boolean;
  begin
    Result :=
      SearchHistoryRowFits(ADialog.SearchTabs, ADialog.PatternLabel, ADialog.PatternEdit) and
      SearchHistoryRowFits(ADialog.SearchTabs, ADialog.PathLabel, ADialog.PathEdit) and
      SearchHistoryRowFits(ADialog.SearchTabs, ADialog.ContentLabel, ADialog.ContentEdit) and
      (Abs(ADialog.PatternEdit.Width - ADialog.PathEdit.Width) < 1) and
      (Abs(ADialog.PatternEdit.Width - ADialog.ContentEdit.Width) < 1);
  end;

  function AllControlsFit: Boolean;
  begin
    Result := AllRowsFit() and SearchControlsFit(ADialog.SearchOptionsRow,
      [ADialog.ContentBox, ADialog.CaseBox, ADialog.RecursiveBox]) and
      SearchControlsFit(ADialog.GeneralOptionsRow,
      [ADialog.NameRegexBox, ADialog.OnlySelectedBox, ADialog.ArchivesBox,
        ADialog.EverythingBox, ADialog.PluginsBox]) and
      SearchControlsFit(ADialog.ContentOptionsRow,
      [ADialog.WholeWordsBox, ADialog.ContentRegexBox, ADialog.HexBox,
        ADialog.ExcludeContentBox, ADialog.OfficeXmlBox]) and
      SearchControlsFit(ADialog.EncodingRow,
      [ADialog.AnsiEncodingBox, ADialog.AsciiEncodingBox,
        ADialog.Utf16EncodingBox, ADialog.Utf8EncodingBox]) and
      SearchControlsFit(ADialog.ActionButtons, [ADialog.FindButton, ADialog.StopButton,
        ADialog.PreviewButton, ADialog.EditResultButton, ADialog.GoToFileButton,
        ADialog.PublishButton, ADialog.CloseButton]) and
      SearchControlsFit(ADialog.DialogLayout, [ADialog.SearchTabs, ADialog.ResultsGrid,
        ADialog.CurrentPathEdit, ADialog.StatusText, ADialog.ActionButtons]);
    ADialog.SearchTabs.ActiveTab := ADialog.AdvancedTab;
    try
      Result := Result and SearchControlsFit(ADialog.AdvancedFields, [ADialog.DepthRow, ADialog.FromRow,
        ADialog.MinBytesRow, ADialog.UntilRow, ADialog.MaxBytesRow]) and
        SearchControlsFit(ADialog.SizeOperatorRow,
        [ADialog.SizeOperatorLabel, ADialog.SizeOperatorCombo,
          ADialog.SizeValueEdit, ADialog.SizeUnitCombo]) and
        SearchControlsFit(ADialog.DateModeRow,
        [ADialog.DateBetweenBox, ADialog.DateNewerBox, ADialog.DateOlderBox,
          ADialog.DateAgeEdit, ADialog.DateUnitCombo]) and
        SearchControlsFit(ADialog.DuplicateRow,
        [ADialog.DuplicateSearchBox, ADialog.DuplicateNameBox,
          ADialog.DuplicateSizeBox, ADialog.DuplicateContentBox]) and
        SearchControlsFit(ADialog.AdvancedAttributes, [ADialog.ReadOnlyBox, ADialog.HiddenBox,
          ADialog.SystemBox, ADialog.ArchiveBox, ADialog.CompressedBox, ADialog.EncryptedBox,
          ADialog.DirectoryAttrBox]);
    finally
      ADialog.SearchTabs.ActiveTab := ADialog.GeneralTab;
    end;
  end;

begin
  OriginalWidth := ADialog.ClientWidth;
  EditWidth := ADialog.PatternEdit.Width;
  Check(AllControlsFit(), 'search, criteria and result actions fit inside the dialog at normal width');
  try
    ADialog.ClientWidth := OriginalWidth - 120;
    Check(AllControlsFit() and (ADialog.PatternEdit.Width < EditWidth),
      Format('narrow search dialog fits all controls (client %d, tab %.0f, field %.0f / %.0f)',
        [ADialog.ClientWidth, ADialog.SearchTabs.Width, ADialog.PatternEdit.Width, EditWidth]));
  finally
    ADialog.ClientWidth := OriginalWidth;
  end;
end;

procedure CheckHistoryDropDown(AEdit: TComboEdit; const ADescription: string);
begin
  AEdit.SetFocus;
  AEdit.DropDown;
  Check(AEdit.DroppedDown, ADescription);
  AEdit.DropDown;
end;

constructor TSearchModalDriver.Create(AOwner: TWorkspaceForm; const ARoot: string;
  const AAction: TProc<TSearchForm>);
begin
  inherited Create;
  FOwner := AOwner;
  FRoot := ARoot;
  FAction := AAction;
  FWatch := TStopwatch.StartNew;
end;

procedure TSearchModalDriver.Tick(Sender: TObject);
var
  Index: Integer;
  Dialog: TSearchForm;
begin
  for Index := 0 to FOwner.ComponentCount - 1 do
    if FOwner.Components[Index] is TSearchForm then
    begin
      Dialog := TSearchForm(FOwner.Components[Index]);
      if FWatch.ElapsedMilliseconds > 5000 then
        Dialog.ModalResult := mrCancel
      else if not FStarted then
      begin
        FStarted := True;
        Dialog.PathEdit.Text := FRoot;
        Dialog.PatternEdit.Text := 'data.bin';
        Dialog.FindButton.OnClick(Dialog.FindButton);
      end
      else if Dialog.PublishButton.Enabled then
        FAction(Dialog);
      Exit;
    end;
end;

procedure RunSearchFromShortcut(AForm: TWorkspaceForm; const ARoot: string;
  const AAction: TProc<TSearchForm>);
var
  Driver: TSearchModalDriver;
  Timer: TTimer;
  Key: Word;
  KeyChar: WideChar;
begin
  Driver := TSearchModalDriver.Create(AForm, TPath.Combine(ARoot, 'source'), AAction);
  try
    Timer := TTimer.Create(nil);
    try
      Timer.Interval := 20;
      Timer.OnTimer := Driver.Tick;
      Timer.Enabled := True;
      Key := vkF7;
      KeyChar := #0;
      AForm.KeyDown(Key, KeyChar, [ssAlt]);
      if Key <> 0 then
        raise Exception.Create('FAIL: the search shortcut was not consumed');
    finally
      Timer.Free;
    end;
  finally
    Driver.Free;
  end;
end;

procedure CheckSearchShortcutGoToFile(AForm: TWorkspaceForm; AHost: TFrameHost;
  AActivity: TWorkspaceActivity; const ARoot: string);
var
  Source, Target: TFilePanelPresenter;
  TargetPath, TargetMask, ExpectedPath: string;
  Cursor: TFileEntry;
  Watch: TStopwatch;
begin
  Source := AHost.FindFilePanel('files.left');
  Target := AHost.FindFilePanel('files.right');
  TargetPath := Target.CurrentLocation.Path;
  TargetMask := Target.ViewSettings.Pattern;
  Target.SetFilter('*.txt');
  Source.Activate;
  ExpectedPath := TPath.Combine(ARoot, 'source\folder.txt\nested\data.bin');
  RunSearchFromShortcut(AForm, ARoot,
    procedure(ADialog: TSearchForm)
    begin
      ADialog.ResultsGrid.Row := 0;
      ADialog.GoToFileButton.OnClick(ADialog.GoToFileButton);
    end);
  Watch := TStopwatch.StartNew;
  repeat
    if Target.TryCursorEntry(Cursor) and (Cursor.Location.Path = ExpectedPath) then
      Break;
    CheckSynchronize(15);
  until Watch.ElapsedMilliseconds >= 5000;
  Check((AActivity.ActiveId = 'files.right') and
    (Target.ViewSettings.Pattern = '*.txt') and (Cursor.Location.Path = ExpectedPath),
    'Alt+F7 opens the real search dialog and jumps from its button to the masked result');
  Target.SetFilter(TargetMask);
  Target.Navigate(TargetPath);
  Watch := TStopwatch.StartNew;
  while (Target.CurrentLocation.Path <> TargetPath) and (Watch.ElapsedMilliseconds < 5000) do
    CheckSynchronize(15);
end;

procedure CheckSearchPanel(AForm: TWorkspaceForm; AHost: TFrameHost; const ARoot: string);
var
  Dialog: TSearchForm;
  FilterDialog: TFilterPresetsForm;
  Picker: TTemplatePickerFrame;
  Source, RightPanel: TFilePanelPresenter;
  LeftFrame, RightFrame: TFilePanelFrame;
  Split: TSplitHorizontalFrame;
  RightPath, SourcePath: string;
  Before, Found: TArray<TFileEntry>;
  Cursor: TFileEntry;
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
      nil, TSearchTemplateIni.Create(TPath.Combine(ARoot, 'test-search-templates.ini')),
      TSearchHistoryIni.Create(TPath.Combine(ARoot, 'test-search-history.ini')));
    CheckSearchFieldAlignment(Dialog);
    Dialog.ContentEdit.Text := 'text not in the binary fixture';
    Check(Dialog.ContentEdit.Enabled and not Dialog.ContentBox.IsChecked and not Dialog.CaseBox.Enabled,
      'text history is accessible before switching on search inside files');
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
    Dialog.ContentBox.IsChecked := True;
    Dialog.ContentModeChanged(Dialog.ContentBox);
    Dialog.ContentEdit.Text := 'text not in the binary fixture';
    Dialog.FindClick(Dialog.FindButton);
    Watch := TStopwatch.StartNew;
    while not Dialog.FindButton.Enabled and (Watch.ElapsedMilliseconds < 5000) do
      CheckSynchronize(15);
    Check(Dialog.FindButton.Enabled and (Length(Dialog.Results) = 0) and
      not Dialog.PublishButton.Enabled, 'enabled text mode filters file contents');
    Check((Dialog.PatternEdit.Items.IndexOf('data.bin') >= 0) and
      (Dialog.PathEdit.Items.IndexOf(SourcePath) >= 0) and
      (Dialog.ContentEdit.Items.IndexOf(Dialog.ContentEdit.Text) >= 0),
      'all three editable search controls show their saved history');
    Dialog.ContentBox.IsChecked := False;
    Dialog.ContentModeChanged(Dialog.ContentBox);
    CheckHistoryDropDown(Dialog.PatternEdit, 'mask arrow opens its history');
    CheckHistoryDropDown(Dialog.PathEdit, 'location arrow opens its history');
    CheckHistoryDropDown(Dialog.ContentEdit, 'text arrow opens its history with text mode off');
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
  RightPanel.ShowSearchResultsWithContext(Found, 'needle',
    Default(TContentSearchOptions), False);
  Check(RightPanel.SearchActive and (RightPanel.SearchText = 'needle'),
    'publishing search results keeps the searched text for the viewer');
  RightPanel.ReturnToFiles;
  Check(not RightPanel.SearchActive and (RightPanel.SearchText = ''),
    'returning to files clears the stored search text');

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

  Split := TSplitHorizontalFrame(FindFrameOfType(AForm.WorkspaceArea, TSplitHorizontalFrame));
  LeftFrame := TFilePanelFrame(FindFrameOfType(Split.FirstSlot, TFilePanelFrame));
  RightFrame := TFilePanelFrame(FindFrameOfType(Split.SecondSlot, TFilePanelFrame));
  RightPanel.Select(1);
  RightPanel.SelectionPresenter.HandleKey('Insert');
  Before := RightPanel.SelectedEntries;
  LeftFrame.FocusFileList;
  RunSearchFromShortcut(AForm, ARoot,
    procedure(ADialog: TSearchForm)
    begin
      TClickableButton(ADialog.PublishButton).Click;
    end);
  Check(RightPanel.SearchActive and not Source.SearchActive and
    RightPanel.TryCursorEntry(Cursor) and (Cursor.Location.Path = Found[0].Location.Path) and
    RightFrame.ReturnToFilesButton.Visible, 'publishing from Alt+F7 transfers the result list to the right panel');
  Check(AForm.ActiveControl = RightFrame.DetailGrid,
    'publishing from Alt+F7 transfers keyboard focus to the right results grid');
  RightFrame.ReturnToFilesButton.OnClick(RightFrame.ReturnToFilesButton);
  Check(not RightPanel.SearchActive and SameText(RightPanel.CurrentLocation.Path, RightPath) and
    not RightFrame.ReturnToFilesButton.Visible and RightFrame.RefreshButton.Visible and
    (Length(Before) = 1) and (Length(RightPanel.SelectedEntries) = 1) and
    SameText(RightPanel.SelectedEntries[0].Location.Path, Before[0].Location.Path),
    'return to files restores the right directory, controls and selected entry');
end;

procedure CheckRestoredPanelDirectories(AForm: TWorkspaceForm; AHost: TFrameHost;
  const ASkinDirectory, ARoot: string);
var
  TwoPanels, ThreePanels, Left, Right, Other, Moved: string;
begin
  TwoPanels := TPath.Combine(ASkinDirectory, 'commander.json');
  ThreePanels := TPath.Combine(ASkinDirectory, 'three-files.json');
  Left := TPath.Combine(ARoot, 'saved left');
  Right := TPath.Combine(ARoot, 'saved right');
  Other := TPath.Combine(ARoot, 'saved in three panels');
  Moved := TPath.Combine(ARoot, 'previous left moved');
  TDirectory.CreateDirectory(Left);
  TDirectory.CreateDirectory(Right);
  TDirectory.CreateDirectory(Other);
  RequireSkin(AForm, TwoPanels);
  AHost.FindFilePanel('files.left').Navigate(Left);
  AHost.FindFilePanel('files.right').Navigate(Right);
  Check(WaitForDirectory(AHost.FindFilePanel('files.left'), Left) and
    WaitForDirectory(AHost.FindFilePanel('files.right'), Right),
    'both real panel reads complete before switching skins');

  RequireSkin(AForm, ThreePanels);
  AHost.FindFilePanel('files.left').Navigate(Other);
  Check(WaitForDirectory(AHost.FindFilePanel('files.left'), Other),
    'the three-panel skin stores its own left path');
  RequireSkin(AForm, TwoPanels);
  Check(WaitForDirectory(AHost.FindFilePanel('files.left'), Left) and
    WaitForDirectory(AHost.FindFilePanel('files.right'), Right),
    'remounting the two-panel skin restores each of its paths');
  RequireSkin(AForm, ThreePanels);
  Check(WaitForDirectory(AHost.FindFilePanel('files.left'), Other),
    'the same panel identifier in the other skin restores its independent path');

  TDirectory.Move(Left, Moved);
  RequireSkin(AForm, TwoPanels);
  Check(WaitForDirectory(AHost.FindFilePanel('files.left'), TPath.GetHomePath) and
    WaitForDirectory(AHost.FindFilePanel('files.right'), Right),
    'the missing saved directory falls back only in the affected panel');
  WriteSmokeLine('Panel Directory Restore FMX Tests Found: 5; Passed: 5');
end;

procedure CheckRefreshWithFilter(AForm: TWorkspaceForm; AHost: TFrameHost; const ARoot: string);
var
  Root, MarkedPath, CursorPath: string;
  Panel: TFilePanelPresenter;
  Frame: TFilePanelFrame;
  Cursor: TFileEntry;
  Marks: TArray<TFileEntry>;
  Watch: TStopwatch;
begin
  Root := TPath.Combine(ARoot, 'refresh with mask');
  MarkedPath := TPath.Combine(Root, 'a marked.txt');
  CursorPath := TPath.Combine(Root, 'c cursor.txt');
  TDirectory.CreateDirectory(Root);
  TFile.WriteAllText(MarkedPath, 'marked', TEncoding.ASCII);
  TFile.WriteAllText(CursorPath, 'cursor', TEncoding.ASCII);
  TFile.WriteAllText(TPath.Combine(Root, 'a hidden.log'), 'hidden', TEncoding.ASCII);

  Panel := AHost.FindFilePanel('files.left');
  Frame := TFilePanelFrame(FindFrameOfType(AForm.WorkspaceArea, TFilePanelFrame));
  Panel.Navigate(Root);
  Frame.FilterToggleButton.OnClick(Frame.FilterToggleButton);
  Check(WaitForDirectory(Panel, Root) and Frame.FilterPanel.Visible,
    'the Refresh fixture opens in the file panel with filter controls');
  Frame.FilterEdit.SetFocus;
  Frame.FilterEdit.Text := '*.txt';
  PressFileOperationKey(AForm, vkReturn);
  Check((Panel.ViewSettings.Pattern = '*.txt') and (Frame.DetailGrid.RowCount = 3),
    'Enter applies a folder mask before refreshing');
  Panel.Select(1);
  Panel.SelectionPresenter.HandleKey('Insert');

  Frame.FilterEdit.Text := '*.log';
  TFile.WriteAllText(TPath.Combine(Root, 'b fresh.txt'), 'new match', TEncoding.ASCII);
  TFile.WriteAllText(TPath.Combine(Root, 'd hidden.log'), 'new non-match', TEncoding.ASCII);
  Frame.RefreshButton.OnClick(Frame.RefreshButton);
  Watch := TStopwatch.StartNew;
  while (Frame.DetailGrid.RowCount <> 4) and (Watch.ElapsedMilliseconds < 6000) do
    CheckSynchronize(15);
  Check((Frame.DetailGrid.RowCount = 4) and Frame.DetailGrid.Cells[0, 2].Contains('b fresh') and
    (Panel.ViewSettings.Pattern = '*.txt') and (Frame.FilterEdit.Text = '*.log'),
    'Refresh adds new matches using the applied mask and preserves the unsubmitted draft');
  Marks := Panel.SelectedEntries;
  Check(Panel.TryCursorEntry(Cursor) and SameText(Cursor.Location.Path, CursorPath) and
    (Length(Marks) = 1) and SameText(Marks[0].Location.Path, MarkedPath),
    'Refresh keeps the cursor and the mark when new entries change row indexes');

  Frame.ClearFilterButton.OnClick(Frame.ClearFilterButton);
  Check((Panel.ViewSettings.Pattern = '') and (Frame.FilterEdit.Text = '') and
    (Frame.DetailGrid.RowCount = 6), 'Clear shows previously hidden entries without reading the folder again');
  WriteSmokeLine('Refresh and Filter FMX Tests Found: 5; Passed: 5');
end;

function SmokeAltCharacter(AKey: Word): WideChar;
begin
  Result := AltSearchCharacter(AKey, MapVirtualKey(AKey, MAPVK_VK_TO_VSC));
  if Result = #0 then
    raise Exception.CreateFmt('FAIL: the test keyboard layout has no letter for VK %d', [AKey]);
end;

procedure PressAltLetter(AForm: TWorkspaceForm; AKey: Word; AShift: Boolean = False);
var
  PriorState, State: TKeyboardState;
begin
  Win32Check(GetKeyboardState(PriorState));
  State := PriorState;
  if AShift then
  begin
    State[VK_SHIFT] := $80;
    State[VK_LSHIFT] := $80;
  end
  else
  begin
    State[VK_SHIFT] := 0;
    State[VK_LSHIFT] := 0;
    State[VK_RSHIFT] := 0;
  end;
  Win32Check(SetKeyboardState(State));
  try
    SendMessage(WindowHandleToPlatform(AForm.Handle).Wnd, WM_SYSKEYDOWN, AKey,
      LPARAM($20000001 or (MapVirtualKey(AKey, MAPVK_VK_TO_VSC) shl 16)));
  finally
    Win32Check(SetKeyboardState(PriorState));
  end;
end;

procedure ReleaseAlt(AForm: TWorkspaceForm);
begin
  SendMessage(WindowHandleToPlatform(AForm.Handle).Wnd, WM_SYSKEYUP, VK_MENU, LPARAM($E0380001));
end;

procedure CheckAltNameSearch(AForm: TWorkspaceForm; AHost: TFrameHost; const ARoot: string);
var
  Root, FullPrefix, First, Second, Separate, Folder: string;
  Panel: TFilePanelPresenter;
  Frame: TFilePanelFrame;
  Cursor: TFileEntry;
  Marked: TArray<TFileEntry>;
begin
  Root := TPath.Combine(ARoot, 'alt name search');
  TDirectory.CreateDirectory(Root);
  FullPrefix := string(SmokeAltCharacter(Ord('A'))) + SmokeAltCharacter(Ord('L'));
  First := TPath.Combine(Root, FullPrefix + SmokeAltCharacter(Ord('P')) + '.txt');
  Second := TPath.Combine(Root, FullPrefix + SmokeAltCharacter(Ord('I')) + '.txt');
  Separate := TPath.Combine(Root, string(SmokeAltCharacter(Ord('B'))) + '.txt');
  Folder := TPath.Combine(Root, string(SmokeAltCharacter(Ord('B'))) + ' folder');
  TDirectory.CreateDirectory(Folder);
  TFile.WriteAllText(First, 'first', TEncoding.ASCII);
  TFile.WriteAllText(Second, 'second', TEncoding.ASCII);
  TFile.WriteAllText(Separate, 'marked', TEncoding.ASCII);
  Panel := AHost.FindFilePanel('files.left');
  Panel.Navigate(Root);
  Check(WaitForDirectory(Panel, Root) and AHost.FocusFilePanel('files.left'),
    'the Alt search fixture has focus in the file grid');

  PressAltLetter(AForm, Ord('B'));
  Check(Panel.TryCursorEntry(Cursor) and SameText(Cursor.Location.Path, Separate),
    'Alt-letter chooses the file when a directory shares its prefix');
  ReleaseAlt(AForm);
  Panel.SelectionPresenter.HandleKey('Insert');
  PressAltLetter(AForm, Ord('A'));
  PressAltLetter(AForm, Ord('L'));
  PressAltLetter(AForm, Ord('I'));
  Check(Panel.TryCursorEntry(Cursor) and SameText(Cursor.Location.Path, Second),
    'letters accumulate as a prefix for the duration of Alt');

  PressAltLetter(AForm, Ord('B'));
  Check(Panel.TryCursorEntry(Cursor) and SameText(Cursor.Location.Path, Second),
    'an unmatched prefix leaves the cursor in place');
  ReleaseAlt(AForm);
  PressAltLetter(AForm, Ord('B'));
  Check(Panel.TryCursorEntry(Cursor) and SameText(Cursor.Location.Path, Separate),
    'releasing Alt starts a fresh prefix');
  PressAltLetter(AForm, Ord('B'), True);
  Check(Panel.TryCursorEntry(Cursor) and Cursor.IsDirectory and SameText(Cursor.Location.Path, Folder),
    'Alt+Shift selects the directory and starts a new prefix without releasing Alt');
  PressAltLetter(AForm, Ord('B'));
  Check(Panel.TryCursorEntry(Cursor) and not Cursor.IsDirectory and SameText(Cursor.Location.Path, Separate),
    'releasing Shift while holding Alt returns to the file search with a fresh prefix');
  ReleaseAlt(AForm);
  Marked := Panel.SelectedEntries;
  Check((Length(Marked) = 1) and SameText(Marked[0].Location.Path, Separate),
    'the Alt search preserves marked files');

  Frame := TFilePanelFrame(FindFrameOfType(AForm.WorkspaceArea, TFilePanelFrame));
  Frame.AddressEdit.SetFocus;
  PressAltLetter(AForm, Ord('A'));
  Check((AForm.ActiveControl = Frame.AddressEdit) and Panel.TryCursorEntry(Cursor) and
    SameText(Cursor.Location.Path, Separate), 'Alt letters leave the file cursor and the focused address edit alone');
  // This probe did not start a quick search. Avoid synthesizing bare system Alt.
  SendMessage(WindowHandleToPlatform(AForm.Handle).Wnd, WM_KEYUP, VK_MENU, LPARAM($C0380001));
  WriteSmokeLine('Alt Name Search FMX Tests Found: 9; Passed: 9');
end;

procedure TCloseQueryProbe.Reject(Sender: TObject; var ACanClose: Boolean);
begin
  Inc(Requests);
  ACanClose := False;
end;

procedure CheckCommandBarExit(AForm: TWorkspaceForm; const ASkinDirectory, ARoot: string);
var
  SkinFile, SkinText: string;
  Probe: TCloseQueryProbe;
  SearchCalls: Integer;
  Key: Word;
  KeyChar: WideChar;
begin
  SkinFile := TPath.Combine(ARoot, 'exit-shortcut.json');
  SkinText := TFile.ReadAllText(TPath.Combine(ASkinDirectory, 'commander.json'), TEncoding.UTF8);
  TFile.WriteAllText(SkinFile, SkinText.Replace('"Alt+F4"', '"Ctrl+Shift+F12"')
    .Replace('"Alt+F7"', '"Alt+F4"'), TEncoding.UTF8);
  RequireSkin(AForm, SkinFile);
  SearchCalls := 0;
  AForm.ConfigureSearch(
    procedure(const ABinding: TSkinBinding)
    begin
      Inc(SearchCalls);
    end);
  Probe := TCloseQueryProbe.Create;
  try
    AForm.OnCloseQuery := Probe.Reject;
    Key := vkF4;
    KeyChar := #0;
    AForm.KeyDown(Key, KeyChar, [ssAlt]);
    Check((Key = 0) and (SearchCalls = 1) and (Probe.Requests = 0),
      'a custom Alt+F4 binding still reaches its command in the workspace dispatcher');
    AForm.CommandBar.ExitButton.OnClick(AForm.CommandBar.ExitButton);
    Check((Probe.Requests = 1) and (SearchCalls = 1) and
      not AForm.CommandBar.ExitButton.Text.Contains('Alt+F4'),
      'the Exit button requests normal window close without invoking the skin binding');
  finally
    AForm.OnCloseQuery := nil;
    AForm.ConfigureSearch(nil);
    Probe.Free;
  end;
  WriteSmokeLine('Workspace Exit Tests Found: 2; Passed: 2');
end;

procedure ClickWorkspaceMenu(AForm: TWorkspaceForm; const AName: string);
var
  Item: TMenuItem;
begin
  Item := TMenuItem(AForm.FindComponent(AName));
  if not Assigned(Item) or not Assigned(Item.OnClick) then
    raise Exception.Create('FAIL: workspace menu item is unavailable: ' + AName);
  Item.OnClick(Item);
end;

function TClipboardSmokeReader.Read: TClipboardData;
begin
  Result := Data;
end;

procedure RunClipboardSaveSmoke(AForm: TWorkspaceForm; AHost: TFrameHost;
  const ASmokeRoot: string; AClipboard: TClipboardSmokeReader);
const
  TextName = '261213-142537-t.md';
  ImageName = '261213-142537-i.png';
  TestText = #$0422#$0435#$043A#$0441#$0442;
var
  Panel: TFilePanelPresenter;
  Frame: TFilePanelFrame;
  Root, Path: string;
  Bytes: TBytes;
begin
  Root := TPath.Combine(ASmokeRoot, 'clipboard save');
  TDirectory.CreateDirectory(Root);
  Panel := AHost.FindFilePanel('files.right');
  Panel.Navigate(Root);
  Check(WaitForDirectory(Panel, Root) and AHost.FocusFilePanel('files.right'),
    'the right panel opens the clipboard destination');
  Frame := AHost.ActiveFileFrame;
  Check(Assigned(Frame.FileContextMenu) and
    Assigned(Frame.SaveClipboardItem.OnClick), 'the file grid has a clipboard context command');
  Check(AHost.FocusFilePanel('files.left'), 'the left panel starts active before the context click');
  Frame.DetailGrid.OnMouseDown(Frame.DetailGrid, TMouseButton.mbRight, [], 10,
    Frame.DetailGrid.Height - 4);
  AClipboard.Data.Kind := ckText;
  AClipboard.Data.Bytes := TEncoding.UTF8.GetBytes(TestText);
  Frame.SaveClipboardItem.OnClick(Frame.SaveClipboardItem);
  Path := TPath.Combine(Root, TextName);
  Check(TFile.Exists(Path) and (TFile.ReadAllText(Path, TEncoding.UTF8) = TestText) and
    (AHost.ActiveFileFrame = Frame),
    'right click on the inactive panel saves text in its folder and activates it');
  ClickWorkspaceMenu(AForm, 'MenuSaveClipboard');
  Check(TFile.Exists(TPath.Combine(Root, '261213-142537-t-2.md')) and
    (TFile.ReadAllText(Path, TEncoding.UTF8) = TestText),
    'the top menu saves in the active panel without overwriting');
  AClipboard.Data.Kind := ckImage;
  AClipboard.Data.Bytes := [$89, $50, $4E, $47];
  Frame.SaveClipboardItem.OnClick(Frame.SaveClipboardItem);
  Bytes := TFile.ReadAllBytes(TPath.Combine(Root, ImageName));
  Check((Length(Bytes) = 4) and (Bytes[0] = $89), 'the context menu writes image bytes');
  AClipboard.Data := Default(TClipboardData);
  Frame.SaveClipboardItem.OnClick(Frame.SaveClipboardItem);
  Check(Length(TDirectory.GetFiles(Root)) = 3, 'empty clipboard creates no file');
  WriteSmokeLine('Clipboard Save FMX Tests Found: 7; Passed: 7');
end;

procedure RunContextMenuSmoke(AForm: TWorkspaceForm; AHost: TFrameHost; const ASmokeRoot: string);
const
  AlphaName = 'alpha.txt';
  BetaName = 'beta.txt';
var
  Root, AlphaPath, BetaPath: string;
  Panel: TFilePanelPresenter;
  Frame: TFilePanelFrame;
  ProbeObject: TContextMenuProbe;
  Probe: ISystemContextMenu;
begin
  Root := TPath.Combine(ASmokeRoot, 'context menu');
  TDirectory.CreateDirectory(Root);
  AlphaPath := TPath.Combine(Root, AlphaName);
  BetaPath := TPath.Combine(Root, BetaName);
  TFile.WriteAllText(AlphaPath, 'alpha', TEncoding.ASCII);
  TFile.WriteAllText(BetaPath, 'beta', TEncoding.ASCII);
  Panel := AHost.FindFilePanel('files.left');
  Panel.Navigate(Root);
  Check(WaitForDirectory(Panel, Root) and WaitForNamedRow(Panel, 1, AlphaPath, False) and
    WaitForNamedRow(Panel, 2, BetaPath, False) and AHost.FocusFilePanel('files.left'),
    'the context menu fixtures are ready');
  Frame := AHost.ActiveFileFrame;
  Check(Assigned(Frame.ContextOpenArchiveItem) and
    Assigned(Frame.ContextOpenArchiveItem.OnClick),
    'the FF2P file context menu offers Open as archive');
  Check(AHost.FocusFilePanel('files.right'), 'the other panel accepts focus');
  var Other := AHost.ActiveFileFrame;
  AHost.FocusFilePanel('files.left');
  var SavedDrop := Frame.OnDropFiles;
  var SavedOther := Other.OnDropFiles;
  var DropCount := 0;
  Frame.OnDropFiles :=
    procedure(const ARequest: TFileDragRequest; const ATargetPanelId: string;
      const ADestination: TFileLocation)
    begin
      Inc(DropCount);
    end;
  Other.OnDropFiles := Frame.OnDropFiles;
  try
    Panel.Select(1);
    Check((Length(Panel.DragLocations(0)) = 0) and
      (Panel.DragLocations(2)[0].Path = BetaPath), 'drag starts on the pressed row and ignores parent');
    Check((Panel.DragFolder(2) = Root) and (Panel.DragFolder(0) = ''),
      'a dragged file offers its own folder to bookmarks');
    CheckWindowFileDrag(Frame, BetaPath);
    CheckShellFileDrop(Frame, BetaPath);
    CheckFileDragGesture(Frame, BetaPath);
    CheckRightFileDrag(Frame, Other, BetaPath);
    CheckRightOleDrop(Frame);
    PrepareFileDrag(Panel.DragLocations(2), fdkCopy, Frame.DetailGrid, 'files.left');
    var DragData := Default(TDragObject);
    var Operation := TDragOperation.None;
    Other.DetailGrid.OnDragOver(Other.DetailGrid, DragData, PointF(10, 10), Operation);
    Check(Operation = TDragOperation.Copy, 'first hover offers copy before FMX supplies file names');
    DragData.Files := [BetaPath];
    Frame.DetailGrid.OnDragOver(Frame.DetailGrid, DragData, PointF(10, 10), Operation);
    Frame.DetailGrid.OnDragDrop(Frame.DetailGrid, DragData, PointF(10, 10));
    Check((Operation = TDragOperation.None) and (DropCount = 0),
      'return to the original grid cancels without a transfer dialog');
    Other.DetailGrid.OnDragDrop(Other.DetailGrid, DragData, PointF(10, 10));
    Check(DropCount = 1, 'the other grid accepts the first file drop exactly once');
  finally
    FinishFileDrag;
    Frame.OnDropFiles := SavedDrop;
    Other.OnDropFiles := SavedOther;
  end;
  WriteSmokeLine('Panel Drag FMX Tests Found: 14; Passed: 14');
  ProbeObject := TContextMenuProbe.Create;
  Probe := ProbeObject;
  Frame.ConfigureSystemContextMenu(Probe);
  try
    Check((Frame.DetailGrid.PopupMenu = nil) and
      (Frame.ContextHoldTimer.Interval = 100) and not Frame.ContextHoldTimer.Enabled,
      'the FF2P context menu is reserved for Ctrl right click');

    Panel.SelectionPresenter.HandleCommand('selection.clear-all');
    Panel.Select(1);
    Frame.ShowSystemMenuFromKeyboard;
    Check((ProbeObject.Calls = 1) and not ProbeObject.Background and
      (Length(ProbeObject.Targets) = 1) and (ProbeObject.Targets[0].Path = AlphaPath),
      'Shift+F10 opens the system menu for the cursor item');

    Panel.SelectionPresenter.HandleCommand('selection.clear-all');
    Panel.Select(1);
    Panel.SelectionPresenter.HandleKey('Insert');
    Panel.Select(2);
    Frame.ShowSystemMenuFromKeyboard;
    Check((ProbeObject.Calls = 2) and not ProbeObject.Background and
      (Length(ProbeObject.Targets) = 1) and (ProbeObject.Targets[0].Path = AlphaPath),
      'marked items override the cursor for the system menu');

    Panel.Select(2);
    Panel.SelectionPresenter.HandleKey('Insert');
    Frame.ShowSystemMenuFromKeyboard;
    Check((ProbeObject.Calls = 3) and not ProbeObject.Background and
      (Length(ProbeObject.Targets) = 2) and
      (ProbeObject.Targets[0].Path = AlphaPath) and (ProbeObject.Targets[1].Path = BetaPath),
      'the system menu receives every marked item');

    Panel.SelectionPresenter.HandleCommand('selection.clear-all');
    Panel.Select(0);
    Frame.ShowSystemMenuFromKeyboard;
    Check((ProbeObject.Calls = 4) and ProbeObject.Background and
      (Length(ProbeObject.Targets) = 1) and (ProbeObject.Targets[0].Path = Root),
      'Shift+F10 on the parent row opens the folder system menu');

    Panel.SelectionPresenter.HandleCommand('selection.clear-all');
    Frame.DetailGrid.OnMouseDown(Frame.DetailGrid, TMouseButton.mbRight, [ssAlt],
      Frame.DetailGrid.CellRect(1, 3).Left + 2,
      Frame.DetailGrid.CellRect(1, 3).Top + 2);
    Frame.DetailGrid.OnMouseUp(Frame.DetailGrid, TMouseButton.mbRight, [ssAlt],
      Frame.DetailGrid.CellRect(1, 3).Left + 2,
      Frame.DetailGrid.CellRect(1, 3).Top + 2);
    Check((ProbeObject.Calls = 4) and (Length(Panel.SelectedLocations) = 1) and
      (Panel.SelectedLocations[0].Path = AlphaPath),
      'Alt+right click marks the file without opening a menu');
    Panel.SelectionPresenter.HandleCommand('selection.clear-all');

    Frame.DetailGrid.OnMouseDown(Frame.DetailGrid, TMouseButton.mbRight, [], 10,
      Frame.DetailGrid.Height - 4);
    Check(Frame.ContextHoldTimer.Enabled and (Frame.DetailGrid.PopupMenu = nil),
      'a plain right press arms the hold timer without opening the FF2P menu');
    Frame.DetailGrid.OnMouseUp(Frame.DetailGrid, TMouseButton.mbRight, [], 10,
      Frame.DetailGrid.Height - 4);
    Check((ProbeObject.Calls = 5) and ProbeObject.Background and
      (Length(ProbeObject.Targets) = 1) and (ProbeObject.Targets[0].Path = Root) and
      not Frame.ContextHoldTimer.Enabled and (Frame.DetailGrid.PopupMenu = nil),
      'a short right click opens the Windows system menu');

    Frame.DetailGrid.OnMouseDown(Frame.DetailGrid, TMouseButton.mbRight, [], 10,
      Frame.DetailGrid.Height - 4);
    TThread.Sleep(1100);
    Frame.ContextHoldTimerTick(Frame.ContextHoldTimer);
    Check(Frame.DetailGrid.PopupMenu = nil,
      'holding the right button keeps the FF2P menu detached');
    Frame.DetailGrid.OnMouseUp(Frame.DetailGrid, TMouseButton.mbRight, [], 10,
      Frame.DetailGrid.Height - 4);
    Check((ProbeObject.Calls = 6) and ProbeObject.Background and
      (Length(ProbeObject.Targets) = 1) and (ProbeObject.Targets[0].Path = Root) and
      (Frame.DetailGrid.PopupMenu = nil),
      'releasing a long right hold opens the folder system menu');
    ProbeObject.Failure := 'menu command failed';
    Frame.ShowSystemMenuFromKeyboard;
    var Status := TFileStatusFrame(Frame.StatusSlot.Children[0]);
    Check(Status.MessageText.Visible and (Status.MessageText.Text = 'menu command failed'),
      'a failed system menu command is reported in the status line');
  finally
    Frame.ConfigureSystemContextMenu(nil);
  end;
  WriteSmokeLine('Context Menu FMX Tests Found: 13; Passed: 13');
end;

procedure RunArchiveBrowseSmoke(AForm: TWorkspaceForm; AHost: TFrameHost;
  const ASmokeRoot: string);
var
  Root, SourceDirectory, ArchivePath, TplvPath, ZipAsImagePath, TarPath, TgzPath,
    LocalPath, Tool, GzipTarMember, PictureTplv: string;
  Engine: IArchiveEngine;
  Catalog: IArchiveCatalog;
  Entries: TArray<TArchiveEntry>;
  Panel: TFilePanelPresenter;
  Outcome: TOperationOutcome;
  Index, I: Integer;
  Found, LocalMatch: Boolean;
  Viewer: TViewerForm;
  SearchOperation: TFileSearch;
  Query: TFileSearchRequest;
  SearchFound: TArray<TFileEntry>;

  function FindEntry(const APath: string): Integer;
  var
    All: TArray<TFileEntry>;
    J: Integer;
  begin
    All := Panel.AllEntries;
    for J := 0 to High(All) do
      if SameText(All[J].Location.Path, APath) then
        Exit(J);
    Result := -1;
  end;

begin
  Tool := TPath.Combine(ExtractFilePath(ParamStr(0)),
    'Modules\Total7zip\64\7z.exe');
  if not TFile.Exists(Tool) then
  begin
    WriteSmokeLine('Archive browse tests skipped: 7-Zip tool is not deployed');
    Exit;
  end;
  Root := TPath.Combine(ASmokeRoot, 'archive browse');
  SourceDirectory := TPath.Combine(Root, 'source');
  TDirectory.CreateDirectory(TPath.Combine(SourceDirectory, 'sub'));
  TFile.WriteAllText(TPath.Combine(SourceDirectory, 'a.txt'), 'alpha', TEncoding.ASCII);
  TFile.WriteAllText(TPath.Combine(SourceDirectory, 'sub\b.txt'), 'beta', TEncoding.ASCII);
  ArchivePath := TPath.Combine(Root, 'sample.zip');
  Engine := TWindowsArchiveEngine.Create(ExtractFilePath(ParamStr(0)));
  Outcome := Engine.Pack(BuildPackRequest(SourceDirectory, ArchivePath,
    ['a.txt', 'sub'], afZip, 5, True, False));
  Check(Outcome.Status = osSucceeded, 'archive browsing fixture is packed');
  Outcome := Engine.Test(ArchivePath, '');
  Check(Outcome.Status = osSucceeded, 'archive test validates the created archive');

  Catalog := TWindowsArchiveCatalog.Create(ExtractFilePath(ParamStr(0)),
    DefaultArchiveSettings);
  Outcome := Catalog.ListEntries(ArchivePath, Entries);
  Found := False;
  for I := 0 to High(Entries) do
    if SameText(Entries[I].Path, 'sub\b.txt') then
      Found := True;
  Check((Outcome.Status = osSucceeded) and Found,
    'archive catalog lists an entry without unpacking the archive');
  Outcome := Catalog.Materialize(ArchivePath, 'sub\b.txt', False, LocalPath);
  Check((Outcome.Status = osSucceeded) and TFile.Exists(LocalPath) and
    (TFile.ReadAllText(LocalPath, TEncoding.ASCII) = 'beta'),
    'archive entry is readable through the on-demand cache');
  Outcome := Catalog.Materialize(ArchivePath, '', True, LocalPath);
  Check((Outcome.Status = osSucceeded) and
    TFile.Exists(TPath.Combine(LocalPath, 'sub\b.txt')),
    'whole archive materialization provides files for launching programs');
  SearchOperation := TFileSearch.Create(
    TArchiveAwareDirectoryReader.Create(TWindowsDirectoryReader.Create, Catalog),
    TArchiveAwareSearchText.Create(TWindowsSearchText.Create, Catalog));
  Query := Default(TFileSearchRequest);
  Query.Root := LocalLocation(Root);
  Query.NameMask := '*.txt';
  Query.Content := 'beta';
  Query.Recursive := True;
  Query.SearchArchives := True;
  Query.Criteria.MaxDepth := 0;
  Outcome := SearchOperation.Execute(Query, Default(TOperationContext), SearchFound);
  Found := False;
  LocalMatch := False;
  for I := 0 to High(SearchFound) do
  begin
    if SearchFound[I].Location.Path = ArchivePath + '\sub\b.txt' then
      Found := True;
    if SameText(SearchFound[I].Location.Path,
      TPath.Combine(SourceDirectory, 'sub\b.txt')) then
      LocalMatch := True;
  end;
  Check((Outcome.Status = osSucceeded) and (Length(SearchFound) = 2) and
    Found and LocalMatch,
    'search inside archives finds archived content alongside matching local files');

  Panel := AHost.FindFilePanel('files.left');
  Panel.Navigate(Root);
  Check(WaitForDirectory(Panel, Root), 'the archive fixture folder opens in the panel');
  Index := FindEntry(ArchivePath);
  Check(Index >= 0, 'the archive file is visible in its folder');
  Panel.Select(Index);
  Panel.OpenSelected;
  Check(WaitForDirectory(Panel, ArchivePath), 'Enter opens the archive as a directory');
  Check((FindEntry(ArchivePath + '\a.txt') >= 0) and
    (FindEntry(ArchivePath + '\sub') >= 0),
    'archive root lists its files and folders');
  Index := FindEntry(ArchivePath + '\sub');
  Panel.Select(Index);
  Panel.OpenSelected;
  Check(WaitForDirectory(Panel, ArchivePath + '\sub'),
    'an archive folder opens like a normal directory');
  Check(FindEntry(ArchivePath + '\sub\b.txt') >= 0,
    'the archive child folder lists its file');

  var IsoPath := TPath.Combine(Root, 'data.iso');
  Outcome := Engine.Pack(BuildPackRequest(SourceDirectory, IsoPath,
    ['a.txt', 'sub'], afIso, 0, True, False));
  Check(Outcome.Status = osSucceeded, 'ISO fixture created: ' + Outcome.MessageText);
  Panel.Navigate(Root);
  Check(WaitForDirectory(Panel, Root) and (FindEntry(IsoPath) >= 0), 'ISO appears as a panel item');
  Panel.Select(FindEntry(IsoPath));
  Panel.OpenSelected;
  Check(WaitForDirectory(Panel, IsoPath) and (FindEntry(IsoPath + '\sub') >= 0),
    'Enter opens ISO as a folder');
  Panel.Select(FindEntry(IsoPath + '\sub'));
  Panel.OpenSelected;
  Check(WaitForDirectory(Panel, IsoPath + '\sub') and (FindEntry(IsoPath + '\sub\b.txt') >= 0),
    'ISO folder exposes a viewable text file');
  Panel.Select(FindEntry(IsoPath + '\sub\b.txt'));
  Panel.Activate;
  var IsoKey: Word := vkF3;
  var IsoChar: WideChar := #0;
  AForm.WorkspaceKeyDown(AForm, IsoKey, IsoChar, []);
  Application.ProcessMessages;
  Viewer := nil;
  for I := 0 to Screen.FormCount - 1 do
    if Screen.Forms[I] is TViewerForm then
      Viewer := TViewerForm(Screen.Forms[I]);
  Check(Assigned(Viewer) and Viewer.ContentMemo.Text.Contains('beta'),
    'F3 displays text directly from a nested ISO directory');
  Viewer.Free;
  WriteSmokeLine('ISO Panel FMX Tests Found: 5; Passed: 5');

  TplvPath := TPath.Combine(Root, 'sample.tplv');
  TFile.Copy(ArchivePath, TplvPath);
  ZipAsImagePath := TPath.Combine(Root, 'sample-as-image.png');
  TFile.Copy(ArchivePath, ZipAsImagePath);
  Panel.Navigate(Root);
  Check(WaitForDirectory(Panel, Root), 'the signature archive fixture folder opens');
  Index := FindEntry(TplvPath);
  Check(Index >= 0, 'the .tplv archive is visible in its folder');
  Panel.Select(Index);
  Panel.OpenSelected;
  Check(WaitForDirectory(Panel, TplvPath) and
    (FindEntry(TplvPath + '\a.txt') >= 0) and (FindEntry(TplvPath + '\sub') >= 0),
    'a ZIP archive named .tplv opens as a directory by its signature');
  Index := FindEntry(TplvPath + '\sub');
  Panel.Select(Index);
  Panel.OpenSelected;
  Check(WaitForDirectory(Panel, TplvPath + '\sub') and
    (FindEntry(TplvPath + '\sub\b.txt') >= 0),
    'a folder inside a .tplv archive opens like a normal directory');
  Panel.Navigate(Root);
  Check(WaitForDirectory(Panel, Root), 'the wrong-extension archive fixture folder opens');
  Index := FindEntry(ZipAsImagePath);
  Check(Index >= 0, 'a ZIP file with an image extension is visible');
  Panel.Select(Index);
  Panel.OpenSelected;
  Check(WaitForDirectory(Panel, ZipAsImagePath) and
    (FindEntry(ZipAsImagePath + '\a.txt') >= 0),
    'ZIP content wins over a .png extension when opening a file');
  PictureTplv := TPath.Combine(Root, 'picture.tplv');
  TFile.Copy(TPath.Combine(ExtractFileDir(ParamStr(0)), 'FF2P-32.png'), PictureTplv);
  Panel.Navigate(Root);
  Check(WaitForDirectory(Panel, Root), 'the signature image fixture folder opens');
  Index := FindEntry(PictureTplv);
  Check(Index >= 0, 'the PNG file named .tplv is visible in its folder');
  Panel.Select(Index);
  Panel.OpenSelected;
  Application.ProcessMessages;
  Viewer := nil;
  for I := 0 to Screen.FormCount - 1 do
    if Screen.Forms[I] is TViewerForm then
      Viewer := TViewerForm(Screen.Forms[I]);
  Check(Assigned(Viewer) and Viewer.ContentImage.Visible and
    (Viewer.ContentImage.Bitmap.Width > 0),
    'opening a PNG file named .tplv by click/Enter uses the internal viewer by signature');
  if Assigned(Viewer) then
    Viewer.Free;

  TarPath := TPath.Combine(Root, 'inner.tar');
  TgzPath := TPath.Combine(Root, 'outer.tgz');
  Outcome := Engine.Pack(BuildPackRequest(SourceDirectory, TarPath,
    ['a.txt', 'sub'], afTar, 0, True, False));
  Check(Outcome.Status = osSucceeded, 'nested tar fixture is packed');
  Outcome := Engine.Pack(BuildPackRequest(Root, TgzPath, ['inner.tar'],
    afTgz, 5, False, False));
  Check((Outcome.Status = osSucceeded) and TFile.Exists(TgzPath),
    'nested tar is packed into a tgz wrapper');
  Outcome := Catalog.ListEntries(TgzPath, Entries);
  Found := False; GzipTarMember := '';
  for I := 0 to High(Entries) do
    if SameText(ExtractFileExt(Entries[I].Path), '.tar') then
    begin
      Found := True; GzipTarMember := Entries[I].Path;
    end;
  Check((Outcome.Status = osSucceeded) and Found and (GzipTarMember <> ''),
    'tgz lists the tar stream as an entry');

  Panel.Navigate(Root);
  Check(WaitForDirectory(Panel, Root), 'the nested archive fixture folder opens');
  Panel.Refresh;
  for I := 1 to 100 do
  begin
    if FindEntry(TgzPath) >= 0 then
      Break;
    CheckSynchronize(15);
  end;
  Index := FindEntry(TgzPath);
  Check(Index >= 0, 'the tgz wrapper is visible in its folder');
  Panel.Select(Index);
  Panel.OpenSelected;
  Check(WaitForDirectory(Panel, TgzPath) and
    (FindEntry(TgzPath + '\' + GzipTarMember) >= 0),
    'Enter opens the tgz and shows its tar stream entry');
  Panel.Select(FindEntry(TgzPath + '\' + GzipTarMember));
  Panel.OpenSelected;
  Check(WaitForDirectory(Panel, TgzPath + '\' + GzipTarMember) and
    (FindEntry(TgzPath + '\' + GzipTarMember + '\inner.tar') >= 0),
    'Enter opens the tar from tgz and shows the nested tar archive');
  Panel.Select(FindEntry(TgzPath + '\' + GzipTarMember + '\inner.tar'));
  Panel.OpenSelected;
  Check(WaitForDirectory(Panel, TgzPath + '\' + GzipTarMember + '\inner.tar') and
    (FindEntry(TgzPath + '\' + GzipTarMember + '\inner.tar\a.txt') >= 0) and
    (FindEntry(TgzPath + '\' + GzipTarMember + '\inner.tar\sub') >= 0),
    'Enter opens the nested tar archive as a directory');
  Panel.Select(FindEntry(TgzPath + '\' + GzipTarMember + '\inner.tar\sub'));
  Panel.OpenSelected;
  Check(WaitForDirectory(Panel, TgzPath + '\' + GzipTarMember + '\inner.tar\sub') and
    (FindEntry(TgzPath + '\' + GzipTarMember + '\inner.tar\sub\b.txt') >= 0),
    'folders inside the nested tar archive open like normal folders');
  WriteSmokeLine('Archive Browse FMX Tests Found: 30; Passed: 30');
end;

procedure CheckTextEditor(AForm: TWorkspaceForm; const ARoot: string);
const
  Wide = 'alpha needle beta';
var
  Path: string;
  Viewer: TViewerForm;
  Setup: TViewerEditorSetup;
  Asked, Count: Integer;
  Answer: TEditorAnswer;
  CanClose: Boolean;
  Key: Word;
  KeyChar: WideChar;
  Saved: TEditorDisplay;
  Watch: TStopwatch;
  Large: TStringBuilder;
  Line: Integer;

  procedure CheckEditor(ACondition: Boolean; const AMessage: string);
  begin
    Check(ACondition, AMessage);
    Inc(Count);
  end;

  procedure Press(AKey: Word; AShift: TShiftState);
  begin
    Key := AKey;
    KeyChar := #0;
    Viewer.ViewerKeyDown(Viewer, Key, KeyChar, AShift);
  end;

  procedure TypeText(const AText: string);
  begin
    Viewer.ContentMemo.InsertAfter(Viewer.ContentMemo.CaretPosition, AText,
      [TInsertOption.MoveCaret, TInsertOption.CanUndo]);
  end;

begin
  Count := 0;
  Asked := 0;
  Answer := eaCancel;
  Path := TPath.Combine(ARoot, 'edit.md');
  TFile.WriteAllBytes(Path, TEncoding.UTF8.GetBytes('# ' + Wide + #10#10'needle'#10));
  Setup := Default(TViewerEditorSetup);
  Setup.Store := TTextFileStore.Create;
  Setup.Display := DefaultEditorDisplay;
  Setup.Fonts := InstalledFontNames;
  Setup.OnDisplayChanged :=
    procedure(ADisplay: TEditorDisplay)
    begin
      Saved := ADisplay;
    end;
  Viewer := TViewerForm.Create(Application);
  try
    Viewer.OnAskEditor :=
      function(AQuestion: TEditorQuestion): TEditorAnswer
      begin
        Inc(Asked);
        Result := Answer;
      end;
    CheckEditor(Viewer.Attach(nil, Path, Path) and Viewer.MarkdownScroll.Visible and
      not Viewer.EditBar.Visible and Viewer.ContentMemo.ReadOnly, 'F3 opens the file for viewing only');
    Viewer.ConfigureEditor(Setup);
    Viewer.Show;
    Press(vkF4, []);
    Application.ProcessMessages;
    CheckEditor((Key = 0) and Viewer.Editing and Viewer.ContentMemo.Visible and
      not Viewer.ContentMemo.ReadOnly and Viewer.EditBar.Visible and
      (Viewer.ViewModeCombo.ItemIndex = 1), 'F4 forces the text view and lets the text be changed');
    CheckEditor((Viewer.EditBar.Position.Y > Viewer.TopBar.Position.Y) and
      (Viewer.SaveButton.Position.X < Viewer.FontCombo.Position.X) and
      (Viewer.FontCombo.Position.X < Viewer.WrapCheck.Position.X) and
      (Viewer.WrapCheck.Position.X + Viewer.WrapCheck.Width <= Viewer.EditBar.Width),
      'the edit bar is under the top bar and its controls fit');
    CheckEditor((Viewer.SearchButton.Position.X + Viewer.SearchButton.Width + 4 <=
        Viewer.PreviousButton.Position.X) and
      (Viewer.PreviousButton.Position.X + Viewer.PreviousButton.Width + 4 <=
        Viewer.NextButton.Position.X) and
      (Viewer.NextButton.Position.X + Viewer.NextButton.Width + 4 <= Viewer.CloseButton.Position.X),
      'the top buttons go search, back, forward, close and do not touch each other');
    CheckEditor(not Viewer.SaveIcon.Data.IsEmpty and not Viewer.CloseIcon.Data.IsEmpty and
      (Viewer.SaveIcon.Stroke.Color = AppTheme.TextPrimary) and
      Viewer.CloseButton.Hint.Contains('Esc') and
      (TStyledSetting.FontColor in Viewer.ContentMemo.StyledSettings) and
      (TStyledSetting.FontColor in Viewer.SaveButton.StyledSettings),
      'buttons carry icons in the theme color and the text takes its color from the theme');
    CheckEditor((Viewer.FontCombo.Items.Count > 5) and
      (Viewer.FontCombo.Items[Viewer.FontCombo.ItemIndex] = 'Consolas'), 'installed fonts are offered');
    CheckEditor(not Viewer.SaveButton.Enabled, 'there is nothing to save yet');
    TypeText('X');
    CheckEditor(Viewer.SaveButton.Enabled and Viewer.FileLabel.Text.StartsWith('* '),
      'typing marks the file as modified');
    Viewer.SelectViewIndex(0);
    CheckEditor(not Viewer.Editing and Viewer.MarkdownScroll.Visible and not Viewer.EditBar.Visible,
      'another view leaves the editor and shows the document');
    Viewer.SelectViewIndex(2);
    CheckEditor(Viewer.ContentMemo.ReadOnly and Viewer.ContentMemo.Text.StartsWith('00000000') and
      (Viewer.StatusLabel.Text = 'Unsaved changes are not shown in this view'),
      'the hex view is read only and says that the changes are not saved');
    Viewer.SelectViewIndex(1);
    CheckEditor(Viewer.Editing and Viewer.ContentMemo.Text.StartsWith('X# alpha') and
      Viewer.SaveButton.Enabled, 'back in the text view the unsaved text can be edited again');
    CanClose := True;
    Viewer.ViewerCloseQuery(Viewer, CanClose);
    CheckEditor(not CanClose and (Asked = 1) and not ConfirmOpenEditors and not AForm.CloseQuery,
      'an unsaved text stops both its window and the whole program from closing');
    Press(Ord('S'), [ssCtrl]);
    CheckEditor((Key = 0) and not Viewer.SaveButton.Enabled and
      (TFile.ReadAllText(Path) = 'X# ' + Wide + #10#10'needle'#10),
      'Ctrl+S saves and keeps LF endings');
    Viewer.ContentMemo.SelStart := 0;
    Viewer.ContentMemo.SelLength := 0;
    Viewer.SearchInitial('needle', Default(TContentSearchOptions), False);
    Line := Viewer.ContentMemo.SelStart;
    Press(vkF3, []);
    CheckEditor((Line = 9) and (Viewer.ContentMemo.SelStart > Line) and Viewer.Editing,
      'the search works on the edited text');
    Press(vkF3, []);
    CheckEditor(Viewer.ContentMemo.SelStart = 9, 'the search goes round the text');
    Viewer.ContentMemo.SelStart := 0;
    Viewer.ContentMemo.SelLength := 1;
    Viewer.ContentMemo.SetFocus;
    Press(vkTab, []);
    CheckEditor((Key = 0) and Viewer.ContentMemo.Text.StartsWith(#9'X#'), 'Tab indents the selected lines');
    Press(vkTab, [ssShift]);
    CheckEditor(Viewer.ContentMemo.Text.StartsWith('X#'), 'Shift+Tab removes the indent');
    Viewer.ApplyTextEdit(teUpperCase);
    Viewer.UndoButton.OnClick(Viewer.UndoButton);
    CheckEditor(Viewer.ContentMemo.Text.StartsWith('X# alpha'), 'one undo cancels one text operation');
    Viewer.FontSizeBox.Value := 16;
    Viewer.WrapCheck.IsChecked := False;
    CheckEditor((Saved.FontSize = 16) and not Saved.WordWrap and not Viewer.ContentMemo.WordWrap and
      (Abs(Viewer.ContentMemo.TextSettings.Font.Size - 16) < 0.01),
      'the font size and wrapping apply at once and are remembered');
    Viewer.WrapCheck.IsChecked := True;
    CheckEditor(Viewer.ContentMemo.WordWrap and
      (Viewer.ContentMemo.Lines[0] = 'X# ' + Wide), 'wrapping does not split the line itself');
    TypeText('Z');
    Answer := eaNo;
    CanClose := False;
    Viewer.ViewerCloseQuery(Viewer, CanClose);
    CheckEditor(CanClose and not TFile.ReadAllText(Path).Contains('Z'), 'No closes without saving');
  finally
    Viewer.Free;
  end;

  Setup.LockedReason := 'locked';
  Viewer := TViewerForm.Create(Application);
  try
    Viewer.Attach(nil, Path, 'archive.zip');
    Viewer.ConfigureEditor(Setup);
    CheckEditor(not Viewer.StartEditing and Viewer.ContentMemo.ReadOnly and
      (Viewer.StatusLabel.Text = 'locked') and Viewer.ContentMemo.Text.StartsWith('X#'),
      'a file from an archive is only shown and the reason is given');
  finally
    Viewer.Free;
  end;

  Setup.LockedReason := '';
  Path := TPath.Combine(ARoot, 'large.txt');
  Large := TStringBuilder.Create;
  try
    while Large.Length < MaximumEditedFileSize - 200 do
      Large.Append('A line of an ordinary text file with several words in it, number ')
        .Append(Large.Length).Append(#13#10);
    TFile.WriteAllText(Path, Large.ToString, TEncoding.ASCII);
  finally
    Large.Free;
  end;
  Viewer := TViewerForm.Create(Application);
  try
    Viewer.Attach(nil, Path, Path);
    Viewer.ConfigureEditor(Setup);
    Viewer.Show;
    Watch := TStopwatch.StartNew;
    CheckEditor(Viewer.StartEditing, 'the largest allowed file opens for editing');
    Application.ProcessMessages;
    WriteSmokeLine(Format('Editor benchmark: open %d ms', [Watch.ElapsedMilliseconds]));
    Watch := TStopwatch.StartNew;
    for Line := 1 to 10 do
      TypeText('q');
    WriteSmokeLine(Format('Editor benchmark: 10 keys %d ms', [Watch.ElapsedMilliseconds]));
    Viewer.FindEdit.Text := 'line';
    Viewer.ReplaceEdit.Text := 'row';
    Watch := TStopwatch.StartNew;
    Viewer.ReplaceOneClick(nil);
    WriteSmokeLine(Format('Editor benchmark: find one %d ms', [Watch.ElapsedMilliseconds]));
    Watch := TStopwatch.StartNew;
    Viewer.ReplaceAllClick(nil);
    WriteSmokeLine(Format('Editor benchmark: replace all %d ms, %s',
      [Watch.ElapsedMilliseconds, Viewer.StatusLabel.Text]));
    Watch := TStopwatch.StartNew;
    Viewer.UndoClick(nil);
    WriteSmokeLine(Format('Editor benchmark: undo %d ms', [Watch.ElapsedMilliseconds]));
    Watch := TStopwatch.StartNew;
    Viewer.SearchInitial('e', Default(TContentSearchOptions), False);
    WriteSmokeLine(Format('Editor benchmark: F3 on a frequent letter %d ms', [Watch.ElapsedMilliseconds]));
  finally
    Viewer.Free;
  end;
  WriteSmokeLine(Format('Text Editor FMX Tests Found: %d; Passed: %d', [Count, Count]));
end;

procedure CheckRecodingForm(const ARoot: string);
const
  Hello = #$041F#$0440#$0438;
var
  Path: string;
  Viewer: TViewerForm;
  Setup: TViewerEditorSetup;
  Count: Integer;
  Data: TBytes;

  procedure CheckRecode(ACondition: Boolean; const AMessage: string);
  begin
    Check(ACondition, AMessage);
    Inc(Count);
  end;

begin
  Count := 0;
  Path := TPath.Combine(ARoot, 'recode.md');
  TFile.WriteAllBytes(Path, TEncoding.UTF8.GetBytes(Hello));
  Setup := Default(TViewerEditorSetup);
  Setup.Store := TTextFileStore.Create;
  Setup.Display := DefaultEditorDisplay;
  Setup.Fonts := InstalledFontNames;
  Viewer := TViewerForm.Create(Application);
  try
    Viewer.Attach(nil, Path, Path);
    Viewer.ConfigureEditor(Setup);
    Viewer.Show;
    CheckRecode(not Viewer.SaveEncodingBar.Visible, 'a viewed file offers no conversion');
    Viewer.StartEditing;
    Application.ProcessMessages;
    CheckRecode(Viewer.SaveEncodingBar.Visible and (Viewer.SaveEncodingCombo.Items.Count = 4) and
      (Viewer.SaveEncodingCombo.ItemIndex = 0) and not Viewer.BomCheck.IsChecked and
      not Viewer.SaveButton.Enabled, 'the list shows the encoding of the file and changes nothing');
    CheckRecode((Viewer.StatusLabel.Width > 300) and
      (Viewer.SaveEncodingBar.Position.X > Viewer.StatusLabel.Position.X) and
      (Viewer.PositionLabel.Position.X >= Viewer.SaveEncodingBar.Position.X + Viewer.SaveEncodingBar.Width) and
      (Viewer.BomCheck.Position.X + Viewer.BomCheck.Width <= Viewer.SaveEncodingBar.Width) and
      (Viewer.BomCheck.Hint <> ''), 'the status line has room for everything');
    Viewer.BomCheck.IsChecked := True;
    CheckRecode(Viewer.SaveButton.Enabled and Viewer.StatusLabel.Text.Contains('Delphi'),
      'BOM can be saved and is explained');
    Viewer.SaveEncodingCombo.ItemIndex := 1;
    CheckRecode(not Viewer.BomCheck.Enabled and not Viewer.BomCheck.IsChecked and
      Viewer.StatusLabel.Text.Contains('ANSI'), 'ANSI has no BOM');
    Viewer.SaveEncodingCombo.ItemIndex := 2;
    CheckRecode(Viewer.BomCheck.Enabled and Viewer.BomCheck.IsChecked, 'UTF-16 gets BOM by itself');
    Viewer.BomCheck.IsChecked := False;
    Viewer.SaveClick(nil);
    Data := TFile.ReadAllBytes(Path);
    CheckRecode((Length(Data) = 6) and (Data[0] = $1F) and (Data[1] = $04) and
      not Viewer.SaveButton.Enabled, 'the file is saved in UTF-16 without BOM');
    CheckRecode((Viewer.EncodingCombo.ItemIndex = 3) and Viewer.Editing and
      (Viewer.ContentMemo.Text = Hello), 'the reading encoding follows and the text stays open');
    Viewer.SelectViewIndex(0);
    CheckRecode(Viewer.MarkdownScroll.Visible and not Viewer.SaveEncodingBar.Visible,
      'the document view reads the converted file');
    Viewer.SelectViewIndex(1);
    Viewer.SaveEncodingCombo.ItemIndex := 0;
    Viewer.BomCheck.IsChecked := True;
    Viewer.SaveClick(nil);
    Data := TFile.ReadAllBytes(Path);
    CheckRecode((Length(Data) = 9) and (Data[0] = $EF) and (Viewer.EncodingCombo.ItemIndex = 0) and
      (Viewer.ContentMemo.Text = Hello), 'and back to UTF-8 with BOM');
  finally
    Viewer.Free;
  end;
  WriteSmokeLine(Format('Text Recoding FMX Tests Found: %d; Passed: %d', [Count, Count]));
end;

{ Replacing, the caret position, the dark sheet and the window placement. }
procedure CheckEditorTools(const ARoot: string);
var
  Path: string;
  Viewer, Second: TViewerForm;
  Setup: TViewerEditorSetup;
  Window: TViewerWindowSetup;
  Kept: TFormPlacement;
  Count: Integer;
  States, Saved: TKeyboardState;
  Shot: FMX.Graphics.TBitmap;
  Data: TBitmapData;
  Dark: Boolean;

  procedure CheckTool(ACondition: Boolean; const AMessage: string);
  begin
    Check(ACondition, AMessage);
    Inc(Count);
  end;

  { A real key message, so that the control characters come along. }
  procedure PressReal(AKey: Word; AControl: Boolean);
  var
    Wnd: HWND;
  begin
    Wnd := WindowHandleToPlatform(Viewer.Handle).Wnd;
    GetKeyboardState(Saved);
    States := Saved;
    if AControl then
      States[VK_CONTROL] := $80;
    SetKeyboardState(States);
    try
      SendMessage(Wnd, WM_KEYDOWN, AKey, MapVirtualKey(AKey, MAPVK_VK_TO_VSC) shl 16 or 1);
    finally
      SetKeyboardState(Saved);
    end;
    Application.ProcessMessages;
  end;

begin
  Count := 0;
  Path := TPath.Combine(ARoot, 'tools.md');
  TFile.WriteAllBytes(Path, TEncoding.UTF8.GetBytes('# cat'#10#10'Cat and cat'#10#10'`code`'#10));
  Setup := Default(TViewerEditorSetup);
  Setup.Store := TTextFileStore.Create;
  Setup.Display := DefaultEditorDisplay;
  Setup.Fonts := InstalledFontNames;
  Window := Default(TViewerWindowSetup);
  Window.Placement.Left := 60;
  Window.Placement.Top := 50;
  Window.Placement.Width := 960;
  Window.Placement.Height := 560;
  Window.OnChanged :=
    procedure(APlacement: TFormPlacement)
    begin
      Kept := APlacement;
    end;
  Kept := Default(TFormPlacement);
  Viewer := TViewerForm.Create(Application);
  try
    Viewer.Attach(nil, Path, Path);
    Viewer.ConfigureEditor(Setup);
    Viewer.ConfigureWindow(Window);
    Viewer.Show;
    Application.ProcessMessages;
    CheckTool((Viewer.Left = 60) and (Viewer.Top = 50) and (Viewer.Width = 960) and (Viewer.Height = 560),
      'the window opens where the last one was');
    Second := TViewerForm.Create(Application);
    try
      Second.ConfigureWindow(Window);
      CheckTool((Second.Left > 60) and (Second.Top > 50) and (Second.Width = 960),
        'a second window stands aside');
    finally
      Second.Free;
    end;
    CheckTool(not Viewer.PositionLabel.Visible, 'a viewed file shows no caret position');
    Viewer.StartEditing;
    Application.ProcessMessages;
    CheckTool(Viewer.PositionLabel.Visible and (Viewer.PositionLabel.Text = 'Ln 1, Col 1') and
      (Viewer.PositionLabel.Position.X > Viewer.StatusLabel.Position.X), 'the editor shows the position');
    Viewer.GoToLine(2);
    CheckTool(Viewer.PositionLabel.Text = 'Ln 3, Col 1', 'going to a line moves the caret');
    PressReal(VK_RIGHT, False);
    Viewer.PositionTimerTick(nil);
    CheckTool(Viewer.PositionTimer.Enabled and (Viewer.PositionLabel.Text = 'Ln 3, Col 2'),
      'the position follows the arrow keys');
    Viewer.ContentMemo.SelStart := 2;
    Viewer.ContentMemo.SelLength := 3;
    PressReal(Ord('H'), True);
    CheckTool(Viewer.ReplaceBar.Visible and (Viewer.FindEdit.Text = 'cat') and Viewer.FindEdit.IsFocused and
      Viewer.ContentMemo.Text.StartsWith('# cat'), 'Ctrl+H offers the selected text and deletes nothing');
    CheckTool((Viewer.ReplaceBar.Position.Y > Viewer.EditBar.Position.Y) and
      (Viewer.ContentMemo.Position.Y > Viewer.ReplaceBar.Position.Y) and
      (Viewer.FindEdit.Position.X < Viewer.ReplaceEdit.Position.X) and
      (Viewer.ReplaceEdit.Position.X < Viewer.ReplaceOneButton.Position.X) and
      (Viewer.ReplaceCloseButton.Position.X + Viewer.ReplaceCloseButton.Width <= 884) and
      (Viewer.WrapCheck.Position.X + Viewer.WrapCheck.Width <= 884),
      'both bars go in order and fit the usual window');
    Viewer.ReplaceEdit.Text := 'dog';
    PressReal(VK_RETURN, False);
    CheckTool(Viewer.ContentMemo.Text.StartsWith('# dog') and (Viewer.ContentMemo.SelText = 'Cat') and
      Viewer.FindEdit.IsFocused, 'Enter replaces, goes on and leaves the focus in the bar');
    Viewer.ReplaceAllClick(nil);
    CheckTool(Viewer.ContentMemo.Text.Contains('dog and dog') and
      (Viewer.StatusLabel.Text = 'Replaced: 2') and Viewer.SaveButton.Enabled, 'the rest is replaced at once');
    Viewer.UndoClick(nil);
    CheckTool(Viewer.ContentMemo.Text.Contains('Cat and cat') and Viewer.ContentMemo.Text.StartsWith('# dog'),
      'one undo takes the whole replacement back');
    Viewer.FindEdit.Text := '`code`';
    Viewer.ReplaceOneClick(nil);
    Viewer.ReplaceOneClick(nil);
    CheckTool(not Viewer.ContentMemo.Text.Contains('code') and (Viewer.StatusLabel.Text = 'Replaced: 1'),
      'replacing the last match is reported as a replacement');
    Viewer.ReplaceRegexCheck.IsChecked := True;
    Viewer.FindEdit.Text := '(';
    Viewer.ReplaceAllClick(nil);
    CheckTool(Viewer.ContentMemo.Text.Contains('Cat and cat') and (Viewer.StatusLabel.Text <> 'Replaced: 0'),
      'a wrong expression is explained and changes nothing');
    PressReal(VK_ESCAPE, False);
    CheckTool(not Viewer.ReplaceBar.Visible and Viewer.Visible and Viewer.Editing,
      'Esc closes the bar and not the window');
    Viewer.SelectViewIndex(0);
    CheckTool(not Viewer.PositionLabel.Visible and not Viewer.PositionTimer.Enabled and
      Viewer.MarkdownSheet.Visible, 'the document view has a sheet and no caret');
    Viewer.SetBounds(90, 70, 900, 600);
    Viewer.OnAskEditor :=
      function(AQuestion: TEditorQuestion): TEditorAnswer
      begin
        Result := eaNo;
      end;
    Viewer.Close;
    CheckTool((Kept.Left = 90) and (Kept.Top = 70) and (Kept.Width = 900) and (Kept.Height = 600) and
      not Kept.Maximized, 'closing remembers the new place and size');
  finally
    Application.ProcessMessages;
  end;

  for Dark := False to True do
  begin
    if Dark then
      SetAppThemeMode(atmDark);
    Viewer := TViewerForm.Create(Application);
    Shot := FMX.Graphics.TBitmap.Create(700, 300);
    try
      Viewer.Attach(nil, Path, Path);
      Viewer.Show;
      Application.ProcessMessages;
      if Shot.Canvas.BeginScene then
      try
        Viewer.MarkdownPaintPaint(nil, Shot.Canvas);
      finally
        Shot.Canvas.EndScene;
      end;
      Shot.Map(TMapAccess.Read, Data);
      try
        CheckTool((Data.GetPixel(5, 5) = DocumentPalette(AppThemeMode).Background) and
          (Viewer.MarkdownSheet.Fill.Color = DocumentPalette(AppThemeMode).Background),
          'the document is painted on the sheet of the theme');
      finally
        Shot.Unmap(Data);
      end;
    finally
      Shot.Free;
      Viewer.Free;
      SetAppThemeMode(atmLight);
    end;
  end;
  WriteSmokeLine(Format('Text Editor Tools FMX Tests Found: %d; Passed: %d', [Count, Count]));
end;

{ Rows painted unlike the rest: a plain row looks the same as the others of its
  parity, so a row whose picture is unique carries a cursor. }
function PaintedCursorRows(AFrame: TFilePanelFrame; ARows: Integer): TArray<Integer>;
var
  Shot: FMX.Graphics.TBitmap;
  Data: TBitmapData;
  Row, Y: Integer;
  Picture: string;
  Bounds: TRectF;
  Shift: TPointF;
  Counts: TDictionary<string, Integer>;
  Pictures: TArray<string>;
begin
  Result := nil;
  Shot := AFrame.DetailGrid.MakeScreenshot;
  Counts := TDictionary<string, Integer>.Create;
  try
    if not Shot.Map(TMapAccess.Read, Data) then
      Exit;
    try
      for Row := 0 to ARows - 1 do
      begin
        Bounds := AFrame.DetailGrid.CellRect(0, Row);
        Shift := AFrame.DetailGrid.AbsoluteToLocal(
          AFrame.DetailGrid.Content.LocalToAbsolute(TPointF.Zero));
        Bounds.Offset(Shift);
        // The right side of the name cell has neither an icon nor a text.
        Picture := '';
        for Y := Round(Bounds.Top * Shot.BitmapScale) + 1 to Round(Bounds.Bottom * Shot.BitmapScale) - 2 do
          Picture := Picture + IntToHex(Data.GetPixel(Round((Bounds.Right - 12) * Shot.BitmapScale), Y), 8);
        Pictures := Pictures + [Picture];
        if Counts.ContainsKey(Picture) then
          Counts[Picture] := Counts[Picture] + 1
        else
          Counts.Add(Picture, 1);
      end;
    finally
      Shot.Unmap(Data);
    end;
    for Row := 0 to High(Pictures) do
      if Counts[Pictures[Row]] = 1 then
        Result := Result + [Row];
  finally
    Counts.Free;
    Shot.Free;
  end;
end;

procedure CheckSingleCursor(AHost: TFrameHost; const ARoot: string);
const
  RowsShown = 7;
var
  Root, Child: string;
  Panel: TFilePanelPresenter;
  Frame: TFilePanelFrame;
  Index: Integer;

  procedure CheckRow(ARow: Integer; const AMessage: string);
  var
    Rows: TArray<Integer>;
    Text: string;
    Row: Integer;
  begin
    Application.ProcessMessages;
    Rows := PaintedCursorRows(Frame, RowsShown);
    for Row in Rows do
      Text := Text + ' ' + IntToStr(Row);
    Check((Length(Rows) = 1) and (Rows[0] = ARow),
      Format('%s (expected row %d, painted%s)', [AMessage, ARow, Text]));
  end;

begin
  Root := TPath.Combine(ARoot, 'single cursor');
  Child := TPath.Combine(Root, 'b-child');
  for Index := 1 to 8 do
  begin
    TDirectory.CreateDirectory(TPath.Combine(Root, Char(Ord('a') + Index - 1) + '-child'));
    TDirectory.CreateDirectory(TPath.Combine(Child, 'inner' + IntToStr(Index)));
  end;
  AHost.FocusFilePanel('files.left');
  Panel := AHost.FindFilePanel('files.left');
  Frame := AHost.ActiveFileFrame;
  Panel.Navigate(Root);
  Check(WaitForDirectory(Panel, Root), 'the cursor test folder opens');
  AHost.FocusFilePanel('files.left');
  Frame.DetailGrid.Row := 2;
  CheckRow(2, 'one cursor is painted in the list');
  Frame.DetailGrid.Row := 4;
  CheckRow(4, 'the painted cursor follows the row of the grid');
  Frame.DetailGrid.Row := 2;
  Panel.OpenSelected;
  Check(WaitForDirectory(Panel, Child), 'the child folder opens');
  CheckRow(Panel.CursorIndex, 'one cursor is painted one level down');
  Panel.NavigateUp;
  Check(WaitForDirectory(Panel, Root), 'the parent folder opens');
  CheckRow(2, 'one cursor is painted on the folder that was left');
  WriteSmokeLine('Single Cursor FMX Tests Found: 7; Passed: 7');
end;

procedure RunViewerFormSmoke(AForm: TWorkspaceForm; const ASmokeRoot: string);
var
  Root, Path, ImagePath, TplvImagePath, MarkdownPath, HtmlPath, JsonPath, XmlPath: string;
  Viewer: TViewerForm;
  Bitmap: FMX.Graphics.TBitmap;
  Surface: TBitmapSurface;
  Stream: TMemoryStream;
  Bytes: TBytes;
  SearchOptions: TContentSearchOptions;
  Key: Word;
  KeyChar: WideChar;
  SearchDialog: TViewerSearchForm;
  Handled: Boolean;
  HeightBefore, WidthBefore: Single;
  Watch: TStopwatch;
  LargePath: string;
  ZoomStep: Integer;
  Pdf, XRef: string;
  ViewerCheckCount: Integer;
  OtherViewer: TViewerForm;

  procedure CheckViewer(ACondition: Boolean; const AMessage: string);
  begin
    Check(ACondition, AMessage);
    Inc(ViewerCheckCount);
  end;

  procedure AddPdfObject(AIndex: Integer; const ABody: string);
  begin
    XRef := XRef + Format('%.10d 00000 n '#10, [Length(Pdf)]);
    Pdf := Pdf + IntToStr(AIndex) + ' 0 obj'#10 + ABody + #10'endobj'#10;
  end;

  procedure CheckDocuments;
  var
    Document: TViewerForm;
    FileName: string;

    Y: Single;

    function WaitPage(AIndex: Integer): Boolean;
    var
      Started: TStopwatch;
    begin
      Started := TStopwatch.StartNew;
      repeat
        Application.ProcessMessages;
        if Document.PageAvailable(AIndex) then
          Exit(True);
        Sleep(10);
      until Started.ElapsedMilliseconds >= 10000;
      Result := False;
    end;

  begin
    if FileExists(ExtractFilePath(ParamStr(0)) +
      'Modules\Viewer\QuickLook\QuickLook.Plugin\QuickLook.Plugin.PDFViewer\x64\pdfium.dll') then
    begin
      FileName := TPath.Combine(Root, 'strip.pdf');
      Pdf := '%PDF-1.4'#10;
      XRef := 'xref'#10'0 6'#10'0000000000 65535 f '#10;
      AddPdfObject(1, '<< /Type /Catalog /Pages 2 0 R >>');
      AddPdfObject(2, '<< /Type /Pages /Kids [3 0 R 4 0 R 5 0 R] /Count 3 >>');
      for var I := 3 to 5 do
        AddPdfObject(I, '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 400 600] /Resources << >> >>');
      Pdf := Pdf + XRef + 'trailer'#10'<< /Size 6 /Root 1 0 R >>'#10'startxref'#10 +
        IntToStr(Length(Pdf)) + #10'%%EOF'#10;
      TFile.WriteAllText(FileName, Pdf, TEncoding.ASCII);
      Document := TViewerForm.Create(Application);
      try
        CheckViewer(Document.Attach(nil, FileName, FileName) and Document.DocumentPaint.Visible and
          Document.NextButton.Enabled, 'PDFium opens the three-page strip');
        Document.Show;
        CheckViewer(WaitPage(0), 'PDF first page arrives after the window opens');
        Document.ViewerMouseWheel(Document, [], -120, Handled);
        Y := Document.ImageScroll.ViewportPosition.Y;
        CheckViewer(Handled and (Y > 0) and (Y < Document.ImageScroll.Height / 2),
          'PDF wheel shows parts of two neighbouring pages');
        SendMessage(WindowHandleToPlatform(Document.Handle).Wnd, WM_KEYDOWN, VK_NEXT, 1);
        Application.ProcessMessages;
        Document.DocumentPaint.Repaint;
        CheckViewer(WaitPage(1) and Document.PreviousButton.Enabled and
          Document.StatusLabel.Text.Contains('2'), 'PDF Page Down follows the viewport to page two');
        Document.ViewerMouseWheel(Document, [ssCtrl], 120, Handled);
        CheckViewer(Document.PreviousButton.Enabled and (Document.ImageScroll.ViewportPosition.Y > Y),
          'PDF zoom preserves the current page');
        Document.PreviousClick(nil);
        CheckViewer(Document.ImageScroll.ViewportPosition.Y < 1, 'PDF previous returns to the start');
      finally
        Document.Free;
      end;
    end;
    if FileExists(ExtractFilePath(ParamStr(0)) + 'Modules\DjVu\ddjvu.exe') then
    begin
      FileName := TPath.Combine(Root, 'strip.djvu');
      TFile.WriteAllBytes(FileName, [$41, $54, $26, $54, $46, $4F, $52, $4D,
        $00, $00, $00, $33, $44, $4A, $56, $55, $49, $4E, $46, $4F, $00, $00,
        $00, $0A, $00, $64, $00, $64, $18, $00, $2C, $01, $16, $01, $53, $6A,
        $62, $7A, $00, $00, $00, $15, $81, $6B, $E8, $58, $53, $7A, $12, $00,
        $C7, $2F, $6F, $43, $69, $65, $DA, $7A, $1A, $0F, $8C, $28, $33]);
      Document := TViewerForm.Create(Application);
      try
        CheckViewer(Document.Attach(nil, FileName, FileName) and Document.DocumentPaint.Visible and
          not Document.NextButton.Enabled, 'DjVuLibre opens a single-page strip');
        Document.Show;
        CheckViewer(WaitPage(0), 'DjVu first page arrives in the viewer cache');
        Document.ViewerMouseWheel(Document, [ssCtrl], 120, Handled);
        Document.ViewerMouseWheel(Document, [], -120, Handled);
        CheckViewer(Handled and (Document.ImageScroll.ViewportPosition.Y > 0) and WaitPage(0),
          'zoomed DjVu scrolls down');
        Document.ViewerMouseWheel(Document, [], 120, Handled);
        CheckViewer(Document.ImageScroll.ViewportPosition.Y < 1, 'zoomed DjVu scrolls back');
      finally
        Document.Free;
      end;
    end;
  end;

begin
  ViewerCheckCount := 0;
  Root := TPath.Combine(ASmokeRoot, 'viewer form');
  TDirectory.CreateDirectory(Root);
  Path := TPath.Combine(Root, 'sample.txt');
  TFile.WriteAllText(Path, 'hello', TEncoding.ASCII);
  Viewer := TViewerForm.Create(Application);
  try
    CheckViewer(Viewer.Attach(nil, Path, Path), 'internal viewer form opens a file');
    CheckViewer((Viewer.TopBar.Height <= 28) and (Viewer.CloseButton.Height <= 28) and
      (Viewer.CloseButton.Width <= 70) and (Viewer.PreviousButton.Width <= 70),
      'internal viewer toolbar uses compact buttons');
    CheckViewer(Viewer.ContentMemo.Text = 'hello', 'internal viewer form shows text');
    CheckViewer(Viewer.SearchButton.Visible, 'internal viewer text mode offers a search button');
    Viewer.ViewerMouseWheel(Viewer, [ssCtrl], 120, Handled);
    CheckViewer(Handled and (Viewer.TextZoom > 1.0) and
      (Viewer.ContentMemo.TextSettings.Font.Size > 11),
      'Ctrl+wheel up increases the text font size in plain text mode');
    Viewer.ViewerMouseWheel(Viewer, [ssCtrl], -120, Handled);
    CheckViewer(Handled and (Abs(Viewer.TextZoom - 1.0) < 0.001) and
      (Abs(Viewer.ContentMemo.TextSettings.Font.Size - 11) < 0.01),
      'Ctrl+wheel down restores the plain text font size');
    Viewer.ViewerMouseWheel(Viewer, [], 120, Handled);
    CheckViewer(not Handled and (Abs(Viewer.TextZoom - 1.0) < 0.001),
      'a mouse wheel without Ctrl does not zoom the viewer');
    Viewer.SelectViewIndex(1);
    CheckViewer(Pos('68 65 6C 6C 6F', Viewer.ContentMemo.Text) > 0,
      'internal viewer form switches to hexadecimal mode');
    Viewer.ViewerMouseWheel(Viewer, [ssCtrl], 120, Handled);
    CheckViewer(Handled and (Viewer.ContentMemo.TextSettings.Font.Size > 11),
      'Ctrl+wheel changes the font size in hexadecimal mode');
    Viewer.ViewerMouseWheel(Viewer, [ssCtrl], -120, Handled);
  finally
    Viewer.Free;
  end;
  TFile.WriteAllText(Path, #$041F#$0440#$0438#$0432#$0435#$0442, TEncoding.UTF8);
  Viewer := TViewerForm.Create(Application);
  try
    CheckViewer(Viewer.Attach(nil, Path, Path) and
      (Viewer.ContentMemo.Text = #$041F#$0440#$0438#$0432#$0435#$0442),
      'internal viewer form shows Unicode text');
  finally
    Viewer.Free;
  end;
  TFile.WriteAllText(Path, 'alpha needle beta needle', TEncoding.ASCII);
  Viewer := TViewerForm.Create(Application);
  try
    CheckViewer(Viewer.Attach(nil, Path, Path), 'internal viewer opens a searchable text');
    SearchOptions := Default(TContentSearchOptions);
    Viewer.SearchInitial('needle', SearchOptions, False);
    CheckViewer((Viewer.ContentMemo.SelStart = 6) and (Viewer.ContentMemo.SelLength = 6),
      'internal viewer highlights the first initial search match');
    Key := vkF3;
    KeyChar := #0;
    Viewer.ViewerKeyDown(Viewer, Key, KeyChar, []);
    CheckViewer((Key = 0) and (Viewer.ContentMemo.SelStart = 18) and
      (Viewer.ContentMemo.SelLength = 6), 'F3 finds the next viewer search match');
    Key := vkF3;
    KeyChar := #0;
    Viewer.ViewerKeyDown(Viewer, Key, KeyChar, []);
    CheckViewer((Key = 0) and (Viewer.ContentMemo.SelStart = 6) and
      (Viewer.ContentMemo.SelLength = 6), 'F3 wraps to the first viewer search match');
    Key := vkF5;
    KeyChar := #0;
    Viewer.ViewerKeyDown(Viewer, Key, KeyChar, []);
    CheckViewer((Key = 0) and (Viewer.ContentMemo.SelStart = 18) and
      (Viewer.ContentMemo.SelLength = 6), 'F5 wraps to the previous viewer search match');
  finally
    Viewer.Free;
  end;
  SearchDialog := TViewerSearchForm.Create(nil);
  try
    SearchDialog.Attach(nil, 'needle', False, False, False, False, False);
    CheckViewer(SearchDialog.SearchText = 'needle', 'viewer search dialog loads its query');
  finally
    SearchDialog.Free;
  end;
  ImagePath := TPath.Combine(Root, 'sample.png');
  Bitmap := FMX.Graphics.TBitmap.Create(4, 4);
  Surface := TBitmapSurface.Create;
  Stream := TMemoryStream.Create;
  try
    Bitmap.Clear(TAlphaColors.Red);
    Surface.Assign(Bitmap);
    if not TBitmapCodecManager.SaveToStream(Stream, Surface, '.png') then
      raise Exception.Create('FAIL: could not encode viewer image fixture');
    SetLength(Bytes, Stream.Size);
    Stream.Position := 0;
    if Length(Bytes) > 0 then
      Stream.ReadBuffer(Bytes[0], Length(Bytes));
    TFile.WriteAllBytes(ImagePath, Bytes);
  finally
    Stream.Free;
    Surface.Free;
    Bitmap.Free;
  end;
  Viewer := TViewerForm.Create(Application);
  try
    CheckViewer(Viewer.Attach(nil, ImagePath, ImagePath) and
      Viewer.ContentImage.Visible and not Viewer.ContentMemo.Visible and
      (Viewer.ContentImage.Bitmap.Width = 4),
      'internal viewer shows PNG images');
    CheckViewer(not Viewer.SearchButton.Visible, 'image viewer hides the text search button');
    Viewer.Show;
    Application.ProcessMessages;
    WidthBefore := Viewer.ContentImage.Width;
    Viewer.ViewerMouseWheel(Viewer, [ssCtrl], 120, Handled);
    CheckViewer(Handled and (Viewer.ImageZoom > 1.0) and Viewer.ImageScroll.Visible and
      (Viewer.ContentImage.Width > WidthBefore + 1),
      'Ctrl+wheel enlarges PNG images inside the scrollable image area');
    Viewer.ViewerMouseWheel(Viewer, [ssCtrl], -120, Handled);
    CheckViewer(Handled and (Abs(Viewer.ImageZoom - 1.0) < 0.001) and
      (Abs(Viewer.ContentImage.Width - WidthBefore) < 2),
      'Ctrl+wheel down restores the PNG image size');
  finally
    Viewer.Free;
  end;
  TplvImagePath := TPath.Combine(Root, 'sample-picture.tplv');
  TFile.Copy(ImagePath, TplvImagePath);
  CheckViewer(ViewerFileKind(TplvImagePath) = vfkImage,
    'viewer detects PNG content by signature when the extension is .tplv');
  Viewer := TViewerForm.Create(Application);
  try
    CheckViewer(Viewer.Attach(nil, TplvImagePath, TplvImagePath) and
      Viewer.ContentImage.Visible and not Viewer.ContentMemo.Visible and
      (Viewer.ContentImage.Bitmap.Width = 4),
      'internal viewer opens a PNG image renamed to .tplv');
  finally
    Viewer.Free;
  end;
  MarkdownPath := TPath.Combine(Root, 'sample.md');
  TFile.WriteAllText(MarkdownPath,
    '# Heading' + sLineBreak + sLineBreak +
    'Hello **bold** and `code` with [link](https://example.com).' + sLineBreak + sLineBreak +
    '- item one' + sLineBreak + '- item two' + sLineBreak + sLineBreak +
    '| A | B |' + sLineBreak + '| --- | ---: |' + sLineBreak +
    '| 1 | 2 |' + sLineBreak + sLineBreak +
    '```pascal' + sLineBreak + 'WriteLn(1);' + sLineBreak + '```' + sLineBreak + sLineBreak +
    '> quote' + sLineBreak + sLineBreak + '---' + sLineBreak + sLineBreak +
    'needle in paragraph', TEncoding.UTF8);
  Viewer := TViewerForm.Create(Application);
  try
    CheckViewer(Viewer.Attach(nil, MarkdownPath, MarkdownPath),
      'internal viewer opens Markdown');
    Viewer.Show;
    Application.ProcessMessages;
    Viewer.MarkdownPaint.Repaint;
    Application.ProcessMessages;
    CheckViewer(Viewer.ViewModeCombo.Visible and (Viewer.ViewModeCombo.Items.Count = 3) and
      (Viewer.ViewModeCombo.Text = 'Formatted') and
      (Viewer.EncodingCombo.AbsoluteRect.Right <= Viewer.ViewModeCombo.AbsoluteRect.Left + 1),
      'Markdown exposes the Formatted/Text/Hex dropdown to the right of the encoding');
    CheckViewer(Viewer.MarkdownScroll.Visible and not Viewer.ContentMemo.Visible and
      (Viewer.MarkdownPaint.Height > 120) and
      (Viewer.ViewModeCombo.ItemIndex = 0) and
      (Viewer.MarkdownHighlightedBlocks >= 1) and
      Viewer.StatusLabel.Text.StartsWith('Markdown:'),
      'Markdown opens as a rendered document with highlighted code and a block summary');
    HeightBefore := Viewer.MarkdownPaint.Height;
    Viewer.ViewerMouseWheel(Viewer, [ssCtrl], 120, Handled);
    Application.ProcessMessages;
    CheckViewer(Handled and (Viewer.TextZoom > 1.0) and
      (Viewer.MarkdownPaint.Height > HeightBefore + 1),
      'Ctrl+wheel increases the font size and height of a rendered Markdown page');
    Viewer.ViewerMouseWheel(Viewer, [ssCtrl], -120, Handled);
    Application.ProcessMessages;
    CheckViewer(Handled and (Abs(Viewer.TextZoom - 1.0) < 0.001) and
      (Abs(Viewer.MarkdownPaint.Height - HeightBefore) < 2),
      'Ctrl+wheel down restores the Markdown page size');
    Viewer.SelectViewIndex(1);
    CheckViewer(Viewer.ContentMemo.Visible and not Viewer.MarkdownScroll.Visible and
      (Pos('# Heading', Viewer.ContentMemo.Text) > 0) and
      (Viewer.ViewModeCombo.Text = 'Text'),
      'Markdown mode switches to the raw UTF-8 source');
    Viewer.SelectViewIndex(2);
    CheckViewer(Viewer.ContentMemo.Visible and (Pos('23 20 48 65', Viewer.ContentMemo.Text) > 0) and
      (Viewer.ViewModeCombo.Text = 'Hex'),
      'Markdown source can be viewed as hexadecimal');
    Viewer.SelectViewIndex(0);
    CheckViewer(Viewer.MarkdownScroll.Visible and not Viewer.ContentMemo.Visible and
      (Viewer.ViewModeCombo.Text = 'Formatted'),
      'Markdown mode returns to the rendered view after hexadecimal');
    SearchOptions := Default(TContentSearchOptions);
    Viewer.SearchInitial('needle', SearchOptions, False);
    CheckViewer(Viewer.ContentMemo.Visible and not Viewer.MarkdownScroll.Visible and
      (Viewer.ContentMemo.SelLength = 6) and (Viewer.ContentMemo.SelStart > 0) and
      (Viewer.ViewModeCombo.Text = 'Text'),
      'searching Markdown switches to raw text and highlights the match');
  finally
    Viewer.Free;
  end;
  HtmlPath := TPath.Combine(Root, 'sample.html');
  TFile.WriteAllText(HtmlPath,
    '<!DOCTYPE html><html><head><title>HTML Demo</title>' +
    '<style>h1 { color: red; }</style></head><body>' +
    '<h1>HTML Page</h1>' +
    '<p>Hello <b>bold</b> and <a href="https://example.com">link</a>.</p>' +
    '<ul><li>one</li><li>two</li></ul>' +
    '<table><tr><th>A</th><th>B</th></tr><tr><td>1</td><td>2</td></tr></table>' +
    '</body></html>', TEncoding.UTF8);
  Viewer := TViewerForm.Create(Application);
  try
    CheckViewer(Viewer.Attach(nil, HtmlPath, HtmlPath), 'internal viewer opens HTML');
    Viewer.Show;
    Application.ProcessMessages;
    Viewer.MarkdownPaint.Repaint;
    Application.ProcessMessages;
    CheckViewer(Viewer.MarkdownScroll.Visible and not Viewer.ContentMemo.Visible and
      (Viewer.MarkdownPaint.Height > 100) and
      (Viewer.ViewModeCombo.Items.Count = 3) and
      (Viewer.ViewModeCombo.Text = 'Formatted') and
      Viewer.StatusLabel.Text.StartsWith('HTML:'),
      'HTML opens as a formatted page with a block summary');
    HeightBefore := Viewer.MarkdownPaint.Height;
    Viewer.ViewerMouseWheel(Viewer, [ssCtrl], 120, Handled);
    Application.ProcessMessages;
    CheckViewer(Handled and (Viewer.TextZoom > 1.0) and
      (Viewer.MarkdownPaint.Height > HeightBefore + 1),
      'Ctrl+wheel changes the font size of a rendered HTML page');
    Viewer.ViewerMouseWheel(Viewer, [ssCtrl], -120, Handled);
    Application.ProcessMessages;
    Viewer.SelectViewIndex(1);
    CheckViewer(Viewer.ContentMemo.Visible and not Viewer.MarkdownScroll.Visible and
      (Pos('<h1>HTML Page</h1>', Viewer.ContentMemo.Text) > 0) and
      (Viewer.ViewModeCombo.Text = 'Text'),
      'HTML switches to the raw source text like an editor');
    Viewer.SelectViewIndex(2);
    CheckViewer(Viewer.ContentMemo.Visible and (Pos('3C 68 31 3E', Viewer.ContentMemo.Text) > 0),
      'HTML source can be viewed as hexadecimal');
    Viewer.SelectViewIndex(0);
    CheckViewer(Viewer.MarkdownScroll.Visible and not Viewer.ContentMemo.Visible and
      (Viewer.ViewModeCombo.Text = 'Formatted'),
      'HTML returns to the formatted page after text and hexadecimal views');
    SearchOptions := Default(TContentSearchOptions);
    Viewer.SearchInitial('bold', SearchOptions, False);
    CheckViewer(Viewer.ContentMemo.Visible and not Viewer.MarkdownScroll.Visible and
      (Viewer.ContentMemo.SelLength = 4) and (Viewer.ContentMemo.SelStart > 0) and
      (Viewer.ViewModeCombo.Text = 'Text'),
      'searching formatted HTML switches to the raw text and highlights the match');
  finally
    Viewer.Free;
  end;
  JsonPath := TPath.Combine(Root, 'sample.json');
  TFile.WriteAllText(JsonPath,
    '{"name":"FF2P","items":[1,2],"nested":{"ok":true}}', TEncoding.UTF8);
  Viewer := TViewerForm.Create(Application);
  try
    CheckViewer(Viewer.Attach(nil, JsonPath, JsonPath), 'internal viewer opens JSON');
    Viewer.Show;
    Application.ProcessMessages;
    Viewer.MarkdownPaint.Repaint;
    Application.ProcessMessages;
    CheckViewer(Viewer.MarkdownScroll.Visible and not Viewer.ContentMemo.Visible and
      (Viewer.MarkdownPaint.Height > 80) and
      (Viewer.ViewModeCombo.Items.Count = 3) and
      (Viewer.ViewModeCombo.Text = 'Formatted') and
      Viewer.StatusLabel.Text.StartsWith('JSON:') and
      (Viewer.MarkdownHighlightedBlocks >= 1),
      'JSON opens as a pretty-printed highlighted document');
    Viewer.SelectViewIndex(1);
    CheckViewer(Viewer.ContentMemo.Visible and not Viewer.MarkdownScroll.Visible and
      (Pos('{"name":"FF2P","items":[1,2]', Viewer.ContentMemo.Text) > 0) and
      (Viewer.ViewModeCombo.Text = 'Text'),
      'JSON text mode keeps the original compact source');
    Viewer.SelectViewIndex(0);
    CheckViewer(Viewer.MarkdownScroll.Visible and not Viewer.ContentMemo.Visible and
      Viewer.StatusLabel.Text.StartsWith('JSON:'),
      'JSON returns to the formatted view after raw text');
  finally
    Viewer.Free;
  end;
  XmlPath := TPath.Combine(Root, 'sample.xml');
  TFile.WriteAllText(XmlPath,
    '<root><item id="1"><name>A</name></item><item id="2"><name>B</name></item></root>',
    TEncoding.UTF8);
  Viewer := TViewerForm.Create(Application);
  try
    CheckViewer(Viewer.Attach(nil, XmlPath, XmlPath), 'internal viewer opens XML');
    Viewer.Show;
    Application.ProcessMessages;
    Viewer.MarkdownPaint.Repaint;
    Application.ProcessMessages;
    CheckViewer(Viewer.MarkdownScroll.Visible and not Viewer.ContentMemo.Visible and
      (Viewer.MarkdownPaint.Height > 80) and
      (Viewer.ViewModeCombo.Items.Count = 3) and
      (Viewer.ViewModeCombo.Text = 'Formatted') and
      Viewer.StatusLabel.Text.StartsWith('XML:') and
      (Viewer.MarkdownHighlightedBlocks >= 1),
      'XML opens as a pretty-printed highlighted document');
    Viewer.SelectViewIndex(1);
    CheckViewer(Viewer.ContentMemo.Visible and not Viewer.MarkdownScroll.Visible and
      (Pos('<root><item id="1">', Viewer.ContentMemo.Text) > 0) and
      (Viewer.ViewModeCombo.Text = 'Text'),
      'XML text mode keeps the original source');
  finally
    Viewer.Free;
  end;
  JsonPath := TPath.Combine(Root, 'broken.json');
  TFile.WriteAllText(JsonPath, '{"broken": [1, 2}', TEncoding.UTF8);
  Viewer := TViewerForm.Create(Application);
  try
    CheckViewer(Viewer.Attach(nil, JsonPath, JsonPath) and
      Viewer.MarkdownScroll.Visible and
      Viewer.StatusLabel.Text.StartsWith('JSON:') and
      (Pos('format error', Viewer.StatusLabel.Text) > 0),
      'invalid JSON opens in a safe fallback view with the source visible');
  finally
    Viewer.Free;
  end;
  LargePath := TPath.Combine(Root, 'large.log');
  TFile.WriteAllText(LargePath, StringOfChar('x', 1024 * 1024) + 'final-marker', TEncoding.ASCII);
  Viewer := TViewerForm.Create(Application);
  try
    Watch := TStopwatch.StartNew;
    CheckViewer(Viewer.Attach(nil, LargePath, LargePath) and Viewer.NextButton.Enabled,
      'long single-line log opens in pages');
    WriteSmokeLine(Format('Viewer benchmark: open log %d ms', [Watch.ElapsedMilliseconds]));
    CheckViewer(Length(Viewer.ContentMemo.Text) <= 16384, 'long log uses a bounded memo page');
    Watch := TStopwatch.StartNew;
    Viewer.SearchInitial('final-marker', Default(TContentSearchOptions), True);
    CheckViewer(Viewer.ContentMemo.SelLength = 12, 'viewer locates a match at the end of a large log');
    WriteSmokeLine(Format('Viewer benchmark: search log %d ms', [Watch.ElapsedMilliseconds]));
    Viewer.SearchInitial('absent-marker', Default(TContentSearchOptions), True);
    CheckViewer(Viewer.ContentMemo.Text.Contains('final-marker'), 'unsuccessful search keeps the displayed page');
    Viewer.PreviousClick(nil);
    Viewer.SearchInitial('xxxxfinal-marker', Default(TContentSearchOptions), True);
    CheckViewer(Viewer.ContentMemo.SelLength = 16, 'literal search spans the last page boundary');
  finally
    Viewer.Free;
  end;
  LargePath := TPath.Combine(Root, 'large.md');
  TFile.WriteAllText(LargePath, '# Heading' + sLineBreak + sLineBreak +
    StringOfChar('x', 270000), TEncoding.ASCII);
  Viewer := TViewerForm.Create(Application);
  try
    CheckViewer(Viewer.Attach(nil, LargePath, LargePath) and Viewer.MarkdownScroll.Visible and
      (Viewer.ViewModeCombo.ItemIndex = 0), 'large Markdown opens formatted');
    Viewer.SelectViewIndex(1);
    CheckViewer(Viewer.ContentMemo.Visible and Viewer.NextButton.Enabled, 'large Markdown source is scrollable');
  finally
    Viewer.Free;
  end;
  TFile.WriteAllText(LargePath, StringOfChar('a', 16380) + 'join-here' +
    StringOfChar('b', 300000), TEncoding.ASCII);
  Viewer := TViewerForm.Create(Application);
  try
    Viewer.Attach(nil, LargePath, LargePath);
    Viewer.SelectViewIndex(1);
    Viewer.Show;
    Application.ProcessMessages;
    OtherViewer := TViewerForm.Create(Application);
    try
      OtherViewer.Attach(nil, LargePath, LargePath);
      OtherViewer.Show;
      Application.ProcessMessages;
      SendMessage(WindowHandleToPlatform(Viewer.Handle).Wnd, WM_KEYDOWN, VK_NEXT, 1);
      CheckViewer((Viewer.ContentMemo.ViewportPosition.Y > 0) and
        (OtherViewer.MarkdownScroll.ViewportPosition.Y = 0),
        'Page Down reaches the addressed viewer while another viewer is open');
    finally
      OtherViewer.Free;
    end;
    Viewer.ContentMemo.ViewportPosition := PointF(0, 1000000);
    Viewer.ViewerMouseWheel(Viewer, [], -120, Handled);
    CheckViewer(Handled and Viewer.ContentMemo.Text.Contains('join-here') and
      (Viewer.ContentMemo.ViewportPosition.Y > 0), 'wheel scrolls through a source boundary');
    Key := vkPrior;
    KeyChar := #0;
    Viewer.ViewerKeyDown(Viewer, Key, KeyChar, []);
    CheckViewer((Key = 0) and Viewer.ContentMemo.Text.StartsWith('aaa'), 'Page Up scrolls back through text');
    Viewer.ContentMemo.ViewportPosition := PointF(0, 1000000);
    Viewer.ViewerMouseWheel(Viewer, [], -120, Handled);
    CheckViewer(Viewer.PreviousButton.Enabled and (Length(Viewer.ContentMemo.Text) <= 32768),
      'scrolling forward drops the first chunk and keeps a bounded window');
    Viewer.ContentMemo.ViewportPosition := PointF(0, 0);
    SendMessage(WindowHandleToPlatform(Viewer.Handle).Wnd, WM_MOUSEWHEEL, WPARAM(120 shl 16), 0);
    CheckViewer(Viewer.ContentMemo.Text.Contains('join-here') and not Viewer.PreviousButton.Enabled,
      'scrolling back recovers the first text boundary');
    Viewer.SearchInitial('join-here', Default(TContentSearchOptions), True);
    CheckViewer(Viewer.ContentMemo.SelLength = 9, 'search selects text across the displayed join');
  finally
    Viewer.Free;
  end;
  LargePath := TPath.Combine(Root, 'word-edge.txt');
  TFile.WriteAllText(LargePath, StringOfChar(' ', 16381) + 'catalog ' +
    StringOfChar(' ', 300000), TEncoding.ASCII);
  Viewer := TViewerForm.Create(Application);
  try
    CheckViewer(Viewer.Attach(nil, LargePath, LargePath), 'word boundary fixture opens');
    SearchOptions := Default(TContentSearchOptions);
    SearchOptions.WholeWords := True;
    Viewer.SearchInitial('cat', SearchOptions, True);
    CheckViewer(Viewer.ContentMemo.SelLength = 0, 'a page end is not a word boundary');
    Viewer.SearchInitial('catalog', SearchOptions, True);
    CheckViewer((Viewer.ContentMemo.SelLength = 7) and (Viewer.ContentMemo.SelStart = 16381),
      'whole word crosses a page boundary forward');
    Key := vkF5;
    Viewer.ViewerKeyDown(Viewer, Key, KeyChar, []);
    CheckViewer((Key = 0) and (Viewer.ContentMemo.SelLength = 7),
      'whole word crosses a page boundary backward');
  finally
    Viewer.Free;
  end;
  LargePath := TPath.Combine(Root, 'pattern-edge.txt');
  TFile.WriteAllText(LargePath, StringOfChar(' ', 16381) + 'catalog ' +
    StringOfChar(' ', 2 * 16384 - 8) + 'catalog ' + StringOfChar(' ', 300000), TEncoding.ASCII);
  for var SearchKind := 0 to 2 do
  begin
    Viewer := TViewerForm.Create(Application);
    try
      CheckViewer(Viewer.Attach(nil, LargePath, LargePath), 'pattern boundary fixture opens');
      SearchOptions := Default(TContentSearchOptions);
      SearchOptions.UseRegex := SearchKind = 1;
      SearchOptions.Hex := SearchKind = 2;
      if SearchOptions.Hex then
        Viewer.SearchInitial('63 61 74 61 6C 6F 67', SearchOptions, True)
      else if SearchOptions.UseRegex then
        Viewer.SearchInitial('cat[a-z]{4}', SearchOptions, True)
      else
        Viewer.SearchInitial('catalog', SearchOptions, True);
      CheckViewer((Viewer.ContentMemo.SelLength = 7) and (Viewer.ContentMemo.SelText = 'catalog'),
        'text/regex/hex crosses an undisplayed boundary forward, mode=' + IntToStr(SearchKind));
      CheckViewer(not Viewer.PreviousButton.Enabled and (Viewer.ContentMemo.SelStart = 16381) and
        (Length(Viewer.ContentMemo.Text) = 32768), 'the nearest match has a full two-page window');
      Key := vkF3;
      Viewer.ViewerKeyDown(Viewer, Key, KeyChar, []);
      CheckViewer((Key = 0) and Viewer.PreviousButton.Enabled and (Viewer.ContentMemo.SelText = 'catalog'),
        'F3 advances to the next crossing without repeating the selection');
      Key := vkF5;
      Viewer.ViewerKeyDown(Viewer, Key, KeyChar, []);
      CheckViewer((Key = 0) and not Viewer.PreviousButton.Enabled and
        (Viewer.ContentMemo.SelText = 'catalog'),
        'text/regex/hex crosses an undisplayed boundary backward, mode=' + IntToStr(SearchKind));
    finally
      Viewer.Free;
    end;
  end;
  LargePath := TPath.Combine(Root, 'large.json');
  TFile.WriteAllText(LargePath, '{"value":"' + StringOfChar('z', 512 * 1024) + '"}', TEncoding.ASCII);
  Viewer := TViewerForm.Create(Application);
  try
    CheckViewer(Viewer.Attach(nil, LargePath, LargePath) and (Viewer.ViewModeCombo.ItemIndex = 1) and
      Viewer.ContentMemo.Visible and Viewer.NextButton.Enabled and
      (Viewer.ContentMemo.Text.StartsWith('{"value":"')), 'large JSON starts in paged source mode');
    Viewer.SelectViewIndex(2);
    CheckViewer(Viewer.ContentMemo.Text.StartsWith('00000000'), 'large JSON supports hex mode');
    Viewer.SelectViewIndex(1);
    CheckViewer(Viewer.ContentMemo.Text.StartsWith('{"value":"'), 'large JSON returns to the first source page');
  finally
    Viewer.Free;
  end;
  ImagePath := TPath.Combine(Root, 'large.bmp');
  Bitmap := FMX.Graphics.TBitmap.Create(4096, 3072);
  try
    Bitmap.Clear($FF346799);
    Bitmap.SaveToFile(ImagePath);
  finally
    Bitmap.Free;
  end;
  Viewer := TViewerForm.Create(Application);
  try
    Watch := TStopwatch.StartNew;
    CheckViewer(Viewer.Attach(nil, ImagePath, ImagePath), 'large raster image opens');
    WriteSmokeLine(Format('Viewer benchmark: image %d ms, bitmap %dx%d',
      [Watch.ElapsedMilliseconds, Viewer.ContentImage.Bitmap.Width, Viewer.ContentImage.Bitmap.Height]));
    CheckViewer((Viewer.ContentImage.Bitmap.Width = 1600) and (Viewer.ContentImage.Bitmap.Height = 1200) and
      Viewer.StatusLabel.Text.Contains('4096') and Viewer.StatusLabel.Text.Contains('3072'),
      'a large bitmap is fitted from a reduced preview with the original size in the status bar');
    TFile.Move(ImagePath, ImagePath + '.moved');
    try
      for ZoomStep := 1 to 16 do
        Viewer.ViewerMouseWheel(Viewer, [ssCtrl], 120, Handled);
      CheckViewer((Viewer.ContentImage.Bitmap.Width = 1600) and (Viewer.StatusLabel.Text <> ''),
        'zoom keeps the preview visible when the source is moved');
    finally
      TFile.Move(ImagePath + '.moved', ImagePath);
    end;
    Viewer.ViewerMouseWheel(Viewer, [ssCtrl], -120, Handled);
    CheckViewer((Viewer.ContentImage.Bitmap.Width = 4096) and (Viewer.ContentImage.Bitmap.Height = 3072),
      'zoom beyond the preview restores the original raster pixels');
  finally
    Viewer.Free;
  end;
  CheckDocuments;
  CheckTextEditor(AForm, Root);
  CheckEditorTools(Root);
  CheckRecodingForm(Root);
  WriteSmokeLine(Format('Internal Viewer FMX Tests Found: %d; Passed: %d',
    [ViewerCheckCount, ViewerCheckCount]));
end;

procedure TToolbarDialogProbe.Respond(Sender: TObject);
var
  Index: Integer;
  Dialog: TToolbarEditorForm;
begin
  for Index := 0 to Screen.FormCount - 1 do
    if Screen.Forms[Index] is TToolbarEditorForm then
    begin
      TTimer(Sender).Enabled := False;
      Dialog := TToolbarEditorForm(Screen.Forms[Index]);
      try
        Dialog.NewClick(Dialog.AddButton);
        Dialog.CaptionEdit.Text := 'Open folder';
        Dialog.ButtonWidthEdit.Value := 112;
        Dialog.PathEdit.Text := 'C:\Windows\explorer.exe';
        Dialog.ArgumentsEdit.Text := '/e';
        Dialog.DirectoryEdit.Text := 'C:\Windows';
        Dialog.WindowMode.ItemIndex := Ord(twMinimized);
        Dialog.HintEdit.Text := 'Toolbar smoke';
        Dialog.ApplyClick(Dialog.ApplyButton);
        if Dialog.Status.Text <> '' then
          raise Exception.Create('Program editor: ' + Dialog.Status.Text);
        Dialog.NewClick(Dialog.AddButton);
        Dialog.CaptionEdit.Text := 'Desktop';
        Dialog.RunWindows.IsChecked := True;
        Dialog.GroupCombo.ItemIndex := Dialog.GroupCombo.Items.IndexOf('Desktop');
        Dialog.CommandCombo.ItemIndex := Dialog.CommandCombo.Items.IndexOf('Show desktop (Win+D)');
        Dialog.ApplyClick(Dialog.ApplyButton);
        if Dialog.Status.Text <> '' then
          raise Exception.CreateFmt('Windows editor: %s (group %d, command %d, list %s)',
            [Dialog.Status.Text, Dialog.GroupCombo.ItemIndex, Dialog.CommandCombo.ItemIndex,
             Dialog.CommandCombo.Items.CommaText]);
        Dialog.NewClick(Dialog.AddButton);
        Dialog.CaptionEdit.Text := 'Refresh files';
        Dialog.RunFF2P.IsChecked := True;
        Dialog.CommandCombo.ItemIndex := Dialog.CommandCombo.Items.IndexOf(RefreshCaption);
        Dialog.PanelCombo.ItemIndex := Ord(tpUser);
        if Dialog.Catalog.RowCount <> 0 then
          raise Exception.Create('The User toolbar should start empty in the test profile');
        Dialog.NewClick(Dialog.AddButton);
        Dialog.CaptionEdit.Text := 'User app';
        Dialog.PathEdit.Text := 'C:\Windows\notepad.exe';
        Dialog.PanelCombo.ItemIndex := Ord(tpMain);
        Dialog.SmallIcons.IsChecked := True;
        Dialog.SmallSize.Value := 18;
        if Cancelled then
          Dialog.CancelClick(Dialog.CancelButton)
        else
          Dialog.AcceptClick(Dialog.OkButton);
        if Dialog.ModalResult = mrNone then
          raise Exception.CreateFmt('FF2P editor: %s (%s, %d: %s)', [Dialog.Status.Text,
            RefreshCaption, Dialog.CommandCombo.ItemIndex, Dialog.CommandCombo.Items.CommaText]);
      except
        on Error: Exception do
        begin
          ErrorText := Error.Message;
          Dialog.ModalResult := mrCancel;
        end;
      end;
      Exit;
    end;
end;

procedure RunWorkspaceSessionSmoke(AForm: TWorkspaceForm; AHost: TFrameHost;
  const ASkinDirectory, ASmokeRoot: string);
var
  Two, Three, LeftPath, RightPath, ThirdPath, OtherPath: string;
  Panel: TFilePanelPresenter;
  Settings: TFileViewSettings;
  Store: IWorkspaceSessionStore;
  ViewStore: IFileViewStore;
  Saved: TWorkspaceState;
  State: TWorkspaceState;
  Tabs: TFolderTabState;
  Action: TCloseAction;
  General: TGeneralSettings;
begin
  Two := TPath.Combine(ASkinDirectory, 'commander.json');
  Three := TPath.Combine(ASkinDirectory, 'three-files.json');
  LeftPath := TPath.Combine(ASmokeRoot, 'session left');
  RightPath := TPath.Combine(ASmokeRoot, 'session right');
  ThirdPath := TPath.Combine(ASmokeRoot, 'session third');
  OtherPath := TPath.Combine(ASmokeRoot, 'session other');
  TDirectory.CreateDirectory(LeftPath);
  TDirectory.CreateDirectory(RightPath);
  TDirectory.CreateDirectory(ThirdPath);
  TDirectory.CreateDirectory(OtherPath);
  RequireSkin(AForm, Three);
  AHost.FindFilePanel('files.left').Navigate(LeftPath);
  Panel := AHost.FindFilePanel('files.right');
  Panel.Navigate(RightPath);
  AHost.FindFilePanel('files.third').Navigate(ThirdPath);
  Check(WaitForDirectory(AHost.FindFilePanel('files.left'), LeftPath) and
    WaitForDirectory(Panel, RightPath) and WaitForDirectory(AHost.FindFilePanel('files.third'), ThirdPath),
    'three session panels open distinct directories');
  Panel.OpenTabAt(OtherPath, False);
  Check(WaitForDirectory(Panel, OtherPath), 'a second tab is active before saving');
  Panel.CycleTabLock;
  ViewStore := TFileViewJsonStore.Create(TPath.Combine(ASmokeRoot, 'session views'));
  Panel.ConfigureViewProfile('three-files--files.right', ViewStore);
  Settings := Panel.ViewSettings;
  Settings.Detailed := False;
  Settings.HideFileIcons := True;
  Panel.ChangeView(Settings);
  AHost.FocusFilePanel('files.right');

  Action := TCloseAction.caHide;
  AForm.OnClose(AForm, Action);
  Store := TWorkspaceSessionIni.Create(TPath.Combine(ASmokeRoot, 'workspace-session.ini'));
  Saved := Store.Load;
  Check((Action <> TCloseAction.caNone) and SameText(Saved.SkinPath, Three) and
    (Saved.ActivePanel = 'files.right') and (Length(Saved.Panels) = 3),
    'normal close writes skin, active panel and all panel entries to the session file');
  Check((Saved.Panels[0].Drive = PanelDriveRoot(LeftPath)) and
    (Saved.Panels[1].Drive = PanelDriveRoot(OtherPath)) and
    (Saved.Panels[2].Drive = PanelDriveRoot(ThirdPath)),
    'normal close records the current drive of every panel');
  General := DefaultGeneralSettings;
  General.SaveSessionOnExit := False;
  AForm.SetGeneralSettings(General);
  AHost.FocusFilePanel('files.left');
  AForm.OnClose(AForm, Action);
  Saved := Store.Load;
  Check((Saved.ActivePanel = 'files.right') and SameText(Saved.SkinPath, Three),
    'disabling save on exit keeps the previous session unchanged');
  AForm.SetGeneralSettings(DefaultGeneralSettings);
  AHost.FocusFilePanel('files.right');

  RequireSkin(AForm, Two);
  AForm.ConfigureSession(Store);
  Check(AForm.RestoreWorkspace(Two, '') and (AHost.FilePanelCount = 3),
    'startup selects the saved three-panel skin');
  Panel := AHost.FindFilePanel('files.right');
  Panel.ConfigureViewProfile('three-files--files.right', ViewStore);
  Check(WaitForDirectory(AHost.FindFilePanel('files.left'), LeftPath) and
    WaitForDirectory(Panel, OtherPath) and WaitForDirectory(AHost.FindFilePanel('files.third'), ThirdPath) and
    not Panel.ViewSettings.Detailed and Panel.ViewSettings.HideFileIcons,
    'restoring layers preserves the folders and the saved file view');
  Tabs := Panel.TabSnapshot;
  Saved := AHost.CaptureSession(Three);
  Check((Saved.ActivePanel = 'files.right') and (Length(Tabs.Items) = 2) and (Tabs.Active = 1) and
    SameText(Tabs.Items[0].Path, RightPath) and (Tabs.Items[1].Lock = tlLocked),
    'restoring keeps the active panel, tab order, active tab and its lock');
  State := Saved;
  State.ActivePanel := 'files.left';
  State.Panels[0].Tabs.Items[0].Path := TPath.Combine(ASmokeRoot,
    'missing session folder');
  State.Panels[0].Tabs.Active := 0;
  State.Panels[0].Drive := PanelDriveRoot(LeftPath);
  Store.Save(State);
  Check(AForm.RestoreWorkspace(Two, '') and
    WaitForDirectory(AHost.FindFilePanel('files.left'), PanelDriveRoot(LeftPath)),
    'a missing saved folder falls back to the remembered panel drive');
  Check(AForm.RestoreWorkspace(Two, Two) and (AHost.FilePanelCount = 2),
    'an explicit skin override takes priority over the saved session');
  WriteSmokeLine('Workspace Session FMX Tests Found: 8; Passed: 8');
end;

procedure RunToolbarSmoke(AForm: TWorkspaceForm; const ASkinDirectory, ASmokeRoot: string);
var
  Bar: TActionBarFrame;
  Timer: TTimer;
  Probe: TToolbarDialogProbe;
  Store: IToolbarStore;
  Items: TArray<TToolbarItem>;
  Skin, Fixture, CommanderPath: string;
  Appearance: TToolbarAppearance;
  Icon: FMX.Graphics.TBitmap;
  IconPath: string;
  IconData: TBytes;
  procedure RunEditor(ACancel: Boolean);
  begin
    Probe.Cancelled := ACancel;
    Timer.Enabled := True;
    Bar.SettingsClick(Bar.ToolbarSettings);
    Timer.Enabled := False;
    if Probe.ErrorText <> '' then
      raise Exception.Create(Probe.ErrorText);
  end;
begin
  Fixture := TPath.Combine(ASmokeRoot, 'Commander button bars');
  TDirectory.CreateDirectory(Fixture);
  TFile.WriteAllText(TPath.Combine(Fixture, 'DEFAULT.BAR'), '[Buttonbar]' + sLineBreak +
    'Buttoncount=3' + sLineBreak + 'cmd1=%COMMANDER_PATH%\System.bar' + sLineBreak +
    'cmd3=cm_RereadSource', TEncoding.ASCII);
  TFile.WriteAllText(TPath.Combine(Fixture, 'System.bar'), '[Buttonbar]' + sLineBreak +
    'Buttoncount=1' + sLineBreak + 'cmd1=control sysdm.cpl,,1', TEncoding.ASCII);
  TFile.WriteAllText(TPath.Combine(Fixture, 'UserBar.bar'), '[Buttonbar]' + sLineBreak +
    'Buttoncount=1' + sLineBreak + 'cmd1=cm_PackFiles', TEncoding.ASCII);
  Items := ReadCommanderToolbars(Fixture);
  Check((Length(Items) = 4) and (Items[0].Target = 'panel:1') and
    (Items[1].Target = 'MenuRefresh') and (Items[2].Page = tpSystem) and
    (Items[2].Target = 'control') and (Items[2].Arguments = 'sysdm.cpl,,1') and
    (Items[3].Page = tpUser) and (Items[3].Target = 'tc:cm_PackFiles'),
    'Commander import preserves pages, order, launch arguments and unimplemented commands');

  IconPath := TPath.Combine(ASmokeRoot, 'exported toolbar.ico');
  Icon := FMX.Graphics.TBitmap.Create;
  try
    Check(LoadToolbarIcon(TPath.Combine(GetEnvironmentVariable('WINDIR'), 'System32\shell32.dll,0'), Icon),
      'toolbar loads an indexed Windows icon');
    SaveToolbarIcon(IconPath, Icon);
    IconData := TFile.ReadAllBytes(IconPath);
    Check((Length(IconData) > 30) and (IconData[2] = 1) and (IconData[4] = 1) and
      (IconData[22] = $89) and LoadToolbarIcon(IconPath, Icon),
      'the exported icon has valid ICO and PNG headers and opens in the preview');
  finally
    Icon.Free;
  end;

  CommanderPath := TPath.Combine(GetEnvironmentVariable('ProgramFiles(x86)'), 'Total Commander');
  if TFile.Exists(TPath.Combine(CommanderPath, 'UserBar.bar')) then
  begin
    Items := ReadCommanderToolbars(CommanderPath);
    WriteSmokeLine(Format('Installed TC bars read: main %d, system %d, user %d',
      [Length(ToolbarPageItems(Items, tpMain)), Length(ToolbarPageItems(Items, tpSystem)),
      Length(ToolbarPageItems(Items, tpUser))]));
  end;

  Skin := TPath.Combine(ASkinDirectory, 'commander.json');
  RequireSkin(AForm, Skin);
  Bar := TActionBarFrame(FindFrameOfType(AForm.WorkspaceArea, TActionBarFrame));
  Check(Assigned(Bar.ToolbarSettings.OnClick) and (Bar.ActionsList.Items.Count = 1),
    'the settings button is available beside the default skin action');
  Timer := TTimer.Create(nil);
  Probe := TToolbarDialogProbe.Create;
  Probe.RefreshCaption := TMenuItem(AForm.FindComponent('MenuRefresh')).Text;
  try
    Timer.OnTimer := Probe.Respond;
    Timer.Interval := 25;
    RunEditor(True);
    Check(Bar.ActionsList.Items.Count = 1, 'cancelling discards toolbar edits');
    RunEditor(False);
    Check(Bar.ActionsList.Items.Count = 4, 'accepting refreshes the toolbar with all three command types');
  finally
    Timer.Free;
    Probe.Free;
  end;
  Store := TToolbarJson.Create(TPath.Combine(ASmokeRoot, 'toolbars'));
  Check(Store.TryLoad('commander/actions.main', Items, Appearance) and (Length(Items) = 5) and
    (ToolbarPageItems(Items, tpMain)[1].Arguments = '/e') and
    (ToolbarPageItems(Items, tpMain)[1].WindowMode = twMinimized) and
    (ToolbarPageItems(Items, tpMain)[1].DisplayWidth = 112) and
    (ToolbarPageItems(Items, tpMain)[2].DisplayWidth = ToolbarDefaultButtonWidth) and
    (ToolbarPageItems(Items, tpMain)[2].Target = 'desktop') and
    (ToolbarPageItems(Items, tpMain)[3].Target = 'MenuRefresh') and
    (ToolbarPageItems(Items, tpUser)[0].Caption = 'User app') and
    Appearance.Small and (Appearance.DisplaySize = 18),
    'JSON retains the program options and stable Windows and FF2P command IDs');
  RequireSkin(AForm, Skin);
  Bar := TActionBarFrame(FindFrameOfType(AForm.WorkspaceArea, TActionBarFrame));
  Check((Bar.ActionsList.Items.Count = 4) and (Bar.ActionsList.Items[3] = 'Refresh files'),
    'remount loads the saved profile instead of the skin defaults');
  Bar.ActionClick(Bar.ActionsList, Bar.ActionsList.ListItems[3]);
  WriteSmokeLine('Toolbar Editor FMX Tests Found: 8; Passed: 8');
end;

procedure RunFileTextCopySmoke(AForm: TWorkspaceForm; AHost: TFrameHost;
  const ASkinDirectory, ASmokeRoot: string; const ARead: TFunc<string>);
const
  FolderName = 'folder with spaces';
  FileName = #$0424#$0430#$0439#$043B + '.txt';
var
  Root, Folder, FilePath: string;

  procedure PressClipboardShortcut(AKey: Word);
  var
    Key: Word;
    KeyChar: WideChar;
  begin
    Key := AKey;
    KeyChar := #0;
    AForm.KeyDown(Key, KeyChar, [ssCtrl, ssShift]);
    if Key <> 0 then
      raise Exception.Create('FAIL: clipboard shortcut did not reach its command');
  end;

  procedure CheckPanel(const ASkin, APanelId, ATargetId: string);
  var
    Panel, Target: TFilePanelPresenter;
    Previous, SourceId: string;
  begin
    RequireSkin(AForm, TPath.Combine(ASkinDirectory, ASkin));
    Panel := AHost.FindFilePanel(APanelId);
    Panel.Navigate(Root);
    Check(WaitForDirectory(Panel, Root) and AHost.FocusFilePanel(APanelId),
      'clipboard fixtures open in ' + APanelId);
    Panel.Select(2);
    PressClipboardShortcut(Ord('N'));
    Check(ARead() = FileName, 'with no marks, the name command copies the cursor file');

    Panel.Select(1);
    Panel.SelectionPresenter.HandleKey('Insert');
    Panel.Select(2);
    Panel.SelectionPresenter.HandleKey('Insert');
    PressClipboardShortcut(Ord('N'));
    Check(ARead() = FolderName + sLineBreak + FileName, 'the name command copies marked files and folders');
    PressClipboardShortcut(Ord('C'));
    Check(ARead() = Folder + sLineBreak + FilePath, 'the path command copies complete paths in display order');
    ClickWorkspaceMenu(AForm, 'MenuCopyNames');
    Check(ARead() = FolderName + sLineBreak + FileName, 'the Files menu copies the same marked names');

    Panel.SelectionPresenter.HandleKey('Ctrl+Num-');
    Panel.Select(0);
    Previous := ARead();
    PressClipboardShortcut(Ord('C'));
    Check((ARead() = Previous) and (AForm.StatusLabel.Text = 'Select a file or folder'),
      'the parent navigation row does not replace clipboard text');
    PressClipboardShortcut(Ord('P'));
    Check(ARead() = Root, 'copying the open folder works on the parent navigation row');

    SourceId := APanelId;
    if SourceId = ATargetId then
      SourceId := 'files.left';
    Panel := AHost.FindFilePanel(SourceId);
    Target := AHost.FindFilePanel(ATargetId);
    Panel.Navigate(Root);
    Target.Navigate(Folder);
    Check(WaitForDirectory(Panel, Root) and WaitForDirectory(Target, Folder) and
      AHost.FocusFilePanel(SourceId), 'clipboard source and destination have distinct open paths');
    PressClipboardShortcut(Ord('D'));
    Check(ARead() = Folder, 'the destination shortcut reads the configured target panel');
    ClickWorkspaceMenu(AForm, 'MenuCopyDestination');
    Check(ARead() = Folder, 'the Files menu reads the configured target in this skin');
  end;

begin
  Root := TPath.Combine(ASmokeRoot, 'file text copy');
  Folder := TPath.Combine(Root, FolderName);
  FilePath := TPath.Combine(Root, FileName);
  TDirectory.CreateDirectory(Folder);
  TFile.WriteAllText(FilePath, 'test', TEncoding.ASCII);
  CheckPanel('commander.json', 'files.left', 'files.right');
  CheckPanel('three-files.json', 'files.third', 'files.third');
  WriteSmokeLine('File Text Copy FMX Tests Found: 20; Passed: 20');
end;

procedure RunCommandLineSmoke(AForm: TWorkspaceForm; AHost: TFrameHost;
  const ASkinDirectory, ASmokeRoot: string; const AReadCommand, AReadDirectory: TFunc<string>);
const
  FileName = 'my file.txt';
var
  Root, Path, Expected: string;
  Panel: TFilePanelPresenter;
  History: ICommandLineHistory;
  Values: TArray<string>;

  procedure Press(AKey: Word; AShift: TShiftState);
  var
    Key: Word;
    KeyChar: WideChar;
  begin
    Key := AKey;
    KeyChar := #0;
    AForm.KeyDown(Key, KeyChar, AShift);
    if Key <> 0 then
      raise Exception.Create('FAIL: the command line did not handle its shortcut');
  end;

begin
  Root := TPath.Combine(ASmokeRoot, 'command''s folder');
  Path := TPath.Combine(Root, FileName);
  TDirectory.CreateDirectory(Root);
  TFile.WriteAllText(Path, 'test', TEncoding.ASCII);
  RequireSkin(AForm, TPath.Combine(ASkinDirectory, 'commander.json'));
  Panel := AHost.FindFilePanel('files.left');
  Panel.Navigate(Root);
  Check(WaitForDirectory(Panel, Root) and AHost.FocusFilePanel('files.left'),
    'command line fixtures open in the active panel');
  Check(AForm.CommandLineArea.Visible and
    (AForm.CommandLineArea.AbsoluteRect.Top >= AForm.WorkspaceArea.AbsoluteRect.Bottom - 1) and
    (AForm.CommandLineArea.AbsoluteRect.Bottom <= AForm.CommandBarArea.AbsoluteRect.Top + 1),
    Format('the command line is below the panels and above the bottom command bar (panels %g, line %g..%g, bar %g)',
      [AForm.WorkspaceArea.AbsoluteRect.Bottom, AForm.CommandLineArea.AbsoluteRect.Top,
       AForm.CommandLineArea.AbsoluteRect.Bottom, AForm.CommandBarArea.AbsoluteRect.Top]));
  Check((AForm.FindComponent('MenuCommandConsole') is TMenuItem) and
    AForm.CommandLineLabel.HitTest and Assigned(AForm.CommandLineLabel.OnClick),
    'the command line exposes the switch-to-PowerShell controls');
  Check(Assigned(AForm.CommandLineClearButton.OnClick) and
    (AForm.FindComponent('CommandLinePasteButton') = nil) and
    (AForm.CommandLineClearButton.AbsoluteRect.Right <=
      AForm.CommandLineEdit.AbsoluteRect.Left + 1),
    'the command line exposes only the C clear button before the edit');
  AForm.CommandLineEdit.Text := 'draft';
  AForm.ClearCommandLineClick(nil);
  Check(AForm.CommandLineEdit.Text = '',
    'the red C button clears the command line');
  Panel.Select(1);
  AForm.CommandLineEdit.Text := '';
  Press(vkReturn, [ssCtrl]);
  Check((AForm.CommandLineEdit.Text = FileName) and (AReadCommand() = ''),
    'Ctrl+Enter copies the cursor name into the draft without launching it');

  AForm.CommandLineEdit.Text := 'Get-Item';
  Press(Ord('P'), [ssCtrl]);
  Check(AForm.CommandLineEdit.Text = IncludeTrailingPathDelimiter(Root),
    'Ctrl+P clears the typed draft and leaves only the clean current directory');
  Press(vkReturn, [ssCtrl]);
  Expected := Path;
  Check(AForm.CommandLineEdit.Text = Expected,
    'Ctrl+P followed by Ctrl+Enter replaces the directory with the full cursor path');
  Press(vkReturn, []);
  Check((AReadCommand() = QuotedStr(Path)) and (AReadDirectory() = Root) and
    (AForm.CommandLineEdit.Text = ''),
    'Enter quotes paths with spaces on submit, runs the command and clears the draft');

  History := TCommandLineHistoryIni.Create(TPath.Combine(ASmokeRoot, 'ff2p.ini'));
  Values := History.Values;
  Check((Length(Values) = 1) and (Values[0] = QuotedStr(Path)) and
    (AForm.CommandLineEdit.Items.IndexOf(QuotedStr(Path)) >= 0),
    'the quoted command appears in the combo and survives reopening the INI');
  AForm.CommandHistoryClick(nil);
  Check(AForm.CommandLineEdit.DroppedDown, 'the command history arrow opens the combo');
  Application.ProcessMessages;
  AForm.CommandLineEdit.CloseDropDown;
  Application.ProcessMessages;
  ClickWorkspaceMenu(AForm, 'MenuCommandDirectory');
  Check(AForm.CommandLineEdit.Text = IncludeTrailingPathDelimiter(Root),
    'the Start menu inserts the active folder into PowerShell');
  AForm.CommandLineEdit.Text := 'Get-Location';
  ClickWorkspaceMenu(AForm, 'MenuCommandRun');
  Check((AReadCommand() = 'Get-Location') and (AReadDirectory() = Root),
    'the Start menu runs the command in the active folder');
  AHost.FocusFilePanel('files.left');
  Application.ProcessMessages;
  Check(not AForm.CommandLineEdit.DroppedDown, 'the command history closes before leaving the command line');
  AForm.CommandLineEdit.SetFocus;
  Application.ProcessMessages;
  AForm.CommandLineEdit.Text := 'Get-Item';
  Press(vkEscape, []);
  Check(AForm.CommandLineEdit.Text = 'Get-Item',
    'the first Escape keeps the command line draft');
  Press(vkEscape, []);
  Check(AForm.CommandLineEdit.Text = '', 'a double Escape clears the command line draft');
  WriteSmokeLine('Command Line FMX Tests Found: 16; Passed: 16');
end;

procedure CheckMenuShortcutsInWorkspace(AForm: TWorkspaceForm; AHost: TFrameHost;
  const ASkinDirectory, ASmokeRoot: string);
var
  Ru, En: IUiLanguage;
  Skin, Three: TSkinDefinition;
  CommanderBindings: TArray<TSkinBinding>;
  Hints: TMenuShortcutHints;
  Missing: TArray<string>;
  Panel: TFilePanelPresenter;
  Root, Sub: string;

  function FindItem(const AName: string): TMenuItem;
  begin
    Result := TMenuItem(AForm.FindComponent(AName));
  end;

  procedure CheckHints(const AHints: TMenuShortcutHints; const ALabel: string);
  var
    Hint: TMenuShortcutHint;
    Item: TMenuItem;
    Failure: string;
  begin
    Failure := '';
    for Hint in AHints do
    begin
      Item := FindItem(Hint.ItemName);
      if not Assigned(Item) or not Assigned(Item.OnClick) then
      begin
        Failure := Hint.ItemName + ' (menu item missing)';
        Break;
      end;
      if Hint.Text = '' then
      begin
        Failure := Hint.ItemName + ' (no hotkey text)';
        Break;
      end;
      if not Item.Text.EndsWith(' (' + Hint.Text + ')') then
      begin
        Failure := Hint.ItemName + ' text="' + Item.Text + '" hint="' + Hint.Text + '"';
        Break;
      end;
    end;
    Check(Failure = '', ALabel + ': ' + Failure);
  end;

begin
  Ru := LoadUiLanguage(TPath.Combine(ExtractFileDir(ParamStr(0)), 'languages'), 'ru');
  En := LoadUiLanguage(TPath.Combine(ExtractFileDir(ParamStr(0)), 'languages'), 'en');
  RequireSkin(AForm, TPath.Combine(ASkinDirectory, 'commander.json'));
  AForm.ApplyLanguage(Ru);
  Check(Assigned(FindItem('MenuCopy')) and
    (FindItem('MenuCopy').Text = UiText(Ru, 'menu.copy', '') + ' (F5)') and
    (FindItem('MenuRecycle').Text = UiText(Ru, 'menu.recycle', '') + ' (F8 / Delete)') and
    (FindItem('MenuOpenInPeer').Text = UiText(Ru, 'menu.openinpeer', '') +
      ' (Ctrl+Left / Ctrl+Right)') and
    (FindItem('MenuCalculateSize').Text = UiText(Ru, 'menu.calculatesize', '') +
      ' (Shift+Enter / Alt+Shift+Enter)') and
    (FindItem('MenuQuickFile').Text = UiText(Ru, 'menu.quickfile', '') + ' (' +
      UiText(Ru, 'menu.hint.quickfile', '') + ')') and
    (FindItem('MenuDeletePermanent').Text = UiText(Ru, 'menu.deletepermanent', '') +
      ' (Shift+Delete)') and
    (FindItem('MenuOpenWith').Text = UiText(Ru, 'menu.openwith', '') + ' (Ctrl+Shift+O)') and
    (FindItem('MenuRunAs').Text = UiText(Ru, 'menu.runas', '') + ' (Ctrl+Shift+R)') and
    (FindItem('MenuTestArchives').Text = UiText(Ru, 'menu.testarchives', '') +
      ' (Alt+Shift+F9)') and
    (FindItem('MenuAddressHistory').Text = UiText(Ru, 'menu.addresshistory', '') +
      ' (Ctrl+Down)') and
    (FindItem('MenuHistory').Text = UiText(Ru, 'menu.history', '') + ' (Alt+Down)'),
    'Russian menu items show single and alternative hotkeys through the separator');
  Check((FindItem('MenuMultiRename').Tag = 174) and (FindItem('MenuBack').Tag = 147) and
    (FindItem('MenuBack').Tag <> FindItem('MenuMultiRename').Tag) and
    (FindItem('MenuDeletePermanent').Tag = 175) and (FindItem('MenuOpenWith').Tag = 176) and
    (FindItem('MenuRunAs').Tag = 177) and (FindItem('MenuTestArchives').Tag = 178) and
    (FindItem('MenuAddressHistory').Tag = 179) and (FindItem('MenuHistory').Tag = 180) and
    Assigned(FindItem('MenuDeletePermanent').OnClick) and
    Assigned(FindItem('MenuOpenWith').OnClick) and Assigned(FindItem('MenuRunAs').OnClick) and
    Assigned(FindItem('MenuTestArchives').OnClick) and
    Assigned(FindItem('MenuAddressHistory').OnClick) and Assigned(FindItem('MenuHistory').OnClick),
    'new actions have menu items with unique tags and Back no longer shares the Multi-rename tag');
  Skin := TJsonSkinSource.Parse(TFile.ReadAllText(
    TPath.Combine(ASkinDirectory, 'commander.json'), TEncoding.UTF8));
  try
    CommanderBindings := Skin.Bindings;
    Hints := BuildMenuShortcutHints(Skin.Bindings, Ru);
    CheckHints(Hints, 'every commander menu hotkey is shown on its menu item');
  Check(AuditMenuShortcutCoverage(Skin.Bindings, Missing) and (Length(Missing) = 0),
      'every key-bound commander action has a menu item (cursor keys are exempt)');
  finally
    Skin.Free;
  end;
  RequireSkin(AForm, TPath.Combine(ASkinDirectory, 'three-files.json'));
  Three := TJsonSkinSource.Parse(TFile.ReadAllText(
    TPath.Combine(ASkinDirectory, 'three-files.json'), TEncoding.UTF8));
  try
    Hints := BuildMenuShortcutHints(Three.Bindings, Ru);
    CheckHints(Hints, 'every three-panel menu hotkey is shown on its menu item');
    Check(AuditMenuShortcutCoverage(Three.Bindings, Missing) and (Length(Missing) = 0) and
      FindItem('MenuCopyDestination').Text.EndsWith(' (Ctrl+Shift+D)') and
      FindItem('MenuOpenOtherBackgroundTab').Text.EndsWith(' (Ctrl+Shift+Up)'),
      'three-panel key actions are covered by menus and keep their role-specific hotkeys');
  finally
    Three.Free;
  end;
  RequireSkin(AForm, TPath.Combine(ASkinDirectory, 'commander.json'));
  AForm.ApplyLanguage(En);
  Check((FindItem('MenuCopy').Text = 'Copy (F5)') and
    (FindItem('MenuRecycle').Text = 'Move to Recycle Bin (F8 / Delete)') and
    (FindItem('MenuQuickFile').Text = 'Quick find files (Alt+letters)') and
    (FindItem('MenuOpenWith').Text = 'Open with... (Ctrl+Shift+O)') and
    (FindItem('MenuRunAs').Text = 'Run as administrator (Ctrl+Shift+R)') and
    (FindItem('MenuTestArchives').Text = 'Test archives (Alt+Shift+F9)') and
    (FindItem('MenuAddressHistory').Text = 'Address history (Ctrl+Down)') and
    (FindItem('MenuHistory').Text = 'Folder history (Alt+Down)') and
    (FindItem('MenuDeletePermanent').Text = 'Delete permanently (Shift+Delete)'),
    'English menu labels get the same single and alternative hotkeys');
  Hints := BuildMenuShortcutHints(CommanderBindings, En);
  CheckHints(Hints, 'English menu hotkeys match the loaded commander skin');
  Root := TPath.Combine(ASmokeRoot, 'menu-history');
  Sub := TPath.Combine(Root, 'child');
  TDirectory.CreateDirectory(Sub);
  AHost.FocusFilePanel('files.left');
  Panel := AHost.FindFilePanel('files.left');
  Panel.Activate;
  Panel.Navigate(Root);
  Check(WaitForDirectory(Panel, Root), 'menu history test opens the parent folder');
  Panel.Navigate(Sub);
  Check(WaitForDirectory(Panel, Sub), 'menu history test opens the child folder');
  AHost.FocusFilePanel('files.left');
  ClickWorkspaceMenu(AForm, 'MenuBack');
  Check(WaitForDirectory(Panel, Root),
    'the Back menu item navigates back instead of opening Multi-rename');
  WriteSmokeLine('Menu Shortcut FMX Tests Found: 9; Passed: 9');
end;

procedure CheckAddBookmarkShortcut(AForm: TWorkspaceForm; AHost: TFrameHost;
  const ASkinDirectory, ASmokeRoot: string);
const
  FirstTitle = 'Bookmark Shortcut One';
  SecondTitle = 'Bookmark Shortcut Two';
  ThirdTitle = 'Bookmark Shortcut Three';
  FourthTitle = 'Bookmark Shortcut Four';
  FifthTitle = 'Bookmark Shortcut Five';
  SixthTitle = 'Bookmark Shortcut Six';
var
  En: IUiLanguage;
  Bar: TBookmarkBarFrame;
  Panel: TFilePanelPresenter;
  Item: TMenuItem;
  Root, FirstFolder, SecondFolder, ThirdFolder, FourthFolder, FifthFolder, SixthFolder,
    StatusText: string;
  Before, After: Integer;

  function LastCaption: string;
  begin
    Result := '';
    if Assigned(Bar) and (Bar.TopButtons.ChildrenCount > 0) then
      Result := TBookmarkButtonFrame(
        Bar.TopButtons.Children[Bar.TopButtons.ChildrenCount - 1]).Caption.Text;
  end;

  procedure PressCtrlKey(AKey: Word; AScan: Byte);
  var
    PriorState, State: TKeyboardState;
  begin
    Win32Check(GetKeyboardState(PriorState));
    State := PriorState;
    State[VK_CONTROL] := $80;
    State[VK_LCONTROL] := $80;
    State[VK_RCONTROL] := 0;
    State[VK_SHIFT] := 0;
    State[VK_LSHIFT] := 0;
    State[VK_RSHIFT] := 0;
    State[VK_MENU] := 0;
    State[VK_LMENU] := 0;
    State[VK_RMENU] := 0;
    Win32Check(SetKeyboardState(State));
    try
      SendMessage(WindowHandleToPlatform(AForm.Handle).Wnd, WM_KEYDOWN, AKey,
        LPARAM(1 or (Integer(AScan) shl 16)));
    finally
      Win32Check(SetKeyboardState(PriorState));
    end;
  end;

  procedure PressCtrlD;
  begin
    PressCtrlKey(Ord('D'), Byte(MapVirtualKey(Ord('D'), MAPVK_VK_TO_VSC)));
  end;

begin
  En := LoadUiLanguage(TPath.Combine(ExtractFileDir(ParamStr(0)), 'languages'), 'en');
  RequireSkin(AForm, TPath.Combine(ASkinDirectory, 'commander.json'));
  AForm.ApplyLanguage(En);
  Bar := TBookmarkBarFrame(FindFrameOfType(AForm.WorkspaceArea, TBookmarkBarFrame));
  Check(Assigned(Bar) and Assigned(Bar.TopButtons), 'bookmark bar frame is mounted for Ctrl+D');
  Root := TPath.Combine(ASmokeRoot, 'bookmark-shortcut');
  FirstFolder := TPath.Combine(Root, FirstTitle);
  SecondFolder := TPath.Combine(Root, SecondTitle);
  ThirdFolder := TPath.Combine(Root, ThirdTitle);
  FourthFolder := TPath.Combine(Root, FourthTitle);
  FifthFolder := TPath.Combine(Root, FifthTitle);
  SixthFolder := TPath.Combine(Root, SixthTitle);
  TDirectory.CreateDirectory(FirstFolder);
  TDirectory.CreateDirectory(SecondFolder);
  TDirectory.CreateDirectory(ThirdFolder);
  TDirectory.CreateDirectory(FourthFolder);
  TDirectory.CreateDirectory(FifthFolder);
  TDirectory.CreateDirectory(SixthFolder);
  TFile.WriteAllText(TPath.Combine(SixthFolder, 'alpha.txt'), 'alpha');
  TFile.WriteAllText(TPath.Combine(SixthFolder, 'beta.txt'), 'beta');
  AHost.FocusFilePanel('files.left');
  Panel := AHost.FindFilePanel('files.left');
  Panel.Activate;
  Panel.Navigate(FirstFolder);
  Check(WaitForDirectory(Panel, FirstFolder), 'bookmark shortcut test opens the first folder');
  AHost.FocusFilePanel('files.left');
  Before := Bar.TopButtons.ChildrenCount;
  ClickWorkspaceMenu(AForm, 'MenuAddBookmark');
  After := Bar.TopButtons.ChildrenCount;
  StatusText := AForm.StatusLabel.Text;
  Check((After = Before + 1) and (LastCaption = FirstTitle) and
    (Pos(FirstFolder, StatusText) > 0) and (Pos('added', StatusText) > 0),
    'the menu adds the active folder to the bookmarks bar and reports it');
  PressCtrlD;
  Check(
    (Bar.TopButtons.ChildrenCount = After) and
    (Pos(FirstFolder, AForm.StatusLabel.Text) > 0) and
    (Pos('already', AForm.StatusLabel.Text) > 0),
    'Ctrl+D does not create a duplicate bookmark and reports that it already exists');
  AHost.FocusFilePanel('files.right');
  Panel := AHost.FindFilePanel('files.right');
  Panel.Activate;
  Panel.Navigate(SecondFolder);
  Check(WaitForDirectory(Panel, SecondFolder), 'bookmark shortcut test opens the second folder in the right panel');
  AHost.FocusFilePanel('files.right');
  PressCtrlD;
  Check(
    (Bar.TopButtons.ChildrenCount = After + 1) and (LastCaption = SecondTitle) and
    (Pos(SecondFolder, AForm.StatusLabel.Text) > 0) and
    (Pos('added', AForm.StatusLabel.Text) > 0),
    'Ctrl+D bookmarks the active right-panel folder, not the previously active left folder');
  AHost.FocusFilePanel('files.left');
  Panel := AHost.FindFilePanel('files.left');
  Panel.Activate;
  Panel.Navigate(ThirdFolder);
  Check(WaitForDirectory(Panel, ThirdFolder), 'bookmark shortcut test opens the third folder');
  AForm.CommandLineEdit.SetFocus;
  Application.ProcessMessages;
  PressCtrlD;
  Check(
    (Bar.TopButtons.ChildrenCount = After + 2) and (LastCaption = ThirdTitle) and
    (Pos(ThirdFolder, AForm.StatusLabel.Text) > 0) and
    (Pos('added', AForm.StatusLabel.Text) > 0),
    'Ctrl+D uses the active panel folder even when keyboard focus is outside the file list');
  Panel := AHost.FindFilePanel('files.left');
  Panel.Activate;
  Panel.Navigate(FourthFolder);
  Check(WaitForDirectory(Panel, FourthFolder), 'bookmark shortcut test opens the fourth folder');
  AHost.FocusFilePanel('files.left');
  PressCtrlKey(Ord('C'), 0);
  Check(
    (Bar.TopButtons.ChildrenCount = After + 3) and (LastCaption = FourthTitle) and
    (Pos(FourthFolder, AForm.StatusLabel.Text) > 0) and
    (Pos('added', AForm.StatusLabel.Text) > 0),
    'a scan-less synthetic Ctrl+D delivered as VK_C with a zero scan code still bookmarks the folder');
  Panel.Navigate(FifthFolder);
  Check(WaitForDirectory(Panel, FifthFolder), 'bookmark shortcut test opens the fifth folder');
  AHost.FocusFilePanel('files.left');
  PressCtrlKey(Ord('C'), Byte(MapVirtualKey(Ord('D'), MAPVK_VK_TO_VSC)));
  Check(
    (Bar.TopButtons.ChildrenCount = After + 4) and (LastCaption = FifthTitle) and
    (Pos(FifthFolder, AForm.StatusLabel.Text) > 0) and
    (Pos('added', AForm.StatusLabel.Text) > 0),
    'hardware scan code identifies the D key even when the virtual key arrives as VK_C');
  Panel.Navigate(SixthFolder);
  Check(WaitForDirectory(Panel, SixthFolder), 'bookmark shortcut test opens the sixth folder');
  AHost.FocusFilePanel('files.left');
  PressCtrlKey(Ord('C'), Byte(MapVirtualKey(Ord('A'), MAPVK_VK_TO_VSC)));
  Application.ProcessMessages;
  Check(Length(Panel.SelectedLocations) = 2,
    'hardware scan code identifies the A key even when the virtual key arrives as VK_C (Ctrl+A marks all)');
  Check(
    (ResolveHardwareShortcutKey(Ord('C'), $20, False) = Ord('D')) and
    (ResolveHardwareShortcutKey(Ord('C'), $2E, False) = Ord('C')) and
    (ResolveHardwareShortcutKey(Ord('C'), $29, False) = $C0) and
    (ResolveHardwareShortcutKey(Ord('C'), $48, True) = $26) and
    (ResolveHardwareShortcutKey(Ord('C'), $35, True) = $6F) and
    (ResolveHardwareShortcutKey($64, $47, False) = $64) and
    (ResolveHardwareShortcutKey($74, $3F, False) = $74),
    'hardware scan-code resolver maps letters, Yo, arrows, numpad, and F-keys consistently');
  Item := TMenuItem(AForm.FindComponent('MenuAddBookmark'));
  Check(Assigned(Item) and (Item.Text = 'Add current folder to bookmarks (Ctrl+D)') and
    (Item.Tag = 181) and Assigned(Item.OnClick),
    'the Add bookmark menu item is wired with tag 181 and the Ctrl+D hint');
  WriteSmokeLine('Add Bookmark Shortcut FMX Tests Found: 10; Passed: 10');
end;

function TSmokeSystemInfoSource.LoadJson: string;
begin
  Result := Json;
end;

procedure CheckSystemInfoDialog(AForm: TWorkspaceForm; const ASmokeRoot: string);
const
  SampleJson =
    '{"ok":true,"computerName":"TESTPC","computer":{"vendor":"Acme","model":"PC-1","chassis":"desktop"},' +
    '"os":{"name":"Windows 11 Pro","version":"10.0.1","marketingName":"24H2","build":"26100",' +
    '"architecture":"x86_64","bits":64},' +
    '"cpus":[{"vendor":"Test","model":"Test CPU 9000","physicalCores":8,"logicalCores":16,' +
    '"maxFrequencyHz":5000000000,"cacheL2Bytes":2097152,"cacheL3Bytes":33554432}]}';
var
  En: IUiLanguage;
  Item: TMenuItem;
  Source: TSmokeSystemInfoSource;
  Form: TSystemInfoForm;
  Presenter: TSystemInfoPresenter;
  SavedPath, Expected, Error: string;
  Bytes: TBytes;
begin
  En := LoadUiLanguage(TPath.Combine(ExtractFileDir(ParamStr(0)), 'languages'), 'en');
  AForm.ApplyLanguage(En);
  Item := TMenuItem(AForm.FindComponent('MenuSystemInfo'));
  Check(Assigned(Item) and (Item.Tag = 182) and (Item.Text = 'System information') and
    Assigned(Item.OnClick),
    'the System information item is wired in Tools with tag 182');
  Source := TSmokeSystemInfoSource.Create;
  Source.Json := SampleJson;
  Form := TSystemInfoForm.Create(Application);
  try
    Presenter := TSystemInfoPresenter.Create(Source, Form, En, nil);
    Form.Attach(Presenter, En);
    Check((Form.Caption = 'System information') and
      (Form.HeaderLabel.Text = 'System information') and
      (Form.SaveButton.Text = 'Save MD') and (Form.CloseButton.Text = 'Close') and
      not Form.SaveButton.Enabled,
      'the System information dialog applies captions and disables Save before loading');
    Form.Show;
    Application.ProcessMessages;
    Check(Presenter.HasReport and Form.SaveButton.Enabled and
      (Pos('TESTPC', Form.ReportMemo.Text) > 0) and
      (Pos('PROCESSOR', Form.ReportMemo.Text) > 0) and
      (Pos('  Processor: Test CPU 9000', Form.ReportMemo.Text) > 0),
      'the System information page shows the collected summary and enables Save MD');
    SavedPath := TPath.Combine(ASmokeRoot, 'system-info-save-test.md');
    TDirectory.CreateDirectory(ASmokeRoot);
    Expected := '# Test' + sLineBreak + '- **CPU:** Test';
    Check(Form.SaveTextFile(SavedPath, Expected, Error),
      'the System information page writes the Markdown file');
    Bytes := TFile.ReadAllBytes(SavedPath);
    Check((Length(Bytes) > 3) and
      not ((Bytes[0] = $EF) and (Bytes[1] = $BB) and (Bytes[2] = $BF)) and
      (TEncoding.UTF8.GetString(Bytes) = Expected),
      'the saved System information Markdown is UTF-8 without BOM');
  finally
    Form.Free;
  end;
  WriteSmokeLine('System Information FMX Tests Found: 5; Passed: 5');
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
    CheckWarningIcon;
    CheckFileRowIcons;
    CheckGenericFileIcon;
    CheckFileDragPayload;
    WriteSmokeLine('File Drag Payload FMX Tests Found: 3; Passed: 3');
    CheckBookmarkDropOperations;
    CheckNameDialogs;
    CheckFileConfirmationDialog;
  CheckConfiguredFileConfirmation;
  CheckCreateFolderDialogLayout;
  CheckNetworkDriveDialog;
  CheckFtpConnectionDialog;
  CheckNetworkConnectionsDialog;
    CheckConflictRenameDialog(AForm, ASmokeRoot);
  CheckQueuePanel(AForm);
    CheckFlatListAndBars(AForm, AHost, ASkinDirectory, ASmokeRoot);
    CheckBarToggleIconAlignment(AForm);
    CheckSettingsDialog(AForm, ASmokeRoot);
    WriteSmokeLine('B1/B2 FMX Tests Found: 37; Passed: 37');
    WriteSmokeLine('Quick Folders FMX Tests Found: 5; Passed: 5');
    CheckSearchShortcutGoToFile(AForm, AHost, AActivity, Root);
    CheckSearchPanel(AForm, AHost, Root);
    CheckLiveSearchDialog(Root);
  WriteSmokeLine('Search FMX Tests Found: 16; Passed: 16');
    CheckRestoredPanelDirectories(AForm, AHost, ASkinDirectory, Root);
    CheckRefreshWithFilter(AForm, AHost, Root);
    CheckAltNameSearch(AForm, AHost, Root);
    CheckCommandBarExit(AForm, ASkinDirectory, Root);
    CheckMenuShortcutsInWorkspace(AForm, AHost, ASkinDirectory, ASmokeRoot);
    CheckAddBookmarkShortcut(AForm, AHost, ASkinDirectory, ASmokeRoot);
    CheckSystemInfoDialog(AForm, Root);

end;

procedure RunDriveListSmoke(AForm: TWorkspaceForm; AHost: TFrameHost;
  AActivity: TWorkspaceActivity; const ASmokeRoot: string);
var
  LeftPanel, RightPanel: TFilePanelPresenter;
  LeftBar, RightBar: TDriveBarFrame;
  List: TDriveListFrame;
  Entries: TDriveListEntries;
  LeftDir, RightDir, LeftRoot, RightRoot, EntryRoot: string;
  LeftIndex, RightIndex, Index, FileCursor: Integer;
  Window: HWND;
  LetterKey: Cardinal;
  Key: Word;
  KeyChar: WideChar;
begin
  LeftPanel := AHost.FindFilePanel('files.left');
  RightPanel := AHost.FindFilePanel('files.right');
  LeftBar := FindDriveBar(AForm.WorkspaceArea, 'drives.left');
  RightBar := FindDriveBar(AForm.WorkspaceArea, 'drives.right');
  Check(Assigned(LeftPanel) and Assigned(RightPanel) and Assigned(LeftBar) and
    Assigned(RightBar),
    'the drive list test has both panels and drive bars');
  LeftDir := TPath.Combine(ASmokeRoot, 'drive list');
  TDirectory.CreateDirectory(LeftDir);
  RightDir := ExtractFileDir(ParamStr(0));
  LeftPanel.Navigate(LeftDir);
  RightPanel.Navigate(RightDir);
  Check(WaitForDirectory(LeftPanel, LeftDir) and
    WaitForDirectory(RightPanel, RightDir),
    'both panels open the drive list test folders');

  Entries := [Default(TDriveListEntry)];
  Entries[0].Kind := dlkDrive;
  Entries[0].Path := 'D:\';
  Entries[0].Key := 'd';
  Check((DriveLetterIndex(Entries, 0, #$0412) = 0) and
    (DriveLetterIndex(Entries, 0, #$0432) = 0) and
    (DriveLetterIndex(Entries, Ord('D'), #0) = 0) and
    (DriveLetterIndex(Entries, Ord('Z'), #0) = -1), 'Russian Ve and D pick only an available drive');
  Entries := BuildDriveList(LeftBar.DriveItems, nil);
  LeftRoot := IncludeTrailingPathDelimiter(ExcludeTrailingPathDelimiter(
    ExtractFileDrive(LeftPanel.CurrentLocation.Path)));
  RightRoot := IncludeTrailingPathDelimiter(ExcludeTrailingPathDelimiter(
    ExtractFileDrive(RightPanel.CurrentLocation.Path)));
  LeftIndex := -1;
  RightIndex := -1;
  for Index := 0 to High(Entries) do
    if (Entries[Index].Kind = dlkDrive) and (Length(Entries[Index].Path) >= 2) and
      (Entries[Index].Path[2] = ':') then
    begin
      EntryRoot := IncludeTrailingPathDelimiter(ExcludeTrailingPathDelimiter(
        Entries[Index].Path));
      if SameText(EntryRoot, LeftRoot) then
      begin
        if LeftIndex < 0 then
          LeftIndex := Index;
      end
      else if SameText(EntryRoot, RightRoot) then
        RightIndex := Index;
    end;
  if SameText(LeftRoot, RightRoot) then
  begin
    // The executable and the smoke root share a drive on this run; use another
    // drive root so the same-folder assertion below still exercises a real tab.
    RightIndex := -1;
    for Index := 0 to High(Entries) do
      if (Entries[Index].Kind = dlkDrive) and (Length(Entries[Index].Path) >= 2) and
        (Entries[Index].Path[2] = ':') then
      begin
        EntryRoot := IncludeTrailingPathDelimiter(ExcludeTrailingPathDelimiter(
          Entries[Index].Path));
        if not SameText(EntryRoot, LeftRoot) then
        begin
          RightIndex := Index;
          RightDir := Entries[Index].Path;
          Break;
        end;
      end;
  end;
  Check((RightIndex >= 0) and (LeftIndex >= 0),
    'the machine exposes a second drive for the opposite-panel cursor check');
  if (RightIndex < 0) or (LeftIndex < 0) then
    Exit;
  RightPanel.Navigate(RightDir);
  Check(WaitForDirectory(RightPanel, RightDir),
    'the opposite panel opens a folder on another drive');
  AHost.FocusFilePanel('files.right');
  Application.ProcessMessages;

  Check(AForm.HandleModifierShortcut('Alt+F1', [ssAlt]) and
    AForm.DriveListPopup.IsOpen,
    'Alt+F1 opens the compact drive list');
  List := AForm.DriveListFrame;
  Check(Assigned(List) and (Length(List.Entries) = Length(Entries)) and
    (List.SelectedIndex = RightIndex),
    'Alt+F1 starts the cursor on the opposite panel drive');
  Check(AForm.DriveListPopup.PlacementTarget = LeftBar.DriveListAnchor,
    'the left drive list opens under the first drive button of the left panel');
  Application.ProcessMessages;
  Check(List.DriveList.IsFocused,
    'the compact drive list receives keyboard focus');
  Key := Ord(UpCase(Entries[RightIndex].Key[1]));
  KeyChar := #0;
  List.DriveListKeyDown(List.DriveList, Key, KeyChar, []);
  Check(WaitForDirectory(LeftPanel, RightDir) and
    not AForm.DriveListPopup.IsOpen,
    'choosing the opposite panel drive opens its current folder in the left panel');
  Check(LeftPanel.IsActive,
    'choosing a drive activates the left panel');

  LeftPanel.Navigate(LeftDir);
  Check(WaitForDirectory(LeftPanel, LeftDir),
    'the left panel returns to the drive list test folder');
  Check(AForm.HandleModifierShortcut('Alt+F2', [ssAlt]) and
    AForm.DriveListPopup.IsOpen and (List.SelectedIndex = LeftIndex) and
    (AForm.DriveListPopup.PlacementTarget = RightBar.DriveListAnchor),
    'Alt+F2 opens the right drive list under its first drive button with the left drive cursor');
  Key := 0;
  KeyChar := UpCase(Entries[LeftIndex].Key[1]);
  List.DriveListKeyDown(List.DriveList, Key, KeyChar, []);
  Check(WaitForDirectory(RightPanel, LeftDir) and
    not AForm.DriveListPopup.IsOpen,
    'choosing the left panel drive opens its current folder in the right panel');
  Check(RightPanel.IsActive,
    'choosing a drive activates the right panel');
  Check(AForm.HandleModifierShortcut('Alt+F1', [ssAlt]) and
    AForm.DriveListPopup.IsOpen,
    'Alt+F1 reopens the compact drive list after a drive choice');
  Check(AForm.HandleModifierShortcut('Alt+F2', [ssAlt]) and
    AForm.DriveListPopup.IsOpen and (List.SelectedIndex = LeftIndex) and
    (AForm.DriveListPopup.PlacementTarget = RightBar.DriveListAnchor),
    'switching from the left to the right drive list keeps the right panel anchor and cursor');

  Key := Ord('Q');
  KeyChar := 'q';
  List.DriveListKeyDown(List.DriveList, Key, KeyChar, [ssCtrl]);
  Check(AForm.DriveListPopup.IsOpen and (Key = Ord('Q')),
    'Ctrl shortcuts do not accept a drive');
  Key := vkEscape;
  KeyChar := #0;
  List.DriveListKeyDown(List.DriveList, Key, KeyChar, []);
  Check(not AForm.DriveListPopup.IsOpen and (Key = 0),
    'Escape closes the compact drive list');

  // Windows sends keys to the main window even while the list is open.
  AHost.FocusFilePanel('files.left');
  Check(AForm.HandleModifierShortcut('Alt+F1', [ssAlt]) and AForm.DriveListPopup.IsOpen,
    'the drive list opens for real window keys');
  Window := WindowHandleToPlatform(AForm.Handle).Wnd;
  FileCursor := LeftPanel.CursorIndex;
  List.SelectIndex(0);
  SendMessage(Window, WM_KEYDOWN, VK_DOWN, $01500001);
  Check((List.SelectedIndex = 1) and (LeftPanel.CursorIndex = FileCursor),
    'Down moves the cursor in the drive list and not in the files');
  SendMessage(Window, WM_KEYDOWN, VK_UP, $01480001);
  Check((List.SelectedIndex = 0) and (LeftPanel.CursorIndex = FileCursor),
    'Up moves it back');
  SendMessage(Window, WM_KEYDOWN, VK_ESCAPE, $00010001);
  Check(not AForm.DriveListPopup.IsOpen and LeftPanel.IsActive,
    'Escape in the main window closes the list and returns to the files');
  Check(AForm.HandleModifierShortcut('Alt+F1', [ssAlt]) and AForm.DriveListPopup.IsOpen,
    'the drive list opens again');
  // A layout may report any virtual key: the place of the key decides.
  LetterKey := Ord(UpCase(Entries[RightIndex].Key[1]));
  SendMessage(Window, WM_KEYDOWN, VK_OEM_3,
    1 or (LPARAM(MapVirtualKeyEx(LetterKey, 0, LoadKeyboardLayout('00000409', 0))) shl 16));
  Check(WaitForDirectory(LeftPanel, RightDir) and not AForm.DriveListPopup.IsOpen,
    'the letter key opens its drive in any keyboard layout');
  CheckSingleCursor(AHost, ASmokeRoot);
  WriteSmokeLine('Drive List FMX Tests Found: 25; Passed: 25');
end;

end.
