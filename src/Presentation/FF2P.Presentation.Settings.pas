unit FF2P.Presentation.Settings;

interface

uses
  System.SysUtils,
  FF2P.Presentation.FileView,
  FF2P.Presentation.Bookmarks,
  FF2P.Presentation.Fonts,
  FF2P.Presentation.ExternalPrograms,
  FF2P.Presentation.PathHistory,
  FF2P.Core.Archives,
  FF2P.Presentation.KeyBindings,
  FF2P.Presentation.Language,
  FF2P.Presentation.Skin,
  FF2P.Presentation.Workspace;

const
  SettingsViewWindowSectionId = 'view-window';
  SettingsFilePanelsSectionId = 'file-panels';
  SettingsIconsSectionId = 'icons';
  SettingsIgnoreListSectionId = 'ignore-list';
  SettingsFontsSectionId = 'fonts';
  SettingsFormatsSectionId = 'columns-format';
  SettingsGeneralSectionId = 'general';
  SettingsViewerEditorSectionId = 'viewer-editor';
  SettingsQuickSearchSectionId = 'quick-search';
  SettingsDirectoryHistorySectionId = 'directory-history';
  SettingsAutoRefreshSectionId = 'auto-refresh';
  SettingsFtpSectionId = 'ftp';
  SettingsZipSectionId = 'zip';
  SettingsSevenZipSectionId = '7zip';
  SettingsPluginsSectionId = 'plugins';
  SettingsColorsSectionId = 'colors';
  SettingsLanguageSectionId = 'language';
  SettingsMiscSectionId = 'misc';

type
  TConfirmationSettings = record
    ConfirmRecycleDelete: Boolean;
    ConfirmPermanentDelete: Boolean;
    ConfirmOverwrite: Boolean;
    ConfirmReadOnly: Boolean;
    ConfirmHiddenSystem: Boolean;
    ConfirmDrag: Boolean;
  end;

  TGeneralSettings = record
    SaveSessionOnExit: Boolean;
    AltSearchEnabled: Boolean;
    HistoryLimit: Integer;
    SingleClickOpen: Boolean;
    DriveRootOnChange: Boolean;
    SingleInstance: Boolean;
    AutoCompletePath: Boolean;
    NtfsTimeCorrection: Boolean;
    MinimizeToTray: Boolean;
    AltSearchFiles, AltSearchFolders: Boolean;
  end;

  TFtpSettings = record
    WinScpPath: string;
    DefaultProtocol: string;
  end;

  TDirectoryWatchSettings = record
    Enabled: Boolean;
    DelayMs: Integer;
    WatchNetwork: Boolean;
    ShowNotification: Boolean;
  end;

  TArchiveSettingsKind = (askZip, askSevenZip);

  TArchiveSettingsState = class
  private
    FSettings: TArchiveSettings;
  public
    constructor Create(const AInitial: TArchiveSettings);
    property Settings: TArchiveSettings read FSettings write FSettings;
  end;

function DefaultConfirmationSettings: TConfirmationSettings;
function DefaultGeneralSettings: TGeneralSettings;
function DefaultDirectoryWatchSettings: TDirectoryWatchSettings;
function DefaultFtpSettings: TFtpSettings;
function ShouldConfirmDelete(const ASettings: TConfirmationSettings;
  APermanent: Boolean): Boolean;

