unit FF2P.Fmx.Module.Panels;

interface

uses
  System.StrUtils,
  System.IOUtils,
  FF2P.Core.CommandRegistry,
  FF2P.Core.FileCommands,
  FF2P.Core.FilePorts,
  FF2P.Core.FileSearch,
  FF2P.Core.Operations,
  FF2P.Fmx.Composition,
  FF2P.Fmx.DriveBar,
  FF2P.Fmx.Factories,
  FF2P.Fmx.FileDrag,
  FF2P.Fmx.FileWindows,
  FF2P.Fmx.FrameHost,
  FF2P.Presentation.Bookmarks,
  FF2P.Presentation.DirectoryJobs,
  FF2P.Presentation.Drives,
  FF2P.Presentation.FilePanel,
  FF2P.Presentation.FileViewer,
  FF2P.Presentation.Language,
  FF2P.Presentation.PanelCommands,
  FF2P.Presentation.Skin,
  FF2P.Presentation.Workspace,
  FF2P.Storage.FilterPresetsJson,
  FF2P.Storage.SettingsIni,
  FF2P.Windows.ArchiveFileSystem,
  FF2P.Windows.FileSources,
  FF2P.Windows.Navigation,
  FF2P.Windows.NetworkDrives,
  FF2P.Windows.PluginFiles,
  FF2P.Windows.PluginHost,
  FF2P.Windows.ShellContextMenu,
  FF2P.Windows.ShellFiles,
  FF2P.Windows.ShellSession,
  FF2P.Windows.WinScp;

// File panels, drive bars, splitters and commands that involve both panels.
procedure ConfigurePanels(AContext: TWorkspaceContext);

implementation

function BindDriveLocation(AHost: TFrameHost; AActivity: TWorkspaceActivity): TBookmarkNavigation;
begin
  Result :=
    function(const AFrameId, AAddress: string): Boolean
    var
      Id: string;
      Panel, Neighbour: TFilePanelPresenter;
      Paths, Ids: TArray<string>;
      Index, Adjacent: Integer;
    begin
      Id := OpenLocationDestination(AHost.Bindings, AFrameId, AActivity.ActiveId);
      Panel := AHost.FindFilePanel(Id);
      Result := Assigned(Panel);
      if not Result then
        Exit;
      Ids := AHost.FilePanelIds;
      Index := IndexText(Id, Ids);
      if Index < 0 then
        Exit(False);
      Paths := nil;
      for Adjacent := Index - 1 to Index + 1 do
        if (Adjacent <> Index) and (Adjacent >= 0) and (Adjacent < Length(Ids)) then
        begin
          Neighbour := AHost.FindFilePanel(Ids[Adjacent]);
          if Assigned(Neighbour) then
            Paths := Paths + [Neighbour.CurrentLocation.Path];
        end;
      Panel.OpenDrive(AAddress, Paths);
    end;
end;

procedure RegisterDriveBar(AHost: TFrameHost; AActivity: TWorkspaceActivity;
  ADriveTop, ADriveBottom: Integer; const ALanguage: IUiLanguage);
begin
  AHost.RegisterFrameType('drives.bar', TDriveBarFactory.Create(TWindowsVolumeReader.Create,
    BindDriveLocation(AHost, AActivity), ADriveTop, ADriveBottom, ALanguage,
    function(const AFrameId: string): string
    var
      Id: string;
      Panel: TFilePanelPresenter;
    begin
      Id := OpenLocationDestination(AHost.Bindings, AFrameId, AActivity.ActiveFrameId);
      Panel := AHost.FindFilePanel(Id);
      if Assigned(Panel) then
        Result := Panel.CurrentLocation.Path
      else
        Result := '';
    end,
    function: TArray<TDriveItem>
    var
      Host: TPluginHost;
      Plugin: TWFXPlugin;
      Item: TDriveItem;
    begin
      Result := nil;
      Host := GlobalPluginHost;
      if Host = nil then
        Exit;
      for Plugin in Host.WFXPlugins do
        if Plugin is TWinScpPlugin then
        begin
          Item := Default(TDriveItem);
          Item.Path := 'wfx:' + Plugin.Name + '\';
          Item.IconPath := '';
          Item.IconKind := dikFtp;
          Item.IconStock := 9;
          Item.Title := Plugin.RootName;
          Item.IsNetwork := True;
          Result := Result + [Item];
        end;
    end,
    function: TOperationOutcome
    begin
      Result := OpenNetworkPlaces;
    end));
end;

procedure RegisterPanelCommands(AHost: TFrameHost; AActivity: TWorkspaceActivity;
  AActions: TCommandRegistry<TSkinBinding, TNoOutput>; const ALanguage: IUiLanguage);
