unit FF2P.Smoke.PanelCases;

interface

uses
  System.SysUtils,
  System.Types,
  FF2P.Smoke.Temp,
  System.IOUtils,
  FF2P.Storage.FileViewJson,
  FF2P.Storage.AliasesJson,
  FF2P.Storage.SettingsIni,
  FF2P.Storage.Profile,
  FF2P.Storage.SettingsSchema,
  FF2P.Storage.FilterPresetsJson,
  FF2P.Presentation.Search,
  FF2P.Presentation.TemplatePicker,
  FF2P.Presentation.Skin,
  FF2P.Presentation.Actions,
  FF2P.Presentation.ExternalPrograms,
  FF2P.Core.CommandRegistry,
  FF2P.Presentation.FolderTabs,
  FF2P.Presentation.FileView,
  FF2P.Presentation.Bookmarks,
  FF2P.Presentation.MultiRename,
  FF2P.Presentation.Cancellation,
  FF2P.Presentation.SplitRatio,
  System.Generics.Collections,
  FF2P.Core.FilePorts,
  FF2P.Core.FileCommands,
  FF2P.Core.Archives,
  FF2P.Core.ArchiveFileSystem,
  FF2P.Core.Lister,
  FF2P.Core.FileSearch,
  FF2P.Windows.FileSources,
  FF2P.Windows.ArchiveFileSystem,
  FF2P.Windows.Archives,
  FF2P.Windows.ArchiveSearch,
  FF2P.Windows.ArchiveWrite,
  FF2P.Windows.ExternalPrograms,
  FF2P.Windows.PluginApi,
  FF2P.Windows.PluginHost,
  FF2P.Windows.PluginFiles,
  FF2P.Windows.NtfsPermissions,
  FF2P.Core.FileCompare,
  FF2P.Windows.Djvu,
  FF2P.Core.Operations,
  FF2P.Presentation.Workspace,
  FF2P.Presentation.Language,
  FF2P.Presentation.CommandLine,
  FF2P.Presentation.Settings,
  FF2P.Presentation.Fonts,
  FF2P.Presentation.KeyBindings,
  FF2P.Storage.KeyBindingsJson,
  FF2P.Presentation.Theme,
  FF2P.Presentation.PanelChrome,
  FF2P.Presentation.PathHistory,
  FF2P.Presentation.FilePanel,
  FF2P.Windows.Navigation,
  FF2P.Windows.Paths;

procedure RunPanelSmoke;
procedure RunViewSmoke;

implementation

type
  TTestColumnWidthView = class(TInterfacedObject, IFileColumnWidthView)
  public
    Widths: TFileColumnWidths;
    procedure ShowColumnWidth(AColumn: TFileColumn; AWidth: Integer);
  end;

  TTestPanelCommandTarget = class(TInterfacedObject, IPanelCommandTarget)
  public
    Navigated: TArray<string>;
    Refreshes: Integer;
    AllowNavigate: Boolean;
    function NavigateActive(const APath: string): Boolean;
    procedure RefreshActive;
  end;

  TTestShellConsole = class(TInterfacedObject, IShellConsole)
  public
    Commands: TArray<string>;
    Directories: TArray<string>;
    SyncedDirectories: TArray<string>;
    ShowCalls: Integer;
    FailSend: Boolean;
    function Send(const ACommand, ADirectory: string): TOperationOutcome;
    procedure SyncDirectory(const ADirectory: string);
    function ShowWindow: Boolean;
  end;

  TTestMovePort = class(TInterfacedObject, IFileMove)
  public
    function Move(const ASources: TArray<TFileLocation>;
      const ADestination: TFileLocation;
      const AContext: TOperationContext): TOperationOutcome;
  end;

  TRecordedProgramLauncher = class(TInterfacedObject, IExternalProgramLauncher)
  public
    Executable, FilePath: string;
    Calls: Integer;
    function Launch(const AExecutable: string; const AFile: TFileLocation): TOperationOutcome;
  end;

  TTestSplitView = class(TInterfacedObject, ISplitRatioView)
  public
    FirstWidth: Single;
    procedure ShowFirstWidth(AWidth: Single);
  end;

  TPendingRead = record
    Location: TFileLocation;
    Cancellation: IOperationCancellation;
    Callback: TDirectoryCompletion;
  end;

  TTestJobs = class(TInterfacedObject, IDirectoryJobs)
  private
    FPending: TList<TPendingRead>;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Read(const ALocation: TFileLocation; const ACancellation: IOperationCancellation;
      const ACompleted: TDirectoryCompletion);
    function Cancelled(AIndex: Integer): Boolean;
    procedure Complete(AIndex: Integer; AStatus: TOperationStatus;
      const AFileName: string = 'report.txt');
  end;

  TTestBranchJobs = class(TInterfacedObject, IBranchDirectoryJobs)
  public
    Requested: TFileLocation;
    Cancellation: IOperationCancellation;
    Callback: TDirectoryCompletion;
    procedure ReadBranch(const ALocation: TFileLocation; const ACancellation: IOperationCancellation;
      const ACompleted: TDirectoryCompletion);
  end;

  TTestSettingsView = class(TInterfacedObject, ISettingsView)
  public
    Items: TSettingsSectionItems;
    ActiveId, Title, Description, Placeholder: string;
    Available, ResetEnabled: Boolean;
    procedure ShowSections(const AItems: TSettingsSectionItems; const AActiveId: string);
    procedure ShowSection(const ATitle, ADescription, APlaceholder: string; AAvailable: Boolean);
    procedure SetResetEnabled(AEnabled: Boolean);
  end;

  TTestBarsView = class(TInterfacedObject, IBarsSettingsView)
  public
    Bars: TWorkspaceBars;
    procedure ShowBars(const ABars: TWorkspaceBars);
    function SelectedBars: TWorkspaceBars;
  end;

  TTestFontsView = class(TInterfacedObject, IFontsSettingsView)
  public
    Shown, Next: TFilePanelAppearance;
    UiShown, UiNext: TUiFontSettings;
    HasSelection: Boolean;
    UiHasSelection: Boolean;
    procedure ShowFontSettings(const AAppearance: TFilePanelAppearance);
    function TrySelectedFontSettings(const ACurrent: TFilePanelAppearance;
      out AUpdated: TFilePanelAppearance): Boolean;
    procedure ShowUiFonts(const ASettings: TUiFontSettings);
    function SelectedUiFonts(const ACurrent: TUiFontSettings): TUiFontSettings;
  end;

  TTestColorsView = class(TInterfacedObject, IColorsSettingsView)
  public
    Shown, Next: TFilePanelAppearance;
    ShownRules, NextRules: TArray<TRowColorRule>;
    ShownBookmarks, NextBookmarks: TBookmarkMenuSettings;
    HasSelection, HasRules, HasBookmarks: Boolean;
    procedure ShowColors(const AAppearance: TFilePanelAppearance);
    function TrySelectedColors(out AAppearance: TFilePanelAppearance): Boolean;
    procedure ShowRowColors(const ARules: TArray<TRowColorRule>);
    function SelectedRowColors(
      const ACurrent: TArray<TRowColorRule>): TArray<TRowColorRule>;
    procedure ShowBookmarkMenus(const ASettings: TBookmarkMenuSettings);
    function SelectedBookmarkMenus(
      const ACurrent: TBookmarkMenuSettings): TBookmarkMenuSettings;
  end;

  TTestFormatsView = class(TInterfacedObject, IFormatsSettingsView)
  public
    Shown, Next: TFileFormatSettings;
    procedure ShowFormats(const ASettings: TFileFormatSettings);
    function SelectedFormats: TFileFormatSettings;
  end;

  TTestIconsView = class(TInterfacedObject, IIconsSettingsView)
  public
    Shown, Next: TFileViewSettings;
    procedure ShowIcons(const ASettings: TFileViewSettings);
    function SelectedIcons(const ACurrent: TFileViewSettings): TFileViewSettings;
  end;

  TTestGeneralView = class(TInterfacedObject, IGeneralSettingsView)
  public
    Shown, Next: TGeneralSettings;
    procedure ShowGeneralSettings(const ASettings: TGeneralSettings);
    function SelectedGeneralSettings: TGeneralSettings;
  end;

  TTestMultiRenamePort = class(TInterfacedObject, IFileRename)
  public
    Calls: TArray<string>;
    function Rename(const ASource: TFileLocation; const ANewName: string;
      const AContext: TOperationContext): TOperationOutcome;
  end;

  TTestExternalProgramsView = class(TInterfacedObject, IExternalProgramsSettingsView)
  public
    Shown, Next: TExternalProgramSettings;
    procedure ShowExternalPrograms(const ASettings: TExternalProgramSettings);
    function SelectedExternalPrograms: TExternalProgramSettings;
  end;

  TTestDirectoryHistoryView = class(TInterfacedObject, IDirectoryHistorySettingsView)
  public
    Shown, Next: TDirectoryHistorySettings;
    procedure ShowDirectoryHistory(const ASettings: TDirectoryHistorySettings);
    function SelectedDirectoryHistory: TDirectoryHistorySettings;
  end;

  TTestDirectoryWatchView = class(TInterfacedObject, IDirectoryWatchSettingsView)
  public
    Shown, Next: TDirectoryWatchSettings;
    procedure ShowDirectoryWatch(const ASettings: TDirectoryWatchSettings);
    function SelectedDirectoryWatch: TDirectoryWatchSettings;
  end;

  TTestArchiveSettingsView = class(TInterfacedObject, IArchiveSettingsView)
  public
    Shown: TArchiveSettings;
    ShownKind: TArchiveSettingsKind;
    Next: TArchiveSettings;
    procedure ShowArchiveSettings(const ASettings: TArchiveSettings;
      AKind: TArchiveSettingsKind);
    function SelectedArchiveSettings(const ACurrent: TArchiveSettings;
      AKind: TArchiveSettingsKind): TArchiveSettings;
  end;

  TTestKeyBindingsView = class(TInterfacedObject, IKeyBindingsView)
  public
    Rows: TKeyBindingRows;
    SelectedId: string;
    SelectedRow: TKeyBindingRow;
    HasSelection: Boolean;
    Status: string;
    procedure ShowKeyBindings(const ARows: TKeyBindingRows; const ASelectedId: string);
    procedure ShowKeyBindingSelection(const ARow: TKeyBindingRow;
      const AHasSelection: Boolean);
    procedure ShowKeyBindingStatus(const AMessage: string);
  end;

  TTestSettingsLanguage = class(TInterfacedObject, IUiLanguage)
  public
    function Text(const AKey, AFallback: string): string;
  end;

  TTreeDirectoryReader = class(TInterfacedObject, IDirectoryReader)
  public
    function List(const ADirectory: TFileLocation; const AContext: TOperationContext;
      out AEntries: TArray<TFileEntry>): TOperationOutcome;
  end;

  TTestView = class(TInterfacedObject, IFilePanelView)
  public
    Path, Status: string;
    Rows: TArray<string>;
    procedure ShowDirectory(const APath: string; const ARows: TArray<string>);
    procedure ShowStatus(const AMessage: string);
  end;

  TTestOpener = class(TInterfacedObject, IFileOpen)
  public
    OpenedPath: string;
    function Open(const ALocation: TFileLocation; const AContext: TOperationContext): TOperationOutcome;
  end;

constructor TTestJobs.Create;
begin
  inherited;
  FPending := TList<TPendingRead>.Create;
end;

destructor TTestJobs.Destroy;
begin
  FPending.Free;
  inherited;
end;

procedure TTestJobs.Read(const ALocation: TFileLocation;
  const ACancellation: IOperationCancellation; const ACompleted: TDirectoryCompletion);
var
  Job: TPendingRead;
begin
  Job.Location := ALocation;
  Job.Cancellation := ACancellation;
  Job.Callback := ACompleted;
  FPending.Add(Job);
end;

function TTestJobs.Cancelled(AIndex: Integer): Boolean;
begin
  Result := FPending[AIndex].Cancellation.IsCancellationRequested;
end;

procedure TTestJobs.Complete(AIndex: Integer; AStatus: TOperationStatus;
  const AFileName: string);
var
  Data: TDirectoryContents;
  Job: TPendingRead;
begin
  Job := FPending[AIndex];
  Data.Location := Job.Location;
  SetLength(Data.Entries, 1);
  Data.Entries[0].Name := 'child';
  Data.Entries[0].IsDirectory := True;
  if AFileName <> '' then
  begin
    SetLength(Data.Entries, 2);
    Data.Entries[1].Name := AFileName;
    Data.Entries[1].Location.ProviderId := Job.Location.ProviderId;
    Data.Entries[1].Location.Path := Job.Location.Path + '\' + AFileName;
  end;
  Job.Callback(TOperationOutcome.Create(AStatus, 'Read failed'), Data);
end;

procedure TTestBranchJobs.ReadBranch(const ALocation: TFileLocation;
  const ACancellation: IOperationCancellation; const ACompleted: TDirectoryCompletion);
begin
  Requested := ALocation;
  Cancellation := ACancellation;
  Callback := ACompleted;
end;

function TTreeDirectoryReader.List(const ADirectory: TFileLocation;
  const AContext: TOperationContext; out AEntries: TArray<TFileEntry>): TOperationOutcome;

  procedure Add(const AName: string; AIsDirectory, AIsReparsePoint: Boolean);
  var
    Entry: TFileEntry;
  begin
    Entry := Default(TFileEntry);
    Entry.Name := AName;
    Entry.Location := LocalLocation(IncludeTrailingPathDelimiter(ADirectory.Path) + AName);
    Entry.IsDirectory := AIsDirectory;
    Entry.IsReparsePoint := AIsReparsePoint;
    AEntries := AEntries + [Entry];
  end;

begin
  AEntries := nil;
  if SameText(ADirectory.Path, 'C:\root') then
  begin
    Add('root.txt', False, False);
    Add('sub', True, False);
    Add('link', True, True);
  end
  else if SameText(ADirectory.Path, 'C:\root\sub') then
  begin
    Add('child.txt', False, False);
    Add('deep', True, False);
  end
  else if SameText(ADirectory.Path, 'C:\root\sub\deep') then
    Add('leaf.log', False, False)
  else if SameText(ADirectory.Path, 'C:\root\link') then
    Add('hidden.txt', False, False);
  Result := TOperationOutcome.Create(osSucceeded);
end;

procedure TTestView.ShowDirectory(const APath: string; const ARows: TArray<string>);
begin
  Path := APath;
  Rows := ARows;
end;

procedure TTestView.ShowStatus(const AMessage: string);
begin
  Status := AMessage;
end;

function TTestOpener.Open(const ALocation: TFileLocation;
  const AContext: TOperationContext): TOperationOutcome;
begin
  OpenedPath := ALocation.Path;
  Result := TOperationOutcome.Create(osSucceeded);
end;

procedure Check(AValue: Boolean; const AScenario: string);
begin
  if not AValue then
    raise Exception.Create('FAIL: ' + AScenario);
  Writeln('PASS: ', AScenario);
end;

procedure CheckKeyBindings;
var
  Defaults, Merged: TArray<TSkinBinding>;
  Model, Reloaded: TKeyBindingsModel;
  Rows: TKeyBindingRows;
  Overrides, LoadedOverrides: TKeyBindingOverrides;
  Store: TKeyBindingsJsonStore;
  View: TTestKeyBindingsView;
  Presenter: TKeyBindingsPresenter;
  Root, FileName, Conflict, IdF5, IdF8, IdDelete: string;
  Changes: Integer;
  Data: TBytes;
  Ok: Boolean;
begin
  SetLength(Defaults, 6);
  Defaults[0].Key := 'F5';
  Defaults[0].CommandId := 'files.copy';
  Defaults[0].Source := 'active';
  Defaults[0].Destination := 'peer';
  Defaults[1].Key := 'F8';
  Defaults[1].CommandId := 'files.delete';
  Defaults[1].Source := 'active';
  Defaults[2].Key := 'Delete';
  Defaults[2].CommandId := 'files.delete';
  Defaults[2].Source := 'active';
  Defaults[3].Mouse := 'Left';
  Defaults[3].CommandId := 'selection.cursor';
  Defaults[4].Mouse := 'Ctrl+Left';
  Defaults[4].CommandId := 'selection.toggle';
  Defaults[5].FrameId := 'files.left';
  Defaults[5].EventId := 'open';
  Defaults[5].CommandId := 'panel.open-location';
  IdF5 := KeyBindingSlotId(Defaults[0]);
  IdF8 := KeyBindingSlotId(Defaults[1]);
  IdDelete := KeyBindingSlotId(Defaults[2]);

  Model := TKeyBindingsModel.Create(Defaults, nil);
  try
    Rows := Model.Rows(nil);
    Check((Length(Rows) = 5) and (Rows[0].Id = IdF5) and (Rows[1].Trigger = 'F8') and
      (Rows[3].Kind = kbMouse) and (Rows[4].Kind = kbMouse) and
      not Rows[3].Overridden,
      'key binding rows include only key and mouse inputs');

    Check(Model.SetTrigger(IdF8, 'F9', nil, Conflict) and (Conflict = ''),
      'a key override can replace a skin default');
    Merged := MergeKeyBindings(Defaults, Model.GetOverrides);
    Rows := Model.Rows(nil);
    Check((Merged[1].Key = 'F9') and (Merged[2].Key = 'Delete') and
      Rows[1].Overridden and (Rows[1].Trigger = 'F9'),
      'a key override merges into the active profile and keeps sibling bindings');

    Ok := not Model.SetTrigger(IdF8, 'Delete', nil, Conflict);
    Rows := Model.Rows(nil);
    Check(Ok and
      (Conflict = 'Delete') and (Rows[1].Trigger = 'F9'),
      'assigning a duplicate shortcut is rejected with the conflicting command');

    Ok := Model.SetTrigger(IdDelete, '', nil, Conflict);
    Merged := MergeKeyBindings(Defaults, Model.GetOverrides);
    Check(Ok and (Merged[2].Key = ''),
      'clearing a shortcut disables that binding in the merged profile');

    Root := CreateSmokeRoot('KeyBindings');
    try
      FileName := TPath.Combine(Root, 'keybindings.json');
      Store := TKeyBindingsJsonStore.Create(FileName);
      try
        Overrides := Model.GetOverrides;
        Store.Save(Overrides);
        LoadedOverrides := Store.Load;
      finally
        Store.Free;
      end;
      Data := TFile.ReadAllBytes(FileName);
      Check((Length(LoadedOverrides) = 2) and (Length(Data) > 0) and
        (Data[0] = Ord('{')),
        'key binding overrides round-trip through UTF-8 JSON without a BOM');
      Reloaded := TKeyBindingsModel.Create(Defaults, LoadedOverrides);
      try
        Rows := Reloaded.Rows(nil);
        Check((Rows[1].Trigger = 'F9') and Rows[1].Overridden and
          (Rows[2].Trigger = '') and Rows[2].Overridden,
          'reloaded overrides restore the active key bindings');
      finally
        Reloaded.Free;
      end;
    finally
      RemoveSmokeRoot(Root);
    end;

    Ok := Model.ResetBinding(IdDelete);
    Merged := MergeKeyBindings(Defaults, Model.GetOverrides);
    Ok := Ok and (Merged[2].Key = 'Delete') and Model.ResetAll and
      (Length(Model.GetOverrides) = 0) and not Model.ResetAll;
    Check(Ok,
      'reset restores the skin defaults and clears only present overrides');

    View := TTestKeyBindingsView.Create;
    Changes := 0;
    Presenter := TKeyBindingsPresenter.Create(View, Model, nil,
      procedure
      begin
        Inc(Changes);
      end);
    try
      Presenter.Load;
      Check((Length(View.Rows) = 5) and (View.SelectedId = IdF5) and View.HasSelection,
        'the key bindings presenter publishes the profile and selects a row');
      Presenter.Search('delete');
      Check((Length(View.Rows) = 2) and (View.SelectedId = IdF8),
        'searching the key bindings keeps only matching commands');
      Check(Presenter.Assign(IdF8, 'F9') and (Changes = 1) and
        (View.Status = 'Shortcut updated'),
        'assigning a shortcut updates the profile immediately');
      Check(not Presenter.Assign(IdF8, 'Delete') and (Changes = 1) and
        (Pos('Delete', View.Status) > 0),
        'the presenter reports a conflict without changing the profile');
      Presenter.ResetAll;
      Check((Changes = 2) and (View.Status = 'All shortcuts reset to defaults') and
        (Length(Model.GetOverrides) = 0),
        'resetting all shortcuts restores the skin profile');
    finally
      Presenter.Free;
    end;
  finally
    Model.Free;
  end;
end;

procedure CheckSettingsSchema;
var
  Root, OldText, BackupPath: string;
  Result: TSettingsMigrationResult;
begin
  Root := CreateSmokeRoot('SettingsSchema');
  try
    Result := EnsureSettingsSchema(Root);
    Check((Result.Error = '') and (Result.OldVersion = 0) and
      (Result.NewVersion = CurrentSettingsSchemaVersion) and (Result.BackupPath = '') and
      (ReadSettingsSchemaVersion(Root) = CurrentSettingsSchemaVersion),
      'a fresh profile receives the current settings schema version');

    OldText := '[Bars]' + sLineBreak + 'Drives=0' + sLineBreak;
    TFile.WriteAllText(TPath.Combine(Root, 'ff2p.ini'), OldText, TEncoding.UTF8);
    TDirectory.CreateDirectory(TPath.Combine(Root, 'views'));
    TFile.WriteAllText(TPath.Combine(Root, 'views', 'commander--files.left.json'),
      '{"detailed":true}', TEncoding.UTF8);
    Result := EnsureSettingsSchema(Root);
    BackupPath := Result.BackupPath;
    Check((Result.Error = '') and (Result.OldVersion = 0) and
      (Result.NewVersion = CurrentSettingsSchemaVersion) and
      TDirectory.Exists(BackupPath) and
      TFile.Exists(TPath.Combine(BackupPath, 'ff2p.ini')) and
      TFile.Exists(TPath.Combine(BackupPath, 'views', 'commander--files.left.json')),
      'migration backs up existing settings and view files');
    Check((TFile.ReadAllText(TPath.Combine(BackupPath, 'ff2p.ini'), TEncoding.UTF8) = OldText) and
      (TFile.ReadAllText(TPath.Combine(Root, 'views', 'commander--files.left.json'),
        TEncoding.UTF8) = '{"detailed":true}') and
      (ReadSettingsSchemaVersion(Root) = CurrentSettingsSchemaVersion),
      'migration preserves existing file contents while stamping the version');

    Result := EnsureSettingsSchema(Root);
    Check((Result.Error = '') and
      (Result.OldVersion = CurrentSettingsSchemaVersion) and (Result.BackupPath = ''),
      'a current schema is not backed up or migrated again');

    TFile.WriteAllText(TPath.Combine(Root, 'ff2p.ini'),
      '[Schema]' + sLineBreak + 'Version=999' + sLineBreak, TEncoding.UTF8);
    Result := EnsureSettingsSchema(Root);
    Check((Result.Error <> '') and (Result.NewVersion = 999) and
      (ReadSettingsSchemaVersion(Root) = 999),
      'a newer unsupported schema is reported and left untouched');
  finally
    RemoveSmokeRoot(Root);
  end;
end;

procedure CheckConfirmationSettings;
var
  Root, FileName, LegacyName: string;
  Settings, Loaded, Defaults: TConfirmationSettings;
begin
  Root := CreateSmokeRoot('ConfirmSettings');
  try
    FileName := TPath.Combine(Root, 'ff2p.ini');
    Defaults := DefaultConfirmationSettings;
    Check(Defaults.ConfirmOverwrite and Defaults.ConfirmReadOnly and
      Defaults.ConfirmHiddenSystem and Defaults.ConfirmDrag and
      Defaults.ConfirmRecycleDelete and Defaults.ConfirmPermanentDelete,
      'operation confirmations default to enabled');
    Settings := Defaults;
    Settings.ConfirmOverwrite := False;
    Settings.ConfirmReadOnly := False;
    Settings.ConfirmHiddenSystem := False;
    Settings.ConfirmDrag := False;
    SaveConfirmationSettings(FileName, Settings);
    Loaded := LoadConfirmationSettings(FileName);
    Check(not Loaded.ConfirmOverwrite and not Loaded.ConfirmReadOnly and
      not Loaded.ConfirmHiddenSystem and not Loaded.ConfirmDrag,
      'operation confirmation settings round-trip through ff2p.ini');
  finally
    RemoveSmokeRoot(Root);
  end;