type
  TSettingsSectionDef = record
    Id: string;
    TitleKey, TitleDefault: string;
    DescriptionKey, DescriptionDefault: string;
    GroupKey, GroupDefault: string;
  end;

  TSettingsSectionItem = record
    Id, Title, Description: string;
    GroupKey, GroupTitle: string;
    Available: Boolean;
  end;

  TSettingsSectionItems = TArray<TSettingsSectionItem>;

  ISettingsView = interface
    procedure ShowSections(const AItems: TSettingsSectionItems; const AActiveId: string);
    procedure ShowSection(const ATitle, ADescription, APlaceholder: string; AAvailable: Boolean);
    procedure SetResetEnabled(AEnabled: Boolean);
  end;

  IBarsSettingsView = interface
    procedure ShowBars(const ABars: TWorkspaceBars);
    function SelectedBars: TWorkspaceBars;
  end;

  IFilePanelsSettingsView = interface
    procedure ShowFilePanels(const ASettings: TFileViewSettings);
    function SelectedFilePanels: TFileViewSettings;
  end;

  IIconsSettingsView = interface
    procedure ShowIcons(const ASettings: TFileViewSettings);
    function SelectedIcons(const ACurrent: TFileViewSettings): TFileViewSettings;
  end;

  IIgnoreListSettingsView = interface
    procedure ShowIgnoreList(AEnabled: Boolean; const AMasks: string);
    function SelectedIgnoreEnabled: Boolean;
    function SelectedIgnoreMasks: string;
  end;

  IColorsSettingsView = interface
    procedure ShowColors(const AAppearance: TFilePanelAppearance);
    function TrySelectedColors(out AAppearance: TFilePanelAppearance): Boolean;
    procedure ShowRowColors(const ARules: TArray<TRowColorRule>);
    function SelectedRowColors(const ACurrent: TArray<TRowColorRule>): TArray<TRowColorRule>;
    procedure ShowBookmarkMenus(const ASettings: TBookmarkMenuSettings);
    function SelectedBookmarkMenus(
      const ACurrent: TBookmarkMenuSettings): TBookmarkMenuSettings;
  end;

  IFontsSettingsView = interface
    procedure ShowFontSettings(const AAppearance: TFilePanelAppearance);
    function TrySelectedFontSettings(const ACurrent: TFilePanelAppearance;
      out AUpdated: TFilePanelAppearance): Boolean;
    procedure ShowUiFonts(const ASettings: TUiFontSettings);
    function SelectedUiFonts(const ACurrent: TUiFontSettings): TUiFontSettings;
  end;

  IFormatsSettingsView = interface
    procedure ShowFormats(const ASettings: TFileFormatSettings);
    function SelectedFormats: TFileFormatSettings;
  end;

  IGeneralSettingsView = interface
    procedure ShowGeneralSettings(const ASettings: TGeneralSettings);
    function SelectedGeneralSettings: TGeneralSettings;
  end;

  IExternalProgramsSettingsView = interface
    procedure ShowExternalPrograms(const ASettings: TExternalProgramSettings);
    function SelectedExternalPrograms: TExternalProgramSettings;
  end;

  IFtpSettingsView = interface
    procedure ShowFtpSettings(const ASettings: TFtpSettings);
    function SelectedFtpSettings: TFtpSettings;
  end;

  IDirectoryHistorySettingsView = interface
    procedure ShowDirectoryHistory(const ASettings: TDirectoryHistorySettings);
    function SelectedDirectoryHistory: TDirectoryHistorySettings;
  end;

  IDirectoryWatchSettingsView = interface
    procedure ShowDirectoryWatch(const ASettings: TDirectoryWatchSettings);
    function SelectedDirectoryWatch: TDirectoryWatchSettings;
  end;

  IArchiveSettingsView = interface
    procedure ShowArchiveSettings(const ASettings: TArchiveSettings;
      AKind: TArchiveSettingsKind);
    function SelectedArchiveSettings(const ACurrent: TArchiveSettings;
      AKind: TArchiveSettingsKind): TArchiveSettings;
  end;

  ILanguageSettingsView = interface
    procedure ShowLanguage(const AOptions: TLanguageOptions; const ACode: string);
    function SelectedLanguageCode: string;
  end;

  ISkinSettingsView = interface
    procedure ShowSkins(const AItems: TArray<string>; const AActive: string);
    function SelectedSkin: string;
  end;

  IMiscSettingsView = interface
    procedure ShowConfirmations(const ASettings: TConfirmationSettings);
    function SelectedConfirmations: TConfirmationSettings;
  end;

  ISettingsPage = interface
    function SectionId: string;
    procedure Load;
    procedure Reset;
    procedure Changed;
  end;

  TFilePanelAppearanceState = class
  private
    FLight, FDark: TFilePanelAppearance;
    FActiveDark: Boolean;
    function GetAppearance: TFilePanelAppearance;
    procedure SetAppearance(const AValue: TFilePanelAppearance);
  public
    constructor Create(const AInitial: TFilePanelAppearance);
    constructor CreateWithThemes(const ALight, ADark: TFilePanelAppearance;
      ADarkMode: Boolean);
    property Appearance: TFilePanelAppearance read GetAppearance write SetAppearance;
    property Light: TFilePanelAppearance read FLight;
    property Dark: TFilePanelAppearance read FDark;
    function AppearanceFor(ADark: Boolean): TFilePanelAppearance;
  end;

  TSettingsBindings = record
    Bars: TWorkspaceBars;
    FileView: TFileViewSettings;
    Appearance: TFilePanelAppearance;
    AppearanceLight, AppearanceDark: TFilePanelAppearance;
    UiFonts: TUiFontSettings;
    UiFontsLight, UiFontsDark: TUiFontSettings;
    FileFormats: TFileFormatSettings;
    General: TGeneralSettings;
    ExternalPrograms: TExternalProgramSettings;
    Ftp: TFtpSettings;
    DirectoryHistory: TDirectoryHistorySettings;
    DirectoryWatch: TDirectoryWatchSettings;
    Archive: TArchiveSettings;
    BookmarkMenus: TBookmarkMenuSettings;
    LanguageCode: string;
    LanguageOptions: TLanguageOptions;
    Skins: TArray<string>;
    ActiveSkin: string;
    Confirmations: TConfirmationSettings;
    KeyBindings: TArray<TSkinBinding>;
    KeyBindingOverrides: TKeyBindingOverrides;
    SelectedPaths: TArray<string>;
    OnBarsChanged: TProc<TWorkspaceBars>;
    OnFileViewChanged: TProc<TFileViewSettings>;
    OnAppearanceChanged: TProc<TFilePanelAppearance>;
    OnUiFontsChanged: TProc<TUiFontSettings>;
    OnFileFormatsChanged: TProc<TFileFormatSettings>;
    OnGeneralChanged: TProc<TGeneralSettings>;
    OnExternalProgramsChanged: TProc<TExternalProgramSettings>;
    OnFtpChanged: TProc<TFtpSettings>;
    OnDirectoryHistoryChanged: TProc<TDirectoryHistorySettings>;
    OnDirectoryWatchChanged: TProc<TDirectoryWatchSettings>;
    OnArchiveChanged: TProc<TArchiveSettings>;
    OnBookmarkMenusChanged: TProc<TBookmarkMenuSettings>;
    OnLanguageChanged: TProc<string>;
    OnSkinChanged: TProc<string>;
    OnConfirmationsChanged: TProc<TConfirmationSettings>;
    OnKeyBindingsChanged: TProc<TKeyBindingOverrides>;
  end;

  TViewWindowSettingsPage = class(TInterfacedObject, ISettingsPage)
  private
    FView: IBarsSettingsView;
    FBars: TWorkspaceBars;
    FOnChanged: TProc<TWorkspaceBars>;
    FSkinView: ISkinSettingsView;
    FSkins: TArray<string>;
    FSkin: string;
    FOnSkinChanged: TProc<string>;
    procedure Store(const ABars: TWorkspaceBars);
  public
    constructor Create(const AView: IBarsSettingsView; const AInitial: TWorkspaceBars;
      const AOnChanged: TProc<TWorkspaceBars>; const ASkinView: ISkinSettingsView = nil;
      const ASkins: TArray<string> = nil; const AActiveSkin: string = '';
      const AOnSkinChanged: TProc<string> = nil);
    function SectionId: string;
    procedure Load;
    procedure Reset;
    procedure Changed;
    property Bars: TWorkspaceBars read FBars;
  end;

  TFileViewSettingsState = class
  private
    FSettings: TFileViewSettings;
  public
    constructor Create(const AInitial: TFileViewSettings);
    property Settings: TFileViewSettings read FSettings write FSettings;
  end;

  TGeneralSettingsState = class
  private
    FSettings: TGeneralSettings;
  public
    constructor Create(const AInitial: TGeneralSettings);
    property Settings: TGeneralSettings read FSettings write FSettings;
  end;

  TFilePanelsSettingsPage = class(TInterfacedObject, ISettingsPage)
  private
    FView: IFilePanelsSettingsView;
    FState: TFileViewSettingsState;
    FOnChanged: TProc<TFileViewSettings>;
    procedure Store(const ASettings: TFileViewSettings);
  public
    constructor Create(const AView: IFilePanelsSettingsView;
      const AState: TFileViewSettingsState; const AOnChanged: TProc<TFileViewSettings>);
    function SectionId: string;
    procedure Load;
    procedure Reset;
    procedure Changed;
  end;

  TIconsSettingsPage = class(TInterfacedObject, ISettingsPage)
  private
    FView: IIconsSettingsView;
    FState: TFileViewSettingsState;
    FOnChanged: TProc<TFileViewSettings>;
    procedure Store(const ASettings: TFileViewSettings);
  public
    constructor Create(const AView: IIconsSettingsView;
      const AState: TFileViewSettingsState; const AOnChanged: TProc<TFileViewSettings>);
    function SectionId: string;
    procedure Load;
    procedure Reset;
    procedure Changed;
  end;

  TIgnoreListSettingsPage = class(TInterfacedObject, ISettingsPage)
  private
    FView: IIgnoreListSettingsView;
    FState: TFileViewSettingsState;
    FOnChanged: TProc<TFileViewSettings>;
    procedure Store(const ASettings: TFileViewSettings);
  public
    constructor Create(const AView: IIgnoreListSettingsView;
      const AState: TFileViewSettingsState; const AOnChanged: TProc<TFileViewSettings>);
    function SectionId: string;
    procedure Load;
    procedure Reset;
    procedure Changed;
  end;

  TColorsSettingsPage = class(TInterfacedObject, ISettingsPage)
  private
    FView: IColorsSettingsView;
    FState: TFilePanelAppearanceState;
    FViewState: TFileViewSettingsState;
    FOnChanged: TProc<TFilePanelAppearance>;
    FOnViewChanged: TProc<TFileViewSettings>;
    FBookmarkSettings: TBookmarkMenuSettings;
    FOnBookmarkChanged: TProc<TBookmarkMenuSettings>;
    procedure Store(const AAppearance: TFilePanelAppearance);
    procedure StoreRowColors(const ARules: TArray<TRowColorRule>);
    procedure StoreBookmarks(const ASettings: TBookmarkMenuSettings);
  public
    constructor Create(const AView: IColorsSettingsView;
      const AState: TFilePanelAppearanceState;
      const AOnChanged: TProc<TFilePanelAppearance>;
      const AViewState: TFileViewSettingsState;
      const AOnViewChanged: TProc<TFileViewSettings>;
      const ABookmarkMenus: TBookmarkMenuSettings;
      const AOnBookmarkChanged: TProc<TBookmarkMenuSettings>);
    function SectionId: string;
    procedure Load;
    procedure Reset;
    procedure Changed;
  end;

  TFontsSettingsPage = class(TInterfacedObject, ISettingsPage)
  private
    FView: IFontsSettingsView;
    FState: TFilePanelAppearanceState;
    FLightFonts, FDarkFonts: TUiFontSettings;
    FOnChanged: TProc<TFilePanelAppearance>;
    FOnFontsChanged: TProc<TUiFontSettings>;
    function ActiveFonts: TUiFontSettings;
    procedure Store(const AAppearance: TFilePanelAppearance);
    procedure StoreFonts(const ASettings: TUiFontSettings);
  public
    constructor Create(const AView: IFontsSettingsView;
      const AState: TFilePanelAppearanceState;
      const AOnChanged: TProc<TFilePanelAppearance>;
      const AInitialFonts: TUiFontSettings;
      const AOnFontsChanged: TProc<TUiFontSettings>);
    constructor CreateThemed(const AView: IFontsSettingsView;
      const AState: TFilePanelAppearanceState;
      const AOnChanged: TProc<TFilePanelAppearance>;
      const ALightFonts, ADarkFonts: TUiFontSettings;
      const AOnFontsChanged: TProc<TUiFontSettings>);
    function SectionId: string;
    procedure Load;
    procedure Reset;
    procedure Changed;
  end;

  TFormatsSettingsPage = class(TInterfacedObject, ISettingsPage)
  private
    FView: IFormatsSettingsView;
    FSettings: TFileFormatSettings;
    FOnChanged: TProc<TFileFormatSettings>;
    procedure Store(const ASettings: TFileFormatSettings);
  public
    constructor Create(const AView: IFormatsSettingsView;
      const AInitial: TFileFormatSettings;
      const AOnChanged: TProc<TFileFormatSettings>);
    function SectionId: string;
    procedure Load;
    procedure Reset;
    procedure Changed;
  end;

  TGeneralSettingsPage = class(TInterfacedObject, ISettingsPage)
  private
    FView: IGeneralSettingsView;
    FState: TGeneralSettingsState;
    FOnChanged: TProc<TGeneralSettings>;
    FOwnsState: Boolean;
    procedure Store(const ASettings: TGeneralSettings);
  public
    constructor Create(const AView: IGeneralSettingsView;
      const AInitial: TGeneralSettings;
      const AOnChanged: TProc<TGeneralSettings>);
    constructor CreateShared(const AView: IGeneralSettingsView;
      const AState: TGeneralSettingsState;
      const AOnChanged: TProc<TGeneralSettings>);
    destructor Destroy; override;
    function SectionId: string;
    procedure Load;
    procedure Reset;
    procedure Changed;
  end;

  TExternalProgramsSettingsPage = class(TInterfacedObject, ISettingsPage)
  private
    FView: IExternalProgramsSettingsView;
    FSettings: TExternalProgramSettings;
    FOnChanged: TProc<TExternalProgramSettings>;
    procedure Store(const ASettings: TExternalProgramSettings);
  public
    constructor Create(const AView: IExternalProgramsSettingsView;
      const AInitial: TExternalProgramSettings;
      const AOnChanged: TProc<TExternalProgramSettings>);
    function SectionId: string;
    procedure Load;
    procedure Reset;
    procedure Changed;
  end;

  TFtpSettingsPage = class(TInterfacedObject, ISettingsPage)
  private
    FView: IFtpSettingsView;
    FSettings: TFtpSettings;
    FOnChanged: TProc<TFtpSettings>;
    procedure Store(const ASettings: TFtpSettings);
  public
    constructor Create(const AView: IFtpSettingsView;
      const AInitial: TFtpSettings; const AOnChanged: TProc<TFtpSettings>);
    function SectionId: string;
    procedure Load;
    procedure Reset;
    procedure Changed;
  end;

  TQuickSearchSettingsPage = class(TInterfacedObject, ISettingsPage)
  private
    FView: IGeneralSettingsView;
    FState: TGeneralSettingsState;
    FOnChanged: TProc<TGeneralSettings>;
    procedure Store(const ASettings: TGeneralSettings);
  public
    constructor Create(const AView: IGeneralSettingsView;
      const AState: TGeneralSettingsState;
      const AOnChanged: TProc<TGeneralSettings>);
    function SectionId: string;
    procedure Load;
    procedure Reset;
    procedure Changed;
  end;

  TDirectoryHistorySettingsPage = class(TInterfacedObject, ISettingsPage)
  private
    FView: IDirectoryHistorySettingsView;
    FSettings: TDirectoryHistorySettings;
    FOnChanged: TProc<TDirectoryHistorySettings>;
    procedure Store(const ASettings: TDirectoryHistorySettings);
  public
    constructor Create(const AView: IDirectoryHistorySettingsView;
      const AInitial: TDirectoryHistorySettings;
      const AOnChanged: TProc<TDirectoryHistorySettings>);
    function SectionId: string;
    procedure Load;
    procedure Reset;
    procedure Changed;
  end;

  TDirectoryWatchSettingsPage = class(TInterfacedObject, ISettingsPage)
  private
    FView: IDirectoryWatchSettingsView;
    FSettings: TDirectoryWatchSettings;
    FOnChanged: TProc<TDirectoryWatchSettings>;
    procedure Store(const ASettings: TDirectoryWatchSettings);
  public
    constructor Create(const AView: IDirectoryWatchSettingsView;
      const AInitial: TDirectoryWatchSettings;
      const AOnChanged: TProc<TDirectoryWatchSettings>);
    function SectionId: string;
    procedure Load;
    procedure Reset;
    procedure Changed;
  end;

  TArchiveSettingsPage = class(TInterfacedObject, ISettingsPage)
  private
    FView: IArchiveSettingsView;
    FState: TArchiveSettingsState;
    FKind: TArchiveSettingsKind;
    FOnChanged: TProc<TArchiveSettings>;
    procedure Store(const ASettings: TArchiveSettings);
  public
    constructor Create(const AView: IArchiveSettingsView;
      const AState: TArchiveSettingsState; AKind: TArchiveSettingsKind;
      const AOnChanged: TProc<TArchiveSettings>);
    function SectionId: string;
    procedure Load;
    procedure Reset;
    procedure Changed;
  end;

  TLanguageSettingsPage = class(TInterfacedObject, ISettingsPage)
  private
    FView: ILanguageSettingsView;
    FOptions: TLanguageOptions;
    FCode: string;
    FOnChanged: TProc<string>;
    procedure Store(const ACode: string);
  public
    constructor Create(const AView: ILanguageSettingsView;
      const AOptions: TLanguageOptions; const ACode: string;
      const AOnChanged: TProc<string>);
    function SectionId: string;
    procedure Load;
    procedure Reset;
    procedure Changed;
  end;

  TMiscSettingsPage = class(TInterfacedObject, ISettingsPage)
  private
    FView: IMiscSettingsView;
    FSettings: TConfirmationSettings;
    FOnChanged: TProc<TConfirmationSettings>;
    procedure Store(const ASettings: TConfirmationSettings);
  public
    constructor Create(const AView: IMiscSettingsView;
      const AInitial: TConfirmationSettings;
      const AOnChanged: TProc<TConfirmationSettings>);
    function SectionId: string;
    procedure Load;
    procedure Reset;
    procedure Changed;
  end;

  TSettingsPresenter = class
  private
    FView: ISettingsView;
    FLanguage: IUiLanguage;
    FPages: TArray<ISettingsPage>;
    FAllItems, FVisibleItems: TSettingsSectionItems;
    FActiveId, FQuery: string;
    function FindPage(const AId: string): ISettingsPage;
    function BuildItem(const ADef: TSettingsSectionDef): TSettingsSectionItem;
    procedure RebuildAll;
    procedure ApplyFilter;
    procedure UpdateView;
    function FindVisible(const AId: string; out AIndex: Integer): Boolean;
  public
    constructor Create(const AView: ISettingsView; const ALanguage: IUiLanguage;
      const APages: TArray<ISettingsPage>);
    procedure Initialize;
    procedure ApplyLanguage(const ALanguage: IUiLanguage);
    procedure Search(const AQuery: string);
    procedure SelectSection(const AId: string);
    procedure ChangeActivePage;
    procedure ResetActivePage;
    procedure ResetAllPages;
    property ActiveId: string read FActiveId;
  end;

