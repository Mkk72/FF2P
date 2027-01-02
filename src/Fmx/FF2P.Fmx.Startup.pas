unit FF2P.Fmx.Startup;

interface

uses
  System.SysUtils,
  FMX.Forms,
  FF2P.Core.Archives,
  FF2P.Core.Bookmarks,
  FF2P.Core.CommandRegistry,
  FF2P.Core.Operations,
  FF2P.Fmx.Composition,
  FF2P.Fmx.FrameHost,
  FF2P.Fmx.Main,
  FF2P.Fmx.Module.Bookmarks,
  FF2P.Fmx.Modules,
  FF2P.Fmx.PluginRequestForm,
  FF2P.Fmx.SelectionMaskDialog,
  FF2P.Presentation.Bookmarks,
  FF2P.Presentation.FilePanel,
  FF2P.Presentation.Fonts,
  FF2P.Presentation.Skin,
  FF2P.Presentation.Workspace,
  FF2P.Storage.SettingsIni,
  FF2P.Storage.SkinJson,
  FF2P.Storage.WorkspaceSettings,
  FF2P.Windows.ArchiveFileSystem,
  FF2P.Windows.PluginHost,
  FF2P.Windows.WinScp;

type
  TStartedWorkspace = record
    Form: TWorkspaceForm;
    Host: TFrameHost;
    Activity: TWorkspaceActivity;
    Bookmarks: IBookmarks;
    Navigate: TBookmarkNavigation;
    SkinDirectory: string;
    StartupError: string;
    UiFontsLight, UiFontsDark: TUiFontSettings;
    DarkTheme: Boolean;
  end;

  TWorkspaceRun = reference to procedure(const AWorkspace: TStartedWorkspace);
// Builds the workspace from the profile and hands it to ARun.
procedure StartWorkspace(const AProfile: TStartupProfile; const ARun: TWorkspaceRun);

implementation

function BindLocation(AHost: TFrameHost; AActivity: TWorkspaceActivity): TBookmarkNavigation;
begin
  Result :=
    function(const AFrameId, AAddress: string): Boolean
    var
      Panel: TFilePanelPresenter;
    begin
      Panel := AHost.FindFilePanel(OpenLocationDestination(AHost.Bindings, AFrameId, AActivity.ActiveId));
      Result := Assigned(Panel);
      if Result then
        Panel.Navigate(AAddress);
    end;
end;

procedure CreateWorkspace(AContext: TWorkspaceContext);
var
  Form: TWorkspaceForm;
  Activity: TWorkspaceActivity;
begin
  Application.Initialize;
  Application.CreateForm(TWorkspaceForm, WorkspaceForm);
  Application.RealCreateForms;
  Form := WorkspaceForm;
  Activity := TWorkspaceActivity.Create;
  AContext.Form := Form;
  AContext.ActivityObject := Activity;
  AContext.Activity := Activity;
  AContext.SplitRatios := TSplitRatioIni.Create(AContext.Profile.SettingsName);
  AContext.Host := TFrameHost.Create(Form.WorkspaceArea, AContext.Activity,
    function: string
    begin
      Result := Activity.ActiveId;
    end, AContext.SplitRatios);
  Form.Configure(AContext.Host, TJsonSkinSource.Create);
  Activity.OnChange :=
    procedure
    begin
      WorkspaceForm.RepaintPanels;
      WorkspaceForm.UpdateDriveBars;
    end;
  Form.ConfigureSession(TWorkspaceSessionIni.Create(AContext.ProfileFile('workspace-session.ini')));
  AContext.Navigate := BindLocation(AContext.Host, Activity);
  AContext.Actions := TCommandRegistry<TSkinBinding, TNoOutput>.Create;
  AContext.Dispatcher := AContext.Actions;
end;

