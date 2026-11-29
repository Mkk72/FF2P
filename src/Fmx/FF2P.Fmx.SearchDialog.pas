unit FF2P.Fmx.SearchDialog;

interface

uses
  System.Classes,
  System.UITypes,
  FMX.Controls,
  FMX.Controls.Presentation,
  FMX.Edit,
  FMX.Forms,
  FMX.Grid,
  FMX.ListBox,
  FMX.StdCtrls,
  FMX.TabControl,
  FMX.Types,
  FF2P.Core.FilePorts,
  FF2P.Core.FileSearch,
  FF2P.Core.Operations,
  FF2P.Presentation.FilePanel,
  FF2P.Presentation.Language,
  FF2P.Presentation.Search;

type
  TSearchForm = class(TForm, ISearchView)
    SearchTabs: TTabControl;
    GeneralTab: TTabItem;
    AdvancedTab: TTabItem;
    TemplatesTab: TTabItem;
    TemplateNameEdit: TEdit;
    TemplatesBox: TComboBox;
    TemplateSaveButton: TButton;
    TemplateLoadButton: TButton;
    TemplateDeleteButton: TButton;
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
    PathEdit: TEdit;
    PatternEdit: TEdit;
    ContentEdit: TEdit;
    RecursiveBox: TCheckBox;
    CaseBox: TCheckBox;
    ResultsGrid: TStringGrid;
    PathColumn: TStringColumn;
    StatusText: TLabel;
    FindButton: TButton;
    StopButton: TButton;
    PublishButton: TButton;
    CloseButton: TButton;
    procedure FindClick(Sender: TObject);
    procedure StopClick(Sender: TObject);
    procedure SaveTemplateClick(Sender: TObject);
    procedure LoadTemplateClick(Sender: TObject);
    procedure DeleteTemplateClick(Sender: TObject);
  private
    FPresenter: TSearchPresenter;
    FNavigator: ILocationNavigator;
    FLanguage: IUiLanguage;
    procedure RefreshTemplateNames;
    procedure ApplyTemplate(const ATemplate: TSearchTemplate);
    function SelectedTemplateName: string;
    function CaptureTemplate: TSearchTemplate;
    function CriteriaInput: TSearchCriteriaInput;
    procedure SearchStarted;
    procedure SearchFinished(const AOutcome: TOperationOutcome; const AEntries: TArray<TFileEntry>);
  public
    destructor Destroy; override;
    procedure Attach(const ARoot: string; const ANavigator: ILocationNavigator;
      const AJobs: ISearchJobs; const ALanguage: IUiLanguage;
      const ATemplates: ISearchTemplateStore = nil);
    function Results: TArray<TFileEntry>;
  end;

implementation

uses
  System.SysUtils,
  FMX.Grid.Style;

{$R *.fmx}

destructor TSearchForm.Destroy;
begin
  FPresenter.Free;
  inherited;
end;

procedure TSearchForm.Attach(const ARoot: string; const ANavigator: ILocationNavigator;
  const AJobs: ISearchJobs; const ALanguage: IUiLanguage; const ATemplates: ISearchTemplateStore);
begin
  FNavigator := ANavigator;
  FLanguage := ALanguage;
  FPresenter := TSearchPresenter.Create(Self, AJobs, ATemplates);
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
  PatternLabel.Text := UiText(ALanguage, 'search.mask', 'File mask');
  ContentLabel.Text := UiText(ALanguage, 'search.content', 'Find text');
  RecursiveBox.Text := UiText(ALanguage, 'search.recursive', 'Search subdirectories');
  CaseBox.Text := UiText(ALanguage, 'search.match_case', 'Match case');
  PathColumn.Header := UiText(ALanguage, 'search.path', 'Full path');
  FindButton.Text := UiText(ALanguage, 'search.start', 'Search');
  StopButton.Text := UiText(ALanguage, 'search.stop', 'Stop');
  PublishButton.Text := UiText(ALanguage, 'search.publish', 'Show in file panel');
  CloseButton.Text := UiText(ALanguage, 'common.cancel', 'Cancel');
  TemplatesTab.Text := UiText(ALanguage, 'search.templates', 'Templates');
  TemplateNameEdit.TextPrompt := UiText(ALanguage, 'search.template_name', 'Template name');
  TemplateSaveButton.Text := UiText(ALanguage, 'search.template_save', 'Save');
  TemplateLoadButton.Text := UiText(ALanguage, 'search.template_load', 'Load');
  TemplateDeleteButton.Text := UiText(ALanguage, 'search.template_delete', 'Delete');
  TemplatesTab.Enabled := Assigned(ATemplates);
  RefreshTemplateNames;
end;

procedure TSearchForm.RefreshTemplateNames;
var
  Name: string;