function SettingsSectionDefs: TArray<TSettingsSectionDef>;
function FilterSettingsSections(const AItems: TSettingsSectionItems;
  const AQuery: string): TSettingsSectionItems;

implementation

function MakeSection(const AId, ATitleKey, ATitleDefault, ADescriptionKey,
  ADescriptionDefault: string): TSettingsSectionDef;
begin
  Result.Id := AId;
  Result.TitleKey := ATitleKey;
  Result.TitleDefault := ATitleDefault;
  Result.DescriptionKey := ADescriptionKey;
  Result.DescriptionDefault := ADescriptionDefault;
  Result.GroupKey := '';
  Result.GroupDefault := '';
end;

function SettingsSectionDefs: TArray<TSettingsSectionDef>;
const
  GroupKeys: array[0..2] of string = (
    'settings.group.interface', 'settings.group.operations', 'settings.group.tools');
  GroupDefaults: array[0..2] of string = (
    'Interface', 'Operations', 'Tools and network');
  SectionGroups: array[0..25] of Integer = (
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    1, 1, 1, 1, 1,
    2, 2, 2, 2, 2, 2, 2, 2, 2, 2);
var
  Index: Integer;
begin
  Result := [
    MakeSection('view-window', 'settings.section.view.title', 'View window',
      'settings.section.view.desc', 'Components of the main window and panel bars.'),
    MakeSection('file-panels', 'settings.section.filepanels.title', 'File panels',
      'settings.section.filepanels.desc', 'File display, sorting, directories and tooltips.'),
    MakeSection('icons', 'settings.section.icons.title', 'Icons',
      'settings.section.icons.desc', 'File type icons, sizes, special icons and menu icons.'),
    MakeSection('fonts', 'settings.section.fonts.title', 'Fonts',
      'settings.section.fonts.desc', 'File panel, main window and dialog fonts.'),
    MakeSection('colors', 'settings.section.colors.title', 'Colors',
      'settings.section.colors.desc', 'Text, background, selection, cursor and file type colors.'),
    MakeSection('columns-format', 'settings.section.columns.title', 'Columns / data formats',
      'settings.section.columns.desc', 'Column separators, dates, sizes and alignment.'),
    MakeSection('folder-tabs', 'settings.section.tabs.title', 'Folder tabs',
      'settings.section.tabs.desc', 'Tab bar behavior and appearance.'),
    MakeSection('column-sets', 'settings.section.columnsets.title', 'Column sets',
      'settings.section.columnsets.desc', 'User defined column sets.'),
    MakeSection('styles', 'settings.section.styles.title', 'View styles',
      'settings.section.styles.desc', 'Named display styles for panels and tabs.'),
    MakeSection('auto-style', 'settings.section.autostyle.title', 'Automatic style',
      'settings.section.autostyle.desc', 'Switch styles by folder or file type.'),
    MakeSection('language', 'settings.section.language.title', 'Language',
      'settings.section.language.desc', 'Interface language.'),
    MakeSection('general', 'settings.section.general.title', 'General',
      'settings.section.general.desc', 'Program behavior, mouse selection and saving on exit.'),
    MakeSection('viewer-editor', 'settings.section.viewer.title', 'Viewer / editor',
      'settings.section.viewer.desc', 'External viewer and editor programs and invocation keys.'),
    MakeSection('copy-delete', 'settings.section.copy.title', 'Copy / delete',
      'settings.section.copy.desc', 'Copy method, verification and deletion options.'),
    MakeSection('auto-refresh', 'settings.section.refresh.title', 'Auto refresh',
      'settings.section.refresh.desc', 'Watching folders for external changes.'),
    MakeSection('quick-search', 'settings.section.quicksearch.title', 'Quick search',
      'settings.section.quicksearch.desc', 'Keyboard search in the current folder.'),
    MakeSection('ftp', 'settings.section.ftp.title', 'FTP',
      'settings.section.ftp.desc', 'FTP connection and transfer options.'),
    MakeSection(SettingsPluginsSectionId, 'settings.section.plugins.title', 'Plugins',
      'settings.section.plugins.desc', 'Archive, file system, viewer and information plugins.'),
    MakeSection('thumbnails', 'settings.section.thumbnails.title', 'Thumbnails',
      'settings.section.thumbnails.desc', 'Thumbnail cache, size and sources.'),
    MakeSection('log-file', 'settings.section.logfile.title', 'Log file',
      'settings.section.logfile.desc', 'Operation log file and rotation.'),
    MakeSection('ignore-list', 'settings.section.ignorelist.title', 'Ignore list',
      'settings.section.ignorelist.desc', 'Files and folders hidden by the ignore list.'),
    MakeSection('directory-history', 'settings.section.history.title', 'Directory history',
      'settings.section.history.desc', 'Recent and frequent folder lists.'),
    MakeSection('archivers', 'settings.section.archivers.title', 'Archivers',
      'settings.section.archivers.desc', 'External archiver programs and plugin settings.'),
    MakeSection('zip', 'settings.section.zip.title', 'ZIP archiver',
      'settings.section.zip.desc', 'ZIP packing and unpacking options.'),
    MakeSection('7zip', 'settings.section.sevenzip.title', '7-Zip archiver',
      'settings.section.sevenzip.desc', '7-Zip compression and memory options.'),
    MakeSection('misc', 'settings.section.misc.title', 'Miscellaneous',
      'settings.section.misc.desc', 'Confirmations, key bindings and sounds.')
  ];
  for Index := 0 to High(Result) do
  begin
    Result[Index].GroupKey := GroupKeys[SectionGroups[Index]];
    Result[Index].GroupDefault := GroupDefaults[SectionGroups[Index]];
  end;