procedure ApplySettings(AForm: TWorkspaceForm; const ASettings: TWorkspaceSettings);
begin
  AForm.ApplyLanguage(ASettings.Language);
  AForm.SetBookmarkMenuSettings(ASettings.BookmarkMenu);
  AForm.SetAppearances(ASettings.AppearanceLight, ASettings.AppearanceDark,
    ASettings.Appearance.DarkTheme);
  AForm.SetFormatSettings(ASettings.Formats);
  AForm.SetGeneralSettings(ASettings.General);
  AForm.SetFtpSettings(ASettings.Ftp);
  WinScpConfiguredPath := ASettings.Ftp.WinScpPath;
  WinScpDefaultProtocol := ASettings.Ftp.DefaultProtocol;
  AForm.SetDirectoryHistorySettings(ASettings.DirectoryHistory);
  AForm.SetDirectoryWatchSettings(ASettings.DirectoryWatch);
  AForm.SetArchiveSettings(ASettings.Archives);
end;

procedure LoadPlugins(AContext: TWorkspaceContext);
var
  ArchiveExtension: string;
begin
  AContext.PluginHost := TPluginHost.Create(ExtractFilePath(ParamStr(0)));
  AContext.PluginHost.Discover;
  RegisterGlobalPluginHost(AContext.PluginHost);
  RegisterPluginRequestUI(TPluginRequestUI.Create);
  for ArchiveExtension in AContext.PluginHost.ArchiveExtensions do
    RegisterArchiveExtension(ArchiveExtension);
  AContext.ArchiveCatalog := TPluginArchiveCatalog.Create(AContext.PluginHost,
    TWindowsArchiveCatalog.Create(ExtractFilePath(ParamStr(0)), AContext.Settings.Archives));
end;

function FirstError(const AErrors: array of string): string;
var
  Error: string;
begin
  for Error in AErrors do
    if Error <> '' then
      Exit(Error);
  Result := '';
end;

function Started(AContext: TWorkspaceContext; const AError: string): TStartedWorkspace;
begin
  Result.Form := AContext.Form;
  Result.Host := AContext.Host;
  Result.Activity := AContext.ActivityObject;
  Result.Bookmarks := AContext.Bookmarks;
  Result.Navigate := AContext.Navigate;
  Result.SkinDirectory := ProgramFile('skins');
  Result.StartupError := AError;
  Result.UiFontsLight := AContext.Settings.UiFontsLight;
  Result.UiFontsDark := AContext.Settings.UiFontsDark;
  Result.DarkTheme := AContext.Settings.Appearance.DarkTheme;
end;

procedure StartWorkspace(const AProfile: TStartupProfile; const ARun: TWorkspaceRun);
var
  Context: TWorkspaceContext;
  Configure: TWorkspaceModule;
  BookmarkError, SettingsError: string;
begin
  Context := TWorkspaceContext.Create;
  try
    Context.Profile := AProfile;
    CreateWorkspace(Context);
    Context.Bookmarks := CreateBookmarks(AProfile, BookmarkError);
    Context.Settings := DefaultWorkspaceSettings;
    SettingsError := '';
    if AProfile.LoadSettings then
      SettingsError := LoadWorkspaceSettings(AProfile.SettingsName, ProgramFile('languages'),
        Context.Settings);
    if not AProfile.Interactive then
      Context.Settings.DirectoryWatch.Enabled := False;
    ApplySettings(Context.Form, Context.Settings);
    LoadPlugins(Context);
    Context.Form.SetUiFontSettingsThemes(Context.Settings.UiFontsLight, Context.Settings.UiFontsDark,
      Context.Settings.Appearance.DarkTheme);
    SelectionMaskDialogEnabled := AProfile.Interactive;
    for Configure in WorkspaceModules do
      Configure(Context);
    Context.Form.ConfigureMenuPaths(ProgramFile('skins'), ExtractFileDir(AProfile.SettingsName));
    Context.Form.SetWorkspaceBars(LoadWorkspaceBars(AProfile.SettingsName));
    ARun(Started(Context, FirstError([BookmarkError, AProfile.StartupError, SettingsError])));
  finally
    Context.Free;
  end;
end;

end.
