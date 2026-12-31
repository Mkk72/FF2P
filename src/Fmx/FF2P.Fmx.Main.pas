unit FF2P.Fmx.Main;

interface

uses
  System.Classes,
  System.SysUtils,
  System.Types,
  System.UITypes,
  System.Generics.Collections,
  FF2P.Fmx.Shortcuts,
  FF2P.Fmx.ModifierShortcuts,
  FF2P.Fmx.Files,
  FF2P.Fmx.AppFonts,
  FF2P.Fmx.ActionBar,
  FF2P.Fmx.BookmarkBar,
  FF2P.Fmx.BookmarkTree,
  FF2P.Fmx.DriveBar,
  FF2P.Fmx.QuickFolders,
  FF2P.Fmx.DriveList,
  FMX.Types,
  FMX.Graphics,
  FMX.Controls,
  FMX.Controls.Presentation,
  FMX.Forms,
  FMX.StdCtrls,
  FMX.ComboEdit,
  FMX.Menus,
  FMX.Layouts,
  FMX.Objects,
  FF2P.Presentation.Workspace,
  FF2P.Presentation.DriveList,
  FF2P.Presentation.FilePanel,
  FF2P.Presentation.FileView,
  FF2P.Presentation.Bookmarks,
  FF2P.Presentation.Fonts,
  FF2P.Presentation.Settings,
  FF2P.Presentation.MultiRename,
  FF2P.Presentation.ExternalPrograms,
  FF2P.Presentation.PathHistory,
  FF2P.Storage.MultiRenameTemplates,
  FF2P.Core.Archives,
  FF2P.Core.FileCompare,
  FF2P.Core.FilePorts,
  FF2P.Core.Operations,
  FF2P.Presentation.CommandLine,
  FF2P.Presentation.Copy,
  FF2P.Presentation.Search,
  FF2P.Presentation.Actions,
  FF2P.Presentation.Toolbar,
  FF2P.Presentation.Language,
  FF2P.Presentation.KeyBindings,
  FF2P.Presentation.MenuShortcuts,
  FF2P.Presentation.Skin,
  FF2P.Presentation.SystemInfo,
  FF2P.Windows.SystemInfo,
  FF2P.Core.SystemInfo,
  FF2P.Fmx.CommandBar,
  FF2P.Fmx.QueuePanel,
  FF2P.Fmx.SystemInfoForm,
  FF2P.Fmx.FrameHost;

type
  TWorkspaceForm = class(TForm, IWorkspaceView, IWorkspaceCopyView, ICommandLineView)
    Background: TRectangle;
    WorkspaceArea: TLayout;
    MenuQuickBar: TLayout;
    MenuQuickBarBackground: TRectangle;
    WorkspaceMenu: TMenuBar;
    WorkArea: TLayout;
    ContentArea: TLayout;
    QueuePanelArea: TLayout;
    BookmarkEditorArea: TLayout;
    BottomCommandArea: TLayout;
    CommandBarArea: TLayout;
    CommandLineArea: TLayout;
    CommandLineEdit: TComboEdit;
    CommandLineBackground: TRectangle;
    CommandLineDivider: TRectangle;
    CommandLineLabel: TLabel;
    CommandLineClearButton: TButton;
    StatusLabel: TLabel;
    DriveListPopup: TPopup;
    FileProgressTimer: TTimer;
    procedure CommandHistoryClick(Sender: TObject);
    procedure ClearCommandLineClick(Sender: TObject);
    procedure WorkspaceMenuClick(Sender: TObject);
    procedure ToggleHiddenFilesClick(Sender: TObject);
    procedure ToggleSystemFilesClick(Sender: TObject);
    procedure ToggleHiddenSystemFilesClick(Sender: TObject);
    procedure ToggleIgnoreListClick(Sender: TObject);
    procedure ConfigureIgnoreListClick(Sender: TObject);
    procedure ToggleBranchViewClick(Sender: TObject);
    procedure ToggleBarMenuClick(Sender: TObject);
    procedure BarToggleClick(Sender: TObject);
    procedure BarTogglePaint(Sender: TObject; Canvas: TCanvas);
    procedure BarToggleMouseEnter(Sender: TObject);
    procedure BarToggleMouseLeave(Sender: TObject);
    procedure WorkspaceResized(Sender: TObject);
    procedure ViewSettingsMenuClick(Sender: TObject);
    procedure SettingsMenuClick(Sender: TObject);
    procedure SaveClipboardClick(Sender: TObject);
    procedure FileProgressTick(Sender: TObject);
    procedure WorkspaceClosing(Sender: TObject; var Action: TCloseAction);
    procedure WorkspaceKeyDown(Sender: TObject; var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
  private
    FCommandBar: TCommandBarFrame;
    FCommandLine: TCommandLinePresenter;
    FCommandLineEscapeTick: Cardinal;
    FShowCommandConsole: TProc;
    FCommandRefreshTimer: TTimer;
    FCommandRefreshTicks: Integer;
    FHost: TFrameHost;
    FBarToggles: TArray<TPaintBox>;
    FBarToggleIcons: TArray<TBitmap>;
    FBarToggleSources: TArray<TRect>;
    FBarHoverButton: TControl;
    FPresenter: TWorkspacePresenter;
    FSessionStore: IWorkspaceSessionStore;
    FCurrentSkinPath: string;
    FSkinBindings: TArray<TSkinBinding>;
    FKeyBindingOverrides: TKeyBindingOverrides;
    FCopy: TWorkspaceCopyPresenter;
    FResetBookmarks: TProc;
    FStartSearch: TBindingCallback;
    FActions: IActionDispatcher;
    FMenuLanguage: IUiLanguage;
    FMenuBaseCaptions: TDictionary<string, string>;
    FMenuHints: TMenuShortcutHints;
    FSkinDirectory, FSettingsDirectory: string;
    FAltSearchWindow: NativeUInt;
    FTrayWindow: NativeUInt;
    FTrayIconAdded: Boolean;
    FModifierHook: TModifierShortcutHook;
    FConfirmClose: TFunc<Boolean>;
    FSyncBrowsing: Boolean;
    FSyncFrames: TArray<TFilePanelFrame>;
    FSyncPaths: TArray<string>;
    FSyncSuppress: TFilePanelFrame;
    FArchiveEngine: IArchiveEngine;
    FArchiveBusy: Boolean;
    FAppearance: TFilePanelAppearance;
    FAppearanceLight, FAppearanceDark: TFilePanelAppearance;
    FUiFontSettings: TUiFontSettings;
    FUiFontSettingsLight, FUiFontSettingsDark: TUiFontSettings;
    FFormatSettings: TFileFormatSettings;
    FGeneralSettings: TGeneralSettings;
    FFtpSettings: TFtpSettings;
    FDirectoryHistory: TDirectoryHistorySettings;
    FDirectoryWatch: TDirectoryWatchSettings;
    FArchiveSettings: TArchiveSettings;
    FBookmarkMenuSettings: TBookmarkMenuSettings;
    FMultiRenameExecutor: IMultiRenameExecutor;
    FMultiRenameTemplates: TArray<TMultiRenameTemplate>;
    FAltSearchList: TControl;
    FAltSearchPrefix: string;
    FAltSearchDirectories: Boolean;
    FQueueFrame: TQueuePanelFrame;
    FBars: TWorkspaceBars;
    FCommandBarHeight: Single;
    FShutdown: Boolean;
    FDriveListFrame: TDriveListFrame;
    FDriveListPanelId: string;
    FDriveListOppositeId: string;
    procedure ApplyTheme;
    procedure ApplyCommandLineButtonStyle;
    procedure UpdateMenuQuickBarLayout;
    procedure CreateBarToggles;
    procedure UpdateBarToggles;
    procedure UpdateBarToggleHints;
    procedure ToggleBarVisibility(const ABar: TWorkspaceBar);
    procedure AddTrayIcon;
    procedure RemoveTrayIcon;
    procedure HideToTray;
    procedure RestoreFromTray;
    procedure ApplyBookmarkMenuSettings;
    procedure ApplyWorkspaceBars;
    procedure UpdateBottomCommandLayout;
    procedure UpdateStatusVisibility;
    procedure AttachSyncFrame(AFrame: TFilePanelFrame);
    procedure HandleDirectoryChanged(AFrame: TFilePanelFrame; const APath: string);
    procedure SyncPeerPanel(AFrame: TFilePanelFrame; const AOldPath, ANewPath: string);
    procedure ToggleSyncBrowsing;
    procedure ShowArchivePackDialog;
    procedure ShowArchiveUnpackDialog;
    procedure TestSelectedArchives;
    procedure NavigateActivePanel(const APath: string);
    procedure NavigateToKnownFolder(const AKind: string);
    procedure OpenPlace(const APlace: string);
    procedure OpenShellFolder(const AShellName: string);
    procedure RunArchiveOperation(const ADescription, ASuccessText: string;
      const AOperation: TFunc<TOperationOutcome>);
    function ExtractArchives(const AArchives: TArray<string>;
      const ATemplate: TArchiveExtractRequest): TOperationOutcome;
    procedure RefreshPanels;
    function PeerPanelFor(AFrame: TFilePanelFrame): TFilePanelPresenter;
    function ArchiveSelectionNames(APanel: TFilePanelPresenter; out ABaseDir: string): TArray<string>;
    function EnsureArchiveEngine: IArchiveEngine;
    function HandleCommandLineKey(AKey: Word; AShift: TShiftState): Boolean;
    function HandleCommandLineEscape(AKey: Word): Boolean;
    procedure CommandConsoleClick(Sender: TObject);
    procedure CommandRefreshTimerTick(Sender: TObject);
    function ActiveFilePanel: TFilePanelPresenter;
    procedure RunMenuAction(AAction: NativeInt);
    function RunMenuShortcut(const AShortcut: string): Boolean;
    function InvokeMenuTriggers(const AItemName, AFallback: string): Boolean;
    procedure CaptureMenuBaseCaptions(AParent: TFmxObject);
    procedure LocalizeMenu(AParent: TFmxObject; const ALanguage: IUiLanguage);
    procedure RefreshMenuShortcuts;
    procedure RunSelectionCommand(const ACommandId: string);
    procedure ShowDriveList(const ASource: string);
    function EnsureDriveListFrame: TDriveListFrame;
    procedure CloseDriveList;
    function HandleDriveListKey(AKey: Word): Boolean;
    procedure CancelDriveList;
    procedure DriveListPicked(const AEntry: TDriveListEntry);
    function ActivePanelId: string;
    procedure ShowNetworkConnections;
    procedure ShowNtfsPermissions(const ALocations: TArray<TFileLocation>);
    procedure MoveDrive(ADelta: Integer);
    function SearchWithAlt(AKey: Word; AKeyData: NativeInt): Boolean;
    procedure ResetAltSearch;
    function ReadCommandBarShift: TShiftState;
    procedure InvokeCommandBarKey(AKey: Word; AShift: TShiftState);
    function InvokeActionKey(const AShortcut: string): Boolean;
    function InvokeSearchKey(const AShortcut: string): Boolean;
    function ShowFileSystemContextMenu: Boolean;
  protected
    procedure CreateHandle; override;
  public
    destructor Destroy; override;
    procedure KeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState); override;
    procedure Configure(AHost: TFrameHost; const ASource: ISkinSource);
    procedure ConfigureCommandLine(const AHistory: ICommandLineHistory;
      const ALauncher: TCommandLauncher; const AShowConsole: TProc = nil);
    procedure ConfigureMenuPaths(const ASkinDirectory, ASettingsDirectory: string);
    procedure ShowCommandDraft(const AText: string);
    procedure ShowCommandHistory(const AValues: TArray<string>);
    procedure ShowCommandStatus(const AText: string);
    procedure RepaintPanels;
    procedure SetAppearances(const ALight, ADark: TFilePanelAppearance;
      ADarkMode: Boolean);
    procedure SetBookmarkMenuSettings(const ASettings: TBookmarkMenuSettings);
    procedure SetFormatSettings(const AFormat: TFileFormatSettings);
    procedure SetGeneralSettings(const ASettings: TGeneralSettings);
    procedure SetFtpSettings(const ASettings: TFtpSettings);
    procedure SetDirectoryHistorySettings(const ASettings: TDirectoryHistorySettings);
    procedure SetDirectoryWatchSettings(const ASettings: TDirectoryWatchSettings);
    procedure SetArchiveSettings(const ASettings: TArchiveSettings);
    procedure SetUiFontSettings(const ASettings: TUiFontSettings);
    procedure SetUiFontSettingsThemes(const ALight, ADark: TUiFontSettings;
      ADarkMode: Boolean);
    procedure ApplyCurrentUiFontSettings;
    procedure ConfigureMultiRename(const AExecutor: IMultiRenameExecutor;
      const ATemplates: TArray<TMultiRenameTemplate>);
    procedure ShowMultiRenameDialog;
    procedure SetWorkspaceBars(const ABars: TWorkspaceBars);
    property WorkspaceBars: TWorkspaceBars read FBars;
    procedure ShowColorSettingsDialog;
    procedure ShowViewSettingsDialog;
  procedure ShowSettingsDialog;
  procedure ShowSystemInfoDialog;
    procedure ApplyFileViewSettings(const ASettings: TFileViewSettings);
    procedure ApplyPanelAppearance(const AAppearance: TFilePanelAppearance);
    function LoadSkin(const AFileName: string): Boolean;
    procedure ConfigureSession(const AStore: IWorkspaceSessionStore);
    function RestoreWorkspace(const ADefaultSkin, AOverrideSkin: string): Boolean;
    procedure ConfigureBookmarkEditor(AFrame: TFrame; const AReset: TProc);
    procedure ToggleBookmarkEditor;
    procedure AddActiveFolderToBookmarks;
    procedure MountSkin(ASkin: TSkinDefinition);
    procedure ShowSkinError(const AMessage: string);
    property CommandBar: TCommandBarFrame read FCommandBar;
    property QueueFrame: TQueuePanelFrame read FQueueFrame;
    property DriveListFrame: TDriveListFrame read FDriveListFrame;
    procedure ApplyLanguage(const ALanguage: IUiLanguage);
    function ToolbarChoices: TArray<TToolbarChoice>;
    procedure RunToolbarCommand(const AItem: TToolbarItem);
    procedure ConfigureSearch(const AStartSearch: TBindingCallback);
    procedure ConfigureActions(const AActions: IActionDispatcher);
    procedure ConfigureCopy(APresenter: TWorkspaceCopyPresenter);
    procedure ConfigureQueuePanel(AFrame: TQueuePanelFrame);
    procedure SetQueuePanelVisible(AVisible: Boolean);
    procedure ShowCopyStatus(const AText: string);
    procedure ComparePanels;
    function HandleSelectionMaskKey(AKey: Word; AAlt: Boolean): Boolean;
    function HandleModifierShortcut(const AShortcut: string;
      AShift: TShiftState): Boolean;
    procedure UpdateDriveBars;
    function CloseQuery: Boolean; override;
    { Asked before the program closes; False keeps it open. }
    property ConfirmClose: TFunc<Boolean> read FConfirmClose write FConfirmClose;
  end;

var
  WorkspaceForm: TWorkspaceForm;

implementation

uses
  System.IOUtils,
  System.StrUtils,
  FMX.Platform,
  FMX.Clipboard,
  FMX.Platform.Win,
  Winapi.Windows,
  Winapi.Messages,
  Winapi.CommCtrl,
  Winapi.ShellAPI,
  FF2P.Presentation.FileDrag,
  FF2P.Fmx.FileOperationDialog,
  FF2P.Fmx.ArchivePackDialog,
  FF2P.Fmx.ArchiveUnpackDialog,
  FF2P.Fmx.MultiRenameDialog,
  FF2P.Fmx.ColorSettingsDialog,
  FF2P.Fmx.ViewSettingsDialog,
  FF2P.Fmx.SettingsDialog,
  FF2P.Fmx.NetworkConnectionsForm,
  FF2P.Fmx.ThemeStyle,
  FF2P.Fmx.ToolbarIcons,
  FF2P.Fmx.NtfsPermissionsForm,
  FF2P.Storage.KeyBindingsJson,
  FF2P.Presentation.Theme,
  FF2P.Storage.LanguageIni,
  FF2P.Storage.SettingsIni,
  FF2P.Windows.Archives,
  FF2P.Windows.NetworkDrives,
  FF2P.Windows.PluginHost,
  FF2P.Windows.WinScp,
  FF2P.Presentation.Drives,
  FF2P.Windows.Volumes;

{$R *.fmx}

type
  TFF2PTrayIconData = record
    cbSize: DWORD;
    hWnd: HWND;
    uID: UINT;
    uFlags: UINT;
    uCallbackMessage: UINT;
    hIcon: HICON;
    szTip: array[0..127] of WideChar;
    dwState, dwStateMask: DWORD;
    szInfo: array[0..255] of WideChar;
    uVersion: UINT;
    szInfoTitle: array[0..63] of WideChar;
    dwInfoFlags: DWORD;
    guidItem: TGUID;
    hBalloonIcon: HICON;
  end;