end;

function FilterSettingsSections(const AItems: TSettingsSectionItems;
  const AQuery: string): TSettingsSectionItems;
var
  Item: TSettingsSectionItem;
  Query: string;
begin
  Result := nil;
  Query := AQuery.Trim.ToLower;
  for Item in AItems do
    if (Query = '') or (Pos(Query, Item.Title.ToLower) > 0) or
      (Pos(Query, Item.Description.ToLower) > 0) or (Pos(Query, Item.Id.ToLower) > 0) then
      Result := Result + [Item];
end;

constructor TViewWindowSettingsPage.Create(const AView: IBarsSettingsView;
  const AInitial: TWorkspaceBars; const AOnChanged: TProc<TWorkspaceBars>;
  const ASkinView: ISkinSettingsView; const ASkins: TArray<string>;
  const AActiveSkin: string; const AOnSkinChanged: TProc<string>);
begin
  inherited Create;
  FView := AView;
  FBars := AInitial;
  FOnChanged := AOnChanged;
  FSkinView := ASkinView;
  FSkins := ASkins;
  FSkin := AActiveSkin;
  FOnSkinChanged := AOnSkinChanged;
end;

function TViewWindowSettingsPage.SectionId: string;
begin
  Result := SettingsViewWindowSectionId;
end;

procedure TViewWindowSettingsPage.Store(const ABars: TWorkspaceBars);
begin
  if ABars = FBars then
    Exit;
  FBars := ABars;
  if Assigned(FOnChanged) then
    FOnChanged(FBars);
end;

procedure TViewWindowSettingsPage.Load;
begin
  FView.ShowBars(FBars);
  if Assigned(FSkinView) then
    FSkinView.ShowSkins(FSkins, FSkin);
end;

procedure TViewWindowSettingsPage.Reset;
var
  Defaults: TWorkspaceBars;
begin
  Defaults := DefaultWorkspaceBars;
  FView.ShowBars(Defaults);
  Store(Defaults);
  if Assigned(FSkinView) and (Length(FSkins) > 0) then
  begin
    FSkinView.ShowSkins(FSkins, FSkins[0]);
    if FSkin <> FSkins[0] then
    begin
      FSkin := FSkins[0];
      if Assigned(FOnSkinChanged) then
        FOnSkinChanged(FSkin);
    end;
  end;
end;

procedure TViewWindowSettingsPage.Changed;
var
  Skin: string;
begin
  Store(FView.SelectedBars);
  if Assigned(FSkinView) then
  begin
    Skin := FSkinView.SelectedSkin;
    if (Skin <> '') and (Skin <> FSkin) then
    begin
      FSkin := Skin;
      if Assigned(FOnSkinChanged) then
        FOnSkinChanged(FSkin);
    end;
  end;
end;

function SameFilePanels(const ALeft, ARight: TFileViewSettings): Boolean;
begin
  Result := (ALeft.ShowHidden = ARight.ShowHidden) and
    (ALeft.ShowSystem = ARight.ShowSystem) and
    (ALeft.Detailed = ARight.Detailed) and
    (ALeft.DirectoriesFirst = ARight.DirectoriesFirst) and
    (ALeft.Hidden = ARight.Hidden) and
    (ALeft.HideFileIcons = ARight.HideFileIcons) and
    (ALeft.HideFolderIcons = ARight.HideFolderIcons) and
    (ALeft.HideDriveIcons = ARight.HideDriveIcons) and
    (ALeft.ShowIconOverlays = ARight.ShowIconOverlays) and
    (ALeft.IconSize = ARight.IconSize) and
    (ALeft.SpecialFolderIcons = ARight.SpecialFolderIcons) and
    (ALeft.HideNetworkIcons = ARight.HideNetworkIcons);
end;

constructor TFileViewSettingsState.Create(const AInitial: TFileViewSettings);
begin
  inherited Create;
  FSettings := AInitial;
end;

constructor TGeneralSettingsState.Create(const AInitial: TGeneralSettings);
begin
  inherited Create;
  FSettings := AInitial;
end;

constructor TFilePanelsSettingsPage.Create(const AView: IFilePanelsSettingsView;
  const AState: TFileViewSettingsState; const AOnChanged: TProc<TFileViewSettings>);
begin
  inherited Create;
  FView := AView;
  FState := AState;
  FOnChanged := AOnChanged;
end;

function TFilePanelsSettingsPage.SectionId: string;
begin
  Result := SettingsFilePanelsSectionId;
end;

procedure TFilePanelsSettingsPage.Store(const ASettings: TFileViewSettings);
begin
  if SameFilePanels(FState.Settings, ASettings) then
    Exit;
  FState.Settings := ASettings;
  if Assigned(FOnChanged) then
    FOnChanged(FState.Settings);
end;

procedure TFilePanelsSettingsPage.Load;
begin
  FView.ShowFilePanels(FState.Settings);
end;

procedure TFilePanelsSettingsPage.Reset;
var
  Defaults, Updated: TFileViewSettings;
begin
  Defaults := DefaultFileViewSettings;
  Updated := FState.Settings;
  Updated.ShowHidden := Defaults.ShowHidden;
  Updated.ShowSystem := Defaults.ShowSystem;
  Updated.Detailed := Defaults.Detailed;
  Updated.Hidden := Defaults.Hidden;
  Updated.HideFileIcons := Defaults.HideFileIcons;
  Updated.HideFolderIcons := Defaults.HideFolderIcons;
  FState.Settings := Updated;
  FView.ShowFilePanels(FState.Settings);
  if Assigned(FOnChanged) then
    FOnChanged(FState.Settings);
end;

procedure TFilePanelsSettingsPage.Changed;
begin
  Store(FView.SelectedFilePanels);
end;

function SameIcons(const ALeft, ARight: TFileViewSettings): Boolean;
begin
  Result := (ALeft.HideFileIcons = ARight.HideFileIcons) and
    (ALeft.HideFolderIcons = ARight.HideFolderIcons) and
    (ALeft.IconMode = ARight.IconMode);
end;

constructor TIconsSettingsPage.Create(const AView: IIconsSettingsView;
  const AState: TFileViewSettingsState; const AOnChanged: TProc<TFileViewSettings>);
begin
  inherited Create;
  FView := AView;
  FState := AState;
  FOnChanged := AOnChanged;
end;

function TIconsSettingsPage.SectionId: string;
begin
  Result := SettingsIconsSectionId;
end;

procedure TIconsSettingsPage.Store(const ASettings: TFileViewSettings);
begin
  if SameIcons(FState.Settings, ASettings) then
    Exit;
  FState.Settings := ASettings;
  if Assigned(FOnChanged) then
    FOnChanged(FState.Settings);
end;

procedure TIconsSettingsPage.Load;
begin
  FView.ShowIcons(FState.Settings);
end;

procedure TIconsSettingsPage.Reset;
var
  Defaults, Updated: TFileViewSettings;
begin
  Defaults := DefaultFileViewSettings;
  Updated := FState.Settings;
  Updated.HideFileIcons := Defaults.HideFileIcons;
  Updated.HideFolderIcons := Defaults.HideFolderIcons;
  Updated.IconMode := Defaults.IconMode;
  FState.Settings := Updated;
  FView.ShowIcons(FState.Settings);
  if Assigned(FOnChanged) then
    FOnChanged(FState.Settings);
end;

procedure TIconsSettingsPage.Changed;
begin
  Store(FView.SelectedIcons(FState.Settings));
end;

constructor TIgnoreListSettingsPage.Create(const AView: IIgnoreListSettingsView;
  const AState: TFileViewSettingsState; const AOnChanged: TProc<TFileViewSettings>);