begin
  TemplatesBox.Items.BeginUpdate;
  try
    TemplatesBox.Items.Clear;
    for Name in FPresenter.TemplateNames do
      TemplatesBox.Items.Add(Name);
    TemplatesBox.ItemIndex := TemplatesBox.Items.IndexOf(TemplateNameEdit.Text);
  finally
    TemplatesBox.Items.EndUpdate;
  end;
end;

function TSearchForm.SelectedTemplateName: string;
begin
  if TemplatesBox.ItemIndex >= 0 then
    Exit(TemplatesBox.Items[TemplatesBox.ItemIndex]);
  Result := '';
end;

function TSearchForm.CaptureTemplate: TSearchTemplate;
begin
  Result.Name := TemplateNameEdit.Text.Trim;
  Result.Path := PathEdit.Text;
  Result.Mask := PatternEdit.Text;
  Result.Content := ContentEdit.Text;
  Result.Recursive := RecursiveBox.IsChecked;
  Result.MatchCase := CaseBox.IsChecked;
  Result.Criteria := CriteriaInput;
end;

procedure TSearchForm.ApplyTemplate(const ATemplate: TSearchTemplate);
begin
  TemplateNameEdit.Text := ATemplate.Name;
  PathEdit.Text := ATemplate.Path;
  PatternEdit.Text := ATemplate.Mask;
  ContentEdit.Text := ATemplate.Content;
  RecursiveBox.IsChecked := ATemplate.Recursive;
  CaseBox.IsChecked := ATemplate.MatchCase;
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
end;

procedure TSearchForm.SaveTemplateClick(Sender: TObject);
begin
  try
    FPresenter.SaveTemplate(CaptureTemplate);
    RefreshTemplateNames;
  except
    on Error: Exception do
      StatusText.Text := Error.Message;
  end;
end;

procedure TSearchForm.LoadTemplateClick(Sender: TObject);
var
  Template: TSearchTemplate;
begin
  try
    if FPresenter.LoadTemplate(SelectedTemplateName, Template) then
    begin
      ApplyTemplate(Template);
      SearchTabs.ActiveTab := GeneralTab;
    end;
  except
    on Error: Exception do
      StatusText.Text := Error.Message;
  end;
end;

procedure TSearchForm.DeleteTemplateClick(Sender: TObject);
begin
  try
    FPresenter.RemoveTemplate(SelectedTemplateName);
    RefreshTemplateNames;
  except
    on Error: Exception do
      StatusText.Text := Error.Message;
  end;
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
  Query.Content := ContentEdit.Text;
  Query.Recursive := RecursiveBox.IsChecked;
  Query.MatchCase := CaseBox.IsChecked;
  if not TrySearchCriteria(CriteriaInput, Query.Criteria) then
  begin
    SearchTabs.ActiveTab := AdvancedTab;
    StatusText.Text := UiText(FLanguage, 'search.invalid_criteria', 'Check depth, size range and ISO dates');
    Exit;
  end;
  FPresenter.Run(Query);
end;

procedure TSearchForm.StopClick(Sender: TObject);
begin
  FPresenter.Cancel;
end;

procedure TSearchForm.SearchStarted;
begin
  ResultsGrid.RowCount := 0;
  FindButton.Enabled := False;
  StopButton.Enabled := True;
  PublishButton.Enabled := False;
  StatusText.Text := UiText(FLanguage, 'search.running', 'Searching...');
end;

procedure TSearchForm.SearchFinished(const AOutcome: TOperationOutcome;
  const AEntries: TArray<TFileEntry>);
var
  Index: Integer;
begin
  FindButton.Enabled := True;
  StopButton.Enabled := False;
  PublishButton.Enabled := Length(AEntries) > 0;
  ResultsGrid.BeginUpdate;
  try
    ResultsGrid.RowCount := Length(AEntries);
    for Index := 0 to High(AEntries) do
      ResultsGrid.Cells[0, Index] := AEntries[Index].Location.Path;
  finally
    ResultsGrid.EndUpdate;
  end;
  if AOutcome.Status = osCancelled then
    StatusText.Text := UiText(FLanguage, 'search.cancelled', 'Search cancelled')
  else if AOutcome.Status = osFailed then
    StatusText.Text := AOutcome.MessageText
  else
  begin
    StatusText.Text := Format(UiText(FLanguage, 'search.result_count', 'Matches: %d'), [Length(AEntries)]);
    if AOutcome.MessageText <> '' then
      StatusText.Text := StatusText.Text + '. ' + AOutcome.MessageText;
  end;
end;

function TSearchForm.Results: TArray<TFileEntry>;
begin
  Result := FPresenter.Results;
end;

end.