const
  TrayNIM_ADD = 0;
  TrayNIM_DELETE = 2;
  TrayNIF_MESSAGE = 1;
  TrayNIF_ICON = 2;
  TrayNIF_TIP = 4;

var
  TrayMessage: UINT = 0;
  MinimizeToTrayEnabled: Boolean = False;

function ShellNotifyIconW(AMessage: DWORD; AData: Pointer): BOOL; stdcall;
  external 'shell32.dll' name 'Shell_NotifyIconW';

function WorkspaceTray(AWindow: HWND; AMessage: UINT; AKey: WPARAM;
  AKeyData: LPARAM; AId: UINT_PTR; AReference: DWORD_PTR): LRESULT; stdcall;
var
  Form: TWorkspaceForm;
begin
  Form := TWorkspaceForm(AReference);
  if (AMessage = WM_SIZE) and (AKey = SIZE_MINIMIZED) and
    MinimizeToTrayEnabled then
  begin
    Form.HideToTray;
    Exit(0);
  end;
  if (AMessage = TrayMessage) and (AKey = 1) and
    ((AKeyData = WM_LBUTTONUP) or (AKeyData = WM_LBUTTONDBLCLK)) then
  begin
    Form.RestoreFromTray;
    Exit(0);
  end;
  if AMessage = WM_NCDESTROY then
  begin
    RemoveWindowSubclass(AWindow, WorkspaceTray, AId);
    Form.FTrayWindow := 0;
  end;
  Result := DefSubclassProc(AWindow, AMessage, AKey, AKeyData);
end;

function WorkspaceAltSearch(AWindow: HWND; AMessage: UINT; AKey: WPARAM;
  AKeyData: LPARAM; AId: UINT_PTR; AReference: DWORD_PTR): LRESULT; stdcall;
var
  Form: TWorkspaceForm;
begin
  Form := TWorkspaceForm(AReference);
  case AMessage of
    WM_KEYDOWN:
      if Form.HandleSelectionMaskKey(Word(AKey), False) then
        Exit(0)
      else if Form.HandleCommandLineEscape(Word(AKey)) then
        Exit(0);
    WM_CONTEXTMENU:
      if (AKeyData = -1) and Form.ShowFileSystemContextMenu then
        Exit(0);
    WM_SYSKEYDOWN:
      if ((Word(AKey) = VK_APPS) or ((Word(AKey) = VK_F10) and (GetKeyState(VK_SHIFT) < 0))) and
        Form.ShowFileSystemContextMenu then
        Exit(0)
      else if Form.HandleSelectionMaskKey(Word(AKey), (AKeyData and $20000000) <> 0) then
        Exit(0)
      else if Form.SearchWithAlt(Word(AKey), AKeyData) then
        Exit(0);
    WM_SYSKEYUP, WM_KEYUP:
      if AKey = VK_MENU then
      begin
        // An Alt search has already consumed the letter. Keep menu focus unchanged.
        if Form.FAltSearchPrefix <> '' then
        begin
          Form.ResetAltSearch;
          Exit(0);
        end;
        Form.ResetAltSearch;
      end;
    WM_ACTIVATE:
      if LoWord(AKey) = WA_INACTIVE then
        Form.ResetAltSearch
      else
        Form.UpdateDriveBars;
    WM_DEVICECHANGE:
      Form.UpdateDriveBars;
    WM_NCDESTROY:
      begin
        RemoveWindowSubclass(AWindow, WorkspaceAltSearch, AId);
        Form.FAltSearchWindow := 0;
      end;
  end;
  Result := DefSubclassProc(AWindow, AMessage, AKey, AKeyData);
end;

procedure TWorkspaceForm.CreateHandle;
var
  Window: HWND;
  CommonControls: TInitCommonControlsEx;
begin
  inherited;
  CommonControls.dwSize := SizeOf(CommonControls);
  CommonControls.dwICC := ICC_STANDARD_CLASSES;
  InitCommonControlsEx(CommonControls);
  Window := WindowHandleToPlatform(Handle).Wnd;
  if SetWindowSubclass(Window, WorkspaceAltSearch, UINT_PTR(Self), DWORD_PTR(Self)) then
    FAltSearchWindow := Window;
  if TrayMessage = 0 then
    TrayMessage := RegisterWindowMessageW('FF2P_TrayIcon');
  if SetWindowSubclass(Window, WorkspaceTray, UINT_PTR(Self) + 1,
    DWORD_PTR(Self)) then
    FTrayWindow := Window;
  FreeAndNil(FModifierHook);
  FModifierHook := TModifierShortcutHook.Create(Window, HandleModifierShortcut);
  FModifierHook.OnPlainKey := HandleDriveListKey;
end;

destructor TWorkspaceForm.Destroy;
var
  Icon: FMX.Graphics.TBitmap;
begin
  FShutdown := True;
  if Assigned(CommandLineEdit) and CommandLineEdit.DroppedDown then
    CommandLineEdit.CloseDropDown;
  if FAltSearchWindow <> 0 then
    RemoveWindowSubclass(FAltSearchWindow, WorkspaceAltSearch, UIntPtr(Self));
  if FTrayWindow <> 0 then
  begin
    RemoveTrayIcon;
    RemoveWindowSubclass(FTrayWindow, WorkspaceTray, UIntPtr(Self) + 1);
    FTrayWindow := 0;
  end;
  FreeAndNil(FModifierHook);
  FileProgressTimer.Enabled := False;
  FCommandBar.Free;
  FreeAndNil(FCommandLine);
  FCopy.Free;
  FreeAndNil(FMenuBaseCaptions);
  FPresenter.Free;
  FHost.Free;
  inherited;
  for Icon in FBarToggleIcons do
    Icon.Free;
  SetLength(FBarToggleIcons, 0);
end;

procedure TWorkspaceForm.AddTrayIcon;
var
  Data: TFF2PTrayIconData;
begin
  if FTrayIconAdded then
    Exit;
  FillChar(Data, SizeOf(Data), 0);
  Data.cbSize := SizeOf(Data);
  Data.hWnd := WindowHandleToPlatform(Handle).Wnd;
  Data.uID := 1;
  Data.uFlags := TrayNIF_MESSAGE or TrayNIF_ICON or TrayNIF_TIP;
  Data.uCallbackMessage := TrayMessage;
  Data.hIcon := LoadIcon(0, IDI_APPLICATION);
  Move(PWideChar('FF2P')^, Data.szTip[0], 5 * SizeOf(WideChar));
  FTrayIconAdded := ShellNotifyIconW(TrayNIM_ADD, @Data);
end;

procedure TWorkspaceForm.RemoveTrayIcon;
var
  Data: TFF2PTrayIconData;
begin
  if not FTrayIconAdded then
    Exit;
  FillChar(Data, SizeOf(Data), 0);
  Data.cbSize := SizeOf(Data);
  Data.hWnd := WindowHandleToPlatform(Handle).Wnd;
  Data.uID := 1;
  ShellNotifyIconW(TrayNIM_DELETE, @Data);
  FTrayIconAdded := False;
end;

procedure TWorkspaceForm.HideToTray;
begin
  if not MinimizeToTrayEnabled then
    Exit;
  AddTrayIcon;
  ShowWindow(WindowHandleToPlatform(Handle).Wnd, SW_HIDE);
end;

procedure TWorkspaceForm.RestoreFromTray;
var
  Window: HWND;
begin
  Window := WindowHandleToPlatform(Handle).Wnd;
  RemoveTrayIcon;
  ShowWindow(Window, SW_SHOW);
  ShowWindow(Window, SW_RESTORE);
  SetForegroundWindow(Window);
end;

procedure TWorkspaceForm.ApplyTheme;
var
  Theme: TAppTheme;
  procedure Visit(AObject: TFmxObject);
  var
    Index: Integer;
    Child: TFmxObject;
  begin
    if AObject is TBookmarkBarFrame then
      TBookmarkBarFrame(AObject).ApplyTheme;
    for Index := 0 to AObject.ChildrenCount - 1 do
    begin
      Child := AObject.Children[Index];
      if Assigned(Child) then
        Visit(Child);
    end;
  end;
begin
  Theme := AppTheme;
  Background.Fill.Color := Theme.Canvas;
  CommandLineBackground.Fill.Color := Theme.Surface;
  CommandLineDivider.Fill.Color := Theme.Divider;
  CommandLineLabel.StyledSettings := CommandLineLabel.StyledSettings -
    [TStyledSetting.Size, TStyledSetting.Style, TStyledSetting.FontColor];
  CommandLineLabel.TextSettings.Font.Size := Theme.FontSmall;
  CommandLineLabel.TextSettings.Font.Style := [TFontStyle.fsBold];
  CommandLineLabel.TextSettings.FontColor := Theme.Accent;
  CommandLineLabel.TextSettings.VertAlign := TTextAlign.Center;
  if Assigned(MenuQuickBarBackground) then
    MenuQuickBarBackground.Fill.Color := Theme.Surface;
  StatusLabel.StyledSettings := StatusLabel.StyledSettings -
    [TStyledSetting.Size, TStyledSetting.FontColor];
  StatusLabel.TextSettings.Font.Size := Theme.FontSmall;
  StatusLabel.TextSettings.FontColor := Theme.TextSecondary;
  StatusLabel.TextSettings.VertAlign := TTextAlign.Center;
  ApplyCommandLineButtonStyle;
  Visit(Self);
  UpdateBarToggles;
end;

procedure TWorkspaceForm.ApplyCommandLineButtonStyle;
var
  Theme: TAppTheme;
begin
  Theme := AppTheme;
  if Assigned(CommandLineClearButton) then
  begin
    CommandLineClearButton.StyledSettings := CommandLineClearButton.StyledSettings -
      [TStyledSetting.Size, TStyledSetting.Style, TStyledSetting.FontColor];
    CommandLineClearButton.TextSettings.Font.Size := Theme.FontSmall;
    CommandLineClearButton.TextSettings.Font.Style := [TFontStyle.fsBold];
    CommandLineClearButton.TextSettings.FontColor := $FFE53935;
  end;
end;

const
  BarToggleBars: array[0..3] of TWorkspaceBar =
    (wbButtons, wbDrives, wbBookmarks, wbQuickFolders);
  BarToggleCaptions: array[0..3] of string =
    ('menu.barbuttons', 'menu.bardrives', 'menu.barbookmarks', 'menu.barquickfolders');
  BarToggleDefaults: array[0..3] of string =
    ('Action buttons', 'Drives', 'Bookmarks', 'Quick folders');
  BarToggleNames: array[0..3] of string =
    ('BarToggleButtons', 'BarToggleDrives', 'BarToggleBookmarks', 'BarToggleQuickFolders');
  BarToggleGlyphs: array[0..3] of Word = ($E8A9, $EDA2, $E734, $E945);
  BarToggleIconSources: array[0..3] of string =
    ('wcmicons.dll,20', 'wcmikons.dll,12', 'wcmikons.dll,28', 'wcmicons.dll,21');

function MenuBarIconFont: string;
begin
  if TFile.Exists(TPath.Combine(GetEnvironmentVariable('WINDIR'),
    'Fonts\SegoeIcons.ttf')) then
    Result := 'Segoe Fluent Icons'
  else
    Result := 'Segoe MDL2 Assets';
end;

function TotalCommanderIconPath(const ASource: string): string;
var
  BaseName, Index, Directory, Candidate: string;
  Comma: Integer;
  Directories: TArray<string>;
begin
  Result := '';
  Comma := LastDelimiter(',', ASource);
  if Comma > 0 then
  begin
    BaseName := Copy(ASource, 1, Comma - 1);
    Index := Copy(ASource, Comma, MaxInt);
  end
  else
  begin
    BaseName := ASource;
    Index := '';
  end;
  Directories := [GetEnvironmentVariable('ProgramFiles(x86)'),
    GetEnvironmentVariable('ProgramFiles'), GetEnvironmentVariable('ProgramW6432')];
  for Directory in Directories do
    if Directory <> '' then
    begin
      Candidate := TPath.Combine(TPath.Combine(Directory, 'Total Commander'), BaseName);
      if TFile.Exists(Candidate) then
        Exit(Candidate + Index);
    end;
end;

procedure TWorkspaceForm.WorkspaceResized(Sender: TObject);
begin
  UpdateMenuQuickBarLayout;
end;

procedure TWorkspaceForm.UpdateMenuQuickBarLayout;
begin
  if FShutdown or (csDestroying in ComponentState) then
    Exit;
  if Assigned(WorkspaceMenu) and Assigned(MenuQuickBar) then
  begin
    MenuQuickBar.Position.X := ClientWidth - MenuQuickBar.Width;
    MenuQuickBar.Position.Y := 0;
    MenuQuickBar.Height := WorkspaceMenu.Height;
  end;
end;

procedure TWorkspaceForm.CreateBarToggles;
var
  Index: Integer;
  Button: TPaintBox;
  Icon: FMX.Graphics.TBitmap;
begin
  if Length(FBarToggles) > 0 then
    Exit;
  UpdateMenuQuickBarLayout;
  SetLength(FBarToggles, Length(BarToggleBars));
  SetLength(FBarToggleIcons, Length(BarToggleBars));
  SetLength(FBarToggleSources, Length(BarToggleBars));
  for Index := 0 to High(FBarToggleIcons) do
  begin
    FBarToggleIcons[Index] := nil;
    FBarToggleSources[Index] := Rect(0, 0, 0, 0);
  end;
  for Index := 0 to High(BarToggleIconSources) do
  begin
    Icon := FMX.Graphics.TBitmap.Create;
    if LoadToolbarIcon(TotalCommanderIconPath(BarToggleIconSources[Index]), Icon) then
    begin
      FBarToggleIcons[Index] := Icon;
      FBarToggleSources[Index] := ToolbarIconContentRect(Icon);
    end
    else
      Icon.Free;
  end;
  FBarHoverButton := nil;
  for Index := 0 to High(BarToggleBars) do
  begin
    Button := TPaintBox.Create(Self);
    Button.Parent := MenuQuickBar;
    Button.Name := BarToggleNames[Index];
    Button.Tag := Ord(BarToggleBars[Index]);
    Button.Position.X := Index * 26;
    Button.Position.Y := 0;
    Button.Width := 26;
    Button.Height := 24;
    Button.HitTest := True;
    Button.Cursor := crHandPoint;
    Button.ShowHint := True;
    Button.OnClick := BarToggleClick;
    Button.OnPaint := BarTogglePaint;
    Button.OnMouseEnter := BarToggleMouseEnter;
    Button.OnMouseLeave := BarToggleMouseLeave;
    FBarToggles[Index] := Button;
  end;
  UpdateBarToggleHints;
end;

procedure TWorkspaceForm.UpdateBarToggleHints;
var
  Index: Integer;
begin
  for Index := 0 to High(FBarToggles) do
    FBarToggles[Index].Hint := UiText(FMenuLanguage, BarToggleCaptions[Index],
      BarToggleDefaults[Index]);
end;

procedure TWorkspaceForm.UpdateBarToggles;
var
  Index: Integer;
begin
  if Length(FBarToggles) = 0 then
    Exit;
  UpdateBarToggleHints;
  for Index := 0 to High(FBarToggles) do
    FBarToggles[Index].Repaint;
end;

procedure TWorkspaceForm.ToggleBarVisibility(const ABar: TWorkspaceBar);
begin
  FBars := ToggleWorkspaceBar(FBars, ABar);
  ApplyWorkspaceBars;
  if FSettingsDirectory <> '' then
    SaveWorkspaceBars(TPath.Combine(FSettingsDirectory, 'ff2p.ini'), FBars);
end;

procedure TWorkspaceForm.BarToggleClick(Sender: TObject);
var
  Bar: TWorkspaceBar;
begin
  if not (Sender is TControl) then
    Exit;
  if (TControl(Sender).Tag < Ord(Low(TWorkspaceBar))) or
    (TControl(Sender).Tag > Ord(High(TWorkspaceBar))) then
    Exit;
  Bar := TWorkspaceBar(TControl(Sender).Tag);
  ToggleBarVisibility(Bar);
end;

procedure TWorkspaceForm.BarToggleMouseEnter(Sender: TObject);
begin
  FBarHoverButton := TControl(Sender);
  TControl(Sender).Repaint;
end;

procedure TWorkspaceForm.BarToggleMouseLeave(Sender: TObject);
begin
  if FBarHoverButton = Sender then
    FBarHoverButton := nil;
  TControl(Sender).Repaint;
end;

procedure TWorkspaceForm.BarTogglePaint(Sender: TObject; Canvas: TCanvas);
var
  Button: TPaintBox;
  Index: Integer;
  Theme: TAppTheme;
  Active: Boolean;
  Glyph: string;
  SourceRect, TargetRect: TRectF;
  Saved: TCanvasSaveState;