begin
  inherited Create;
  FView := AView;
  FState := AState;
  FOnChanged := AOnChanged;
end;

function TIgnoreListSettingsPage.SectionId: string;
begin
  Result := SettingsIgnoreListSectionId;
end;

procedure TIgnoreListSettingsPage.Store(const ASettings: TFileViewSettings);
begin
  if (FState.Settings.IgnoreEnabled = ASettings.IgnoreEnabled) and
     (IgnoreMasksText(FState.Settings) = IgnoreMasksText(ASettings)) then
    Exit;
  FState.Settings := ASettings;
  if Assigned(FOnChanged) then
    FOnChanged(FState.Settings);
end;

procedure TIgnoreListSettingsPage.Load;
begin
  FView.ShowIgnoreList(FState.Settings.IgnoreEnabled,
    IgnoreMasksText(FState.Settings));
end;

procedure TIgnoreListSettingsPage.Reset;
var
  Defaults, Updated: TFileViewSettings;
begin
  Defaults := DefaultFileViewSettings;
  Updated := FState.Settings;
  Updated.IgnoreEnabled := Defaults.IgnoreEnabled;
  Updated.IgnoreMasks := nil;
  FState.Settings := Updated;
  FView.ShowIgnoreList(FState.Settings.IgnoreEnabled,
    IgnoreMasksText(FState.Settings));
  if Assigned(FOnChanged) then
    FOnChanged(FState.Settings);
end;

procedure TIgnoreListSettingsPage.Changed;
var
  Updated: TFileViewSettings;
begin
  Updated := FState.Settings;
  Updated.IgnoreEnabled := FView.SelectedIgnoreEnabled;
  Updated.IgnoreMasks := ParseIgnoreMasks(FView.SelectedIgnoreMasks);
  Store(Updated);
end;

function SamePanelAppearance(const ALeft, ARight: TFilePanelAppearance): Boolean;
begin
  Result := (ALeft.RowHeight = ARight.RowHeight) and
    (ALeft.ColumnsPaddingTop = ARight.ColumnsPaddingTop) and
    (ALeft.ColumnsPaddingBottom = ARight.ColumnsPaddingBottom) and
    (ALeft.MarkColor = ARight.MarkColor) and
    (ALeft.CursorColor = ARight.CursorColor) and
    (ALeft.CursorInactiveColor = ARight.CursorInactiveColor) and
    (ALeft.CursorBorderColor = ARight.CursorBorderColor) and
    (ALeft.CursorInactiveBorderColor = ARight.CursorInactiveBorderColor) and
    (ALeft.CursorBorderWidth = ARight.CursorBorderWidth) and
    (ALeft.SelectedTextColor = ARight.SelectedTextColor) and
    (ALeft.SelectedTextBold = ARight.SelectedTextBold) and
    (ALeft.HeaderActiveColor = ARight.HeaderActiveColor) and
    (ALeft.BackgroundColor = ARight.BackgroundColor) and
    (ALeft.AlternateBackgroundColor = ARight.AlternateBackgroundColor) and
    (ALeft.TextColor = ARight.TextColor) and
    (ALeft.CursorTextColor = ARight.CursorTextColor) and
    (ALeft.HeaderTextColor = ARight.HeaderTextColor) and
    (ALeft.StatusTextColor = ARight.StatusTextColor) and
    (ALeft.InverseCursor = ARight.InverseCursor) and
    (ALeft.InverseSelection = ARight.InverseSelection) and
    (ALeft.UseSystemCursor = ARight.UseSystemCursor) and
    (ALeft.DarkTheme = ARight.DarkTheme);
end;

constructor TFilePanelAppearanceState.Create(const AInitial: TFilePanelAppearance);
begin
  inherited Create;
  if AInitial.DarkTheme then
  begin
    FLight := DefaultFilePanelAppearance;
    FDark := AInitial;
    FActiveDark := True;
  end
  else
  begin
    FLight := AInitial;
    FDark := DarkFilePanelAppearance;
    FActiveDark := False;
  end;
  FLight.DarkTheme := False;
  FDark.DarkTheme := True;
end;

constructor TFilePanelAppearanceState.CreateWithThemes(
  const ALight, ADark: TFilePanelAppearance; ADarkMode: Boolean);
begin
  inherited Create;
  FLight := ALight;
  FDark := ADark;
  FLight.DarkTheme := False;
  FDark.DarkTheme := True;
  FActiveDark := ADarkMode;
end;

function TFilePanelAppearanceState.GetAppearance: TFilePanelAppearance;
begin
  if FActiveDark then
    Result := FDark
  else
    Result := FLight;
end;

procedure TFilePanelAppearanceState.SetAppearance(
  const AValue: TFilePanelAppearance);
begin
  if AValue.DarkTheme then
  begin
    FActiveDark := True;
    FDark := AValue;
    FDark.DarkTheme := True;
    FLight.RowHeight := AValue.RowHeight;
    FLight.ColumnsPaddingTop := AValue.ColumnsPaddingTop;
    FLight.ColumnsPaddingBottom := AValue.ColumnsPaddingBottom;
  end
  else
  begin
    FActiveDark := False;
    FLight := AValue;
    FLight.DarkTheme := False;
    FDark.RowHeight := AValue.RowHeight;
    FDark.ColumnsPaddingTop := AValue.ColumnsPaddingTop;
    FDark.ColumnsPaddingBottom := AValue.ColumnsPaddingBottom;
  end;
end;

function TFilePanelAppearanceState.AppearanceFor(
  ADark: Boolean): TFilePanelAppearance;
begin
  if ADark then
    Result := FDark
  else
    Result := FLight;
end;

constructor TColorsSettingsPage.Create(const AView: IColorsSettingsView;
  const AState: TFilePanelAppearanceState;
  const AOnChanged: TProc<TFilePanelAppearance>;
  const AViewState: TFileViewSettingsState;
  const AOnViewChanged: TProc<TFileViewSettings>;
  const ABookmarkMenus: TBookmarkMenuSettings;
  const AOnBookmarkChanged: TProc<TBookmarkMenuSettings>);
begin
  inherited Create;
  FView := AView;
  FState := AState;
  FOnChanged := AOnChanged;
  FViewState := AViewState;
  FOnViewChanged := AOnViewChanged;
  FBookmarkSettings := ABookmarkMenus;
  FOnBookmarkChanged := AOnBookmarkChanged;
end;

function TColorsSettingsPage.SectionId: string;
begin
  Result := SettingsColorsSectionId;
end;

procedure TColorsSettingsPage.Store(const AAppearance: TFilePanelAppearance);
begin
  if SamePanelAppearance(FState.Appearance, AAppearance) then
    Exit;
  FState.Appearance := AAppearance;
  if Assigned(FOnChanged) then
    FOnChanged(FState.Appearance);
end;

procedure TColorsSettingsPage.StoreRowColors(
  const ARules: TArray<TRowColorRule>);
var
  Updated: TFileViewSettings;
begin
  if not Assigned(FViewState) or
    SameRowColors(FViewState.Settings.RowColors, ARules) then
    Exit;
  Updated := FViewState.Settings;
  Updated.RowColors := Copy(ARules);
  FViewState.Settings := Updated;
  if Assigned(FOnViewChanged) then
    FOnViewChanged(Updated);
end;

procedure TColorsSettingsPage.StoreBookmarks(
  const ASettings: TBookmarkMenuSettings);
begin
  if SameBookmarkMenuSettings(FBookmarkSettings, ASettings) then
    Exit;
  FBookmarkSettings := ASettings;
  if Assigned(FOnBookmarkChanged) then
    FOnBookmarkChanged(FBookmarkSettings);
end;

procedure TColorsSettingsPage.Load;
begin
  FView.ShowColors(FState.Appearance);
  if Assigned(FViewState) then
    FView.ShowRowColors(FViewState.Settings.RowColors);
  FView.ShowBookmarkMenus(FBookmarkSettings);
end;

procedure TColorsSettingsPage.Reset;
var
  Defaults, Updated: TFilePanelAppearance;
  UpdatedBookmarks: TBookmarkMenuSettings;
begin
  if FState.Appearance.DarkTheme then
    Defaults := DarkFilePanelAppearance
  else
    Defaults := DefaultFilePanelAppearance;
  Updated := FState.Appearance;
  Updated.MarkColor := Defaults.MarkColor;
  Updated.CursorColor := Defaults.CursorColor;
  Updated.CursorInactiveColor := Defaults.CursorInactiveColor;
  Updated.CursorBorderColor := Defaults.CursorBorderColor;
  Updated.CursorInactiveBorderColor := Defaults.CursorInactiveBorderColor;
  Updated.CursorBorderWidth := Defaults.CursorBorderWidth;
  Updated.SelectedTextColor := Defaults.SelectedTextColor;
  Updated.SelectedTextBold := Defaults.SelectedTextBold;
  Updated.HeaderActiveColor := Defaults.HeaderActiveColor;
  Updated.BackgroundColor := Defaults.BackgroundColor;
  Updated.AlternateBackgroundColor := Defaults.AlternateBackgroundColor;
  Updated.TextColor := Defaults.TextColor;
  Updated.CursorTextColor := Defaults.CursorTextColor;
  Updated.HeaderTextColor := Defaults.HeaderTextColor;
  Updated.StatusTextColor := Defaults.StatusTextColor;
  Updated.InverseCursor := Defaults.InverseCursor;
  Updated.InverseSelection := Defaults.InverseSelection;
  Updated.UseSystemCursor := Defaults.UseSystemCursor;
  FView.ShowColors(Updated);
  Store(Updated);
  FView.ShowRowColors(nil);
  StoreRowColors(nil);
  UpdatedBookmarks := DefaultBookmarkMenuSettings;
  FView.ShowBookmarkMenus(UpdatedBookmarks);
  StoreBookmarks(UpdatedBookmarks);
