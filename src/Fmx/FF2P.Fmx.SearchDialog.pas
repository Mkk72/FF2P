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
  FF2P.Fmx.TemplatePicker;

type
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
    PatternHistoryButton: TSpeedButton;
    PathHistoryButton: TSpeedButton;
    ContentHistoryButton: TSpeedButton;
    CurrentPathEdit: TEdit;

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
    procedure PatternHistoryClick(Sender: TObject);
    procedure PathHistoryClick(Sender: TObject);
    procedure ContentHistoryClick(Sender: TObject);
    procedure PreviewClick(Sender: TObject);
    procedure EditResultClick(Sender: TObject);
    procedure GoToFileClick(Sender: TObject);
    procedure ResultKeyDown(Sender: TObject; var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
    procedure ContentModeChanged(Sender: TObject);


  private
    FPresenter: TSearchPresenter;
    FNavigator: ILocationNavigator;
    FLanguage: IUiLanguage;
    FTemplatePicker: TTemplatePickerFrame;
    FHistoryWarning: string;
    FPreviewAction, FEditAction: IOperation<TSkinBinding, TNoOutput>;
    procedure InvokeResultAction(const AAction: IOperation<TSkinBinding, TNoOutput>);
    procedure LoadHistory;
    procedure OpenHistory(AEdit: TComboEdit);
    procedure ApplyTemplate(ATemplate: TSearchTemplate);
    function CaptureTemplate: TSearchTemplate;
    function CriteriaInput: TSearchCriteriaInput;
    procedure SearchStarted;
    procedure SearchVisiting(const APath: string);
    procedure SearchMatched(const AEntry: TFileEntry);
    procedure RefreshHistory;
    procedure SearchFinished(const AOutcome: TOperationOutcome; const AEntries: TArray<TFileEntry>);
  public
    destructor Destroy; override;
    procedure Attach(const ARoot: string; const ANavigator: ILocationNavigator;
      const AJobs: ISearchJobs; const ALanguage: IUiLanguage;
      const ATemplates: ISearchTemplateStore = nil; const AHistory: ISearchHistoryStore = nil);
    procedure ConfigureResultActions(const APreview, AEdit: IOperation<TSkinBinding, TNoOutput>);
    function TrySelectedResult(out AEntry: TFileEntry): Boolean;
    function Results: TArray<TFileEntry>;
  end;

implementation

uses
  System.SysUtils,
  FF2P.Presentation.ExternalPrograms,
  FMX.Grid.Style;

{$R *.fmx}

destructor TSearchForm.Destroy;
begin

  FTemplatePicker.Free;
  FPresenter.Free;
  inherited;
end;

procedure TSearchForm.Attach(const ARoot: string; const ANavigator: ILocationNavigator;
  const AJobs: ISearchJobs; const ALanguage: IUiLanguage; const ATemplates: ISearchTemplateStore;
  const AHistory: ISearchHistoryStore);
begin
  FNavigator := ANavigator;
  FLanguage := ALanguage;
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
  PatternHistoryButton.Hint := UiText(ALanguage, 'search.mask_history', 'File mask history');
  PathHistoryButton.Hint := UiText(ALanguage, 'search.root_history', 'Search location history');
  ContentHistoryButton.Hint := UiText(ALanguage, 'search.text_history', 'Search text history');
  CurrentPathEdit.TextPrompt := UiText(ALanguage, 'search.current_path', 'Current path');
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
  Result.Criteria := CriteriaInput;
end;

procedure TSearchForm.ApplyTemplate(ATemplate: TSearchTemplate);
begin
  SearchTabs.ActiveTab := GeneralTab;
  PathEdit.Text := ATemplate.Path;
  PatternEdit.Text := ATemplate.Mask;
  ContentEdit.Text := ATemplate.Content;
  ContentBox.IsChecked := ATemplate.Content <> '';
  ContentModeChanged(ContentBox);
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
  if not TrySearchCriteria(CriteriaInput, Query.Criteria) then
  begin
    SearchTabs.ActiveTab := AdvancedTab;
    StatusText.Text := UiText(FLanguage, 'search.invalid_criteria', 'Check depth, size range and ISO dates');
    Exit;
  end;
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
begin
  CaseBox.Enabled := ContentBox.IsChecked;
end;

procedure TSearchForm.OpenHistory(AEdit: TComboEdit);
begin
  if AEdit.Items.Count = 0 then
  begin
    StatusText.Text := UiText(FLanguage, 'search.history_empty', 'No search history yet');
    Exit;
  end;
  AEdit.SetFocus;
  AEdit.DropDown;
end;

procedure TSearchForm.PatternHistoryClick(Sender: TObject);
begin
  OpenHistory(PatternEdit);
end;

procedure TSearchForm.PathHistoryClick(Sender: TObject);
begin
  OpenHistory(PathEdit);
end;

procedure TSearchForm.ContentHistoryClick(Sender: TObject);
begin
  OpenHistory(ContentEdit);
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
  PreviewButton.Enabled := Assigned(FPreviewAction) and PublishButton.Enabled;
  EditResultButton.Enabled := Assigned(FEditAction) and PublishButton.Enabled;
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
begin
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
  PreviewButton.Enabled := Assigned(FPreviewAction) and PublishButton.Enabled;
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