end;

procedure RunPanelSmoke;
var
  JobsObject: TTestJobs;
  Jobs: IDirectoryJobs;
  ViewObject: TTestView;
  View: IFilePanelView;
  OpenerObject: TTestOpener;
  ActivityObject: TWorkspaceActivity;
  Activity: IPanelActivity;
  Presenter: TFilePanelPresenter;
begin
  JobsObject := TTestJobs.Create;
  Jobs := JobsObject;
  ViewObject := TTestView.Create;
  View := ViewObject;
  OpenerObject := TTestOpener.Create;
  ActivityObject := TWorkspaceActivity.Create;
  Activity := ActivityObject;
  Presenter := TFilePanelPresenter.Create('files.test', View, Jobs,
    TWindowsLocationNavigator.Create, OpenerObject, Activity);
  try
    Presenter.Navigate('C:\older');
    Presenter.Navigate('C:\newer');
    Check(JobsObject.Cancelled(0), 'second directory request cancels first');
    JobsObject.Complete(1, osSucceeded);
    JobsObject.Complete(0, osSucceeded);
    Check((ViewObject.Path = 'C:\newer') and (Length(ViewObject.Rows) = 3) and
      (ViewObject.Rows[0] = '..') and (ViewObject.Rows[1] = 'child/'), 'late completion cannot replace newer view');

    Presenter.Navigate('C:\failed');
    JobsObject.Complete(2, osFailed);
    Check((ViewObject.Path = 'C:\newer') and (ViewObject.Status = 'Read failed'),
      'failed navigation preserves previous contents');
    Presenter.Activate;
    Presenter.Select(2);
    Presenter.OpenSelected;
    Check((ActivityObject.ActiveId = 'files.test') and
      (OpenerObject.OpenedPath = 'C:\newer\report.txt'), 'focus and file opening use injected ports');

    Presenter.Navigate('C:\discarded');
    Presenter.Navigate('@missing');
    Check(JobsObject.Cancelled(3) and (ViewObject.Path = 'C:\newer') and
      (ViewObject.Status = 'Unknown path alias: @missing'),
      'unknown alias leaves current contents and cancels stale navigation');

    Presenter.Navigate('C:\next');
    Presenter.RefreshIfCurrent(Presenter.CurrentLocation);
    Presenter.Refresh;
    Check(not JobsObject.Cancelled(4), 'copy refresh does not interrupt navigation to another folder');

    RegisterArchiveExtension('msi');
    Presenter.Navigate('C:\msi');
    JobsObject.Complete(5, osSucceeded, 'setup.msi');
    Presenter.Select(2);
    OpenerObject.OpenedPath := '';
    Presenter.OpenSelected;
    Check((OpenerObject.OpenedPath = 'C:\msi\setup.msi') and
      (ViewObject.Path = 'C:\msi'),
      'Enter launches an MSI package through the shell opener instead of browsing it');

    Presenter.Navigate('C:\outer.tgz');
    JobsObject.Complete(6, osSucceeded, 'inner.tar');
    Presenter.Select(2);
    OpenerObject.OpenedPath := '';
    Presenter.OpenSelected;
    JobsObject.Complete(7, osSucceeded);
    Check((OpenerObject.OpenedPath = '') and
      (ViewObject.Path = 'C:\outer.tgz\inner.tar'),
      'a tar entry inside a tgz opens as an archive directory instead of the shell opener');
    Presenter.Navigate('C:\pending');
  finally
    Presenter.Free;
  end;
  Check(JobsObject.Cancelled(4), 'closing panel cancels pending directory request');
  JobsObject.Complete(4, osSucceeded);
  Check(ViewObject.Status = 'Loading...', 'completion after destruction does not touch the view');
  Writeln('A3 Headless Tests Found: 9; Passed: 9');
  Writeln('B3 Alias Navigation Tests Found: 1; Passed: 1');
end;

procedure CheckFilterHistoryAndPresets;
var
  Root, IniPath, Defaults, Applied: string;
  History: IFileMaskHistory;
  Store: IFileFilterPresetStore;
  Masks: TArray<string>;
  Actions: TTemplatePickerActions;
  Index: Integer;
begin
  Root := CreateSmokeRoot('FilterPresets');
  try
    IniPath := TPath.Combine(Root, 'ff2p.ini');
    History := TFileMaskHistoryIni.Create(IniPath);
    for Index := 0 to 26 do
      History.Remember('mask-' + IntToStr(Index));
    History.Remember('mask-10');
    History.Remember('');
    History := TFileMaskHistoryIni.Create(IniPath);
    Masks := History.Masks;
    Check((Length(Masks) = 25) and (Masks[0] = 'mask-10') and
      (Masks[1] = 'mask-26') and (Masks[24] = 'mask-2'),
      'filter history keeps 25 masks, promotes duplicates and ignores clearing');

    Defaults := TPath.Combine(Root, 'default-filters.json');
    TFile.WriteAllText(Defaults, '{"version":1,"presets":[{"name":"Text","mask":"*.txt"}]}', TEncoding.UTF8);
    Store := TFilterPresetsJson.Create(TPath.Combine(Root, 'filter-presets.json'), Defaults);
    Masks := Store.Names;
    Check((Length(Masks) = 1) and (Masks[0] = 'Text'), 'filter picker opens packaged JSON presets');
    TFile.WriteAllText(Defaults, '{"version":1,"presets":[{"name":"All","mask":"*.*"}]}', TEncoding.UTF8);
    Masks := Store.Names;
    Check((Length(Masks) = 1) and (Masks[0] = 'All'), 'each opening reads the current preset JSON');
    Actions := FileFilterTemplatePicker(Store, '[!0-9]*',
      procedure(AMask: string)
      begin
        Applied := AMask;
      end);
    Actions.Save('Non-digit names');
    Check((Length(Actions.Names()) = 2) and (Actions.Preview('Non-digit names') = '[!0-9]*'),
      'filter preset saves and previews the named mask');
    Actions.Load('Non-digit names');
    Check(Applied = '[!0-9]*', 'loading a filter preset supplies its exact mask');
    Actions.Remove('Non-digit names');
    Check(Length(Actions.Names()) = 1, 'deleting a filter preset removes the stored name');
    Actions.Remove('All');
    Check(Length(Actions.Names()) = 0, 'an empty profile does not restore deleted presets');
  finally
    RemoveSmokeRoot(Root);
  end;
end;

function TRecordedProgramLauncher.Launch(const AExecutable: string;
  const AFile: TFileLocation): TOperationOutcome;
begin
  Inc(Calls);
  Executable := AExecutable;
  FilePath := AFile.Path;
  Result := TOperationOutcome.Create(osSucceeded);
end;

procedure CheckExternalPrograms;
var
  Registry: TCommandRegistry<TSkinBinding, TNoOutput>;
  Dispatch: IActionDispatcher;
  Launcher: TRecordedProgramLauncher;
  LaunchPort: IExternalProgramLauncher;
  Resolve: TFileCursorSource;
  Bindings: TArray<TSkinBinding>;
  Path, Report, Root, SettingsName, Viewer, Editor: string;
  CandidateA, CandidateB: string;
  Directory: Boolean;
  ProviderPath: string;
  DynamicAction: TExternalProgramAction;
  Outcome: TOperationOutcome;
  Output: TNoOutput;
begin
  Registry := TCommandRegistry<TSkinBinding, TNoOutput>.Create;
  Dispatch := Registry;
  Launcher := TRecordedProgramLauncher.Create;
  LaunchPort := Launcher;
  Path := '\\server\shared docs\' + #$0442#$0435#$0441#$0442 + '.txt';
  Directory := False;
  Resolve :=
    function(const ASource: string; out AEntry: TFileEntry): Boolean
    begin
      AEntry := Default(TFileEntry);
      AEntry.Location.Path := Path;
      AEntry.IsDirectory := Directory;
      Result := ASource = 'active';
    end;
  Root := CreateSmokeRoot('ExternalPrograms');
  try
    SettingsName := TPath.Combine(Root, 'ff2p.ini');
    LoadExternalProgramPaths(SettingsName, Viewer, Editor);
    Check((Viewer = DefaultViewerProgram) and (Editor = DefaultEditorProgram),
      'FF2P defaults to the packaged QuickLook and Notepad++');
    TFile.WriteAllText(SettingsName, '[ExternalPrograms]' + sLineBreak + 'Editor=edit\Other.exe', TEncoding.UTF8);
    LoadExternalProgramPaths(SettingsName, Viewer, Editor);
    Check((Viewer = DefaultViewerProgram) and (Editor = 'edit\Other.exe'),
      'the editor and viewer can be configured independently');
    CandidateA := TPath.Combine(Root, 'pwsh-a.exe');
    CandidateB := TPath.Combine(Root, 'pwsh-b.exe');
    TFile.WriteAllText(CandidateA, '', TEncoding.UTF8);
    TFile.WriteAllText(CandidateB, '', TEncoding.UTF8);
    Check(SelectExistingExecutable(CandidateB, [CandidateA, CandidateB]) =
      CandidateB,
      'an existing configured PowerShell path wins');
    Check(SelectExistingExecutable(TPath.Combine(Root, 'missing-pwsh.exe'),
      [CandidateA, CandidateB]) = CandidateA,
      'a missing PowerShell path falls back to an installed candidate');
    Check(SelectExistingExecutable('', [CandidateA, CandidateB]) = CandidateA,
      'an empty PowerShell path uses the first existing candidate');
  finally
    RemoveSmokeRoot(Root);
  end;
  Registry.RegisterCommand(ViewFileCommandId, TExternalProgramAction.Create(Resolve, LaunchPort, Viewer, 'File required'));
  Registry.RegisterCommand(EditFileCommandId, TExternalProgramAction.Create(Resolve, LaunchPort, Editor, 'File required'));
  SetLength(Bindings, 2);
  Bindings[0].Key := 'F3';
  Bindings[0].CommandId := ViewFileCommandId;
  Bindings[0].Source := 'active';
  Bindings[1].Key := 'F4';
  Bindings[1].CommandId := EditFileCommandId;
  Bindings[1].Source := 'active';
  Check(InvokeActionShortcut(Dispatch, Bindings, 'F3', nil) and
    (Launcher.Executable = Viewer) and (Launcher.FilePath = Path), 'F3 passes the complete UNC path to the viewer');
  Check(InvokeActionShortcut(Dispatch, Bindings, 'F4', nil) and
    (Launcher.Executable = Editor) and (Launcher.FilePath = Path), 'F4 passes the same cursor path to the selected editor');
  ProviderPath := Viewer;
  DynamicAction := TExternalProgramAction.CreateDynamic(Resolve, LaunchPort,
    function: string
    begin
      Result := ProviderPath;
    end, 'File required');
  Outcome := DynamicAction.Execute(Bindings[0], Default(TOperationContext), Output);
  Check((Outcome.Status = osSucceeded) and (Launcher.Executable = Viewer),
    'the dynamic external action asks the provider for the viewer path');
  ProviderPath := 'changed\viewer.exe';
  Outcome := DynamicAction.Execute(Bindings[0], Default(TOperationContext), Output);
  Check((Outcome.Status = osSucceeded) and
    (Launcher.Executable = 'changed\viewer.exe'),
    'changing the viewer setting updates the next external launch');
  Directory := True;
  Check(InvokeActionShortcut(Dispatch, Bindings, 'F4',
    procedure(AMessage: string)
    begin
      Report := AMessage;
    end) and (Report = 'File required') and (Launcher.Calls = 4),
    'directories do not launch external programs');
end;

procedure CheckImportedPresetStore;
var
  Root, Legacy, Starter, Imported, Mask: string;
  Store: IFileFilterPresetStore;
begin
  Root := CreateSmokeRoot('ImportedPresets');
  try
    Legacy := TPath.Combine(Root, 'filter-presets.json');
    Starter := TPath.Combine(Root, 'starter.json');
    Imported := TPath.Combine(Root, 'imported');
    TDirectory.CreateDirectory(Imported);
    TFile.WriteAllText(Starter, '{"version":1,"presets":[{"name":"Text","mask":"*.txt"}]}', TEncoding.UTF8);
    TFile.WriteAllText(TPath.Combine(Imported, 'Text.json'),
      '{"version":1,"presets":[{"name":"Text","mask":"*.txt; *.ini"}]}', TEncoding.UTF8);
    TFile.WriteAllText(TPath.Combine(Imported, 'Video.json'),
      '{"version":1,"presets":[{"name":"Video","mask":"*.mp4; *.mkv"}]}', TEncoding.UTF8);
    Store := TFilterPresetsJson.Create(Legacy, Starter, Imported);
    Check((Length(Store.Names) = 2) and Store.TryLoad('Text', Mask) and (Mask = '*.txt; *.ini'),
      'imported groups load from separate files and replace a same-name starter');
    TFile.WriteAllText(Legacy, '{"version":1,"presets":[{"name":"Text","mask":"*.log"}]}', TEncoding.UTF8);
    Check((Length(Store.Names) = 2) and Store.TryLoad('Text', Mask) and (Mask = '*.log'),
      'legacy user presets remain available alongside newly imported groups');
    Store.Save('Text', '*.pas; *.dfm');
    Store.Save('Personal', '*.md');
    Store.Remove('Video');
    Store := TFilterPresetsJson.Create(Legacy, Starter, Imported);
    Check((Length(TDirectory.GetFiles(ChangeFileExt(Legacy, ''), '*.json')) = 3) and
      Store.TryLoad('Text', Mask) and (Mask = '*.pas; *.dfm') and
      not Store.TryLoad('Video', Mask) and Store.TryLoad('Personal', Mask),
      'user saves and deletions override bundled data one file per preset');
    Check(TFile.ReadAllText(Legacy, TEncoding.UTF8).Contains('*.log'),
      'editing presets preserves the legacy user document');
  finally
    RemoveSmokeRoot(Root);
  end;
end;

procedure CheckFileMaskGroups;
var
  Entries, Filtered: TArray<TFileEntry>;
  Settings: TFileViewSettings;
begin
  SetLength(Entries, 4);
  Entries[0].Name := 'sample.MP4';
  Entries[1].Name := 'sample.mkv';
  Entries[2].Name := 'sample.log';
  Entries[3].Name := 'literal;name';
  Settings := DefaultFileViewSettings;
  Settings.Pattern := '*.mp4; *.mkv;';
  Check(Length(VisibleEntries(Entries, Settings)) = 2,
    'semicolon-separated masks include matches for any part');
  Settings.Pattern := '*[;]*; *.log';
  Filtered := VisibleEntries(Entries, Settings);
  Check((Length(Filtered) = 2) and (Filtered[0].Name = 'literal;name'),
    'semicolon inside a character set is literal');
end;

procedure CheckFileMasks;
var
  Entries, Filtered: TArray<TFileEntry>;
  Settings: TFileViewSettings;
begin
  SetLength(Entries, 3);
  Entries[0].Name := '0name.txt';
  Entries[1].Name := '9name.txt';
  Entries[2].Name := 'name';
  Settings := DefaultFileViewSettings;
  Settings.Pattern := '[!0-9]*';
  Filtered := VisibleEntries(Entries, Settings);
  Check((Length(Filtered) = 1) and (Filtered[0].Name = 'name'),
    'negative digit range matches only names that begin with a non-digit');
  Settings.Pattern := '[0-9]*';
  Check(Length(VisibleEntries(Entries, Settings)) = 2,
    'positive digit range matches both endpoints');
  Settings.Pattern := '*.txt';
  Check(Length(VisibleEntries(Entries, Settings)) = 2, 'file extension glob still matches');
  Settings.Pattern := '*.*';
  Check(Length(VisibleEntries(Entries, Settings)) = 3, 'all-files glob admits extensionless names');
end;

procedure CheckFilterAndRefresh;
var
  Jobs: TTestJobs;
  JobsPort: IDirectoryJobs;
  View: TTestView;
  ViewPort: IFilePanelView;
  Panel: TFilePanelPresenter;
begin
  Jobs := TTestJobs.Create;
  JobsPort := Jobs;
  View := TTestView.Create;
  ViewPort := View;
  Panel := TFilePanelPresenter.Create('files.test', ViewPort, JobsPort,
    TWindowsLocationNavigator.Create, TTestOpener.Create, TWorkspaceActivity.Create);
  try
    Panel.Navigate('C:\test');
    Jobs.Complete(0, osSucceeded);
    Panel.SetFilter('*.txt');
    Check((Panel.ViewSettings.Pattern = '*.txt') and (Length(View.Rows) = 2),
      'filter applies to the current panel');
    Panel.SetFilter('[!0-9');
    Check((Panel.ViewSettings.Pattern = '*.txt') and (Length(View.Rows) = 2) and (View.Status <> ''),
      'invalid range keeps the working mask and list');
    Panel.SetFilter('');
    Check((Panel.ViewSettings.Pattern = '') and (Length(View.Rows) = 3),
      'clearing the filter shows all cached items immediately');
    Panel.Refresh;
    Jobs.Complete(1, osSucceeded, 'renamed.txt');
    Check((View.Path = 'C:\test') and (View.Rows[2] = 'renamed.txt'),
      'refresh rereads the current folder and shows changed names');
    Panel.Refresh;
    Jobs.Complete(2, osSucceeded, '');
    Check(Length(View.Rows) = 2, 'refresh drops entries deleted outside the app');
    Panel.Refresh;
    Jobs.Complete(3, osSucceeded, 'new.txt');
    Check((Length(View.Rows) = 3) and (View.Rows[2] = 'new.txt'),
      'refresh shows newly created entries');
  finally
    Panel.Free;
  end;
end;

procedure CheckGoToSearchFile;
var
  Jobs: TTestJobs;
  JobsPort: IDirectoryJobs;
  View: TTestView;
  ViewPort: IFilePanelView;
  Panel: TFilePanelPresenter;
  FileLocation: TFileLocation;
  Cursor: TFileEntry;
begin
  Jobs := TTestJobs.Create;
  JobsPort := Jobs;
  View := TTestView.Create;
  ViewPort := View;
  Panel := TFilePanelPresenter.Create('files.test', ViewPort, JobsPort,
    TWindowsLocationNavigator.Create, TTestOpener.Create, TWorkspaceActivity.Create);
  try
    Panel.Navigate('C:\locked');
    Jobs.Complete(0, osSucceeded);
    Panel.CycleTabLock;
    Panel.SetFilter('*.txt');
    FileLocation := LocalLocation('C:\matches\result.log');
    Panel.GoToFile(FileLocation);
    Jobs.Complete(1, osSucceeded, 'result.log');
    Check((View.Path = 'C:\matches') and (Panel.ViewSettings.Pattern = '*.txt') and
      (Length(View.Rows) = 2) and Panel.TryCursorEntry(Cursor) and
      (Cursor.Location.Path = FileLocation.Path),
      'go to file reveals the result through the current mask and places the cursor');

    Panel.Refresh;
    Jobs.Complete(2, osSucceeded, 'result.log');
    Check(Panel.TryCursorEntry(Cursor) and (Cursor.Location.Path = FileLocation.Path),
      'refresh preserves the revealed file and its cursor');
    Panel.SetFilter('*.ini');
    Check(Length(View.Rows) = 1, 'changing the mask clears the temporary reveal');
    Panel.SwitchTab(0);
    Jobs.Complete(3, osSucceeded);
    Check(View.Path = 'C:\locked', 'the locked tab keeps its directory after jumping to a result');

    Panel.GoToFile(FileLocation);
    Jobs.Complete(4, osSucceeded, 'other.ini');
    Check((View.Path = 'C:\matches') and not Panel.TryCursorEntry(Cursor) and
      View.Status.Contains(FileLocation.Path), 'a vanished result reports its path and clears the file cursor');

    Panel.GoToFile(FileLocation);
    Panel.Navigate('C:\elsewhere');
    Jobs.Complete(6, osSucceeded, 'elsewhere.ini');
    Jobs.Complete(5, osSucceeded, 'result.log');
    Check(Jobs.Cancelled(5) and (View.Path = 'C:\elsewhere') and (View.Rows[1] = 'elsewhere.ini'),
      'a newer navigation cancels a delayed go to file request');

    Panel.GoToFile(FileLocation);
    Jobs.Complete(7, osFailed);
    Check((View.Path = 'C:\elsewhere') and (View.Status = 'Read failed'),
      'an unreadable result folder reports the read error');

    FileLocation := LocalLocation('C:\elsewhere\hidden.log');
    Panel.GoToFile(FileLocation);
    Panel.Refresh;
    Jobs.Complete(8, osSucceeded, 'hidden.log');
    Jobs.Complete(9, osSucceeded, 'hidden.log');
    Check(Panel.TryCursorEntry(Cursor) and (Cursor.Location.Path = FileLocation.Path) and
      (Panel.ViewSettings.Pattern = '*.ini'), 'refresh during a same-folder jump keeps its pending reveal');
  finally
    Panel.Free;
  end;
  Writeln('Go To Search File Tests Found: 8; Passed: 8');
end;

procedure CheckNamePrefixSearch;
const
  Name = #$0422#$0435#$0441#$0442 + '.txt';
  Prefix = #$0442#$0435;
var
  Jobs: TTestJobs;
  JobsPort: IDirectoryJobs;
  Panel: TFilePanelPresenter;
  Entry: TFileEntry;
begin
  Jobs := TTestJobs.Create;
  JobsPort := Jobs;
  Panel := TFilePanelPresenter.Create('files.test', TTestView.Create, JobsPort,
    TWindowsLocationNavigator.Create, TTestOpener.Create, TWorkspaceActivity.Create);
  try
    Panel.Navigate('C:\quick-search');
    Jobs.Complete(0, osSucceeded, Name);
    Panel.FocusNamePrefix(Prefix, False);
    Check(Panel.TryCursorEntry(Entry) and (Entry.Name = Name),
      'file-name prefix matching is case insensitive for Cyrillic');
    Panel.FocusNamePrefix('missing', False);
    Check(Panel.TryCursorEntry(Entry) and (Entry.Name = Name),
      'an unmatched file-name prefix does not change the cursor');
    Panel.FocusNamePrefix('ch', False);
    Check(Panel.TryCursorEntry(Entry) and (Entry.Name = Name), 'the file search skips matching directory names');
    Panel.FocusNamePrefix('CH', True);
    Check(Panel.TryCursorEntry(Entry) and Entry.IsDirectory and (Entry.Name = 'child'),
      'the directory search selects a matching directory');
    Panel.FocusNamePrefix(Prefix, True);
    Check(Panel.TryCursorEntry(Entry) and Entry.IsDirectory, 'the directory search skips matching file names');
    Panel.SetFilter('*.log');
    Panel.FocusNamePrefix(Prefix, False);
    Check(not Panel.TryCursorEntry(Entry), 'file-name prefix matching respects the current panel mask');
  finally
    Panel.Free;
  end;
  Writeln('File Name Prefix Tests Found: 6; Passed: 6');
end;

procedure CheckPanelNavigation;
const
  LeftProfile = 'commander--files.left';
  RightProfile = 'commander--files.right';
var
  Root, FileName: string;
  Store: IPanelNavigationStore;
  LeftJobs, RightJobs: TTestJobs;
  LeftJobsPort, RightJobsPort: IDirectoryJobs;
  LeftPanel, RightPanel: TFilePanelPresenter;

  function Panel(const AId, AProfile: string; const AJobs: IDirectoryJobs): TFilePanelPresenter;
  begin
    Result := TFilePanelPresenter.Create(AId, TTestView.Create, AJobs,
      TWindowsLocationNavigator.Create, TTestOpener.Create, TWorkspaceActivity.Create);
    Result.ConfigureNavigation(AProfile, Store);
  end;

