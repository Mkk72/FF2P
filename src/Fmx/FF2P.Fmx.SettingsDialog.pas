unit FF2P.Fmx.SettingsDialog;

interface

uses
  System.Classes,
  System.SysUtils,
  System.Generics.Collections,
  System.Types,
  System.UITypes,
  FMX.Types,
  FMX.Graphics,
  FMX.Controls,
  FMX.Controls.Presentation,
  FMX.Forms,
  FMX.Layouts,
  FMX.ListBox,
  FMX.Memo,
  FMX.Objects,
  FMX.StdCtrls,
  FMX.Edit,
  FMX.Dialogs,
  FMX.Colors,
  FMX.NumberBox,
  FF2P.Fmx.SettingsNavItem,
  FF2P.Fmx.SettingsNavGroup,
  FF2P.Fmx.AppFonts,
  FF2P.Presentation.FileView,
  FF2P.Presentation.Bookmarks,
  FF2P.Presentation.Fonts,
  FF2P.Core.Archives,
  FF2P.Presentation.ExternalPrograms,
  FF2P.Presentation.PathHistory,
  FF2P.Presentation.KeyBindings,
  FF2P.Presentation.Language,
  FF2P.Presentation.Settings,
  FF2P.Presentation.Workspace,
  FF2P.Windows.PluginHost;

type
  TSettingsForm = class(TForm, ISettingsView, IBarsSettingsView,
    IFilePanelsSettingsView, IIconsSettingsView, IIgnoreListSettingsView,
    IFontsSettingsView, IColorsSettingsView,
    IFormatsSettingsView, IGeneralSettingsView, IExternalProgramsSettingsView,
    IFtpSettingsView,
    IDirectoryHistorySettingsView, IDirectoryWatchSettingsView, IArchiveSettingsView,
    ILanguageSettingsView,
    ISkinSettingsView, IMiscSettingsView)
    Background: TRectangle;
    ContentLayout: TLayout;
    Sidebar: TRectangle;
    BrandLabel: TLabel;
    BrandSubtitle: TLabel;
    SearchEdit: TEdit;
    SectionsScroll: TVertScrollBox;
    MainArea: TLayout;
    HeaderLabel: TLabel;
    DescriptionLabel: TLabel;
    PageCard: TRectangle;
    PageHost: TLayout;
    ViewBarsPage: TLayout;
    ViewPanelsGroup: TLabel;
    ViewPanelsDivider: TRectangle;
    ButtonsCheck: TCheckBox;
    DrivesCheck: TCheckBox;
    BookmarksCheck: TCheckBox;
    QuickFoldersCheck: TCheckBox;
    ViewRowsGroup: TLabel;
    ViewRowsDivider: TRectangle;
    PathCheck: TCheckBox;
    StatusCheck: TCheckBox;
    CommandLineCheck: TCheckBox;
    FKeysCheck: TCheckBox;
    SkinGroup: TLabel;
    SkinDivider: TRectangle;
    SkinCombo: TComboBox;
    SkinHint: TLabel;
    TCMissingGroup: TLabel;
    TCMissingDivider: TRectangle;
    TCVerticalCheck: TCheckBox;
    TCDriveListCheck: TCheckBox;
    TCTabsCheck: TCheckBox;
    TCFocusCommandCheck: TCheckBox;
    TCFlatInterfaceCheck: TCheckBox;
    TCMissingHint: TLabel;
    FilePanelsPage: TLayout;
    FileDisplayGroup: TLabel;
    FileDisplayDivider: TRectangle;
    HiddenCheck: TCheckBox;
    SystemCheck: TCheckBox;
    DetailedCheck: TCheckBox;
    DirectoriesFirstCheck: TCheckBox;
    ColumnsGroup: TLabel;
    ColumnsDivider: TRectangle;
    TypeColumnCheck: TCheckBox;
    SizeColumnCheck: TCheckBox;
    DateColumnCheck: TCheckBox;
    IconsGroup: TLabel;
    IconsDivider: TRectangle;
    FileIconsCheck: TCheckBox;
    FolderIconsCheck: TCheckBox;
    FontsPage: TVertScrollBox;
    FontsScalingGroup: TLabel;
    FontsScalingDivider: TRectangle;
    FontsDpiRow: TLayout;
    FontsDpiCheck: TCheckBox;
    FontsDpiBox: TNumberBox;
    FontsFitDialogsCheck: TCheckBox;
    FontsTargetsGroup: TLabel;
    FontsTargetsDivider: TRectangle;
    FontTargetsList: TListBox;
    FontTargetsRow: TLayout;
    FontTargetChangeButton: TButton;
    FontTargetColorBox: TComboColorBox;
    FontTargetPreview: TLabel;
    FontRulesGroup: TLabel;
    FontRulesDivider: TRectangle;
    FontRulesList: TListBox;
    FontRuleRow: TLayout;
    FontRuleExtensionEdit: TEdit;
    FontRuleAddButton: TButton;
    FontRuleChangeButton: TButton;
    FontRuleRemoveButton: TButton;
    FontRuleColorRow: TLayout;
    FontRuleColorLabel: TLabel;
    FontRuleColorBox: TComboColorBox;
    FontRuleHint: TLabel;
    FontsGroup: TLabel;
    FontsDivider: TRectangle;
    FontsRowHeightRow: TLayout;
    FontsRowHeightLabel: TLabel;
    FontsRowHeightBox: TNumberBox;
    FontsColumnsTopRow: TLayout;
    FontsColumnsTopLabel: TLabel;
    FontsColumnsTopBox: TNumberBox;
    FontsColumnsBottomRow: TLayout;
    FontsColumnsBottomLabel: TLabel;
    FontsColumnsBottomBox: TNumberBox;
    FontsHint: TLabel;
    IconsPage: TLayout;
    IconModeGroup: TLabel;
    IconModeDivider: TRectangle;
    IconsModeRow: TLayout;
    IconsModeLabel: TLabel;
    IconsModeCombo: TComboBox;
    IconsFileCheck: TCheckBox;
    IconsFolderCheck: TCheckBox;
    IconsHint: TLabel;
    IconsMissingGroup: TLabel;
    IconsMissingDivider: TRectangle;
    IconsSpecialFolderCheck: TCheckBox;
    IconsNetworkCheck: TCheckBox;
    IconsOverlayCheck: TCheckBox;
    IconsSizeLabel: TLabel;
    IconsSizeBox: TNumberBox;
    IconsMenuCheck: TCheckBox;
    IconsDriveCheck: TCheckBox;
    IconsMissingHint: TLabel;
    FormatsPage: TLayout;
    FormatsDateGroup: TLabel;
    FormatsDateDivider: TRectangle;
    FormatsDateRow: TLayout;
    FormatsDateLabel: TLabel;
    FormatsDateCombo: TComboBox;
    FormatsTimeRow: TLayout;
    FormatsTimeLabel: TLabel;
    FormatsTimeCombo: TComboBox;
    FormatsNumbersGroup: TLabel;
    FormatsNumbersDivider: TRectangle;
    FormatsThousandsRow: TLayout;
    FormatsThousandsLabel: TLabel;
    FormatsThousandsCombo: TComboBox;
    FormatsDecimalRow: TLayout;
    FormatsDecimalLabel: TLabel;
    FormatsDecimalCombo: TComboBox;
    FormatsPanelSizeRow: TLayout;
    FormatsPanelSizeLabel: TLabel;
    FormatsPanelSizeCombo: TComboBox;
    FormatsStatusSizeRow: TLayout;
    FormatsStatusSizeLabel: TLabel;
    FormatsStatusSizeCombo: TComboBox;
    FormatsHint: TLabel;
    FormatsMissingGroup: TLabel;
    FormatsMissingDivider: TRectangle;
    FormatsExtensionCheck: TCheckBox;
    FormatsSeparatorsCheck: TCheckBox;
    FormatsAlignCheck: TCheckBox;
    FormatsMissingHint: TLabel;
    GeneralPage: TLayout;
    GeneralGroup: TLabel;
    GeneralDivider: TRectangle;
    GeneralSaveSessionCheck: TCheckBox;
    GeneralAltSearchCheck: TCheckBox;
    GeneralHistoryRow: TLayout;
    GeneralHistoryLabel: TLabel;
    GeneralHistoryBox: TNumberBox;
    GeneralHint: TLabel;
    GeneralMissingGroup: TLabel;
    GeneralMissingDivider: TRectangle;
    GeneralMultiInstanceCheck: TCheckBox;
    GeneralTrayCheck: TCheckBox;
    GeneralDriveRootCheck: TCheckBox;
    GeneralSingleClickCheck: TCheckBox;
    GeneralAutoCompleteCheck: TCheckBox;
    GeneralNtfsCheck: TCheckBox;
    GeneralMissingHint: TLabel;
    ViewerEditorPage: TLayout;
    ViewerEditorGroup: TLabel;
    ViewerEditorDivider: TRectangle;
    ViewerRow: TLayout;
    ViewerLabel: TLabel;
    ViewerEdit: TEdit;
    ViewerBrowseButton: TButton;
    EditorRow: TLayout;
    EditorLabel: TLabel;
    EditorEdit: TEdit;
    EditorBrowseButton: TButton;
    ViewerEditorHint: TLabel;
    ViewerEditorMissingGroup: TLabel;
    ViewerEditorMissingDivider: TRectangle;
    ViewerByTypeCheck: TCheckBox;
    ViewerShiftF3Check: TCheckBox;
    ViewerAltF3Check: TCheckBox;
    ViewerInternalCheck: TCheckBox;
    ViewerEditorMissingHint: TLabel;
    ProgramDialog: TOpenDialog;
    QuickSearchPage: TLayout;
    QuickSearchGroup: TLabel;
    QuickSearchDivider: TRectangle;
    QuickSearchAltFilesCheck: TCheckBox;
    QuickSearchAltFoldersCheck: TCheckBox;
    QuickSearchHint: TLabel;
    DirectoryHistoryPage: TLayout;
    DirectoryHistoryGroup: TLabel;
    DirectoryHistoryDivider: TRectangle;
    DirectoryHistoryRow: TLayout;
    DirectoryHistoryLabel: TLabel;
    DirectoryHistoryBox: TNumberBox;
    DirectoryHistoryHint: TLabel;
    DirectoryHistoryMissingGroup: TLabel;
    DirectoryHistoryMissingDivider: TRectangle;
    DirectoryHistoryFrequentCheck: TCheckBox;
    DirectoryHistoryIconsCheck: TCheckBox;
    DirectoryHistoryWidthLabel: TLabel;
    DirectoryHistoryWidthBox: TNumberBox;
    DirectoryHistoryStorageCheck: TCheckBox;
    DirectoryHistoryScrollCheck: TCheckBox;
    DirectoryHistoryMissingHint: TLabel;
    AutoRefreshPage: TLayout;
    AutoRefreshGroup: TLabel;
    AutoRefreshDivider: TRectangle;
    AutoRefreshEnabledCheck: TCheckBox;
    AutoRefreshHint: TLabel;
    AutoRefreshMissingGroup: TLabel;
    AutoRefreshMissingDivider: TRectangle;
    AutoRefreshNetworkCheck: TCheckBox;
    AutoRefreshNotificationCheck: TCheckBox;
    AutoRefreshDelayLabel: TLabel;
    AutoRefreshDelayBox: TNumberBox;
    AutoRefreshMissingHint: TLabel;
    FtpPage: TLayout;
    FtpGroup: TLabel;
    FtpDivider: TRectangle;
    FtpWinScpRow: TLayout;
    FtpWinScpLabel: TLabel;
    FtpWinScpEdit: TEdit;
    FtpBrowseButton: TButton;
    FtpProtocolRow: TLayout;
    FtpProtocolLabel: TLabel;
    FtpProtocolCombo: TComboBox;
    FtpHint: TLabel;
    ZipPage: TLayout;
    ZipGroup: TLabel;
    ZipDivider: TRectangle;
    ZipLevelRow: TLayout;
    ZipLevelLabel: TLabel;
    ZipLevelBox: TNumberBox;
    ZipHint: TLabel;
    ZipMissingGroup: TLabel;
    ZipMissingDivider: TRectangle;
    Zip83Check: TCheckBox;
    ZipDamagedCheck: TCheckBox;
    ZipUnicodeCheck: TCheckBox;
    ZipMissingHint: TLabel;
    SevenZipPage: TLayout;
    PluginsPage: TLayout;
    PluginsMemo: TMemo;
    SevenZipGroup: TLabel;
    SevenZipDivider: TRectangle;
    SevenZipPathRow: TLayout;
    SevenZipPathLabel: TLabel;
    SevenZipBrowseButton: TButton;
    SevenZipPathEdit: TEdit;
    SevenZipLevelRow: TLayout;
    SevenZipLevelLabel: TLabel;
    SevenZipLevelBox: TNumberBox;
    SevenZipThreadsRow: TLayout;
    SevenZipThreadsLabel: TLabel;
    SevenZipThreadsBox: TNumberBox;
    SevenZipHint: TLabel;
    SevenZipMissingGroup: TLabel;
    SevenZipMissingDivider: TRectangle;
    SevenZipAlgorithmCheck: TCheckBox;
    SevenZipDictionaryCheck: TCheckBox;
    SevenZipSolidCheck: TCheckBox;
    SevenZipEncryptNamesCheck: TCheckBox;
    SevenZipMemoryLabel: TLabel;
    SevenZipMissingHint: TLabel;
    IgnoreListPage: TLayout;
    IgnoreGroup: TLabel;
    IgnoreDivider: TRectangle;
    IgnoreEnabledCheck: TCheckBox;
    IgnoreMasksLabel: TLabel;
    IgnoreMasksEdit: TEdit;
    IgnoreAddPathButton: TButton;
    IgnoreAddNameButton: TButton;
    IgnoreHint: TLabel;
    ColorsPage: TVertScrollBox;
    ColorsGroup: TLabel;
    ColorsDivider: TRectangle;
    DarkThemeCheck: TCheckBox;
    MarkRow: TLayout;
    ColorMarkLabel: TLabel;
    MarkColorBox: TComboColorBox;
    CursorRow: TLayout;
    ColorCursorLabel: TLabel;
    CursorColorBox: TComboColorBox;
    CursorInactiveRow: TLayout;
    ColorCursorInactiveLabel: TLabel;
    CursorInactiveColorBox: TComboColorBox;
    CursorBorderRow: TLayout;
    ColorCursorBorderLabel: TLabel;
    CursorBorderColorBox: TComboColorBox;
    CursorInactiveBorderRow: TLayout;
    ColorCursorInactiveBorderLabel: TLabel;
    CursorInactiveBorderColorBox: TComboColorBox;
    CursorBorderWidthRow: TLayout;
    ColorCursorBorderWidthLabel: TLabel;
    CursorBorderWidthBox: TNumberBox;
    InverseCursorCheck: TCheckBox;
    InverseSelectionCheck: TCheckBox;
    SystemCursorCheck: TCheckBox;
    SelectedRow: TLayout;
    ColorSelectedLabel: TLabel;
    SelectedColorBox: TComboColorBox;
    SelectedBoldCheck: TCheckBox;
    HeaderRow: TLayout;
    ColorHeaderLabel: TLabel;
    HeaderColorBox: TComboColorBox;
    BackgroundRow: TLayout;
    ColorBackgroundLabel: TLabel;
    BackgroundColorBox: TComboColorBox;
    AlternateBackgroundRow: TLayout;
    ColorAlternateBackgroundLabel: TLabel;
    AlternateBackgroundColorBox: TComboColorBox;
    TextRow: TLayout;
    ColorTextLabel: TLabel;
    TextColorBox: TComboColorBox;
    CursorTextRow: TLayout;
    ColorCursorTextLabel: TLabel;
    CursorTextColorBox: TComboColorBox;
    HeaderTextRow: TLayout;
    ColorHeaderTextLabel: TLabel;
    HeaderTextColorBox: TComboColorBox;
    RowColorsGroup: TLabel;
    RowColorsDivider: TRectangle;
    RowColorsList: TListBox;
    RowColorRow: TLayout;
    RowColorMaskEdit: TEdit;
    RowColorScopeCombo: TComboBox;
    RowColorColorBox: TComboColorBox;
    RowColorAddButton: TButton;
    RowColorRemoveButton: TButton;
    RowColorsHint: TLabel;
    BookmarkColorsGroup: TLabel;
    BookmarkColorsDivider: TRectangle;
    BookmarkPanelColorLabel: TLabel;
    BookmarkPanelColorBox: TComboColorBox;
    BookmarkButtonColorLabel: TLabel;
    BookmarkButtonColorBox: TComboColorBox;
    BookmarkEditorColorLabel: TLabel;
    BookmarkEditorColorBox: TComboColorBox;
    BookmarkColorsHint: TLabel;
    ColorHint: TLabel;
    LanguagePage: TLayout;
    LanguageGroup: TLabel;
    LanguageDivider: TRectangle;
    LanguageCombo: TComboBox;
    LanguageHint: TLabel;
    MiscPage: TLayout;
    MiscGroup: TLabel;
    MiscDivider: TRectangle;
    ConfirmRecycleCheck: TCheckBox;
    ConfirmPermanentCheck: TCheckBox;
    ConfirmOverwriteCheck: TCheckBox;
    ConfirmReadOnlyCheck: TCheckBox;
    ConfirmHiddenSystemCheck: TCheckBox;
    ConfirmDragCheck: TCheckBox;
    ConfirmHint: TLabel;
    KeysGroup: TLabel;
    KeysDivider: TRectangle;
    KeysRow: TLayout;
    KeysButton: TButton;
    KeysHint: TLabel;
    PlaceholderLabel: TLabel;
    Footer: TLayout;
    HelpButton: TButton;
    ResetButton: TButton;
    ResetAllButton: TButton;
    CloseButton: TButton;
    procedure SearchChange(Sender: TObject);
    procedure BarsChange(Sender: TObject);
    procedure FilePanelsChange(Sender: TObject);
    procedure IgnoreChange(Sender: TObject);
    procedure IgnoreAddPathClick(Sender: TObject);
    procedure IgnoreAddNameClick(Sender: TObject);
    procedure FontsChange(Sender: TObject);
    procedure FontsDpiCheckChange(Sender: TObject);
    procedure FontTargetsListChange(Sender: TObject);
    procedure FontTargetChangeClick(Sender: TObject);
    procedure FontTargetColorChange(Sender: TObject);
    procedure FontRulesListChange(Sender: TObject);
    procedure FontRuleAddClick(Sender: TObject);
    procedure FontRuleChangeClick(Sender: TObject);
    procedure FontRuleRemoveClick(Sender: TObject);
    procedure FontRuleColorChange(Sender: TObject);
    procedure FormatsChange(Sender: TObject);
    procedure IconsChange(Sender: TObject);
    procedure GeneralChange(Sender: TObject);
    procedure FtpChange(Sender: TObject);
    procedure FtpBrowseClick(Sender: TObject);
    procedure ExternalProgramsChange(Sender: TObject);
    procedure DirectoryHistoryChange(Sender: TObject);
    procedure DirectoryWatchChange(Sender: TObject);
    procedure ZipChange(Sender: TObject);
    procedure SevenZipChange(Sender: TObject);
    procedure SevenZipBrowseClick(Sender: TObject);
    procedure ViewerBrowseClick(Sender: TObject);
    procedure EditorBrowseClick(Sender: TObject);
    procedure ColorsChange(Sender: TObject);
    procedure DarkThemeChange(Sender: TObject);
    procedure RowColorsListChange(Sender: TObject);
    procedure RowColorAddClick(Sender: TObject);
    procedure RowColorRemoveClick(Sender: TObject);
    procedure RowColorColorChange(Sender: TObject);
    procedure LanguageChange(Sender: TObject);
    procedure SkinChange(Sender: TObject);
    procedure MiscChange(Sender: TObject);
    procedure KeysButtonClick(Sender: TObject);
    procedure ResetClick(Sender: TObject);
    procedure ResetAllClick(Sender: TObject);
    procedure CloseClick(Sender: TObject);
    procedure HelpClick(Sender: TObject);
  private
    FLanguage: IUiLanguage;
    FPresenter: TSettingsPresenter;
    FPages: TArray<ISettingsPage>;
    FIgnoreSelection: TArray<string>;
    FVisibleIds: TArray<string>;
    FVisibleGroupTitles: TArray<string>;
    FNavItems: TArray<TSettingsNavItem>;
    FNavGroups: TArray<TSettingsNavGroup>;
    FNavNodes: TArray<TFmxObject>;
    FUpdatingPage: Boolean;
    FActiveSectionId: string;
    FFileViewShown: TFileViewSettings;
    FColorShown: TFilePanelAppearance;
    FRowColors: TArray<TRowColorRule>;
    FUiFontsShown: TUiFontSettings;
    FSelectedFontTarget: Integer;
    FLanguageCodes: TArray<string>;
    FFileViewState: TFileViewSettingsState;
    FGeneralSettingsState: TGeneralSettingsState;
    FAppearanceState: TFilePanelAppearanceState;
    FArchiveState: TArchiveSettingsState;
    FKeyBindingModel: TKeyBindingsModel;
    FOnFileViewChanged: TProc<TFileViewSettings>;
    FOnKeyBindingsChanged: TProc<TKeyBindingOverrides>;
    FThemeFills, FThemeStrokes: TDictionary<TFmxObject, TAlphaColor>;
    FThemeTexts: TDictionary<TFmxObject, TAlphaColor>;
    FThemeStyled: TDictionary<TFmxObject, Boolean>;
    procedure SectionItemClick(Sender: TObject);
    procedure ClearNavItems;
    procedure UpdateNavItems(const AItems: TSettingsSectionItems);
    function SameSections(const AItems: TSettingsSectionItems): Boolean;
    function PageLinks: TArray<TControl>;
    function PageIds: TArray<string>;
    procedure UpdateFontPreview(const ASpec: TFontSpec; APreview: TLabel);
    procedure RefreshFontTargets;
    procedure RefreshFontRules;
    procedure UpdateSelectedFontPreview;
    procedure RefreshRowColorsList;
    procedure NotifyPageChanged;
    procedure NotifyKeyBindingsChanged;
    procedure RefreshPluginList;
  public
    destructor Destroy; override;
    function SectionCount: Integer;
    procedure SelectSectionIndex(AIndex: Integer);
    procedure ApplyLanguage(const ALanguage: IUiLanguage);
    procedure ApplyTheme;
    procedure Attach(const ABindings: TSettingsBindings);
    procedure ShowSections(const AItems: TSettingsSectionItems; const AActiveId: string);
    procedure ShowSection(const ATitle, ADescription, APlaceholder: string; AAvailable: Boolean);
    procedure SetResetEnabled(AEnabled: Boolean);
    procedure ShowBars(const ABars: TWorkspaceBars);
    function SelectedBars: TWorkspaceBars;
    procedure ShowSkins(const AItems: TArray<string>; const AActive: string);
    function SelectedSkin: string;
    procedure ShowConfirmations(const ASettings: TConfirmationSettings);
    function SelectedConfirmations: TConfirmationSettings;
    procedure ShowFilePanels(const ASettings: TFileViewSettings);
    function SelectedFilePanels: TFileViewSettings;
    procedure ShowIgnoreList(AEnabled: Boolean; const AMasks: string);
    function SelectedIgnoreEnabled: Boolean;
    function SelectedIgnoreMasks: string;
    procedure ShowColors(const AAppearance: TFilePanelAppearance);
    function TrySelectedColors(out AAppearance: TFilePanelAppearance): Boolean;
    procedure ShowRowColors(const ARules: TArray<TRowColorRule>);
    function SelectedRowColors(
      const ACurrent: TArray<TRowColorRule>): TArray<TRowColorRule>;
    procedure ShowBookmarkMenus(const ASettings: TBookmarkMenuSettings);
    function SelectedBookmarkMenus(
      const ACurrent: TBookmarkMenuSettings): TBookmarkMenuSettings;
    procedure ShowFontSettings(const AAppearance: TFilePanelAppearance);
    function TrySelectedFontSettings(const ACurrent: TFilePanelAppearance;
      out AUpdated: TFilePanelAppearance): Boolean;
    procedure ShowUiFonts(const ASettings: TUiFontSettings);
    function SelectedUiFonts(const ACurrent: TUiFontSettings): TUiFontSettings;
    procedure ShowFormats(const ASettings: TFileFormatSettings);
    function SelectedFormats: TFileFormatSettings;
    procedure ShowIcons(const ASettings: TFileViewSettings);
    function SelectedIcons(const ACurrent: TFileViewSettings): TFileViewSettings;
    procedure ShowGeneralSettings(const ASettings: TGeneralSettings);
    function SelectedGeneralSettings: TGeneralSettings;
    procedure ShowExternalPrograms(const ASettings: TExternalProgramSettings);
    function SelectedExternalPrograms: TExternalProgramSettings;
    procedure ShowFtpSettings(const ASettings: TFtpSettings);
    function SelectedFtpSettings: TFtpSettings;
    procedure ShowDirectoryHistory(const ASettings: TDirectoryHistorySettings);
    function SelectedDirectoryHistory: TDirectoryHistorySettings;
    procedure ShowDirectoryWatch(const ASettings: TDirectoryWatchSettings);
    function SelectedDirectoryWatch: TDirectoryWatchSettings;
    procedure ShowArchiveSettings(const ASettings: TArchiveSettings;
      AKind: TArchiveSettingsKind);
    function SelectedArchiveSettings(const ACurrent: TArchiveSettings;
      AKind: TArchiveSettingsKind): TArchiveSettings;
    procedure ShowLanguage(const AOptions: TLanguageOptions; const ACode: string);
    function SelectedLanguageCode: string;
  end;