begin
  Button := TPaintBox(Sender);
  Index := Button.Tag;
  if (Index < Low(BarToggleGlyphs)) or (Index > High(BarToggleGlyphs)) then
    Exit;
  Theme := AppTheme;
  Active := WorkspaceBarVisible(FBars, BarToggleBars[Index]);
  Saved := Canvas.SaveState;
  try
    Canvas.Fill.Kind := TBrushKind.Solid;
  if Button = FBarHoverButton then
  begin
    Canvas.Fill.Color := Theme.HoverSurface;
    Canvas.FillRect(RectF(2, 1, Button.Width - 2, Button.Height - 1), 4, 4, AllCorners, 1);
  end;
  if Active then
  begin
    Canvas.Fill.Color := Theme.TextPrimary;
    Canvas.FillRect(RectF(8, Button.Height - 3, Button.Width - 8, Button.Height - 1),
      1, 1, AllCorners, 1);
  end;
  if (Index <= High(FBarToggleIcons)) and Assigned(FBarToggleIcons[Index]) then
  begin
    TargetRect := ToolbarIconTargetRect(Button.Width, Button.Height);
    if (Index <= High(FBarToggleSources)) and
      (FBarToggleSources[Index].Right > FBarToggleSources[Index].Left) and
      (FBarToggleSources[Index].Bottom > FBarToggleSources[Index].Top) then
      SourceRect := RectF(FBarToggleSources[Index].Left, FBarToggleSources[Index].Top,
        FBarToggleSources[Index].Right, FBarToggleSources[Index].Bottom)
    else
      SourceRect := RectF(0, 0, FBarToggleIcons[Index].Width,
        FBarToggleIcons[Index].Height);
    if Active then
      Canvas.DrawBitmap(FBarToggleIcons[Index], SourceRect, TargetRect, 1)
    else
      Canvas.DrawBitmap(FBarToggleIcons[Index], SourceRect, TargetRect, 0.32);
    Exit;
  end;
  Canvas.Font.Family := MenuBarIconFont;
  Canvas.Font.Size := 15;
  Canvas.Font.Style := [];
  if Active then
    Canvas.Fill.Color := Theme.TextPrimary
  else
    Canvas.Fill.Color := Theme.SidebarMuted;
  Glyph := WideChar(BarToggleGlyphs[Index]);
  Canvas.FillText(RectF(0, 1, Button.Width, Button.Height - 3), Glyph, False, 1, [],
    TTextAlign.Center, TTextAlign.Center);
  finally
    Canvas.RestoreState(Saved);
  end;
end;

procedure TWorkspaceForm.Configure(AHost: TFrameHost; const ASource: ISkinSource);
begin
  CreateBarToggles;
  ApplyTheme;
  FHost := AHost;
  FFormatSettings := DefaultFileFormatSettings;
  FGeneralSettings := DefaultGeneralSettings;
  FFtpSettings := DefaultFtpSettings;
  FDirectoryHistory := DefaultDirectoryHistorySettings;
  FDirectoryWatch := DefaultDirectoryWatchSettings;
  FArchiveSettings := DefaultArchiveSettings;
  FBookmarkMenuSettings := DefaultBookmarkMenuSettings;
  FUiFontSettings := DefaultUiFontSettings;
  FBars := DefaultWorkspaceBars;
  FCommandBarHeight := 32;
  FPresenter := TWorkspacePresenter.Create(Self, ASource);
  FCommandBar := TCommandBarFrame.Create(Self);
  FCommandBar.Parent := CommandBarArea;
  FCommandBar.Attach(ReadCommandBarShift, InvokeCommandBarKey,
    procedure
    begin
      Close;
    end);
  FCommandBar.BindHeight(
    procedure(AHeight: Single)
    begin
      if AHeight > 0 then
        FCommandBarHeight := AHeight;
      if CommandBarArea.Height <> FCommandBarHeight then
        CommandBarArea.Height := FCommandBarHeight;
      UpdateBottomCommandLayout;
    end);
  ApplyWorkspaceBars;
end;

procedure TWorkspaceForm.UpdateBottomCommandLayout;
var
  Height: Single;
begin
  if not Assigned(BottomCommandArea) then
    Exit;
  CommandBarArea.Height := FCommandBarHeight;
  Height := 0;
  if CommandBarArea.Visible and (FCommandBarHeight > 0) then
    Height := Height + FCommandBarHeight;
  if CommandLineArea.Visible then
    Height := Height + CommandLineArea.Height;
  BottomCommandArea.Visible := not BookmarkEditorArea.Visible and (Height > 0);
  if BottomCommandArea.Visible and (BottomCommandArea.Height <> Height) then
    BottomCommandArea.Height := Height;
end;

procedure TWorkspaceForm.UpdateStatusVisibility;
begin
  StatusLabel.Visible := not BookmarkEditorArea.Visible and
    WorkspaceBarVisible(FBars, wbStatus) and (StatusLabel.Text <> '');
end;

procedure TWorkspaceForm.ApplyWorkspaceBars;
var
  Frame: TFilePanelFrame;
begin
  if Assigned(FHost) then
  begin
    FHost.SetKindVisible('actions.bar', WorkspaceBarVisible(FBars, wbButtons));
    FHost.SetKindVisible('bookmarks.bar', WorkspaceBarVisible(FBars, wbBookmarks));
    FHost.SetKindVisible('drives.bar', WorkspaceBarVisible(FBars, wbDrives));
    FHost.SetKindVisible('quickfolders.bar', WorkspaceBarVisible(FBars, wbQuickFolders));
    for Frame in FHost.FileFrames do
      Frame.ShowPanelBars(WorkspaceBarVisible(FBars, wbPath),
        WorkspaceBarVisible(FBars, wbStatus));
  end;
  CommandLineArea.Visible := WorkspaceBarVisible(FBars, wbCommandLine);
  CommandBarArea.Visible := WorkspaceBarVisible(FBars, wbFKeys);
  UpdateBottomCommandLayout;
  UpdateStatusVisibility;
  UpdateBarToggles;
end;

procedure TWorkspaceForm.SetWorkspaceBars(const ABars: TWorkspaceBars);
begin
  FBars := ABars;
  ApplyWorkspaceBars;
end;

procedure TWorkspaceForm.ConfigureBookmarkEditor(AFrame: TFrame; const AReset: TProc);
begin
  AFrame.Parent := BookmarkEditorArea;
  FResetBookmarks := AReset;
end;

procedure TWorkspaceForm.ToggleBookmarkEditor;
var
  Editing: Boolean;
begin
  Editing := not BookmarkEditorArea.Visible;
  WorkspaceArea.Visible := not Editing;
  BookmarkEditorArea.Visible := Editing;
  UpdateBottomCommandLayout;
  UpdateStatusVisibility;
  if Editing and Assigned(FResetBookmarks) then
    FResetBookmarks();
end;

procedure TWorkspaceForm.AddActiveFolderToBookmarks;
var
  Path: string;
  Outcome: TBookmarkPinOutcome;
begin
  if BookmarkEditorArea.Visible or not Assigned(FHost) then
    Exit;
  Path := FHost.DirectoryPath('active');
  if Path = '' then
  begin
    ShowCopyStatus(UiText(FMenuLanguage, 'bookmark.add_empty',
      'There is no active folder to bookmark'));
    Exit;
  end;
  Outcome := FHost.PinBookmarkFolder(Path);
  case Outcome of
    bpoAdded:
      ShowCopyStatus(Format(UiText(FMenuLanguage, 'bookmark.added',
        'Folder added to bookmarks: %s'), [Path]));
    bpoExists:
      ShowCopyStatus(Format(UiText(FMenuLanguage, 'bookmark.exists',
        'Folder is already in bookmarks: %s'), [Path]));
    bpoFailed:
      ShowCopyStatus(UiText(FMenuLanguage, 'bookmark.add_failed',
        'Could not add the folder to bookmarks'));
  end;
end;

function TWorkspaceForm.LoadSkin(const AFileName: string): Boolean;
begin
  Result := FPresenter.LoadSkin(AFileName);
  if Result then
  begin
    FCurrentSkinPath := ExpandFileName(AFileName);
    SetFormatSettings(FFormatSettings);
  end;
end;

procedure TWorkspaceForm.ConfigureSession(const AStore: IWorkspaceSessionStore);
begin
  FSessionStore := AStore;
end;

function TWorkspaceForm.CloseQuery: Boolean;
begin
  Result := inherited CloseQuery and (not Assigned(FConfirmClose) or FConfirmClose());
end;

procedure TWorkspaceForm.WorkspaceClosing(Sender: TObject; var Action: TCloseAction);
begin
  FShutdown := True;
  if not FGeneralSettings.SaveSessionOnExit then
  begin
    FShutdown := False;
    Exit;
  end;
  if (Action = TCloseAction.caNone) or (FCurrentSkinPath = '') or not Assigned(FSessionStore) then
  begin
    FShutdown := False;
    Exit;
  end;
  try
    FSessionStore.Save(FHost.CaptureSession(FCurrentSkinPath));
  except
    // Closing must not be blocked by an unwritable profile directory.
  end;
end;

function TWorkspaceForm.RestoreWorkspace(const ADefaultSkin, AOverrideSkin: string): Boolean;
var
  Saved: TWorkspaceState;
  ErrorText: string;
begin
  if AOverrideSkin <> '' then
    Exit(LoadSkin(AOverrideSkin));
  Saved := Default(TWorkspaceState);
  try
    if Assigned(FSessionStore) then
      Saved := FSessionStore.Load;
  except
    on Error: Exception do
      ErrorText := Error.Message;
  end;
  if (Saved.SkinPath <> '') and LoadSkin(Saved.SkinPath) then
  begin
    FHost.RestoreSession(Saved);
    Exit(True);
  end;
  Result := LoadSkin(ADefaultSkin);
  if Result and (ErrorText <> '') then
    ShowSkinError(ErrorText);
end;

procedure TWorkspaceForm.MountSkin(ASkin: TSkinDefinition);
var
  Frame: TFilePanelFrame;
begin
  ResetAltSearch;
  FHost.Mount(ASkin);
  for Frame in FHost.FileFrames do
    Frame.SetAddressHistoryLimit(FDirectoryHistory.RecentLimit);
  for Frame in FHost.FileFrames do
    Frame.ApplyDirectoryWatch;
  FSkinBindings := System.Copy(ASkin.Bindings);
  FHost.ReplaceBindings(MergeKeyBindings(FSkinBindings, FKeyBindingOverrides));
  if Assigned(FCopy) then
    for Frame in FHost.FileFrames do
    begin
      Frame.OnDropFiles :=
        procedure(const ARequest: TFileDragRequest; const ATargetPanelId: string;
          const ADestination: TFileLocation)
        begin
          FCopy.DropFiles(ARequest, ATargetPanelId, ADestination);
        end;
      Frame.ConfigureInlineRename(
        procedure(const APanelId, ANewName: string)
        begin
          FCopy.InvokeInlineRename(APanelId, ANewName);
        end);
    end;
  for Frame in FHost.FileFrames do
  begin
    AttachSyncFrame(Frame);
    Frame.OnOpenPlace :=
      procedure(const APlace: string)
      begin
        OpenPlace(APlace);
      end;
    Frame.OnPermissions :=
      procedure(const ALocations: TArray<TFileLocation>)
      begin
        ShowNtfsPermissions(ALocations);
      end;
  end;
  FCommandBar.ApplySkin(FHost.Bindings);
  ApplyWorkspaceBars;
  ShowCopyStatus('');
  UpdateDriveBars;
  RefreshMenuShortcuts;
end;

procedure TWorkspaceForm.ShowSkinError(const AMessage: string);
begin
  ShowCopyStatus(AMessage);
end;

procedure TWorkspaceForm.ResetAltSearch;
begin
  FAltSearchList := nil;
  FAltSearchPrefix := '';
end;

function TWorkspaceForm.SearchWithAlt(AKey: Word; AKeyData: NativeInt): Boolean;
const
  AltKeyContext = $20000000;
var
  Panel: TFilePanelPresenter;
  List: TControl;
  Character: WideChar;
  Shift: TShiftState;
  Shortcut: string;
  Binding: TSkinBinding;
begin
  Result := False;
  if not Assigned(FHost) then
    Exit;
  if not FGeneralSettings.AltSearchEnabled then
    Exit;
  List := ActiveControl;
  if FAltSearchList <> List then
    ResetAltSearch;
  Panel := FHost.FilePanelForList(List);
  if not Assigned(Panel) or BookmarkEditorArea.Visible or ((AKeyData and AltKeyContext) = 0) then
    Exit;
  Character := AltSearchCharacter(AKey, (Cardinal(AKeyData) shr 16) and $FF);
  if Character = #0 then
  begin
    if AKey <> VK_SHIFT then
      ResetAltSearch;
    Exit;
  end;
  Shift := [ssAlt];
  if GetKeyState(VK_SHIFT) < 0 then
    Include(Shift, ssShift);
  Shortcut := ShortcutName(AKey, Shift);
  for Binding in FHost.Bindings do
    if SameText(Binding.Key, Shortcut) then
    begin
      ResetAltSearch;
      Exit;
    end;
  if (ssShift in Shift) and not FGeneralSettings.AltSearchFolders then
  begin
    ResetAltSearch;
    Exit;
  end;
  if (not (ssShift in Shift)) and not FGeneralSettings.AltSearchFiles then
  begin
    ResetAltSearch;
    Exit;
  end;
  if FAltSearchDirectories <> (ssShift in Shift) then
    ResetAltSearch;
  FAltSearchList := List;
  FAltSearchDirectories := ssShift in Shift;
  FAltSearchPrefix := FAltSearchPrefix + Character;
  Panel.FocusNamePrefix(FAltSearchPrefix, FAltSearchDirectories);
  Result := True;
end;

function TWorkspaceForm.ReadCommandBarShift: TShiftState;
begin
  Result := [];
  if GetForegroundWindow <> WindowHandleToPlatform(Handle).Wnd then
    Exit;
  if GetAsyncKeyState(VK_CONTROL) < 0 then
    Include(Result, ssCtrl);
  if GetAsyncKeyState(VK_MENU) < 0 then
    Include(Result, ssAlt);
  if GetAsyncKeyState(VK_SHIFT) < 0 then
    Include(Result, ssShift);
end;

procedure TWorkspaceForm.InvokeCommandBarKey(AKey: Word; AShift: TShiftState);
var
  Key: Word;
  KeyChar: WideChar;
begin
  Key := AKey;
  KeyChar := #0;
  KeyDown(Key, KeyChar, AShift);
end;

procedure TWorkspaceForm.ConfigureCommandLine(const AHistory: ICommandLineHistory;
  const ALauncher: TCommandLauncher; const AShowConsole: TProc);
begin
  FreeAndNil(FCommandLine);
  FCommandLine := TCommandLinePresenter.Create(Self, AHistory, ALauncher);
  FCommandLine.LoadHistory;
  FShowCommandConsole := AShowConsole;
  if Assigned(CommandLineLabel) then
  begin
    CommandLineLabel.HitTest := True;
    CommandLineLabel.Cursor := crHandPoint;
    CommandLineLabel.OnClick := CommandConsoleClick;
  end;
  if not Assigned(FCommandRefreshTimer) then
  begin
    FCommandRefreshTimer := TTimer.Create(Self);
    FCommandRefreshTimer.Interval := 400;
    FCommandRefreshTimer.Enabled := False;
    FCommandRefreshTimer.OnTimer := CommandRefreshTimerTick;
  end;
end;

procedure TWorkspaceForm.CommandConsoleClick(Sender: TObject);
begin
  if Assigned(FShowCommandConsole) then
    FShowCommandConsole();
end;

procedure TWorkspaceForm.CommandRefreshTimerTick(Sender: TObject);
var
  Frame: TFilePanelFrame;
  Panel: TFilePanelPresenter;
begin
  if FCommandRefreshTicks > 0 then
    Dec(FCommandRefreshTicks);
  if FCommandRefreshTicks <= 0 then
    FCommandRefreshTimer.Enabled := False;
  if not Assigned(FHost) then
    Exit;
  Frame := FHost.ActiveFileFrame;
  if not Assigned(Frame) then
    Exit;
  Panel := FHost.FilePanelForList(Frame.DetailGrid);
  if Assigned(Panel) then
    Panel.Refresh;
end;

function TWorkspaceForm.HandleCommandLineEscape(AKey: Word): Boolean;
begin
  Result := False;
  if (AKey <> vkEscape) or BookmarkEditorArea.Visible or not Assigned(FHost) then
    Exit;
  if (GetKeyState(VK_SHIFT) < 0) or (GetKeyState(VK_CONTROL) < 0) or
    (GetKeyState(VK_MENU) < 0) then
    Exit;
  if ActiveControl <> CommandLineEdit then
    Exit;
  Result := True;
  if CommandLineEdit.DroppedDown then
  begin
    CommandLineEdit.CloseDropDown;
    FCommandLineEscapeTick := 0;
    Exit;
  end;
  if (FCommandLineEscapeTick <> 0) and
    (GetTickCount - FCommandLineEscapeTick <= 600) then
  begin
    FCommandLineEscapeTick := 0;
    CommandLineEdit.Text := '';
    CommandLineEdit.SelStart := 0;
  end
  else
    FCommandLineEscapeTick := GetTickCount;