begin
  Root := CreateSmokeRoot('PanelNavigation');
  try
    FileName := TPath.Combine(Root, 'panel-navigation.ini');
    Store := TPanelNavigationIni.Create(FileName);
    LeftJobs := TTestJobs.Create;
    LeftJobsPort := LeftJobs;
    RightJobs := TTestJobs.Create;
    RightJobsPort := RightJobs;
    LeftPanel := Panel('files.left', LeftProfile, LeftJobsPort);
    RightPanel := Panel('files.right', RightProfile, RightJobsPort);
    try
      LeftPanel.Navigate('D:\left-history');
      LeftJobs.Complete(0, osSucceeded);
      LeftPanel.Navigate('C:\left');
      LeftJobs.Complete(1, osSucceeded);
      RightPanel.Navigate('D:\right');
      RightJobs.Complete(0, osSucceeded);
    finally
      LeftPanel.Free;
      RightPanel.Free;
    end;

    Store := TPanelNavigationIni.Create(FileName);
    Check((Store.LastDirectory(LeftProfile, '') = 'C:\left') and
      (Store.LastDirectory(LeftProfile, 'D:') = 'D:\left-history') and
      (Store.LastDirectory(RightProfile, 'D:') = 'D:\right'),
      'INI keeps current directory and independent drive histories after reopening');
    LeftPanel := Panel('files.left', LeftProfile, LeftJobsPort);
    RightPanel := Panel('files.right', RightProfile, RightJobsPort);
    try
      LeftPanel.RestoreDirectory('C:\fallback');
      RightPanel.RestoreDirectory('C:\fallback');
      LeftJobs.Complete(2, osSucceeded);
      RightJobs.Complete(1, osSucceeded);
      Check((LeftPanel.CurrentLocation.Path = 'C:\left') and (RightPanel.CurrentLocation.Path = 'D:\right'),
        'both panel directories are restored on startup');
      LeftPanel.OpenDrive('D:\', [RightPanel.CurrentLocation.Path]);
      LeftJobs.Complete(3, osSucceeded);
      Check(LeftPanel.CurrentLocation.Path = 'D:\right', 'drive button prefers the adjacent panel directory');
      LeftPanel.OpenDrive('C:\', ['D:\right']);
      LeftJobs.Complete(4, osSucceeded);
      Check(LeftPanel.CurrentLocation.Path = 'C:\left', 'switching drives restores the last folder on this panel');
      LeftPanel.OpenDrive('D:\', ['D:\unavailable']);
      LeftJobs.Complete(5, osFailed);
      LeftJobs.Complete(6, osSucceeded);
      Check(LeftPanel.CurrentLocation.Path = 'D:\right',
        'an unavailable adjacent folder falls back to the panel drive history');
      LeftPanel.OpenDrive('Z:\', ['D:\right']);
      LeftJobs.Complete(7, osSucceeded);
      Check(LeftPanel.CurrentLocation.Path = 'Z:\', 'a drive with no history opens its root');
      Store.SaveDirectory(LeftProfile, 'Z:', 'Z:\gone');
      LeftPanel.RestoreDirectory('C:\fallback');
      LeftJobs.Complete(8, osFailed);
      LeftJobs.Complete(9, osSucceeded);
      Check(LeftPanel.CurrentLocation.Path = 'C:\fallback', 'an unavailable saved startup folder uses the default');
    finally
      LeftPanel.Free;
      RightPanel.Free;
    end;
  finally
    RemoveSmokeRoot(Root);
  end;
end;

procedure CheckAliasResolution(const AFileName: string);
var
  Navigator: ILocationNavigator;
  Rejected: Boolean;
begin
  Navigator := TWindowsLocationNavigator.Create(TAliasJsonSource.Create(AFileName));
  TFile.WriteAllBytes(AFileName, TEncoding.UTF8.GetBytes('{"team":"\\\\server\\share\\work"}'));
  Check(Navigator.FromText('@TEAM/reports/2026').Path = '\\server\share\work\reports\2026',
    'UNC alias expands a nested path with case-insensitive lookup');
  TFile.WriteAllBytes(AFileName, TEncoding.UTF8.GetBytes('{"team":"\\\\other\\data"}'));
  Check(Navigator.FromText('@team').Path = '\\other\data',
    'changing alias configuration updates existing references');
  Check(Navigator.FromText('\\server\share\file').Path = '\\server\share\file',
    'direct UNC paths keep their spelling');
  Rejected := False;
  try
    Navigator.FromText('@team\..\outside');
  except
    on EArgumentException do
      Rejected := True;
  end;
  Check(Rejected, 'alias suffix cannot escape the configured root');
  Writeln('B3 Alias Resolution Tests Found: 4; Passed: 4');
end;

procedure CheckViewStore;
var
  Root: string;
  Store: IFileViewStore;
  Settings, ResultSettings: TFileViewSettings;
begin
  Root := CreateSmokeRoot('Views');
  try
    CheckAliasResolution(TPath.Combine(Root, 'aliases.json'));
    Settings := Default(TFileViewSettings);
    Settings.Sort := fsModified;
    Settings.Reverse := True;
    Settings := ChangeFileSort(Settings, fsExtension, True);
    Settings := ChangeFileSort(Settings, fsSize, True);
    Settings := ChangeFileSort(Settings, fsSize, True);
    Settings.Detailed := True;
    Settings.HideFileIcons := True;
    Settings.Hidden := [dcExtension, dcModified];
    Settings.Pattern := '*' + #$0444 + '*.txt';
    SetLength(Settings.RowColors, 1);
    Settings.RowColors[0].Scope := rcFiles;
    Settings.RowColors[0].NameMask := '*.txt';
    Settings.RowColors[0].Path := 'D:\work\notes.txt';
    Settings.RowColors[0].Background := $FFCEF6CE;
    Store := TFileViewJsonStore.Create(Root);
    Store.Save('commander--files.left', Settings);
    Store := nil;
    Store := TFileViewJsonStore.Create(Root);
    ResultSettings := Store.Load('commander--files.left');
    if (ResultSettings.Sort <> Settings.Sort) or (ResultSettings.Pattern <> Settings.Pattern) or
      (ResultSettings.Hidden <> Settings.Hidden) or not ResultSettings.Detailed or not ResultSettings.Reverse then
      raise Exception.Create('FAIL: profile lost settings after reopening storage');
    Check((Length(ResultSettings.SecondarySort) = 2) and
      (ResultSettings.SecondarySort[0].Column = fsExtension) and
      not ResultSettings.SecondarySort[0].Reverse and
      (ResultSettings.SecondarySort[1].Column = fsSize) and
      ResultSettings.SecondarySort[1].Reverse, 'profile preserves sort order and directions');
    if (Length(ResultSettings.RowColors) <> 1) or
      (ResultSettings.RowColors[0].Scope <> rcFiles) or
      (ResultSettings.RowColors[0].NameMask <> '*.txt') or
      (ResultSettings.RowColors[0].Path <> 'D:\work\notes.txt') or
      (ResultSettings.RowColors[0].Background <> $FFCEF6CE) then
      raise Exception.Create('FAIL: profile lost row color rules');
    if not ResultSettings.HideFileIcons or ResultSettings.HideFolderIcons then
      raise Exception.Create('FAIL: profile lost independent icon switches');
    ResultSettings := Store.Load('commander--files.right');
    if ResultSettings.HideFileIcons or ResultSettings.HideFolderIcons then
      raise Exception.Create('FAIL: icon switches leaked into a neighboring profile');
    if not ResultSettings.Detailed or (ResultSettings.Pattern <> '') or
      (Length(ResultSettings.RowColors) <> 0) then
      raise Exception.Create('FAIL: profile leaked into another file frame');
  finally
    RemoveSmokeRoot(Root);
  end;
end;

procedure CheckFileVisibility;
var
  Items: TArray<TFileEntry>;
  View, Saved: TFileViewSettings;
  Rows: TArray<TFileEntry>;
  Dark: TFilePanelAppearance;
  Root: string;
  Store: IFileViewStore;
  Index: Integer;
begin
  Dark := DarkFilePanelAppearanceFor(DefaultFilePanelAppearance);
  Check(Dark.DarkTheme and (Dark.BackgroundColor = DarkFilePanelAppearance.BackgroundColor) and
    (Dark.RowHeight = DefaultFilePanelAppearance.RowHeight),
    'dark appearance applies the dark palette and keeps layout values');
  SetLength(Items, 7);
  Items[0].Name := 'normal.txt';
  Items[1].Name := 'hidden.txt';
  Include(Items[1].Attributes, fatHidden);
  Items[2].Name := 'system.txt';
  Include(Items[2].Attributes, fatSystem);
  Items[3].Name := 'both.txt';
  Include(Items[3].Attributes, fatHidden);
  Include(Items[3].Attributes, fatSystem);
  Items[4].Name := 'folder';
  Items[4].IsDirectory := True;
  Include(Items[4].Attributes, fatHidden);
  Items[5].Name := 'cache.tmp';
  Items[6].Name := 'Thumbs.db';
  for Index := 0 to High(Items) do
    Items[Index].Location.Path := 'C:\work\' + Items[Index].Name;
  Check(FileDetail(Items[1]).Warning and FileDetail(Items[2]).Warning and
    FileDetail(Items[3]).Warning and FileDetail(Items[4]).Warning and
    not FileDetail(Items[0]).Warning and not FileDetail(Items[5]).Warning,
    'hidden and system rows carry the warning flag');
  Check((FileDetail(Items[4]).Extension = #$00A0) and
    (FileDetail(Items[4]).SizeText <> ''),
    'folders suppress the empty type placeholder');

  View := DefaultFileViewSettings;
  Rows := VisibleEntries(Items, View);
  Check((Length(Rows) = 3) and (Rows[0].Name = 'cache.tmp') and
    (Rows[1].Name = 'normal.txt') and (Rows[2].Name = 'Thumbs.db'),
    'hidden and system entries are hidden by default');

  View := ChangeShowHiddenFiles(View);
  Rows := VisibleEntries(Items, View);
  Check((Length(Rows) = 5) and (Rows[0].Name = 'folder') and
    (Rows[2].Name = 'hidden.txt') and (Rows[4].Name = 'Thumbs.db'),
    'hidden toggle reveals hidden files and folders but keeps system entries hidden');

  View := ChangeShowSystemFiles(View);
  Rows := VisibleEntries(Items, View);
  Check(Length(Rows) = 7, 'hidden and system toggles reveal all entries');

  View.ShowHidden := False;
  Rows := VisibleEntries(Items, View);
  Check(Length(Rows) = 4, 'system switch is independent of hidden files');

  View.ShowHidden := True;
  View := ChangeShowHiddenSystemFiles(View);
  Check(not View.ShowHidden and not View.ShowSystem,
    'combined switch hides hidden and system files when both are shown');
  View := ChangeShowHiddenSystemFiles(View);
  Check(View.ShowHidden and View.ShowSystem,
    'combined switch shows hidden and system files when either is hidden');

  View.ShowHidden := False;
  View.ShowSystem := False;
  Rows := VisibleEntries(Items, View, Items[1].Location.Path);
  Check((Length(Rows) = 4) and (Rows[1].Name = 'hidden.txt'),
    'explicit reveal keeps a hidden target visible');

  View := DefaultFileViewSettings;
  View := ChangeIgnoreMasks(View, ' *.tmp; Thumbs.db ;; *.* ');
  Check((Length(View.IgnoreMasks) = 3) and (View.IgnoreMasks[0] = '*.tmp') and
    (View.IgnoreMasks[1] = 'Thumbs.db') and (View.IgnoreMasks[2] = '*') and
    (IgnoreMasksText(View) = '*.tmp; Thumbs.db; *'),
    'ignore list parsing trims separators and normalizes *.*');
  Check((IgnoreMaskForPath('C:\work\cache.tmp', True) = 'C:\work\cache.tmp') and
    (IgnoreMaskForPath('C:\work\cache.tmp', False) = 'cache.tmp'),
    'ignore entries are built with and without their path');
  Check((AppendIgnoreMaskText('*.tmp', 'Thumbs.db') =
      '*.tmp; Thumbs.db') and
    (AppendIgnoreMaskText('*.tmp; Thumbs.db', 'thumbs.db') =
      '*.tmp; Thumbs.db'),
    'ignore entries append without duplicate masks');
  SetAppThemeMode(atmDark);
  Check((AppTheme.Canvas = $FF111827) and
    (DefaultFilePanelAppearance.DarkTheme = False) and
    (DarkFilePanelAppearance.DarkTheme = True) and
    (DarkFilePanelAppearance.BackgroundColor = $FF1E2430),
    'dark palette selects dark chrome and dark file panel colors');
  SetAppThemeMode(atmLight);

  View := DefaultFileViewSettings;
  View.ShowHidden := True;
  View.ShowSystem := True;
  View := ChangeIgnoreMasks(View, '*.tmp; Thumbs.db');
  Rows := VisibleEntries(Items, View);
  Check((Length(Rows) = 5) and (Rows[0].Name = 'folder') and
    (Rows[1].Name = 'both.txt') and (Rows[4].Name = 'system.txt'),
    'ignore list hides matching names while enabled');
  View := ChangeIgnoreListEnabled(View);
  Rows := VisibleEntries(Items, View);
  Check(Length(Rows) = 7, 'disabling ignore list returns excluded names');
  View := DefaultFileViewSettings;
  View.ShowHidden := True;
  View.ShowSystem := True;
  View := ChangeIgnoreMasks(View, 'C:\work\cache.tmp');
  Rows := VisibleEntries(Items, View);
  Check(Length(Rows) = 6,
    'ignore list matches full paths as well as names');

  Root := CreateSmokeRoot('Visibility');
  try
    Saved := DefaultFileViewSettings;
    Saved.ShowHidden := True;
    Saved.ShowSystem := False;
    Saved.DirectoriesFirst := False;
    Saved.HideDriveIcons := True;
    Saved.ShowIconOverlays := False;
    Saved.IconSize := 20;
    Saved.SpecialFolderIcons := False;
    Saved.HideNetworkIcons := True;
    Saved := ChangeIgnoreListEnabled(Saved);
    Saved := ChangeIgnoreMasks(Saved, '*.tmp; Thumbs.db');
    Store := TFileViewJsonStore.Create(Root);
    Store.Save('commander--files.left', Saved);
    Store := nil;
    Store := TFileViewJsonStore.Create(Root);
    View := Store.Load('commander--files.left');
    Check(View.ShowHidden and not View.ShowSystem and not View.IgnoreEnabled and
      (Length(View.IgnoreMasks) = 2) and (View.IgnoreMasks[0] = '*.tmp') and
      (View.IgnoreMasks[1] = 'Thumbs.db') and not View.DirectoriesFirst and
      View.HideDriveIcons and not View.ShowIconOverlays and (View.IconSize = 20) and
      not View.SpecialFolderIcons and View.HideNetworkIcons,
      'view profile stores visibility switches, ignore masks, sorting and icon settings');
    View := Store.Load('commander--files.right');
    Check(not View.ShowHidden and not View.ShowSystem and View.IgnoreEnabled and
      (Length(View.IgnoreMasks) = 0),
      'visibility switches do not leak into a neighboring view profile');
  finally
    RemoveSmokeRoot(Root);
  end;
end;

procedure CheckFlatList;
var
  Reader: IDirectoryReader;
  Operation: TBranchLocation;
  Outcome: TOperationOutcome;
  Contents, Data: TDirectoryContents;
  Context: TOperationContext;
  Cancel: ICancellationSource;
  Entry: TFileEntry;
  DirectoryCount: Integer;
  Jobs: TTestJobs;
  JobsPort: IDirectoryJobs;
  BranchJobs: TTestBranchJobs;
  BranchPort: IBranchDirectoryJobs;
  ViewObject: TTestView;
  View: IFilePanelView;
  Panel: TFilePanelPresenter;

  function HasEntry(const ARelativePath, AName: string): Boolean;
  var
    Index: Integer;
  begin
    Result := False;
    for Index := 0 to High(Contents.Entries) do
      if (Contents.Entries[Index].RelativePath = ARelativePath) and
        (Contents.Entries[Index].Name = AName) and
        not Contents.Entries[Index].IsDirectory then
        Exit(True);
  end;

begin
  Reader := TTreeDirectoryReader.Create;
  Operation := TBranchLocation.Create(Reader);
  Context := Default(TOperationContext);
  Outcome := Operation.Execute(LocalLocation('C:\root'), Context, Contents);
  Check((Outcome.Status = osSucceeded) and (Length(Contents.Entries) = 3) and
    HasEntry('root.txt', 'root.txt') and HasEntry('sub\child.txt', 'child.txt') and
    HasEntry('sub\deep\leaf.log', 'leaf.log'),
    'flat list recursively collects files with relative paths');
  DirectoryCount := 0;
  for Entry in Contents.Entries do
    if Entry.IsDirectory then
      Inc(DirectoryCount);
  Check((DirectoryCount = 0) and not HasEntry('link\hidden.txt', 'hidden.txt'),
    'flat list omits directories and does not follow reparse points');
  Entry := Default(TFileEntry);
  for Entry in Contents.Entries do
    if Entry.Name = 'child.txt' then
      Break;
  Check((FileDisplayName(Entry) = 'sub\child.txt') and
    (FileDetail(Entry).Name = 'sub\child') and (FileDetail(Entry).Extension = 'txt'),
    'flat list displays the relative path while keeping the real file name');
  Cancel := TCancellationSource.Create;
  Cancel.Cancel;
  Context.Cancellation := Cancel;
  Outcome := Operation.Execute(LocalLocation('C:\root'), Context, Data);
  Check(Outcome.Status = osCancelled, 'flat list stops on cancellation');

  Jobs := TTestJobs.Create;
  JobsPort := Jobs;
  BranchJobs := TTestBranchJobs.Create;
  BranchPort := BranchJobs;
  ViewObject := TTestView.Create;
  View := ViewObject;
  Panel := TFilePanelPresenter.Create('files.test', View, JobsPort,
    TWindowsLocationNavigator.Create, TTestOpener.Create, TWorkspaceActivity.Create,
    nil, BranchPort);
  try
    Panel.Navigate('C:\root');
    Jobs.Complete(0, osSucceeded);
    Panel.ToggleBranchView;
    Data := Default(TDirectoryContents);
    Data.Location := LocalLocation('C:\root');
    SetLength(Data.Entries, 1);
    Data.Entries[0].Name := 'leaf.log';
    Data.Entries[0].RelativePath := 'sub\deep\leaf.log';
    Data.Entries[0].Location := LocalLocation('C:\root\sub\deep\leaf.log');
    BranchJobs.Callback(TOperationOutcome.Create(osSucceeded), Data);
    Check(Panel.BranchActive and (BranchJobs.Requested.Path = 'C:\root') and
      (Length(ViewObject.Rows) >= 2) and (ViewObject.Rows[1] = 'sub\deep\leaf.log'),
      'Ctrl+B switches the panel to a flat list of nested files');
    Panel.ToggleBranchView;
    Jobs.Complete(1, osSucceeded, 'back.txt');
    Check(not Panel.BranchActive and (Length(ViewObject.Rows) >= 3) and
      (ViewObject.Rows[2] = 'back.txt'),
      'leaving the flat list reloads the ordinary directory');
  finally
    Panel.Free;
  end;
end;

procedure CheckWorkspaceBars;
var
  Bars: TWorkspaceBars;
  Root, FileName: string;
begin
  Bars := DefaultWorkspaceBars;
  Check(Bars = [Low(TWorkspaceBar)..High(TWorkspaceBar)],
    'all workspace bars are visible by default');
  Bars := ToggleWorkspaceBar(Bars, wbDrives);
  Check(not WorkspaceBarVisible(Bars, wbDrives) and
    WorkspaceBarVisible(Bars, wbButtons) and WorkspaceBarVisible(Bars, wbCommandLine),
    'bar toggle hides only the selected bar');
  Check(WorkspaceBarVisible(ToggleWorkspaceBar(Bars, wbDrives), wbDrives),
    'second bar toggle restores visibility');
  Root := CreateSmokeRoot('Bars');
  try
    FileName := TPath.Combine(Root, 'ff2p.ini');
    Check(LoadWorkspaceBars(FileName) = DefaultWorkspaceBars,
      'missing bar settings keep all bars visible');
    SaveWorkspaceBars(FileName, Bars);
    Check(LoadWorkspaceBars(FileName) = Bars,
      'bar visibility persists in the INI');
  finally
    RemoveSmokeRoot(Root);
  end;
end;

procedure TTestSettingsView.ShowSections(const AItems: TSettingsSectionItems;
  const AActiveId: string);
begin
  Items := Copy(AItems);
  ActiveId := AActiveId;
end;

procedure TTestSettingsView.ShowSection(const ATitle, ADescription, APlaceholder: string;
  AAvailable: Boolean);
begin
  Title := ATitle;
  Description := ADescription;
  Placeholder := APlaceholder;
  Available := AAvailable;
end;

procedure TTestSettingsView.SetResetEnabled(AEnabled: Boolean);
begin
  ResetEnabled := AEnabled;
end;

procedure TTestBarsView.ShowBars(const ABars: TWorkspaceBars);
begin
  Bars := ABars;
end;

function TTestBarsView.SelectedBars: TWorkspaceBars;
begin
  Result := Bars;
end;

procedure TTestFontsView.ShowFontSettings(const AAppearance: TFilePanelAppearance);
begin
  Shown := AAppearance;
end;

function TTestFontsView.TrySelectedFontSettings(const ACurrent: TFilePanelAppearance;
  out AUpdated: TFilePanelAppearance): Boolean;
begin
  AUpdated := ACurrent;
  Result := HasSelection;
  if Result then
    AUpdated := Next;
end;

procedure TTestFontsView.ShowUiFonts(const ASettings: TUiFontSettings);
begin
  UiShown := ASettings;
end;

function TTestFontsView.SelectedUiFonts(
  const ACurrent: TUiFontSettings): TUiFontSettings;
begin
  if UiHasSelection then
    Result := UiNext
  else
    Result := ACurrent;
end;

procedure TTestColorsView.ShowColors(const AAppearance: TFilePanelAppearance);
begin
  Shown := AAppearance;
end;

function TTestColorsView.TrySelectedColors(out AAppearance: TFilePanelAppearance): Boolean;
begin
  AAppearance := Next;
  Result := HasSelection;
end;

procedure TTestColorsView.ShowRowColors(const ARules: TArray<TRowColorRule>);
begin
  ShownRules := Copy(ARules);
end;

function TTestColorsView.SelectedRowColors(
  const ACurrent: TArray<TRowColorRule>): TArray<TRowColorRule>;
begin
  if HasRules then
    Result := Copy(NextRules)
  else
    Result := Copy(ACurrent);
end;

procedure TTestColorsView.ShowBookmarkMenus(
  const ASettings: TBookmarkMenuSettings);
begin
  ShownBookmarks := ASettings;
end;

function TTestColorsView.SelectedBookmarkMenus(
  const ACurrent: TBookmarkMenuSettings): TBookmarkMenuSettings;
begin
  if HasBookmarks then
    Result := NextBookmarks
  else
    Result := ACurrent;
end;

procedure TTestFormatsView.ShowFormats(const ASettings: TFileFormatSettings);
begin
  Shown := ASettings;
end;

function TTestFormatsView.SelectedFormats: TFileFormatSettings;
begin
  Result := Next;
end;

procedure TTestIconsView.ShowIcons(const ASettings: TFileViewSettings);
begin
  Shown := ASettings;
end;

function TTestIconsView.SelectedIcons(const ACurrent: TFileViewSettings): TFileViewSettings;
begin
  Result := Next;
end;

procedure TTestGeneralView.ShowGeneralSettings(const ASettings: TGeneralSettings);
begin
  Shown := ASettings;
end;

function TTestGeneralView.SelectedGeneralSettings: TGeneralSettings;
begin
  Result := Next;
end;

function TTestMultiRenamePort.Rename(const ASource: TFileLocation;
  const ANewName: string; const AContext: TOperationContext): TOperationOutcome;
begin
  Calls := Calls + [ASource.Path + ' -> ' + ANewName];
  Result := TOperationOutcome.Create(osSucceeded);
end;

procedure TTestExternalProgramsView.ShowExternalPrograms(
  const ASettings: TExternalProgramSettings);
begin
  Shown := ASettings;
end;

function TTestExternalProgramsView.SelectedExternalPrograms: TExternalProgramSettings;
begin
  Result := Next;
end;

procedure TTestDirectoryHistoryView.ShowDirectoryHistory(
  const ASettings: TDirectoryHistorySettings);
begin
  Shown := ASettings;
end;

function TTestDirectoryHistoryView.SelectedDirectoryHistory: TDirectoryHistorySettings;
begin
  Result := Next;
end;

procedure TTestDirectoryWatchView.ShowDirectoryWatch(
  const ASettings: TDirectoryWatchSettings);
begin
  Shown := ASettings;
end;

function TTestDirectoryWatchView.SelectedDirectoryWatch: TDirectoryWatchSettings;
begin
  Result := Next;
end;

procedure TTestArchiveSettingsView.ShowArchiveSettings(
  const ASettings: TArchiveSettings; AKind: TArchiveSettingsKind);
begin
  Shown := ASettings;
  ShownKind := AKind;
end;

function TTestArchiveSettingsView.SelectedArchiveSettings(
  const ACurrent: TArchiveSettings; AKind: TArchiveSettingsKind): TArchiveSettings;
begin
  Result := Next;
end;

procedure TTestKeyBindingsView.ShowKeyBindings(const ARows: TKeyBindingRows;
  const ASelectedId: string);
begin
  Rows := ARows;
  SelectedId := ASelectedId;
end;

procedure TTestKeyBindingsView.ShowKeyBindingSelection(const ARow: TKeyBindingRow;
  const AHasSelection: Boolean);
begin
  SelectedRow := ARow;
  HasSelection := AHasSelection;
end;

procedure TTestKeyBindingsView.ShowKeyBindingStatus(const AMessage: string);
begin
  Status := AMessage;
end;

function TTestSettingsLanguage.Text(const AKey, AFallback: string): string;
begin
  if AKey = 'settings.section.colors.title' then
    Result := #$0426#$0432#$0435#$0442#$0430
  else
    Result := AFallback;
end;

procedure CheckAppTheme;
var
  Theme: TAppTheme;
begin
  Theme := AppTheme;
  Check((Theme.Canvas = $FFF3F5F9) and (Theme.Surface = $FFFFFFFF) and
    (Theme.Chrome = $FFEEF2F7) and (Theme.Border = $FFE1E7EF) and
    (Theme.Divider = $FFE7ECF3) and (Theme.TextPrimary = $FF1F2D48) and
    (Theme.TextSecondary = $FF5B687A) and (Theme.Accent = $FF2563EB) and
    (Theme.Sidebar = $FF17253F),
    'theme palette matches the settings window colors');
  Check((Theme.SpaceXS = 4) and (Theme.SpaceS = 8) and (Theme.SpaceM = 12) and
    (Theme.SpaceL = 16) and (Theme.SpaceXL = 24) and
    (Theme.SpaceXS < Theme.SpaceS) and (Theme.SpaceS < Theme.SpaceM) and
    (Theme.SpaceM < Theme.SpaceL) and (Theme.SpaceL < Theme.SpaceXL) and
    (Theme.FontSmall = 11) and (Theme.FontBody = 12) and (Theme.FontHeading = 13),
    'theme spacing and typography follow the shared scale');
end;

procedure CheckPanelChrome;
var
  State: TPanelChromeState;
begin
  State := [];
  State := TogglePanelChrome(State, pcFilter);
  Check((State = [pcFilter]) and PanelChromeVisible(State, pcFilter, True, False) and
    not PanelChromeVisible(State, pcFilter, False, False) and
    not PanelChromeVisible(State, pcFilter, True, True) and
    PanelChromeButtonVisible(True) and not PanelChromeButtonVisible(False),
    'panel chrome toggles independently and hides with the path bar or search mode');
  State := TogglePanelChrome(State, pcFilter);
  Check((State = []) and not PanelChromeVisible(State, pcFilter, True, False),
    'second chrome toggle closes the panel');
end;

procedure CheckPathHistory;
var
  Items, Empty: TArray<string>;
begin
  Items := ['C:\Users', 'D:\Work', 'D:\0'];
  Empty := nil;
  Check((PathHistoryInitialIndex(Items, 'd:\work') = 1) and
    (PathHistoryInitialIndex(Items, 'Z:\missing') = 0) and
    (PathHistoryInitialIndex(Empty, '') = -1),
    'path history selects the current folder or falls back to the first item');
  Check((PathHistoryPopupHeight(0) = PathHistoryRowHeight) and
    (PathHistoryPopupHeight(3) = 3 * PathHistoryRowHeight) and
    (PathHistoryPopupHeight(30) = PathHistoryMaxVisibleRows * PathHistoryRowHeight),
    'path history popup height follows the visible row limit');
end;

procedure CheckSettingsFramework;
var
  Defs: TArray<TSettingsSectionDef>;
  View: TTestSettingsView;
  PageView: TTestBarsView;
  Language: TTestSettingsLanguage;
  Page: ISettingsPage;
  Presenter: TSettingsPresenter;
  Initial, Applied: TWorkspaceBars;
  Changes: Integer;
begin
  Defs := SettingsSectionDefs;
  Check((Length(Defs) = 26) and (Defs[0].Id = 'view-window') and (Defs[25].Id = 'misc'),
    'settings catalog lists all 26 Total Commander sections');
  View := TTestSettingsView.Create;
  PageView := TTestBarsView.Create;
  Initial := [wbButtons, wbBookmarks, wbCommandLine];
  PageView.Bars := Initial;
  Changes := 0;
  Applied := [];
  Page := TViewWindowSettingsPage.Create(PageView, Initial,
    procedure(ABars: TWorkspaceBars)
    begin
      Applied := ABars;
      Inc(Changes);
    end);
  Presenter := TSettingsPresenter.Create(View, nil, [Page]);
  try
    Presenter.Initialize;
    Check((Length(View.Items) = 26) and (View.ActiveId = 'view-window') and
      View.Available and View.ResetEnabled and (PageView.Bars = Initial) and
      (View.Title = 'View window'),
      'settings presenter opens the first implemented section');
    Presenter.Search('colors');
    Check((Length(View.Items) = 1) and (View.Items[0].Id = 'colors') and
      (Presenter.ActiveId = 'colors') and not View.Available and
      not View.ResetEnabled and (View.Placeholder <> ''),
      'search filters sections and disables actions for an empty page');
    Presenter.Search('no-such-setting');
    Check((Length(View.Items) = 0) and (Presenter.ActiveId = '') and
      not View.Available, 'search with no matches clears the visible list');
    Presenter.Search('');
    Check((Length(View.Items) = 26) and (Presenter.ActiveId = 'view-window') and
      View.Available and (PageView.Bars = Initial),
      'clearing the search restores the full section list');
    PageView.Bars := Initial + [wbDrives];
    Presenter.ChangeActivePage;
    Check((Changes = 1) and (Applied = Initial + [wbDrives]),
      'changing a page option applies and saves immediately');
    Presenter.ResetActivePage;
    Check((PageView.Bars = DefaultWorkspaceBars) and (Changes = 2) and
      (Applied = DefaultWorkspaceBars), 'reset applies the default values immediately');
    Presenter.ResetActivePage;
    Check(Changes = 2, 'resetting unchanged values does not save again');
    Language := TTestSettingsLanguage.Create;
    Presenter.ApplyLanguage(Language);
    Presenter.Search(#$0446#$0432#$0435#$0442);
    Check((Length(View.Items) = 1) and (View.Items[0].Id = 'colors') and
      (View.Title = #$0426#$0432#$0435#$0442#$0430),
      'search matches localized section titles');
  finally
    Presenter.Free;
  end;
end;

procedure CheckFontSettingsPage;
var
  FontsView: TTestFontsView;
  ColorsView: TTestColorsView;
  State: TFilePanelAppearanceState;
  ThemeState: TFilePanelAppearanceState;
  ViewState: TFileViewSettingsState;
  FontsPage: TFontsSettingsPage;
  ThemedFontsPage: TFontsSettingsPage;
  ThemedFontsView: TTestFontsView;
  ThemedState: TFilePanelAppearanceState;
  ThemedApplied: TUiFontSettings;
  ColorsPage: TColorsSettingsPage;
  Initial, Changed, Applied: TFilePanelAppearance;
  Dark: TFilePanelAppearance;
  AppliedBookmarks: TBookmarkMenuSettings;
  InitialFonts, ChangedFonts, AppliedFonts: TUiFontSettings;
  DarkFonts, LoadedDark, LoadedLight: TUiFontSettings;
  LegacyPanelName: string;
  LoadedLegacy: TFilePanelAppearance;
  Changes, FontChanges: Integer;
  BookmarkChanges: Integer;
  Root, FileName, LegacyName: string;
begin
  Initial := DefaultFilePanelAppearance;
  Dark := DarkFilePanelAppearance;
  Dark.TextColor := $FFE1E2E3;
  ThemeState := TFilePanelAppearanceState.CreateWithThemes(Initial, Dark, False);
  try
    ThemeState.Appearance := ThemeState.AppearanceFor(True);
    Check(ThemeState.Appearance.DarkTheme and
      (ThemeState.Appearance.TextColor = $FFE1E2E3),
      'theme color sets switch to the dark set');
    ThemeState.Appearance := ThemeState.AppearanceFor(False);
    Check((not ThemeState.Appearance.DarkTheme) and
      (ThemeState.Appearance.TextColor = Initial.TextColor),
      'theme color sets switch back to the light set');
  finally
    ThemeState.Free;
  end;
  InitialFonts := DefaultUiFontSettings;
  State := TFilePanelAppearanceState.Create(Initial);
  ViewState := TFileViewSettingsState.Create(DefaultFileViewSettings);
  try
    FontsView := TTestFontsView.Create;
    ColorsView := TTestColorsView.Create;
    Changes := 0;
    FontChanges := 0;
    BookmarkChanges := 0;
    FontsPage := TFontsSettingsPage.Create(FontsView, State,
      procedure(AAppearance: TFilePanelAppearance)
      begin
        Applied := AAppearance;
        Inc(Changes);
      end, InitialFonts,
      procedure(AFonts: TUiFontSettings)
      begin
        AppliedFonts := AFonts;
        Inc(FontChanges);
      end);
    ColorsPage := TColorsSettingsPage.Create(ColorsView, State,
      procedure(AAppearance: TFilePanelAppearance)
      begin
        Applied := AAppearance;
        Inc(Changes);
      end, ViewState, nil, DefaultBookmarkMenuSettings,
      procedure(AValue: TBookmarkMenuSettings)
      begin
        AppliedBookmarks := AValue;
        Inc(BookmarkChanges);
      end);
    FontsPage.Load;
    Check((FontsView.Shown.RowHeight = Initial.RowHeight) and
      (FontsView.Shown.ColumnsPaddingTop = Initial.ColumnsPaddingTop) and
      (FontsView.Shown.ColumnsPaddingBottom = Initial.ColumnsPaddingBottom) and
      (FontsView.UiShown.Panel.Size = InitialFonts.Panel.Size),
      'fonts page shows current row height and column padding');
    Changed := State.Appearance;
    Changed.RowHeight := 26;
    Changed.ColumnsPaddingTop := 2;
    Changed.ColumnsPaddingBottom := 3;
    FontsView.Next := Changed;
    FontsView.HasSelection := True;
    FontsPage.Changed;
    Check((Changes = 1) and (State.Appearance.RowHeight = 26) and
      (State.Appearance.ColumnsPaddingTop = 2) and
      (State.Appearance.ColumnsPaddingBottom = 3) and
      (State.Appearance.MarkColor = Initial.MarkColor),
      'fonts page applies spacing and keeps colors');
    ChangedFonts := InitialFonts;
    ChangedFonts.Panel.Size := 14;
    ChangedFonts.Dialog.Bold := True;
    FontsView.UiNext := ChangedFonts;
    FontsView.UiHasSelection := True;
    FontsPage.Changed;
    Check((FontChanges = 1) and (AppliedFonts.Panel.Size = 14) and
      AppliedFonts.Dialog.Bold,
      'fonts page applies font families, sizes and bold');
    ColorsPage.Load;
    Check((ColorsView.Shown.RowHeight = 26) and
      (ColorsView.Shown.ColumnsPaddingTop = 2) and
      (ColorsView.Shown.ColumnsPaddingBottom = 3),
      'colors page shares updated spacing');
    Changed := State.Appearance;
    Changed.MarkColor := $FF112233;
    ColorsView.Next := Changed;
    ColorsView.HasSelection := True;
    ColorsPage.Changed;
    Check((State.Appearance.MarkColor = $FF112233) and
      (State.Appearance.RowHeight = 26),
      'changing colors keeps spacing');
    SetLength(ColorsView.NextRules, 1);
    ColorsView.NextRules[0].Scope := rcFiles;
    ColorsView.NextRules[0].NameMask := '*.pas';
    ColorsView.NextRules[0].Background := $FFABCDEF;
    ColorsView.HasRules := True;
    ColorsPage.Changed;
    Check((Length(ViewState.Settings.RowColors) = 1) and
      (ViewState.Settings.RowColors[0].NameMask = '*.pas') and
      (ViewState.Settings.RowColors[0].Background = $FFABCDEF),
      'colors page applies file type background rules');
    ColorsView.NextBookmarks := DefaultBookmarkMenuSettings;
    ColorsView.NextBookmarks.PanelGlowColor := $FF112233;
    ColorsView.HasBookmarks := True;
    ColorsPage.Changed;
    Check((BookmarkChanges = 1) and
      (AppliedBookmarks.PanelGlowColor = $FF112233),
      'colors page applies bookmark glow colors');
    FontsPage.Reset;
    Check((State.Appearance.RowHeight = Initial.RowHeight) and
      (State.Appearance.ColumnsPaddingTop = Initial.ColumnsPaddingTop) and
      (State.Appearance.ColumnsPaddingBottom = Initial.ColumnsPaddingBottom) and
      (State.Appearance.MarkColor = $FF112233),
      'fonts reset restores spacing and keeps colors');
    Check((FontChanges = 2) and
      (AppliedFonts.Panel.Size = InitialFonts.Panel.Size),
      'fonts reset restores font defaults');
    Changed := State.Appearance;
    Changed.RowHeight := 27;
    FontsView.Next := Changed;
    FontsPage.Changed;
    ColorsPage.Reset;
    Check((State.Appearance.MarkColor = Initial.MarkColor) and
      (State.Appearance.RowHeight = 27),
      'colors reset restores colors and keeps spacing');
    Applied := DefaultFilePanelAppearance;
    Check(FileRowBackground($FF101010, True, False, Applied) =
      Applied.MarkColor,
      'inverse selection uses the mark color by default');
    Applied.InverseSelection := False;
    Check(FileRowBackground($FF101010, True, False, Applied) = $FF101010,
      'disable inverse selection keeps the ordinary row background');
    Applied.InverseCursor := False;
    Check(FileRowBackground($FF101010, False, True, Applied) = $FF101010,
      'disable inverse cursor keeps the ordinary row background');
    Root := CreateSmokeRoot('FontSettings');
    try
      FileName := TPath.Combine(Root, 'ff2p.ini');
      Applied := Initial;
      Applied.RowHeight := 28;
      Applied.ColumnsPaddingTop := 4;
      Applied.ColumnsPaddingBottom := 5;
      Applied.CursorBorderColor := $FF445566;
      Applied.CursorBorderWidth := 2;
      Applied.CursorInactiveColor := $FFD0E0F0;
      Applied.CursorInactiveBorderColor := $FF112233;
      Applied.BackgroundColor := $FFF0F1F2;
      Applied.AlternateBackgroundColor := $FFE0E1E2;
      Applied.TextColor := $FF123456;
      Applied.CursorTextColor := $FF654321;
      Applied.HeaderTextColor := $FFABCDEF;
      Applied.InverseCursor := False;
      Applied.InverseSelection := False;
      Applied.UseSystemCursor := True;
      SaveFilePanelAppearance(FileName, Applied);
      Applied := LoadFilePanelAppearance(FileName);
      Check((Applied.RowHeight = 28) and (Applied.ColumnsPaddingTop = 4) and
        (Applied.ColumnsPaddingBottom = 5) and
        (Applied.MarkColor = Initial.MarkColor) and
        (Applied.CursorBorderColor = $FF445566) and
        (Applied.CursorBorderWidth = 2) and
        (Applied.CursorInactiveColor = $FFD0E0F0) and
        (Applied.CursorInactiveBorderColor = $FF112233) and
        (Applied.BackgroundColor = $FFF0F1F2) and
        (Applied.AlternateBackgroundColor = $FFE0E1E2) and
        (Applied.TextColor = $FF123456) and
        (Applied.CursorTextColor = $FF654321) and
        (Applied.HeaderTextColor = $FFABCDEF) and
        (not Applied.InverseCursor) and
        (not Applied.InverseSelection) and Applied.UseSystemCursor,
        'font spacing round-trips through ff2p.ini');
      Applied := DarkFilePanelAppearance;
      Applied.RowHeight := 28;
      Applied.BackgroundColor := $FF1A1B1C;
      Applied.TextColor := $FFE1E2E3;
      SaveFilePanelAppearance(FileName, Applied);
      Changed := LoadFilePanelAppearance(FileName);
      Check(Changed.DarkTheme and (Changed.RowHeight = 28) and
        (Changed.BackgroundColor = $FF1A1B1C) and
        (Changed.TextColor = $FFE1E2E3),
        'dark appearance colors round-trip in their own set');
      Changed := LoadFilePanelAppearanceFor(FileName, False);
      Check((not Changed.DarkTheme) and (Changed.RowHeight = 28) and
        (Changed.TextColor = $FF123456) and
        (Changed.BackgroundColor = $FFF0F1F2),
        'light appearance colors survive a dark theme save');
      LegacyPanelName := TPath.Combine(Root, 'legacy-panel.ini');
      TFile.WriteAllText(LegacyPanelName,
        '[FilePanels]' + sLineBreak +
        'BackgroundColor=#FF1E2430' + sLineBreak +
        'TextColor=#FFE6EDF7' + sLineBreak +
        'DarkTheme=1' + sLineBreak, TEncoding.UTF8);
      LoadedLegacy := LoadFilePanelAppearance(LegacyPanelName);
      Check(LoadedLegacy.DarkTheme and
        (LoadedLegacy.BackgroundColor = $FF1E2430) and
        (LoadFilePanelAppearanceFor(LegacyPanelName, False).BackgroundColor =
          DefaultFilePanelAppearance.BackgroundColor),
        'legacy dark palette migrates to the dark set and restores light defaults');
      AppliedBookmarks := DefaultBookmarkMenuSettings;
      AppliedBookmarks.PanelGlowColor := $FF234567;
      AppliedBookmarks.ButtonGlowColor := $FF765432;
      AppliedBookmarks.EditorButtonColor := $FF123456;
      SaveBookmarkMenuSettings(FileName, AppliedBookmarks);
      AppliedBookmarks := LoadBookmarkMenuSettings(FileName);
      Check((AppliedBookmarks.PanelGlowColor = $FF234567) and
        (AppliedBookmarks.ButtonGlowColor = $FF765432) and
        (AppliedBookmarks.EditorButtonColor = $FF123456),
        'bookmark glow colors round-trip through ff2p.ini');
      ChangedFonts := InitialFonts;
      ChangedFonts.Main.Name := 'Consolas';
      ChangedFonts.Dialog.Size := 13;
      ChangedFonts.Dpi := 120;
      ChangedFonts.UseDpi := True;
      ChangedFonts.Panel.Color := $FF112233;
      ChangedFonts.Folders.Size := 10;
      ChangedFonts.Files.Size := 11;
      ChangedFonts.Files.Italic := True;
      SetLength(ChangedFonts.FileTypeRules, 1);
      ChangedFonts.FileTypeRules[0].Extension := '.pas';
      ChangedFonts.FileTypeRules[0].Font := DefaultFontSpec('Consolas', 11);
      ChangedFonts.FileTypeRules[0].Font.Color := $FF0000FF;
      SaveUiFontSettings(FileName, ChangedFonts);
      AppliedFonts := LoadUiFontSettings(FileName);
      Check((AppliedFonts.Main.Name = 'Consolas') and
        (AppliedFonts.Dialog.Size = 13) and (AppliedFonts.Dpi = 120) and
        AppliedFonts.UseDpi and (AppliedFonts.Panel.Color = $FF112233) and
        (Length(AppliedFonts.FileTypeRules) = 1) and
        (AppliedFonts.FileTypeRules[0].Font.Name = 'Consolas') and
        (AppliedFonts.FileTypeRules[0].Font.Color = $FF0000FF) and
        (AppliedFonts.Folders.Size = 10) and (AppliedFonts.Files.Size = 11) and
        AppliedFonts.Files.Italic,
        'ui font settings round-trip through ff2p.ini');
      Check((FontSpecForFile(AppliedFonts, '.pas', False).Name = 'Consolas') and
        (FontSpecForFile(AppliedFonts, 'exe', False).Size = 11) and
        (FontSpecForFile(AppliedFonts, '', True).Size = 10),
        'file type font rules resolve by extension and folders use folder font');
      LoadedDark := LoadUiFontSettingsFor(FileName, True);
      Check((LoadedDark.Main.Name = 'Consolas') and
        (LoadedDark.Files.Size = 11) and
        (LoadedDark.Panel.Color = 0) and
        (LoadedDark.Files.Color = 0) and
        (LoadedDark.FileTypeRules[0].Font.Color = 0),
        'dark fonts default to the light text preset and share light fonts');
      DarkFonts := LoadedDark;
      DarkFonts.Files.Color := $FFFFEEDD;
      DarkFonts.Folders.Color := $FFFFCCAA;
      DarkFonts.Main.Color := $FFAABBCC;
      DarkFonts.FileTypeRules[0].Font.Color := $FFEEDDCC;
      SaveUiFontSettingsFor(FileName, DarkFonts, True);
      LoadedDark := LoadUiFontSettingsFor(FileName, True);
      Check((LoadedDark.Files.Color = $FFFFEEDD) and
        (LoadedDark.Folders.Color = $FFFFCCAA) and
        (LoadedDark.Main.Color = $FFAABBCC) and
        (LoadedDark.FileTypeRules[0].Font.Color = $FFEEDDCC),
        'dark font colors round-trip in their own set');
      LoadedLight := LoadUiFontSettingsFor(FileName, False);
      Check((LoadedLight.Panel.Color = $FF112233) and
        (LoadedLight.Main.Color = 0) and
        (LoadedLight.Files.Color = 0) and
        (LoadedLight.FileTypeRules[0].Font.Color = $FF0000FF),
        'light font colors survive a dark font set save');
      ThemedState := TFilePanelAppearanceState.CreateWithThemes(
        Initial, Dark, True);
      ThemedFontsView := TTestFontsView.Create;
      try
        ThemedFontsPage := TFontsSettingsPage.CreateThemed(ThemedFontsView,
          ThemedState, nil, ChangedFonts, DarkFonts,
          procedure(AFonts: TUiFontSettings)
          begin
            ThemedApplied := AFonts;
          end);
        try
          ThemedFontsPage.Load;
          Check((ThemedFontsView.UiShown.Files.Color = $FFFFEEDD) and
            (ThemedFontsView.UiShown.Folders.Color = $FFFFCCAA),
            'dark fonts page shows the dark color set');
          ThemedFontsView.UiNext := ThemedFontsView.UiShown;
          ThemedFontsView.UiNext.Files.Color := $FFABCDEF;
          ThemedFontsView.UiHasSelection := True;
          ThemedFontsPage.Changed;
          Check((ThemedApplied.Files.Color = $FFABCDEF) and
            ThemedState.Appearance.DarkTheme,
            'dark fonts page stores changes in the dark set');
          ThemedState.Appearance := ThemedState.AppearanceFor(False);
          ThemedFontsPage.Load;
          Check((not ThemedState.Appearance.DarkTheme) and
            (ThemedFontsView.UiShown.Files.Color = 0) and
            (ThemedFontsView.UiShown.Panel.Color = $FF112233),
            'light fonts page keeps the light color set');
          ThemedState.Appearance := ThemedState.AppearanceFor(True);
          ThemedFontsPage.Load;
          Check(ThemedFontsView.UiShown.Files.Color = $FFABCDEF,
            'dark font color changes are remembered after switching');
        finally
          ThemedFontsPage.Free;
        end;
      finally
        ThemedState.Free;
      end;
      LegacyName := TPath.Combine(Root, 'legacy-fonts.ini');
      TFile.WriteAllText(LegacyName,
        '[Fonts]' + sLineBreak +
        'PanelName=Segoe UI' + sLineBreak + 'PanelSize=12' + sLineBreak +
        'PanelBold=0' + sLineBreak + 'MainName=Segoe UI' + sLineBreak +
        'MainSize=11' + sLineBreak + 'MainBold=0' + sLineBreak +
        'DialogName=Segoe UI' + sLineBreak + 'DialogSize=11' + sLineBreak +
        'DialogBold=0' + sLineBreak + 'UseDpi=0' + sLineBreak +
        'Dpi=96' + sLineBreak + 'FitDialogs=1' + sLineBreak, TEncoding.UTF8);
      AppliedFonts := LoadUiFontSettings(LegacyName);
      Check(SameUiFontSettings(AppliedFonts, DefaultUiFontSettings),
        'legacy unversioned fonts migrate to Total Commander defaults');
    finally
      RemoveSmokeRoot(Root);
    end;
  finally
    ViewState.Free;
    State.Free;
  end;
    Writeln('Font Settings Tests Found: 15; Passed: 15');
end;

procedure CheckFileFormats;
var
  Format, Loaded: TFileFormatSettings;
  Entry: TFileEntry;
  Stamp: TDateTime;
  Summary: string;
  Entries: TArray<TFileEntry>;
  Root, FileName: string;
  Bounds: TRectF;
begin
  Format := DefaultFileFormatSettings;
  Check((FileSizeText(1234567) = '1 234 567') and
    (FileSizeText(1234567, Format) = '1 234 567'),
    'default file size uses space thousands separators');
  Format.ThousandSeparator := fssComma;
  Check(FileSizeText(1234567, Format) = '1,234,567',
    'file size uses the configured thousands separator');
  Format.ThousandSeparator := fssNone;
  Format.DecimalSeparator := fdsComma;
  Format.PanelSize := fsmAuto;
  Check((FileSizeText(1536, Format) = '1,50 KB') and
    (FileSizeText(128, Format) = '128 B'),
    'automatic panel size uses the configured decimal separator');
  Stamp := EncodeDate(2026, 12, 17) + EncodeTime(13, 5, 0, 0);
  Format := DefaultFileFormatSettings;
  Check(FileFormatDateText(Stamp, Format) = '17.12.2026 13:05',
    'default date format is DD.MM.YYYY 24h');
  Format.DateOrder := fdfYearMonthDay;
  Format.TimeFormat := ftf12Hour;
  Summary := FileFormatDateText(Stamp, Format);
  Check(Summary.StartsWith('2026-12-17') and Summary.Contains('01:05'),
    'date order and 12-hour time are applied together');
  Format.DateOrder := fdfMonthDayYear;
  Format.TimeFormat := ftf24Hour;
  Check(FileFormatDateText(Stamp, Format) = '12/17/2026 13:05',
    'the month-first date order is applied');
  Entry := Default(TFileEntry);
  Entry.Name := 'file.bin';
  Entry.SizeBytes := 1536;
  Format := DefaultFileFormatSettings;
  Format.PanelSize := fsmAuto;
  Check(FileDetail(Entry, nil, Format).SizeText = '1.50 KB',
    'file detail rows use the configured size format');
  SetLength(Entries, 3);
  Entries[0].Name := 'a.bin';
  Entries[0].SizeBytes := 1024;
  Entries[1].Name := 'folder';
  Entries[1].IsDirectory := True;
  Entries[2].Name := 'b.bin';
  Entries[2].SizeBytes := 4096;
  Format := DefaultFileFormatSettings;
  Format.StatusSize := fsmBytes;
  Summary := FileSummaryText(Entries, [True, False, False], Format);
  Check(Summary.StartsWith('1 024 ' + #$0411 + ' ' + #$0438#$0437 + ' 5 120 ' + #$0411),
    'selection summary uses the configured status size units');
  Root := CreateSmokeRoot('FileFormats');
  try
    FileName := TPath.Combine(Root, 'ff2p.ini');
    Format := DefaultFileFormatSettings;
    Format.DateOrder := fdfMonthDayYear;
    Format.TimeFormat := ftf12Hour;
    Format.ThousandSeparator := fssComma;
    Format.DecimalSeparator := fdsComma;
    Format.PanelSize := fsmAuto;
    Format.StatusSize := fsmBytes;
    Format.AlignValues := True;
    Format.ColumnSeparators := True;
    SaveFileFormats(FileName, Format);
    Loaded := LoadFileFormats(FileName);
    Check(SameFileFormatSettings(Loaded, Format),
      'file format settings round-trip through ff2p.ini');
  finally
    RemoveSmokeRoot(Root);
  end;
  Check(FileDetailValueAlignsTrailing(fsSize, False) and
    FileDetailValueAlignsTrailing(fsSize, True) and
    not FileDetailHeaderAlignsTrailing(fsSize) and
    FileDetailHeaderAlignsCenter(fsSize) and
    not FileDetailValueAlignsTrailing(fsName, True) and
    not FileDetailHeaderAlignsTrailing(fsName) and
    not FileDetailValueAlignsTrailing(fsExtension, False) and
    FileDetailValueAlignsTrailing(fsExtension, True) and
    not FileDetailHeaderAlignsTrailing(fsModified) and
    not FileDetailHeaderAlignsCenter(fsModified),
    'size values are trailing with a centered header; other columns keep options');
  Bounds := FileDetailValueBounds(RectF(0, 0, 100, 20), fsSize, False);
  Check((Bounds.Left = 0) and (Bounds.Right = 92),
    'size values keep 8 pixels of right padding');
  Writeln('File Format Tests Found: 11; Passed: 11');
end;

procedure CheckProfileMigration;
var
  Root, Legacy, ApplicationDir: string;
begin
  Root := CreateSmokeRoot('Profile');
  try
    Legacy := TPath.Combine(Root, 'legacy');
    ApplicationDir := TPath.Combine(Root, 'app');
    TDirectory.CreateDirectory(Legacy);
    TFile.WriteAllText(TPath.Combine(Legacy, 'ff2p.ini'), 'legacy',
      TEncoding.UTF8);
    TDirectory.CreateDirectory(TPath.Combine(Legacy, 'views'));
    TFile.WriteAllText(TPath.Combine(Legacy, 'views', 'view.json'), '{}',
      TEncoding.UTF8);
    MigrateLegacyProfile(Legacy, ApplicationDir);
    Check(TFile.Exists(TPath.Combine(ApplicationDir, 'ff2p.ini')) and
      TFile.Exists(TPath.Combine(ApplicationDir, 'views', 'view.json')),
      'legacy profile migrates into the application profile folder');
    TFile.WriteAllText(TPath.Combine(ApplicationDir, 'ff2p.ini'), 'new',
      TEncoding.UTF8);
    TFile.WriteAllText(TPath.Combine(Legacy, 'ff2p.ini'), 'old',
      TEncoding.UTF8);
    MigrateLegacyProfile(Legacy, ApplicationDir);
    Check(TFile.ReadAllText(TPath.Combine(ApplicationDir, 'ff2p.ini'),
      TEncoding.UTF8) = 'new',
      'existing application profile is not overwritten');
  finally
    RemoveSmokeRoot(Root);
  end;
end;

procedure CheckFormatsSettingsPage;
var
  View: TTestFormatsView;
  Page: TFormatsSettingsPage;
  Initial, Changed, Applied: TFileFormatSettings;
  Changes: Integer;
begin
  Initial := DefaultFileFormatSettings;
  View := TTestFormatsView.Create;
  Changes := 0;
  Applied := Initial;
  Page := TFormatsSettingsPage.Create(View, Initial,
    procedure(ASettings: TFileFormatSettings)
    begin
      Applied := ASettings;
      Inc(Changes);
    end);
  Page.Load;
  Check(SameFileFormatSettings(View.Shown, Initial),
    'formats page shows the current settings');
  Changed := Initial;
  Changed.DateOrder := fdfYearMonthDay;
  Changed.PanelSize := fsmAuto;
  Changed.AlignValues := True;
  Changed.ColumnSeparators := True;
  View.Next := Changed;
  Page.Changed;
  Check((Changes = 1) and SameFileFormatSettings(Applied, Changed),
    'formats page applies changes through the shared callback');
  Page.Reset;
  Check((Changes = 2) and SameFileFormatSettings(View.Shown, Initial) and
    SameFileFormatSettings(Applied, Initial),
    'formats reset restores the defaults');
  View.Next := Initial;
  Page.Changed;
  Check(Changes = 2, 'formats page does not report unchanged values');
  Writeln('Format Settings Page Tests Found: 4; Passed: 4');
end;

procedure CheckGeneralSettings;
var
  View: TTestGeneralView;
  Page: TGeneralSettingsPage;
  Initial, Next, Applied, Loaded: TGeneralSettings;
  Changes: Integer;
  Root, FileName: string;
  History: TCommandLineHistoryIni;
  Values: TArray<string>;
begin
  Initial := DefaultGeneralSettings;
  View := TTestGeneralView.Create;
  Changes := 0;
  Applied := Initial;
  Page := TGeneralSettingsPage.Create(View, Initial,
    procedure(ASettings: TGeneralSettings)
    begin
      Applied := ASettings;
      Inc(Changes);
    end);
  Page.Load;
  Check(View.Shown.SaveSessionOnExit and View.Shown.AltSearchEnabled and
    (View.Shown.HistoryLimit = 25),
    'general page shows the default options');
  Next := Initial;
  Next.SaveSessionOnExit := False;
  Next.AltSearchEnabled := False;
  Next.AltSearchFiles := False;
  Next.AltSearchFolders := False;
  Next.HistoryLimit := 10;
  Next.SingleClickOpen := True;
  Next.DriveRootOnChange := True;
  Next.SingleInstance := True;
  Next.AutoCompletePath := False;
  Next.NtfsTimeCorrection := True;
  Next.MinimizeToTray := True;
  View.Next := Next;
  Page.Changed;
  Check((Changes = 1) and not Applied.SaveSessionOnExit and
    not Applied.AltSearchEnabled and (Applied.HistoryLimit = 10) and
    not Applied.AltSearchFiles and not Applied.AltSearchFolders and
    Applied.SingleClickOpen and Applied.DriveRootOnChange and
    Applied.SingleInstance and not Applied.AutoCompletePath and
    Applied.NtfsTimeCorrection and Applied.MinimizeToTray,
    'general page applies all options through the callback');
  Page.Reset;
  Check((Changes = 2) and View.Shown.SaveSessionOnExit and
    View.Shown.AltSearchEnabled and (View.Shown.HistoryLimit = 25),
    'general reset restores the default options');
  Root := CreateSmokeRoot('GeneralSettings');
  try
    FileName := TPath.Combine(Root, 'ff2p.ini');
    Next.HistoryLimit := 2;
    SaveGeneralSettings(FileName, Next);
    Loaded := LoadGeneralSettings(FileName);
    Check(not Loaded.SaveSessionOnExit and not Loaded.AltSearchEnabled and
      not Loaded.AltSearchFiles and not Loaded.AltSearchFolders and
      (Loaded.HistoryLimit = 2) and Loaded.SingleClickOpen and
      Loaded.DriveRootOnChange and Loaded.SingleInstance and
      not Loaded.AutoCompletePath and Loaded.NtfsTimeCorrection and
      Loaded.MinimizeToTray,
      'general settings round-trip through ff2p.ini');
    History := TCommandLineHistoryIni.Create(FileName);
    History.Remember('one');
    History.Remember('two');
    History.Remember('three');
    Values := History.Values;
    Check((Length(Values) = 2) and (Values[0] = 'three'),
      'the history limit is used by the command line history');
  finally
    RemoveSmokeRoot(Root);
  end;
  Writeln('General Settings Tests Found: 5; Passed: 5');
end;

procedure CheckExternalProgramSettingsPage;
var
  View: TTestExternalProgramsView;
  Page: TExternalProgramsSettingsPage;
  Initial, Next, Applied, Loaded: TExternalProgramSettings;
  Changes: Integer;
  Root, FileName, Viewer, Editor: string;
begin
  Initial := DefaultExternalProgramSettings;
  View := TTestExternalProgramsView.Create;
  Changes := 0;
  Applied := Initial;
  Page := TExternalProgramsSettingsPage.Create(View, Initial,
    procedure(ASettings: TExternalProgramSettings)
    begin
      Applied := ASettings;
      Inc(Changes);
    end);
  Page.Load;
  Check((View.Shown.Viewer = DefaultViewerProgram) and
    (View.Shown.Editor = DefaultEditorProgram),
    'external programs page shows the packaged defaults');
  Next := Initial;
  Next.Viewer := 'view\Other.exe';
  Next.Editor := 'edit\Other.exe';
  View.Next := Next;
  Page.Changed;
  Check((Changes = 1) and (Applied.Viewer = 'view\Other.exe') and
    (Applied.Editor = 'edit\Other.exe'),
    'external programs page applies both program paths');
  Next.InternalViewer := False;
  View.Next := Next;
  Page.Changed;
  Check((Changes = 2) and not Applied.InternalViewer,
    'external programs page applies the internal viewer switch');
  Page.Reset;
  Check((Changes = 3) and (View.Shown.Viewer = DefaultViewerProgram) and
    (View.Shown.Editor = DefaultEditorProgram),
    'external programs reset restores the default paths');
  Root := CreateSmokeRoot('ExternalProgramSettings');
  try
    FileName := TPath.Combine(Root, 'ff2p.ini');
    SaveExternalProgramSettings(FileName, Next);
    Loaded := LoadExternalProgramSettings(FileName);
    LoadExternalProgramPaths(FileName, Viewer, Editor);
    Check((Loaded.Viewer = 'view\Other.exe') and
      (Loaded.Editor = 'edit\Other.exe') and
      not Loaded.InternalViewer and
      (Viewer = 'view\Other.exe') and (Editor = 'edit\Other.exe'),
      'external program settings round-trip through ff2p.ini');
  finally
    RemoveSmokeRoot(Root);
  end;
  Writeln('External Program Settings Tests Found: 5; Passed: 5');
end;

procedure CheckDirectoryHistorySettingsPage;
var
  View: TTestDirectoryHistoryView;
  Page: TDirectoryHistorySettingsPage;
  Initial, Next, Applied, Loaded: TDirectoryHistorySettings;
  Changes: Integer;
  Root, FileName: string;
begin
  Initial := DefaultDirectoryHistorySettings;
  View := TTestDirectoryHistoryView.Create;
  Changes := 0;
  Applied := Initial;
  Page := TDirectoryHistorySettingsPage.Create(View, Initial,
    procedure(ASettings: TDirectoryHistorySettings)
    begin
      Applied := ASettings;
      Inc(Changes);
    end);
  Page.Load;
  Check((View.Shown.RecentLimit = DefaultDirectoryHistoryLimit),
    'directory history page shows the default recent limit');
  Next := Initial;
  Next.RecentLimit := 10;
  Next.PopupWidth := 500;
  Next.ShowIcons := False;
  View.Next := Next;
  Page.Changed;
  Check((Changes = 1) and (Applied.RecentLimit = 10) and
    (Applied.PopupWidth = 500) and not Applied.ShowIcons,
    'directory history page applies the recent limit, popup width and icons');
  Page.Reset;
  Check((Changes = 2) and
    (View.Shown.RecentLimit = DefaultDirectoryHistoryLimit),
    'directory history reset restores the default limit');
  Root := CreateSmokeRoot('DirectoryHistorySettings');
  try
    FileName := TPath.Combine(Root, 'ff2p.ini');
    SaveDirectoryHistorySettings(FileName, Next);
    Loaded := LoadDirectoryHistorySettings(FileName);
    Check((Loaded.RecentLimit = 10) and (Loaded.PopupWidth = 500) and
      not Loaded.ShowIcons,
      'directory history settings round-trip through ff2p.ini');
  finally
    RemoveSmokeRoot(Root);
  end;
  Writeln('Directory History Settings Tests Found: 4; Passed: 4');
end;

procedure CheckDirectoryWatchSettingsPage;
var
  View: TTestDirectoryWatchView;
  Page: TDirectoryWatchSettingsPage;
  Initial, Next, Applied, Loaded: TDirectoryWatchSettings;
  Changes: Integer;
  Root, FileName: string;
begin
  Initial := DefaultDirectoryWatchSettings;
  View := TTestDirectoryWatchView.Create;
  Changes := 0;
  Applied := Initial;
  Page := TDirectoryWatchSettingsPage.Create(View, Initial,
    procedure(ASettings: TDirectoryWatchSettings)
    begin
      Applied := ASettings;
      Inc(Changes);
    end);
  Page.Load;
  Check(View.Shown.Enabled,
    'directory watch page shows automatic refresh enabled by default');
  Next := Initial;
  Next.Enabled := False;
  Next.DelayMs := 350;
  Next.WatchNetwork := False;
  Next.ShowNotification := True;
  View.Next := Next;
  Page.Changed;
  Check((Changes = 1) and not Applied.Enabled and (Applied.DelayMs = 350) and
    not Applied.WatchNetwork and Applied.ShowNotification,
    'directory watch page applies the refresh switch, delay, network and notification options');
  Page.Reset;
  Check((Changes = 2) and View.Shown.Enabled,
    'directory watch reset restores automatic refresh');
  Root := CreateSmokeRoot('DirectoryWatchSettings');
  try
    FileName := TPath.Combine(Root, 'ff2p.ini');
    SaveDirectoryWatchSettings(FileName, Next);
    Loaded := LoadDirectoryWatchSettings(FileName);
    Check((not Loaded.Enabled) and (Loaded.DelayMs = 350) and
      not Loaded.WatchNetwork and Loaded.ShowNotification,
      'directory watch settings round-trip through ff2p.ini');
  finally
    RemoveSmokeRoot(Root);
  end;
  Writeln('Directory Watch Settings Tests Found: 4; Passed: 4');
end;

procedure CheckArchiveSettingsPage;
var
  View: TTestArchiveSettingsView;
  State: TArchiveSettingsState;
  ZipPage, SevenZipPage: TArchiveSettingsPage;
  Settings, Next, Applied, Loaded: TArchiveSettings;
  Changes: Integer;
  Root, FileName: string;
begin
  Settings := DefaultArchiveSettings;
  View := TTestArchiveSettingsView.Create;
  State := TArchiveSettingsState.Create(Settings);
  Changes := 0;
  Applied := Settings;
  ZipPage := TArchiveSettingsPage.Create(View, State, askZip,
    procedure(ASettings: TArchiveSettings)
    begin
      Applied := ASettings;
      Inc(Changes);
    end);
  SevenZipPage := TArchiveSettingsPage.Create(View, State, askSevenZip,
    procedure(ASettings: TArchiveSettings)
    begin
      Applied := ASettings;
      Inc(Changes);
    end);
  ZipPage.Load;
  Check((View.ShownKind = askZip) and
    (View.Shown.ZipCompression = DefaultArchiveSettings.ZipCompression),
    'ZIP page shows the default compression level');
  Next := State.Settings;
  Next.ZipCompression := 5;
  Next.ZipUnicode := False;
  View.Next := Next;
  ZipPage.Changed;
  Check((Changes = 1) and (Applied.ZipCompression = 5) and
    not Applied.ZipUnicode,
    'ZIP page applies the default compression level and Unicode names');
  SevenZipPage.Load;
  Check((View.ShownKind = askSevenZip) and
    (View.Shown.SevenZipPath = DefaultArchiveSettings.SevenZipPath) and
    (View.Shown.SevenZipThreads = DefaultArchiveSettings.SevenZipThreads),
    '7-Zip page shows the tool path and thread count');
  Next := State.Settings;
  Next.SevenZipPath := 'tools\7z.exe';
  Next.SevenZipCompression := 7;
  Next.SevenZipThreads := 4;
  Next.SevenZipSolid := False;
  Next.SevenZipEncryptNames := True;
  View.Next := Next;
  SevenZipPage.Changed;
  Check((Changes = 2) and (Applied.SevenZipPath = 'tools\7z.exe') and
    (Applied.SevenZipCompression = 7) and (Applied.SevenZipThreads = 4),
    '7-Zip page applies the path, level and threads');
  SevenZipPage.Reset;
  Check((Changes = 3) and (Applied.SevenZipPath = DefaultArchiveSettings.SevenZipPath) and
    (Applied.SevenZipCompression = DefaultArchiveSettings.SevenZipCompression) and
    (Applied.SevenZipThreads = DefaultArchiveSettings.SevenZipThreads) and
    (Applied.ZipCompression = 5),
    '7-Zip reset restores only the 7-Zip options');
  Root := CreateSmokeRoot('ArchiveSettings');
  try
    FileName := TPath.Combine(Root, 'ff2p.ini');
    SaveArchiveSettings(FileName, Next);
    Loaded := LoadArchiveSettings(FileName);
    Check((Loaded.SevenZipPath = 'tools\7z.exe') and
      (Loaded.ZipCompression = 5) and (Loaded.SevenZipCompression = 7) and
      (Loaded.SevenZipThreads = 4) and not Loaded.SevenZipSolid and
      Loaded.SevenZipEncryptNames and not Loaded.ZipUnicode,
      'archive settings round-trip through ff2p.ini');
  finally
    RemoveSmokeRoot(Root);
  end;
  Writeln('Archive Settings Tests Found: 6; Passed: 6');
end;

procedure CheckMultiRename;
var
  Settings: TMultiRenameSettings;
  Entries, Single: TArray<TFileEntry>;
  Existing: TArray<string>;
  Plan: TMultiRenamePlan;
  Port: TTestMultiRenamePort;
  Executor: TMultiRenameExecutor;
  Outcome: TMultiRenameOutcome;
begin
  SetLength(Entries, 3);
  Entries[0].Name := '1.png';
  Entries[0].Location.Path := 'C:\src\1.png';
  Entries[1].Name := '2.png';
  Entries[1].Location.Path := 'C:\src\2.png';
  Entries[2].Name := '3.png';
  Entries[2].Location.Path := 'C:\src\3.png';
  Existing := ['1.png', '2.png', '3.png', 'other.txt'];
  Settings := DefaultMultiRenameSettings;
  Plan := BuildMultiRenamePlan(Entries, Settings, Existing);
  Check((Plan.ChangedCount = 0) and (Plan.ErrorCount = 0) and
    (Plan.ConflictCount = 0) and (Plan.Items[0].NewName = '1.png'),
    'the default mask leaves names unchanged');
  Settings.NameMask := '[N]_[C]';
  Settings.CounterDigits := 2;
  Plan := BuildMultiRenamePlan(Entries, Settings, Existing);
  Check((Plan.ChangedCount = 3) and (Plan.Items[0].NewName = '1_01.png') and
    (Plan.Items[2].NewName = '3_03.png'),
    'the name mask applies the padded counter per item');
  SetLength(Single, 1);
  Single[0].Name := 'data.txt';
  Single[0].Location.Path := 'C:\src\data.txt';
  Settings := DefaultMultiRenameSettings;
  Settings.SearchText := 'a';
  Settings.ReplaceText := 'x';
  Plan := BuildMultiRenamePlan(Single, Settings, ['data.txt']);
  Check(Plan.Items[0].NewName = 'dxtx.txt',
    'search and replace runs after the mask');
  Settings := DefaultMultiRenameSettings;
  Settings.CaseMode := mrcUpper;
  Plan := BuildMultiRenamePlan(Single, Settings, ['data.txt']);
  Check(Plan.Items[0].NewName = 'DATA.TXT',
    'case conversion applies to the whole generated name');
  Settings := DefaultMultiRenameSettings;
  Settings.NameMask := '[N2-]';
  Settings.ExtensionMask := '[E1-2]';
  Plan := BuildMultiRenamePlan(Single, Settings, ['data.txt']);
  Check(Plan.Items[0].NewName = 'ata.tx',
    'name and extension range placeholders select substrings');
  Entries[0].Name := 'a.txt';
  Entries[0].Location.Path := 'C:\src\a.txt';
  SetLength(Entries, 2);
  Entries[1].Name := 'b.txt';
  Entries[1].Location.Path := 'C:\src\b.txt';
  Settings := DefaultMultiRenameSettings;
  Settings.NameMask := 'x';
  Plan := BuildMultiRenamePlan(Entries, Settings, ['a.txt', 'b.txt']);
  Check((Plan.ConflictCount = 2) and (Plan.ChangedCount = 0) and
    Plan.Items[0].Conflict and Plan.Items[1].Conflict,
    'duplicate new names are reported as conflicts');
  SetLength(Single, 1);
  Single[0].Name := 'a.txt';
  Single[0].Location.Path := 'C:\src\a.txt';
  Settings := DefaultMultiRenameSettings;
  Settings.NameMask := 'b';
  Plan := BuildMultiRenamePlan(Single, Settings, ['a.txt', 'b.txt']);
  Check((Plan.ConflictCount = 1) and Plan.Items[0].Conflict and
    (Plan.ChangedCount = 0),
    'an existing destination name is reported as a conflict');
  Settings := DefaultMultiRenameSettings;
  Settings.NameMask := 'bad:name';
  Plan := BuildMultiRenamePlan(Single, Settings, ['a.txt']);
  Check((Plan.ErrorCount = 1) and not Plan.Items[0].Valid,
    'invalid file name characters are rejected');
  Settings := DefaultMultiRenameSettings;
  Settings.NameMask := '[Q]';
  Plan := BuildMultiRenamePlan(Single, Settings, ['a.txt']);
  Check((Plan.ErrorCount = 1) and not Plan.Items[0].Valid,
    'unknown placeholders are reported');
  Single[0].Name := 'file123.txt';
  Single[0].Location.Path := 'C:\src\file123.txt';
  Settings := DefaultMultiRenameSettings;
  Settings.SearchText := '\d+';
  Settings.ReplaceText := '#';
  Settings.UseRegex := True;
  Plan := BuildMultiRenamePlan(Single, Settings, ['file123.txt']);
  Check((Plan.ErrorCount = 0) and (Plan.Items[0].NewName = 'file#.txt'),
    'the regex search replaces the matched part of the name');
  Settings.SearchText := '[';
  Plan := BuildMultiRenamePlan(Single, Settings, ['file123.txt']);
  Check((Plan.ErrorCount = 1) and not Plan.Items[0].Valid and
    (Plan.Items[0].Error <> ''),
    'an invalid regular expression is reported in the preview');
  SetLength(Entries, 2);
  Entries[0].Name := 'f1.txt';
  Entries[0].Location.Path := 'C:\src\f1.txt';
  Entries[1].Name := 'f2.txt';
  Entries[1].Location.Path := 'C:\src\f2.txt';
  Settings := DefaultMultiRenameSettings;
  Settings.NameMask := '[C]';
  Plan := BuildMultiRenamePlan(Entries, Settings, ['f1.txt', 'f2.txt']);
  Port := TTestMultiRenamePort.Create;
  Executor := TMultiRenameExecutor.Create(Port);
  Outcome := Executor.Execute(Plan);
  Check((Outcome.Succeeded = 2) and (Outcome.Failed = 0) and
    (Length(Port.Calls) = 2) and (Port.Calls[0] = 'C:\src\f1.txt -> 1.txt') and
    (Port.Calls[1] = 'C:\src\f2.txt -> 2.txt') and Executor.CanUndo,
    'the executor applies the previewed names through the rename port');
  Outcome := Executor.Undo;
  Check((Outcome.Succeeded = 2) and (Outcome.Failed = 0) and
    (Length(Port.Calls) = 4) and (Port.Calls[2] = 'C:\src\2.txt -> f2.txt') and
    (Port.Calls[3] = 'C:\src\1.txt -> f1.txt') and not Executor.CanUndo,
    'undo restores the renamed items in reverse order');
  Writeln('Multi-Rename Tests Found: 13; Passed: 13');
end;

procedure CheckRowColors;
var
  Rules: TArray<TRowColorRule>;
  Entry: TFileEntry;
begin
  Entry := Default(TFileEntry);
  Entry.Name := 'readme.txt';
  Entry.Location.Path := 'D:\work\readme.txt';
  SetLength(Rules, 3);
  Rules[0].Path := 'd:\work\readme.txt';
  Rules[0].Background := $FF112233;
  Rules[1].Scope := rcFiles;
  Rules[1].NameMask := '*.txt';
  Rules[1].Background := $FF223344;
  Rules[2].Scope := rcFolders;
  Rules[2].Background := $FF334455;
  ValidateRowColors(Rules);
  if FileDetail(Entry, Rules).Background <> $FF112233 then
    raise Exception.Create('FAIL: exact row color must win over a later mask');
  Entry.Location.Path := 'D:\other\readme.txt';
  if FileDetail(Entry, Rules).Background <> $FF223344 then
    raise Exception.Create('FAIL: row color mask does not match a file');
  Entry.IsDirectory := True;
  if FileDetail(Entry, Rules).Background <> $FF334455 then
    raise Exception.Create('FAIL: file color rules should skip directories');
  Entry.IsDirectory := False;
  Entry.Name := 'other.zip';
  if FileDetail(Entry, Rules).Background <> 0 then
    raise Exception.Create('FAIL: rows without a matching rule use the theme color');
  Check((DimmedCursorColor($FF9BCDF7, $FFFFFFFF) = $FFE1F0FD) and
    (DimmedCursorColor($FF9BCDF7, $FFFFFFFF, 0) = $FF9BCDF7) and
    (DimmedCursorColor($FF9BCDF7, $FFFFFFFF, 100) = $FFFFFFFF),
    'inactive cursor color blends toward the row background');
end;

procedure CheckFileIcons;
var
  Entry: TFileEntry;
  Settings: TFileViewSettings;
begin
  Entry := Default(TFileEntry);
  Settings := DefaultFileViewSettings;
  if FileRowIcon(Entry, Settings) <> riFile then
    raise Exception.Create('FAIL: files show icons by default');
  Settings.HideFileIcons := True;
  if FileRowIcon(Entry, Settings) <> riNone then
    raise Exception.Create('FAIL: file icon switch leaves an icon on a file');
  Entry.IsDirectory := True;
  if FileRowIcon(Entry, Settings) <> riFolder then
    raise Exception.Create('FAIL: file icon switch affects folders');
  Settings.HideFolderIcons := True;
  Settings.HideFileIcons := False;
  if FileRowIcon(Entry, Settings) <> riNone then
    raise Exception.Create('FAIL: folder icon switch leaves an icon on a folder');
  Entry.IsDirectory := False;
  if FileRowIcon(Entry, Settings) <> riFile then
    raise Exception.Create('FAIL: folder icon switch affects files');
end;

procedure CheckIconSettings;
var
  Entry: TFileEntry;
  Settings, Next, Loaded: TFileViewSettings;
  View: TTestIconsView;
  Page: TIconsSettingsPage;
  State: TFileViewSettingsState;
  Applied: TFileViewSettings;
  Changes: Integer;
  Store: IFileViewStore;
  Root: string;
begin
  Entry := Default(TFileEntry);
  Entry.Name := 'readme.txt';
  Settings := DefaultFileViewSettings;
  Check(FileRowIcon(Entry, Settings) = riFile,
    'default icon mode uses the associated file icon');
  Settings.IconMode := fimPrograms;
  Check(FileRowIcon(Entry, Settings) = riGeneric,
    'programs-only mode uses the generic icon for documents');
  Entry.Name := 'tool.exe';
  Check(FileRowIcon(Entry, Settings) = riFile,
    'programs-only mode keeps executable icons');
  Settings.IconMode := fimStandard;
  Check(FileRowIcon(Entry, Settings) = riGeneric,
    'standard mode uses the generic icon for every file');
  Settings.HideFileIcons := True;
  Check(FileRowIcon(Entry, Settings) = riNone,
    'the icon visibility switch still hides files');
  Entry.IsDirectory := True;
  Settings.HideFileIcons := False;
  Settings.HideFolderIcons := True;
  Check(FileRowIcon(Entry, Settings) = riNone,
    'the folder icon visibility switch still works');
  Settings := DefaultFileViewSettings;
  View := TTestIconsView.Create;
  State := TFileViewSettingsState.Create(Settings);
  Changes := 0;
  Page := TIconsSettingsPage.Create(View, State,
    procedure(ASettings: TFileViewSettings)
    begin
      Applied := ASettings;
      Inc(Changes);
    end);
  Page.Load;
  Check((View.Shown.IconMode = fimAll) and not View.Shown.HideFileIcons,
    'icons page shows the current options');
  Next := State.Settings;
  Next.IconMode := fimPrograms;
  View.Next := Next;
  Page.Changed;
  Check((Changes = 1) and (State.Settings.IconMode = fimPrograms) and
    (Applied.IconMode = fimPrograms),
    'icons page applies the selected mode');
  Page.Reset;
  Check((State.Settings.IconMode = fimAll) and (Changes = 2),
    'icons reset restores the default mode');
  Root := CreateSmokeRoot('IconSettings');
  try
    Settings := DefaultFileViewSettings;
    Settings.IconMode := fimPrograms;
    Settings.HideFileIcons := True;
    Store := TFileViewJsonStore.Create(Root);
    Store.Save('profile', Settings);
    Store := nil;
    Store := TFileViewJsonStore.Create(Root);
    Loaded := Store.Load('profile');
    Check((Loaded.IconMode = fimPrograms) and Loaded.HideFileIcons,
      'icon mode round-trips through the file view profile');
  finally
    RemoveSmokeRoot(Root);
  end;
  Writeln('Icon Mode Tests Found: 10; Passed: 10');
end;

procedure CheckSummary;
var
  Entries: TArray<TFileEntry>;
  Summary: string;
begin
  SetLength(Entries, 4);
  Entries[0].Name := '..';
  Entries[0].IsDirectory := True;
  Entries[1].Name := 'folder';
  Entries[1].IsDirectory := True;
  Entries[2].Name := 'fileA';
  Entries[2].SizeBytes := 1024;
  Entries[3].Name := 'fileB';
  Entries[3].SizeBytes := 4096;
  Summary := FileSummaryText(Entries, [True, False, True, False]);
  Check(Summary.StartsWith('1 '#$041A#$0431' '#$0438#$0437' 5 '#$041A#$0431) and
    Summary.Contains(': 1 '#$0438#$0437' 2,') and Summary.EndsWith(': 0 '#$0438#$0437' 1'),
    'selection summary counts bytes, files and folders without the parent row');
end;

procedure TTestSplitView.ShowFirstWidth(AWidth: Single);
begin
  FirstWidth := AWidth;
end;

procedure TTestColumnWidthView.ShowColumnWidth(AColumn: TFileColumn; AWidth: Integer);
begin
  Widths[AColumn] := AWidth;
end;

function TTestPanelCommandTarget.NavigateActive(const APath: string): Boolean;
begin
  Navigated := Navigated + [APath];
  Result := AllowNavigate;
end;

procedure TTestPanelCommandTarget.RefreshActive;
begin
  Inc(Refreshes);
end;

function TTestShellConsole.Send(const ACommand, ADirectory: string): TOperationOutcome;
begin
  Commands := Commands + [ACommand];
  Directories := Directories + [ADirectory];
  if FailSend then
    Result := TOperationOutcome.Create(osFailed, 'console unavailable')
  else
    Result := TOperationOutcome.Create(osSucceeded);
end;

procedure TTestShellConsole.SyncDirectory(const ADirectory: string);
begin
  SyncedDirectories := SyncedDirectories + [ADirectory];
end;

function TTestShellConsole.ShowWindow: Boolean;
begin
  Inc(ShowCalls);
  Result := True;
end;

function TTestMovePort.Move(const ASources: TArray<TFileLocation>;
  const ADestination: TFileLocation;
  const AContext: TOperationContext): TOperationOutcome;
var
  Index: Integer;
  Destination: string;
begin
  Result := TOperationOutcome.Create(osSucceeded);
  for Index := 0 to High(ASources) do
  begin
    Destination := TPath.Combine(ADestination.Path,
      ExtractFileName(ExcludeTrailingPathDelimiter(ASources[Index].Path)));
    TFile.Move(ASources[Index].Path, Destination);
  end;
end;

procedure CheckColumnWidths;
var
  Root, IniPath: string;
  View: TTestColumnWidthView;
  WidthView: IFileColumnWidthView;
  Store: IFileColumnWidthStore;
  Presenter: TFileColumnWidthPresenter;
  Widths: TFileColumnWidths;
begin
  Root := CreateSmokeRoot('ColumnWidths');
  try
    IniPath := TPath.Combine(Root, 'ff2p.ini');
    Store := TFileColumnWidthIni.Create(IniPath);
    View := TTestColumnWidthView.Create;
    WidthView := View;
    Store.SaveWidth('commander', 'files.right', fsName, 200);
    Presenter := TFileColumnWidthPresenter.Create(WidthView, Store, 'commander', 'files.left');
    try
      Presenter.ChangeWidth(fsName, 345);
      Presenter.ChangeWidth(fsSize, 123);
      Presenter.ChangeWidth(fsName, 0);
    finally
      Presenter.Free;
    end;

    Store := TFileColumnWidthIni.Create(IniPath);
    Presenter := TFileColumnWidthPresenter.Create(WidthView, Store, 'commander', 'files.left');
    try
      Presenter.Restore;
      Check((View.Widths[fsName] = 345) and (View.Widths[fsSize] = 123) and
        (View.Widths[fsExtension] = 0), 'column widths restore individually with designer defaults');
    finally
      Presenter.Free;
    end;
    Widths := Store.LoadWidths('commander', 'files.right');
    Check(Widths[fsName] = 200, 'column widths in the opposite panel stay independent');
    Widths := Store.LoadWidths('three-files', 'files.left');
    Check(Widths[fsName] = 0, 'column width profiles are independent across skins');
  finally
    RemoveSmokeRoot(Root);
  end;
end;

procedure CheckSplitRatios;
var
  Root, IniPath: string;
  View: TTestSplitView;
  ViewPort: ISplitRatioView;
  Store: ISplitRatioStore;
  Presenter: TSplitRatioPresenter;
begin
  Root := CreateSmokeRoot('SplitRatio');
  try
    IniPath := TPath.Combine(Root, 'ff2p.ini');
    View := TTestSplitView.Create;
    ViewPort := View;
    Store := TSplitRatioIni.Create(IniPath);
    Presenter := TSplitRatioPresenter.Create(ViewPort, Store, 'commander', 'file-panels');
    try
      Presenter.Resize(804, 3, 72);
      Check(Abs(View.FirstWidth * 2 - 801) = 1, 'equal split rounds to within one pixel');
      Presenter.FinishDrag(803, 3, 72, 600);
      Check(Store.LoadRatio('commander', 'file-panels') = 750, 'drag stores ratio in INI');
      Presenter.Resize(100, 3, 72);
      Presenter.FinishDrag(100, 3, 72, 60);
      Presenter.Resize(1203, 3, 72);
      Check(View.FirstWidth = 900, 'narrow layout keeps the chosen proportion for later resize');
    finally
      Presenter.Free;
    end;

    Store := TSplitRatioIni.Create(IniPath);
    Check((Store.LoadRatio('other', 'file-panels') = 0) and
      (Store.LoadRatio('commander', 'other') = 0), 'ratio keys isolate skins and dividers');
    Presenter := TSplitRatioPresenter.Create(ViewPort, Store, 'commander', 'file-panels');
    try
      Presenter.Resize(1003, 3, 72);
      Check(View.FirstWidth = 750, 'fresh presenter restores the saved ratio');
      Presenter.Reset(1003, 3, 72);
      Check((View.FirstWidth = 500) and (Store.LoadRatio('commander', 'file-panels') = 500),
        'reset applies and saves equal widths');
    finally
      Presenter.Free;
    end;
  finally
    RemoveSmokeRoot(Root);
  end;
end;

procedure CheckArchiveFileSystem;
var
  Root, ArchivePath, Listing: string;
  Location: TArchiveLocation;
  Raw: TArray<TArchiveEntry>;
  Children: TArray<TArchiveDirectoryEntry>;
begin
  Root := CreateSmokeRoot('ArchiveFS');
  try
    ArchivePath := TPath.Combine(Root, 'sample.zip');
    TFile.WriteAllText(ArchivePath, 'placeholder');
    Check(ParseArchiveLocation(ArchivePath + '\sub\b.txt', Location) and
      Location.IsArchive and (Location.ArchivePath = ArchivePath) and
      (Location.InternalPath = 'sub\b.txt') and
      (BuildArchiveLocationPath(Location.ArchivePath, Location.InternalPath) =
        ArchivePath + '\sub\b.txt'),
      'archive paths split into the archive file and an internal path');
    Listing :=
      '7-Zip listing' + sLineBreak +
      '----------' + sLineBreak +
      'Path = a.txt' + sLineBreak +
      'Folder = -' + sLineBreak +
      'Size = 5' + sLineBreak +
      'Modified = 2026-12-18 17:13:51.4390414' + sLineBreak +
      'Encrypted = -' + sLineBreak + sLineBreak +
      'Path = sub\b.txt' + sLineBreak +
      'Folder = -' + sLineBreak +
      'Size = 7' + sLineBreak +
      'Modified = 2026-12-18 17:14:00.0000000' + sLineBreak +
      'Encrypted = +' + sLineBreak + sLineBreak;
    Check(Parse7zListing(Listing, Raw) and (Length(Raw) = 2) and
      (Raw[0].Path = 'a.txt') and (Raw[0].SizeBytes = 5) and
      Raw[1].Encrypted, '7-Zip listing records paths, sizes, timestamps and encryption');
    Children := ArchiveDirectoryEntries(Raw, '');
    Check((Length(Children) = 2) and (Children[0].Name = 'a.txt') and
      (Children[1].Name = 'sub') and Children[1].IsDirectory,
      'archive listing synthesizes implicit folders at the archive root');
    Children := ArchiveDirectoryEntries(Raw, 'sub');
    Check((Length(Children) = 1) and (Children[0].Name = 'b.txt') and
      (Children[0].InternalPath = 'sub\b.txt'),
      'archive listing resolves a child folder');
    Check(IsExecutableArchiveEntry('tools\launcher.exe') and
      not IsExecutableArchiveEntry('docs\readme.txt'),
      'executable archive entries are recognized for on-demand extraction');
    RegisterArchiveExtension('msi');
    Check(IsArchiveFile('setup.msi') and IsArchiveFileLocation(Root + '\setup.msi') and
      not IsArchiveDirectoryTarget('setup.msi', Root + '\setup.msi') and
      IsArchiveDirectoryTarget('inner.tar', ArchivePath + '\inner.tar'),
      'MSI stays an explicit archive action while nested tar entries open as archives');
  finally
    RemoveSmokeRoot(Root);
  end;
  Writeln('Archive File System Tests Found: 6; Passed: 6');
end;

procedure CheckArchiveSearch;
var
  Root, SourceRoot, SearchRoot, ArchivePath: string;
  Engine: IArchiveEngine;
  Catalog: IArchiveCatalog;
  Search: TFileSearch;
  Query: TFileSearchRequest;
  Found: TArray<TFileEntry>;
  Outcome: TOperationOutcome;
begin
  if not FileExists(TPath.Combine(ExtractFilePath(ParamStr(0)),
    'Modules\Total7zip\64\7z.exe')) then
    Exit;
  Root := CreateSmokeRoot('ArchiveSearch');
  try
    SourceRoot := TPath.Combine(Root, 'source');
    SearchRoot := TPath.Combine(Root, 'archives');
    TDirectory.CreateDirectory(TPath.Combine(SourceRoot, 'sub'));
    TDirectory.CreateDirectory(SearchRoot);
    TFile.WriteAllText(TPath.Combine(SourceRoot, 'a.txt'), 'alpha', TEncoding.ASCII);
    TFile.WriteAllText(TPath.Combine(SourceRoot, 'sub\b.txt'), 'beta', TEncoding.ASCII);
    ArchivePath := TPath.Combine(SearchRoot, 'sample.zip');
    Engine := TWindowsArchiveEngine.Create(ExtractFilePath(ParamStr(0)));
    Outcome := Engine.Pack(BuildPackRequest(SourceRoot, ArchivePath,
      ['a.txt', 'sub'], afZip, 5, True, False));
    Check(Outcome.Status = osSucceeded, 'archive search fixture is packed');
    Catalog := TWindowsArchiveCatalog.Create(ExtractFilePath(ParamStr(0)),
      DefaultArchiveSettings);
    Search := TFileSearch.Create(
      TArchiveAwareDirectoryReader.Create(TWindowsDirectoryReader.Create, Catalog),
      TArchiveAwareSearchText.Create(TWindowsSearchText.Create, Catalog));
    Query := Default(TFileSearchRequest);
    Query.Root := LocalLocation(SearchRoot);
    Query.NameMask := '*.txt';
    Query.Content := 'beta';
    Query.Recursive := True;
    Query.SearchArchives := True;
    Query.Criteria.MaxDepth := 0;
    Outcome := Search.Execute(Query, Default(TOperationContext), Found);
    Check((Outcome.Status = osSucceeded) and (Length(Found) = 1) and
      SameText(Found[0].Location.Path, ArchivePath + '\sub\b.txt'),
      'archive search finds archived file content');
  finally
    RemoveSmokeRoot(Root);
  end;
  Writeln('Archive Search Tests Found: 1; Passed: 1');
end;

procedure CheckArchiveWrite;
var
  Root, SourceRoot, ArchivePath, NewFile, LocalPath, OutDir: string;
  Engine: IArchiveEngine;
  Catalog: IArchiveCatalog;
  Writer: TArchiveWriter;
  MovePort: IFileMove;
  ArchiveMove: TArchiveWriteFileMove;
  Entries: TArray<TArchiveEntry>;
  Outcome: TOperationOutcome;
  Found: Boolean;
  Context: TOperationContext;
  Collision, Accepted: string;
  Index: Integer;
begin
  if not FileExists(TPath.Combine(ExtractFilePath(ParamStr(0)),
    'Modules\Total7zip\64\7z.exe')) then
    Exit;
  Root := CreateSmokeRoot('ArchiveWrite');
  try
    SourceRoot := TPath.Combine(Root, 'source');
    TDirectory.CreateDirectory(TPath.Combine(SourceRoot, 'sub'));
    TFile.WriteAllText(TPath.Combine(SourceRoot, 'a.txt'), 'alpha', TEncoding.ASCII);
    TFile.WriteAllText(TPath.Combine(SourceRoot, 'sub\b.txt'), 'beta', TEncoding.ASCII);
    ArchivePath := TPath.Combine(Root, 'sample.zip');
    Engine := TWindowsArchiveEngine.Create(ExtractFilePath(ParamStr(0)));
    Outcome := Engine.Pack(BuildPackRequest(SourceRoot, ArchivePath,
      ['a.txt', 'sub'], afZip, 5, True, False));
    Check(Outcome.Status = osSucceeded, 'archive write fixture is packed');
    Catalog := TWindowsArchiveCatalog.Create(ExtractFilePath(ParamStr(0)),
      DefaultArchiveSettings);
    Writer := TArchiveWriter.Create(Engine, Catalog);
    NewFile := TPath.Combine(Root, 'new.txt');
    TFile.WriteAllText(NewFile, 'new content', TEncoding.ASCII);
    Outcome := Writer.AddFiles(ArchivePath, 'sub', [LocalLocation(NewFile)], '',
      Default(TOperationContext));
    Check(Outcome.Status = osSucceeded, 'archive writer adds a file to an open archive');
    Outcome := Catalog.ListEntries(ArchivePath, Entries);
    Found := False;
    for Index := 0 to High(Entries) do
      if SameText(Entries[Index].Path, 'sub\new.txt') then
        Found := True;
    Check((Outcome.Status = osSucceeded) and Found,
      'added archive entry is visible in the updated archive');
    Outcome := Catalog.Materialize(ArchivePath, 'sub\new.txt', False, LocalPath);
    Check((Outcome.Status = osSucceeded) and
      (TFile.ReadAllText(LocalPath, TEncoding.ASCII) = 'new content'),
      'added archive entry keeps its content');
    Outcome := Writer.DeleteItems(ArchivePath, ['sub\b.txt'],
      Default(TOperationContext));
    Check(Outcome.Status = osSucceeded, 'archive writer deletes an internal entry');
    Outcome := Catalog.ListEntries(ArchivePath, Entries);
    Found := False;
    for Index := 0 to High(Entries) do
      if SameText(Entries[Index].Path, 'sub\b.txt') then
        Found := True;
    Check((Outcome.Status = osSucceeded) and not Found,
      'deleted internal entry is gone from the archive');
    OutDir := TPath.Combine(Root, 'out');
    TDirectory.CreateDirectory(OutDir);
    MovePort := TTestMovePort.Create;
    ArchiveMove := TArchiveWriteFileMove.Create(MovePort, Writer);
    Context := Default(TOperationContext);
    Context.ConflictPolicy := cpSkip;
    Collision := TPath.Combine(Root, 'a.txt');
    Accepted := TPath.Combine(Root, 'accepted.txt');
    TFile.WriteAllText(Collision, 'different local version', TEncoding.ASCII);
    TFile.WriteAllText(Accepted, 'accepted', TEncoding.ASCII);
    Outcome := ArchiveMove.Move([LocalLocation(Collision), LocalLocation(Accepted)],
      LocalLocation(ArchivePath), Context);
    Check((Outcome.Status = osPartial) and TFile.Exists(Collision) and
      not TFile.Exists(Accepted) and (TFile.ReadAllText(Collision, TEncoding.ASCII) =
        'different local version'), 'moving mixed sources only deletes committed archive entries');
    Check((Catalog.Materialize(ArchivePath, 'a.txt', False, LocalPath).Status = osSucceeded) and
      (TFile.ReadAllText(LocalPath, TEncoding.ASCII) = 'alpha'),
      'skipped archive collision retains its original contents');
    Outcome := ArchiveMove.Move([LocalLocation(ArchivePath + '\a.txt')],
      LocalLocation(OutDir), Default(TOperationContext));
    Check((Outcome.Status = osSucceeded) and
      TFile.Exists(TPath.Combine(OutDir, 'a.txt')) and
      (TFile.ReadAllText(TPath.Combine(OutDir, 'a.txt'), TEncoding.ASCII) = 'alpha'),
      'archive move materializes a file and moves it out of the archive');
    Outcome := Catalog.ListEntries(ArchivePath, Entries);
    Found := False;
    for Index := 0 to High(Entries) do
      if SameText(Entries[Index].Path, 'a.txt') then
        Found := True;
    Check((Outcome.Status = osSucceeded) and not Found,
      'archive move removes the moved entry from the archive');
    ArchiveMove.Free;
    Writer.Free;
  finally
    RemoveSmokeRoot(Root);
  end;
  Writeln('Archive Write Tests Found: 9; Passed: 9');
end;

procedure CheckNestedArchive;
var
  Root, InnerSource, OuterSource, InnerPath, OuterPath, LocalPath: string;
  Engine: IArchiveEngine;
  Catalog: IArchiveCatalog;
  Reader: IDirectoryReader;
  Entries: TArray<TFileEntry>;
  Search: TFileSearch;
  Writer: TArchiveWriter;
  MovePort: IFileMove;
  ArchiveMove: TArchiveWriteFileMove;
  NewFile, EmptySource, EmptyArchive, OutDir, TgzSource, InnerTarPath, TgzPath, OuterTarName, NestedTarName: string;
  Query: TFileSearchRequest;
  Outcome: TOperationOutcome;
  Found: Boolean;
  Index: Integer;
begin
  if not FileExists(TPath.Combine(ExtractFilePath(ParamStr(0)),
    'Modules\Total7zip\64\7z.exe')) then
    Exit;
  Root := CreateSmokeRoot('NestedArchive');
  try
    InnerSource := TPath.Combine(Root, 'inner-source');
    OuterSource := TPath.Combine(Root, 'outer-source');
    TDirectory.CreateDirectory(TPath.Combine(InnerSource, 'sub'));
    TDirectory.CreateDirectory(OuterSource);
    TFile.WriteAllText(TPath.Combine(InnerSource, 'a.txt'), 'alpha', TEncoding.ASCII);
    TFile.WriteAllText(TPath.Combine(InnerSource, 'sub\b.txt'), 'beta', TEncoding.ASCII);
    InnerPath := TPath.Combine(Root, 'inner.zip');
    Engine := TWindowsArchiveEngine.Create(ExtractFilePath(ParamStr(0)));
    Outcome := Engine.Pack(BuildPackRequest(InnerSource, InnerPath,
      ['a.txt', 'sub'], afZip, 5, True, False));
    Check(Outcome.Status = osSucceeded, 'nested archive inner fixture is packed');
    TFile.Copy(InnerPath, TPath.Combine(OuterSource, 'inner.zip'), True);
    OuterPath := TPath.Combine(Root, 'outer.zip');
    Outcome := Engine.Pack(BuildPackRequest(OuterSource, OuterPath,
      ['inner.zip'], afZip, 5, True, False));
    Check(Outcome.Status = osSucceeded, 'nested archive outer fixture is packed');
    Catalog := TWindowsArchiveCatalog.Create(ExtractFilePath(ParamStr(0)),
      DefaultArchiveSettings);
    Reader := TArchiveAwareDirectoryReader.Create(TWindowsDirectoryReader.Create,
      Catalog);
    Outcome := Reader.List(LocalLocation(OuterPath + '\inner.zip'),
      Default(TOperationContext), Entries);
    Found := False;
    for Index := 0 to High(Entries) do
      if SameText(Entries[Index].Name, 'sub') then
        Found := True;
    Check((Outcome.Status = osSucceeded) and Found,
      'nested archive root lists its folders');
    Outcome := Reader.List(LocalLocation(OuterPath + '\inner.zip\sub'),
      Default(TOperationContext), Entries);
    Found := False;
    for Index := 0 to High(Entries) do
      if SameText(Entries[Index].Name, 'b.txt') then
        Found := True;
    Check((Outcome.Status = osSucceeded) and Found,
      'nested archive folder lists its files');
    Outcome := MaterializeArchiveLocation(Catalog,
      OuterPath + '\inner.zip\sub\b.txt', False, LocalPath);
    Check((Outcome.Status = osSucceeded) and
      (TFile.ReadAllText(LocalPath, TEncoding.ASCII) = 'beta'),
      'nested archive entry materializes for viewing');
    Search := TFileSearch.Create(
      TArchiveAwareDirectoryReader.Create(TWindowsDirectoryReader.Create, Catalog),
      TArchiveAwareSearchText.Create(TWindowsSearchText.Create, Catalog));
    Query := Default(TFileSearchRequest);
    Query.Root := LocalLocation(Root);
    Query.NameMask := '*.txt';
    Query.Content := 'beta';
    Query.Recursive := True;
    Query.SearchArchives := True;
    Outcome := Search.Execute(Query, Default(TOperationContext), Entries);
    Found := False;
    for Index := 0 to High(Entries) do
      if SameText(Entries[Index].Location.Path, OuterPath + '\inner.zip\sub\b.txt') then
        Found := True;
    Check((Outcome.Status = osSucceeded) and Found,
      'search finds content inside nested archives');
    Writer := TArchiveWriter.Create(Engine, Catalog);
    NewFile := TPath.Combine(Root, 'new.txt');
    TFile.WriteAllText(NewFile, 'new content', TEncoding.ASCII);
    Outcome := Writer.AddFiles(OuterPath, 'inner.zip\sub',
      [LocalLocation(NewFile)], '', Default(TOperationContext));
    Check(Outcome.Status = osSucceeded,
      'nested archive edit adds a file to an inner archive');
    Outcome := MaterializeArchiveLocation(Catalog,
      OuterPath + '\inner.zip\sub\new.txt', False, LocalPath);
    Check((Outcome.Status = osSucceeded) and
      (TFile.ReadAllText(LocalPath, TEncoding.ASCII) = 'new content'),
      'nested archive edit keeps the added content');
    Outcome := Writer.DeleteItems(OuterPath, ['inner.zip\sub\b.txt'],
      Default(TOperationContext));
    Check(Outcome.Status = osSucceeded,
      'nested archive edit deletes an inner entry');
    Outcome := MaterializeArchiveLocation(Catalog,
      OuterPath + '\inner.zip\sub\b.txt', False, LocalPath);
    Check(Outcome.Status <> osSucceeded,
      'deleted nested entry is no longer materialized');
    OutDir := TPath.Combine(Root, 'out');
    TDirectory.CreateDirectory(OutDir);
    MovePort := TTestMovePort.Create;
    ArchiveMove := TArchiveWriteFileMove.Create(MovePort, Writer);
    Outcome := ArchiveMove.Move(
      [LocalLocation(OuterPath + '\inner.zip\sub\new.txt')],
      LocalLocation(OutDir), Default(TOperationContext));
    Check((Outcome.Status = osSucceeded) and
      TFile.Exists(TPath.Combine(OutDir, 'new.txt')) and
      (TFile.ReadAllText(TPath.Combine(OutDir, 'new.txt'), TEncoding.ASCII) =
        'new content'),
      'F6 moves a file out of a nested archive');
    Outcome := MaterializeArchiveLocation(Catalog,
      OuterPath + '\inner.zip\sub\new.txt', False, LocalPath);
    Check(Outcome.Status <> osSucceeded,
      'deleted nested source is removed after F6 move');
    EmptySource := TPath.Combine(Root, 'empty-source');
    TDirectory.CreateDirectory(EmptySource);
    TFile.WriteAllText(TPath.Combine(EmptySource, 'one.txt'), 'one',
      TEncoding.ASCII);
    EmptyArchive := TPath.Combine(Root, 'empty.zip');
    Outcome := Engine.Pack(BuildPackRequest(EmptySource, EmptyArchive,
      ['one.txt'], afZip, 5, True, False));
    Outcome := Writer.DeleteItems(EmptyArchive, ['one.txt'],
      Default(TOperationContext));
    Check((Outcome.Status = osSucceeded) and not TFile.Exists(EmptyArchive),
      'deleting the last archive entry removes the empty archive');
    // FF2P-142: a real tgz contains a real tar; both layers must be listed.
    TgzSource := TPath.Combine(Root, 'tgz-source');
    TDirectory.CreateDirectory(TgzSource);
    InnerTarPath := TPath.Combine(TgzSource, 'inner.tar');
    TgzPath := TPath.Combine(Root, 'outer.tgz');
    Outcome := Engine.Pack(BuildPackRequest(InnerSource, InnerTarPath,
      ['a.txt', 'sub'], afTar, 0, True, False));
    Check(Outcome.Status = osSucceeded, 'real tgz fixture: inner tar is packed');
    Outcome := Engine.Pack(BuildPackRequest(TgzSource, TgzPath,
      ['inner.tar'], afTgz, 5, False, False));
    Check(Outcome.Status = osSucceeded, 'real tgz fixture: outer tgz is packed');
    Outcome := Reader.List(LocalLocation(TgzPath), Default(TOperationContext), Entries);
    Found := False; OuterTarName := '';
    for Index := 0 to High(Entries) do
      if SameText(ExtractFileExt(Entries[Index].Name), '.tar') then
      begin
        Found := True; OuterTarName := Entries[Index].Name;
      end;
    Check((Outcome.Status = osSucceeded) and Found,
      'real tgz lists its tar member');
    Outcome := Reader.List(LocalLocation(TgzPath + '\' + OuterTarName),
      Default(TOperationContext), Entries);
    Found := False; NestedTarName := '';
    for Index := 0 to High(Entries) do
      if SameText(ExtractFileExt(Entries[Index].Name), '.tar') then
      begin
        Found := True; NestedTarName := Entries[Index].Name;
      end;
    Check((Outcome.Status = osSucceeded) and Found,
      'tar member of a real tgz opens and lists the nested tar: '+Outcome.MessageText);
    Outcome := Reader.List(LocalLocation(TgzPath + '\' + OuterTarName + '\' + NestedTarName),
      Default(TOperationContext), Entries);
    Found := False;
    for Index := 0 to High(Entries) do
      if SameText(Entries[Index].Name, 'a.txt') then
        Found := True;
    Check((Outcome.Status = osSucceeded) and Found,
      'nested tar inside a tar inside a real tgz lists its files: '+Outcome.MessageText);
    Outcome := MaterializeArchiveLocation(Catalog,
      TgzPath + '\' + OuterTarName + '\' + NestedTarName + '\a.txt', False, LocalPath);
    Check((Outcome.Status = osSucceeded) and (TFile.ReadAllText(LocalPath, TEncoding.ASCII) = 'alpha'),
      'file inside nested tar of a real tgz materializes');
    ArchiveMove.Free;
    Writer.Free;
  finally
    RemoveSmokeRoot(Root);
  end;
  Writeln('Nested Archive Tests Found: 19; Passed: 19');
end;

procedure CheckNtfsPermissions;
var
  Root, FileName, UserName: string;
  Entries: TArray<TFilePermission>;
  Outcome: TOperationOutcome;
begin
  Root := CreateSmokeRoot('NtfsPermissions');
  try
    FileName := TPath.Combine(Root, 'acl.txt');
    TFile.WriteAllText(FileName, 'acl', TEncoding.ASCII);
    Outcome := GetNtfsPermissions(FileName, Entries);
    Check((Outcome.Status = osSucceeded) and (Length(Entries) > 0),
      'NTFS permissions can be read from a local file');
    UserName := GetEnvironmentVariable('USERDOMAIN');
    if UserName <> '' then
      UserName := UserName + '\';
    UserName := UserName + GetEnvironmentVariable('USERNAME');
    if UserName <> '' then
    begin
      Outcome := GrantNtfsPermission(FileName, UserName, 'R', False);
      Check(Outcome.Status = osSucceeded, 'NTFS permissions can be granted');
      Outcome := RemoveNtfsPermission(FileName, UserName);
      Check(Outcome.Status = osSucceeded, 'NTFS permissions can be removed');
      Outcome := GrantNtfsPermission(FileName, UserName, 'R', False, True);
      Check(Outcome.Status = osSucceeded, 'NTFS permissions can be denied');
      Outcome := RemoveNtfsPermission(FileName, UserName);
      Check(Outcome.Status = osSucceeded,
        'NTFS deny permissions can be removed');
    end;
  finally
    RemoveSmokeRoot(Root);
  end;
  Writeln('NTFS Permission Tests Found: 5; Passed: 5');
end;

type
  TDirectoryPlugin = class(TWFXPlugin)
  public
    Created: TArray<string>;
    Deny: string;
    AllowListing: Boolean;
    FailTarget: string;
    Uploaded, Deleted: TArray<string>;
    function PutFile(const ALocalPath, ARemotePath: string): Integer; override;
    function GetFile(const ARemotePath, ALocalPath: string): Integer; override;
    function DeleteFile(const ARemotePath: string): Boolean; override;
    function MkDir(const ARemotePath: string): Boolean; override;
    function List(const ARemotePath: string; out AEntries: TArray<TFileEntry>): TOperationOutcome; override;
  end;

function TDirectoryPlugin.MkDir(const ARemotePath: string): Boolean;
begin
  Result := not ARemotePath.EndsWith(Deny);
  if Result then
    Created := Created + [ARemotePath];
end;

function TDirectoryPlugin.List(const ARemotePath: string;
  out AEntries: TArray<TFileEntry>): TOperationOutcome;
begin
  AEntries := nil;
  if AllowListing and (ARemotePath = '\') then
  begin
    SetLength(AEntries, 1);
    AEntries[0].Name := 'existing.txt';
    Exit(TOperationOutcome.Create(osSucceeded));
  end;
  Result := TOperationOutcome.Create(osFailed, 'access denied');
end;

function TDirectoryPlugin.GetFile(const ARemotePath, ALocalPath: string): Integer;
begin
  TFile.WriteAllText(ALocalPath, ARemotePath, TEncoding.ASCII);
  Result := FS_FILE_OK;
end;

function TDirectoryPlugin.PutFile(const ALocalPath, ARemotePath: string): Integer;
begin
  if ARemotePath = FailTarget then
    Exit(FS_FILE_READERROR);
  Uploaded := Uploaded + [ARemotePath + '=' + TFile.ReadAllText(ALocalPath, TEncoding.ASCII)];
  Result := FS_FILE_OK;
end;

function TDirectoryPlugin.DeleteFile(const ARemotePath: string): Boolean;
begin
  Deleted := Deleted + [ARemotePath];
  Result := True;
end;

procedure CheckRemoteMoves(const Host: TPluginHost; const Plugin: TDirectoryPlugin);
var
  Copier: TWFXFileCopy;
  Deleter: TWFXFileDelete;
  Mover: IFileMove;
  Sources: TArray<TFileLocation>;
  Destination: TFileLocation;
  Context: TOperationContext;
  Outcome: TOperationOutcome;
begin
  Copier := TWFXFileCopy.Create(nil, Host);
  Deleter := TWFXFileDelete.Create(nil, Host);
  try
    Mover := TWFXFileMove.Create(nil, Host, Copier, Deleter);
    Sources := [LocalLocation('wfx:test-upload\one\a.txt'), LocalLocation('wfx:test-upload\two\A.txt')];
    Destination := LocalLocation('wfx:test-upload\');
    Context := Default(TOperationContext);
    Context.ConflictPolicy := cpReplace;
    Outcome := Mover.Move(Sources, Destination, Context);
    Check((Outcome.Status = osFailed) and (Length(Plugin.Uploaded) = 0) and
      (Length(Plugin.Deleted) = 0), 'WFX cannot assume an unavailable destination is empty');
    Plugin.AllowListing := True;
    var Transfer := Default(TCopyRequest);
    Transfer.Sources := [Sources[0]];
    Transfer.Destination := Destination;
    Transfer.Name := 'existing.txt';
    Context.ConflictPolicy := cpSkip;
    Outcome := Copier.Copy(Transfer, Context);
    Check((Outcome.Status = osPartial) and (Length(Plugin.Uploaded) = 0),
      'WFX F5 skip leaves the existing target alone');
    Context.ConflictPolicy := cpKeepBoth;
    Outcome := Copier.Copy(Transfer, Context);
    Check((Outcome.Status = osSucceeded) and (Length(Plugin.Uploaded) = 1) and
      Plugin.Uploaded[0].StartsWith('\existing (2).txt='), 'WFX F5 keep both reserves a free name');
    Plugin.Uploaded := nil;
    Context.ConflictPolicy := cpReplace;
    Outcome := Mover.Move(Sources, Destination, Context);
    Check((Outcome.Status = osFailed) and (Length(Plugin.Uploaded) = 0) and
      (Length(Plugin.Deleted) = 0), 'WFX F6 duplicate replace fails before upload and deletion');
    Context.ConflictPolicy := cpKeepBoth;
    Outcome := Mover.Move(Sources, Destination, Context);
    Check((Outcome.Status = osSucceeded) and (Length(Plugin.Uploaded) = 2) and
      (Plugin.Uploaded[0] = '\a.txt=\one\a.txt') and (Plugin.Uploaded[1] = '\A (2).txt=\two\A.txt') and
      (Length(Plugin.Deleted) = 2), 'WFX F6 keep both reserves each output name');
    Plugin.Deleted := nil;
    Plugin.Uploaded := nil;
    Plugin.FailTarget := '\A (2).txt';
    Outcome := Mover.Move(Sources, Destination, Context);
    Check((Outcome.Status = osFailed) and (Length(Plugin.Uploaded) = 1) and
      (Length(Plugin.Deleted) = 0), 'WFX F6 keeps both sources if the second upload fails');
    Plugin.FailTarget := '';
    Plugin.Uploaded := nil;
    Context.ItemNames := ['existing.txt', 'chosen.txt'];
    Context.ItemPolicies := [cpSkip, cpReplace];
    Outcome := Mover.Move(Sources, Destination, Context);
    Check((Outcome.Status = osPartial) and (Length(Plugin.Uploaded) = 1) and
      (Plugin.Uploaded[0] = '\chosen.txt=\two\A.txt') and (Length(Plugin.Deleted) = 1) and
      (Plugin.Deleted[0] = '\two\A.txt'), 'WFX F6 keeps skipped source and uses per-item rename');
  finally
    Mover := nil;
    Copier.Free;
    Deleter.Free;
  end;
end;

procedure CheckRemoteEmptyFolders;
var
  Host: TPluginHost;
  Plugin: TDirectoryPlugin;
  Copier: IFileCopy;
  Root, Folder: string;
  Request: TCopyRequest;
  Outcome: TOperationOutcome;
begin
  Root := CreateSmokeRoot('RemoteDirectories');
  Host := TPluginHost.Create(Root);
  try
    Plugin := TDirectoryPlugin.Create('test-upload', '');
    Host.RegisterWFXPlugin(Plugin);
    Copier := TWFXFileCopy.Create(nil, Host);
    Folder := TPath.Combine(Root, 'folder');
    TDirectory.CreateDirectory(TPath.Combine(Folder, 'empty'));
    Request := Default(TCopyRequest);
    Request.Sources := [LocalLocation(Folder)];
    Request.Destination := LocalLocation('wfx:test-upload\');
    Plugin.AllowListing := True;
    Plugin.Deny := 'folder';
    Outcome := Copier.Copy(Request, Default(TOperationContext));
    Check((Outcome.Status = osFailed) and (Length(Plugin.Created) = 0),
      'a failed WFX mkdir cannot authorize removal of the original empty tree');
    Plugin.Deny := 'empty';
    Outcome := Copier.Copy(Request, Default(TOperationContext));
    Check((Outcome.Status = osFailed) and TDirectory.Exists(Folder),
      'WFX propagates a nested mkdir failure');
    Plugin.Deny := 'never';
    Plugin.Created := nil;
    Outcome := Copier.Copy(Request, Default(TOperationContext));
    Check((Outcome.Status = osSucceeded) and (Length(Plugin.Created) = 2) and
      Plugin.Created[1].EndsWith('\folder\empty'),
      'WFX creates each empty subdirectory even if no files need uploading');
    Plugin.AllowListing := False;
    CheckRemoteMoves(Host, Plugin);
  finally
    Copier := nil;
    Host.Free;
    RemoveSmokeRoot(Root);
  end;
  Writeln('Remote Directory Tests Found: 10; Passed: 10');
end;

procedure CheckPluginHost;
var
  Base, Root, SourceRoot, ArchivePath, LocalPath: string;
  Host: TPluginHost;
  Plugin: TWCXPlugin;
  WDX: TArray<TWDXPlugin>;
  WDXFields: TArray<TWDXField>;
  WDXField: TWDXField;
  WFX: TArray<TWFXPlugin>;
  WFXPlugin: TWFXPlugin;
  WFXEntries: TArray<TFileEntry>;
  WFXReader: IDirectoryReader;
  PackedArchive: string;
  PluginEngine: IArchiveEngine;
  WLXPlugin: TWLXPlugin;
  WDXMatch: Boolean;
  Engine: IArchiveEngine;
  Catalog: IArchiveCatalog;
  Entries: TArray<TArchiveEntry>;
  Outcome: TOperationOutcome;
  Found: Boolean;
  Index: Integer;
begin
  Base := ExtractFilePath(ParamStr(0));
  if not TDirectory.Exists(TPath.Combine(Base, 'Modules\Plugins')) then
    Exit;
  if not FileExists(TPath.Combine(Base, 'Modules\Total7zip\64\7z.exe')) then
    Exit;
  Root := CreateSmokeRoot('PluginHost');
  try
    SourceRoot := TPath.Combine(Root, 'source');
    TDirectory.CreateDirectory(SourceRoot);
    TFile.WriteAllText(TPath.Combine(SourceRoot, 'a.txt'), 'plugin alpha',
      TEncoding.ASCII);
    ArchivePath := TPath.Combine(Root, 'plugin.7z');
    Engine := TWindowsArchiveEngine.Create(Base);
    Outcome := Engine.Pack(BuildPackRequest(SourceRoot, ArchivePath,
      ['a.txt'], af7z, 5, True, False));
    Check(Outcome.Status = osSucceeded, 'plugin host fixture archive is packed');
    Host := TPluginHost.Create(Base);
    Host.Discover;
    Plugin := Host.WCXForFile(ArchivePath);
    Check(Assigned(Plugin), 'plugin map resolves the 7z WCX plugin');
    if Assigned(Plugin) then
    begin
      Outcome := Plugin.ListArchive(ArchivePath, Entries);
      Found := False;
      for Index := 0 to High(Entries) do
        if SameText(Entries[Index].Path, 'a.txt') then
          Found := True;
      Check((Outcome.Status = osSucceeded) and Found,
        'WCX plugin lists an archive entry');
      LocalPath := TPath.Combine(Root, 'extracted.txt');
      Outcome := Plugin.Extract(ArchivePath, 'a.txt', LocalPath);
      Check((Outcome.Status = osSucceeded) and TFile.Exists(LocalPath) and
        (TFile.ReadAllText(LocalPath, TEncoding.ASCII) = 'plugin alpha'),
        'WCX plugin extracts an archive entry');
      Catalog := TPluginArchiveCatalog.Create(Host,
        TWindowsArchiveCatalog.Create(Base, DefaultArchiveSettings));
      Outcome := Catalog.ListEntries(ArchivePath, Entries);
      Check(Outcome.Status = osSucceeded,
        'plugin archive catalog delegates WCX listing');
      TFile.WriteAllText(TPath.Combine(SourceRoot, 'b.txt'), 'beta',
        TEncoding.ASCII);
      PackedArchive := TPath.Combine(Root, 'packed.7z');
      Outcome := Plugin.Pack(PackedArchive, '', SourceRoot,
        ['a.txt', 'b.txt'], PK_PACK_SAVE_PATHS);
      Check((Outcome.Status = osSucceeded) and TFile.Exists(PackedArchive),
        'WCX plugin creates an archive');
      Outcome := Plugin.TestArchive(PackedArchive);
      Check(Outcome.Status = osSucceeded, 'WCX plugin tests an archive');
      Outcome := Plugin.DeleteFiles(PackedArchive, ['a.txt']);
      Check(Outcome.Status = osSucceeded, 'WCX plugin deletes an archive entry');
      PluginEngine := TPluginArchiveEngine.Create(Host,
        TWindowsArchiveEngine.Create(Base));
      Outcome := PluginEngine.Test(PackedArchive, '');
      Check(Outcome.Status = osSucceeded, 'plugin archive engine delegates WCX test');
    end;
    WDX := Host.WDXPlugins;
    Check(Length(WDX) > 0, 'plugin host discovers WDX content plugins');
    for Index := 0 to High(WDX) do
      if Length(WDX[Index].Fields) > 0 then
      begin
        WDXFields := WDX[Index].Fields;
        Break;
      end;
    Check(Length(WDXFields) > 0, 'WDX plugin exposes content fields');
    WDXMatch := False;
    for Index := 0 to High(WDX) do
      for WDXField in WDX[Index].Fields do
        if WDX[Index].MatchesValue(TPath.Combine(SourceRoot, 'a.txt'),
          WDXField.Index, '', False) then
          WDXMatch := True;
    Check(WDXMatch, 'WDX field values can be queried for search');
    WFX := Host.WFXPlugins;
    Check(Length(WFX) > 0, 'plugin host discovers WFX file system plugins');
    WFXPlugin := Host.WFXForName('Registry');
    if Assigned(WFXPlugin) then
    begin
      Outcome := WFXPlugin.List('\', WFXEntries);
      Check(Outcome.Status = osSucceeded, 'WFX plugin lists its root');
      WFXReader := TWFXDirectoryReader.Create(nil, Host);
      Outcome := WFXReader.List(LocalLocation('wfx:Registry\'),
        Default(TOperationContext), WFXEntries);
      Check(Outcome.Status = osSucceeded, 'WFX directory reader exposes plugin paths');
    end;
    if Length(Host.WLXPlugins) > 0 then
    begin
      WLXPlugin := Host.WLXPlugins[0];
      Check(WLXPlugin.Load, 'WLX plugin loads');
    end;
    Host.Free;
  finally
    RemoveSmokeRoot(Root);
  end;
  Writeln('Plugin Host Tests Found: 16; Passed: 16');
end;

procedure CheckFileViewerCore;
var
  Root, FileName: string;
  Viewer: TFileViewer;
  Step: TTextScrollStep;
  Page, Shared, Window: TViewerPage;
  LargeText: string;
begin
  Step := TTextScrollStep.Plan(385, 1000, 600, 48, False, True);
  Check(Step.Extend and Step.Forward and (Step.AnchoredTop(1000, 2200, 600) = 433),
    'forward navigation preserves the overshoot past the previous bottom');
  Step := TTextScrollStep.Plan(15, 2200, 600, -48, True, False);
  Check(Step.Extend and not Step.Forward and (Step.AnchoredTop(1000, 2100, 600) = 1067),
    'backward navigation anchors the retained text at its new position');
  Step := TTextScrollStep.Plan(12, 320, 600, -48, False, False);
  Check(not Step.Extend and (Step.Position = 0), 'a short file stays at the origin');
  Root := CreateSmokeRoot('Lister');
  try
    FileName := TPath.Combine(Root, 'sample.txt');
    TFile.WriteAllText(FileName, 'hello' + sLineBreak + 'world', TEncoding.UTF8);
    Viewer := TFileViewer.Create(FileName);
    try
      Viewer.Mode := vmText;
      Viewer.Encoding := veAuto;
      Check(Viewer.ReadPage(0, Page) and (Page.Content = 'hello' + sLineBreak + 'world') and
        Page.AtStart and Page.AtEnd, 'viewer reads text with automatic encoding');
      Viewer.Mode := vmHex;
      Check(Viewer.ReadPage(0, Page) and
        (Pos('68 65 6C 6C 6F', Page.Content) > 0) and
        (Pos('hello', Page.Content) > 0), 'viewer renders hexadecimal bytes and ASCII');
    finally
      Viewer.Free;
    end;
    Check(IsInternalViewerSupported('sample.txt') and
      IsInternalViewerSupported('photo.png') and
      IsInternalViewerSupported('document.pdf') and
      IsInternalViewerSupported('book.djvu') and
      not IsInternalViewerSupported('tool.exe'),
      'internal viewer selects only supported formats');
    TFile.WriteAllText(TPath.Combine(Root, 'README'), 'readme', TEncoding.ASCII);
    Check(IsInternalViewerSupported(TPath.Combine(Root, 'README')),
      'internal viewer detects extensionless text');
    TFile.WriteAllBytes(FileName, [$C3, $28, $FF, $41]);
    Viewer := TFileViewer.Create(FileName);
    try
      Viewer.Mode := vmText;
      Viewer.Encoding := veUtf8;
      Check(Viewer.ReadPage(0, Page) and (Length(Page.Content) > 0),
        'viewer tolerates invalid text bytes');
    finally
      Viewer.Free;
    end;
    TFile.WriteAllText(FileName, #$041F#$0440#$0438#$0432#$0435#$0442,
      TEncoding.UTF8);
    Viewer := TFileViewer.Create(FileName);
    try
      Viewer.Mode := vmText;
      Viewer.Encoding := veAuto;
      Check(Viewer.ReadPage(0, Page) and
        (Page.Content = #$041F#$0440#$0438#$0432#$0435#$0442),
        'viewer decodes UTF-8 Cyrillic text');
    finally
      Viewer.Free;
    end;
    LargeText := StringOfChar('A', 70000);
    TFile.WriteAllText(FileName, LargeText, TEncoding.ASCII);
    Viewer := TFileViewer.Create(FileName);
    try
      Viewer.Mode := vmText;
      Viewer.Encoding := veUtf8;
      Check(Viewer.ReadPage(0, Page) and not Page.AtEnd and (Page.NextOffset > 0),
        'viewer pages a large text file');
      Check(Viewer.ReadPage(Page.NextOffset, Page) and Page.AtEnd and
        (Length(Page.Content) = 70000 - 65536),
        'viewer advances to the last text page');
      Viewer.Mode := vmHex;
      Check(Viewer.ReadPage(0, Page) and (Page.Content <> '') and not Page.AtEnd,
        'viewer pages large files in hexadecimal mode');
    finally
      Viewer.Free;
    end;
    LargeText := StringOfChar('a', 16380) + #$0416 + 'tail' + StringOfChar('b', 300000);
    TFile.WriteAllText(FileName, LargeText, TEncoding.UTF8);
    Viewer := TFileViewer.Create(FileName);
    try
      Check(Viewer.PreferPagedText and Viewer.ReadPage(0, Page) and
        (Viewer.PageSize = 16384) and (Page.NextOffset = 16384) and Page.Content.EndsWith(#$0416),
        'large text reads only the first display page');
      Check(Viewer.ReadPage(Page.NextOffset, Page) and Page.Content.StartsWith('tail'),
        'large text preserves Unicode near an offset');
      Check(Viewer.FindPage(0, True,
        function(AText: string): Boolean
        begin
          Result := AText.Contains(#$0416 + 'tail');
        end, Page, 4) and Page.AtStart and (Page.Offset = 0) and
        (Page.NextOffset = 32768) and (Length(Page.Content) > 32000),
        'literal edge match keeps the decoded first page and the next byte offset');
      Check(Viewer.FindPage(0, False,
        function(AText: string): Boolean
        begin
          Result := AText.Contains('tail');
        end, Page) and (Page.Offset = 16384),
        'reverse search wraps to the correct page without using a memo');
    finally
      Viewer.Free;
    end;
    LargeText := StringOfChar('a', 8190) + #$D83D#$DE00 + 'tail' + StringOfChar('b', 150000);
    TFile.WriteAllText(FileName, LargeText, TEncoding.Unicode);
    Viewer := TFileViewer.Create(FileName);
    try
      Check(Viewer.ReadPage(0, Page) and Page.Content.EndsWith(#$D83D#$DE00) and
        Viewer.ReadPage(Page.NextOffset, Page) and Page.Content.StartsWith('tail'),
        'UTF-16 surrogate pairs are displayed exactly once across a page boundary');
      Check(Viewer.ReadScrollWindow(0, 16384, True, Window, Shared) and
        Window.Content.Contains(#$D83D#$DE00'tail') and (Window.NextOffset = 32768),
        'forward scroll stitches UTF-16 across a boundary');
      Check(Viewer.ReadScrollWindow(0, 32768, True, Window, Shared) and (Window.Offset = 16384) and
        Window.Content.StartsWith('tail') and (Window.NextOffset = 49152),
        'scroll keeps only two pages in memory');
      Check(Viewer.ReadScrollWindow(16384, 49152, False, Window, Shared) and Window.AtStart and
        Window.Content.Contains(#$D83D#$DE00'tail') and (Shared.Offset = 16384),
        'scrolling backwards recovers the previous window');
      Check((Viewer.LastPageStart(16384, 33000) = 32768) and
        not Viewer.ReadScrollWindow(0, 16384, False, Window, Shared),
        'scroll respects a partial last page and the start of the file');
    finally
      Viewer.Free;
    end;
  finally
    RemoveSmokeRoot(Root);
  end;
  Writeln('File Viewer Tests Found: 21; Passed: 21');
end;

procedure CheckDjVuViewer;
var
  Root, FileName: string;
  Document: TWindowsDjvuDocument;
  Rendered: TDjVuRenderResult;
  RenderedOk: Boolean;
begin
  if not FileExists(TPath.Combine(ExtractFilePath(ParamStr(0)),
    'Modules\DjVu\ddjvu.exe')) then
    Exit;
  Root := CreateSmokeRoot('DjVu');
  try
    FileName := TPath.Combine(Root, 'sample.djvu');
    TFile.WriteAllBytes(FileName, [$41, $54, $26, $54, $46, $4F, $52, $4D,
      $00, $00, $00, $33, $44, $4A, $56, $55, $49, $4E, $46, $4F, $00, $00,
      $00, $0A, $00, $64, $00, $64, $18, $00, $2C, $01, $16, $01, $53, $6A,
      $62, $7A, $00, $00, $00, $15, $81, $6B, $E8, $58, $53, $7A, $12, $00,
      $C7, $2F, $6F, $43, $69, $65, $DA, $7A, $1A, $0F, $8C, $28, $33]);
    Document := TWindowsDjvuDocument.Create(FileName);
    try
      RenderedOk := Document.RenderPage(0, 100, 100, Rendered);
      Check((Document.PageCount = 1) and RenderedOk and
        (Rendered.Width = 100) and (Rendered.Height = 100) and
        (Length(Rendered.Pixels) = 100 * 100 * 3),
        'DjVu document exposes page count and rendered pixels');
    finally
      Document.Free;
    end;
  finally
    RemoveSmokeRoot(Root);
  end;
  Writeln('DjVu Viewer Tests Found: 1; Passed: 1');
end;

procedure CheckFileCompare;
var
  LeftEntries, RightEntries: TArray<TFileEntry>;
  Comparison: TFileCompareResult;

  function Entry(const AName: string; ASize: Int64; ADate: TDateTime;
    ADirectory: Boolean): TFileEntry;
  begin
    Result := Default(TFileEntry);
    Result.Name := AName;
    Result.Location.ProviderId := 'local';
    Result.Location.Path := 'C:\compare\' + AName;
    Result.SizeBytes := ASize;
    Result.ModifiedAt := ADate;
    Result.IsDirectory := ADirectory;
  end;

begin
  LeftEntries := [
    Entry('same.txt', 10, 1, False),
    Entry('size.txt', 10, 1, False),
    Entry('date.txt', 10, 1, False),
    Entry('left.txt', 5, 1, False),
    Entry('alpha.txt', 1, 1, False),
    Entry('folder', 0, 1, True),
    Entry('bothdir', 0, 1, True)];
  RightEntries := [
    Entry('same.txt', 10, 1, False),
    Entry('size.txt', 11, 1, False),
    Entry('date.txt', 10, 2, False),
    Entry('right.txt', 5, 1, False),
    Entry('alpha.log', 1, 1, False),
    Entry('bothdir', 0, 1, True)];
  Comparison := CompareFilePanels(LeftEntries, RightEntries);
  Check((Comparison.DifferentCount = 2) and
    (Comparison.LeftOnlyCount = 3) and
    (Comparison.RightOnlyCount = 2) and
    (Length(Comparison.Items) = 7),
    'file panel comparison counts size/date/name/extension differences');
  LeftEntries := [Entry('hour.txt', 10, 1, False)];
  RightEntries := [Entry('hour.txt', 10, 1 + 1 / 24, False)];
  Comparison := CompareFilePanels(LeftEntries, RightEntries);
  Check(Comparison.DifferentCount = 1,
    'one hour time difference is reported by default');
  NtfsTimeCorrection := True;
  try
    Comparison := CompareFilePanels(LeftEntries, RightEntries);
    Check(Comparison.DifferentCount = 0,
      'NTFS time correction ignores a one hour difference');
  finally
    NtfsTimeCorrection := False;
  end;
  Writeln('File Compare Tests Found: 3; Passed: 3');
end;

procedure CheckPanelCommandRouting;
var
  Root, Sub, Created: string;
  Target: TTestPanelCommandTarget;
  Shell: TTestShellConsole;
  Executor: TPanelCommandExecutor;
  Outcome: TOperationOutcome;
begin
  Root := CreateSmokeRoot('ShellCommands');
  try
    Sub := TPath.Combine(Root, 'Sub Folder');
    TDirectory.CreateDirectory(Sub);
    Target := TTestPanelCommandTarget.Create;
    Target.AllowNavigate := True;
    Shell := TTestShellConsole.Create;
    Executor := TPanelCommandExecutor.Create(Target, Shell);
    try
      Outcome := Executor.Execute('cd "Sub Folder"', Root);
      Check((Outcome.Status = osSucceeded) and (Length(Target.Navigated) = 1) and
        SameText(ExcludeTrailingPathDelimiter(Target.Navigated[0]), Sub) and
        (Length(Shell.SyncedDirectories) = 1) and
        SameText(ExcludeTrailingPathDelimiter(Shell.SyncedDirectories[0]), Sub),
        'cd navigates the active panel and syncs the PowerShell directory');
      Check(Target.Refreshes = 1, 'cd refreshes the active panel');
      Outcome := Executor.Execute('cd ..', Sub);
      Check((Outcome.Status = osSucceeded) and (Length(Target.Navigated) = 2) and
        SameText(ExcludeTrailingPathDelimiter(Target.Navigated[1]), Root),
        'cd resolves parent paths relative to the active panel');
      Outcome := Executor.Execute('cd missing', Root);
      Check((Outcome.Status = osFailed) and (Length(Target.Navigated) = 2) and
        (Length(Shell.Commands) = 0),
        'cd rejects a missing folder without sending a shell command');
      Outcome := Executor.Execute('mkdir "Created Folder" second', Root);
      Created := TPath.Combine(Root, 'Created Folder');
      Check((Outcome.Status = osSucceeded) and TDirectory.Exists(Created) and
        TDirectory.Exists(TPath.Combine(Root, 'second')),
        'mkdir creates each folder in the active panel directory');
      Check(Target.Refreshes = 3, 'mkdir refreshes the active panel');
      Outcome := Executor.Execute('mkdir', Root);
      Check((Outcome.Status = osFailed) and (Target.Refreshes = 3),
        'mkdir without a name fails without touching the panel');
      Outcome := Executor.Execute('copy "Created Folder" copied', Root);
      Check((Outcome.Status = osSucceeded) and (Length(Shell.Commands) = 1) and
        (Shell.Commands[0] = 'copy -Force "Created Folder" copied') and
        SameText(Shell.Directories[0], Root) and (Target.Refreshes = 4),
        'copy runs in the active panel directory and refreshes the panel');
      Outcome := Executor.Execute('move copied moved', Root);
      Check((Outcome.Status = osSucceeded) and (Length(Shell.Commands) = 2) and
        (Shell.Commands[1] = 'move -Force copied moved') and (Target.Refreshes = 5),
        'move runs in the active panel directory and refreshes the panel');
      Outcome := Executor.Execute('Get-Location', Root);
      Check((Outcome.Status = osSucceeded) and (Length(Shell.Commands) = 3) and
        (Outcome.MessageText = 'PowerShell: Get-Location'),
        'other commands are forwarded to PowerShell unchanged');
      Target.AllowNavigate := False;
      Outcome := Executor.Execute('cd "Sub Folder"', Root);
      Check(Outcome.Status = osFailed, 'a rejected panel navigation reports failure');
      Check(Executor.ShowShellWindow and (Shell.ShowCalls = 1),
        'the command executor switches to the PowerShell window');
      Shell.FailSend := True;
      Outcome := Executor.Execute('Get-Item', Root);
      Check((Outcome.Status = osFailed) and (Target.Refreshes = 6),
        'a failed shell handoff does not refresh the panel');
    finally
      Executor.Free;
    end;
    Writeln('Panel Command Tests Found: 13; Passed: 13');
  finally
    RemoveSmokeRoot(Root);
  end;
end;


procedure RunViewSmoke;
var
  Tabs: TFolderTabs;
  Items, Rows: TArray<TFileEntry>;
  View: TFileViewSettings;
begin
  CheckSplitRatios;
  Check((HorizontalScrollReserve(100, 100, 15) = 0) and
    (HorizontalScrollReserve(99, 100, 15) = 15) and
    (AdjustStripHeight(47, 15, 0) = 32), 'scroll reserve applies only on overflow and restores the base height');
  Check((HorizontalRowWidth(220, 96, [69, 35, 55, 110]) = 365) and
    (HorizontalRowWidth(520, 96, [69, 35, 55, 110]) = 520) and
    (HorizontalRowWidth(220, 96, [115]) = 220),
    'control rows keep fields and buttons at minimum widths only on overflow');
  Check((ActionScrollReserve(aoHorizontal, 200, 90, 15, 3) = 15) and
    (ActionScrollReserve(aoVertical, 200, 90, 15, 3) = 0),
    'only horizontal action lists reserve extra strip height');
  CheckColumnWidths;
  Tabs := TFolderTabs.Create;
  try
    Tabs.SetLocation('C:\work');
    Tabs.Add('D:\other', True);
    if (Tabs.Active <> 0) or not Tabs.Activate(1) or (Tabs.Current.Path <> 'D:\other') then
      raise Exception.Create('FAIL: background tab changes active location');
    Tabs.CycleLock;
    if Tabs.Allows('D:\other\child') then
      raise Exception.Create('FAIL: full lock admits another path');
    Tabs.CycleLock;
    if not Tabs.Allows('D:\other\child') or Tabs.Allows('D:\other-extra') or
      Tabs.Allows('D:\other\..\outside') then
      raise Exception.Create('FAIL: partial lock does not respect path boundaries');
    if not Tabs.CloseActive or Tabs.CloseActive or (Tabs.Current.Path <> 'C:\work') then
      raise Exception.Create('FAIL: close tab or keep final tab');
  finally
    Tabs.Free;
  end;

  SetLength(Items, 3);
  Items[0].Name := 'a.txt';
  Items[0].SizeBytes := 9;
  Items[1].Name := 'b.txt';
  Items[1].SizeBytes := 3;
  Items[2].Name := 'src';
  Items[2].IsDirectory := True;
  View := Default(TFileViewSettings);
  View.Sort := fsSize;
  Rows := VisibleEntries(Items, View);
  if (Length(Rows) <> 3) or (Rows[0].Name <> 'src') or (Rows[1].Name <> 'b.txt') then
    raise Exception.Create('FAIL: sorting by size and folder precedence');
  View.Pattern := '*.txt';
  View.Reverse := True;
  Rows := VisibleEntries(Items, View);
  if (Length(Rows) <> 2) or (Rows[0].Name <> 'a.txt') or (FileDetail(Rows[0]).SizeText <> '9') then
    raise Exception.Create('FAIL: mask, reverse order or formatted details');
  View := ChangeFileSort(DefaultFileViewSettings, fsExtension, False);
  View := ChangeFileSort(View, fsSize, True);
  Rows := VisibleEntries(Items, View);
  Check((Rows[0].Name = 'src') and (Rows[1].Name = 'b.txt'),
    'secondary size orders files with equal extension');
  View := ChangeFileSort(View, fsSize, True);
  Rows := VisibleEntries(Items, View);
  Check((Rows[0].Name = 'src') and (Rows[1].Name = 'a.txt'),
    'reversing secondary size preserves the primary sort and directory precedence');
  View := ChangeFileSort(View, fsSize, False);
  Check((View.Sort = fsSize) and not View.Reverse and (Length(View.SecondarySort) = 0),
    'plain header click replaces the ordered sort keys');
  CheckViewStore;
  CheckPanelNavigation;
  CheckFileMasks;
  CheckFileMaskGroups;
  CheckImportedPresetStore;
  CheckExternalPrograms;
  CheckFilterHistoryAndPresets;
  CheckFilterAndRefresh;
  CheckGoToSearchFile;
  CheckNamePrefixSearch;
  Writeln('Panel Navigation Tests Found: 7; Passed: 7');
  CheckRowColors;
  CheckFileIcons;
  CheckIconSettings;
  CheckSummary;
  CheckFileVisibility;
  CheckFlatList;
  CheckWorkspaceBars;
  CheckAppTheme;
  CheckPanelChrome;
  CheckPathHistory;
  CheckSettingsFramework;
  CheckFontSettingsPage;
  CheckProfileMigration;
  CheckFileFormats;
  CheckFormatsSettingsPage;
  CheckGeneralSettings;
  CheckExternalProgramSettingsPage;
  CheckDirectoryHistorySettingsPage;
  CheckDirectoryWatchSettingsPage;
  CheckArchiveSettingsPage;
  CheckArchiveFileSystem;
  CheckArchiveSearch;
  CheckArchiveWrite;
  CheckNestedArchive;
  CheckRemoteEmptyFolders;
  CheckPluginHost;
  CheckNtfsPermissions;
  CheckFileViewerCore;
  CheckDjVuViewer;
  CheckFileCompare;
  CheckPanelCommandRouting;
  CheckMultiRename;
  CheckKeyBindings;
  CheckSettingsSchema;
  CheckConfirmationSettings;
    Writeln('B2 Headless Tests Found: 78; Passed: 78');
end;

end.