implementation

uses
  FMX.DialogService,
  FF2P.Fmx.KeyBindingsDialog,
  FF2P.Presentation.Theme;

{$R *.fmx}

const
  FontTargetCount = 9;
  FontTargetKeys: array[0..FontTargetCount - 1] of string = (
    'settings.fonts.target.menu',
    'settings.fonts.target.action_bar',
    'settings.fonts.target.drives',
    'settings.fonts.target.bookmarks',
    'settings.fonts.target.quick',
    'settings.fonts.target.folders',
    'settings.fonts.target.files',
    'settings.fonts.target.main',
    'settings.fonts.target.dialog');
  FontTargetDefaults: array[0..FontTargetCount - 1] of string = (
    'Top menu',
    'Action buttons',
    'Drives',
    'Bookmarks',
    'Quick folders',
    'Folder font',
    'File font',
    'Main window',
    'Dialogs');

function FontTargetName(ALanguage: IUiLanguage; AIndex: Integer): string;
begin
  if (AIndex < 0) or (AIndex >= FontTargetCount) then
    Exit('');
  Result := UiText(ALanguage, FontTargetKeys[AIndex],
    FontTargetDefaults[AIndex]);
end;

function GetTargetFont(const ASettings: TUiFontSettings; AIndex: Integer): TFontSpec;
begin
  case AIndex of
    0: Result := ASettings.Menu;
    1: Result := ASettings.ActionBar;
    2: Result := ASettings.Drives;
    3: Result := ASettings.Bookmarks;
    4: Result := ASettings.QuickFolders;
    5: Result := ASettings.Folders;
    6: Result := ASettings.Files;
    7: Result := ASettings.Main;
    8: Result := ASettings.Dialog;
  else
    Result := ASettings.Files;
  end;
end;

procedure SetTargetFont(var ASettings: TUiFontSettings; AIndex: Integer;
  const ASpec: TFontSpec);
begin
  case AIndex of
    0: ASettings.Menu := ASpec;
    1: ASettings.ActionBar := ASpec;
    2: ASettings.Drives := ASpec;
    3: ASettings.Bookmarks := ASpec;
    4: ASettings.QuickFolders := ASpec;
    5: ASettings.Folders := ASpec;
    6: ASettings.Files := ASpec;
    7: ASettings.Main := ASpec;
    8: ASettings.Dialog := ASpec;
  end;
end;

function SettingsFillThemeColor(AColor: TAlphaColor;
  out AResult: TAlphaColor): Boolean;
var
  Theme: TAppTheme;
begin
  Theme := AppTheme;
  Result := True;
  if AColor = TAlphaColor($FFF3F5F9) then
    AResult := Theme.Canvas
  else if AColor = TAlphaColor($FFFFFFFF) then
    AResult := Theme.Surface
  else if AColor = TAlphaColor($FFF4F7FC) then
    AResult := Theme.SubtleSurface
  else if AColor = TAlphaColor($FF17253F) then
    AResult := Theme.Sidebar
  else if AColor = TAlphaColor($FFE7ECF3) then
    AResult := Theme.Divider
  else if AColor = TAlphaColor($FFE4EDFA) then
    AResult := Theme.HoverSurface
  else
    Result := False;
end;

function SettingsStrokeThemeColor(AColor: TAlphaColor;
  out AResult: TAlphaColor): Boolean;
var
  Theme: TAppTheme;
begin
  Theme := AppTheme;
  Result := True;
  if AColor = TAlphaColor($FFE1E7EF) then
    AResult := Theme.Border
  else if AColor = TAlphaColor($FFE7ECF3) then
    AResult := Theme.Divider
  else
    Result := False;
end;

function SettingsTextThemeColor(AColor: TAlphaColor;
  out AResult: TAlphaColor): Boolean;
var
  Theme: TAppTheme;
begin
  Theme := AppTheme;
  Result := True;
  if (AColor = TAlphaColor($FF1F2D48)) or
    (AColor = TAlphaColor($FF000000)) or
    (AColor = TAlphaColor($FFFFFFFF)) then
    AResult := Theme.TextPrimary
  else if (AColor = TAlphaColor($FF5B687A)) or
    (AColor = TAlphaColor($FF6B7788)) then
    AResult := Theme.TextSecondary
  else if AColor = TAlphaColor($FF2563EB) then
    AResult := Theme.Accent
  else if AColor = TAlphaColor($FFB8C6DC) then
    AResult := Theme.SidebarMuted
  else
    Result := False;
end;

procedure TSettingsForm.ApplyTheme;
var
  Dark: Boolean;
  ColorsActive: Boolean;
  procedure ForceLightText(AObject: TFmxObject);
  var
    Index: Integer;
    Child: TFmxObject;
    TextLabel: TLabel;
    Check: TCheckBox;
  begin
    if AObject is TLabel then
    begin
      TextLabel := TLabel(AObject);
      if TStyledSetting.FontColor in TextLabel.StyledSettings then
      begin
        TextLabel.StyledSettings := TextLabel.StyledSettings -
          [TStyledSetting.FontColor];
        TextLabel.TextSettings.FontColor := TAlphaColor($FF1F2D48);
      end;
    end
    else if AObject is TCheckBox then
    begin
      Check := TCheckBox(AObject);
      Check.StyledSettings := Check.StyledSettings -
        [TStyledSetting.FontColor];
      Check.TextSettings.FontColor := TAlphaColor($FF1F2D48);
    end;
    for Index := 0 to AObject.ChildrenCount - 1 do
    begin
      Child := AObject.Children[Index];
      if Assigned(Child) then
        ForceLightText(Child);
    end;
  end;
  procedure Visit(AObject: TFmxObject);
  var
    Index: Integer;
    Child: TFmxObject;
    Shape: TShape;
    Text: TTextControl;
    TextLabel: TLabel;
    Original, NewColor: TAlphaColor;
    WasStyled: Boolean;
  begin
    if AObject is TSettingsNavItem then
    begin
      TSettingsNavItem(AObject).ApplyTheme;
      Exit;
    end;
    if AObject is TSettingsNavGroup then
    begin
      TSettingsNavGroup(AObject).ApplyTheme;
      Exit;
    end;
    if AObject is TComboColorBox then
      Exit;
    if AObject = PageCard then
    begin
      if Dark and ColorsActive then
      begin
        FThemeFills.Remove(AObject);
        FThemeStrokes.Remove(AObject);
        PageCard.Fill.Color := TAlphaColor($FFFFFFFF);
        PageCard.Stroke.Color := TAlphaColor($FFE1E7EF);
      end;
    end
    else if AObject = ColorsPage then
    begin
      if Dark then
        ForceLightText(ColorsPage);
      Exit;
    end;
    if (AObject <> PageCard) or not (Dark and ColorsActive) then
    if AObject is TShape then
    begin
      Shape := TShape(AObject);
      if Dark then
      begin
        if (Shape.Fill.Kind = TBrushKind.Solid) and
          not FThemeFills.ContainsKey(AObject) and
          SettingsFillThemeColor(Shape.Fill.Color, NewColor) then
        begin
          FThemeFills.Add(AObject, Shape.Fill.Color);
          Shape.Fill.Color := NewColor;
        end;
        if (Shape.Stroke.Kind <> TBrushKind.None) and
          not FThemeStrokes.ContainsKey(AObject) and
          SettingsStrokeThemeColor(Shape.Stroke.Color, NewColor) then
        begin
          FThemeStrokes.Add(AObject, Shape.Stroke.Color);
          Shape.Stroke.Color := NewColor;
        end;
      end
      else
      begin
        if FThemeFills.TryGetValue(AObject, Original) then
        begin
          Shape.Fill.Color := Original;
          FThemeFills.Remove(AObject);
        end;
        if FThemeStrokes.TryGetValue(AObject, Original) then
        begin
          Shape.Stroke.Color := Original;
          FThemeStrokes.Remove(AObject);
        end;
      end;
    end;
    if AObject is TLabel then
    begin
      TextLabel := TLabel(AObject);
      if Dark then
      begin
        if not FThemeTexts.ContainsKey(AObject) and
          SettingsTextThemeColor(TextLabel.TextSettings.FontColor, NewColor) then
        begin
          WasStyled := TStyledSetting.FontColor in TextLabel.StyledSettings;
          FThemeTexts.Add(AObject, TextLabel.TextSettings.FontColor);
          FThemeStyled.Add(AObject, WasStyled);
          if WasStyled then
            TextLabel.StyledSettings := TextLabel.StyledSettings -
              [TStyledSetting.FontColor];
          TextLabel.TextSettings.FontColor := NewColor;
        end;
      end
      else if FThemeTexts.TryGetValue(AObject, Original) then
      begin
        TextLabel.TextSettings.FontColor := Original;
        if FThemeStyled.TryGetValue(AObject, WasStyled) and WasStyled then
          TextLabel.StyledSettings := TextLabel.StyledSettings +
            [TStyledSetting.FontColor];
        FThemeTexts.Remove(AObject);
        FThemeStyled.Remove(AObject);
      end;
    end
    else if AObject is TTextControl then
    begin
      Text := TTextControl(AObject);
      if Dark then
      begin
        if not FThemeTexts.ContainsKey(AObject) and
          SettingsTextThemeColor(Text.TextSettings.FontColor, NewColor) then
        begin
          WasStyled := TStyledSetting.FontColor in Text.StyledSettings;
          FThemeTexts.Add(AObject, Text.TextSettings.FontColor);
          FThemeStyled.Add(AObject, WasStyled);
          if WasStyled then
            Text.StyledSettings := Text.StyledSettings -
              [TStyledSetting.FontColor];
          Text.TextSettings.FontColor := NewColor;
        end;
      end
      else if FThemeTexts.TryGetValue(AObject, Original) then
      begin
        Text.TextSettings.FontColor := Original;
        if FThemeStyled.TryGetValue(AObject, WasStyled) and WasStyled then
          Text.StyledSettings := Text.StyledSettings +
            [TStyledSetting.FontColor];
        FThemeTexts.Remove(AObject);
        FThemeStyled.Remove(AObject);
      end;
    end;
    for Index := 0 to AObject.ChildrenCount - 1 do
    begin
      Child := AObject.Children[Index];
      if Assigned(Child) then
        Visit(Child);
    end;
  end;