end;

procedure TColorsSettingsPage.Changed;
var
  Updated: TFilePanelAppearance;
  CurrentRules, UpdatedRules: TArray<TRowColorRule>;
  UpdatedBookmarks: TBookmarkMenuSettings;
begin
  if FView.TrySelectedColors(Updated) then
    Store(Updated);
  if Assigned(FViewState) then
  begin
    CurrentRules := FViewState.Settings.RowColors;
    UpdatedRules := FView.SelectedRowColors(CurrentRules);
    StoreRowColors(UpdatedRules);
  end;
  UpdatedBookmarks := FView.SelectedBookmarkMenus(FBookmarkSettings);
  StoreBookmarks(UpdatedBookmarks);
end;

constructor TFontsSettingsPage.Create(const AView: IFontsSettingsView;
  const AState: TFilePanelAppearanceState;
  const AOnChanged: TProc<TFilePanelAppearance>;
  const AInitialFonts: TUiFontSettings;
  const AOnFontsChanged: TProc<TUiFontSettings>);
begin
  inherited Create;
  FView := AView;
  FState := AState;
  FOnChanged := AOnChanged;
  FLightFonts := AInitialFonts;
  FDarkFonts := DefaultUiFontSettings;
  FOnFontsChanged := AOnFontsChanged;
end;

constructor TFontsSettingsPage.CreateThemed(const AView: IFontsSettingsView;
  const AState: TFilePanelAppearanceState;
  const AOnChanged: TProc<TFilePanelAppearance>;
  const ALightFonts, ADarkFonts: TUiFontSettings;
  const AOnFontsChanged: TProc<TUiFontSettings>);
begin
  inherited Create;
  FView := AView;
  FState := AState;
  FOnChanged := AOnChanged;
  FLightFonts := ALightFonts;
  FDarkFonts := ADarkFonts;
  FOnFontsChanged := AOnFontsChanged;
end;

function TFontsSettingsPage.ActiveFonts: TUiFontSettings;
begin
  if FState.Appearance.DarkTheme then
    Result := FDarkFonts
  else
    Result := FLightFonts;
end;

function TFontsSettingsPage.SectionId: string;
begin
  Result := SettingsFontsSectionId;
end;

procedure TFontsSettingsPage.Store(const AAppearance: TFilePanelAppearance);
begin
  if SamePanelAppearance(FState.Appearance, AAppearance) then
    Exit;
  FState.Appearance := AAppearance;
  if Assigned(FOnChanged) then
    FOnChanged(FState.Appearance);
end;

procedure TFontsSettingsPage.StoreFonts(const ASettings: TUiFontSettings);
begin
  if SameUiFontSettings(ActiveFonts, ASettings) then
    Exit;
  if FState.Appearance.DarkTheme then
    FDarkFonts := ASettings
  else
    FLightFonts := ASettings;
  if Assigned(FOnFontsChanged) then
    FOnFontsChanged(ASettings);
end;

procedure TFontsSettingsPage.Load;
begin
  FView.ShowFontSettings(FState.Appearance);
  FView.ShowUiFonts(ActiveFonts);
end;

procedure TFontsSettingsPage.Reset;
var
  Defaults, Updated: TFilePanelAppearance;
  FontDefaults: TUiFontSettings;
begin
  Defaults := DefaultFilePanelAppearance;
  Updated := FState.Appearance;
  Updated.RowHeight := Defaults.RowHeight;
  Updated.ColumnsPaddingTop := Defaults.ColumnsPaddingTop;
  Updated.ColumnsPaddingBottom := Defaults.ColumnsPaddingBottom;
  FView.ShowFontSettings(Updated);
  Store(Updated);
  FontDefaults := DefaultUiFontSettings;
  FView.ShowUiFonts(FontDefaults);
  StoreFonts(FontDefaults);
end;

procedure TFontsSettingsPage.Changed;
var
  Current, Updated: TFilePanelAppearance;
  CurrentFonts, UpdatedFonts: TUiFontSettings;
begin
  Current := FState.Appearance;
  if FView.TrySelectedFontSettings(Current, Updated) then
    Store(Updated);
  CurrentFonts := ActiveFonts;
  UpdatedFonts := FView.SelectedUiFonts(CurrentFonts);
  StoreFonts(UpdatedFonts);
end;

constructor TFormatsSettingsPage.Create(const AView: IFormatsSettingsView;
  const AInitial: TFileFormatSettings;
  const AOnChanged: TProc<TFileFormatSettings>);
begin
  inherited Create;
  FView := AView;
  FSettings := AInitial;
  FOnChanged := AOnChanged;
end;

function TFormatsSettingsPage.SectionId: string;
begin
  Result := SettingsFormatsSectionId;
end;

procedure TFormatsSettingsPage.Store(const ASettings: TFileFormatSettings);
begin
  if SameFileFormatSettings(FSettings, ASettings) then
    Exit;
  FSettings := ASettings;
  if Assigned(FOnChanged) then
    FOnChanged(FSettings);
end;

procedure TFormatsSettingsPage.Load;
begin
  FView.ShowFormats(FSettings);
end;

procedure TFormatsSettingsPage.Reset;
var
  Defaults: TFileFormatSettings;
begin
  Defaults := DefaultFileFormatSettings;
  FView.ShowFormats(Defaults);
  Store(Defaults);
end;

procedure TFormatsSettingsPage.Changed;
begin
  Store(FView.SelectedFormats);
end;

constructor TGeneralSettingsPage.Create(const AView: IGeneralSettingsView;
  const AInitial: TGeneralSettings;
  const AOnChanged: TProc<TGeneralSettings>);
begin
  inherited Create;
  FView := AView;
  FState := TGeneralSettingsState.Create(AInitial);
  FOwnsState := True;
  FOnChanged := AOnChanged;
end;

constructor TGeneralSettingsPage.CreateShared(const AView: IGeneralSettingsView;
  const AState: TGeneralSettingsState;
  const AOnChanged: TProc<TGeneralSettings>);
begin
  inherited Create;
  FView := AView;
  FState := AState;
  FOwnsState := False;
  FOnChanged := AOnChanged;
end;

destructor TGeneralSettingsPage.Destroy;
begin
  if FOwnsState then
    FState.Free;
  inherited;
end;

function TGeneralSettingsPage.SectionId: string;
begin
  Result := SettingsGeneralSectionId;
end;

procedure TGeneralSettingsPage.Store(const ASettings: TGeneralSettings);
begin
  if (FState.Settings.SaveSessionOnExit = ASettings.SaveSessionOnExit) and
    (FState.Settings.AltSearchEnabled = ASettings.AltSearchEnabled) and
    (FState.Settings.HistoryLimit = ASettings.HistoryLimit) and
    (FState.Settings.SingleClickOpen = ASettings.SingleClickOpen) and
    (FState.Settings.DriveRootOnChange = ASettings.DriveRootOnChange) and
    (FState.Settings.SingleInstance = ASettings.SingleInstance) and
    (FState.Settings.AutoCompletePath = ASettings.AutoCompletePath) and
    (FState.Settings.NtfsTimeCorrection = ASettings.NtfsTimeCorrection) and
    (FState.Settings.MinimizeToTray = ASettings.MinimizeToTray) and
    (FState.Settings.AltSearchFiles = ASettings.AltSearchFiles) and
    (FState.Settings.AltSearchFolders = ASettings.AltSearchFolders) then
    Exit;
  FState.Settings := ASettings;
  if Assigned(FOnChanged) then
    FOnChanged(FState.Settings);
end;

procedure TGeneralSettingsPage.Load;
begin
  FView.ShowGeneralSettings(FState.Settings);
end;

procedure TGeneralSettingsPage.Reset;
var
  Defaults: TGeneralSettings;
begin
  Defaults := DefaultGeneralSettings;
  FView.ShowGeneralSettings(Defaults);
  Store(Defaults);
end;

procedure TGeneralSettingsPage.Changed;
begin
  Store(FView.SelectedGeneralSettings);
end;

constructor TExternalProgramsSettingsPage.Create(
  const AView: IExternalProgramsSettingsView;
  const AInitial: TExternalProgramSettings;
  const AOnChanged: TProc<TExternalProgramSettings>);
begin
  inherited Create;
  FView := AView;
  FSettings := AInitial;
  FOnChanged := AOnChanged;
end;

function TExternalProgramsSettingsPage.SectionId: string;
begin
  Result := SettingsViewerEditorSectionId;
end;

