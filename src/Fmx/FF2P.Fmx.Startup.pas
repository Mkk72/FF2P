unit FF2P.Fmx.Startup;

interface

uses
  System.SysUtils,
  System.Classes,
  System.StrUtils,
  System.UITypes,
  System.IOUtils,
  Winapi.Windows,
  System.Rtti,
  FMX.Forms,
  FMX.DialogService,
  FMX.Platform,
  FMX.Platform.Win,
  FF2P.Core.Operations,
  FF2P.Core.CommandRegistry,
  FF2P.Core.FileCommandContext,
  FF2P.Core.FilePorts,
  FF2P.Core.FileSearch,
  FF2P.Core.Bookmarks,
  FF2P.Core.FileCommands,
  FF2P.Core.Archives,
  FF2P.Core.ArchiveFileSystem,
  FF2P.Core.Lister,
  FF2P.Presentation.Fonts,
  FF2P.Storage.SkinJson,
  FF2P.Storage.BookmarkJson,
  FF2P.Storage.SettingsIni,
  FF2P.Storage.TextFile,
  FF2P.Storage.WindowPlacement,
  FF2P.Presentation.WindowPlacement,
  FF2P.Presentation.TextEditor,
  FF2P.Storage.Profile,
  FF2P.Storage.SettingsSchema,
  FF2P.Storage.LanguageIni,
  FF2P.Storage.SearchTemplates,
  FF2P.Storage.FilterPresetsJson,
  FF2P.Presentation.Language,
  FF2P.Storage.AliasesJson,
  FF2P.Storage.FileViewJson,
  FF2P.Presentation.FileView,
  FF2P.Presentation.Settings,
  FF2P.Presentation.MultiRename,
  FF2P.Presentation.PathHistory,
  FF2P.Storage.MultiRenameTemplates,
  FF2P.Presentation.Bookmarks,
  FF2P.Presentation.Copy,
  FF2P.Presentation.JobManager,
  FF2P.Presentation.TransferConflicts,
  FF2P.Windows.Conflicts,
  FF2P.Fmx.FileConflictDialog,
  FF2P.Presentation.Search,
  FF2P.Presentation.CopyJobs,
  FF2P.Presentation.FilePanel,
  FF2P.Presentation.Workspace,
  FF2P.Presentation.Skin,
  FF2P.Presentation.SplitRatio,
  FF2P.Presentation.Drives,
  FF2P.Fmx.DriveBar,
  FF2P.Fmx.Files,
  FF2P.Presentation.FileDrag,
  FF2P.Presentation.Actions,
  FF2P.Presentation.Toolbar,
  FF2P.Storage.ToolbarJson,
  FF2P.Storage.ToolbarTcImport,
  FF2P.Windows.Toolbar,
  FF2P.Fmx.ActionBar,
  FF2P.Presentation.DirectoryJobs,
  FF2P.Windows.FileSources,
  FF2P.Windows.Paths,
  FF2P.Windows.ArchiveFileSystem,
  FF2P.Windows.ArchiveSearch,
  FF2P.Windows.ArchiveWrite,
  FF2P.Windows.Archives,
  FF2P.Windows.NetworkDrives,
  FF2P.Windows.Fonts,
  FF2P.Windows.PluginHost,
  FF2P.Windows.WinScp,
  FF2P.Windows.PluginFiles,
  FF2P.Windows.Everything,
  FF2P.Windows.Navigation,
  FF2P.Windows.ShellFiles,
  FF2P.Windows.ShellContextMenu,
  FF2P.Windows.FileCopy,
  FF2P.Windows.ExternalPrograms,
  FF2P.Presentation.ExternalPrograms,
  FF2P.Presentation.FileViewer,
  FF2P.Presentation.FileTextCopy,
  FF2P.Presentation.FileClipboard,
  FF2P.Core.FileClipboard,
  FF2P.Windows.NetworkPaths,
  FF2P.Presentation.PanelCommands,
  FF2P.Presentation.FileVerbs,
  FF2P.Presentation.ClipboardSave,
  FF2P.Windows.ClipboardFiles,
  FF2P.Windows.FileClipboard,
  FF2P.Fmx.ClipboardReader,
  FF2P.Presentation.CommandLine,
  FF2P.Windows.ShellSession,
  FF2P.Fmx.FrameHost,
  FF2P.Fmx.Factories,
  FF2P.Fmx.BookmarkFactory,
  FF2P.Fmx.BookmarkEditor,
  FF2P.Fmx.QuickFolders,
  FF2P.Fmx.CopyPanels,
  FF2P.Fmx.FileOperationDialog,
  FF2P.Fmx.SelectionMaskDialog,
  FF2P.Fmx.SearchDialog,
  FF2P.Fmx.ViewerForm,
  FF2P.Fmx.PluginViewerForm,
  FF2P.Fmx.PluginRequestForm,
  FF2P.Fmx.Main,
  FF2P.Fmx.QueuePanel,
  FF2P.Fmx.Smoke,
  FF2P.Smoke.Temp;

procedure RunApplication;

implementation

type
  TFmxPanelCommandTarget = class(TInterfacedObject, IPanelCommandTarget)
  private
    FHost: TFrameHost;
  public
    constructor Create(AHost: TFrameHost);
    function NavigateActive(const APath: string): Boolean;
    procedure RefreshActive;
  end;

constructor TFmxPanelCommandTarget.Create(AHost: TFrameHost);
begin
  inherited Create;
  FHost := AHost;
end;

function TFmxPanelCommandTarget.NavigateActive(const APath: string): Boolean;
var
  Frame: TFilePanelFrame;
  Panel: TFilePanelPresenter;
begin
  Result := False;
  if not Assigned(FHost) then
    Exit;
  Frame := FHost.ActiveFileFrame;
  if not Assigned(Frame) then
    Exit;
  Panel := FHost.FilePanelForList(Frame.DetailGrid);
  if not Assigned(Panel) then
    Exit;
  Panel.Navigate(APath);
  Result := True;
end;

procedure TFmxPanelCommandTarget.RefreshActive;
var
  Frame: TFilePanelFrame;
  Panel: TFilePanelPresenter;
begin
  if not Assigned(FHost) then
    Exit;
  Frame := FHost.ActiveFileFrame;
  if not Assigned(Frame) then
    Exit;
  Panel := FHost.FilePanelForList(Frame.DetailGrid);
  if Assigned(Panel) then
    Panel.Refresh;
end;

procedure RegisterFactories(AHost: TFrameHost; const AActivity: IPanelActivity;
  const ABookmarks: IBookmarks; const ANavigate, ANavigateDrive: TBookmarkNavigation;
  const AViewStore: IFileViewStore; const AActions: IActionDispatcher;
  const AAliases: IAliasTargets; const AQuickStore: TQuickBookmarkStoreFactory;
  const AToggleBookmarkEditor: TProc; const AMenuSettings: TBookmarkMenuSettings;
  const AAppearance: TFilePanelAppearance; ADriveTop, ADriveBottom: Integer;
  const ALanguage: IUiLanguage; const ANavigationStore: IPanelNavigationStore;
  const AColumnWidthStore: IFileColumnWidthStore; const AMaskHistory: IFileMaskHistory;
  const AFilterPresets: IFileFilterPresetStore; const AToolbarStore: IToolbarStore;
  const AToolbarDefaults: TToolbarDefaults; const AContextMenu: ISystemContextMenu;
  const AArchiveCatalog: IArchiveCatalog; APluginHost: TPluginHost;
  const AOpenImageViewer: TFileViewerOpen);