begin
  if not Assigned(FThemeFills) then
    FThemeFills := TDictionary<TFmxObject, TAlphaColor>.Create;
  if not Assigned(FThemeStrokes) then
    FThemeStrokes := TDictionary<TFmxObject, TAlphaColor>.Create;
  if not Assigned(FThemeTexts) then
    FThemeTexts := TDictionary<TFmxObject, TAlphaColor>.Create;
  if not Assigned(FThemeStyled) then
    FThemeStyled := TDictionary<TFmxObject, Boolean>.Create;
  Dark := AppThemeMode = atmDark;
  ColorsActive := FActiveSectionId = SettingsColorsSectionId;
  Visit(Self);
  if not Dark then
  begin
    FThemeFills.Clear;
    FThemeStrokes.Clear;
    FThemeTexts.Clear;
    FThemeStyled.Clear;
  end;
end;

destructor TSettingsForm.Destroy;
begin
  ClearNavItems;
  FreeAndNil(FThemeFills);
  FreeAndNil(FThemeStrokes);
  FreeAndNil(FThemeTexts);
  FreeAndNil(FThemeStyled);
  FreeAndNil(FKeyBindingModel);
  FreeAndNil(FPresenter);
  FreeAndNil(FFileViewState);
  FreeAndNil(FGeneralSettingsState);
  FreeAndNil(FAppearanceState);
  FreeAndNil(FArchiveState);
  inherited;
end;

function RowColorScopeName(ALanguage: IUiLanguage;
  AScope: TRowColorScope): string;
const
  Keys: array[TRowColorScope] of string = (
    'settings.colors.scope_all',
    'settings.colors.scope_files',
    'settings.colors.scope_folders');
  Defaults: array[TRowColorScope] of string = ('All', 'Files', 'Folders');
begin
  Result := UiText(ALanguage, Keys[AScope], Defaults[AScope]);
end;

function NormalizeRowColorMask(const AText: string): string;
var
  Mask: string;
begin
  Mask := Trim(AText);
  if Mask = '' then
    Exit('*');
  if (Mask = '*') or (Pos('*', Mask) > 0) or (Pos('?', Mask) > 0) then
    Exit(Mask);
  while (Length(Mask) > 0) and (Mask[1] = '.') do
    Delete(Mask, 1, 1);
  if Mask = '' then
    Result := '*'
  else
    Result := '*.' + Mask;
end;

procedure TSettingsForm.ApplyLanguage(const ALanguage: IUiLanguage);
var
  UpdatingPage: Boolean;
  ScopeIndex: Integer;