end;

procedure TWorkspaceForm.ShowCommandDraft(const AText: string);
begin
  CommandLineEdit.Text := AText;
  CommandLineEdit.SetFocus;
  CommandLineEdit.SelStart := Length(AText);
end;

procedure TWorkspaceForm.ShowCommandHistory(const AValues: TArray<string>);
var
  Draft, Value: string;
begin
  Draft := CommandLineEdit.Text;
  CommandLineEdit.Items.BeginUpdate;
  try
    CommandLineEdit.Items.Clear;
    for Value in AValues do
      CommandLineEdit.Items.Add(Value);
  finally
    CommandLineEdit.Items.EndUpdate;
  end;
  CommandLineEdit.Text := Draft;
end;

procedure TWorkspaceForm.ShowCommandStatus(const AText: string);
begin
  ShowCopyStatus(AText);
end;

procedure TWorkspaceForm.CommandHistoryClick(Sender: TObject);
begin
  if CommandLineEdit.DroppedDown then
    CommandLineEdit.CloseDropDown
  else
  begin
    CommandLineEdit.SetFocus;
    CommandLineEdit.DropDown;
  end;
end;

procedure TWorkspaceForm.ClearCommandLineClick(Sender: TObject);
begin
  if CommandLineEdit.DroppedDown then
    CommandLineEdit.CloseDropDown;
  CommandLineEdit.Text := '';
  CommandLineEdit.SelStart := 0;
  CommandLineEdit.SelLength := 0;
  FCommandLineEscapeTick := 0;
  CommandLineEdit.SetFocus;
end;

function TWorkspaceForm.HandleCommandLineKey(AKey: Word; AShift: TShiftState): Boolean;
var
  Directory: string;
  Entry: TFileEntry;
begin
  Result := False;
  if not Assigned(FCommandLine) then
    Exit;
  if (AShift = []) and (AKey = vkEscape) and (ActiveControl = CommandLineEdit) then
  begin
    Result := HandleCommandLineEscape(AKey);
    Exit;
  end;
  if (AShift = []) and (AKey = vkReturn) and (ActiveControl = CommandLineEdit) and
    not CommandLineEdit.DroppedDown then
  begin
    FCommandLine.Submit(CommandLineEdit.Text, FHost.DirectoryPath('active'));
    if Assigned(FShowCommandConsole) and Assigned(FCommandRefreshTimer) then
    begin
      FCommandRefreshTicks := 8;
      FCommandRefreshTimer.Enabled := False;
      FCommandRefreshTimer.Enabled := True;
    end;
    Exit(True);
  end;
  if (AShift <> [ssCtrl]) or ((AKey <> Ord('P')) and (AKey <> vkReturn)) then
    Exit;
  if (ActiveControl <> nil) and (ActiveControl <> CommandLineEdit) and
    not Assigned(FHost.FilePanelForList(ActiveControl)) then
    Exit;
  Directory := FHost.DirectoryPath('active');
  if AKey = Ord('P') then
    FCommandLine.InsertDirectory(Directory)
  else if FHost.TryCursorEntry('active', Entry) then
    FCommandLine.InsertEntry(CommandLineEdit.Text, Directory, Entry.Name, Entry.Location.Path);
  Result := True;
end;

procedure TWorkspaceForm.KeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
var
  Shortcut: string;
  Panel: TFilePanelPresenter;
  Frame: TFilePanelFrame;
begin
  if not BookmarkEditorArea.Visible and Assigned(FHost) and (Key <> 0) then
  begin
    Shortcut := ShortcutName(Key, Shift);
    if (Key = vkF2) and (Shift = []) then
      for Frame in FHost.FileFrames do
        if Frame.DetailGrid = ActiveControl then
        begin
          Frame.StartInlineRename;
          Key := 0;
          KeyChar := #0;
          Exit;
        end;
    // FMX delivers non-dialog keys only to the focused control; handle the
    // selection mask keys at the form level so +/- always reach the panel.
    if ((Shortcut = 'Num+') or (Shortcut = 'Num-')) and Assigned(ActiveControl) then
    begin
      Panel := FHost.FilePanelForList(ActiveControl);
      if Assigned(Panel) and Panel.SelectionPresenter.HandleKey(Shortcut) then
      begin
        Key := 0;
        KeyChar := #0;
        Exit;
      end;
    end;
    // FMX grids consume F2 for in-place editing even when read-only.
    if HandleCommandLineKey(Key, Shift) or FHost.FocusForKey(Shortcut) or
      FHost.OpenTabForKey(Shortcut) or FHost.PinForKey(Shortcut) or
      ((Key = vkF2) and Assigned(FCopy) and Assigned(FHost.FilePanelForList(ActiveControl)) and
        FCopy.InvokeKey(Shortcut)) then
    begin
      Key := 0;
      KeyChar := #0;
      Exit;
    end;
  end;
  inherited;
end;

function TWorkspaceForm.ShowFileSystemContextMenu: Boolean;
var
  Frames: TArray<TFilePanelFrame>;
  Frame, Candidate: TFilePanelFrame;
begin
  Result := False;
  if BookmarkEditorArea.Visible or not Assigned(FHost) then
    Exit;
  if not Assigned(FHost.FilePanelForList(ActiveControl)) then
    Exit;
  Frames := FHost.FileFrames;
  Frame := nil;
  for Candidate in Frames do
    if Candidate.DetailGrid = ActiveControl then
    begin
      Frame := Candidate;
      Break;
    end;
  if not Assigned(Frame) then
    Frame := FHost.ActiveFileFrame;
  if not Assigned(Frame) then
    Exit;
  Frame.ShowSystemMenuFromKeyboard;
  Result := True;
end;

procedure TWorkspaceForm.RepaintPanels;
var
  Frame: TFilePanelFrame;
begin
  if not Assigned(FHost) then
    Exit;
  for Frame in FHost.FileFrames do
    Frame.DetailGrid.Repaint;
end;

procedure TWorkspaceForm.SetAppearances(const ALight,
  ADark: TFilePanelAppearance; ADarkMode: Boolean);
var
  WasDark: Boolean;
begin
  FAppearanceLight := ALight;
  FAppearanceLight.DarkTheme := False;
  FAppearanceDark := ADark;
  FAppearanceDark.DarkTheme := True;
  if ADarkMode then
    FAppearance := FAppearanceDark
  else
    FAppearance := FAppearanceLight;
  WasDark := AppThemeMode = atmDark;
  if ADarkMode then
    SetAppThemeMode(atmDark)
  else
    SetAppThemeMode(atmLight);
  if WasDark <> ADarkMode then
  begin
    if ADarkMode then
      ApplyDarkFMXStyle
    else
      ApplyLightFMXStyle;
  end;
  ApplyTheme;
end;

procedure TWorkspaceForm.SetBookmarkMenuSettings(
  const ASettings: TBookmarkMenuSettings);
begin
  FBookmarkMenuSettings := ASettings;
  ApplyBookmarkMenuSettings;
end;

procedure TWorkspaceForm.SetFormatSettings(const AFormat: TFileFormatSettings);
var
  Id: string;
  Panel: TFilePanelPresenter;
begin
  FFormatSettings := AFormat;
  FileFormatAlignValues := AFormat.AlignValues;
  FileFormatColumnSeparators := AFormat.ColumnSeparators;
  if not Assigned(FHost) then
    Exit;
  for Id in FHost.FilePanelIds do
  begin
    Panel := FHost.FindFilePanel(Id);
    if Assigned(Panel) then
      Panel.SetFormatSettings(FFormatSettings);
  end;
end;

procedure TWorkspaceForm.SetGeneralSettings(const ASettings: TGeneralSettings);
begin
  FGeneralSettings := ASettings;
  SingleClickOpen := ASettings.SingleClickOpen;
  DriveChangeToRoot := ASettings.DriveRootOnChange;
  AddressAutoCompleteEnabled := ASettings.AutoCompletePath;
  NtfsTimeCorrection := ASettings.NtfsTimeCorrection;
  MinimizeToTrayEnabled := ASettings.MinimizeToTray;
  if not MinimizeToTrayEnabled and FTrayIconAdded then
    RestoreFromTray;
  if not FGeneralSettings.AltSearchEnabled then
    ResetAltSearch;
end;

procedure TWorkspaceForm.SetFtpSettings(const ASettings: TFtpSettings);
begin
  FFtpSettings := ASettings;
  WinScpConfiguredPath := ASettings.WinScpPath;
  WinScpDefaultProtocol := ASettings.DefaultProtocol;
end;

procedure TWorkspaceForm.SetDirectoryHistorySettings(
  const ASettings: TDirectoryHistorySettings);
var
  Frame: TFilePanelFrame;
begin
  FDirectoryHistory := ASettings;
  if Assigned(FHost) then
    for Frame in FHost.FileFrames do
    begin
      Frame.SetAddressHistoryLimit(FDirectoryHistory.RecentLimit);
      Frame.SetAddressHistoryWidth(FDirectoryHistory.PopupWidth);
      Frame.SetAddressHistoryIcons(FDirectoryHistory.ShowIcons);
    end;
end;

procedure TWorkspaceForm.SetDirectoryWatchSettings(
  const ASettings: TDirectoryWatchSettings);
var
  Frame: TFilePanelFrame;
begin
  FDirectoryWatch := ASettings;
  DirectoryWatchEnabled := ASettings.Enabled;
  DirectoryWatchDelayMs := ASettings.DelayMs;
  DirectoryWatchNetwork := ASettings.WatchNetwork;
  DirectoryWatchNotification := ASettings.ShowNotification;
  if Assigned(FHost) then
    for Frame in FHost.FileFrames do
      Frame.ApplyDirectoryWatch;
end;

procedure TWorkspaceForm.SetArchiveSettings(const ASettings: TArchiveSettings);
begin
  FArchiveSettings := ASettings;
  FArchiveEngine := nil;
end;

procedure ApplyFrameFonts(ARoot: TFmxObject; const AFonts: TUiFontSettings);
var
  Index: Integer;
  Child: TFmxObject;
begin
  if not Assigned(ARoot) then
    Exit;
  for Index := 0 to ARoot.ChildrenCount - 1 do
  begin
    Child := ARoot.Children[Index];
    if Child is TActionBarFrame then
      ApplyFontToControlTree(Child, AFonts.ActionBar)
    else if Child is TDriveBarFrame then
      ApplyFontToControlTree(Child, AFonts.Drives)
    else if Child is TBookmarkBarFrame then
      ApplyFontToControlTree(Child, AFonts.Bookmarks)
    else if Child is TBookmarkTreeFrame then
      ApplyFontToControlTree(Child, AFonts.Bookmarks)
    else if Child is TQuickFoldersFrame then
      ApplyFontToControlTree(Child, AFonts.QuickFolders);
    ApplyFrameFonts(Child, AFonts);
  end;
end;

procedure TWorkspaceForm.SetUiFontSettings(const ASettings: TUiFontSettings);
begin
  FUiFontSettings := ASettings;
  ApplyCurrentUiFontSettings;
end;

procedure TWorkspaceForm.SetUiFontSettingsThemes(const ALight,
  ADark: TUiFontSettings; ADarkMode: Boolean);
begin
  FUiFontSettingsLight := ALight;
  FUiFontSettingsDark := ADark;
  if ADarkMode then
    FUiFontSettings := FUiFontSettingsDark
  else
    FUiFontSettings := FUiFontSettingsLight;
  ApplyCurrentUiFontSettings;
end;

procedure TWorkspaceForm.ApplyCurrentUiFontSettings;
var
  Frame: TFilePanelFrame;
begin
  SetCurrentUiFonts(FUiFontSettings);
  ApplyMainWindowFont(Self);
  ApplyCommandLineButtonStyle;
  ApplyFontToControlTree(WorkspaceMenu, FUiFontSettings.Menu);
  UpdateMenuQuickBarLayout;
  ApplyFrameFonts(Self, FUiFontSettings);
  if Assigned(FHost) then
    for Frame in FHost.FileFrames do
      ApplyGridFont(Frame.DetailGrid, FUiFontSettings.Files);
  ApplyDialogFontsToOpenForms(Self);
end;

procedure TWorkspaceForm.ConfigureMultiRename(const AExecutor: IMultiRenameExecutor;
  const ATemplates: TArray<TMultiRenameTemplate>);
begin
  FMultiRenameExecutor := AExecutor;
  FMultiRenameTemplates := ATemplates;
end;

procedure TWorkspaceForm.ShowMultiRenameDialog;
var
  Frame: TFilePanelFrame;
  Panel: TFilePanelPresenter;
  Entries, All: TArray<TFileEntry>;
  ExistingNames: TArray<string>;
  Index: Integer;
  Dialog: TMultiRenameForm;
begin
  if BookmarkEditorArea.Visible or not Assigned(FHost) then
    Exit;
  Frame := FHost.ActiveFileFrame;
  if not Assigned(Frame) then
    Exit;
  Panel := FHost.FilePanelForList(Frame.DetailGrid);
  if not Assigned(Panel) then
    Exit;
  Entries := Panel.SelectedEntries;
  if Length(Entries) = 0 then
    Exit;
  All := Panel.AllEntries;
  ExistingNames := nil;
  for Index := 0 to High(All) do
    if All[Index].Name <> '..' then
      ExistingNames := ExistingNames + [All[Index].Name];
  Dialog := TMultiRenameForm.Create(Self);
  try
    Dialog.Attach(Entries, ExistingNames, FMultiRenameExecutor,
      FMultiRenameTemplates, FMenuLanguage);
    Dialog.ShowModal;
  finally
    Dialog.Free;
  end;
  Panel.Refresh;
end;

function TWorkspaceForm.ActiveFilePanel: TFilePanelPresenter;
var
  Frame: TFilePanelFrame;
begin
  Result := nil;
  if BookmarkEditorArea.Visible or not Assigned(FHost) then
    Exit;
  Frame := FHost.ActiveFileFrame;
  if Assigned(Frame) then
    Result := FHost.FilePanelForList(Frame.DetailGrid);
end;

procedure TWorkspaceForm.ToggleHiddenFilesClick(Sender: TObject);
var
  Panel: TFilePanelPresenter;
begin
  Panel := ActiveFilePanel;
  if Assigned(Panel) then
    Panel.ToggleHiddenFiles;
end;

procedure TWorkspaceForm.ToggleSystemFilesClick(Sender: TObject);
var
  Panel: TFilePanelPresenter;
begin
  Panel := ActiveFilePanel;
  if Assigned(Panel) then
    Panel.ToggleSystemFiles;
end;

procedure TWorkspaceForm.ToggleHiddenSystemFilesClick(Sender: TObject);
var
  Panel: TFilePanelPresenter;
begin
  Panel := ActiveFilePanel;
  if Assigned(Panel) then
    Panel.ToggleHiddenSystemFiles;
end;

procedure TWorkspaceForm.ToggleIgnoreListClick(Sender: TObject);
var
  Panel: TFilePanelPresenter;
begin
  Panel := ActiveFilePanel;
  if Assigned(Panel) then
    Panel.ToggleIgnoreList;
end;

procedure TWorkspaceForm.ConfigureIgnoreListClick(Sender: TObject);
var
  Panel: TFilePanelPresenter;
  Prompt: TFileCommandPrompt;
  Text: string;
begin
  Panel := ActiveFilePanel;
  if not Assigned(Panel) then
    Exit;
  Prompt := TFileCommandPrompt.Create(Self, FMenuLanguage);
  try
    if Prompt.AskText(UiText(FMenuLanguage, 'menu.ignoreconfig', 'Configure ignore list'),
      Panel.IgnoreListText, Text, True) then
      Panel.SetIgnoreMasks(Text);
  finally
    Prompt.Free;
  end;
end;

procedure TWorkspaceForm.ViewSettingsMenuClick(Sender: TObject);
begin
  ShowViewSettingsDialog;
end;

procedure TWorkspaceForm.SettingsMenuClick(Sender: TObject);
begin
  ShowSettingsDialog;
end;

procedure TWorkspaceForm.ApplyFileViewSettings(const ASettings: TFileViewSettings);
var
  Id: string;
  Panel: TFilePanelPresenter;
  Updated: TFileViewSettings;