procedure TExternalProgramsSettingsPage.Store(
  const ASettings: TExternalProgramSettings);
begin
  if (FSettings.Viewer = ASettings.Viewer) and
    (FSettings.Editor = ASettings.Editor) and
    (FSettings.InternalViewer = ASettings.InternalViewer) then
    Exit;
  FSettings := ASettings;
  if Assigned(FOnChanged) then
    FOnChanged(FSettings);
end;

procedure TExternalProgramsSettingsPage.Load;
begin
  FView.ShowExternalPrograms(FSettings);
end;

procedure TExternalProgramsSettingsPage.Reset;
var
  Defaults: TExternalProgramSettings;
begin
  Defaults := DefaultExternalProgramSettings;
  FView.ShowExternalPrograms(Defaults);
  Store(Defaults);
end;

procedure TExternalProgramsSettingsPage.Changed;
begin
  Store(FView.SelectedExternalPrograms);
end;

constructor TFtpSettingsPage.Create(const AView: IFtpSettingsView;
  const AInitial: TFtpSettings; const AOnChanged: TProc<TFtpSettings>);
begin
  inherited Create;
  FView := AView;
  FSettings := AInitial;
  FOnChanged := AOnChanged;
end;

function TFtpSettingsPage.SectionId: string;
begin
  Result := SettingsFtpSectionId;
end;

procedure TFtpSettingsPage.Store(const ASettings: TFtpSettings);
begin
  if (FSettings.WinScpPath = ASettings.WinScpPath) and
    (FSettings.DefaultProtocol = ASettings.DefaultProtocol) then
    Exit;
  FSettings := ASettings;
  if Assigned(FOnChanged) then
    FOnChanged(FSettings);
end;

procedure TFtpSettingsPage.Load;
begin
  FView.ShowFtpSettings(FSettings);
end;

procedure TFtpSettingsPage.Reset;
var
  Defaults: TFtpSettings;
begin
  Defaults := DefaultFtpSettings;
  FView.ShowFtpSettings(Defaults);
  Store(Defaults);
end;

procedure TFtpSettingsPage.Changed;
begin
  Store(FView.SelectedFtpSettings);
end;

constructor TQuickSearchSettingsPage.Create(const AView: IGeneralSettingsView;
  const AState: TGeneralSettingsState;
  const AOnChanged: TProc<TGeneralSettings>);
begin
  inherited Create;
  FView := AView;
  FState := AState;
  FOnChanged := AOnChanged;
end;

function TQuickSearchSettingsPage.SectionId: string;
begin
  Result := SettingsQuickSearchSectionId;
end;

procedure TQuickSearchSettingsPage.Store(const ASettings: TGeneralSettings);
begin
  if (FState.Settings.AltSearchFiles = ASettings.AltSearchFiles) and
    (FState.Settings.AltSearchFolders = ASettings.AltSearchFolders) then
    Exit;
  FState.Settings := ASettings;
  if Assigned(FOnChanged) then
    FOnChanged(FState.Settings);
end;

procedure TQuickSearchSettingsPage.Load;
begin
  FView.ShowGeneralSettings(FState.Settings);
end;

procedure TQuickSearchSettingsPage.Reset;
var
  Defaults: TGeneralSettings;
begin
  Defaults := DefaultGeneralSettings;
  FView.ShowGeneralSettings(Defaults);
  Store(Defaults);
end;

procedure TQuickSearchSettingsPage.Changed;
begin
  Store(FView.SelectedGeneralSettings);
end;

constructor TDirectoryHistorySettingsPage.Create(
  const AView: IDirectoryHistorySettingsView;
  const AInitial: TDirectoryHistorySettings;
  const AOnChanged: TProc<TDirectoryHistorySettings>);
begin
  inherited Create;
  FView := AView;
  FSettings := AInitial;
  FOnChanged := AOnChanged;
end;

function TDirectoryHistorySettingsPage.SectionId: string;
begin
  Result := SettingsDirectoryHistorySectionId;
end;

procedure TDirectoryHistorySettingsPage.Store(
  const ASettings: TDirectoryHistorySettings);
begin
  if (FSettings.RecentLimit = ASettings.RecentLimit) and
    (FSettings.PopupWidth = ASettings.PopupWidth) and
    (FSettings.ShowIcons = ASettings.ShowIcons) then
    Exit;
  FSettings := ASettings;
  if Assigned(FOnChanged) then
    FOnChanged(FSettings);
end;

procedure TDirectoryHistorySettingsPage.Load;
begin
  FView.ShowDirectoryHistory(FSettings);
end;

procedure TDirectoryHistorySettingsPage.Reset;
var
  Defaults: TDirectoryHistorySettings;
begin
  Defaults := DefaultDirectoryHistorySettings;
  FView.ShowDirectoryHistory(Defaults);
  Store(Defaults);
end;

procedure TDirectoryHistorySettingsPage.Changed;
begin
  Store(FView.SelectedDirectoryHistory);
end;

constructor TDirectoryWatchSettingsPage.Create(
  const AView: IDirectoryWatchSettingsView;
  const AInitial: TDirectoryWatchSettings;
  const AOnChanged: TProc<TDirectoryWatchSettings>);
begin
  inherited Create;
  FView := AView;
  FSettings := AInitial;
  FOnChanged := AOnChanged;
end;

function TDirectoryWatchSettingsPage.SectionId: string;
begin
  Result := SettingsAutoRefreshSectionId;
end;

procedure TDirectoryWatchSettingsPage.Store(
  const ASettings: TDirectoryWatchSettings);
begin
  if (FSettings.Enabled = ASettings.Enabled) and
    (FSettings.DelayMs = ASettings.DelayMs) and
    (FSettings.WatchNetwork = ASettings.WatchNetwork) and
    (FSettings.ShowNotification = ASettings.ShowNotification) then
    Exit;
  FSettings := ASettings;
  if Assigned(FOnChanged) then
    FOnChanged(FSettings);
end;

procedure TDirectoryWatchSettingsPage.Load;
begin
  FView.ShowDirectoryWatch(FSettings);
end;

procedure TDirectoryWatchSettingsPage.Reset;
var
  Defaults: TDirectoryWatchSettings;
begin
  Defaults := DefaultDirectoryWatchSettings;
  FView.ShowDirectoryWatch(Defaults);
  Store(Defaults);
end;

procedure TDirectoryWatchSettingsPage.Changed;
begin
  Store(FView.SelectedDirectoryWatch);
end;

constructor TArchiveSettingsState.Create(const AInitial: TArchiveSettings);
begin
  inherited Create;
  FSettings := AInitial;
end;

constructor TArchiveSettingsPage.Create(const AView: IArchiveSettingsView;
  const AState: TArchiveSettingsState; AKind: TArchiveSettingsKind;
  const AOnChanged: TProc<TArchiveSettings>);
begin
  inherited Create;
  FView := AView;
  FState := AState;
  FKind := AKind;
  FOnChanged := AOnChanged;
end;

function TArchiveSettingsPage.SectionId: string;
begin
  if FKind = askZip then
    Result := SettingsZipSectionId
  else
    Result := SettingsSevenZipSectionId;
end;

procedure TArchiveSettingsPage.Store(const ASettings: TArchiveSettings);
begin
  if (FState.Settings.SevenZipPath = ASettings.SevenZipPath) and
    (FState.Settings.ZipCompression = ASettings.ZipCompression) and
    (FState.Settings.ZipUnicode = ASettings.ZipUnicode) and
    (FState.Settings.SevenZipCompression = ASettings.SevenZipCompression) and
    (FState.Settings.SevenZipThreads = ASettings.SevenZipThreads) and
    (FState.Settings.SevenZipSolid = ASettings.SevenZipSolid) and
    (FState.Settings.SevenZipEncryptNames = ASettings.SevenZipEncryptNames) then
    Exit;
  FState.Settings := ASettings;
  if Assigned(FOnChanged) then
    FOnChanged(ASettings);
end;

procedure TArchiveSettingsPage.Load;
begin
  FView.ShowArchiveSettings(FState.Settings, FKind);
end;

procedure TArchiveSettingsPage.Reset;
var
  Defaults, Updated: TArchiveSettings;
begin
  Defaults := DefaultArchiveSettings;
  Updated := FState.Settings;
  if FKind = askZip then
  begin
    Updated.ZipCompression := Defaults.ZipCompression;
    Updated.ZipUnicode := Defaults.ZipUnicode;
  end
  else
  begin
    Updated.SevenZipPath := Defaults.SevenZipPath;
    Updated.SevenZipCompression := Defaults.SevenZipCompression;
    Updated.SevenZipThreads := Defaults.SevenZipThreads;
    Updated.SevenZipSolid := Defaults.SevenZipSolid;
    Updated.SevenZipEncryptNames := Defaults.SevenZipEncryptNames;
  end;
  FView.ShowArchiveSettings(Updated, FKind);
  Store(Updated);
end;

procedure TArchiveSettingsPage.Changed;
begin
  Store(FView.SelectedArchiveSettings(FState.Settings, FKind));
end;

constructor TLanguageSettingsPage.Create(const AView: ILanguageSettingsView;
  const AOptions: TLanguageOptions; const ACode: string;
  const AOnChanged: TProc<string>);