begin
  FLanguage := ALanguage;
  Caption := UiText(FLanguage, 'settings.caption', 'Settings');
  BrandLabel.Text := 'FF2P';
  BrandSubtitle.Text := Caption;
  SearchEdit.TextPrompt := UiText(FLanguage, 'settings.search', 'Search settings');
  HelpButton.Text := UiText(FLanguage, 'settings.help', 'Help');
  ResetButton.Text := UiText(FLanguage, 'settings.reset', 'Reset section');
  ResetAllButton.Text := UiText(FLanguage, 'settings.reset_all', 'Reset all settings');
  CloseButton.Text := UiText(FLanguage, 'settings.close', 'Close');
  ViewPanelsGroup.Text := UiText(FLanguage, 'settings.group.panel_bars', 'Panel bars');
  ButtonsCheck.Text := UiText(FLanguage, 'viewsettings.bar_buttons', 'Action buttons');
  DrivesCheck.Text := UiText(FLanguage, 'viewsettings.bar_drives', 'Drives');
  BookmarksCheck.Text := UiText(FLanguage, 'viewsettings.bar_bookmarks', 'Bookmarks');
  QuickFoldersCheck.Text := UiText(FLanguage, 'viewsettings.bar_quickfolders', 'Quick folders');
  ViewRowsGroup.Text := UiText(FLanguage, 'settings.group.window_rows', 'Window rows');
  PathCheck.Text := UiText(FLanguage, 'viewsettings.bar_path', 'Path bar');
  StatusCheck.Text := UiText(FLanguage, 'viewsettings.bar_status', 'Status bar');
  CommandLineCheck.Text := UiText(FLanguage, 'viewsettings.bar_commandline', 'Command line');
  FKeysCheck.Text := UiText(FLanguage, 'viewsettings.bar_fkeys', 'Function keys');
  SkinGroup.Text := UiText(FLanguage, 'settings.group.skin', 'Skin');
  SkinHint.Text := UiText(FLanguage, 'settings.skin.hint',
    'Main window layout skin. Changes apply immediately.');
  FontsGroup.Text := UiText(FLanguage, 'settings.group.fonts', 'Row size and spacing');
  FontsRowHeightLabel.Text := UiText(FLanguage, 'settings.fonts.row_height',
    'Row height (px)');
  FontsColumnsTopLabel.Text := UiText(FLanguage, 'settings.fonts.padding_top',
    'Column padding top (px)');
  FontsColumnsBottomLabel.Text := UiText(FLanguage, 'settings.fonts.padding_bottom',
    'Column padding bottom (px)');
  FontsHint.Text := UiText(FLanguage, 'settings.fonts.hint',
    'Row height and column padding apply immediately.');
  FontsScalingGroup.Text := UiText(FLanguage, 'settings.fonts.scaling_group',
    'Dialog scaling (not applied to the main window)');
  FontsDpiCheck.Text := UiText(FLanguage, 'settings.fonts.dpi',
    'DPI (dots per inch):');
  FontsFitDialogsCheck.Text := UiText(FLanguage, 'settings.fonts.fit_dialogs',
    'Fit dialog sizes to large fonts');
  FontsTargetsGroup.Text := UiText(FLanguage, 'settings.fonts.targets_group',
    'Interface fonts');
  FontTargetChangeButton.Text := UiText(FLanguage, 'settings.fonts.change',
    'Change font...');
  FontRulesGroup.Text := UiText(FLanguage, 'settings.fonts.rules_group',
    'File type fonts');
  FontRuleExtensionEdit.TextPrompt := UiText(FLanguage,
    'settings.fonts.rule_prompt', '.ext');
  FontRuleAddButton.Text := UiText(FLanguage, 'settings.fonts.rule_add',
    'Add');
  FontRuleChangeButton.Text := UiText(FLanguage, 'settings.fonts.rule_change',
    'Change font');
  FontRuleRemoveButton.Text := UiText(FLanguage, 'settings.fonts.rule_remove',
    'Remove');
  FontRuleColorLabel.Text := UiText(FLanguage, 'settings.fonts.rule_color',
    'Rule font color');
  FontRuleHint.Text := UiText(FLanguage, 'settings.fonts.rule_hint',
    'Enter an extension, add a rule, then choose its font and color.');
  FormatsDateGroup.Text := UiText(FLanguage, 'settings.group.formats_date',
    'Date and time');
  FormatsDateLabel.Text := UiText(FLanguage, 'settings.formats.date_order',
    'Date order');
  FormatsTimeLabel.Text := UiText(FLanguage, 'settings.formats.time_format',
    'Time format');
  FormatsNumbersGroup.Text := UiText(FLanguage, 'settings.formats.numbers_group',
    'Numbers and sizes');
  FormatsThousandsLabel.Text := UiText(FLanguage, 'settings.formats.thousands',
    'Thousands separator');
  FormatsDecimalLabel.Text := UiText(FLanguage, 'settings.formats.decimal',
    'Decimal separator');
  FormatsPanelSizeLabel.Text := UiText(FLanguage, 'settings.formats.panel_size',
    'Panel size units');
  FormatsStatusSizeLabel.Text := UiText(FLanguage, 'settings.formats.status_size',
    'Status size units');
  FormatsHint.Text := UiText(FLanguage, 'settings.formats.hint',
    'Date and number formats apply immediately.');
  FormatsMissingGroup.Text := UiText(FLanguage, 'settings.formats.missing_group',
    'Columns');
  FormatsExtensionCheck.Text := UiText(FLanguage, 'settings.formats.missing_extension',
    'Extension as a separate column');
  FormatsSeparatorsCheck.Text := UiText(FLanguage, 'settings.formats.missing_separators',
    'Position column separators');
  FormatsAlignCheck.Text := UiText(FLanguage, 'settings.formats.missing_align',
    'Align values by width');
  FormatsMissingHint.Text := UiText(FLanguage, 'settings.formats.missing_hint',
    'Column separator, alignment and extension options will appear with the feature.');
  UpdatingPage := FUpdatingPage;
  FUpdatingPage := True;
  try
  FormatsDateCombo.Items.Clear;
  FormatsDateCombo.Items.Add(UiText(FLanguage, 'settings.formats.date_dmy', 'DD.MM.YYYY'));
  FormatsDateCombo.Items.Add(UiText(FLanguage, 'settings.formats.date_ymd', 'YYYY-MM-DD'));
  FormatsDateCombo.Items.Add(UiText(FLanguage, 'settings.formats.date_mdy', 'MM/DD/YYYY'));
  FormatsTimeCombo.Items.Clear;
  FormatsTimeCombo.Items.Add(UiText(FLanguage, 'settings.formats.time_24', '24 hours'));
  FormatsTimeCombo.Items.Add(UiText(FLanguage, 'settings.formats.time_12',
    '12 hours (AM/PM)'));
  FormatsThousandsCombo.Items.Clear;
  FormatsThousandsCombo.Items.Add(UiText(FLanguage, 'settings.formats.thousands_space', 'Space'));
  FormatsThousandsCombo.Items.Add(UiText(FLanguage, 'settings.formats.thousands_comma', 'Comma'));
  FormatsThousandsCombo.Items.Add(UiText(FLanguage, 'settings.formats.thousands_none', 'None'));
  FormatsDecimalCombo.Items.Clear;
  FormatsDecimalCombo.Items.Add(UiText(FLanguage, 'settings.formats.decimal_dot', 'Dot'));
  FormatsDecimalCombo.Items.Add(UiText(FLanguage, 'settings.formats.decimal_comma', 'Comma'));
  FormatsPanelSizeCombo.Items.Clear;
  FormatsPanelSizeCombo.Items.Add(UiText(FLanguage, 'settings.formats.size_kb', 'KB'));
  FormatsPanelSizeCombo.Items.Add(UiText(FLanguage, 'settings.formats.size_bytes', 'Bytes'));
  FormatsPanelSizeCombo.Items.Add(UiText(FLanguage, 'settings.formats.size_auto',
    'Automatic units'));
  FormatsStatusSizeCombo.Items.Clear;
  FormatsStatusSizeCombo.Items.Add(UiText(FLanguage, 'settings.formats.size_kb', 'KB'));
  FormatsStatusSizeCombo.Items.Add(UiText(FLanguage, 'settings.formats.size_bytes', 'Bytes'));
  FormatsStatusSizeCombo.Items.Add(UiText(FLanguage, 'settings.formats.size_auto',
    'Automatic units'));
  finally
    FUpdatingPage := UpdatingPage;
  end;
  IconModeGroup.Text := UiText(FLanguage, 'settings.group.icons', 'File icons');
  IconsModeLabel.Text := UiText(FLanguage, 'settings.icons.mode', 'Icon display');
  IconsFileCheck.Text := UiText(FLanguage, 'settings.icons.file_icons',
    'Show file icons');
  IconsFolderCheck.Text := UiText(FLanguage, 'settings.icons.folder_icons',
    'Show folder icons');
  IconsHint.Text := UiText(FLanguage, 'settings.icons.hint',
    'Icon display changes apply immediately.');
  IconsMissingGroup.Text := UiText(FLanguage, 'settings.icons.missing_group',
    'Special icons');
  IconsSpecialFolderCheck.Text := UiText(FLanguage, 'settings.icons.missing_special',
    'Special folder icons');
  IconsNetworkCheck.Text := UiText(FLanguage, 'settings.icons.missing_network',
    'Network icons');
  IconsOverlayCheck.Text := UiText(FLanguage, 'settings.icons.missing_overlays',
    'Icon overlays');
  IconsSizeLabel.Text := UiText(FLanguage, 'settings.icons.size',
    'Icon size (px)');
  IconsMenuCheck.Text := UiText(FLanguage, 'settings.icons.missing_menu',
    'Main menu icons');
  IconsDriveCheck.Text := UiText(FLanguage, 'settings.icons.missing_drive',
    'Drive icons');
  IconsMissingHint.Text := UiText(FLanguage, 'settings.icons.missing_hint',
    'Special icons, overlays, sizes and menu icons will appear with the feature.');
  UpdatingPage := FUpdatingPage;
  FUpdatingPage := True;
  try
    IconsModeCombo.Items.Clear;
    IconsModeCombo.Items.Add(UiText(FLanguage, 'settings.icons.mode_all',
      'All associated icons'));
    IconsModeCombo.Items.Add(UiText(FLanguage, 'settings.icons.mode_programs',
      'Programs and shortcuts only'));
    IconsModeCombo.Items.Add(UiText(FLanguage, 'settings.icons.mode_standard',
      'Standard file icon'));
  finally
    FUpdatingPage := UpdatingPage;
  end;
  GeneralGroup.Text := UiText(FLanguage, 'settings.group.general', 'General');
  GeneralSaveSessionCheck.Text := UiText(FLanguage, 'settings.general.save_session',
    'Save panels and tabs on exit');
  GeneralAltSearchCheck.Text := UiText(FLanguage, 'settings.general.alt_search',
    'Quick search by Alt+letter');
  GeneralHistoryLabel.Text := UiText(FLanguage, 'settings.general.history_limit',
    'History limit');
  GeneralHint.Text := UiText(FLanguage, 'settings.general.hint',
    'General changes apply immediately.');
  GeneralMissingGroup.Text := UiText(FLanguage, 'settings.general.missing_group',
    'Other Total Commander options');
  GeneralMultiInstanceCheck.Text := UiText(FLanguage, 'settings.general.single_instance',
    'Prevent multiple instances');
  GeneralTrayCheck.Text := UiText(FLanguage, 'settings.general.tray',
    'Minimize to tray');
  GeneralDriveRootCheck.Text := UiText(FLanguage, 'settings.general.drive_root',
    'Go to drive root on drive change');
  GeneralSingleClickCheck.Text := UiText(FLanguage, 'settings.general.single_click',
    'Single-click launch');
  GeneralAutoCompleteCheck.Text := UiText(FLanguage, 'settings.general.autocomplete',
    'Path autocompletion');
  GeneralNtfsCheck.Text := UiText(FLanguage, 'settings.general.ntfs',
    'NTFS time correction (ignore 1 hour)');
  GeneralMissingHint.Text := UiText(FLanguage, 'settings.general.missing_hint',
    'These options will appear with the feature.');
  ViewerEditorGroup.Text := UiText(FLanguage, 'settings.group.viewer_editor',
    'External viewer and editor');
  ViewerLabel.Text := UiText(FLanguage, 'settings.viewer_editor.viewer', 'Viewer program');
  EditorLabel.Text := UiText(FLanguage, 'settings.viewer_editor.editor', 'Editor program');
  ViewerBrowseButton.Text := UiText(FLanguage, 'settings.viewer_editor.browse', 'Browse...');
  EditorBrowseButton.Text := UiText(FLanguage, 'settings.viewer_editor.browse', 'Browse...');
  ViewerEditorHint.Text := UiText(FLanguage, 'settings.viewer_editor.hint',
    'Relative paths are resolved from the FF2P folder. F3/F4 are changed in Key bindings.');
  ViewerEditorMissingGroup.Text := UiText(FLanguage, 'settings.viewer_editor.missing_group',
    'Other viewer options');
  ViewerByTypeCheck.Text := UiText(FLanguage, 'settings.viewer_editor.missing_types',
    'Viewer by file type');
  ViewerShiftF3Check.Text := UiText(FLanguage, 'settings.viewer_editor.missing_shift_f3',
    'Shift+F3 view');
  ViewerAltF3Check.Text := UiText(FLanguage, 'settings.viewer_editor.missing_alt_f3',
    'Alt+F3 alternative viewer');
  ViewerInternalCheck.Text := UiText(FLanguage, 'settings.viewer_editor.missing_internal',
    'Internal viewer');
  ViewerEditorMissingHint.Text := UiText(FLanguage, 'settings.viewer_editor.missing_hint',
    'These options will appear with the feature.');
  FtpGroup.Text := UiText(FLanguage, 'settings.group.ftp', 'FTP');
  FtpWinScpLabel.Text := UiText(FLanguage, 'settings.ftp.winscp_path',
    'WinSCP command-line program');
  FtpBrowseButton.Text := UiText(FLanguage, 'settings.ftp.browse', 'Browse...');
  FtpProtocolLabel.Text := UiText(FLanguage, 'settings.ftp.default_protocol',
    'Default protocol');
  FtpHint.Text := UiText(FLanguage, 'settings.ftp.hint',
    'WinSCP is used for FTP, FTPS and SFTP connections. Leave the path empty to find WinSCP automatically.');
  if FtpProtocolCombo.Items.Count = 0 then
  begin
    FtpProtocolCombo.Items.Add('SFTP');
    FtpProtocolCombo.Items.Add('FTP');
    FtpProtocolCombo.Items.Add('FTPS');
  end;
  QuickSearchGroup.Text := UiText(FLanguage, 'settings.group.quick_search', 'Quick search');
  QuickSearchAltFilesCheck.Text := UiText(FLanguage, 'settings.quick_search.alt_files',
    'Alt+letter - files by name prefix');
  QuickSearchAltFoldersCheck.Text := UiText(FLanguage, 'settings.quick_search.alt_folders',
    'Alt+Shift+letter - folders by name prefix');
  QuickSearchHint.Text := UiText(FLanguage, 'settings.quick_search.hint',
    'Quick search behavior is fixed for now; mode settings will appear later.');
  DirectoryHistoryGroup.Text := UiText(FLanguage, 'settings.group.directory_history',
    'Directory history');
  DirectoryHistoryLabel.Text := UiText(FLanguage, 'settings.directory_history.recent_limit',
    'Recent directories');
  DirectoryHistoryHint.Text := UiText(FLanguage, 'settings.directory_history.hint',
    'Recent folders in the address drop-down; changes apply immediately.');
  DirectoryHistoryMissingGroup.Text := UiText(FLanguage, 'settings.directory_history.missing_group',
    'Other history options');
  DirectoryHistoryFrequentCheck.Text := UiText(FLanguage, 'settings.directory_history.missing_frequent',
    'Frequent directories limit');
  DirectoryHistoryIconsCheck.Text := UiText(FLanguage, 'settings.directory_history.missing_icons',
    'Icons and font in the history list');
  DirectoryHistoryWidthLabel.Text := UiText(FLanguage,
    'settings.directory_history.width', 'History list width (px, 0 = auto)');
  DirectoryHistoryStorageCheck.Text := UiText(FLanguage, 'settings.directory_history.missing_storage',
    'History storage location');
  DirectoryHistoryScrollCheck.Text := UiText(FLanguage, 'settings.directory_history.missing_scroll',
    'Remember scroll position');
  DirectoryHistoryMissingHint.Text := UiText(FLanguage, 'settings.directory_history.missing_hint',
    'These options will appear with the feature.');
  AutoRefreshGroup.Text := UiText(FLanguage, 'settings.group.auto_refresh', 'Auto refresh');
  AutoRefreshEnabledCheck.Text := UiText(FLanguage, 'settings.auto_refresh.enabled',
    'Update panels automatically');
  AutoRefreshHint.Text := UiText(FLanguage, 'settings.auto_refresh.hint',
    'Local folders are watched for changes and the panel refreshes automatically.');
  AutoRefreshMissingGroup.Text := UiText(FLanguage, 'settings.auto_refresh.missing_group',
    'Other refresh options');
  AutoRefreshNetworkCheck.Text := UiText(FLanguage, 'settings.auto_refresh.network',
    'Watch network drives');
  AutoRefreshNotificationCheck.Text := UiText(FLanguage, 'settings.auto_refresh.notification',
    'Show refresh notification');
  AutoRefreshDelayLabel.Text := UiText(FLanguage,
    'settings.auto_refresh.delay_label', 'Refresh delay (ms)');
  AutoRefreshMissingHint.Text := UiText(FLanguage, 'settings.auto_refresh.missing_hint',
    'These options will appear with the feature.');
  ZipGroup.Text := UiText(FLanguage, 'settings.group.zip', 'ZIP archiver');
  ZipLevelLabel.Text := UiText(FLanguage, 'settings.zip.level', 'Compression level');
  ZipHint.Text := UiText(FLanguage, 'settings.zip.hint',
    'Default compression level for new ZIP archives.');
  ZipMissingGroup.Text := UiText(FLanguage, 'settings.zip.missing_group', 'Other ZIP options');
  Zip83Check.Text := UiText(FLanguage, 'settings.zip.missing_83', 'Use 8.3 names');
  ZipDamagedCheck.Text := UiText(FLanguage, 'settings.zip.missing_damaged',
    'Handle incomplete/damaged archives');
  ZipUnicodeCheck.Text := UiText(FLanguage, 'settings.zip.missing_unicode', 'Unicode names');
  ZipMissingHint.Text := UiText(FLanguage, 'settings.zip.missing_hint',
    'These options will appear with the feature.');
  SevenZipGroup.Text := UiText(FLanguage, 'settings.group.7zip', '7-Zip archiver');
  SevenZipPathLabel.Text := UiText(FLanguage, 'settings.7zip.path', '7-Zip program');
  SevenZipBrowseButton.Text := UiText(FLanguage, 'settings.7zip.browse', 'Browse...');
  SevenZipLevelLabel.Text := UiText(FLanguage, 'settings.7zip.level', 'Compression level');
  SevenZipThreadsLabel.Text := UiText(FLanguage, 'settings.7zip.threads', 'Threads (0 = auto)');
  SevenZipHint.Text := UiText(FLanguage, 'settings.7zip.hint',
    'The path is relative to the FF2P folder. Threads apply to 7z/ZIP/TAR packing.');
  SevenZipMissingGroup.Text := UiText(FLanguage, 'settings.7zip.missing_group',
    'Other 7-Zip options');
  SevenZipAlgorithmCheck.Text := UiText(FLanguage, 'settings.7zip.missing_algorithm', 'Algorithm');
  SevenZipDictionaryCheck.Text := UiText(FLanguage, 'settings.7zip.missing_dictionary', 'Dictionary size');
  SevenZipSolidCheck.Text := UiText(FLanguage, 'settings.7zip.missing_solid', 'Solid block');
  SevenZipEncryptNamesCheck.Text := UiText(FLanguage, 'settings.7zip.missing_encrypt_names',
    'Encrypt file names');
  SevenZipMemoryLabel.Text := UiText(FLanguage, 'settings.7zip.missing_memory',
    'Memory usage is shown only.');
  SevenZipMissingHint.Text := UiText(FLanguage, 'settings.7zip.missing_hint',
    'These options will appear with the feature.');
  MiscGroup.Text := UiText(FLanguage, 'settings.group.misc', 'Confirmation');
  ConfirmRecycleCheck.Text := UiText(FLanguage, 'settings.misc.confirm_recycle',
    'Ask before moving items to Recycle Bin');
  ConfirmPermanentCheck.Text := UiText(FLanguage, 'settings.misc.confirm_permanent',
    'Ask before permanent deletion (Shift+Delete)');
  ConfirmOverwriteCheck.Text := UiText(FLanguage, 'settings.misc.confirm_overwrite',
    'Ask before overwriting existing files');
  ConfirmReadOnlyCheck.Text := UiText(FLanguage, 'settings.misc.confirm_readonly',
    'Ask before overwriting or deleting read-only files');
  ConfirmHiddenSystemCheck.Text := UiText(FLanguage, 'settings.misc.confirm_hidden',
    'Ask before overwriting or deleting hidden or system files');
  ConfirmDragCheck.Text := UiText(FLanguage, 'settings.misc.confirm_drag',
    'Ask before drag and drop operations');
  ConfirmHint.Text := UiText(FLanguage, 'settings.misc.hint',
    'Confirmation changes apply immediately.');
  KeysGroup.Text := UiText(FLanguage, 'settings.group.keys', 'Keys and mouse');
  KeysButton.Text := UiText(FLanguage, 'settings.keys.button', 'Key bindings...');
  KeysHint.Text := UiText(FLanguage, 'settings.keys.hint',
    'Open the shortcut editor. Changes apply and save immediately.');
  TCMissingGroup.Text := UiText(FLanguage, 'settings.group.tc_missing',
    'Other Total Commander options');
  TCVerticalCheck.Text := UiText(FLanguage, 'settings.tc_missing.vertical',
    'Vertical panel');
  TCDriveListCheck.Text := UiText(FLanguage, 'settings.tc_missing.drivelist',
    'Drive dropdown list');
  TCTabsCheck.Text := UiText(FLanguage, 'settings.tc_missing.tabs', 'Folder tabs');
  TCFocusCommandCheck.Text := UiText(FLanguage, 'settings.tc_missing.focus_command',
    'Run command line only in focus');
  TCFlatInterfaceCheck.Text := UiText(FLanguage, 'settings.tc_missing.flat',
    'Flat interface');
  TCMissingHint.Text := UiText(FLanguage, 'settings.tc_missing.hint',
    'Will appear with the feature.');
  FileDisplayGroup.Text := UiText(FLanguage, 'settings.group.file_display', 'File display');
  HiddenCheck.Text := UiText(FLanguage, 'viewsettings.hidden', 'Show hidden files');
  SystemCheck.Text := UiText(FLanguage, 'viewsettings.system', 'Show system files');
  DetailedCheck.Text := UiText(FLanguage, 'settings.filepanels.detailed',
    'Detailed list with columns');
  DirectoriesFirstCheck.Text := UiText(FLanguage, 'settings.filepanels.directories_first',
    'Sort directories first');
  ColumnsGroup.Text := UiText(FLanguage, 'settings.group.columns', 'Columns');
  TypeColumnCheck.Text := UiText(FLanguage, 'settings.filepanels.type', 'Type column');
  SizeColumnCheck.Text := UiText(FLanguage, 'settings.filepanels.size', 'Size column');
  DateColumnCheck.Text := UiText(FLanguage, 'settings.filepanels.date', 'Date column');
  IconsGroup.Text := UiText(FLanguage, 'settings.group.icons', 'Icons');
  FileIconsCheck.Text := UiText(FLanguage, 'settings.filepanels.file_icons', 'Show file icons');
  FolderIconsCheck.Text := UiText(FLanguage, 'settings.filepanels.folder_icons',
    'Show folder icons');
  IgnoreGroup.Text := UiText(FLanguage, 'settings.group.ignore_list', 'Ignore list');
  IgnoreEnabledCheck.Text := UiText(FLanguage, 'viewsettings.ignore_enabled',
    'Enable ignore list');
  IgnoreMasksLabel.Text := UiText(FLanguage, 'viewsettings.ignore_masks',
    'Ignore masks (separated by semicolon):');
  IgnoreAddPathButton.Text := UiText(FLanguage, 'settings.ignore.add_path',
    'Add selected path');
  IgnoreAddNameButton.Text := UiText(FLanguage, 'settings.ignore.add_name',
    'Add selected name');
  IgnoreHint.Text := UiText(FLanguage, 'settings.ignore.hint',
    'Masks and paths separated by semicolons. Changes apply to all panels immediately.');
  ColorsGroup.Text := UiText(FLanguage, 'settings.group.colors', 'Element colors');
  DarkThemeCheck.Text := UiText(FLanguage, 'settings.colors.dark_theme',
    'Dark palette');
  ColorMarkLabel.Text := UiText(FLanguage, 'settings.colors.mark', 'Marked row background');
  ColorCursorLabel.Text := UiText(FLanguage, 'settings.colors.cursor', 'Cursor row background');
  ColorCursorInactiveLabel.Text := UiText(FLanguage,
    'settings.colors.cursor_inactive', 'Inactive cursor row background');
  ColorCursorBorderLabel.Text := UiText(FLanguage, 'settings.colors.cursor_border',
    'Cursor border color');
  ColorCursorInactiveBorderLabel.Text := UiText(FLanguage,
    'settings.colors.cursor_inactive_border', 'Inactive cursor border color');
  ColorCursorBorderWidthLabel.Text := UiText(FLanguage,
    'settings.colors.cursor_border_width', 'Cursor border width (px)');
  InverseCursorCheck.Text := UiText(FLanguage,
    'settings.colors.inverse_cursor', 'Inverse cursor (solid fill)');
  InverseSelectionCheck.Text := UiText(FLanguage,
    'settings.colors.inverse_selection', 'Inverse selection (solid fill)');
  SystemCursorCheck.Text := UiText(FLanguage,
    'settings.colors.system_cursor', 'Use system cursor colors');
  ColorSelectedLabel.Text := UiText(FLanguage, 'settings.colors.selected',
    'Marked row text color');
  SelectedBoldCheck.Text := UiText(FLanguage, 'settings.colors.bold',
    'Bold text for marked rows');
  ColorHeaderLabel.Text := UiText(FLanguage, 'settings.colors.header',
    'Active panel header color');
  ColorBackgroundLabel.Text := UiText(FLanguage, 'settings.colors.background',
    'Row background');
  ColorAlternateBackgroundLabel.Text := UiText(FLanguage,
    'settings.colors.alternate_background', 'Alternate row background');
  ColorTextLabel.Text := UiText(FLanguage, 'settings.colors.text',
    'Row text color');
  ColorCursorTextLabel.Text := UiText(FLanguage, 'settings.colors.cursor_text',
    'Cursor row text color');
  ColorHeaderTextLabel.Text := UiText(FLanguage, 'settings.colors.header_text',
    'Active header text color');
  RowColorsGroup.Text := UiText(FLanguage, 'settings.colors.row_rules_group',
    'File type backgrounds');
  RowColorMaskEdit.TextPrompt := UiText(FLanguage,
    'settings.colors.row_rules_mask', 'Mask (e.g. *.txt)');
  RowColorAddButton.Text := UiText(FLanguage, 'settings.colors.row_rules_add',
    'Add');
  RowColorRemoveButton.Text := UiText(FLanguage,
    'settings.colors.row_rules_remove', 'Remove');
  RowColorsHint.Text := UiText(FLanguage, 'settings.colors.row_rules_hint',
    'First matching rule sets the row background. Use a mask like *.txt.');
  BookmarkColorsGroup.Text := UiText(FLanguage,
    'settings.colors.bookmark_group', 'Bookmark glow');
  BookmarkPanelColorLabel.Text := UiText(FLanguage,
    'settings.colors.bookmark_panel', 'Bookmark panel glow');
  BookmarkButtonColorLabel.Text := UiText(FLanguage,
    'settings.colors.bookmark_button', 'Bookmark button glow');
  BookmarkEditorColorLabel.Text := UiText(FLanguage,
    'settings.colors.bookmark_editor', 'Bookmark editor button');
  BookmarkColorsHint.Text := UiText(FLanguage,
    'settings.colors.bookmark_hint', 'Glow colors of bookmark panels and buttons.');
  ScopeIndex := RowColorScopeCombo.ItemIndex;
  RowColorScopeCombo.Items.BeginUpdate;
  try
    RowColorScopeCombo.Items.Clear;
    RowColorScopeCombo.Items.Add(RowColorScopeName(FLanguage, rcAll));
    RowColorScopeCombo.Items.Add(RowColorScopeName(FLanguage, rcFiles));
    RowColorScopeCombo.Items.Add(RowColorScopeName(FLanguage, rcFolders));
  finally
    RowColorScopeCombo.Items.EndUpdate;
  end;
  if (ScopeIndex < 0) or (ScopeIndex >= RowColorScopeCombo.Items.Count) then
    ScopeIndex := 1;
  RowColorScopeCombo.ItemIndex := ScopeIndex;
  ColorHint.Text := UiText(FLanguage, 'settings.colors.hint',
    'Click a color swatch to choose color and transparency. Changes apply immediately.');
  LanguageGroup.Text := UiText(FLanguage, 'settings.group.language', 'Interface language');
  LanguageHint.Text := UiText(FLanguage, 'settings.language.hint',
    'The selected language is applied immediately.');
  PlaceholderLabel.Text := UiText(FLanguage, 'settings.placeholder',
    'This section is not implemented yet.');
  if Assigned(FPresenter) then
  begin
    FPresenter.ApplyLanguage(FLanguage);
    RefreshFontTargets;
    RefreshFontRules;
  end;