begin
  AActions.RegisterCommand(SwapPanelsCommandId, TSwapPanelsAction.Create(
    function: TArray<string>
    begin
      Result := AHost.FilePanelIds;
    end,
    function(const APanelId: string): TFileLocation
    var
      Panel: TFilePanelPresenter;
    begin
      Panel := AHost.FindFilePanel(APanelId);
      if Assigned(Panel) then
        Result := Panel.CurrentLocation
      else
        Result := Default(TFileLocation);
    end,
    procedure(const APanelId, APath: string)
    var
      Panel: TFilePanelPresenter;
    begin
      Panel := AHost.FindFilePanel(APanelId);
      if Assigned(Panel) and (APath <> '') then
        Panel.Navigate(APath);
    end,
    UiText(ALanguage, 'panel.two_required', 'Swapping needs exactly two panels')));
  AActions.RegisterCommand(OpenInPeerCommandId, TOpenInPeerAction.Create(
    function(const ASource: string): string
    begin
      Result := ResolvePanelRole(ASource, AActivity.ActiveId, AHost.FilePanelIds);
    end,
    AHost.TryCursorEntry,
    procedure(const APanelId, APath: string)
    var
      Panel: TFilePanelPresenter;
    begin
      Panel := AHost.FindFilePanel(APanelId);
      if Assigned(Panel) and (APath <> '') then
        Panel.Navigate(APath);
    end,
    UiText(ALanguage, 'panel.folder_required', 'Put the cursor on a folder')));
end;

procedure RegisterFilePanels(AContext: TWorkspaceContext);
var
  Settings: TShellSettings;
  Navigate: IOperation<TFileLocation, TDirectoryContents>;
  Reader: IDirectoryReader;
  Opener: IFileOpen;
  OpenViewer: TFileViewerOpen;
  ContextMenu: ISystemContextMenu;
  Language: IUiLanguage;
  SettingsName: string;
  PluginHost: TPluginHost;
begin
  Language := AContext.Settings.Language;
  SettingsName := AContext.Profile.SettingsName;
  PluginHost := AContext.PluginHost;
  ContextMenu := nil;
  if AContext.Profile.Interactive then
    ContextMenu := TWindowsShellContextMenu.Create(AContext.ShellSettings);
  OpenViewer :=
    function(const ALocalPath, ADisplayPath: string; out AError: string): Boolean
    begin
      Result := OpenViewerFile(Language, SettingsName, ALocalPath, ADisplayPath,
        '', Default(TContentSearchOptions), False, PluginHost, AError);
    end;
  Settings := Default(TShellSettings);
  Settings.UiMode := suInteractive;
  Reader := TWFXDirectoryReader.Create(
    TArchiveAwareDirectoryReader.Create(TWindowsDirectoryReader.Create,
      AContext.ArchiveCatalog), AContext.PluginHost);
  Navigate := TOpenLocation.Create(Reader);
  Opener := TWFXFileOpener.Create(
    TArchiveAwareFileOpener.Create(
      TContentAwareFileOpener.Create(TShellFileOpener.Create(Settings),
        OpenViewer), AContext.ArchiveCatalog), AContext.PluginHost);
  AContext.Host.RegisterFrameType('files', TFilePanelFactory.Create(TDirectoryJobs.Create(Navigate),
    TWindowsLocationNavigator.Create(AContext.Profile.Aliases), Opener, AContext.Activity, TPath.GetHomePath, AContext.Profile.ViewStore,
    TFolderSizeJobs.Create(TMeasureFolder.Create(Reader)), AContext.Settings.Appearance, Language,
    TPanelNavigationIni.Create(AContext.ProfileFile('panel-navigation.ini')),
    TFileColumnWidthIni.Create(SettingsName), TFileMaskHistoryIni.Create(SettingsName),
    TFilterPresetsJson.Create(AContext.ProfileFile('filter-presets.json'),
      ProgramFile('presets\file-filters.json'),
      ProgramFile('presets\total-commander\file-filters')),
    AContext.Dispatcher, ContextMenu,
    TBranchDirectoryJobs.Create(TBranchLocation.Create(Reader))));
end;

procedure ConfigurePanels(AContext: TWorkspaceContext);
begin
  RegisterFilePanels(AContext);
  RegisterDriveBar(AContext.Host, AContext.ActivityObject, AContext.Settings.DriveTop,
    AContext.Settings.DriveBottom, AContext.Settings.Language);
  RegisterPanelCommands(AContext.Host, AContext.ActivityObject, AContext.Actions,
    AContext.Settings.Language);
  AContext.Host.RegisterSplit('horizontal', MakeHorizontalSplit);
  AContext.Host.RegisterSplit('vertical', MakeVerticalSplit);
end;

end.