begin
  if not Assigned(FHost) then
    Exit;
  for Id in FHost.FilePanelIds do
  begin
    Panel := FHost.FindFilePanel(Id);
    if not Assigned(Panel) then
      Continue;
    Updated := Panel.ViewSettings;
    Updated.ShowHidden := ASettings.ShowHidden;
    Updated.ShowSystem := ASettings.ShowSystem;
    Updated.Detailed := ASettings.Detailed;
    Updated.DirectoriesFirst := ASettings.DirectoriesFirst;
    Updated.Hidden := ASettings.Hidden;
    Updated.HideFileIcons := ASettings.HideFileIcons;
    Updated.HideFolderIcons := ASettings.HideFolderIcons;
    Updated.HideDriveIcons := ASettings.HideDriveIcons;
    Updated.ShowIconOverlays := ASettings.ShowIconOverlays;
    Updated.IconSize := ASettings.IconSize;
    Updated.SpecialFolderIcons := ASettings.SpecialFolderIcons;
    Updated.HideNetworkIcons := ASettings.HideNetworkIcons;
    Updated.IconMode := ASettings.IconMode;
    Updated.IgnoreEnabled := ASettings.IgnoreEnabled;
    Updated.IgnoreMasks := Copy(ASettings.IgnoreMasks);
    Updated.RowColors := Copy(ASettings.RowColors);
    Panel.ChangeView(Updated);
  end;
  DriveIconsVisible := not ASettings.HideDriveIcons;
  NetworkIconsVisible := not ASettings.HideNetworkIcons;
  UpdateDriveBars;
end;

procedure TWorkspaceForm.ApplyPanelAppearance(const AAppearance: TFilePanelAppearance);
var
  Frame: TFilePanelFrame;
  WasDark: Boolean;
begin
  FAppearance := AAppearance;
  if AAppearance.DarkTheme then
    FAppearanceDark := AAppearance
  else
    FAppearanceLight := AAppearance;
  WasDark := AppThemeMode = atmDark;
  if AAppearance.DarkTheme then
    SetAppThemeMode(atmDark)
  else
    SetAppThemeMode(atmLight);
  if WasDark <> AAppearance.DarkTheme then
  begin
    if AAppearance.DarkTheme then
      ApplyDarkFMXStyle
    else
      ApplyLightFMXStyle;
  end;
  ApplyTheme;
  if Assigned(FHost) then
    for Frame in FHost.FileFrames do
      Frame.ApplyAppearance(FAppearance);
  if WasDark <> AAppearance.DarkTheme then
  begin
    if AAppearance.DarkTheme then
      FUiFontSettings := FUiFontSettingsDark
    else
      FUiFontSettings := FUiFontSettingsLight;
    ApplyCurrentUiFontSettings;
  end;
end;

procedure TWorkspaceForm.ApplyBookmarkMenuSettings;
  procedure Visit(AObject: TFmxObject);
  var
    Index: Integer;
    Child: TFmxObject;
  begin
    if AObject is TBookmarkBarFrame then
      TBookmarkBarFrame(AObject).ApplyMenuSettings(FBookmarkMenuSettings);
    for Index := 0 to AObject.ChildrenCount - 1 do
    begin
      Child := AObject.Children[Index];
      if Assigned(Child) then
        Visit(Child);
    end;
  end;
begin
  Visit(Self);
end;

procedure TWorkspaceForm.ShowSettingsDialog;
var
  Dialog: TSettingsForm;
  Panel: TFilePanelPresenter;
  Bindings: TSettingsBindings;
  SettingsFile, LanguageDir: string;
  Skins: TArray<string>;
  KeyStore: TKeyBindingsJsonStore;
  Location: TFileLocation;
begin
  SettingsFile := '';
  if FSettingsDirectory <> '' then
    SettingsFile := TPath.Combine(FSettingsDirectory, 'ff2p.ini');
  LanguageDir := TPath.Combine(ExtractFilePath(ParamStr(0)), 'languages');
  Bindings := Default(TSettingsBindings);
  Bindings.Bars := FBars;
  Panel := ActiveFilePanel;
  if Assigned(Panel) then
  begin
    Bindings.FileView := Panel.ViewSettings;
    for Location in Panel.SelectedLocations do
      Bindings.SelectedPaths := Bindings.SelectedPaths + [Location.Path];
  end
  else
    Bindings.FileView := DefaultFileViewSettings;
  Bindings.Appearance := FAppearance;
  Bindings.AppearanceLight := FAppearanceLight;
  Bindings.AppearanceDark := FAppearanceDark;
  Bindings.FileFormats := FFormatSettings;
  Bindings.General := FGeneralSettings;
  Bindings.Ftp := FFtpSettings;
  if SettingsFile <> '' then
    Bindings.ExternalPrograms := LoadExternalProgramSettings(SettingsFile)
  else
    Bindings.ExternalPrograms := DefaultExternalProgramSettings;
  Bindings.DirectoryHistory := FDirectoryHistory;
  Bindings.DirectoryWatch := FDirectoryWatch;
  Bindings.Archive := FArchiveSettings;
  Bindings.BookmarkMenus := FBookmarkMenuSettings;
  Bindings.UiFonts := FUiFontSettings;
  Bindings.UiFontsLight := FUiFontSettingsLight;
  Bindings.UiFontsDark := FUiFontSettingsDark;
  if SettingsFile <> '' then
    Bindings.LanguageCode := LoadUiLanguageCode(SettingsFile)
  else
    Bindings.LanguageCode := 'en';
  Bindings.LanguageOptions := UiLanguageOptions(LanguageDir);
  Skins := nil;
  if FSkinDirectory <> '' then
  begin
    if TFile.Exists(TPath.Combine(FSkinDirectory, 'commander.json')) then
      Skins := Skins + ['commander.json'];
    if TFile.Exists(TPath.Combine(FSkinDirectory, 'three-files.json')) then
      Skins := Skins + ['three-files.json'];
  end;
  Bindings.Skins := Skins;
  Bindings.ActiveSkin := ExtractFileName(FCurrentSkinPath);
  Bindings.KeyBindings := System.Copy(FSkinBindings);
  Bindings.KeyBindingOverrides := System.Copy(FKeyBindingOverrides);
  if Assigned(FCopy) then
    Bindings.Confirmations := FCopy.Confirmations
  else
    Bindings.Confirmations := DefaultConfirmationSettings;
  Bindings.OnConfirmationsChanged :=
    procedure(ASettings: TConfirmationSettings)
    begin
      if Assigned(FCopy) then
        FCopy.Confirmations := ASettings;
      if SettingsFile <> '' then
        SaveConfirmationSettings(SettingsFile, ASettings);
    end;
  Bindings.OnSkinChanged :=
    procedure(ASkin: string)
    begin
      if (FSkinDirectory <> '') and (ASkin <> '') then
        LoadSkin(TPath.Combine(FSkinDirectory, ASkin));
    end;
  Bindings.OnKeyBindingsChanged :=
    procedure(AOverrides: TKeyBindingOverrides)
    begin
      FKeyBindingOverrides := System.Copy(AOverrides);
      if Assigned(FHost) then
        FHost.ReplaceBindings(MergeKeyBindings(FSkinBindings, FKeyBindingOverrides));
      FCommandBar.ApplySkin(FHost.Bindings);
      RefreshMenuShortcuts;
      if FSettingsDirectory <> '' then
        try
          KeyStore := TKeyBindingsJsonStore.Create(TPath.Combine(FSettingsDirectory,
            'keybindings.json'));
          try
            KeyStore.Save(FKeyBindingOverrides);
          finally
            KeyStore.Free;
          end;
        except
          on Error: Exception do
            ShowCopyStatus(Error.Message);
        end;
    end;
  Bindings.OnBarsChanged :=
    procedure(ANewBars: TWorkspaceBars)
    begin
      SetWorkspaceBars(ANewBars);
      if FSettingsDirectory <> '' then
        SaveWorkspaceBars(TPath.Combine(FSettingsDirectory, 'ff2p.ini'), FBars);
    end;
  Bindings.OnFileViewChanged :=
    procedure(ANewView: TFileViewSettings)
    begin
      ApplyFileViewSettings(ANewView);
    end;
  Bindings.OnAppearanceChanged :=
    procedure(ANewAppearance: TFilePanelAppearance)
    begin
      ApplyPanelAppearance(ANewAppearance);
      if FSettingsDirectory <> '' then
        SaveFilePanelAppearance(TPath.Combine(FSettingsDirectory, 'ff2p.ini'),
          FAppearance);
    end;
  Bindings.OnBookmarkMenusChanged :=
    procedure(ANewMenus: TBookmarkMenuSettings)
    begin
      FBookmarkMenuSettings := ANewMenus;
      if SettingsFile <> '' then
        SaveBookmarkMenuSettings(SettingsFile, FBookmarkMenuSettings);
      ApplyBookmarkMenuSettings;
    end;
  Bindings.OnFileFormatsChanged :=
    procedure(AFormats: TFileFormatSettings)
    begin
      SetFormatSettings(AFormats);
      if SettingsFile <> '' then
        SaveFileFormats(SettingsFile, FFormatSettings);
    end;
  Bindings.OnGeneralChanged :=
    procedure(ASettings: TGeneralSettings)
    begin
      SetGeneralSettings(ASettings);
      if SettingsFile <> '' then
        SaveGeneralSettings(SettingsFile, FGeneralSettings);
    end;
  Bindings.OnFtpChanged :=
    procedure(ASettings: TFtpSettings)
    begin
      SetFtpSettings(ASettings);
      if SettingsFile <> '' then
        SaveFtpSettings(SettingsFile, FFtpSettings);
    end;
  Bindings.OnExternalProgramsChanged :=
    procedure(ASettings: TExternalProgramSettings)
    begin
      if SettingsFile <> '' then
        SaveExternalProgramSettings(SettingsFile, ASettings);
    end;
  Bindings.OnDirectoryHistoryChanged :=
    procedure(ASettings: TDirectoryHistorySettings)
    begin
      SetDirectoryHistorySettings(ASettings);
      if SettingsFile <> '' then
        SaveDirectoryHistorySettings(SettingsFile, FDirectoryHistory);
    end;
  Bindings.OnDirectoryWatchChanged :=
    procedure(ASettings: TDirectoryWatchSettings)
    begin
      SetDirectoryWatchSettings(ASettings);
      if SettingsFile <> '' then
        SaveDirectoryWatchSettings(SettingsFile, FDirectoryWatch);
    end;
  Bindings.OnArchiveChanged :=
    procedure(ASettings: TArchiveSettings)
    begin
      SetArchiveSettings(ASettings);
      if SettingsFile <> '' then
        SaveArchiveSettings(SettingsFile, FArchiveSettings);
    end;
  Bindings.OnUiFontsChanged :=
    procedure(ASettings: TUiFontSettings)
    begin
      if FAppearance.DarkTheme then
        FUiFontSettingsDark := ASettings
      else
        FUiFontSettingsLight := ASettings;
      SetUiFontSettings(ASettings);
      if SettingsFile <> '' then
        SaveUiFontSettingsFor(SettingsFile, ASettings,
          FAppearance.DarkTheme);
    end;
  Dialog := TSettingsForm.Create(Self);
  try
    Dialog.ApplyLanguage(FMenuLanguage);
    Bindings.OnLanguageChanged :=
      procedure(ACode: string)
      begin
        if SettingsFile <> '' then
          SaveUiLanguageCode(SettingsFile, ACode);
        ApplyLanguage(LoadUiLanguage(LanguageDir, ACode));
        Dialog.ApplyLanguage(FMenuLanguage);
      end;
    Dialog.Attach(Bindings);
    Dialog.ShowModal;
  finally
    Dialog.Free;
  end;
end;

procedure TWorkspaceForm.ShowSystemInfoDialog;
var
  Dialog: TSystemInfoForm;
  Presenter: TSystemInfoPresenter;
  Source: ISystemInfoJsonSource;
begin
  Dialog := TSystemInfoForm.Create(Self);
  try
    Source := TWindowsSystemInfoSource.Create;
    Presenter := TSystemInfoPresenter.Create(Source, Dialog, FMenuLanguage);
    Dialog.Attach(Presenter, FMenuLanguage);
    Dialog.ShowModal;
  finally
    Dialog.Free;
  end;
end;

procedure TWorkspaceForm.ToggleBranchViewClick(Sender: TObject);
var
  Panel: TFilePanelPresenter;
begin
  Panel := ActiveFilePanel;
  if Assigned(Panel) then
    Panel.ToggleBranchView;
end;

procedure TWorkspaceForm.ToggleBarMenuClick(Sender: TObject);
var
  Item: TMenuItem;
  Bar: TWorkspaceBar;
begin
  Item := TMenuItem(Sender);
  if (Item.Tag < Ord(Low(TWorkspaceBar))) or (Item.Tag > Ord(High(TWorkspaceBar))) then
    Exit;
  Bar := TWorkspaceBar(Item.Tag);
  ToggleBarVisibility(Bar);
end;

procedure TWorkspaceForm.ShowViewSettingsDialog;
var
  Dialog: TViewSettingsForm;
  Panel: TFilePanelPresenter;
  Settings, NewSettings: TFileViewSettings;
  NewBars: TWorkspaceBars;
  Id: string;
begin
  Panel := ActiveFilePanel;
  if not Assigned(Panel) then
    Exit;
  Settings := Panel.ViewSettings;
  Dialog := TViewSettingsForm.Create(Self);
  try
    Dialog.ApplyLanguage(FMenuLanguage);
    Dialog.Attach(Settings, FBars);
    if Dialog.ShowModal <> mrOk then
      Exit;
    NewSettings := Dialog.ApplyTo(Settings);
    if Assigned(FHost) then
      for Id in FHost.FilePanelIds do
      begin
        Panel := FHost.FindFilePanel(Id);
        if Assigned(Panel) then
          Panel.ApplyFileVisibility(NewSettings.ShowHidden, NewSettings.ShowSystem,
            NewSettings.IgnoreEnabled, IgnoreMasksText(NewSettings));
      end;
    NewBars := Dialog.SelectedBars;
    if NewBars <> FBars then
    begin
      SetWorkspaceBars(NewBars);
      if FSettingsDirectory <> '' then
        SaveWorkspaceBars(TPath.Combine(FSettingsDirectory, 'ff2p.ini'), FBars);
    end;
  finally
    Dialog.Free;
  end;
end;

procedure TWorkspaceForm.ShowColorSettingsDialog;
var
  Dialog: TColorSettingsForm;
  NewAppearance: TFilePanelAppearance;
  Frame: TFilePanelFrame;
begin
  Dialog := TColorSettingsForm.Create(Self);
  try
    Dialog.Attach(FAppearance, FMenuLanguage);
    if Dialog.ShowModal <> mrOk then
      Exit;
    NewAppearance := FAppearance;
    if not Dialog.TryAppearance(NewAppearance) then
    begin
      ShowCopyStatus(UiText(FMenuLanguage, 'color.invalid',
        'Invalid color value'));
      Exit;
    end;
    FAppearance := NewAppearance;
    if Assigned(FHost) then
      for Frame in FHost.FileFrames do
        Frame.ApplyAppearance(FAppearance);
    if FSettingsDirectory <> '' then
      SaveFilePanelAppearance(TPath.Combine(FSettingsDirectory, 'ff2p.ini'), FAppearance);
  finally
    Dialog.Free;
  end;
end;

procedure TWorkspaceForm.UpdateDriveBars;
begin
  RefreshDriveBars;
end;

procedure TWorkspaceForm.AttachSyncFrame(AFrame: TFilePanelFrame);
var
  Index: Integer;
begin
  AFrame.OnDirectoryChanged :=
    procedure(const APath: string)
    begin
      HandleDirectoryChanged(AFrame, APath);
    end;
  for Index := 0 to High(FSyncFrames) do
    if FSyncFrames[Index] = AFrame then
      Exit;
  SetLength(FSyncFrames, Length(FSyncFrames) + 1);
  SetLength(FSyncPaths, Length(FSyncPaths) + 1);
  FSyncFrames[High(FSyncFrames)] := AFrame;
  FSyncPaths[High(FSyncPaths)] := '';
end;

procedure TWorkspaceForm.HandleDirectoryChanged(AFrame: TFilePanelFrame;
  const APath: string);
var
  Index: Integer;
  Old: string;
begin
  Old := '';
  for Index := 0 to High(FSyncFrames) do
    if FSyncFrames[Index] = AFrame then
    begin
      Old := FSyncPaths[Index];
      FSyncPaths[Index] := APath;
      Break;
    end;
  if FSyncSuppress = AFrame then
  begin
    FSyncSuppress := nil;
    RefreshDriveBarSelections;
    Exit;
  end;
  if FSyncBrowsing and (Old <> '') then
    SyncPeerPanel(AFrame, Old, APath);
  RefreshDriveBarSelections;
end;

procedure TWorkspaceForm.SyncPeerPanel(AFrame: TFilePanelFrame;
  const AOldPath, ANewPath: string);
var
  Other: TFilePanelFrame;
  Peer: TFilePanelPresenter;
  OldNorm, NewNorm, PeerOld, Relative, Target: string;
  Level, Index, P: Integer;
