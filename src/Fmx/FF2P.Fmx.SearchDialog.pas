unit FF2P.Fmx.SearchDialog;

interface

uses
  System.Classes,
  System.UITypes,
  FMX.Controls,
  FMX.Controls.Presentation,
  FMX.Edit,
  FMX.ComboEdit,
  FMX.Forms,
  FMX.Grid,
  FMX.Layouts,
  FMX.ListBox,
  FMX.StdCtrls,
  FMX.TabControl,
  FMX.Types,
  FF2P.Core.FilePorts,
  FF2P.Core.FileSearch,
  FF2P.Core.Operations,
  FF2P.Presentation.FilePanel,
  FF2P.Presentation.Language,
  FF2P.Presentation.Search,
  FF2P.Presentation.Skin,
  FF2P.Fmx.AppFonts,
  FF2P.Fmx.TemplatePicker,
  FF2P.Windows.PluginHost;

type
  TWDXSelection = record
    Plugin: TWDXPlugin;
    Field: TWDXField;
  end;

  TSearchForm = class(TForm, ISearchView)
    SearchTabs: TTabControl;
    GeneralTab: TTabItem;
    DialogLayout: TLayout;
    CriteriaLayout: TLayout;
    ActionButtons: TFlowLayout;
    AdvancedLayout: TLayout;
    AdvancedFields: TFlowLayout;
    AdvancedAttributes: TFlowLayout;
    DepthRow: TLayout;
    FromRow: TLayout;
    UntilRow: TLayout;
    MinBytesRow: TLayout;
    MaxBytesRow: TLayout;
    PatternRow: TLayout;
    PathRow: TLayout;
    ContentRow: TLayout;
    SearchOptionsRow: TFlowLayout;
    AdvancedTab: TTabItem;
    TemplatesTab: TTabItem;
    TemplateSlot: TLayout;
    DepthLabel: TLabel;
    FromLabel: TLabel;
    UntilLabel: TLabel;
    MinBytesLabel: TLabel;
    MaxBytesLabel: TLabel;
    DepthEdit: TEdit;
    FromEdit: TEdit;
    UntilEdit: TEdit;
    MinBytesEdit: TEdit;
    MaxBytesEdit: TEdit;
    ReadOnlyBox: TCheckBox;
    HiddenBox: TCheckBox;
    SystemBox: TCheckBox;
    ArchiveBox: TCheckBox;
    CompressedBox: TCheckBox;
    EncryptedBox: TCheckBox;
    PathLabel: TLabel;
    PatternLabel: TLabel;
    ContentLabel: TLabel;
    ContentBox: TCheckBox;
    PathEdit: TComboEdit;
    PatternEdit: TComboEdit;
    ContentEdit: TComboEdit;
    CurrentPathEdit: TEdit;
    GeneralOptionsRow, ContentOptionsRow, EncodingRow: TFlowLayout;
    NameRegexBox, OnlySelectedBox, ArchivesBox, EverythingBox, PluginsBox: TCheckBox;
    WholeWordsBox, ContentRegexBox, HexBox, ExcludeContentBox, OfficeXmlBox: TCheckBox;
    AnsiEncodingBox, AsciiEncodingBox, Utf16EncodingBox, Utf8EncodingBox: TCheckBox;
    SizeOperatorRow: TLayout;
    SizeOperatorLabel: TLabel;
    SizeOperatorCombo, SizeUnitCombo, DateUnitCombo: TComboBox;
    SizeValueEdit, DateAgeEdit: TEdit;
    DateModeRow: TFlowLayout;
    DateBetweenBox, DateNewerBox, DateOlderBox: TCheckBox;
    DirectoryAttrBox: TCheckBox;
    DuplicateRow: TFlowLayout;
    DuplicateSearchBox, DuplicateNameBox, DuplicateSizeBox, DuplicateContentBox: TCheckBox;
    PluginsTab: TTabItem;
    PluginsLayout: TLayout;
    PluginsHintLabel: TLabel;
    PluginsFieldLabel: TLabel;
    PluginsFieldCombo: TComboBox;
    PluginsValueLabel: TLabel;
    PluginsValueEdit: TEdit;

    RecursiveBox: TCheckBox;
    CaseBox: TCheckBox;
    ResultsGrid: TStringGrid;
    PathColumn: TStringColumn;
    StatusText: TLabel;
    FindButton: TButton;
    StopButton: TButton;
    PreviewButton: TButton;
    EditResultButton: TButton;
    GoToFileButton: TButton;
    PublishButton: TButton;
    CloseButton: TButton;
    procedure FindClick(Sender: TObject);
    procedure StopClick(Sender: TObject);
    procedure PreviewClick(Sender: TObject);
    procedure EditResultClick(Sender: TObject);
    procedure GoToFileClick(Sender: TObject);
    procedure ResultKeyDown(Sender: TObject; var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
    procedure ContentModeChanged(Sender: TObject);
    procedure DateModeChanged(Sender: TObject);
    procedure DuplicateModeChanged(Sender: TObject);


  private
    FPresenter: TSearchPresenter;
    FNavigator: ILocationNavigator;
    FLanguage: IUiLanguage;
    FTemplatePicker: TTemplatePickerFrame;
    FHistoryWarning: string;
    FSelectedPaths: TArray<string>;
    FPluginHost: TPluginHost;
    FPluginFields: TArray<TWDXSelection>;
    FUpdatingModes: Boolean;
    FPreviewHandler: TSearchPreviewHandler;
    FPreviewAction, FEditAction: IOperation<TSkinBinding, TNoOutput>;
    procedure InvokeResultAction(const AAction: IOperation<TSkinBinding, TNoOutput>);
    procedure LoadHistory;
    procedure LoadPluginFields;
    procedure ApplyTemplate(ATemplate: TSearchTemplate);
    function CaptureTemplate: TSearchTemplate;
    function CriteriaInput: TSearchCriteriaInput;
    function ContentOptionsInput: TContentSearchOptions;
    procedure SearchStarted;
    procedure SearchVisiting(const APath: string);
    procedure SearchMatched(const AEntry: TFileEntry);
    procedure RefreshHistory;
    procedure SearchFinished(const AOutcome: TOperationOutcome; const AEntries: TArray<TFileEntry>);
  public
    destructor Destroy; override;
    procedure Attach(const ARoot: string; const ANavigator: ILocationNavigator;
      const AJobs: ISearchJobs; const ALanguage: IUiLanguage;
      const ATemplates: ISearchTemplateStore = nil; const AHistory: ISearchHistoryStore = nil;
      AEverythingAvailable: Boolean = False; APluginHost: TPluginHost = nil);
    procedure ConfigureResultActions(const APreview, AEdit: IOperation<TSkinBinding, TNoOutput>);
    procedure SetPreviewHandler(const AHandler: TSearchPreviewHandler);
    procedure GetSearchContext(out AText: string;
      out AOptions: TContentSearchOptions; out AMatchCase: Boolean);
    procedure SetSelectedPaths(const APaths: TArray<string>);
    function TrySelectedResult(out AEntry: TFileEntry): Boolean;
    function Results: TArray<TFileEntry>;
  end;

implementation

uses
  System.SysUtils,
  System.StrUtils,
  FF2P.Presentation.ExternalPrograms,
  FMX.Grid.Style;

{$R *.fmx}

type
  TWDXSearchFilter = class(TInterfacedObject, ISearchFilePredicate)
  private
    FPlugin: TWDXPlugin;
    FFieldIndex: Integer;
    FQuery: string;
    FMatchCase: Boolean;
  public
    constructor Create(const APlugin: TWDXPlugin; AFieldIndex: Integer;
      const AQuery: string; AMatchCase: Boolean);
    function Matches(const AFile: TFileLocation; AIsDirectory: Boolean): Boolean;
  end;

constructor TWDXSearchFilter.Create(const APlugin: TWDXPlugin; AFieldIndex: Integer;
  const AQuery: string; AMatchCase: Boolean);
begin
  inherited Create;
  FPlugin := APlugin;
  FFieldIndex := AFieldIndex;
  FQuery := AQuery;
  FMatchCase := AMatchCase;
end;

function TWDXSearchFilter.Matches(const AFile: TFileLocation;
  AIsDirectory: Boolean): Boolean;
var
  Value: string;
  FieldType: Integer;
begin
  if not Assigned(FPlugin) then
    Exit(True);
  if not FPlugin.GetValue(AFile.Path, FFieldIndex, 0, Value, FieldType) then
    Exit(False);
  if FQuery = '' then
    Exit(Value <> '');
  if FMatchCase then
    Result := Pos(FQuery, Value) > 0
  else
    Result := Pos(LowerCase(FQuery), LowerCase(Value)) > 0;
end;

destructor TSearchForm.Destroy;
begin

  FTemplatePicker.Free;
  FPresenter.Free;
  inherited;
end;

procedure TSearchForm.Attach(const ARoot: string; const ANavigator: ILocationNavigator;
  const AJobs: ISearchJobs; const ALanguage: IUiLanguage; const ATemplates: ISearchTemplateStore;
  const AHistory: ISearchHistoryStore; AEverythingAvailable: Boolean;
  APluginHost: TPluginHost);
begin
  FNavigator := ANavigator;
  FLanguage := ALanguage;
  FPluginHost := APluginHost;
  FPresenter := TSearchPresenter.Create(Self, AJobs, ATemplates, AHistory);
  PathEdit.Text := ARoot;
  Caption := UiText(ALanguage, 'search.title', 'Find files');
  GeneralTab.Text := UiText(ALanguage, 'search.general', 'General');
  AdvancedTab.Text := UiText(ALanguage, 'search.advanced', 'Advanced');
  DepthLabel.Text := UiText(ALanguage, 'search.depth', 'Max depth (0 = unlimited)');
  FromLabel.Text := UiText(ALanguage, 'search.date_from', 'Modified from');
  UntilLabel.Text := UiText(ALanguage, 'search.date_to', 'Modified through');
  MinBytesLabel.Text := UiText(ALanguage, 'search.min_bytes', 'Minimum bytes');
  MaxBytesLabel.Text := UiText(ALanguage, 'search.max_bytes', 'Maximum bytes');
  ReadOnlyBox.Text := UiText(ALanguage, 'search.attr_read_only', 'Read-only');
  HiddenBox.Text := UiText(ALanguage, 'search.attr_hidden', 'Hidden');
  SystemBox.Text := UiText(ALanguage, 'search.attr_system', 'System');
  ArchiveBox.Text := UiText(ALanguage, 'search.attr_archive', 'Archive');
  CompressedBox.Text := UiText(ALanguage, 'search.attr_compressed', 'Compressed');
  EncryptedBox.Text := UiText(ALanguage, 'search.attr_encrypted', 'Encrypted');
  PathLabel.Text := UiText(ALanguage, 'search.root', 'Look in');
  PatternLabel.Text := UiText(ALanguage, 'search.mask', 'Find files');
  ContentLabel.Text := UiText(ALanguage, 'search.content', 'Find text');
  ContentBox.Text := UiText(ALanguage, 'search.content_mode', 'Search inside files');
  ContentEdit.TextPrompt := UiText(ALanguage, 'search.content', 'Find text');
  CurrentPathEdit.TextPrompt := UiText(ALanguage, 'search.current_path', 'Current path');
  NameRegexBox.Text := UiText(ALanguage, 'search.name_regex', 'Regex in file name');
  OnlySelectedBox.Text := UiText(ALanguage, 'search.only_selected', 'Only selected files/folders');
  ArchivesBox.Text := UiText(ALanguage, 'search.archives', 'Also search in archives');
  EverythingBox.Text := UiText(ALanguage, 'search.everything', 'Everything');
  PluginsBox.Text := UiText(ALanguage, 'search.plugins', 'Plugins');
  EverythingBox.Enabled := AEverythingAvailable;
  PluginsBox.Enabled := False;
  if not AEverythingAvailable then
    EverythingBox.Hint := UiText(ALanguage, 'search.everything_missing',
      'Everything CLI (es.exe) is not installed');
  PluginsBox.Hint := UiText(ALanguage, 'search.not_connected', 'Not connected yet');
  EverythingBox.ShowHint := True;
  PluginsBox.ShowHint := True;
  WholeWordsBox.Text := UiText(ALanguage, 'search.whole_words', 'Whole words only');
  ContentRegexBox.Text := UiText(ALanguage, 'search.content_regex', 'Regular expressions');
  HexBox.Text := UiText(ALanguage, 'search.hex', 'HEX code');
  ExcludeContentBox.Text := UiText(ALanguage, 'search.exclude', 'Files not containing this text');
  OfficeXmlBox.Text := UiText(ALanguage, 'search.office_xml', 'Office XML (docx, xlsx, odt...) and EPUB');
  AnsiEncodingBox.Text := UiText(ALanguage, 'search.encoding_ansi', 'ANSI (Windows)');
  AsciiEncodingBox.Text := UiText(ALanguage, 'search.encoding_ascii', 'ASCII (DOS)');
  Utf16EncodingBox.Text := UiText(ALanguage, 'search.encoding_utf16', 'UTF-16');
  Utf8EncodingBox.Text := UiText(ALanguage, 'search.encoding_utf8', 'UTF-8');
  SizeOperatorLabel.Text := UiText(ALanguage, 'search.size', 'File size');
  DateBetweenBox.Text := UiText(ALanguage, 'search.date_between', 'Date between');
  DateNewerBox.Text := UiText(ALanguage, 'search.date_newer', 'Not older than');
  DateOlderBox.Text := UiText(ALanguage, 'search.date_older', 'Older than');
  DirectoryAttrBox.Text := UiText(ALanguage, 'search.attr_directory', 'Directory');
  DuplicateSearchBox.Text := UiText(ALanguage, 'search.duplicates', 'Find duplicates');
  DuplicateNameBox.Text := UiText(ALanguage, 'search.dup_name', 'by name');
  DuplicateSizeBox.Text := UiText(ALanguage, 'search.dup_size', 'by size');
  DuplicateContentBox.Text := UiText(ALanguage, 'search.dup_content', 'by content');
  PluginsTab.Text := UiText(ALanguage, 'search.plugins_tab', 'Plugins');
  PluginsHintLabel.Text := UiText(ALanguage, 'search.plugins_hint',
    'Filter files by a content plugin field.');
  PluginsFieldLabel.Text := UiText(ALanguage, 'search.plugin_field', 'Field:');
  PluginsValueLabel.Text := UiText(ALanguage, 'search.plugin_value', 'Value:');
  PluginsValueEdit.TextPrompt := UiText(ALanguage, 'search.plugin_value', 'Value');
  LoadPluginFields;
  ContentModeChanged(ContentBox);
  LoadHistory;
  RecursiveBox.Text := UiText(ALanguage, 'search.recursive', 'Search subdirectories');
  CaseBox.Text := UiText(ALanguage, 'search.match_case', 'Match case');
  PathColumn.Header := UiText(ALanguage, 'search.path', 'Full path');
  FindButton.Text := UiText(ALanguage, 'search.start', 'Search');
  StopButton.Text := UiText(ALanguage, 'search.stop', 'Stop');
  PreviewButton.Text := 'F3 ' + UiText(ALanguage, ViewFileCommandId, 'View');
  EditResultButton.Text := 'F4 ' + UiText(ALanguage, EditFileCommandId, 'Edit');
  GoToFileButton.Text := UiText(ALanguage, 'search.go_to_file', 'Go to file');
  PublishButton.Text := UiText(ALanguage, 'search.publish', 'Show in file panel');
  CloseButton.Text := UiText(ALanguage, 'common.cancel', 'Cancel');
  TemplatesTab.Text := UiText(ALanguage, 'search.templates', 'Templates');
  TemplatesTab.Enabled := Assigned(ATemplates);
  if TemplatesTab.Enabled then
  begin
    FTemplatePicker := TTemplatePickerFrame.Create(Self);
    FTemplatePicker.Parent := TemplateSlot;
    FTemplatePicker.Attach(FPresenter.TemplatePicker(CaptureTemplate, ApplyTemplate), ALanguage);
  end;
  ApplyDialogFont(Self);
  ContentModeChanged(ContentBox);
  DateModeChanged(DateBetweenBox);
  DuplicateModeChanged(DuplicateSearchBox);
  SetSelectedPaths(nil);
end;

procedure TSearchForm.LoadPluginFields;
var
  Plugin: TWDXPlugin;
  Field: TWDXField;
  Selection: TWDXSelection;
begin
  FPluginFields := nil;
  PluginsFieldCombo.Items.Clear;
  if Assigned(FPluginHost) then
    for Plugin in FPluginHost.WDXPlugins do
      for Field in Plugin.Fields do
      begin
        Selection.Plugin := Plugin;
        Selection.Field := Field;
        FPluginFields := FPluginFields + [Selection];
        PluginsFieldCombo.Items.Add(Plugin.Name + ': ' + Field.Name);
      end;
  PluginsBox.Enabled := Length(FPluginFields) > 0;
  if not PluginsBox.Enabled then
  begin
    PluginsBox.IsChecked := False;
    PluginsHintLabel.Text := UiText(FLanguage, 'search.plugins_empty',
      'No content plugins found');
  end
  else
  begin
    PluginsFieldCombo.ItemIndex := 0;
    PluginsHintLabel.Text := UiText(FLanguage, 'search.plugins_hint',
      'Filter files by a content plugin field.');
    PluginsBox.Hint := PluginsHintLabel.Text;
  end;
end;

function TSearchForm.CaptureTemplate: TSearchTemplate;
begin
  Result := Default(TSearchTemplate);
  Result.Path := PathEdit.Text;
  Result.Mask := PatternEdit.Text;
  if ContentBox.IsChecked then
    Result.Content := ContentEdit.Text;
  Result.Recursive := RecursiveBox.IsChecked;
  Result.MatchCase := CaseBox.IsChecked;
  Result.NameRegex := NameRegexBox.IsChecked;
  Result.ContentOptions := ContentOptionsInput;
  Result.Criteria := CriteriaInput;
end;

function TSearchForm.ContentOptionsInput: TContentSearchOptions;
begin
  Result := Default(TContentSearchOptions);
  Result.WholeWords := WholeWordsBox.IsChecked;
  Result.UseRegex := ContentRegexBox.IsChecked;
  Result.Hex := HexBox.IsChecked;
  Result.Exclude := ExcludeContentBox.IsChecked;
  Result.OfficeXml := OfficeXmlBox.IsChecked;
  Result.Encodings := [];
  if AnsiEncodingBox.IsChecked then
    Include(Result.Encodings, steAnsi);
  if AsciiEncodingBox.IsChecked then
    Include(Result.Encodings, steAscii);
  if Utf16EncodingBox.IsChecked then
    Include(Result.Encodings, steUtf16);
  if Utf8EncodingBox.IsChecked then
    Include(Result.Encodings, steUtf8);
end;

procedure TSearchForm.ApplyTemplate(ATemplate: TSearchTemplate);
begin
  SearchTabs.ActiveTab := GeneralTab;
  if ATemplate.Path <> '' then
    PathEdit.Text := ATemplate.Path;
  PatternEdit.Text := ATemplate.Mask;
  ContentEdit.Text := ATemplate.Content;
  ContentBox.IsChecked := ATemplate.Content <> '';
  ContentModeChanged(ContentBox);
  RecursiveBox.IsChecked := ATemplate.Recursive;
  CaseBox.IsChecked := ATemplate.MatchCase;
  NameRegexBox.IsChecked := ATemplate.NameRegex;
  WholeWordsBox.IsChecked := ATemplate.ContentOptions.WholeWords;
  ContentRegexBox.IsChecked := ATemplate.ContentOptions.UseRegex;
  HexBox.IsChecked := ATemplate.ContentOptions.Hex;
  ExcludeContentBox.IsChecked := ATemplate.ContentOptions.Exclude;
  OfficeXmlBox.IsChecked := ATemplate.ContentOptions.OfficeXml;
  AnsiEncodingBox.IsChecked := steAnsi in ATemplate.ContentOptions.Encodings;
  AsciiEncodingBox.IsChecked := steAscii in ATemplate.ContentOptions.Encodings;
  Utf16EncodingBox.IsChecked := steUtf16 in ATemplate.ContentOptions.Encodings;
  Utf8EncodingBox.IsChecked := steUtf8 in ATemplate.ContentOptions.Encodings;
  DepthEdit.Text := ATemplate.Criteria.Depth;
  MinBytesEdit.Text := ATemplate.Criteria.MinBytes;
  MaxBytesEdit.Text := ATemplate.Criteria.MaxBytes;
  FromEdit.Text := ATemplate.Criteria.FirstDay;
  UntilEdit.Text := ATemplate.Criteria.LastDay;
  ReadOnlyBox.IsChecked := fatReadOnly in ATemplate.Criteria.RequiredAttributes;
  HiddenBox.IsChecked := fatHidden in ATemplate.Criteria.RequiredAttributes;
  SystemBox.IsChecked := fatSystem in ATemplate.Criteria.RequiredAttributes;
  ArchiveBox.IsChecked := fatArchive in ATemplate.Criteria.RequiredAttributes;
  CompressedBox.IsChecked := fatCompressed in ATemplate.Criteria.RequiredAttributes;
  EncryptedBox.IsChecked := fatEncrypted in ATemplate.Criteria.RequiredAttributes;
  DirectoryAttrBox.IsChecked := ATemplate.Criteria.IncludeDirectories;
  DateBetweenBox.IsChecked := ATemplate.Criteria.DateMode = sdmBetween;
  DateNewerBox.IsChecked := ATemplate.Criteria.DateMode = sdmNewer;
  DateOlderBox.IsChecked := ATemplate.Criteria.DateMode = sdmOlder;
  DateAgeEdit.Text := ATemplate.Criteria.DateValue;
  DateUnitCombo.ItemIndex := Ord(ATemplate.Criteria.DateUnit);
  SizeOperatorCombo.ItemIndex := Ord(ATemplate.Criteria.SizeOperator);
  SizeValueEdit.Text := ATemplate.Criteria.SizeValue;
  SizeUnitCombo.ItemIndex := Ord(ATemplate.Criteria.SizeUnit);
  DuplicateSearchBox.IsChecked := ATemplate.Criteria.DuplicateByName or
    ATemplate.Criteria.DuplicateBySize or ATemplate.Criteria.DuplicateByContent;
  DuplicateNameBox.IsChecked := ATemplate.Criteria.DuplicateByName;
  DuplicateSizeBox.IsChecked := ATemplate.Criteria.DuplicateBySize;
  DuplicateContentBox.IsChecked := ATemplate.Criteria.DuplicateByContent;
  ContentModeChanged(ContentBox);
  DateModeChanged(DateBetweenBox);
  DuplicateModeChanged(DuplicateSearchBox);
end;

function TSearchForm.CriteriaInput: TSearchCriteriaInput;
var
  Attribute: TFileAttribute;
  Boxes: array[TFileAttribute] of TCheckBox;
begin
  Result.Depth := DepthEdit.Text;
  Result.FirstDay := FromEdit.Text;
  Result.LastDay := UntilEdit.Text;
  Result.MinBytes := MinBytesEdit.Text;
  Result.MaxBytes := MaxBytesEdit.Text;
  Result.SizeOperator := TSearchSizeOperator(SizeOperatorCombo.ItemIndex);
  Result.SizeValue := SizeValueEdit.Text;
  Result.SizeUnit := TSearchSizeUnit(SizeUnitCombo.ItemIndex);
  if DateBetweenBox.IsChecked then
    Result.DateMode := sdmBetween
  else if DateNewerBox.IsChecked then
    Result.DateMode := sdmNewer
  else if DateOlderBox.IsChecked then
    Result.DateMode := sdmOlder
  else
    Result.DateMode := sdmBetween;
  Result.DateValue := DateAgeEdit.Text;
  Result.DateUnit := TSearchDateUnit(DateUnitCombo.ItemIndex);
  Result.IncludeDirectories := DirectoryAttrBox.IsChecked;
  Result.DuplicateByName := DuplicateSearchBox.IsChecked and DuplicateNameBox.IsChecked;
  Result.DuplicateBySize := DuplicateSearchBox.IsChecked and DuplicateSizeBox.IsChecked;
  Result.DuplicateByContent := DuplicateSearchBox.IsChecked and DuplicateContentBox.IsChecked;
  Result.RequiredAttributes := [];
  Boxes[fatReadOnly] := ReadOnlyBox;
  Boxes[fatHidden] := HiddenBox;
  Boxes[fatSystem] := SystemBox;
  Boxes[fatArchive] := ArchiveBox;
  Boxes[fatCompressed] := CompressedBox;
  Boxes[fatEncrypted] := EncryptedBox;
  for Attribute := Low(TFileAttribute) to High(TFileAttribute) do
    if Boxes[Attribute].IsChecked then
      Include(Result.RequiredAttributes, Attribute);
end;

procedure TSearchForm.FindClick(Sender: TObject);
var
  Query: TFileSearchRequest;
  History: TSearchHistoryValues;
begin
  Query := Default(TFileSearchRequest);
  if PathEdit.Text.Trim = '' then
  begin
    StatusText.Text := UiText(FLanguage, 'search.root_required', 'Enter a search directory');
    Exit;
  end;
  try
    Query.Root := FNavigator.FromText(PathEdit.Text);
  except
    on Error: Exception do
    begin
      StatusText.Text := Error.Message;
      Exit;
    end;
  end;
  Query.NameMask := PatternEdit.Text;
  if ContentBox.IsChecked then
  begin
    if ContentEdit.Text = '' then
    begin
      SearchTabs.ActiveTab := GeneralTab;
      StatusText.Text := UiText(FLanguage, 'search.text_required', 'Enter the text to find');
      ContentEdit.SetFocus;
      Exit;
    end;
    Query.Content := ContentEdit.Text;
  end;
  Query.Recursive := RecursiveBox.IsChecked;
  Query.MatchCase := CaseBox.IsChecked;
  Query.NameRegex := NameRegexBox.IsChecked;
  Query.ContentOptions := ContentOptionsInput;
  Query.SearchArchives := ArchivesBox.IsChecked;
  Query.UseEverything := EverythingBox.IsChecked;
  if PluginsBox.IsChecked then
  begin
    if (PluginsFieldCombo.ItemIndex < 0) or
      (PluginsFieldCombo.ItemIndex >= Length(FPluginFields)) then
    begin
      SearchTabs.ActiveTab := PluginsTab;
      StatusText.Text := UiText(FLanguage, 'search.plugin_field_required',
        'Select a plugin field');
      Exit;
    end;
    Query.PluginFilter := TWDXSearchFilter.Create(
      FPluginFields[PluginsFieldCombo.ItemIndex].Plugin,
      FPluginFields[PluginsFieldCombo.ItemIndex].Field.Index,
      PluginsValueEdit.Text, CaseBox.IsChecked);
  end;
  Query.OnlySelected := (Length(FSelectedPaths) > 0) or OnlySelectedBox.IsChecked;
  if Query.OnlySelected then
    Query.SelectedPaths := Copy(FSelectedPaths);
  if not TrySearchCriteria(CriteriaInput, Query.Criteria) then
  begin
    SearchTabs.ActiveTab := AdvancedTab;
    StatusText.Text := UiText(FLanguage, 'search.invalid_criteria', 'Check depth, size range and ISO dates');
    Exit;
  end;
  Query.DuplicateByName := DuplicateSearchBox.IsChecked and DuplicateNameBox.IsChecked;
  Query.DuplicateBySize := DuplicateSearchBox.IsChecked and DuplicateSizeBox.IsChecked;
  Query.DuplicateByContent := DuplicateSearchBox.IsChecked and DuplicateContentBox.IsChecked;
  History[shMask] := Query.NameMask;
  History[shRoot] := PathEdit.Text;
  History[shText] := Query.Content;
  FHistoryWarning := '';
  try
    FPresenter.Remember(History);
    RefreshHistory;
  except
    on Error: Exception do
      FHistoryWarning := Error.Message;
  end;
  FPresenter.Run(Query);
end;

procedure TSearchForm.StopClick(Sender: TObject);
begin
  FPresenter.Cancel;
end;

procedure TSearchForm.ContentModeChanged(Sender: TObject);
var
  Enabled: Boolean;
begin
  Enabled := ContentBox.IsChecked;
  CaseBox.Enabled := Enabled;
  WholeWordsBox.Enabled := Enabled;
  ContentRegexBox.Enabled := Enabled;
  HexBox.Enabled := Enabled;
  ExcludeContentBox.Enabled := Enabled;
  OfficeXmlBox.Enabled := Enabled;
  AnsiEncodingBox.Enabled := Enabled;
  AsciiEncodingBox.Enabled := Enabled;
  Utf16EncodingBox.Enabled := Enabled;
  Utf8EncodingBox.Enabled := Enabled;
end;

procedure TSearchForm.DateModeChanged(Sender: TObject);
begin
  if FUpdatingModes then
    Exit;
  FUpdatingModes := True;
  try
    if Sender = DateBetweenBox then
    begin
      if DateBetweenBox.IsChecked then
      begin
        DateNewerBox.IsChecked := False;
        DateOlderBox.IsChecked := False;
      end;
    end
    else if Sender = DateNewerBox then
    begin
      if DateNewerBox.IsChecked then
      begin
        DateBetweenBox.IsChecked := False;
        DateOlderBox.IsChecked := False;
      end;
    end
    else if Sender = DateOlderBox then
    begin
      if DateOlderBox.IsChecked then
      begin
        DateBetweenBox.IsChecked := False;
        DateNewerBox.IsChecked := False;
      end;
    end;
    FromEdit.Enabled := DateBetweenBox.IsChecked;
    UntilEdit.Enabled := DateBetweenBox.IsChecked;
    DateAgeEdit.Enabled := DateNewerBox.IsChecked or DateOlderBox.IsChecked;
    DateUnitCombo.Enabled := DateAgeEdit.Enabled;
  finally
    FUpdatingModes := False;
  end;
end;

procedure TSearchForm.DuplicateModeChanged(Sender: TObject);
begin
  DuplicateNameBox.Enabled := DuplicateSearchBox.IsChecked;
  DuplicateSizeBox.Enabled := DuplicateSearchBox.IsChecked;
  DuplicateContentBox.Enabled := DuplicateSearchBox.IsChecked;
end;

procedure TSearchForm.SetSelectedPaths(const APaths: TArray<string>);
begin
  FSelectedPaths := Copy(APaths);
  if Assigned(OnlySelectedBox) then
  begin
    OnlySelectedBox.Enabled := Length(FSelectedPaths) > 0;
    OnlySelectedBox.IsChecked := Length(FSelectedPaths) > 0;
  end;
end;

procedure TSearchForm.LoadHistory;
begin
  try
    RefreshHistory;
  except
    on Error: Exception do
      StatusText.Text := Error.Message;
  end;
end;

procedure TSearchForm.RefreshHistory;

  procedure Fill(AEdit: TComboEdit; AField: TSearchHistoryField);
  var
    Original: string;
    Value: string;
  begin
    Original := AEdit.Text;
    AEdit.Items.BeginUpdate;
    try
      AEdit.Items.Clear;
      for Value in FPresenter.History(AField) do
        AEdit.Items.Add(Value);
    finally
      AEdit.Items.EndUpdate;
    end;
    AEdit.Text := Original;
  end;

begin
  Fill(PatternEdit, shMask);
  Fill(PathEdit, shRoot);
  Fill(ContentEdit, shText);
end;

procedure TSearchForm.SearchVisiting(const APath: string);
begin
  CurrentPathEdit.Text := APath;
  CurrentPathEdit.Hint := APath;
end;

procedure TSearchForm.SearchMatched(const AEntry: TFileEntry);
var
  Row: Integer;
begin
  Row := ResultsGrid.RowCount;
  ResultsGrid.RowCount := Row + 1;
  ResultsGrid.Cells[0, Row] := AEntry.Location.Path;
  StatusText.Text := Format(UiText(FLanguage, 'search.result_count', 'Matches: %d'), [Row + 1]);
end;

procedure TSearchForm.ConfigureResultActions(const APreview, AEdit: IOperation<TSkinBinding, TNoOutput>);
begin
  FPreviewAction := APreview;
  FEditAction := AEdit;
  PreviewButton.Enabled := (Assigned(FPreviewAction) or Assigned(FPreviewHandler)) and
    PublishButton.Enabled;
  EditResultButton.Enabled := Assigned(FEditAction) and PublishButton.Enabled;
end;

procedure TSearchForm.SetPreviewHandler(const AHandler: TSearchPreviewHandler);
begin
  FPreviewHandler := AHandler;
  PreviewButton.Enabled := (Assigned(FPreviewAction) or Assigned(FPreviewHandler)) and
    PublishButton.Enabled;
end;

procedure TSearchForm.GetSearchContext(out AText: string;
  out AOptions: TContentSearchOptions; out AMatchCase: Boolean);
begin
  if ContentBox.IsChecked then
    AText := ContentEdit.Text
  else
    AText := '';
  AOptions := ContentOptionsInput;
  AMatchCase := CaseBox.IsChecked;
end;

procedure TSearchForm.InvokeResultAction(const AAction: IOperation<TSkinBinding, TNoOutput>);
var
  Outcome: TOperationOutcome;
  Output: TNoOutput;
begin
  Outcome := AAction.Execute(Default(TSkinBinding), Default(TOperationContext), Output);
  if Outcome.MessageText <> '' then
    StatusText.Text := Outcome.MessageText;
end;

procedure TSearchForm.PreviewClick(Sender: TObject);
var
  Entry: TFileEntry;
  Outcome: TOperationOutcome;
begin
  if not PreviewButton.Enabled then
    Exit;
  if Assigned(FPreviewHandler) then
  begin
    if not TrySelectedResult(Entry) then
    begin
      StatusText.Text := UiText(FLanguage, 'external.file_required',
        'Place the cursor on a file');
      Exit;
    end;
    Outcome := FPreviewHandler(Entry,
      IfThen(ContentBox.IsChecked, ContentEdit.Text, ''),
      ContentOptionsInput, CaseBox.IsChecked);
    if Outcome.MessageText <> '' then
      StatusText.Text := Outcome.MessageText;
    Exit;
  end;
  if PreviewButton.Enabled then
    InvokeResultAction(FPreviewAction);
end;

procedure TSearchForm.EditResultClick(Sender: TObject);
begin
  if EditResultButton.Enabled then
    InvokeResultAction(FEditAction);
end;

procedure TSearchForm.GoToFileClick(Sender: TObject);
var
  Entry: TFileEntry;
begin
  if not GoToFileButton.Enabled then
    Exit;
  if TrySelectedResult(Entry) then
    ModalResult := mrRetry
  else
    StatusText.Text := UiText(FLanguage, 'external.file_required', 'Place the cursor on a file');
end;

procedure TSearchForm.ResultKeyDown(Sender: TObject; var Key: Word; var KeyChar: WideChar;
  Shift: TShiftState);
const
  Keys: array[0..1] of Word = (vkF3, vkF4);
var
  Actions: array[0..1] of TNotifyEvent;
  Index: Integer;
begin
  if Shift <> [] then
    Exit;
  Actions[0] := PreviewClick;
  Actions[1] := EditResultClick;
  for Index := Low(Keys) to High(Keys) do
    if Key = Keys[Index] then
    begin
      Actions[Index](Sender);
      Key := 0;
      KeyChar := #0;
      Exit;
    end;
end;

function TSearchForm.TrySelectedResult(out AEntry: TFileEntry): Boolean;
begin
  Result := FPresenter.TryResult(ResultsGrid.Row, AEntry);
end;

procedure TSearchForm.SearchStarted;
begin
  ResultsGrid.RowCount := 0;
  CurrentPathEdit.Text := '';
  CurrentPathEdit.Hint := '';
  FindButton.Enabled := False;
  StopButton.Enabled := True;
  GoToFileButton.Enabled := False;
  PublishButton.Enabled := False;
  PreviewButton.Enabled := False;
  EditResultButton.Enabled := False;
  StatusText.Text := UiText(FLanguage, 'search.running', 'Searching...');
end;

procedure TSearchForm.SearchFinished(const AOutcome: TOperationOutcome;
  const AEntries: TArray<TFileEntry>);
var
  FirstMissingRow, Index: Integer;
begin
  FindButton.Enabled := True;
  StopButton.Enabled := False;
  PublishButton.Enabled := Length(AEntries) > 0;
  GoToFileButton.Enabled := PublishButton.Enabled;
  PreviewButton.Enabled := (Assigned(FPreviewAction) or Assigned(FPreviewHandler)) and
    PublishButton.Enabled;
  EditResultButton.Enabled := Assigned(FEditAction) and PublishButton.Enabled;
  FirstMissingRow := ResultsGrid.RowCount;
  if FirstMissingRow <> Length(AEntries) then
  begin
    ResultsGrid.BeginUpdate;
    try
      ResultsGrid.RowCount := Length(AEntries);
      for Index := FirstMissingRow to High(AEntries) do
        ResultsGrid.Cells[0, Index] := AEntries[Index].Location.Path;
    finally
      ResultsGrid.EndUpdate;
    end;
  end;
  if AOutcome.Status = osCancelled then
    StatusText.Text := Format(UiText(FLanguage, 'search.stopped_count', 'Search stopped. Matches: %d'),
      [Length(AEntries)])
  else if AOutcome.Status = osFailed then
    StatusText.Text := AOutcome.MessageText
  else
  begin
    StatusText.Text := Format(UiText(FLanguage, 'search.result_count', 'Matches: %d'), [Length(AEntries)]);
    if AOutcome.MessageText <> '' then
      StatusText.Text := StatusText.Text + '. ' + AOutcome.MessageText;
  end;
  if FHistoryWarning <> '' then
    StatusText.Text := StatusText.Text + '. ' + FHistoryWarning;
end;

function TSearchForm.Results: TArray<TFileEntry>;
begin
  Result := FPresenter.Results;
end;

end.