end;

procedure TSettingsForm.Attach(const ABindings: TSettingsBindings);
begin
  FreeAndNil(FPresenter);
  FreeAndNil(FFileViewState);
  FreeAndNil(FGeneralSettingsState);
  FreeAndNil(FKeyBindingModel);
  FreeAndNil(FAppearanceState);
  FFileViewState := TFileViewSettingsState.Create(ABindings.FileView);
  FGeneralSettingsState := TGeneralSettingsState.Create(ABindings.General);
  FAppearanceState := TFilePanelAppearanceState.CreateWithThemes(
    ABindings.AppearanceLight, ABindings.AppearanceDark,
    ABindings.Appearance.DarkTheme);
  FArchiveState := TArchiveSettingsState.Create(ABindings.Archive);
  FKeyBindingModel := TKeyBindingsModel.Create(ABindings.KeyBindings,
    ABindings.KeyBindingOverrides);
  FOnKeyBindingsChanged := ABindings.OnKeyBindingsChanged;
  FOnFileViewChanged := ABindings.OnFileViewChanged;
  FIgnoreSelection := Copy(ABindings.SelectedPaths);
  ViewerEdit.OnChange := ExternalProgramsChange;
  EditorEdit.OnChange := ExternalProgramsChange;
  ViewerInternalCheck.OnChange := ExternalProgramsChange;
  SevenZipPathEdit.OnChange := SevenZipChange;
  FtpWinScpEdit.OnChange := FtpChange;
  FtpProtocolCombo.OnChange := FtpChange;
  SetLength(FPages, 17);
  FPages[0] := TViewWindowSettingsPage.Create(Self, ABindings.Bars,
    ABindings.OnBarsChanged, Self, ABindings.Skins, ABindings.ActiveSkin,
    ABindings.OnSkinChanged);
  FPages[1] := TFilePanelsSettingsPage.Create(Self, FFileViewState,
    ABindings.OnFileViewChanged);
  FPages[2] := TIgnoreListSettingsPage.Create(Self, FFileViewState,
    ABindings.OnFileViewChanged);
  FPages[3] := TFontsSettingsPage.CreateThemed(Self, FAppearanceState,
    ABindings.OnAppearanceChanged, ABindings.UiFontsLight,
    ABindings.UiFontsDark,
    ABindings.OnUiFontsChanged);
  FPages[4] := TColorsSettingsPage.Create(Self, FAppearanceState,
    ABindings.OnAppearanceChanged, FFileViewState, ABindings.OnFileViewChanged,
    ABindings.BookmarkMenus, ABindings.OnBookmarkMenusChanged);
  FPages[5] := TLanguageSettingsPage.Create(Self, ABindings.LanguageOptions,
    ABindings.LanguageCode, ABindings.OnLanguageChanged);
  FPages[6] := TMiscSettingsPage.Create(Self, ABindings.Confirmations,
    ABindings.OnConfirmationsChanged);
  FPages[7] := TFormatsSettingsPage.Create(Self, ABindings.FileFormats,
    ABindings.OnFileFormatsChanged);
  FPages[8] := TIconsSettingsPage.Create(Self, FFileViewState,
    ABindings.OnFileViewChanged);
  FPages[9] := TGeneralSettingsPage.CreateShared(Self, FGeneralSettingsState,
    ABindings.OnGeneralChanged);
  FPages[10] := TExternalProgramsSettingsPage.Create(Self, ABindings.ExternalPrograms,
    ABindings.OnExternalProgramsChanged);
  FPages[11] := TQuickSearchSettingsPage.Create(Self, FGeneralSettingsState,
    ABindings.OnGeneralChanged);
  FPages[12] := TDirectoryHistorySettingsPage.Create(Self, ABindings.DirectoryHistory,
    ABindings.OnDirectoryHistoryChanged);
  FPages[13] := TDirectoryWatchSettingsPage.Create(Self, ABindings.DirectoryWatch,
    ABindings.OnDirectoryWatchChanged);
  FPages[14] := TArchiveSettingsPage.Create(Self, FArchiveState, askZip,
    ABindings.OnArchiveChanged);
  FPages[15] := TArchiveSettingsPage.Create(Self, FArchiveState, askSevenZip,
    ABindings.OnArchiveChanged);
  FPages[16] := TFtpSettingsPage.Create(Self, ABindings.Ftp,
    ABindings.OnFtpChanged);
  FPresenter := TSettingsPresenter.Create(Self, FLanguage, FPages);
  FPresenter.Initialize;
  ApplyDialogFont(Self);
  ApplyTheme;
end;

procedure TSettingsForm.SearchChange(Sender: TObject);
begin
  if Assigned(FPresenter) then
    FPresenter.Search(SearchEdit.Text);
end;

procedure TSettingsForm.BarsChange(Sender: TObject);
begin
  NotifyPageChanged;
end;

procedure TSettingsForm.FilePanelsChange(Sender: TObject);
begin
  NotifyPageChanged;
end;

procedure TSettingsForm.IgnoreChange(Sender: TObject);
begin
  NotifyPageChanged;
end;

procedure TSettingsForm.IgnoreAddPathClick(Sender: TObject);
var
  Text, Path: string;
begin
  Text := IgnoreMasksEdit.Text;
  for Path in FIgnoreSelection do
    Text := AppendIgnoreMaskText(Text, IgnoreMaskForPath(Path, True));
  IgnoreMasksEdit.Text := Text;
  NotifyPageChanged;
end;

procedure TSettingsForm.IgnoreAddNameClick(Sender: TObject);
var
  Text, Path: string;
begin
  Text := IgnoreMasksEdit.Text;
  for Path in FIgnoreSelection do
    Text := AppendIgnoreMaskText(Text, IgnoreMaskForPath(Path, False));
  IgnoreMasksEdit.Text := Text;
  NotifyPageChanged;
end;

procedure TSettingsForm.FontsChange(Sender: TObject);
begin
  if FUpdatingPage then
    Exit;
  NotifyPageChanged;
end;

procedure TSettingsForm.FontsDpiCheckChange(Sender: TObject);
begin
  if FUpdatingPage then
    Exit;
  FontsDpiBox.Enabled := FontsDpiCheck.IsChecked;
  NotifyPageChanged;
end;

procedure TSettingsForm.RefreshFontTargets;
var
  Index: Integer;
  WasUpdating: Boolean;
begin
  WasUpdating := FUpdatingPage;
  FUpdatingPage := True;
  try
    if (FSelectedFontTarget < 0) or (FSelectedFontTarget >= FontTargetCount) then
      FSelectedFontTarget := 0;
    FontTargetsList.Items.BeginUpdate;
    try
      FontTargetsList.Items.Clear;
      for Index := 0 to FontTargetCount - 1 do
        FontTargetsList.Items.Add(FontTargetName(FLanguage, Index) + ': ' +
          FontSpecText(GetTargetFont(FUiFontsShown, Index)));
    finally
      FontTargetsList.Items.EndUpdate;
    end;
    FontTargetsList.ItemIndex := FSelectedFontTarget;
    UpdateSelectedFontPreview;
  finally
    FUpdatingPage := WasUpdating;
  end;
end;

procedure TSettingsForm.RefreshFontRules;
var
  Index, Selected: Integer;
  WasUpdating: Boolean;
begin
  WasUpdating := FUpdatingPage;
  FUpdatingPage := True;
  try
    Selected := FontRulesList.ItemIndex;
    FontRulesList.Items.BeginUpdate;
    try
      FontRulesList.Items.Clear;
      for Index := 0 to High(FUiFontsShown.FileTypeRules) do
        FontRulesList.Items.Add('*.' +
          NormalizeFontExtension(FUiFontsShown.FileTypeRules[Index].Extension) +
          ': ' + FontSpecText(FUiFontsShown.FileTypeRules[Index].Font));
    finally
      FontRulesList.Items.EndUpdate;
    end;
    if Length(FUiFontsShown.FileTypeRules) = 0 then
    begin
      FontRulesList.ItemIndex := -1;
      FontRuleExtensionEdit.Text := '';
      FontRuleColorBox.Color := TAlphaColor($FF000000);
      FontRuleColorBox.Enabled := False;
    end
    else
    begin
      if (Selected < 0) or (Selected >= Length(FUiFontsShown.FileTypeRules)) then
        Selected := 0;
      FontRulesList.ItemIndex := Selected;
      FontRuleExtensionEdit.Text := '.' +
        NormalizeFontExtension(FUiFontsShown.FileTypeRules[Selected].Extension);
      if FUiFontsShown.FileTypeRules[Selected].Font.Color <> 0 then
        FontRuleColorBox.Color :=
          TAlphaColor(FUiFontsShown.FileTypeRules[Selected].Font.Color)
      else
        FontRuleColorBox.Color := TAlphaColor($FF000000);
      FontRuleColorBox.Enabled := True;
    end;
  finally
    FUpdatingPage := WasUpdating;
  end;
end;

procedure TSettingsForm.UpdateSelectedFontPreview;
var
  WasUpdating: Boolean;
begin
  WasUpdating := FUpdatingPage;
  FUpdatingPage := True;
  try
    FSelectedFontTarget := FontTargetsList.ItemIndex;
    if (FSelectedFontTarget < 0) or (FSelectedFontTarget >= FontTargetCount) then
      FSelectedFontTarget := 0;
    UpdateFontPreview(GetTargetFont(FUiFontsShown, FSelectedFontTarget),
      FontTargetPreview);
    if GetTargetFont(FUiFontsShown, FSelectedFontTarget).Color <> 0 then
      FontTargetColorBox.Color := TAlphaColor(
        GetTargetFont(FUiFontsShown, FSelectedFontTarget).Color)
    else
      FontTargetColorBox.Color := TAlphaColor($FF000000);
  finally
    FUpdatingPage := WasUpdating;
  end;
end;

procedure TSettingsForm.FontTargetsListChange(Sender: TObject);
begin
  if FUpdatingPage then
    Exit;
  UpdateSelectedFontPreview;
end;

procedure TSettingsForm.FontTargetChangeClick(Sender: TObject);
var
  Current, Selected: TFontSpec;
begin
  if (FontTargetsList.ItemIndex < 0) or
    (FontTargetsList.ItemIndex >= FontTargetCount) then
    Exit;
  FSelectedFontTarget := FontTargetsList.ItemIndex;
  Current := GetTargetFont(FUiFontsShown, FSelectedFontTarget);
  if not PickUiFont(Current, Selected) then
    Exit;
  SetTargetFont(FUiFontsShown, FSelectedFontTarget, Selected);
  RefreshFontTargets;
  NotifyPageChanged;
end;

procedure TSettingsForm.FontTargetColorChange(Sender: TObject);
var
  Spec: TFontSpec;
begin
  if FUpdatingPage then
    Exit;
  if (FSelectedFontTarget < 0) or (FSelectedFontTarget >= FontTargetCount) then
    Exit;
  Spec := GetTargetFont(FUiFontsShown, FSelectedFontTarget);
  Spec.Color := Cardinal(FontTargetColorBox.Color);
  SetTargetFont(FUiFontsShown, FSelectedFontTarget, Spec);
  RefreshFontTargets;
  NotifyPageChanged;
end;

procedure TSettingsForm.FontRulesListChange(Sender: TObject);
var
  Index: Integer;
  WasUpdating: Boolean;
begin
  if FUpdatingPage then
    Exit;
  WasUpdating := FUpdatingPage;
  FUpdatingPage := True;
  try
    Index := FontRulesList.ItemIndex;
    if (Index >= 0) and (Index < Length(FUiFontsShown.FileTypeRules)) then
    begin
      FontRuleExtensionEdit.Text := '.' +
        NormalizeFontExtension(FUiFontsShown.FileTypeRules[Index].Extension);
      if FUiFontsShown.FileTypeRules[Index].Font.Color <> 0 then
        FontRuleColorBox.Color :=
          TAlphaColor(FUiFontsShown.FileTypeRules[Index].Font.Color)
      else
        FontRuleColorBox.Color := TAlphaColor($FF000000);
      FontRuleColorBox.Enabled := True;
    end
    else
    begin
      FontRuleExtensionEdit.Text := '';
      FontRuleColorBox.Enabled := False;
    end;
  finally
    FUpdatingPage := WasUpdating;
  end;
end;

procedure TSettingsForm.FontRuleAddClick(Sender: TObject);
var
  Extension: string;
  Rules: TArray<TFileTypeFontRule>;
  Rule: TFileTypeFontRule;
  Index: Integer;
begin
  Extension := NormalizeFontExtension(FontRuleExtensionEdit.Text);
  if Extension = '' then
    Exit;
  for Index := 0 to High(FUiFontsShown.FileTypeRules) do
    if SameText(NormalizeFontExtension(FUiFontsShown.FileTypeRules[Index].Extension),
      Extension) then
    begin
      FontRulesList.ItemIndex := Index;
      NotifyPageChanged;
      Exit;
    end;
  Rule.Extension := Extension;
  Rule.Font := FUiFontsShown.Files;
  Rules := Copy(FUiFontsShown.FileTypeRules);
  SetLength(Rules, Length(Rules) + 1);
  Rules[High(Rules)] := Rule;
  FUiFontsShown.FileTypeRules := Rules;
  RefreshFontRules;
  FontRulesList.ItemIndex := High(FUiFontsShown.FileTypeRules);
  FontRuleExtensionEdit.Text := '.' + Extension;
  FontRulesListChange(FontRulesList);
  NotifyPageChanged;
end;

procedure TSettingsForm.FontRuleChangeClick(Sender: TObject);
var
  Index: Integer;
  Current, Selected: TFontSpec;
  Rules: TArray<TFileTypeFontRule>;
begin
  Index := FontRulesList.ItemIndex;
  if (Index < 0) or (Index >= Length(FUiFontsShown.FileTypeRules)) then
    Exit;
  Current := FUiFontsShown.FileTypeRules[Index].Font;
  if not PickUiFont(Current, Selected) then
    Exit;
  Rules := Copy(FUiFontsShown.FileTypeRules);
  Rules[Index].Font := Selected;
  FUiFontsShown.FileTypeRules := Rules;
  RefreshFontRules;
  FontRulesList.ItemIndex := Index;
  FontRuleExtensionEdit.Text := '.' +
    NormalizeFontExtension(FUiFontsShown.FileTypeRules[Index].Extension);
  FontRulesListChange(FontRulesList);
  NotifyPageChanged;
