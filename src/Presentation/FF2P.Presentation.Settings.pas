unit FF2P.Presentation.Settings;

interface

uses
  System.SysUtils,
  FF2P.Presentation.Language,
  FF2P.Presentation.Workspace;

const
  SettingsViewWindowSectionId = 'view-window';

type
  TSettingsSectionDef = record
    Id: string;
    TitleKey, TitleDefault: string;
    DescriptionKey, DescriptionDefault: string;
  end;

  TSettingsSectionItem = record
    Id, Title, Description: string;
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

  ISettingsPage = interface
    function SectionId: string;
    procedure Load;
    procedure Reset;
    procedure Changed;
  end;

  TViewWindowSettingsPage = class(TInterfacedObject, ISettingsPage)
  private
    FView: IBarsSettingsView;
    FBars: TWorkspaceBars;
    FOnChanged: TProc<TWorkspaceBars>;
    procedure Store(const ABars: TWorkspaceBars);
  public
    constructor Create(const AView: IBarsSettingsView; const AInitial: TWorkspaceBars;
      const AOnChanged: TProc<TWorkspaceBars>);
    function SectionId: string;
    procedure Load;
    procedure Reset;
    procedure Changed;
    property Bars: TWorkspaceBars read FBars;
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
end;

function SettingsSectionDefs: TArray<TSettingsSectionDef>;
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
    MakeSection('plugins', 'settings.section.plugins.title', 'Plugins',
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
  const AInitial: TWorkspaceBars; const AOnChanged: TProc<TWorkspaceBars>);
begin
  inherited Create;
  FView := AView;
  FBars := AInitial;
  FOnChanged := AOnChanged;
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
end;

procedure TViewWindowSettingsPage.Reset;
var
  Defaults: TWorkspaceBars;
begin
  Defaults := DefaultWorkspaceBars;
  FView.ShowBars(Defaults);
  Store(Defaults);
end;

procedure TViewWindowSettingsPage.Changed;
begin
  Store(FView.SelectedBars);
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

end.