begin
  if Length(FSyncFrames) <> 2 then
    Exit;
  Other := nil;
  for Index := 0 to High(FSyncFrames) do
    if FSyncFrames[Index] <> AFrame then
      Other := FSyncFrames[Index];
  if not Assigned(Other) then
    Exit;
  Peer := FHost.FilePanelForList(Other.DetailGrid);
  if not Assigned(Peer) then
    Exit;
  PeerOld := Peer.CurrentLocation.Path;
  if PeerOld = '' then
    Exit;
  OldNorm := ExcludeTrailingPathDelimiter(AOldPath);
  NewNorm := ExcludeTrailingPathDelimiter(ANewPath);
  if SameText(OldNorm, NewNorm) then
    Exit;
  if (Length(NewNorm) > Length(OldNorm) + 1) and
    SameText(Copy(NewNorm, 1, Length(OldNorm) + 1), OldNorm + '\') then
  begin
    Relative := Copy(NewNorm, Length(OldNorm) + 2, MaxInt);
    Target := IncludeTrailingPathDelimiter(PeerOld) + Relative;
    if TDirectory.Exists(Target) then
    begin
      FSyncSuppress := Other;
      Peer.Navigate(Target);
    end;
  end
  else if (Length(OldNorm) > Length(NewNorm) + 1) and
    SameText(Copy(OldNorm, 1, Length(NewNorm) + 1), NewNorm + '\') then
  begin
    Relative := Copy(OldNorm, Length(NewNorm) + 2, MaxInt);
    Level := 1;
    for P := 1 to Length(Relative) do
      if Relative[P] = '\' then
        Inc(Level);
    Target := PeerOld;
    for P := 1 to Level do
      Target := ExtractFileDir(Target);
    if Target <> '' then
    begin
      FSyncSuppress := Other;
      Peer.Navigate(Target);
    end;
  end;
end;

procedure TWorkspaceForm.ToggleSyncBrowsing;
begin
  FSyncBrowsing := not FSyncBrowsing;
  if FSyncBrowsing then
    ShowCopyStatus(UiText(FMenuLanguage, 'main.sync_on',
      'Synchronized browsing: on'))
  else
    ShowCopyStatus(UiText(FMenuLanguage, 'main.sync_off',
      'Synchronized browsing: off'));
end;

function TWorkspaceForm.EnsureArchiveEngine: IArchiveEngine;
begin
  if not Assigned(FArchiveEngine) then
  begin
    FArchiveEngine := TWindowsArchiveEngine.Create(ExtractFilePath(ParamStr(0)),
      FArchiveSettings);
    if GlobalPluginHost <> nil then
      FArchiveEngine := TPluginArchiveEngine.Create(GlobalPluginHost,
        FArchiveEngine);
  end;
  Result := FArchiveEngine;
end;

function TWorkspaceForm.ArchiveSelectionNames(APanel: TFilePanelPresenter;
  out ABaseDir: string): TArray<string>;
var
  Locations: TArray<TFileLocation>;
  Index: Integer;
  Base, Path: string;
begin
  Result := nil;
  ABaseDir := '';
  if not Assigned(APanel) then
    Exit;
  Locations := APanel.SelectedLocations;
  if Length(Locations) = 0 then
    Exit;
  Base := ExcludeTrailingPathDelimiter(APanel.CurrentLocation.Path);
  ABaseDir := Base;
  SetLength(Result, Length(Locations));
  for Index := 0 to High(Locations) do
  begin
    Path := ExcludeTrailingPathDelimiter(Locations[Index].Path);
    if SameText(Path, Base) then
      Result[Index] := ExtractFileName(Path)
    else if StartsText(IncludeTrailingPathDelimiter(Base), Path) then
      Result[Index] := Copy(Path, Length(Base) + 2, MaxInt)
    else
      Result[Index] := ExtractFileName(Path);
  end;
end;

procedure TWorkspaceForm.RefreshPanels;
var
  Frame: TFilePanelFrame;
begin
  if not Assigned(FHost) then
    Exit;
  for Frame in FHost.FileFrames do
    Frame.RefreshClick(Frame.RefreshButton);
end;

function TWorkspaceForm.PeerPanelFor(AFrame: TFilePanelFrame): TFilePanelPresenter;
var
  Frame: TFilePanelFrame;
begin
  Result := nil;
  if not Assigned(FHost) then
    Exit;
  for Frame in FHost.FileFrames do
    if Frame <> AFrame then
      Exit(FHost.FilePanelForList(Frame.DetailGrid));
end;

procedure TWorkspaceForm.ComparePanels;
var
  Frame: TFilePanelFrame;
  Active, Peer: TFilePanelPresenter;
  LeftEntries, RightEntries: TArray<TFileEntry>;
  Comparison: TFileCompareResult;
  LeftMarks, RightMarks: TArray<TFileLocation>;
  Index: Integer;
begin
  if BookmarkEditorArea.Visible or not Assigned(FHost) then
    Exit;
  Frame := FHost.ActiveFileFrame;
  if not Assigned(Frame) then
    Exit;
  Active := FHost.FilePanelForList(Frame.DetailGrid);
  if not Assigned(Active) then
    Exit;
  Peer := PeerPanelFor(Frame);
  if not Assigned(Peer) then
  begin
    ShowCopyStatus(UiText(FMenuLanguage, 'compare.no_peer',
      'A second file panel is required'));
    Exit;
  end;
  LeftEntries := Active.AllEntries;
  RightEntries := Peer.AllEntries;
  Comparison := CompareFilePanels(LeftEntries, RightEntries);
  LeftMarks := nil;
  RightMarks := nil;
  for Index := 0 to High(Comparison.Items) do
  begin
    if Comparison.Items[Index].HasLeft then
      LeftMarks := LeftMarks + [Comparison.Items[Index].Left];
    if Comparison.Items[Index].HasRight then
      RightMarks := RightMarks + [Comparison.Items[Index].Right];
  end;
  Active.MarkLocations(LeftMarks);
  Peer.MarkLocations(RightMarks);
  ShowCopyStatus(Format(UiText(FMenuLanguage, 'compare.done',
    'Compare: %d different, %d only left, %d only right'),
    [Comparison.DifferentCount, Comparison.LeftOnlyCount,
     Comparison.RightOnlyCount]));
end;

procedure TWorkspaceForm.RunArchiveOperation(const ADescription, ASuccessText: string;
  const AOperation: TFunc<TOperationOutcome>);
var
  Outcome: TOperationOutcome;
begin
  if FArchiveBusy then
  begin
    ShowCopyStatus(UiText(FMenuLanguage, 'archive.already_running',
      'Archive operation is already running'));
    Exit;
  end;
  FArchiveBusy := True;
  ShowCopyStatus(ADescription);
  EnsureArchiveEngine.SetProgressHandler(
    procedure(const APercent: Integer)
    begin
      TThread.Queue(nil,
        procedure
        begin
          if not (csDestroying in ComponentState) then
            ShowCopyStatus(ADescription + ' ' + IntToStr(APercent) + '%');
        end);
    end);
  TThread.CreateAnonymousThread(
    procedure
    begin
      try
        Outcome := AOperation();
      except
        on E: Exception do
          Outcome := TOperationOutcome.Create(osFailed, E.Message);
      end;
      TThread.Queue(nil,
        procedure
        begin
          FArchiveBusy := False;
          if csDestroying in ComponentState then
            Exit;
          EnsureArchiveEngine.SetProgressHandler(nil);
          if Outcome.Status = osSucceeded then
            ShowCopyStatus(ASuccessText)
          else
            ShowCopyStatus(Outcome.MessageText);
          RefreshPanels;
        end);
    end).Start;
end;

function TWorkspaceForm.ExtractArchives(const AArchives: TArray<string>;
  const ATemplate: TArchiveExtractRequest): TOperationOutcome;
var
  Index: Integer;
  Request: TArchiveExtractRequest;
  Engine: IArchiveEngine;
begin
  Engine := EnsureArchiveEngine;
  for Index := 0 to High(AArchives) do
  begin
    Request := ATemplate;
    Request.ArchivePath := AArchives[Index];
    Result := Engine.Extract(Request);
    if Result.Status <> osSucceeded then
      Exit;
  end;
  Result := TOperationOutcome.Create(osSucceeded);
end;

procedure TWorkspaceForm.NavigateActivePanel(const APath: string);
var
  Frame: TFilePanelFrame;
  Panel: TFilePanelPresenter;
begin
  if (APath = '') or not TDirectory.Exists(APath) then
  begin
    ShowCopyStatus(Format(UiText(FMenuLanguage, 'main.folder_not_found',
      'Folder not found: %s'), [APath]));
    Exit;
  end;
  Frame := FHost.ActiveFileFrame;
  if not Assigned(Frame) then
    Exit;
  Panel := FHost.FilePanelForList(Frame.DetailGrid);
  if Assigned(Panel) then
    Panel.Navigate(APath);
end;

procedure TWorkspaceForm.NavigateToKnownFolder(const AKind: string);
var
  Profile: string;
begin
  Profile := GetEnvironmentVariable('USERPROFILE');
  if AKind = 'desktop' then
    NavigateActivePanel(IncludeTrailingPathDelimiter(Profile) + 'Desktop')
  else if AKind = 'documents' then
    NavigateActivePanel(IncludeTrailingPathDelimiter(Profile) + 'Documents')
  else if AKind = 'downloads' then
    NavigateActivePanel(IncludeTrailingPathDelimiter(Profile) + 'Downloads')
  else if AKind = 'windows' then
    NavigateActivePanel(GetEnvironmentVariable('SystemRoot'))
  else if AKind = 'fonts' then
    NavigateActivePanel(IncludeTrailingPathDelimiter(GetEnvironmentVariable('SystemRoot')) +
      'Fonts');
end;

procedure TWorkspaceForm.OpenShellFolder(const AShellName: string);
begin
  ShellExecuteW(0, PWideChar('open'), PWideChar('explorer.exe'),
    PWideChar('shell:' + AShellName), nil, SW_SHOWNORMAL);
end;

procedure TWorkspaceForm.OpenPlace(const APlace: string);
begin
  if APlace = 'thispc' then
    ShowDriveList('active')
  else if APlace = 'recyclebin' then
    OpenShellFolder('RecycleBinFolder')
  else if APlace = 'controlpanel' then
    OpenShellFolder('ControlPanelFolder')
  else if APlace = 'printers' then
    OpenShellFolder('PrintersFolder')
  else if APlace = 'network' then
    OpenShellFolder('NetworkPlacesFolder')
  else
    NavigateToKnownFolder(APlace);
end;

procedure TWorkspaceForm.ShowArchivePackDialog;
var
  Frame: TFilePanelFrame;
  Panel: TFilePanelPresenter;
  Names: TArray<string>;
  BaseDir, DestDir, ArchivePath: string;
  Peer: TFilePanelPresenter;
  Index: Integer;
  Dialog: TArchivePackForm;
  Request: TArchivePackRequest;
begin
  if BookmarkEditorArea.Visible or not Assigned(FHost) then
    Exit;
  Frame := FHost.ActiveFileFrame;
  if not Assigned(Frame) then
    Exit;
  Panel := FHost.FilePanelForList(Frame.DetailGrid);
  Names := ArchiveSelectionNames(Panel, BaseDir);
  if Length(Names) = 0 then
  begin
    ShowCopyStatus(UiText(FMenuLanguage, 'archive.select_pack',
      'Select files to pack'));
    Exit;
  end;
  Dialog := TArchivePackForm.Create(Self);
  try
    DestDir := BaseDir;
    Peer := PeerPanelFor(Frame);
    if Assigned(Peer) and (Peer.CurrentLocation.Path <> '') then
      DestDir := Peer.CurrentLocation.Path;
    Dialog.Attach(Length(Names), DefaultArchivePath(DestDir, Names, afZip), afZip,
      FArchiveSettings.ZipCompression, FArchiveSettings.ZipCompression,
      FArchiveSettings.SevenZipCompression, FMenuLanguage);
    if Dialog.ShowModal = mrOk then
    begin
      if not Dialog.KeepPaths then
        for Index := 0 to High(Names) do
          Names[Index] := ExtractFileName(ExcludeTrailingPathDelimiter(Names[Index]));
      ArchivePath := Dialog.ArchivePath;
      if Dialog.Sfx and (Dialog.ArchiveFormat = af7z) then
        ArchivePath := ChangeFileExt(ArchivePath, '.exe');
      Request := BuildPackRequest(BaseDir, ArchivePath, Names, Dialog.ArchiveFormat,
        Dialog.Compression, Dialog.Recursive, Dialog.DeleteSources, Dialog.Password,
        Dialog.VolumeSize, Dialog.Sfx);
      RunArchiveOperation('Archiving ' + ExtractFileName(ArchivePath) + '...',
        'Archive created: ' + ArchivePath,
        function: TOperationOutcome
        begin
          Result := EnsureArchiveEngine.Pack(Request);
        end);
    end;
  finally
    Dialog.Free;
  end;
end;

procedure TWorkspaceForm.ShowArchiveUnpackDialog;
var
  Frame: TFilePanelFrame;
  Panel: TFilePanelPresenter;
  Locations: TArray<TFileLocation>;
  Archives: TArray<string>;
  Index: Integer;
  BaseDir: string;
  Dialog: TArchiveUnpackForm;
  Request: TArchiveExtractRequest;
  Peer: TFilePanelPresenter;
begin
  if BookmarkEditorArea.Visible or not Assigned(FHost) then
    Exit;
  Frame := FHost.ActiveFileFrame;
  if not Assigned(Frame) then
    Exit;
  Panel := FHost.FilePanelForList(Frame.DetailGrid);
  if not Assigned(Panel) then
    Exit;
  BaseDir := Panel.CurrentLocation.Path;
  Locations := Panel.SelectedLocations;
  if Length(Locations) = 0 then
  begin
    ShowCopyStatus(UiText(FMenuLanguage, 'archive.select_unpack',
      'Select an archive to unpack'));
    Exit;
  end;
  SetLength(Archives, 0);
  for Index := 0 to High(Locations) do
    if IsArchiveFile(Locations[Index].Path) then
    begin
      SetLength(Archives, Length(Archives) + 1);
      Archives[High(Archives)] := Locations[Index].Path;
    end;
  if Length(Archives) = 0 then
  begin
    ShowCopyStatus(UiText(FMenuLanguage, 'archive.no_archives',
      'No archive files selected'));
    Exit;
  end;
  Dialog := TArchiveUnpackForm.Create(Self);
  try
    Peer := PeerPanelFor(Frame);
    if Assigned(Peer) and (Peer.CurrentLocation.Path <> '') then
      BaseDir := Peer.CurrentLocation.Path;
    Dialog.Attach(ExtractFileName(Archives[0]), BaseDir, False, FMenuLanguage);
    if Dialog.ShowModal = mrOk then
    begin
      Request := BuildExtractRequest(Archives[0], Dialog.Destination, Dialog.Overwrite,
        Dialog.EachToOwnFolder, Dialog.Mask, Dialog.Password);
      RunArchiveOperation('Extracting ' + ExtractFileName(Archives[0]) + '...',
        'Archive unpacked',
        function: TOperationOutcome
        begin
          Result := ExtractArchives(Archives, Request);
        end);
    end;
  finally
    Dialog.Free;
  end;
end;

procedure TWorkspaceForm.TestSelectedArchives;
var
  Frame: TFilePanelFrame;
  Panel: TFilePanelPresenter;
  Locations: TArray<TFileLocation>;
  Archives: TArray<string>;
  Index: Integer;
begin
  if BookmarkEditorArea.Visible or not Assigned(FHost) then
    Exit;
  Frame := FHost.ActiveFileFrame;
  if not Assigned(Frame) then
    Exit;
  Panel := FHost.FilePanelForList(Frame.DetailGrid);
  if not Assigned(Panel) then
    Exit;
  Locations := Panel.SelectedLocations;
  Archives := nil;
  for Index := 0 to High(Locations) do
    if IsArchiveFile(Locations[Index].Path) and TFile.Exists(Locations[Index].Path) then
      Archives := Archives + [Locations[Index].Path];
  if Length(Archives) = 0 then
  begin
    ShowCopyStatus(UiText(FMenuLanguage, 'archive.select_test',
      'Select an archive to test'));
    Exit;
  end;
  RunArchiveOperation(UiText(FMenuLanguage, 'archive.testing',
    'Testing archive...'),
    UiText(FMenuLanguage, 'archive.test_ok', 'Archive test passed'),
    function: TOperationOutcome
    var
      Engine: IArchiveEngine;
      ArchiveIndex: Integer;
      Check: TOperationOutcome;
    begin
      Engine := EnsureArchiveEngine;
      Result := TOperationOutcome.Create(osSucceeded);
      for ArchiveIndex := 0 to High(Archives) do
      begin
        Check := Engine.Test(Archives[ArchiveIndex], '');
        if Check.Status <> osSucceeded then
        begin
          Result := Check;
          Exit;
        end;
      end;
    end);
end;

procedure TWorkspaceForm.ConfigureMenuPaths(const ASkinDirectory, ASettingsDirectory: string);
var
  Store: TKeyBindingsJsonStore;
begin
  FSkinDirectory := ASkinDirectory;
  FSettingsDirectory := ASettingsDirectory;
  FKeyBindingOverrides := nil;
  if FSettingsDirectory <> '' then
    try
      Store := TKeyBindingsJsonStore.Create(TPath.Combine(
        FSettingsDirectory, 'keybindings.json'));
      try
        FKeyBindingOverrides := Store.Load;
      finally
        Store.Free;
      end;
    except
      FKeyBindingOverrides := nil;
    end;
  if Assigned(FCopy) and (FSettingsDirectory <> '') then
    FCopy.Confirmations := LoadConfirmationSettings(
      TPath.Combine(FSettingsDirectory, 'ff2p.ini'));
end;

function TWorkspaceForm.HandleSelectionMaskKey(AKey: Word; AAlt: Boolean): Boolean;
var
  Shift: TShiftState;
  Shortcut: string;
  Panel: TFilePanelPresenter;
begin
  Result := False;
  if BookmarkEditorArea.Visible or not Assigned(FHost) then
    Exit;
  Shift := [];
  if GetKeyState(VK_SHIFT) < 0 then
    Include(Shift, ssShift);
  if GetKeyState(VK_CONTROL) < 0 then
    Include(Shift, ssCtrl);
  if GetKeyState(VK_MENU) < 0 then
    Include(Shift, ssAlt);
  if AAlt then
    Include(Shift, ssAlt);
  if (ssCtrl in Shift) or (ssAlt in Shift) then
    Exit;
  if (AKey = $BB) and not (ssShift in Shift) then
    Exit;
  if (AKey = $BD) and (ssShift in Shift) then
    Exit;
  Shortcut := ShortcutName(AKey, Shift);
  if (Shortcut <> 'Num+') and (Shortcut <> 'Num-') and (Shortcut <> 'Num*') then
    Exit;
  Panel := nil;
  if Assigned(ActiveControl) then
    Panel := FHost.FilePanelForList(ActiveControl);
  if Assigned(Panel) then
  begin
    if Shortcut = 'Num*' then
      Result := Panel.SelectionPresenter.HandleCommand('selection.invert-all')
    else
      Result := Panel.SelectionPresenter.HandleKey(Shortcut);
  end;
end;

function TWorkspaceForm.HandleModifierShortcut(const AShortcut: string;
  AShift: TShiftState): Boolean;
var
  Panel: TFilePanelPresenter;
  Frame: TFilePanelFrame;
  Chain: Boolean;
  Binding: TSkinBinding;
begin
  Result := False;
  if BookmarkEditorArea.Visible or not Assigned(FHost) then
    Exit;
  if Assigned(FActions) and (AShortcut <> '') then
    for Binding in FHost.Bindings do
      if SameText(Binding.Key, AShortcut) and
        (Binding.CommandId = BookmarksAddCurrentCommandId) then
      begin
        Result := InvokeActionKey(AShortcut);
        Exit;
      end;
  if AShortcut = 'Shift+F2' then
  begin
    ComparePanels;
    Exit(True);
  end;
  Panel := nil;
  if Assigned(ActiveControl) then
    Panel := FHost.FilePanelForList(ActiveControl);
  if not Assigned(Panel) and (ssAlt in AShift) then
  begin
    Frame := FHost.ActiveFileFrame;
    if Assigned(Frame) then
      Panel := FHost.FilePanelForList(Frame.DetailGrid);
  end;
  if not Assigned(Panel) then
    Exit;
  if AShortcut = 'Ctrl+B' then
  begin
    Panel.ToggleBranchView;
    Exit(True);
  end;
  if AShortcut = 'Ctrl+Down' then
  begin
    if not (ActiveControl is TComboEdit) then
    begin
      Frame := FHost.ActiveFileFrame;
      if Assigned(Frame) then
        Frame.ShowAddressHistory;
      Exit(True);
    end;
  end;
  if AShortcut = 'Alt+Down' then
  begin
    Frame := FHost.ActiveFileFrame;
    if Assigned(Frame) then
      Frame.ShowHistoryList;
    Exit(True);
  end;
  Chain := FHost.FocusForKey(AShortcut) or FHost.OpenTabForKey(AShortcut) or
    FHost.PinForKey(AShortcut) or (Assigned(FCopy) and FCopy.InvokeKey(AShortcut)) or
    InvokeSearchKey(AShortcut) or InvokeActionKey(AShortcut);
  if Chain then
    Exit(True);
  if AShortcut = 'Alt+Left' then
  begin
    if Panel.CanNavigateBack then
    begin
      Panel.NavigateBack;
      Exit(True);
    end;
  end
  else if AShortcut = 'Alt+Right' then
  begin
    if Panel.CanNavigateForward then
    begin
      Panel.NavigateForward;
      Exit(True);
    end;
  end
  else if AShortcut = 'Alt+F1' then
  begin
    ShowDriveList('left');
    Exit(True);
  end
  else if AShortcut = 'Alt+F2' then
  begin
    ShowDriveList('right');
    Exit(True);
  end
  else if AShortcut = 'Alt+F5' then
  begin
    ShowArchivePackDialog;
    Exit(True);
  end
  else if AShortcut = 'Alt+F9' then
  begin
    ShowArchiveUnpackDialog;
    Exit(True);
  end
  else if AShortcut = 'Alt+Shift+F9' then
  begin
    TestSelectedArchives;
    Exit(True);
  end
  else
    Result := Panel.SelectionPresenter.HandleKey(AShortcut);
end;

const
  FirstMenuShortcut = 101;
  MenuShortcuts: array[FirstMenuShortcut..139] of string = (
    'F3', 'F4', 'F5', 'F6', 'F2', 'F7', 'F8', 'Ctrl+Shift+N', 'Ctrl+Shift+C', 'Ctrl+Shift+P', 'Ctrl+Shift+D', 'Ctrl+A', 'Ctrl+Num-', 'Num*', 'Insert', 'Num+', 'Num-', 'Alt+Num+', 'Alt+Num-', 'Ctrl+Num/', 'Num/', 'Tab', 'Shift+Tab', 'Ctrl+T', 'Ctrl+Up', 'Ctrl+Shift+Up', 'Alt+F7', 'Space',
    'Ctrl+C', 'Ctrl+X', 'Ctrl+V', 'Ctrl+Shift+U', 'Ctrl+Shift+E', 'Ctrl+Shift+F', 'Shift+F5', 'Shift+F4', 'Ctrl+Shift+F5', 'Alt+Shift+A', 'Alt+Enter'
  );
  MeasureSizeMenuTag = 146;
  FirstMenuCommand = 140;
  MenuCommands: array[FirstMenuCommand..145] of string = (
    'selection.mark-name', 'selection.clear-name', 'selection.mark-full-name',
    'selection.clear-full-name', 'selection.mark-path', 'selection.clear-path'
  );

procedure TWorkspaceForm.SaveClipboardClick(Sender: TObject);
var
  Frame: TFilePanelFrame;
begin
  if BookmarkEditorArea.Visible or not Assigned(FHost) then
    Exit;
  Frame := FHost.ActiveFileFrame;
  if Assigned(Frame) then
    Frame.SaveClipboardClick(Sender);
end;

procedure TWorkspaceForm.WorkspaceMenuClick(Sender: TObject);
var
  Item: TMenuItem;
begin
  Item := TMenuItem(Sender);
  if Item.Tag = MeasureSizeMenuTag then
  begin
    if not BookmarkEditorArea.Visible then
      InvokeMenuTriggers('MenuCalculateSize', 'Shift+Enter');
  end
  else if (Item.Tag >= Low(MenuCommands)) and (Item.Tag <= High(MenuCommands)) then
  begin
    if not BookmarkEditorArea.Visible then
      RunSelectionCommand(MenuCommands[Item.Tag]);
  end
  else if (Item.Tag >= Low(MenuShortcuts)) and (Item.Tag <= High(MenuShortcuts)) then
  begin
    if not BookmarkEditorArea.Visible then
      InvokeMenuTriggers(Item.Name, MenuShortcuts[Item.Tag]);
  end
  else
    RunMenuAction(Item.Tag);
end;

function TWorkspaceForm.InvokeMenuTriggers(const AItemName,
  AFallback: string): Boolean;
var
  Triggers: TArray<string>;
  Trigger: string;
begin
  Result := False;
  Triggers := MenuShortcutTriggers(FMenuHints, AItemName);
  for Trigger in Triggers do
    if RunMenuShortcut(Trigger) then
      Exit(True);
  if (not Result) and (AFallback <> '') then
    Result := RunMenuShortcut(AFallback);
end;

function TWorkspaceForm.RunMenuShortcut(const AShortcut: string): Boolean;
var
  Frame: TFilePanelFrame;
  Panel: TFilePanelPresenter;
begin
  Result := False;
  if FHost.FocusForKey(AShortcut) or FHost.OpenTabForKey(AShortcut) or FHost.PinForKey(AShortcut) or
    FCopy.InvokeKey(AShortcut) or InvokeSearchKey(AShortcut) or InvokeActionKey(AShortcut) then
    Exit(True);
  Frame := FHost.ActiveFileFrame;
  if not Assigned(Frame) then
    Exit;
  Panel := FHost.FilePanelForList(Frame.DetailGrid);
  if Assigned(Panel) then
    Result := Panel.SelectionPresenter.HandleKey(AShortcut);
end;

procedure TWorkspaceForm.RunSelectionCommand(const ACommandId: string);
var
  Frame: TFilePanelFrame;
  Panel: TFilePanelPresenter;
begin
  Frame := FHost.ActiveFileFrame;
  if not Assigned(Frame) then
    Exit;
  Panel := FHost.FilePanelForList(Frame.DetailGrid);
  if Assigned(Panel) then
    Panel.SelectionPresenter.HandleCommand(ACommandId);
end;

function TWorkspaceForm.ActivePanelId: string;
var
  Panel: TFilePanelPresenter;
  Id: string;
begin
  Result := '';
  Panel := ActiveFilePanel;
  if Assigned(Panel) and Assigned(FHost) then
    for Id in FHost.FilePanelIds do
      if FHost.FindFilePanel(Id) = Panel then
        Exit(Id);
end;

function TWorkspaceForm.EnsureDriveListFrame: TDriveListFrame;
begin
  if not Assigned(FDriveListFrame) then
  begin
    FDriveListFrame := TDriveListFrame.Create(Self);
    FDriveListFrame.Parent := DriveListPopup;
    FDriveListFrame.OnPick := DriveListPicked;
    FDriveListFrame.OnCancel := CancelDriveList;
  end;
  Result := FDriveListFrame;
end;

procedure TWorkspaceForm.CloseDriveList;
begin
  if Assigned(DriveListPopup) and DriveListPopup.IsOpen then
    DriveListPopup.IsOpen := False;
end;

function TWorkspaceForm.HandleDriveListKey(AKey: Word): Boolean;
begin
  // While the list is open no key may reach the files behind it.
  Result := Assigned(DriveListPopup) and DriveListPopup.IsOpen and Assigned(FDriveListFrame);
  if Result then
    FDriveListFrame.HandleKey(AKey, #0);
end;

procedure TWorkspaceForm.CancelDriveList;
begin
  CloseDriveList;
  if (FDriveListPanelId <> '') and Assigned(FHost) then
    FHost.FocusFilePanel(FDriveListPanelId);
end;

procedure TWorkspaceForm.DriveListPicked(const AEntry: TDriveListEntry);
var
  TargetId, Profile, NavigationPath: string;
  Panel, OppositePanel: TFilePanelPresenter;
  Outcome: TOperationOutcome;
begin
  TargetId := FDriveListPanelId;
  CloseDriveList;
  if not Assigned(FHost) then
    Exit;
  Panel := FHost.FindFilePanel(TargetId);
  case AEntry.Kind of
    dlkComputer:
      OpenShellFolder('MyComputerFolder');
    dlkDocuments:
      if Assigned(Panel) then
      begin
        Profile := GetEnvironmentVariable('USERPROFILE');
        if Profile <> '' then
          Panel.Navigate(IncludeTrailingPathDelimiter(Profile) + 'Documents');
      end;
    dlkNetwork:
      begin
        Outcome := OpenNetworkPlaces;
        if Outcome.Status <> osSucceeded then
          ShowCopyStatus(Outcome.MessageText);
      end;
    dlkDrive:
      if Assigned(Panel) and (AEntry.Path <> '') then
      begin
        OppositePanel := FHost.FindFilePanel(FDriveListOppositeId);
        if Assigned(OppositePanel) then
          NavigationPath := DriveListTargetPath(AEntry,
            OppositePanel.CurrentLocation.Path, DriveChangeToRoot)
        else
          NavigationPath := DriveListTargetPath(AEntry, '', DriveChangeToRoot);
        if NavigationPath <> '' then
          Panel.Navigate(NavigationPath);
      end;
  end;
  if TargetId <> '' then
    FHost.FocusFilePanel(TargetId);
end;

procedure TWorkspaceForm.ShowDriveList(const ASource: string);
var
  Ids: TArray<string>;
  TargetId, OppositeId, ActiveId, Id: string;
  TargetPanel, OppositePanel: TFilePanelPresenter;
  Bar: TDriveBarFrame;
  Entries: TDriveListEntries;
  List: TDriveListFrame;
  Anchor: TControl;
  InitialIndex: Integer;
  PopupHeight: Single;
begin
  if BookmarkEditorArea.Visible or not Assigned(FHost) then
    Exit;
  Ids := FHost.FilePanelIds;
  if Length(Ids) = 0 then
    Exit;
  ActiveId := ActivePanelId;
  TargetId := '';
  if ASource = 'left' then
    TargetId := OpenLocationDestination(FHost.Bindings, 'drives.left', ActiveId)
  else if ASource = 'right' then
    TargetId := OpenLocationDestination(FHost.Bindings, 'drives.right', ActiveId)
  else if ASource = 'active' then
    TargetId := ActiveId
  else if ASource = 'peer' then
    TargetId := ResolvePanelRole('peer', ActiveId, Ids)
  else
    TargetId := ASource;
  if TargetId = '' then
  begin
    if (ASource = 'right') and (Length(Ids) > 1) then
      TargetId := Ids[1]
    else
      TargetId := Ids[0];
  end;
  TargetPanel := FHost.FindFilePanel(TargetId);
  if not Assigned(TargetPanel) then
    Exit;

  OppositeId := '';
  if Length(Ids) = 2 then
  begin
    if Ids[0] = TargetId then
      OppositeId := Ids[1]
    else if Ids[1] = TargetId then
      OppositeId := Ids[0];
  end;
  if (OppositeId = '') and (ActiveId <> '') and (ActiveId <> TargetId) then
    OppositeId := ActiveId;
  if OppositeId = '' then
    for Id in Ids do
      if Id <> TargetId then
      begin
        OppositeId := Id;
        Break;
      end;
  OppositePanel := FHost.FindFilePanel(OppositeId);

  Bar := FindDriveBarForPanel(WorkspaceArea, FHost.Bindings, TargetId, ActiveId);
  if not Assigned(Bar) then
    Exit;
  Entries := BuildDriveList(Bar.DriveItems, FMenuLanguage);
  if Length(Entries) = 0 then
    Exit;

  if Assigned(DriveListPopup) and DriveListPopup.IsOpen then
  begin
    if SameText(FDriveListPanelId, TargetId) then
    begin
      CloseDriveList;
      Exit;
    end;
    CloseDriveList;
  end;

  if Assigned(OppositePanel) then
    InitialIndex := DriveListInitialIndex(Entries,
      TargetPanel.CurrentLocation.Path, OppositePanel.CurrentLocation.Path)
  else
    InitialIndex := DriveListInitialIndex(Entries,
      TargetPanel.CurrentLocation.Path, '');
  FDriveListPanelId := TargetId;
  FDriveListOppositeId := OppositeId;
  List := EnsureDriveListFrame;
  List.Attach(Entries, InitialIndex);
  Anchor := Bar.DriveListAnchor;
  if Assigned(Anchor) and Anchor.Visible then
    DriveListPopup.PlacementTarget := Anchor
  else
    DriveListPopup.PlacementTarget := WorkspaceArea;
  PopupHeight := Length(Entries) * DriveListRowHeight + 4;
  if PopupHeight > 16 * DriveListRowHeight + 4 then
    PopupHeight := 16 * DriveListRowHeight + 4;
  DriveListPopup.PopupFormSize := TSizeF.Create(DriveListPopupWidth, PopupHeight);
  DriveListPopup.IsOpen := True;
  List.FocusList;
end;

procedure TWorkspaceForm.ShowNetworkConnections;
var
  Dialog: TNetworkConnectionsForm;
  StorageFile: string;
begin
  if BookmarkEditorArea.Visible or not Assigned(FHost) then
    Exit;
  StorageFile := '';
  if FSettingsDirectory <> '' then
    StorageFile := TPath.Combine(FSettingsDirectory, 'connections.ini');
  Dialog := TNetworkConnectionsForm.Create(Self);
  try
    Dialog.Attach(FMenuLanguage, StorageFile,
      procedure(const APath: string)
      var
        Panel: TFilePanelPresenter;
      begin
        Panel := ActiveFilePanel;
        if Assigned(Panel) then
        begin
          Panel.ReturnToFiles;
          Panel.Navigate(APath);
        end;
      end,
      procedure(const APluginName: string)
      var
        Panel: TFilePanelPresenter;
        Ids: TArray<string>;
        Id, PluginName, RemotePath, SafeDirectory: string;
      begin
        SafeDirectory := ExtractFileDrive(ParamStr(0));
        if SafeDirectory = '' then
          SafeDirectory := 'C:\';
        SafeDirectory := IncludeTrailingPathDelimiter(SafeDirectory);
        Ids := FHost.FilePanelIds;
        for Id in Ids do
        begin
          Panel := FHost.FindFilePanel(Id);
          if Assigned(Panel) and IsWFXPath(Panel.CurrentLocation.Path) and
            ParseWFXPath(Panel.CurrentLocation.Path, PluginName, RemotePath) and
            SameText(PluginName, APluginName) then
          begin
            Panel.ReturnToFiles;
            Panel.Navigate(SafeDirectory);
          end;
        end;
      end);
    Dialog.ShowModal;
  finally
    Dialog.Free;
  end;
end;

procedure TWorkspaceForm.ShowNtfsPermissions(const ALocations: TArray<TFileLocation>);
var
  Dialog: TNtfsPermissionsForm;
begin
  if (Length(ALocations) = 0) or not Assigned(FHost) then
    Exit;
  if ALocations[0].ProviderId <> 'local' then
  begin
    ShowCopyStatus(UiText(FMenuLanguage, 'ntfs.local_only',
      'NTFS permissions are available for local files only'));
    Exit;
  end;
  Dialog := TNtfsPermissionsForm.Create(Self);
  try
    Dialog.Attach(ALocations[0].Path, FMenuLanguage);
    Dialog.ShowModal;
  finally
    Dialog.Free;
  end;
end;

procedure TWorkspaceForm.MoveDrive(ADelta: Integer);
var
  Drives: TArray<TDriveEntry>;
  Frame: TFilePanelFrame;
  Panel: TFilePanelPresenter;
  Index, Current: Integer;
  Root: string;
begin
  if BookmarkEditorArea.Visible or not Assigned(FHost) then
    Exit;
  Frame := FHost.ActiveFileFrame;
  if not Assigned(Frame) then
    Exit;
  Panel := FHost.FilePanelForList(Frame.DetailGrid);
  if not Assigned(Panel) then
    Exit;
  if not EnumerateDrives(Drives) or (Length(Drives) = 0) then
    Exit;
  Root := UpperCase(Copy(Panel.CurrentLocation.Path, 1, 3));
  Current := -1;
  for Index := 0 to High(Drives) do
    if UpperCase(Drives[Index].Root) = Root then
    begin
      Current := Index;
      Break;
    end;
  if Current < 0 then
    Current := 0
  else
    Current := (Current + ADelta + Length(Drives)) mod Length(Drives);
  Panel.Navigate(Drives[Current].Root);
end;

procedure TWorkspaceForm.RunMenuAction(AAction: NativeInt);
var
  Frame: TFilePanelFrame;
  Panel: TFilePanelPresenter;
  Input: IFileNamePrompt;
  Prefix: string;
begin
  case AAction of
    2: begin Close; Exit; end;
    6: begin ToggleBookmarkEditor; Exit; end;
    174: begin ShowMultiRenameDialog; Exit; end;
  end;
  if BookmarkEditorArea.Visible then
    Exit;
  case AAction of
    181: begin AddActiveFolderToBookmarks; Exit; end;
    182: begin ShowSystemInfoDialog; Exit; end;
    183: begin InvokeMenuTriggers('MenuViewExternal', 'Alt+F3'); Exit; end;
    184: begin InvokeMenuTriggers('MenuEditExternal', 'Alt+F4'); Exit; end;
    175: begin InvokeMenuTriggers('MenuDeletePermanent', 'Shift+Delete'); Exit; end;
    176: begin InvokeMenuTriggers('MenuOpenWith', 'Ctrl+Shift+O'); Exit; end;
    177: begin InvokeMenuTriggers('MenuRunAs', 'Ctrl+Shift+R'); Exit; end;
    178: begin TestSelectedArchives; Exit; end;
    179:
      begin
        Frame := FHost.ActiveFileFrame;
        if Assigned(Frame) then
          Frame.ShowAddressHistory;
        Exit;
      end;
    180:
      begin
        Frame := FHost.ActiveFileFrame;
        if Assigned(Frame) then
          Frame.ShowHistoryList;
        Exit;
      end;
    21: begin LoadSkin(TPath.Combine(FSkinDirectory, 'commander.json')); Exit; end;
    22: begin LoadSkin(TPath.Combine(FSkinDirectory, 'three-files.json')); Exit; end;
    26: begin CommandLineEdit.SetFocus; Exit; end;
    27: begin CommandHistoryClick(nil); Exit; end;
    28, 29, 30:
      begin
        CommandLineEdit.SetFocus;
        case AAction of
          28: HandleCommandLineKey(Ord('P'), [ssCtrl]);
          29: HandleCommandLineKey(vkReturn, [ssCtrl]);
          30: HandleCommandLineKey(vkReturn, []);
        end;
        Exit;
      end;
    31:
      begin
        if Assigned(FShowCommandConsole) then
          FShowCommandConsole();
        Exit;
      end;
  end;

  Frame := FHost.ActiveFileFrame;
  if not Assigned(Frame) then
    Exit;
  Panel := FHost.FilePanelForList(Frame.DetailGrid);
  if not Assigned(Panel) then
    Exit;

  case AAction of
    1: Panel.OpenSelected;
    3: Panel.NavigateUp;
    4:
      begin
        Panel.ReturnToFiles;
        Frame.AddressEdit.SetFocus;
        Frame.AddressEdit.SelectAll;
      end;
    5: Frame.RefreshClick(Frame.RefreshButton);
    7: Frame.ModeClick(Frame.ModeButton);
    8: Panel.ToggleDetailColumn(dcExtension);
    9: Panel.ToggleDetailColumn(dcSize);
    10: Panel.ToggleDetailColumn(dcModified);
    11: Panel.ToggleFileIcons;
    12: Panel.ToggleFolderIcons;
    31: Panel.SortBy(fsName, False);
    32: Panel.SortBy(fsExtension, False);
    33: Panel.SortBy(fsSize, False);
    34: Panel.SortBy(fsModified, False);
    147: Panel.NavigateBack;
    148: Panel.NavigateForward;
    149: InvokeMenuTriggers('MenuSwapPanels', 'Ctrl+U');
    150: InvokeMenuTriggers('MenuOpenInPeer', 'Ctrl+Left');
    153: InvokeMenuTriggers('MenuRunAsUser', 'Ctrl+Shift+W');
    154: ShowDriveList('left');
    155: ShowDriveList('right');
    156: MoveDrive(1);
    157: MoveDrive(-1);
    158: ToggleSyncBrowsing;
    159: ShowArchivePackDialog;
    160: ShowArchiveUnpackDialog;
    161: ShowColorSettingsDialog;
    162: OpenPlace('desktop');
    163: OpenPlace('documents');
    164: OpenPlace('downloads');
    165: OpenPlace('windows');
    166: OpenPlace('thispc');
    167: OpenPlace('recyclebin');
    168: OpenPlace('controlpanel');
    169: OpenPlace('printers');
    170: OpenPlace('fonts');
    171: OpenPlace('network');
    173: ShowNetworkConnections;
    172: ComparePanels;
    13:
      begin
        Panel.ReturnToFiles;
        Frame.FilterEdit.SetFocus;
      end;
    14: Frame.ClearFilterClick(Frame.ClearFilterButton);
    15: Frame.FilterPresetClick(Frame.FilterPresetButton);
    16: Frame.ReturnToFilesClick(Frame.ReturnToFilesButton);
    17, 18: Panel.NewTab(AAction = 18);
    19: Panel.CloseTab;
    20: Panel.CycleTabLock;
    23:
      begin
        TDirectory.CreateDirectory(FSettingsDirectory);
        Panel.Navigate(FSettingsDirectory);
      end;
    24, 25:
      begin
        Input := TFileCommandPrompt.Create(Self, FMenuLanguage);
        if Input.AskName(UiText(FMenuLanguage, 'menu.quickprefix', 'Find by name prefix'), '', Prefix) then
        begin
          Panel.FocusNamePrefix(Prefix, AAction = 25);
          Frame.FocusFileList;
        end;
      end;
  end;
end;

procedure TWorkspaceForm.CaptureMenuBaseCaptions(AParent: TFmxObject);
var
  Index: Integer;
  procedure CaptureItem(AItem: TMenuItem);
  var
    ChildIndex: Integer;
  begin
    if not FMenuBaseCaptions.ContainsKey(AItem.Name) then
      FMenuBaseCaptions.Add(AItem.Name, AItem.Text);
    for ChildIndex := 0 to AItem.ItemsCount - 1 do
      CaptureItem(AItem.Items[ChildIndex]);
  end;
begin
  if not Assigned(FMenuBaseCaptions) then
    FMenuBaseCaptions := TDictionary<string, string>.Create;
  if AParent is TMenuBar then
    for Index := 0 to TMenuBar(AParent).ItemsCount - 1 do
      CaptureItem(TMenuBar(AParent).Items[Index])
  else if AParent is TMenuItem then
    CaptureItem(TMenuItem(AParent));
end;

procedure TWorkspaceForm.LocalizeMenu(AParent: TFmxObject;
  const ALanguage: IUiLanguage);
var
  Index: Integer;
  procedure LocalizeItem(AItem: TMenuItem);
  var
    ChildIndex: Integer;
    Base, Hint: string;
  begin
    if not FMenuBaseCaptions.TryGetValue(AItem.Name, Base) then
      Base := AItem.Text;
    AItem.Text := UiText(ALanguage, 'menu.' + LowerCase(Copy(AItem.Name, 5, MaxInt)),
      Base);
    Hint := MenuShortcutHintText(FMenuHints, AItem.Name);
    if Hint <> '' then
      AItem.Text := AItem.Text + ' (' + Hint + ')';
    for ChildIndex := 0 to AItem.ItemsCount - 1 do
      LocalizeItem(AItem.Items[ChildIndex]);
  end;
begin
  CaptureMenuBaseCaptions(AParent);
  if AParent is TMenuBar then
    for Index := 0 to TMenuBar(AParent).ItemsCount - 1 do
      LocalizeItem(TMenuBar(AParent).Items[Index])
  else if AParent is TMenuItem then
    LocalizeItem(TMenuItem(AParent));
end;

procedure TWorkspaceForm.RefreshMenuShortcuts;
begin
  if Assigned(FHost) then
    FMenuHints := BuildMenuShortcutHints(FHost.Bindings, FMenuLanguage)
  else
    FMenuHints := BuildMenuShortcutHints(FSkinBindings, FMenuLanguage);
  if Assigned(WorkspaceMenu) then
    LocalizeMenu(WorkspaceMenu, FMenuLanguage);
end;

procedure TWorkspaceForm.ApplyLanguage(const ALanguage: IUiLanguage);
var
  Frame: TFilePanelFrame;
begin
  FMenuLanguage := ALanguage;
  SetCurrentUiLanguage(ALanguage);
  RefreshMenuShortcuts;
  CommandLineClearButton.Hint := UiText(ALanguage, 'command_line.clear',
    'Clear the command line');
  UpdateMenuQuickBarLayout;
  UpdateBarToggleHints;
  if Assigned(FQueueFrame) then
    FQueueFrame.SetLanguage(ALanguage);
  if Assigned(FCopy) then
    FCopy.SetLanguage(ALanguage);
  FCommandBar.ApplyLanguage(ALanguage);
  if Assigned(FHost) then
    for Frame in FHost.FileFrames do
      Frame.ApplyLanguage(ALanguage);
end;

function TWorkspaceForm.ToolbarChoices: TArray<TToolbarChoice>;
var
  GroupIndex, ItemIndex: Integer;
  Group, Item: TMenuItem;
begin
  Result := nil;
  for GroupIndex := 0 to WorkspaceMenu.ItemsCount - 1 do
  begin
    Group := WorkspaceMenu.Items[GroupIndex];
    for ItemIndex := 0 to Group.ItemsCount - 1 do
    begin
      Item := Group.Items[ItemIndex];
      if Assigned(Item.OnClick) then
        Result := Result + [TToolbarChoice.Make(tkFF2P, Group.Text, Item.Text, Item.Name)];
    end;
  end;
end;

procedure TWorkspaceForm.RunToolbarCommand(const AItem: TToolbarItem);
var
  Component: TComponent;
  Item: TMenuItem;
  Frame: TFilePanelFrame;
  Panel: TFilePanelPresenter;
begin
  if AItem.Target.StartsWith('tc:') then
    raise EArgumentException.Create(UiText(FMenuLanguage, 'toolbar.tc_unavailable',
      'No FF2P equivalent is available') + ': ' + AItem.Target.Substring(3));
  if AItem.Target.StartsWith('folder:') then
  begin
    Frame := FHost.ActiveFileFrame;
    if Assigned(Frame) then
    begin
      Panel := FHost.FilePanelForList(Frame.DetailGrid);
      if Assigned(Panel) then
        Panel.Navigate(AItem.Target.Substring(7));
    end;
    Exit;
  end;
  Component := FindComponent(AItem.Target);
  if not (Component is TMenuItem) then
    raise EArgumentException.Create('Unknown FF2P command');
  Item := TMenuItem(Component);
  if Assigned(Item.OnClick) then
    Item.OnClick(Item);
end;

procedure TWorkspaceForm.ConfigureActions(const AActions: IActionDispatcher);
begin
  FActions := AActions;
end;

function TWorkspaceForm.InvokeActionKey(const AShortcut: string): Boolean;
begin
  Result := Assigned(FActions) and InvokeActionShortcut(FActions, FHost.Bindings,
    AShortcut,
    procedure(AMessage: string)
    begin
      ShowSkinError(AMessage);
    end);
end;

procedure TWorkspaceForm.ConfigureSearch(const AStartSearch: TBindingCallback);
begin
  FStartSearch := AStartSearch;
end;

function TWorkspaceForm.InvokeSearchKey(const AShortcut: string): Boolean;
var
  Binding: TSkinBinding;
begin
  if Assigned(FStartSearch) then
    for Binding in FHost.Bindings do
      if (Binding.CommandId = SearchFilesCommandId) and SameText(Binding.Key, AShortcut) then
      begin
        FStartSearch(Binding);
        Exit(True);
      end;
  Result := False;
end;

procedure TWorkspaceForm.ConfigureCopy(APresenter: TWorkspaceCopyPresenter);
begin
  FCopy := APresenter;
  FileProgressTimer.Enabled := True;
end;

procedure TWorkspaceForm.ConfigureQueuePanel(AFrame: TQueuePanelFrame);
begin
  FQueueFrame := AFrame;
  AFrame.Parent := QueuePanelArea;
  AFrame.OnVisibleChanged := SetQueuePanelVisible;
  SetQueuePanelVisible(False);
end;

procedure TWorkspaceForm.SetQueuePanelVisible(AVisible: Boolean);
const
  QueuePanelWidth = 460;
begin
  if AVisible then
  begin
    if QueuePanelArea.Width <> QueuePanelWidth then
      QueuePanelArea.Width := QueuePanelWidth;
  end
  else if QueuePanelArea.Width <> 0 then
    QueuePanelArea.Width := 0;
end;

procedure TWorkspaceForm.ShowCopyStatus(const AText: string);
begin
  StatusLabel.Text := AText;
  UpdateStatusVisibility;
end;

procedure TWorkspaceForm.FileProgressTick(Sender: TObject);
begin
  if Assigned(FCopy) then
    FCopy.PollProgress;
end;

procedure TWorkspaceForm.WorkspaceKeyDown(Sender: TObject; var Key: Word; var KeyChar: WideChar;
  Shift: TShiftState);
begin
  if not BookmarkEditorArea.Visible and (Key = Ord('M')) and (Shift = [ssCtrl]) then
  begin
    ShowMultiRenameDialog;
    Key := 0;
    KeyChar := #0;
    Exit;
  end;
  if not BookmarkEditorArea.Visible and Assigned(FCopy) and (Key <> 0) and
    (FCopy.InvokeKey(ShortcutName(Key, Shift)) or InvokeSearchKey(ShortcutName(Key, Shift)) or
      InvokeActionKey(ShortcutName(Key, Shift))) then
  begin
    Key := 0;
    KeyChar := #0;
  end;
end;

end.