var
  Settings: TShellSettings;
  ToolbarRuns: array[TToolbarKind] of TToolbarRun;
  Navigate: IOperation<TFileLocation, TDirectoryContents>;
  Reader: IDirectoryReader;
  Opener: IFileOpen;
begin
  Settings := Default(TShellSettings);
  Settings.UiMode := suInteractive;
  Reader := TWFXDirectoryReader.Create(
    TArchiveAwareDirectoryReader.Create(TWindowsDirectoryReader.Create,
      AArchiveCatalog), APluginHost);
  Navigate := TOpenLocation.Create(Reader);
  Opener := TWFXFileOpener.Create(
    TArchiveAwareFileOpener.Create(
      TContentAwareFileOpener.Create(TShellFileOpener.Create(Settings),
        AOpenImageViewer), AArchiveCatalog), APluginHost);
  AHost.RegisterFrameType('files', TFilePanelFactory.Create(TDirectoryJobs.Create(Navigate),
    TWindowsLocationNavigator.Create(AAliases), Opener, AActivity, TPath.GetHomePath, AViewStore,
    TFolderSizeJobs.Create(TMeasureFolder.Create(Reader)), AAppearance, ALanguage, ANavigationStore,
    AColumnWidthStore, AMaskHistory, AFilterPresets, AActions, AContextMenu,
    TBranchDirectoryJobs.Create(TBranchLocation.Create(Reader))));
  AHost.RegisterFrameType('bookmarks.tree',
    TBookmarkTreeFactory.Create(ABookmarks, ANavigate, ALanguage));
  AHost.RegisterFrameType('bookmarks.bar', TBookmarkBarFactory.Create(ABookmarks,
    ANavigate, AToggleBookmarkEditor, AMenuSettings, ALanguage));
  AHost.RegisterFrameType('quickfolders.bar',
    TQuickFoldersFactory.Create(AQuickStore, ANavigate, ALanguage));
  AHost.RegisterFrameType('drives.bar', TDriveBarFactory.Create(TWindowsVolumeReader.Create,
    ANavigateDrive, ADriveTop, ADriveBottom, ALanguage,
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
  ToolbarRuns[tkProgram] := RunToolbarProgram;
  ToolbarRuns[tkWindows] := RunToolbarWindows;
  ToolbarRuns[tkFF2P] :=
    procedure(const AItem: TToolbarItem)
    var
      Command: TToolbarItem;
    begin
      Command := AItem;
      // A command may replace the skin or close the window that owns the toolbar.
      TThread.ForceQueue(nil,
        procedure
        begin
          if not Assigned(WorkspaceForm) then
            Exit;
          try
            WorkspaceForm.RunToolbarCommand(Command);
          except
            on Error: Exception do
              TDialogService.ShowMessage(Error.Message);
          end;
        end);
    end;
  AHost.RegisterFrameType('actions.bar', TActionBarFactory.Create(AActions,
    function: TArray<TSkinBinding>
    begin
      Result := AHost.Bindings;
    end, AToolbarStore,
    function: TArray<TToolbarChoice>
    begin
      Result := WindowsToolbarChoices + WorkspaceForm.ToolbarChoices;
    end,
    procedure(const AItem: TToolbarItem)
    begin
      ToolbarRuns[AItem.Kind](AItem);
    end, ALanguage, AToolbarDefaults));
  AHost.RegisterSplit('horizontal', MakeHorizontalSplit);
  AHost.RegisterSplit('vertical', MakeVerticalSplit);
end;

function BookmarkFileName: string;
begin
  Result := TPath.Combine(ApplicationProfileDirectory, 'bookmarks.json');
end;

function InitializeWindowsBookmarks(const ABookmarks: IBookmarks;
  const AProfileDirectory: string): string;
var
  Marker, Account, Documents, PublicDocuments: string;
begin
  Result := '';
  Marker := TPath.Combine(AProfileDirectory, '.windows-bookmarks-v1');
  if TFile.Exists(Marker) or (ABookmarks.LoadError <> '') then
    Exit;
  try
    WindowsDocumentPaths(Documents, PublicDocuments);
    Account := GetEnvironmentVariable('USERNAME');
    if Account = '' then
      Account := ExtractFileName(ExcludeTrailingPathDelimiter(GetEnvironmentVariable('USERPROFILE')));
    if Account = '' then
      raise EInOutError.Create('Cannot read the Windows account name');
    EnsureWindowsDocumentBookmarks(ABookmarks, Account, Documents, PublicDocuments);
    TFile.WriteAllBytes(Marker, nil);
  except
    on Error: Exception do
      Result := Error.Message;
  end;
end;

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

function OpenEditorFile(const ALanguage: IUiLanguage; const ASettingsName,
  ALocalPath, ADisplayPath: string; out AError: string): Boolean; forward;

procedure ConfigureCopy(AForm: TWorkspaceForm; AHost: TFrameHost; AActivity: TWorkspaceActivity;
  ASmoke: Boolean; const ASmokeRoot: string; const ALanguage: IUiLanguage;
  AActions: TCommandRegistry<TSkinBinding, TNoOutput>;
  ASmokeDriver: TFileOperationModalDriver; const AArchiveCatalog: IArchiveCatalog;
  APluginHost: TPluginHost; const ASettingsName: string);
var
  Settings: TShellSettings;
  MultiSettings: TShellSettings;
  Registry: TCommandRegistry<TFileCommandContext, TNoOutput>;
  Dispatcher: ICommandDispatcher<TFileCommandContext, TNoOutput>;
  Copy: TWorkspaceCopyPresenter;
  QueuePanel: TQueuePanelFrame;
  Spec: TFileCommandSpec;
  Prompt: IFileCommandPrompt;
  Frame: TFilePanelFrame;
  Clipboard: IFileClipboard;
  MultiExecutor: IMultiRenameExecutor;
  Templates: TArray<TMultiRenameTemplate>;
  VerbLauncher: IFileVerbLauncher;
  ArchiveWriter: TArchiveWriter;
  WFXCopy: TWFXFileCopy;
  WFXDelete: TWFXFileDelete;
begin
  Settings := Default(TShellSettings);
  Settings.MutationRoot := ASmokeRoot;
  if not ASmoke then
  begin
    Settings.UiMode := suInteractive;
    Settings.OwnerWindow := WindowHandleToPlatform(AForm.Handle).Wnd;
  end;
  VerbLauncher := TArchiveAwareFileVerbLauncher.Create(
    TShellFileVerbLauncher.Create(Settings), AArchiveCatalog);

  Registry := TCommandRegistry<TFileCommandContext, TNoOutput>.Create;
  Dispatcher := Registry;
  ArchiveWriter := TArchiveWriter.Create(
    TWindowsArchiveEngine.Create(ExtractFilePath(ParamStr(0))), AArchiveCatalog);
  WFXCopy := TWFXFileCopy.Create(TArchiveWriteFileCopy.Create(
    TArchiveAwareFileCopy.Create(
      TFileCopyRouter.Create(TShellFileOperations.Create(Settings),
        TCopyFileEx.Create(Settings)), AArchiveCatalog), ArchiveWriter), APluginHost);
  WFXDelete := TWFXFileDelete.Create(
    TArchiveWriteFileDelete.Create(TShellFileOperations.Create(Settings),
      ArchiveWriter), APluginHost);
  Registry.RegisterCommand(CopyFilesCommandId, TCopyFiles.Create(WFXCopy));
  Registry.RegisterCommand(MoveFilesCommandId, TMoveFiles.Create(
    TWFXFileMove.Create(TArchiveWriteFileMove.Create(
      TShellFileOperations.Create(Settings), ArchiveWriter), APluginHost,
      WFXCopy, WFXDelete)));
  Registry.RegisterCommand(DeleteFilesCommandId, TDeleteFiles.Create(WFXDelete));
  Registry.RegisterCommand(DeletePermanentCommandId, TDeleteFiles.Create(
    TWFXFileDelete.Create(TArchiveWriteFileDelete.Create(
      TShellFileOperations.Create(Settings), ArchiveWriter), APluginHost),
    ddPermanent));
  Registry.RegisterCommand(RenameFileCommandId, TRenameFile.Create(TShellFileOperations.Create(Settings)));
  Registry.RegisterCommand(CreateDirectoryCommandId, TCreateDirectory.Create(TShellFileOperations.Create(Settings)));
  Registry.RegisterCommand(CreateTextFileCommandId, TCreateTextFile.Create(TShellFileOperations.Create(Settings)));
  Registry.RegisterCommand(CreateShortcutCommandId, TCreateShortcut.Create(TShellFileOperations.Create(Settings)));
  Registry.RegisterCommand(ShowPropertiesCommandId, TShowProperties.Create(TShellFileOperations.Create(Settings)));
  Registry.RegisterCommand(SetAttributesCommandId, TSetAttributes.Create(TShellFileOperations.Create(Settings)));
  if Assigned(ASmokeDriver) then
    Prompt := TFileCommandPrompt.Create(AForm, ALanguage,
      function(ADialog: TFileOperationForm): TModalResult
      begin
        Result := ASmokeDriver.ShowDialog(ADialog);
      end, AHost.TryCursorEntry)
  else
    Prompt := TFileCommandPrompt.Create(AForm, ALanguage, nil, AHost.TryCursorEntry);
  Copy := TWorkspaceCopyPresenter.Create(AForm, TWorkspaceCopyPanels.Create(AHost, AActivity),
    TCopyJobs.Create(Dispatcher), Prompt, nil,
    TFileConflictPrompt.Create(Application.MainForm, ALanguage),
    TWindowsConflictMetadata.Create, ALanguage,
    procedure(APath: string)
    var
      ErrorText: string;
    begin
      if not OpenEditorFile(ALanguage, ASettingsName, APath, APath, ErrorText) then
        AForm.ShowCopyStatus(ErrorText)
      else if Assigned(ASmokeDriver) then
        ASmokeDriver.OpenedEditorPath := APath;
    end);
  AForm.ConfigureCopy(Copy);
  MultiSettings := Settings;
  MultiSettings.UiMode := suHeadless;
  MultiExecutor := TMultiRenameExecutor.Create(TShellFileOperations.Create(MultiSettings));
  Templates := LoadMultiRenameTemplates(TPath.Combine(ExtractFilePath(ParamStr(0)),
    'presets\total-commander\rename-patterns'));
  AForm.ConfigureMultiRename(MultiExecutor, Templates);
  QueuePanel := TQueuePanelFrame.Create(AForm);
  AForm.ConfigureQueuePanel(QueuePanel);
  QueuePanel.Attach(CreateQueueControl(Copy), ALanguage);
  for Frame in AHost.FileFrames do
  begin
    Frame.OnDropFiles :=
      procedure(const ARequest: TFileDragRequest; const ATargetPanelId: string;
        const ADestination: TFileLocation)
      begin
        Copy.DropFiles(ARequest, ATargetPanelId, ADestination);
      end;
    Frame.ConfigureInlineRename(
      procedure(const APanelId, ANewName: string)
      begin
        Copy.InvokeInlineRename(APanelId, ANewName);
      end);
  end;
  for Spec in FileCommandSpecs do
    AActions.RegisterCommand(Spec.Id, TBindingAction.Create(
    procedure(const ABinding: TSkinBinding)
    begin
      Copy.Invoke(ABinding);
    end));
  Clipboard := TWindowsFileClipboard.Create;
  AActions.RegisterCommand(ClipboardCopyCommandId, TFileClipboardCopyAction.Create(
    AHost.SelectedEntries, Clipboard, False,
    UiText(ALanguage, 'clipboard.no_entries', 'Select a file or folder'),
    UiText(ALanguage, 'clipboard.copied', 'Copied to clipboard: %d')));
  AActions.RegisterCommand(ClipboardCutCommandId, TFileClipboardCopyAction.Create(
    AHost.SelectedEntries, Clipboard, True,
    UiText(ALanguage, 'clipboard.no_entries', 'Select a file or folder'),
    UiText(ALanguage, 'clipboard.cut', 'Cut to clipboard: %d')));
  AActions.RegisterCommand(ClipboardPasteCommandId, TFileClipboardPasteAction.Create(
    Clipboard,
    function: string
    begin
      Result := AActivity.ActiveId;
    end,
    function: TFileLocation
    var
      Panel: TFilePanelPresenter;
    begin
      Panel := AHost.FindFilePanel(AActivity.ActiveId);
      if Assigned(Panel) then
        Result := Panel.CurrentLocation
      else
        Result := Default(TFileLocation);
    end,
    procedure(const ARequest: TFileDragRequest; const APanelId: string;
      const ADestination: TFileLocation)
    begin
      Copy.DropFiles(ARequest, APanelId, ADestination);
    end,
    UiText(ALanguage, 'clipboard.paste_empty', 'The clipboard has no files'),
    UiText(ALanguage, 'clipboard.pasted', 'Pasted: %d')));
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
  AActions.RegisterCommand(OpenWithCommandId, TFileVerbAction.Create(
    AHost.TryCursorEntry, VerbLauncher, 'openas',
    UiText(ALanguage, 'external.file_required', 'Place the cursor on a file')));
  AActions.RegisterCommand(RunAsCommandId, TFileVerbAction.Create(
    AHost.TryCursorEntry, VerbLauncher, 'runas',
    UiText(ALanguage, 'external.file_required', 'Place the cursor on a file')));
  AActions.RegisterCommand(RunAsUserCommandId, TFileVerbAction.Create(
    AHost.TryCursorEntry, VerbLauncher, 'runasuser',
    UiText(ALanguage, 'external.file_required', 'Place the cursor on a file')));
  AActions.RegisterCommand(BookmarksAddCurrentCommandId, TBindingAction.Create(
    procedure(const ABinding: TSkinBinding)
    begin
      AForm.AddActiveFolderToBookmarks;
    end));
end;

procedure WriteClipboardText(const AText: string);
var
  Clipboard: IFMXClipboardService;
begin
  if not TPlatformServices.Current.SupportsPlatformService(IFMXClipboardService, Clipboard) then
    raise Exception.Create('Clipboard is unavailable');
  Clipboard.SetClipboard(TValue.From<string>(AText));
end;

procedure ConfigureFileTextCopy(AHost: TFrameHost; AActions: TCommandRegistry<TSkinBinding, TNoOutput>;
  const ALanguage: IUiLanguage; const AWrite: TProc<string>);
var
  EmptyMessage, SuccessMessage: string;
begin
  EmptyMessage := UiText(ALanguage, 'clipboard.no_entries', 'Select a file or folder');
  SuccessMessage := UiText(ALanguage, 'clipboard.copied', 'Copied to clipboard: %d');
  AActions.RegisterCommand(CopyNamesCommandId,
    TFileTextAction.Create(FileTextLines(AHost.SelectedEntries, False), AWrite, EmptyMessage, SuccessMessage));
  AActions.RegisterCommand(CopyPathsCommandId,
    TFileTextAction.Create(FileTextLines(AHost.SelectedEntries, True), AWrite, EmptyMessage, SuccessMessage));
  AActions.RegisterCommand(CopyDirectoryPathCommandId,
    TFileTextAction.Create(DirectoryTextLines(AHost.DirectoryPath), AWrite,
      UiText(ALanguage, 'clipboard.no_directory', 'No folder is open in the requested panel'), SuccessMessage));
  AActions.RegisterCommand(CopyUncPathsCommandId,
    TFileTextAction.Create(FileUncLines(AHost.SelectedEntries, ToUncPath), AWrite,
      EmptyMessage, SuccessMessage));
  AActions.RegisterCommand(CopyDetailsCommandId,
    TFileTextAction.Create(
      function(const ASource: string): TArray<string>
      begin
        Result := FileDetailLines(AHost.SelectedEntries(ASource),
          [UiText(ALanguage, 'details.header.name', 'Name'),
           UiText(ALanguage, 'details.header.type', 'Type'),
           UiText(ALanguage, 'details.header.size', 'Size'),
           UiText(ALanguage, 'details.header.date', 'Date')], ALanguage);
      end, AWrite, EmptyMessage, SuccessMessage));
  AActions.RegisterCommand(CopyDetailsNoHeaderCommandId,
    TFileTextAction.Create(
      function(const ASource: string): TArray<string>
      begin
        Result := FileDetailLines(AHost.SelectedEntries(ASource), [], ALanguage);
      end, AWrite, EmptyMessage, SuccessMessage));
end;

procedure ConfigureViewerEditor(AViewer: TViewerForm; const ALanguage: IUiLanguage;
  const ASettingsName, ALocalPath, ADisplayPath: string);
var
  Setup: TViewerEditorSetup;
begin
  Setup := Default(TViewerEditorSetup);
  Setup.Store := TTextFileStore.Create;
  Setup.Display := LoadEditorDisplay(ASettingsName);
  Setup.Fonts := InstalledFontNames;
  // The local file is a temporary copy then: saving it would change nothing.
  if not SameText(ALocalPath, ADisplayPath) then
    Setup.LockedReason := UiText(ALanguage, 'editor.archive',
      'Files inside an archive open for viewing only');
  Setup.OnDisplayChanged :=
    procedure(ADisplay: TEditorDisplay)
    begin
      SaveEditorDisplay(ASettingsName, ADisplay);
    end;
  AViewer.ConfigureEditor(Setup);
end;

procedure ConfigureViewerWindow(AViewer: TViewerForm; const ASettingsName: string);
const
  Section = 'ViewerWindow';
var
  Setup: TViewerWindowSetup;
begin
  Setup.Placement := LoadWindowPlacement(ASettingsName, Section);
  Setup.OnChanged :=
    procedure(APlacement: TFormPlacement)
    begin
      SaveWindowPlacement(ASettingsName, Section, APlacement);
    end;
  AViewer.ConfigureWindow(Setup);
end;

function OpenEditorFile(const ALanguage: IUiLanguage; const ASettingsName,
  ALocalPath, ADisplayPath: string; out AError: string): Boolean;
var
  Viewer: TViewerForm;
begin
  AError := '';
  if ViewerFileKind(ALocalPath) <> vfkText then
  begin
    AError := UiText(ALanguage, 'editor.text_only', 'The built-in editor opens text files only');
    Exit(False);
  end;
  Viewer := TViewerForm.Create(Application);
  try
    Result := Viewer.Attach(ALanguage, ALocalPath, ADisplayPath);
    if Result then
    begin
      ConfigureViewerEditor(Viewer, ALanguage, ASettingsName, ALocalPath, ADisplayPath);
      ConfigureViewerWindow(Viewer, ASettingsName);
      Viewer.StartEditing;
      Viewer.Show;
      Viewer.ContentMemo.SetFocus;
      Viewer := nil;
    end
    else
      AError := Viewer.ErrorText;
  finally
    Viewer.Free;
  end;
end;

function OpenViewerFile(const ALanguage: IUiLanguage; const ASettingsName,
  ALocalPath, ADisplayPath, ASearchText: string;
  const ASearchOptions: TContentSearchOptions; AMatchCase: Boolean;
  APluginHost: TPluginHost;
  out AError: string): Boolean;
var
  Viewer: TViewerForm;
  PluginViewer: TPluginViewerForm;
  Plugin: TWLXPlugin;
  ViewerSettings: TExternalProgramSettings;
  Launcher: IExternalProgramLauncher;
  LaunchOutcome: TOperationOutcome;
  InternalError: string;
begin
  AError := '';
  Viewer := nil;
  InternalError := '';
  ViewerSettings := LoadExternalProgramSettings(ASettingsName);
  if Assigned(APluginHost) then
  begin
    Plugin := APluginHost.WLXForFile(ALocalPath);
    if Assigned(Plugin) then
    begin
      try
        PluginViewer := TPluginViewerForm.Create(Application);
        if PluginViewer.Attach(Plugin, ALocalPath, ExtractFileName(ALocalPath)) then
        begin
          PluginViewer.Show;
          Exit(True);
        end;
        PluginViewer.Free;
      except
        on Error: Exception do
          InternalError := Error.Message;
      end;
    end;
  end;
  if ViewerSettings.InternalViewer and IsInternalViewerSupported(ALocalPath) then
  begin
    try
      Viewer := TViewerForm.Create(Application);
      if Viewer.Attach(ALanguage, ALocalPath, ADisplayPath) then
      begin
        ConfigureViewerEditor(Viewer, ALanguage, ASettingsName, ALocalPath, ADisplayPath);
        ConfigureViewerWindow(Viewer, ASettingsName);
        if ASearchText <> '' then
          Viewer.SearchInitial(ASearchText, ASearchOptions, AMatchCase);
        Viewer.Show;
        Exit(True);
      end;
      InternalError := Viewer.ErrorText;
      Viewer.Free;
      Viewer := nil;
    except
      on Error: Exception do
      begin
        Viewer.Free;
        Viewer := nil;
        InternalError := Error.Message;
      end;
    end;
  end;
  Launcher := TWindowsExternalProgramLauncher.Create(ExtractFileDir(ParamStr(0)));
  LaunchOutcome := Launcher.Launch(ViewerSettings.Viewer, LocalLocation(ALocalPath));
  if LaunchOutcome.Status = osSucceeded then
    Exit(True);
  AError := LaunchOutcome.MessageText;
  if InternalError <> '' then
  begin
    if AError <> '' then
      AError := InternalError + '; ' + AError
    else
      AError := InternalError;
  end;
  Result := False;
end;

procedure ConfigureExternalPrograms(AForm: TWorkspaceForm; AHost: TFrameHost;
  AActions: TCommandRegistry<TSkinBinding, TNoOutput>; const ASettingsName: string;
  const ALanguage: IUiLanguage; const AArchiveCatalog: IArchiveCatalog;
  APluginHost: TPluginHost);
var
  Launcher: IExternalProgramLauncher;
  MessageText: string;
begin
  Launcher := TWindowsExternalProgramLauncher.Create(ExtractFileDir(ParamStr(0)));
  MessageText := UiText(ALanguage, 'external.file_required', 'Place the cursor on a file');
  AActions.RegisterCommand(ViewFileCommandId,
    TFileViewerAction.Create(AHost.TryCursorEntry, AArchiveCatalog,
      function(const ALocalPath, ADisplayPath: string;
        out AError: string): Boolean
      var
        Frame: TFilePanelFrame;
        Panel: TFilePanelPresenter;
        SearchText: string;
        SearchOptions: TContentSearchOptions;
        SearchMatchCase: Boolean;
      begin
        SearchText := '';
        SearchOptions := Default(TContentSearchOptions);
        SearchMatchCase := False;
        Frame := AHost.ActiveFileFrame;
        if Assigned(Frame) then
        begin
          Panel := AHost.FilePanelForList(Frame.DetailGrid);
          if Assigned(Panel) and Panel.SearchActive then
          begin
            SearchText := Panel.SearchText;
            SearchOptions := Panel.SearchContentOptions;
            SearchMatchCase := Panel.SearchMatchCase;
          end;
        end;
  Result := OpenViewerFile(ALanguage, ASettingsName, ALocalPath,
    ADisplayPath, SearchText, SearchOptions, SearchMatchCase, APluginHost, AError);
      end, MessageText));
  AActions.RegisterCommand(EditFileCommandId,
    TFileViewerAction.Create(AHost.TryCursorEntry, AArchiveCatalog,
      function(const ALocalPath, ADisplayPath: string; out AError: string): Boolean
      begin
        Result := OpenEditorFile(ALanguage, ASettingsName, ALocalPath, ADisplayPath, AError);
      end, MessageText));
  AActions.RegisterCommand(ViewExternalCommandId,
    TFileViewerAction.Create(AHost.TryCursorEntry, AArchiveCatalog,
      function(const ALocalPath, ADisplayPath: string; out AError: string): Boolean
      var
        Outcome: TOperationOutcome;
      begin
        Outcome := Launcher.Launch(LoadExternalProgramSettings(ASettingsName).Viewer,
          LocalLocation(ALocalPath));
        AError := Outcome.MessageText;
        Result := Outcome.Status = osSucceeded;
      end, MessageText));
  AActions.RegisterCommand(EditExternalCommandId,
    TExternalProgramAction.CreateDynamic(AHost.TryCursorEntry, Launcher,
      function: string
      var Viewer, Editor: string;
      begin
        LoadExternalProgramPaths(ASettingsName, Viewer, Editor);
        Result := Editor;
      end, MessageText));
  AForm.ConfigureActions(AActions);
  AForm.ConfirmClose := ConfirmOpenEditors;
end;

procedure ConfigureSearch(AForm: TWorkspaceForm; AHost: TFrameHost; AActivity: TWorkspaceActivity;
  const AAliases: IAliasTargets; const ALanguage: IUiLanguage; const AProfileDirectory,
  ASettingsName: string; const AArchiveCatalog: IArchiveCatalog;
  APluginHost: TPluginHost);
var
  Navigator: ILocationNavigator;
  Jobs: ISearchJobs;
  ProgramLauncher: IExternalProgramLauncher;
  NoFile: string;
  Templates: ISearchTemplateStore;
  History: ISearchHistoryStore;
  Language: IUiLanguage;
begin
  Navigator := TWindowsLocationNavigator.Create(AAliases);
  Jobs := TThreadSearchJobs.Create(TFileSearch.Create(
    TArchiveAwareDirectoryReader.Create(TWindowsDirectoryReader.Create, AArchiveCatalog),
    TArchiveAwareSearchText.Create(TWindowsSearchText.Create, AArchiveCatalog),
    TEverythingNameIndex.Create));
  Language := ALanguage;
  ProgramLauncher := TWindowsExternalProgramLauncher.Create(ExtractFileDir(ParamStr(0)));
  NoFile := UiText(Language, 'external.file_required', 'Place the cursor on a file');
  if AProfileDirectory <> '' then
  begin
    Templates := TBundledSearchTemplateStore.Create(
      TSearchTemplateIni.Create(TPath.Combine(AProfileDirectory, 'search-templates.ini')));
    History := TSearchHistoryIni.Create(TPath.Combine(AProfileDirectory, 'ff2p.ini'));
  end;
  AForm.ConfigureSearch(
    procedure(const ABinding: TSkinBinding)
    var
      Active, SourceId, TargetId: string;
      Panels: TArray<string>;
      Source, Target: TFilePanelPresenter;
      Dialog: TSearchForm;
      Cursor: TFileCursorSource;
      Selected: TFileEntry;
      Action: TModalResult;
      SelectedEntries: TArray<TFileEntry>;
      SelectedPaths: TArray<string>;
      Index: Integer;
      SearchText: string;
      SearchOptions: TContentSearchOptions;
      SearchMatchCase: Boolean;
    begin
      Active := AActivity.ActiveId;
      Panels := AHost.FilePanelIds;
      SourceId := ResolvePanelRole(ABinding.Source, Active, Panels);
      TargetId := ResolvePanelRole(ABinding.ResultTarget, Active, Panels);
      Source := AHost.FindFilePanel(SourceId);
      Target := AHost.FindFilePanel(TargetId);
      if not Assigned(Source) or not Assigned(Target) then
      begin
        AForm.ShowSkinError(UiText(Language, 'search.panels_required', 'Search requires a source and a result panel'));
        Exit;
      end;
      Dialog := TSearchForm.Create(AForm);
      try
        Dialog.Attach(Source.CurrentLocation.Path, Navigator, Jobs, Language, Templates,
          History, EverythingSearchAvailable, APluginHost);
        SelectedEntries := Source.SelectedEntries;
        if Length(SelectedEntries) > 0 then
        begin
          SetLength(SelectedPaths, Length(SelectedEntries));
          for Index := 0 to High(SelectedEntries) do
            SelectedPaths[Index] := SelectedEntries[Index].Location.Path;
          Dialog.SetSelectedPaths(SelectedPaths);
        end;
        Cursor :=
          function(const ASource: string; out AEntry: TFileEntry): Boolean
          begin
            Result := Dialog.TrySelectedResult(AEntry);
          end;
        Dialog.ConfigureResultActions(
          TExternalProgramAction.CreateDynamic(Cursor, ProgramLauncher,
            function: string
            var Viewer, Editor: string;
            begin
              LoadExternalProgramPaths(ASettingsName, Viewer, Editor);
              Result := Viewer;
            end, NoFile),
          TFileViewerAction.Create(Cursor, AArchiveCatalog,
            function(const ALocalPath, ADisplayPath: string; out AError: string): Boolean
            begin
              Result := OpenEditorFile(Language, ASettingsName, ALocalPath, ADisplayPath, AError);
            end, NoFile));
        Dialog.SetPreviewHandler(
          function(const AEntry: TFileEntry; const AText: string;
            const AOptions: TContentSearchOptions;
            AMatchCase: Boolean): TOperationOutcome
          var
            ErrorText: string;
          begin
            if OpenViewerFile(Language, ASettingsName, AEntry.Location.Path,
              AEntry.Location.Path, AText, AOptions, AMatchCase, APluginHost,
              ErrorText) then
              Result := TOperationOutcome.Create(osSucceeded)
            else
              Result := TOperationOutcome.Create(osFailed, ErrorText);
          end);
        Action := Dialog.ShowModal;
        if Action = mrOk then
        begin
          Dialog.GetSearchContext(SearchText, SearchOptions, SearchMatchCase);
          Target.ShowSearchResultsWithContext(Dialog.Results, SearchText,
            SearchOptions, SearchMatchCase);
          AHost.FocusFilePanel(TargetId);
        end
        else if (Action = mrRetry) and Dialog.TrySelectedResult(Selected) then
        begin
          Target.GoToFile(Selected.Location);
          AHost.FocusFilePanel(TargetId);
        end;
      finally
        Dialog.Free;
      end;
    end);
end;

procedure Start(ASmoke: Boolean; const ASmokeRoot: string = '');
var
  ActivityObject: TWorkspaceActivity;
  Activity: IPanelActivity;
  Host: TFrameHost;
  SkinDirectory, InitialSkin, ProfileDirectory, BookmarkInitError: string;
  SchemaError: string;
  SchemaResult: TSettingsMigrationResult;
  Bookmarks: IBookmarks;
  Navigate, NavigateDrive: TBookmarkNavigation;
  ViewStore: IFileViewStore;
  NavigationStore: IPanelNavigationStore;
  Actions: TCommandRegistry<TSkinBinding, TNoOutput>;
  ActionDispatcher: IActionDispatcher;
  Aliases: IAliasTargets;
  QuickStore: TQuickBookmarkStoreFactory;
  Editor: TBookmarkEditorFrame;
  ToggleEditor: TProc;
  MenuSettings: TBookmarkMenuSettings;
  SettingsName: string;
  SplitRatios: ISplitRatioStore;
  Language: IUiLanguage;
  Appearance: TFilePanelAppearance;
  AppearanceLight, AppearanceDark: TFilePanelAppearance;
  FileFormats: TFileFormatSettings;
  GeneralSettings: TGeneralSettings;
  FtpSettings: TFtpSettings;
  DirectoryHistory: TDirectoryHistorySettings;
  DirectoryWatch: TDirectoryWatchSettings;
  ArchiveSettings: TArchiveSettings;
  UiFonts: TUiFontSettings;
  UiFontsLight, UiFontsDark: TUiFontSettings;
  DriveTop, DriveBottom: Integer;
  SmokeDriver: TFileOperationModalDriver;
  ArchiveCatalog: IArchiveCatalog;
  PluginHost: TPluginHost;
  ArchiveExtension: string;
  ClipboardWriter: TProc<string>;
  ClipboardReader: IClipboardSaveReader;
  ClipboardFixture: TClipboardSmokeReader;
  SmokeClipboard: string;
  CommandLauncher: TCommandLauncher;
  ShellSettings: TShellSettings;
  SystemContextMenu: ISystemContextMenu;
  Existing: HWND;
  CommandShell, SmokeCommand, SmokeCommandDirectory: string;
  CommandConsole: IShellConsole;
  CommandTarget: IPanelCommandTarget;
  CommandExecutor: TPanelCommandExecutor;
  ShowCommandConsole: TProc;
begin
  if not ASmoke then
  begin
    GeneralSettings := LoadGeneralSettings(TPath.Combine(
      ApplicationProfileDirectory, 'ff2p.ini'));
    if GeneralSettings.SingleInstance then
    begin
      if CreateMutex(nil, False, 'Local\FF2P-SingleInstance') <> 0 then
        if GetLastError = ERROR_ALREADY_EXISTS then
        begin
          Existing := Winapi.Windows.FindWindow(nil, 'FF2P');
          if Existing <> 0 then
          begin
            ShowWindow(Existing, SW_RESTORE);
            SetForegroundWindow(Existing);
          end;
          Exit;
        end;
    end;
  end;
  Application.Initialize;
  Application.CreateForm(TWorkspaceForm, WorkspaceForm);
  Application.RealCreateForms;

  ActivityObject := TWorkspaceActivity.Create;
  Activity := ActivityObject;
  SchemaError := '';
  if ASmoke then
    SettingsName := TPath.Combine(ASmokeRoot, 'ff2p.ini')
  else
  begin
    ProfileDirectory := ExtractFileDir(BookmarkFileName);
    MigrateLegacyProfile(LegacyProfileDirectory, ProfileDirectory);
    SettingsName := TPath.Combine(ProfileDirectory, 'ff2p.ini');
    SchemaResult := EnsureSettingsSchema(ProfileDirectory);
    SchemaError := SchemaResult.Error;
  end;
  SplitRatios := TSplitRatioIni.Create(SettingsName);
  Host := TFrameHost.Create(WorkspaceForm.WorkspaceArea, Activity,
    function: string
    begin
      Result := ActivityObject.ActiveId;
    end, SplitRatios);
  WorkspaceForm.Configure(Host, TJsonSkinSource.Create);
  ActivityObject.OnChange :=
    procedure
    begin
      WorkspaceForm.RepaintPanels;
      WorkspaceForm.UpdateDriveBars;
    end;
  WorkspaceForm.ConfigureSession(TWorkspaceSessionIni.Create(
    TPath.Combine(ExtractFileDir(SettingsName), 'workspace-session.ini')));
  Navigate := BindLocation(Host, ActivityObject);
  NavigateDrive := BindDriveLocation(Host, ActivityObject);
  if ASmoke then
    Bookmarks := TBookmarkManager.Create(CreateSmokeBookmarkStore)
  else
  begin
    Bookmarks := TBookmarkManager.Create(TBookmarkJsonStore.Create(BookmarkFileName));
    BookmarkInitError := InitializeWindowsBookmarks(Bookmarks, ProfileDirectory);
    if (BookmarkInitError = '') and (SchemaError <> '') then
      BookmarkInitError := SchemaError;
    ViewStore := TFileViewJsonStore.Create(TPath.Combine(ProfileDirectory, 'views'));
  end;
  NavigationStore := TPanelNavigationIni.Create(TPath.Combine(ExtractFileDir(SettingsName), 'panel-navigation.ini'));
  Actions := TCommandRegistry<TSkinBinding, TNoOutput>.Create;
  ActionDispatcher := Actions;
  if ASmoke then
    Aliases := CreateSmokeAliasTargets
  else
    Aliases := TAliasJsonSource.Create(TPath.Combine(ExtractFileDir(BookmarkFileName), 'aliases.json'));
  QuickStore :=
    function(const AId: string): IBookmarkStore
    begin
      if ASmoke then
        Exit(CreateSmokeBookmarkStore);
      Result := TBookmarkJsonStore.Create(TPath.Combine(
        TPath.Combine(ProfileDirectory, 'quickfolders'), AId + '.json'));
    end;
  MenuSettings := DefaultBookmarkMenuSettings;
  Appearance := DefaultFilePanelAppearance;
  AppearanceLight := DefaultFilePanelAppearance;
  AppearanceDark := DarkFilePanelAppearance;
  FileFormats := DefaultFileFormatSettings;
  GeneralSettings := DefaultGeneralSettings;
  FtpSettings := DefaultFtpSettings;
  DirectoryHistory := DefaultDirectoryHistorySettings;
  DirectoryWatch := DefaultDirectoryWatchSettings;
  ArchiveSettings := DefaultArchiveSettings;
  UiFonts := DefaultUiFontSettings;
  UiFontsLight := DefaultUiFontSettings;
  UiFontsDark := DefaultUiFontSettings;
  DriveTop := 1;
  DriveBottom := 1;
  if not ASmoke then
  begin
    try
      MenuSettings := LoadBookmarkMenuSettings(SettingsName);
      Appearance := LoadFilePanelAppearance(SettingsName);
      AppearanceLight := LoadFilePanelAppearanceFor(SettingsName, False);
      AppearanceDark := LoadFilePanelAppearanceFor(SettingsName, True);
      FileFormats := LoadFileFormats(SettingsName);
      GeneralSettings := LoadGeneralSettings(SettingsName);
      FtpSettings := LoadFtpSettings(SettingsName);
      DirectoryHistory := LoadDirectoryHistorySettings(SettingsName);
      DirectoryWatch := LoadDirectoryWatchSettings(SettingsName);
      ArchiveSettings := LoadArchiveSettings(SettingsName);
      UiFonts := LoadUiFontSettings(SettingsName);
      UiFontsLight := LoadUiFontSettingsFor(SettingsName, False);
      UiFontsDark := LoadUiFontSettingsFor(SettingsName, True);
      if Appearance.DarkTheme then
        UiFonts := UiFontsDark
      else
        UiFonts := UiFontsLight;
      LoadDrivePadding(SettingsName, DriveTop, DriveBottom);
      Language := LoadUiLanguage(TPath.Combine(ExtractFilePath(ParamStr(0)), 'languages'),
        LoadUiLanguageCode(SettingsName));
    except
      on Error: Exception do
        if BookmarkInitError = '' then
          BookmarkInitError := Error.Message;
    end;
  end;
  WorkspaceForm.ApplyLanguage(Language);
  WorkspaceForm.SetBookmarkMenuSettings(MenuSettings);
  WorkspaceForm.SetAppearances(AppearanceLight, AppearanceDark,
    Appearance.DarkTheme);
  WorkspaceForm.SetFormatSettings(FileFormats);
  WorkspaceForm.SetGeneralSettings(GeneralSettings);
  WorkspaceForm.SetFtpSettings(FtpSettings);
  WinScpConfiguredPath := FtpSettings.WinScpPath;
  WinScpDefaultProtocol := FtpSettings.DefaultProtocol;
  WorkspaceForm.SetDirectoryHistorySettings(DirectoryHistory);
  if ASmoke then
    DirectoryWatch.Enabled := False;
  WorkspaceForm.SetDirectoryWatchSettings(DirectoryWatch);
  WorkspaceForm.SetArchiveSettings(ArchiveSettings);
  ArchiveCatalog := TWindowsArchiveCatalog.Create(ExtractFilePath(ParamStr(0)),
    ArchiveSettings);
  PluginHost := TPluginHost.Create(ExtractFilePath(ParamStr(0)));
  PluginHost.Discover;
  RegisterGlobalPluginHost(PluginHost);
  RegisterPluginRequestUI(TPluginRequestUI.Create);
  for ArchiveExtension in PluginHost.ArchiveExtensions do
    RegisterArchiveExtension(ArchiveExtension);
  ArchiveCatalog := TPluginArchiveCatalog.Create(PluginHost, ArchiveCatalog);
  WorkspaceForm.SetUiFontSettingsThemes(UiFontsLight, UiFontsDark,
    Appearance.DarkTheme);
  SmokeDriver := nil;
  SelectionMaskDialogEnabled := not ASmoke;
  if ASmoke then
    SmokeDriver := TFileOperationModalDriver.Create(WorkspaceForm);
  SystemContextMenu := nil;
  if not ASmoke then
  begin
    ShellSettings := Default(TShellSettings);
    ShellSettings.UiMode := suInteractive;
    ShellSettings.OwnerWindow := WindowHandleToPlatform(WorkspaceForm.Handle).Wnd;
    SystemContextMenu := TWindowsShellContextMenu.Create(ShellSettings);
  end;
  ConfigureCopy(WorkspaceForm, Host, ActivityObject, ASmoke, ASmokeRoot, Language,
    Actions, SmokeDriver, ArchiveCatalog, PluginHost, SettingsName);
  ToggleEditor :=
    procedure
    begin
      WorkspaceForm.ToggleBookmarkEditor;
    end;
  Editor := TBookmarkEditorFrame.Create(WorkspaceForm);
  Editor.Attach(Bookmarks, ToggleEditor, MenuSettings, Appearance, Language,
    SplitRatios, 'bookmark-editor');
  WorkspaceForm.ConfigureBookmarkEditor(Editor,
    procedure
    begin
      Editor.Reset;
    end);
  RegisterFactories(Host, Activity, Bookmarks, Navigate, NavigateDrive, ViewStore, ActionDispatcher, Aliases,
    QuickStore, ToggleEditor, MenuSettings, Appearance, DriveTop, DriveBottom, Language, NavigationStore,
    TFileColumnWidthIni.Create(SettingsName), TFileMaskHistoryIni.Create(SettingsName),
    TFilterPresetsJson.Create(TPath.Combine(ExtractFileDir(SettingsName), 'filter-presets.json'),
      TPath.Combine(ExtractFilePath(ParamStr(0)), 'presets\file-filters.json'),
      TPath.Combine(ExtractFilePath(ParamStr(0)), 'presets\total-commander\file-filters')),
    TToolbarJson.Create(TPath.Combine(ExtractFileDir(SettingsName), 'toolbars')),
    function: TArray<TToolbarItem>
    begin
      Result := nil;
      if not ASmoke then
        Result := ReadCommanderToolbars(TPath.Combine(GetEnvironmentVariable('ProgramFiles(x86)'), 'Total Commander'));
    end, SystemContextMenu, ArchiveCatalog, PluginHost,
    function(const ALocalPath, ADisplayPath: string; out AError: string): Boolean
    begin
      Result := OpenViewerFile(Language, SettingsName, ALocalPath, ADisplayPath,
        '', Default(TContentSearchOptions), False, PluginHost, AError);
    end);
  ConfigureSearch(WorkspaceForm, Host, ActivityObject, Aliases, Language, ProfileDirectory,
    SettingsName, ArchiveCatalog, PluginHost);
  ConfigureExternalPrograms(WorkspaceForm, Host, Actions, SettingsName, Language,
    ArchiveCatalog, PluginHost);
  if ASmoke then
    ClipboardWriter :=
      procedure(AText: string)
      begin
        SmokeClipboard := AText;
      end
  else
    ClipboardWriter :=
      procedure(AText: string)
      begin
        WriteClipboardText(AText);
      end;
  ConfigureFileTextCopy(Host, Actions, Language, ClipboardWriter);
  ClipboardFixture := nil;
  if ASmoke then
  begin
    ClipboardFixture := TClipboardSmokeReader.Create;
    ClipboardReader := ClipboardFixture;
  end
  else
    ClipboardReader := TFmxClipboardReader.Create;
  Actions.RegisterCommand(SaveClipboardCommandId, TSaveClipboardAction.Create(Host.DirectoryPath,
    ClipboardReader, TWindowsClipboardFileWriter.Create,
    function: TDateTime
    begin
      if ASmoke then
        Result := EncodeDate(2026, 12, 13) + EncodeTime(14, 25, 37, 0)
      else
        Result := Now;
    end,
    UiText(Language, 'clipboard.no_directory', 'No folder is open in the requested panel'),
    UiText(Language, 'clipboard.save_empty', 'The clipboard has no text or image to save'),
    UiText(Language, 'clipboard.saved_file', 'Saved: %s')));
  if ASmoke then
    CommandLauncher :=
      function(const ACommand, ADirectory: string): TOperationOutcome
      begin
        SmokeCommand := ACommand;
        SmokeCommandDirectory := ADirectory;
        Result := TOperationOutcome.Create(osSucceeded);
      end
  else
  begin
    CommandShell := ResolvePowerShellExecutable(
      LoadCommandShell(SettingsName));
    CommandConsole := TPowerShellConsole.Create(CommandShell);
    CommandTarget := TFmxPanelCommandTarget.Create(Host);
    CommandExecutor := TPanelCommandExecutor.Create(CommandTarget, CommandConsole);
    CommandLauncher :=
      function(const ACommand, ADirectory: string): TOperationOutcome
      begin
        Result := CommandExecutor.Execute(ACommand, ADirectory);
      end;
  end;
  ShowCommandConsole := nil;
  if Assigned(CommandExecutor) then
    ShowCommandConsole :=
      procedure
      begin
        CommandExecutor.ShowShellWindow;
      end;
  WorkspaceForm.ConfigureCommandLine(TCommandLineHistoryIni.Create(SettingsName),
    CommandLauncher, ShowCommandConsole);
  SkinDirectory := TPath.Combine(ExtractFilePath(ParamStr(0)), 'skins');
  WorkspaceForm.ConfigureMenuPaths(SkinDirectory, ExtractFileDir(SettingsName));
  WorkspaceForm.SetWorkspaceBars(LoadWorkspaceBars(SettingsName));

  if ASmoke then
  begin
    try
      RunFmxSmoke(WorkspaceForm, Host, ActivityObject, SkinDirectory);
      RunBookmarkEditorSmoke(WorkspaceForm, Host, Bookmarks);
      RunBookmarkFmxSmoke(WorkspaceForm, Host, ActivityObject, Bookmarks, Navigate);
      RunCopyFmxSmoke(WorkspaceForm, Host, SkinDirectory, ASmokeRoot, Bookmarks, Navigate, SmokeDriver);
      RunSelectionFmxSmoke(WorkspaceForm, Host, ActivityObject, SkinDirectory, ASmokeRoot);
      RunFileTextCopySmoke(WorkspaceForm, Host, SkinDirectory, ASmokeRoot,
        function: string
        begin
          Result := SmokeClipboard;
        end);
      RunClipboardSaveSmoke(WorkspaceForm, Host, ASmokeRoot, ClipboardFixture);
      RunContextMenuSmoke(WorkspaceForm, Host, ASmokeRoot);
      RunArchiveBrowseSmoke(WorkspaceForm, Host, ASmokeRoot);
      RunViewerFormSmoke(WorkspaceForm, ASmokeRoot);
      RunToolbarSmoke(WorkspaceForm, SkinDirectory, ASmokeRoot);
      RunWorkspaceSessionSmoke(WorkspaceForm, Host, SkinDirectory, ASmokeRoot);
      RunCommandLineSmoke(WorkspaceForm, Host, SkinDirectory, ASmokeRoot,
        function: string
        begin
          Result := SmokeCommand;
        end,
        function: string
        begin
          Result := SmokeCommandDirectory;
        end);
      RunDriveListSmoke(WorkspaceForm, Host, ActivityObject, ASmokeRoot);
    finally
      FreeAndNil(WorkspaceForm);
    end;
    Exit;
  end;

  if not FindCmdLineSwitch('skin', InitialSkin, True) then
    InitialSkin := '';
  if WorkspaceForm.RestoreWorkspace(TPath.Combine(SkinDirectory, 'commander.json'), InitialSkin) and
    (BookmarkInitError <> '') then
    WorkspaceForm.ShowSkinError(BookmarkInitError);
  WorkspaceForm.SetUiFontSettingsThemes(UiFontsLight, UiFontsDark,
    Appearance.DarkTheme);
  Application.Run;
  FreeAndNil(CommandExecutor);
  CommandTarget := nil;
  CommandConsole := nil;
end;

procedure RunApplication;
var
  SmokeRoot: string;
begin
  if not FindCmdLineSwitch('smoke', True) and not SameText(ParamStr(1), '--smoke') then
  begin
    Start(False);
    Exit;
  end;

  try
    SmokeRoot := CreateSmokeRoot('FMX');
    try
      Start(True, SmokeRoot);
    finally
      RemoveSmokeRoot(SmokeRoot);
    end;
  except
    on Error: Exception do
    begin
      WriteSmokeLine(Error.ClassName + ': ' + Error.Message);
      ExitCode := 1;
    end;
  end;
end;

end.