end;

procedure TSettingsForm.FontRuleRemoveClick(Sender: TObject);
var
  Index, NewIndex: Integer;
  Rules: TArray<TFileTypeFontRule>;
begin
  Index := FontRulesList.ItemIndex;
  if (Index < 0) or (Index >= Length(FUiFontsShown.FileTypeRules)) then
    Exit;
  Rules := Copy(FUiFontsShown.FileTypeRules);
  Delete(Rules, Index, 1);
  FUiFontsShown.FileTypeRules := Rules;
  NewIndex := Index;
  if NewIndex >= Length(FUiFontsShown.FileTypeRules) then
    NewIndex := Length(FUiFontsShown.FileTypeRules) - 1;
  RefreshFontRules;
  if NewIndex >= 0 then
    FontRulesList.ItemIndex := NewIndex;
  FontRulesListChange(FontRulesList);
  NotifyPageChanged;
end;

procedure TSettingsForm.FontRuleColorChange(Sender: TObject);
var
  Index: Integer;
  Rules: TArray<TFileTypeFontRule>;
begin
  if FUpdatingPage then
    Exit;
  Index := FontRulesList.ItemIndex;
  if (Index < 0) or (Index >= Length(FUiFontsShown.FileTypeRules)) then
    Exit;
  Rules := Copy(FUiFontsShown.FileTypeRules);
  Rules[Index].Font.Color := Cardinal(FontRuleColorBox.Color);
  FUiFontsShown.FileTypeRules := Rules;
  RefreshFontRules;
  FontRulesList.ItemIndex := Index;
  FontRulesListChange(FontRulesList);
  NotifyPageChanged;
end;

procedure TSettingsForm.FormatsChange(Sender: TObject);
var
  Updated: TFileViewSettings;
begin
  if FUpdatingPage then
    Exit;
  if (Sender = FormatsExtensionCheck) and Assigned(FFileViewState) then
  begin
    Updated := FFileViewState.Settings;
    if FormatsExtensionCheck.IsChecked then
      Exclude(Updated.Hidden, dcExtension)
    else
      Include(Updated.Hidden, dcExtension);
    if Updated.Hidden = FFileViewState.Settings.Hidden then
      Exit;
    FFileViewState.Settings := Updated;
    if Assigned(FOnFileViewChanged) then
      FOnFileViewChanged(Updated);
    Exit;
  end;
  NotifyPageChanged;
end;

procedure TSettingsForm.IconsChange(Sender: TObject);
begin
  if FUpdatingPage then
    Exit;
  NotifyPageChanged;
end;

procedure TSettingsForm.GeneralChange(Sender: TObject);
begin
  if FUpdatingPage then
    Exit;
  NotifyPageChanged;
end;

procedure TSettingsForm.FtpChange(Sender: TObject);
begin
  if FUpdatingPage then
    Exit;
  NotifyPageChanged;
end;

procedure TSettingsForm.FtpBrowseClick(Sender: TObject);
begin
  ProgramDialog.Filter := 'Programs|*.exe|All files|*.*';
  if FtpWinScpEdit.Text <> '' then
    ProgramDialog.FileName := FtpWinScpEdit.Text;
  if ProgramDialog.Execute then
  begin
    FtpWinScpEdit.Text := ProgramDialog.FileName;
    NotifyPageChanged;
  end;
end;

procedure TSettingsForm.ExternalProgramsChange(Sender: TObject);
begin
  if FUpdatingPage then
    Exit;
  NotifyPageChanged;
end;

procedure TSettingsForm.DirectoryHistoryChange(Sender: TObject);
begin
  if FUpdatingPage then
    Exit;
  NotifyPageChanged;
end;

procedure TSettingsForm.DirectoryWatchChange(Sender: TObject);
begin
  if FUpdatingPage then
    Exit;
  NotifyPageChanged;
end;

procedure TSettingsForm.ZipChange(Sender: TObject);
begin
  if FUpdatingPage then
    Exit;
  NotifyPageChanged;
end;

procedure TSettingsForm.SevenZipChange(Sender: TObject);
begin
  if FUpdatingPage then
    Exit;
  NotifyPageChanged;
end;

procedure TSettingsForm.SevenZipBrowseClick(Sender: TObject);
begin
  ProgramDialog.Filter := 'Programs|*.exe|All files|*.*';
  ProgramDialog.FileName := SevenZipPathEdit.Text;
  if ProgramDialog.Execute then
  begin
    SevenZipPathEdit.Text := ProgramDialog.FileName;
    NotifyPageChanged;
  end;
end;

procedure TSettingsForm.ViewerBrowseClick(Sender: TObject);
begin
  ProgramDialog.Filter := 'Programs|*.exe|All files|*.*';
  ProgramDialog.FileName := ViewerEdit.Text;
  if ProgramDialog.Execute then
  begin
    ViewerEdit.Text := ProgramDialog.FileName;
    NotifyPageChanged;
  end;
end;

procedure TSettingsForm.EditorBrowseClick(Sender: TObject);
begin
  ProgramDialog.Filter := 'Programs|*.exe|All files|*.*';
  ProgramDialog.FileName := EditorEdit.Text;
  if ProgramDialog.Execute then
  begin
    EditorEdit.Text := ProgramDialog.FileName;
    NotifyPageChanged;
  end;
end;

procedure TSettingsForm.ColorsChange(Sender: TObject);
begin
  if FUpdatingPage then
    Exit;
  NotifyPageChanged;
end;

procedure TSettingsForm.DarkThemeChange(Sender: TObject);
begin
  if FUpdatingPage then
    Exit;
  if Assigned(FAppearanceState) then
    ShowColors(FAppearanceState.AppearanceFor(DarkThemeCheck.IsChecked))
  else if DarkThemeCheck.IsChecked then
    ShowColors(DarkFilePanelAppearance)
  else
    ShowColors(DefaultFilePanelAppearance);
  NotifyPageChanged;
  ApplyTheme;
end;

procedure TSettingsForm.LanguageChange(Sender: TObject);
begin
  NotifyPageChanged;
end;

procedure TSettingsForm.SkinChange(Sender: TObject);
begin
  NotifyPageChanged;
end;

procedure TSettingsForm.MiscChange(Sender: TObject);
begin
  NotifyPageChanged;
end;

procedure TSettingsForm.KeysButtonClick(Sender: TObject);
var
  Dialog: TKeyBindingsForm;
begin
  if not Assigned(FKeyBindingModel) then
    Exit;
  Dialog := TKeyBindingsForm.Create(Self);
  try
    Dialog.Attach(FKeyBindingModel, FLanguage, NotifyKeyBindingsChanged);
    Dialog.ShowModal;
  finally
    Dialog.Free;
  end;
end;

procedure TSettingsForm.NotifyKeyBindingsChanged;
begin
  if Assigned(FOnKeyBindingsChanged) and Assigned(FKeyBindingModel) then
    FOnKeyBindingsChanged(FKeyBindingModel.GetOverrides);
end;

procedure TSettingsForm.NotifyPageChanged;
begin
  if FUpdatingPage or not Assigned(FPresenter) then
    Exit;
  FPresenter.ChangeActivePage;
end;

procedure TSettingsForm.SectionItemClick(Sender: TObject);
begin
  SelectSectionIndex(TSettingsNavItem(Sender).Tag);
end;

procedure TSettingsForm.SelectSectionIndex(AIndex: Integer);
begin
  if Assigned(FPresenter) and (AIndex >= 0) and (AIndex < Length(FVisibleIds)) then
    FPresenter.SelectSection(FVisibleIds[AIndex]);
end;

function TSettingsForm.SectionCount: Integer;
begin
  Result := Length(FNavItems);
end;

procedure TSettingsForm.ClearNavItems;
var
  Index: Integer;
begin
  for Index := High(FNavNodes) downto 0 do
    FreeAndNil(FNavNodes[Index]);
  SetLength(FNavNodes, 0);
  SetLength(FNavGroups, 0);
  SetLength(FNavItems, 0);
  SetLength(FVisibleIds, 0);
  SetLength(FVisibleGroupTitles, 0);
end;

function TSettingsForm.SameSections(const AItems: TSettingsSectionItems): Boolean;
var
  Index: Integer;
begin
  Result := Length(AItems) = Length(FNavItems);
  if not Result then
    Exit;
  for Index := 0 to High(AItems) do
    if (AItems[Index].Id <> FVisibleIds[Index]) or
       ((AItems[Index].GroupTitle <> '') <>
        (FVisibleGroupTitles[Index] <> '')) then
      Exit(False);
end;

procedure TSettingsForm.UpdateNavItems(const AItems: TSettingsSectionItems);
var
  Index, GroupIndex: Integer;
  Item: TSettingsSectionItem;
  LastGroup: string;
begin
  GroupIndex := -1;
  LastGroup := #0;
  for Index := 0 to High(AItems) do
  begin
    Item := AItems[Index];
    FVisibleIds[Index] := Item.Id;
    FVisibleGroupTitles[Index] := Item.GroupTitle;
    if (Item.GroupTitle <> '') and (Item.GroupTitle <> LastGroup) then
    begin
      Inc(GroupIndex);
      if (GroupIndex < Length(FNavGroups)) and
        (FNavGroups[GroupIndex].CaptionLabel.Text <> Item.GroupTitle) then
        FNavGroups[GroupIndex].ShowGroup(Item.GroupTitle);
      LastGroup := Item.GroupTitle;
    end;
    if FNavItems[Index].Title <> Item.Title then
      FNavItems[Index].ShowItem(Item.Title, False);
  end;
end;

function TSettingsForm.PageLinks: TArray<TControl>;
begin
  Result := [ViewBarsPage, FilePanelsPage, IconsPage, FontsPage, IgnoreListPage,
    ColorsPage, LanguagePage, MiscPage, FormatsPage, GeneralPage, ViewerEditorPage,
    QuickSearchPage, DirectoryHistoryPage, AutoRefreshPage, FtpPage, ZipPage,
    SevenZipPage, PluginsPage];
end;

function TSettingsForm.PageIds: TArray<string>;
begin
  Result := [SettingsViewWindowSectionId, SettingsFilePanelsSectionId,
    SettingsIconsSectionId, SettingsFontsSectionId, SettingsIgnoreListSectionId,
    SettingsColorsSectionId, SettingsLanguageSectionId, SettingsMiscSectionId,
    SettingsFormatsSectionId, SettingsGeneralSectionId, SettingsViewerEditorSectionId,
    SettingsQuickSearchSectionId, SettingsDirectoryHistorySectionId,
    SettingsAutoRefreshSectionId, SettingsFtpSectionId, SettingsZipSectionId,
    SettingsSevenZipSectionId, SettingsPluginsSectionId];
end;

procedure TSettingsForm.ShowSections(const AItems: TSettingsSectionItems;
  const AActiveId: string);
var
  Index: Integer;
  Item: TSettingsSectionItem;
  NavItem: TSettingsNavItem;
  GroupFrame: TSettingsNavGroup;
  LastGroup: string;
begin
  FActiveSectionId := AActiveId;
  if not SameSections(AItems) then
  begin
    SectionsScroll.ViewportPosition := PointF(0, 0);
    ClearNavItems;
    SetLength(FVisibleIds, Length(AItems));
    SetLength(FVisibleGroupTitles, Length(AItems));
    LastGroup := #0;
    for Index := 0 to High(AItems) do
    begin
      Item := AItems[Index];
      FVisibleIds[Index] := Item.Id;
      FVisibleGroupTitles[Index] := Item.GroupTitle;
      if (Item.GroupTitle <> '') and (Item.GroupTitle <> LastGroup) then
      begin
        GroupFrame := TSettingsNavGroup.Create(nil);
        GroupFrame.Parent := SectionsScroll;
        GroupFrame.Align := TAlignLayout.Top;
        GroupFrame.ShowGroup(Item.GroupTitle);
        SetLength(FNavNodes, Length(FNavNodes) + 1);
        FNavNodes[High(FNavNodes)] := GroupFrame;
        SetLength(FNavGroups, Length(FNavGroups) + 1);
        FNavGroups[High(FNavGroups)] := GroupFrame;
        LastGroup := Item.GroupTitle;
      end;
      NavItem := TSettingsNavItem.Create(nil);
      NavItem.Parent := SectionsScroll;
      NavItem.Align := TAlignLayout.Top;
      NavItem.Tag := Index;
      NavItem.ShowItem(Item.Title, Item.Id = AActiveId);
      NavItem.OnClick := SectionItemClick;
      SetLength(FNavNodes, Length(FNavNodes) + 1);
      FNavNodes[High(FNavNodes)] := NavItem;
      SetLength(FNavItems, Length(FNavItems) + 1);
      FNavItems[High(FNavItems)] := NavItem;
    end;
    SectionsScroll.ViewportPosition := PointF(0, 0);
  end
  else
    UpdateNavItems(AItems);
  for Index := 0 to High(FNavItems) do
    FNavItems[Index].SetActive(FVisibleIds[Index] = AActiveId);
end;

procedure TSettingsForm.ShowSection(const ATitle, ADescription, APlaceholder: string;
  AAvailable: Boolean);
var
  Links: TArray<TControl>;
  Ids: TArray<string>;
  Page: TControl;
  Index: Integer;
  Found: Boolean;
begin
  HeaderLabel.Text := ATitle;
  DescriptionLabel.Text := ADescription;
  PlaceholderLabel.Text := APlaceholder;
  Links := PageLinks;
  Ids := PageIds;
  for Index := 0 to High(Links) do
    Links[Index].Visible := False;
  Found := False;
  if AAvailable then
    for Index := 0 to High(Links) do
      if Ids[Index] = FActiveSectionId then
      begin
        Page := Links[Index];
        Page.Visible := True;
        Found := True;
        Break;
      end;
  PlaceholderLabel.Visible := not Found;
  if FActiveSectionId = SettingsPluginsSectionId then
    RefreshPluginList;
  ApplyTheme;
end;

procedure TSettingsForm.SetResetEnabled(AEnabled: Boolean);
begin
  ResetButton.Enabled := AEnabled;
end;

procedure TSettingsForm.RefreshPluginList;
var
  Host: TPluginHost;
  Lines: TStringList;
  WCX: TWCXPlugin;
  WDX: TWDXPlugin;
  WFX: TWFXPlugin;
  WLX: TWLXPlugin;
begin
  if not Assigned(PluginsMemo) then
    Exit;
  Lines := TStringList.Create;
  try
    Host := GlobalPluginHost;
    if not Assigned(Host) then
      Lines.Add('Plugin host is not initialized')
    else
    begin
      for WCX in Host.WCXPlugins do
        Lines.Add('WCX  ' + WCX.Name + '  ' + WCX.FileName);
      for WDX in Host.WDXPlugins do
        Lines.Add('WDX  ' + WDX.Name + '  ' + WDX.FileName);
      for WFX in Host.WFXPlugins do
        Lines.Add('WFX  ' + WFX.Name + '  ' + WFX.FileName);
      for WLX in Host.WLXPlugins do
        Lines.Add('WLX  ' + WLX.Name + '  ' + WLX.FileName);
    end;
    PluginsMemo.Text := Lines.Text;
  finally
    Lines.Free;
  end;
end;

procedure TSettingsForm.ShowBars(const ABars: TWorkspaceBars);
begin
  FUpdatingPage := True;
  try
    ButtonsCheck.IsChecked := WorkspaceBarVisible(ABars, wbButtons);
    DrivesCheck.IsChecked := WorkspaceBarVisible(ABars, wbDrives);
    BookmarksCheck.IsChecked := WorkspaceBarVisible(ABars, wbBookmarks);
    QuickFoldersCheck.IsChecked := WorkspaceBarVisible(ABars, wbQuickFolders);
    PathCheck.IsChecked := WorkspaceBarVisible(ABars, wbPath);
    StatusCheck.IsChecked := WorkspaceBarVisible(ABars, wbStatus);
    CommandLineCheck.IsChecked := WorkspaceBarVisible(ABars, wbCommandLine);
    FKeysCheck.IsChecked := WorkspaceBarVisible(ABars, wbFKeys);
  finally
    FUpdatingPage := False;
  end;
end;

function TSettingsForm.SelectedBars: TWorkspaceBars;
begin
  Result := [];
  if ButtonsCheck.IsChecked then
    Include(Result, wbButtons);
  if DrivesCheck.IsChecked then
    Include(Result, wbDrives);
  if BookmarksCheck.IsChecked then
    Include(Result, wbBookmarks);
  if QuickFoldersCheck.IsChecked then
    Include(Result, wbQuickFolders);
  if PathCheck.IsChecked then
    Include(Result, wbPath);
  if StatusCheck.IsChecked then
    Include(Result, wbStatus);
  if CommandLineCheck.IsChecked then
    Include(Result, wbCommandLine);
  if FKeysCheck.IsChecked then
    Include(Result, wbFKeys);