begin
  inherited Create;
  FView := AView;
  FOptions := Copy(AOptions);
  FCode := ACode;
  FOnChanged := AOnChanged;
end;

function TLanguageSettingsPage.SectionId: string;
begin
  Result := SettingsLanguageSectionId;
end;

procedure TLanguageSettingsPage.Store(const ACode: string);
begin
  if (ACode = '') or (ACode = FCode) then
    Exit;
  FCode := ACode;
  if Assigned(FOnChanged) then
    FOnChanged(FCode);
end;

procedure TLanguageSettingsPage.Load;
begin
  FView.ShowLanguage(FOptions, FCode);
end;

procedure TLanguageSettingsPage.Reset;
var
  DefaultCode: string;
  Option: TLanguageOption;
begin
  DefaultCode := '';
  for Option in FOptions do
    if SameText(Option.Code, 'en') then
    begin
      DefaultCode := Option.Code;
      Break;
    end;
  if (DefaultCode = '') and (Length(FOptions) > 0) then
    DefaultCode := FOptions[0].Code;
  FCode := DefaultCode;
  FView.ShowLanguage(FOptions, FCode);
  if Assigned(FOnChanged) then
    FOnChanged(FCode);
end;

procedure TLanguageSettingsPage.Changed;
begin
  Store(FView.SelectedLanguageCode);
end;

constructor TSettingsPresenter.Create(const AView: ISettingsView;
  const ALanguage: IUiLanguage; const APages: TArray<ISettingsPage>);
begin
  inherited Create;
  FView := AView;
  FLanguage := ALanguage;
  FPages := Copy(APages);
end;

function TSettingsPresenter.FindPage(const AId: string): ISettingsPage;
var
  Page: ISettingsPage;
begin
  Result := nil;
  for Page in FPages do
    if Page.SectionId = AId then
    begin
      Result := Page;
      Exit;
    end;
end;

function TSettingsPresenter.BuildItem(const ADef: TSettingsSectionDef): TSettingsSectionItem;
begin
  Result.Id := ADef.Id;
  Result.Title := UiText(FLanguage, ADef.TitleKey, ADef.TitleDefault);
  Result.Description := UiText(FLanguage, ADef.DescriptionKey, ADef.DescriptionDefault);
  Result.GroupKey := ADef.GroupKey;
  Result.GroupTitle := UiText(FLanguage, ADef.GroupKey, ADef.GroupDefault);
  Result.Available := Assigned(FindPage(ADef.Id));
end;

procedure TSettingsPresenter.RebuildAll;
var
  Def: TSettingsSectionDef;
begin
  FAllItems := nil;
  for Def in SettingsSectionDefs do
    FAllItems := FAllItems + [BuildItem(Def)];
end;

procedure TSettingsPresenter.ApplyFilter;
begin
  FVisibleItems := FilterSettingsSections(FAllItems, FQuery);
end;

function TSettingsPresenter.FindVisible(const AId: string; out AIndex: Integer): Boolean;
var
  Index: Integer;
begin
  for Index := 0 to High(FVisibleItems) do
    if FVisibleItems[Index].Id = AId then
    begin
      AIndex := Index;
      Exit(True);
    end;
  AIndex := -1;
  Result := False;
end;

procedure TSettingsPresenter.UpdateView;
var
  Index: Integer;
  Page: ISettingsPage;
begin
  FView.ShowSections(FVisibleItems, FActiveId);
  if not FindVisible(FActiveId, Index) then
  begin
    FView.ShowSection('', '', '', False);
    FView.SetResetEnabled(False);
    Exit;
  end;
  Page := FindPage(FVisibleItems[Index].Id);
  FView.ShowSection(FVisibleItems[Index].Title, FVisibleItems[Index].Description,
    UiText(FLanguage, 'settings.placeholder', 'This section is not implemented yet.'),
    Assigned(Page));
  FView.SetResetEnabled(Assigned(Page));
  if Assigned(Page) then
    Page.Load;
end;

procedure TSettingsPresenter.Initialize;
var
  Index: Integer;
begin
  RebuildAll;
  ApplyFilter;
  if not FindVisible(FActiveId, Index) then
    if Length(FVisibleItems) > 0 then
      FActiveId := FVisibleItems[0].Id
    else
      FActiveId := '';
  UpdateView;
end;

procedure TSettingsPresenter.ApplyLanguage(const ALanguage: IUiLanguage);
var
  Index: Integer;
begin
  FLanguage := ALanguage;
  RebuildAll;
  ApplyFilter;
  if not FindVisible(FActiveId, Index) then
    if Length(FVisibleItems) > 0 then
      FActiveId := FVisibleItems[0].Id
    else
      FActiveId := '';
  UpdateView;
end;

procedure TSettingsPresenter.Search(const AQuery: string);
var
  Index: Integer;
begin
  FQuery := AQuery;
  ApplyFilter;
  if not FindVisible(FActiveId, Index) then
    if Length(FVisibleItems) > 0 then
      FActiveId := FVisibleItems[0].Id
    else
      FActiveId := '';
  UpdateView;
end;

procedure TSettingsPresenter.SelectSection(const AId: string);
var
  Index: Integer;
begin
  if not FindVisible(AId, Index) then
    Exit;
  FActiveId := AId;
  UpdateView;
end;

procedure TSettingsPresenter.ChangeActivePage;
var
  Page: ISettingsPage;
begin
  Page := FindPage(FActiveId);
  if Assigned(Page) then
    Page.Changed;
end;

procedure TSettingsPresenter.ResetActivePage;
var
  Page: ISettingsPage;
begin
  Page := FindPage(FActiveId);
  if Assigned(Page) then
    Page.Reset;
end;

procedure TSettingsPresenter.ResetAllPages;
var
  Page: ISettingsPage;
  Index: Integer;
begin
  for Index := 0 to High(FPages) do
  begin
    Page := FPages[Index];
    if Assigned(Page) then
      Page.Reset;
  end;
  UpdateView;
end;

function DefaultConfirmationSettings: TConfirmationSettings;
begin
  Result.ConfirmRecycleDelete := True;
  Result.ConfirmPermanentDelete := True;
  Result.ConfirmOverwrite := True;
  Result.ConfirmReadOnly := True;
  Result.ConfirmHiddenSystem := True;
  Result.ConfirmDrag := True;
end;

function DefaultGeneralSettings: TGeneralSettings;
begin
  Result.SaveSessionOnExit := True;
  Result.AltSearchEnabled := True;
  Result.AltSearchFiles := True;
  Result.AltSearchFolders := True;
  Result.HistoryLimit := 25;
  Result.SingleClickOpen := False;
  Result.DriveRootOnChange := False;
  Result.SingleInstance := False;
  Result.AutoCompletePath := True;
  Result.NtfsTimeCorrection := False;
  Result.MinimizeToTray := False;
end;

function DefaultDirectoryWatchSettings: TDirectoryWatchSettings;
begin
  Result.Enabled := True;
  Result.DelayMs := 200;
  Result.WatchNetwork := True;
  Result.ShowNotification := False;
end;

function DefaultFtpSettings: TFtpSettings;
begin
  Result.WinScpPath := '';
  Result.DefaultProtocol := 'SFTP';
end;

function ShouldConfirmDelete(const ASettings: TConfirmationSettings;
  APermanent: Boolean): Boolean;
begin
  if APermanent then
    Result := ASettings.ConfirmPermanentDelete
  else
    Result := ASettings.ConfirmRecycleDelete;
end;

constructor TMiscSettingsPage.Create(const AView: IMiscSettingsView;
  const AInitial: TConfirmationSettings;
  const AOnChanged: TProc<TConfirmationSettings>);
begin
  inherited Create;
  FView := AView;
  FSettings := AInitial;
  FOnChanged := AOnChanged;
end;

function TMiscSettingsPage.SectionId: string;
begin
  Result := SettingsMiscSectionId;
end;

procedure TMiscSettingsPage.Store(const ASettings: TConfirmationSettings);
begin
  if (ASettings.ConfirmRecycleDelete = FSettings.ConfirmRecycleDelete) and
    (ASettings.ConfirmPermanentDelete = FSettings.ConfirmPermanentDelete) and
    (ASettings.ConfirmOverwrite = FSettings.ConfirmOverwrite) and
    (ASettings.ConfirmReadOnly = FSettings.ConfirmReadOnly) and
    (ASettings.ConfirmHiddenSystem = FSettings.ConfirmHiddenSystem) and
    (ASettings.ConfirmDrag = FSettings.ConfirmDrag) then
    Exit;
  FSettings := ASettings;
  if Assigned(FOnChanged) then
    FOnChanged(FSettings);
end;

procedure TMiscSettingsPage.Load;
begin
  FView.ShowConfirmations(FSettings);
end;

procedure TMiscSettingsPage.Reset;
var
  Defaults: TConfirmationSettings;
begin
  Defaults := DefaultConfirmationSettings;
  FView.ShowConfirmations(Defaults);
  Store(Defaults);
end;

procedure TMiscSettingsPage.Changed;
begin
  Store(FView.SelectedConfirmations);
end;

end.