end;

procedure TSettingsForm.ShowSkins(const AItems: TArray<string>; const AActive: string);
var
  Index, ActiveIndex: Integer;
begin
  FUpdatingPage := True;
  try
    SkinCombo.Items.Clear;
    ActiveIndex := 0;
    for Index := 0 to High(AItems) do
    begin
      SkinCombo.Items.Add(AItems[Index]);
      if SameText(AItems[Index], AActive) then
        ActiveIndex := Index;
    end;
    if Length(AItems) > 0 then
      SkinCombo.ItemIndex := ActiveIndex
    else
      SkinCombo.ItemIndex := -1;
  finally
    FUpdatingPage := False;
  end;
end;

function TSettingsForm.SelectedSkin: string;
begin
  if (SkinCombo.ItemIndex >= 0) and (SkinCombo.ItemIndex < SkinCombo.Items.Count) then
    Result := SkinCombo.Items[SkinCombo.ItemIndex]
  else
    Result := '';
end;

procedure TSettingsForm.ShowConfirmations(const ASettings: TConfirmationSettings);
begin
  FUpdatingPage := True;
  try
    ConfirmRecycleCheck.IsChecked := ASettings.ConfirmRecycleDelete;
    ConfirmPermanentCheck.IsChecked := ASettings.ConfirmPermanentDelete;
    ConfirmOverwriteCheck.IsChecked := ASettings.ConfirmOverwrite;
    ConfirmReadOnlyCheck.IsChecked := ASettings.ConfirmReadOnly;
    ConfirmHiddenSystemCheck.IsChecked := ASettings.ConfirmHiddenSystem;
    ConfirmDragCheck.IsChecked := ASettings.ConfirmDrag;
  finally
    FUpdatingPage := False;
  end;
end;

function TSettingsForm.SelectedConfirmations: TConfirmationSettings;
begin
  Result.ConfirmRecycleDelete := ConfirmRecycleCheck.IsChecked;
  Result.ConfirmPermanentDelete := ConfirmPermanentCheck.IsChecked;
  Result.ConfirmOverwrite := ConfirmOverwriteCheck.IsChecked;
  Result.ConfirmReadOnly := ConfirmReadOnlyCheck.IsChecked;
  Result.ConfirmHiddenSystem := ConfirmHiddenSystemCheck.IsChecked;
  Result.ConfirmDrag := ConfirmDragCheck.IsChecked;
end;

procedure TSettingsForm.ShowFilePanels(const ASettings: TFileViewSettings);
begin
  FFileViewShown := ASettings;
  FUpdatingPage := True;
  try
    HiddenCheck.IsChecked := ASettings.ShowHidden;
    SystemCheck.IsChecked := ASettings.ShowSystem;
    DetailedCheck.IsChecked := ASettings.Detailed;
    DirectoriesFirstCheck.IsChecked := ASettings.DirectoriesFirst;
    TypeColumnCheck.IsChecked := not (dcExtension in ASettings.Hidden);
    SizeColumnCheck.IsChecked := not (dcSize in ASettings.Hidden);
    DateColumnCheck.IsChecked := not (dcModified in ASettings.Hidden);
    FileIconsCheck.IsChecked := not ASettings.HideFileIcons;
    FolderIconsCheck.IsChecked := not ASettings.HideFolderIcons;
  finally
    FUpdatingPage := False;
  end;
end;

function TSettingsForm.SelectedFilePanels: TFileViewSettings;
begin
  Result := FFileViewShown;
  Result.ShowHidden := HiddenCheck.IsChecked;
  Result.ShowSystem := SystemCheck.IsChecked;
  Result.Detailed := DetailedCheck.IsChecked;
  Result.DirectoriesFirst := DirectoriesFirstCheck.IsChecked;
  if TypeColumnCheck.IsChecked then
    Exclude(Result.Hidden, dcExtension)
  else
    Include(Result.Hidden, dcExtension);
  if SizeColumnCheck.IsChecked then
    Exclude(Result.Hidden, dcSize)
  else
    Include(Result.Hidden, dcSize);
  if DateColumnCheck.IsChecked then
    Exclude(Result.Hidden, dcModified)
  else
    Include(Result.Hidden, dcModified);
  Result.HideFileIcons := not FileIconsCheck.IsChecked;
  Result.HideFolderIcons := not FolderIconsCheck.IsChecked;
end;

procedure TSettingsForm.ShowIgnoreList(AEnabled: Boolean; const AMasks: string);
begin
  FUpdatingPage := True;
  try
    IgnoreEnabledCheck.IsChecked := AEnabled;
    IgnoreMasksEdit.Text := AMasks;
  finally
    FUpdatingPage := False;
  end;
end;

function TSettingsForm.SelectedIgnoreEnabled: Boolean;
begin
  Result := IgnoreEnabledCheck.IsChecked;
end;

function TSettingsForm.SelectedIgnoreMasks: string;
begin
  Result := IgnoreMasksEdit.Text;
end;

procedure TSettingsForm.ShowColors(const AAppearance: TFilePanelAppearance);
begin
  FColorShown := AAppearance;
  FUpdatingPage := True;
  try
    MarkColorBox.Color := TAlphaColor(AAppearance.MarkColor);
    CursorColorBox.Color := TAlphaColor(AAppearance.CursorColor);
    CursorInactiveColorBox.Color := TAlphaColor(AAppearance.CursorInactiveColor);
    SelectedColorBox.Color := TAlphaColor(AAppearance.SelectedTextColor);
    HeaderColorBox.Color := TAlphaColor(AAppearance.HeaderActiveColor);
    CursorBorderColorBox.Color := TAlphaColor(AAppearance.CursorBorderColor);
    CursorInactiveBorderColorBox.Color :=
      TAlphaColor(AAppearance.CursorInactiveBorderColor);
    CursorBorderWidthBox.Value := AAppearance.CursorBorderWidth;
    InverseCursorCheck.IsChecked := AAppearance.InverseCursor;
    InverseSelectionCheck.IsChecked := AAppearance.InverseSelection;
    SystemCursorCheck.IsChecked := AAppearance.UseSystemCursor;
    SelectedBoldCheck.IsChecked := AAppearance.SelectedTextBold;
    BackgroundColorBox.Color := TAlphaColor(AAppearance.BackgroundColor);
    AlternateBackgroundColorBox.Color :=
      TAlphaColor(AAppearance.AlternateBackgroundColor);
    TextColorBox.Color := TAlphaColor(AAppearance.TextColor);
    CursorTextColorBox.Color := TAlphaColor(AAppearance.CursorTextColor);
    HeaderTextColorBox.Color := TAlphaColor(AAppearance.HeaderTextColor);
    if Assigned(DarkThemeCheck) then
      DarkThemeCheck.IsChecked := AAppearance.DarkTheme;
  finally
    FUpdatingPage := False;
  end;
end;

function TSettingsForm.TrySelectedColors(out AAppearance: TFilePanelAppearance): Boolean;
var
  Width: Integer;
begin
  AAppearance := FColorShown;
  AAppearance.MarkColor := Cardinal(MarkColorBox.Color);
  AAppearance.CursorColor := Cardinal(CursorColorBox.Color);
  AAppearance.CursorInactiveColor := Cardinal(CursorInactiveColorBox.Color);
  AAppearance.SelectedTextColor := Cardinal(SelectedColorBox.Color);
  AAppearance.HeaderActiveColor := Cardinal(HeaderColorBox.Color);
  AAppearance.CursorBorderColor := Cardinal(CursorBorderColorBox.Color);
  AAppearance.CursorInactiveBorderColor :=
    Cardinal(CursorInactiveBorderColorBox.Color);
  Width := Round(CursorBorderWidthBox.Value);
  if Width < 0 then
    Width := 0
  else if Width > 8 then
    Width := 8;
  AAppearance.CursorBorderWidth := Width;
  AAppearance.InverseCursor := InverseCursorCheck.IsChecked;
  AAppearance.InverseSelection := InverseSelectionCheck.IsChecked;
  AAppearance.UseSystemCursor := SystemCursorCheck.IsChecked;
  AAppearance.SelectedTextBold := SelectedBoldCheck.IsChecked;
  AAppearance.BackgroundColor := Cardinal(BackgroundColorBox.Color);
  AAppearance.AlternateBackgroundColor :=
    Cardinal(AlternateBackgroundColorBox.Color);
  AAppearance.TextColor := Cardinal(TextColorBox.Color);
  AAppearance.CursorTextColor := Cardinal(CursorTextColorBox.Color);
  AAppearance.HeaderTextColor := Cardinal(HeaderTextColorBox.Color);
  if Assigned(DarkThemeCheck) then
    AAppearance.DarkTheme := DarkThemeCheck.IsChecked;
  Result := True;
end;

procedure TSettingsForm.RefreshRowColorsList;
var
  Index, Selected: Integer;
  WasUpdating: Boolean;
begin
  WasUpdating := FUpdatingPage;
  FUpdatingPage := True;
  try
    Selected := RowColorsList.ItemIndex;
    RowColorsList.Items.BeginUpdate;
    try
      RowColorsList.Items.Clear;
      for Index := 0 to High(FRowColors) do
        RowColorsList.Items.Add(FRowColors[Index].NameMask + ' — ' +
          RowColorScopeName(FLanguage, FRowColors[Index].Scope));
    finally
      RowColorsList.Items.EndUpdate;
    end;
    if Length(FRowColors) = 0 then
      RowColorsList.ItemIndex := -1
    else
    begin
      if (Selected < 0) or (Selected >= Length(FRowColors)) then
        Selected := 0;
      RowColorsList.ItemIndex := Selected;
    end;
    Index := RowColorsList.ItemIndex;
    if (Index >= 0) and (Index < Length(FRowColors)) then
    begin
      RowColorMaskEdit.Text := FRowColors[Index].NameMask;
      RowColorScopeCombo.ItemIndex := Ord(FRowColors[Index].Scope);
      RowColorColorBox.Color := TAlphaColor(FRowColors[Index].Background);
    end
    else
    begin
      RowColorMaskEdit.Text := '';
      RowColorScopeCombo.ItemIndex := 1;
      RowColorColorBox.Color := TAlphaColor($FFFFFFFF);
    end;
  finally
    FUpdatingPage := WasUpdating;
  end;
end;

procedure TSettingsForm.ShowRowColors(const ARules: TArray<TRowColorRule>);
begin
  FRowColors := Copy(ARules);
  RefreshRowColorsList;
end;

function TSettingsForm.SelectedRowColors(
  const ACurrent: TArray<TRowColorRule>): TArray<TRowColorRule>;
begin
  Result := Copy(FRowColors);
end;

procedure TSettingsForm.ShowBookmarkMenus(const ASettings: TBookmarkMenuSettings);
var
  WasUpdating: Boolean;
begin
  WasUpdating := FUpdatingPage;
  FUpdatingPage := True;
  try
    BookmarkPanelColorBox.Color := TAlphaColor(ASettings.PanelGlowColor);
    BookmarkButtonColorBox.Color := TAlphaColor(ASettings.ButtonGlowColor);
    BookmarkEditorColorBox.Color := TAlphaColor(ASettings.EditorButtonColor);
  finally
    FUpdatingPage := WasUpdating;
  end;
end;

function TSettingsForm.SelectedBookmarkMenus(
  const ACurrent: TBookmarkMenuSettings): TBookmarkMenuSettings;
begin
  Result := ACurrent;
  Result.PanelGlowColor := Cardinal(BookmarkPanelColorBox.Color);
  Result.ButtonGlowColor := Cardinal(BookmarkButtonColorBox.Color);
  Result.EditorButtonColor := Cardinal(BookmarkEditorColorBox.Color);
end;

procedure TSettingsForm.RowColorsListChange(Sender: TObject);
var
  Index: Integer;
begin
  if FUpdatingPage then
    Exit;
  Index := RowColorsList.ItemIndex;
  if (Index < 0) or (Index >= Length(FRowColors)) then
    Exit;
  FUpdatingPage := True;
  try
    RowColorMaskEdit.Text := FRowColors[Index].NameMask;
    RowColorScopeCombo.ItemIndex := Ord(FRowColors[Index].Scope);
    RowColorColorBox.Color := TAlphaColor(FRowColors[Index].Background);
  finally
    FUpdatingPage := False;
  end;
end;

procedure TSettingsForm.RowColorColorChange(Sender: TObject);
var
  Index: Integer;
  Rules: TArray<TRowColorRule>;
begin
  if FUpdatingPage then
    Exit;
  Index := RowColorsList.ItemIndex;
  if (Index < 0) or (Index >= Length(FRowColors)) then
    Exit;
  Rules := Copy(FRowColors);
  Rules[Index].Background := Cardinal(RowColorColorBox.Color);
  FRowColors := Rules;
  RefreshRowColorsList;
  RowColorsList.ItemIndex := Index;
  NotifyPageChanged;
end;

procedure TSettingsForm.RowColorAddClick(Sender: TObject);
var
  Rule: TRowColorRule;
  Rules: TArray<TRowColorRule>;
  Index: Integer;
begin
  Rule.Scope := TRowColorScope(RowColorScopeCombo.ItemIndex);
  if RowColorScopeCombo.ItemIndex < 0 then
    Rule.Scope := rcFiles;
  Rule.NameMask := NormalizeRowColorMask(RowColorMaskEdit.Text);
  Rule.Path := '';
  Rule.Background := Cardinal(RowColorColorBox.Color);
  for Index := 0 to High(FRowColors) do
    if (FRowColors[Index].Scope = Rule.Scope) and
      SameText(FRowColors[Index].NameMask, Rule.NameMask) then
    begin
      Rules := Copy(FRowColors);
      Rules[Index].Background := Rule.Background;
      FRowColors := Rules;
      RowColorsList.ItemIndex := Index;
      RefreshRowColorsList;
      NotifyPageChanged;
      Exit;
    end;
  Rules := Copy(FRowColors);
  SetLength(Rules, Length(Rules) + 1);
  Rules[High(Rules)] := Rule;
  FRowColors := Rules;
  RefreshRowColorsList;
  RowColorsList.ItemIndex := High(FRowColors);
  RowColorMaskEdit.Text := Rule.NameMask;
  RowColorScopeCombo.ItemIndex := Ord(Rule.Scope);
  RowColorColorBox.Color := TAlphaColor(Rule.Background);
  NotifyPageChanged;
end;

procedure TSettingsForm.RowColorRemoveClick(Sender: TObject);
var
  Index, NewIndex: Integer;
  Rules: TArray<TRowColorRule>;
begin
  Index := RowColorsList.ItemIndex;
  if (Index < 0) or (Index >= Length(FRowColors)) then
    Exit;
  Rules := Copy(FRowColors);
  Delete(Rules, Index, 1);
  FRowColors := Rules;
  NewIndex := Index;
  if NewIndex >= Length(FRowColors) then
    NewIndex := Length(FRowColors) - 1;
  RefreshRowColorsList;
  if NewIndex >= 0 then
    RowColorsList.ItemIndex := NewIndex;
  NotifyPageChanged;
end;

procedure TSettingsForm.ShowFontSettings(const AAppearance: TFilePanelAppearance);
begin
  FUpdatingPage := True;
  try
    FontsRowHeightBox.Value := AAppearance.RowHeight;
    FontsColumnsTopBox.Value := AAppearance.ColumnsPaddingTop;
    FontsColumnsBottomBox.Value := AAppearance.ColumnsPaddingBottom;
  finally
    FUpdatingPage := False;
  end;
end;

procedure TSettingsForm.UpdateFontPreview(const ASpec: TFontSpec;
  APreview: TLabel);
begin
  APreview.StyledSettings := [];
  APreview.TextSettings.Font.Family := ASpec.Name;
  APreview.TextSettings.Font.Size := ASpec.Size;
  if ASpec.Bold then
    APreview.TextSettings.Font.Style := [TFontStyle.fsBold]
  else
    APreview.TextSettings.Font.Style := [];
  if ASpec.Italic then
    APreview.TextSettings.Font.Style :=
      APreview.TextSettings.Font.Style + [TFontStyle.fsItalic]
  else
    APreview.TextSettings.Font.Style :=
      APreview.TextSettings.Font.Style - [TFontStyle.fsItalic];
  if ASpec.Color <> 0 then
    APreview.TextSettings.FontColor := ASpec.Color
  else if Assigned(FAppearanceState) and
    FAppearanceState.Appearance.DarkTheme then
    APreview.TextSettings.FontColor :=
      FAppearanceState.Appearance.TextColor
  else
    APreview.TextSettings.FontColor := TAlphaColor($FF000000);
  APreview.Text := 'ABCDEFGHIJKLMNOPQRSTUVWXYZ abcdefghijklmnopqrstuvwxyz' +
    sLineBreak + #$0434#$0449#$0439#$044C#$0438#$043A#$0430#$0441;
end;

procedure TSettingsForm.ShowUiFonts(const ASettings: TUiFontSettings);
begin
  FUpdatingPage := True;
  try
    FUiFontsShown := ASettings;
    FontsDpiCheck.IsChecked := ASettings.UseDpi;
    FontsDpiBox.Value := ASettings.Dpi;
    FontsDpiBox.Enabled := ASettings.UseDpi;
    FontsFitDialogsCheck.IsChecked := ASettings.FitDialogs;
    RefreshFontTargets;
    RefreshFontRules;
  finally
    FUpdatingPage := False;
  end;
end;

function TSettingsForm.SelectedUiFonts(
  const ACurrent: TUiFontSettings): TUiFontSettings;
begin
  Result := FUiFontsShown;
  Result.UseDpi := FontsDpiCheck.IsChecked;
  Result.Dpi := Round(FontsDpiBox.Value);
  Result.FitDialogs := FontsFitDialogsCheck.IsChecked;
end;

function TSettingsForm.TrySelectedFontSettings(const ACurrent: TFilePanelAppearance;
  out AUpdated: TFilePanelAppearance): Boolean;
var
  Value: Integer;
begin
  AUpdated := ACurrent;
  Value := Round(FontsRowHeightBox.Value);
  if Value < 14 then
    Value := 14
  else if Value > 80 then
    Value := 80;
  AUpdated.RowHeight := Value;
  Value := Round(FontsColumnsTopBox.Value);
  if Value < 0 then
    Value := 0
  else if Value > 32 then
    Value := 32;
  AUpdated.ColumnsPaddingTop := Value;
  Value := Round(FontsColumnsBottomBox.Value);
  if Value < 0 then
    Value := 0
  else if Value > 32 then
    Value := 32;
  AUpdated.ColumnsPaddingBottom := Value;
  Result := True;
end;

procedure TSettingsForm.ShowFormats(const ASettings: TFileFormatSettings);
begin
  FUpdatingPage := True;
  try
    FormatsDateCombo.ItemIndex := Ord(ASettings.DateOrder);
    FormatsTimeCombo.ItemIndex := Ord(ASettings.TimeFormat);
    FormatsThousandsCombo.ItemIndex := Ord(ASettings.ThousandSeparator);
    FormatsDecimalCombo.ItemIndex := Ord(ASettings.DecimalSeparator);
    FormatsPanelSizeCombo.ItemIndex := Ord(ASettings.PanelSize);
    FormatsStatusSizeCombo.ItemIndex := Ord(ASettings.StatusSize);
    FormatsAlignCheck.IsChecked := ASettings.AlignValues;
    FormatsSeparatorsCheck.IsChecked := ASettings.ColumnSeparators;
    if Assigned(FFileViewState) then
      FormatsExtensionCheck.IsChecked :=
        not (dcExtension in FFileViewState.Settings.Hidden);
  finally
    FUpdatingPage := False;
  end;
end;

function TSettingsForm.SelectedFormats: TFileFormatSettings;
begin
  Result := DefaultFileFormatSettings;
  if (FormatsDateCombo.ItemIndex >= 0) and
    (FormatsDateCombo.ItemIndex <= Ord(High(TFileDateFormat))) then
    Result.DateOrder := TFileDateFormat(FormatsDateCombo.ItemIndex);
  if (FormatsTimeCombo.ItemIndex >= 0) and
    (FormatsTimeCombo.ItemIndex <= Ord(High(TFileTimeFormat))) then
    Result.TimeFormat := TFileTimeFormat(FormatsTimeCombo.ItemIndex);
  if (FormatsThousandsCombo.ItemIndex >= 0) and
    (FormatsThousandsCombo.ItemIndex <= Ord(High(TFileSeparator))) then
    Result.ThousandSeparator := TFileSeparator(FormatsThousandsCombo.ItemIndex);
  if (FormatsDecimalCombo.ItemIndex >= 0) and
    (FormatsDecimalCombo.ItemIndex <= Ord(High(TFileDecimalSeparator))) then
    Result.DecimalSeparator := TFileDecimalSeparator(FormatsDecimalCombo.ItemIndex);
  if (FormatsPanelSizeCombo.ItemIndex >= 0) and
    (FormatsPanelSizeCombo.ItemIndex <= Ord(High(TFileSizeMode))) then
    Result.PanelSize := TFileSizeMode(FormatsPanelSizeCombo.ItemIndex);
  if (FormatsStatusSizeCombo.ItemIndex >= 0) and
    (FormatsStatusSizeCombo.ItemIndex <= Ord(High(TFileSizeMode))) then
    Result.StatusSize := TFileSizeMode(FormatsStatusSizeCombo.ItemIndex);
  Result.AlignValues := FormatsAlignCheck.IsChecked;
  Result.ColumnSeparators := FormatsSeparatorsCheck.IsChecked;
end;

procedure TSettingsForm.ShowIcons(const ASettings: TFileViewSettings);
begin
  FUpdatingPage := True;
  try
    IconsModeCombo.ItemIndex := Ord(ASettings.IconMode);
    IconsFileCheck.IsChecked := not ASettings.HideFileIcons;
    IconsFolderCheck.IsChecked := not ASettings.HideFolderIcons;
    IconsDriveCheck.IsChecked := not ASettings.HideDriveIcons;
    IconsNetworkCheck.IsChecked := not ASettings.HideNetworkIcons;
    IconsOverlayCheck.IsChecked := ASettings.ShowIconOverlays;
    IconsSizeBox.Value := ASettings.IconSize;
    IconsSpecialFolderCheck.IsChecked := ASettings.SpecialFolderIcons;
  finally
    FUpdatingPage := False;
  end;
end;

function TSettingsForm.SelectedIcons(const ACurrent: TFileViewSettings): TFileViewSettings;
begin
  Result := ACurrent;
  Result.HideFileIcons := not IconsFileCheck.IsChecked;
  Result.HideFolderIcons := not IconsFolderCheck.IsChecked;
  Result.HideDriveIcons := not IconsDriveCheck.IsChecked;
  Result.HideNetworkIcons := not IconsNetworkCheck.IsChecked;
  Result.ShowIconOverlays := IconsOverlayCheck.IsChecked;
  Result.IconSize := Round(IconsSizeBox.Value);
  Result.SpecialFolderIcons := IconsSpecialFolderCheck.IsChecked;
  if (IconsModeCombo.ItemIndex >= 0) and
    (IconsModeCombo.ItemIndex <= Ord(High(TFileIconMode))) then
    Result.IconMode := TFileIconMode(IconsModeCombo.ItemIndex);
end;

procedure TSettingsForm.ShowGeneralSettings(const ASettings: TGeneralSettings);
begin
  FUpdatingPage := True;
  try
    GeneralSaveSessionCheck.IsChecked := ASettings.SaveSessionOnExit;
    GeneralAltSearchCheck.IsChecked := ASettings.AltSearchEnabled;
    GeneralHistoryBox.Value := ASettings.HistoryLimit;
    GeneralSingleClickCheck.IsChecked := ASettings.SingleClickOpen;
    GeneralDriveRootCheck.IsChecked := ASettings.DriveRootOnChange;
    GeneralMultiInstanceCheck.IsChecked := ASettings.SingleInstance;
    GeneralAutoCompleteCheck.IsChecked := ASettings.AutoCompletePath;
    GeneralNtfsCheck.IsChecked := ASettings.NtfsTimeCorrection;
    GeneralTrayCheck.IsChecked := ASettings.MinimizeToTray;
    QuickSearchAltFilesCheck.IsChecked := ASettings.AltSearchFiles;
    QuickSearchAltFoldersCheck.IsChecked := ASettings.AltSearchFolders;
  finally
    FUpdatingPage := False;
  end;
end;

procedure TSettingsForm.ShowExternalPrograms(const ASettings: TExternalProgramSettings);
begin
  FUpdatingPage := True;
  try
    ViewerEdit.Text := ASettings.Viewer;
    EditorEdit.Text := ASettings.Editor;
    ViewerInternalCheck.IsChecked := ASettings.InternalViewer;
  finally
    FUpdatingPage := False;
  end;
end;

function TSettingsForm.SelectedExternalPrograms: TExternalProgramSettings;
begin
  Result.Viewer := ViewerEdit.Text;
  Result.Editor := EditorEdit.Text;
  Result.InternalViewer := ViewerInternalCheck.IsChecked;
end;

procedure TSettingsForm.ShowFtpSettings(const ASettings: TFtpSettings);
begin
  FUpdatingPage := True;
  try
    FtpWinScpEdit.Text := ASettings.WinScpPath;
    if SameText(ASettings.DefaultProtocol, 'FTP') then
      FtpProtocolCombo.ItemIndex := 1
    else if SameText(ASettings.DefaultProtocol, 'FTPS') then
      FtpProtocolCombo.ItemIndex := 2
    else
      FtpProtocolCombo.ItemIndex := 0;
  finally
    FUpdatingPage := False;
  end;
end;

function TSettingsForm.SelectedFtpSettings: TFtpSettings;
begin
  Result.WinScpPath := FtpWinScpEdit.Text.Trim;
  case FtpProtocolCombo.ItemIndex of
    1: Result.DefaultProtocol := 'FTP';
    2: Result.DefaultProtocol := 'FTPS';
  else
    Result.DefaultProtocol := 'SFTP';
  end;
end;

procedure TSettingsForm.ShowDirectoryHistory(const ASettings: TDirectoryHistorySettings);
begin
  FUpdatingPage := True;
  try
    DirectoryHistoryBox.Value := ASettings.RecentLimit;
    DirectoryHistoryWidthBox.Value := ASettings.PopupWidth;
    DirectoryHistoryIconsCheck.IsChecked := ASettings.ShowIcons;
  finally
    FUpdatingPage := False;
  end;
end;

function TSettingsForm.SelectedDirectoryHistory: TDirectoryHistorySettings;
begin
  Result := DefaultDirectoryHistorySettings;
  Result.RecentLimit := Round(DirectoryHistoryBox.Value);
  Result.PopupWidth := Round(DirectoryHistoryWidthBox.Value);
  Result.ShowIcons := DirectoryHistoryIconsCheck.IsChecked;
end;

procedure TSettingsForm.ShowDirectoryWatch(const ASettings: TDirectoryWatchSettings);
begin
  FUpdatingPage := True;
  try
    AutoRefreshEnabledCheck.IsChecked := ASettings.Enabled;
    AutoRefreshDelayBox.Value := ASettings.DelayMs;
    AutoRefreshNetworkCheck.IsChecked := ASettings.WatchNetwork;
    AutoRefreshNotificationCheck.IsChecked := ASettings.ShowNotification;
  finally
    FUpdatingPage := False;
  end;
end;

function TSettingsForm.SelectedDirectoryWatch: TDirectoryWatchSettings;
begin
  Result := DefaultDirectoryWatchSettings;
  Result.Enabled := AutoRefreshEnabledCheck.IsChecked;
  Result.DelayMs := Round(AutoRefreshDelayBox.Value);
  Result.WatchNetwork := AutoRefreshNetworkCheck.IsChecked;
  Result.ShowNotification := AutoRefreshNotificationCheck.IsChecked;
end;

procedure TSettingsForm.ShowArchiveSettings(const ASettings: TArchiveSettings;
  AKind: TArchiveSettingsKind);
begin
  FUpdatingPage := True;
  try
    if AKind = askZip then
    begin
      ZipLevelBox.Value := ASettings.ZipCompression;
      ZipUnicodeCheck.IsChecked := ASettings.ZipUnicode;
    end
    else
    begin
      SevenZipPathEdit.Text := ASettings.SevenZipPath;
      SevenZipLevelBox.Value := ASettings.SevenZipCompression;
      SevenZipThreadsBox.Value := ASettings.SevenZipThreads;
      SevenZipSolidCheck.IsChecked := ASettings.SevenZipSolid;
      SevenZipEncryptNamesCheck.IsChecked := ASettings.SevenZipEncryptNames;
    end;
  finally
    FUpdatingPage := False;
  end;
end;

function TSettingsForm.SelectedArchiveSettings(const ACurrent: TArchiveSettings;
  AKind: TArchiveSettingsKind): TArchiveSettings;
begin
  Result := ACurrent;
  if AKind = askZip then
  begin
    Result.ZipCompression := Round(ZipLevelBox.Value);
    Result.ZipUnicode := ZipUnicodeCheck.IsChecked;
  end
  else
  begin
    Result.SevenZipPath := SevenZipPathEdit.Text;
    Result.SevenZipCompression := Round(SevenZipLevelBox.Value);
    Result.SevenZipThreads := Round(SevenZipThreadsBox.Value);
    Result.SevenZipSolid := SevenZipSolidCheck.IsChecked;
    Result.SevenZipEncryptNames := SevenZipEncryptNamesCheck.IsChecked;
  end;
end;

function TSettingsForm.SelectedGeneralSettings: TGeneralSettings;
var
  Limit: Integer;
begin
  Result := DefaultGeneralSettings;
  Result.SaveSessionOnExit := GeneralSaveSessionCheck.IsChecked;
  Result.AltSearchEnabled := GeneralAltSearchCheck.IsChecked;
  Limit := Round(GeneralHistoryBox.Value);
  if Limit < 0 then
    Limit := 0
  else if Limit > 1000 then
    Limit := 1000;
  Result.HistoryLimit := Limit;
  Result.SingleClickOpen := GeneralSingleClickCheck.IsChecked;
  Result.DriveRootOnChange := GeneralDriveRootCheck.IsChecked;
  Result.SingleInstance := GeneralMultiInstanceCheck.IsChecked;
  Result.AutoCompletePath := GeneralAutoCompleteCheck.IsChecked;
  Result.NtfsTimeCorrection := GeneralNtfsCheck.IsChecked;
  Result.MinimizeToTray := GeneralTrayCheck.IsChecked;
  Result.AltSearchFiles := QuickSearchAltFilesCheck.IsChecked;
  Result.AltSearchFolders := QuickSearchAltFoldersCheck.IsChecked;
end;

procedure TSettingsForm.ShowLanguage(const AOptions: TLanguageOptions;
  const ACode: string);
var
  Option: TLanguageOption;
  Index, ActiveIndex: Integer;
begin
  FUpdatingPage := True;
  try
    LanguageCombo.Items.Clear;
    SetLength(FLanguageCodes, Length(AOptions));
    ActiveIndex := 0;
    for Index := 0 to High(AOptions) do
    begin
      Option := AOptions[Index];
      FLanguageCodes[Index] := Option.Code;
      LanguageCombo.Items.Add(Option.Name);
      if SameText(Option.Code, ACode) then
        ActiveIndex := Index;
    end;
    if Length(AOptions) > 0 then
      LanguageCombo.ItemIndex := ActiveIndex
    else
      LanguageCombo.ItemIndex := -1;
  finally
    FUpdatingPage := False;
  end;
end;

function TSettingsForm.SelectedLanguageCode: string;
begin
  if (LanguageCombo.ItemIndex >= 0) and
     (LanguageCombo.ItemIndex < Length(FLanguageCodes)) then
    Result := FLanguageCodes[LanguageCombo.ItemIndex]
  else
    Result := '';
end;

procedure TSettingsForm.ResetClick(Sender: TObject);
begin
  if (FActiveSectionId = SettingsMiscSectionId) and Assigned(FKeyBindingModel) then
    if FKeyBindingModel.ResetAll then
      NotifyKeyBindingsChanged;
  if Assigned(FPresenter) then
    FPresenter.ResetActivePage;
end;

procedure TSettingsForm.ResetAllClick(Sender: TObject);
begin
  if Assigned(FKeyBindingModel) then
    if FKeyBindingModel.ResetAll then
      NotifyKeyBindingsChanged;
  if Assigned(FPresenter) then
    FPresenter.ResetAllPages;
end;

procedure TSettingsForm.CloseClick(Sender: TObject);
begin
  Close;
end;

procedure TSettingsForm.HelpClick(Sender: TObject);
begin
  TDialogService.ShowMessage(HeaderLabel.Text + #13#10#13#10 + DescriptionLabel.Text);
end;

end.
