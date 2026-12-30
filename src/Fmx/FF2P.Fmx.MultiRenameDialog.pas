unit FF2P.Fmx.MultiRenameDialog;

interface

uses
  System.Classes,
  System.Math,
  System.SysUtils,
  System.UITypes,
  FMX.Controls,
  FMX.Controls.Presentation,
  FMX.DialogService,
  FMX.Edit,
  FMX.Forms,
  FMX.Grid,
  FMX.Layouts,
  FMX.ListBox,
  FMX.NumberBox,
  FMX.StdCtrls,
  FMX.Types,
  FF2P.Fmx.AppFonts,
  FF2P.Fmx.NameFocus,
  FF2P.Presentation.NameEdit,
  FF2P.Core.FilePorts,
  FF2P.Presentation.FileView,
  FF2P.Presentation.Language,
  FF2P.Presentation.MultiRename,
  FF2P.Presentation.Regex,
  FF2P.Storage.MultiRenameTemplates;

type
  TMultiRenameForm = class(TForm, IMultiRenameView)
    RootLayout: TLayout;
    TopPanel: TLayout;
    MaskGroup: TLayout;
    NameMaskLabel: TLabel;
    NameMaskEdit: TEdit;
    ExtMaskLabel: TLabel;
    ExtMaskEdit: TEdit;
    NameTokenButton: TButton;
    ExtTokenButton: TButton;
    CounterTokenButton: TButton;
    DateTokenButton: TButton;
    TimeTokenButton: TButton;
    NameRangeTokenButton: TButton;
    ExtRangeTokenButton: TButton;
    PluginTokenButton: TButton;
    ReplaceGroup: TLayout;
    SearchLabel: TLabel;
    SearchEdit: TEdit;
    ReplaceLabel: TLabel;
    ReplaceEdit: TEdit;
    ReplaceOnceCheck: TCheckBox;
    ReplaceExtensionCheck: TCheckBox;
    RegexCheck: TCheckBox;
    SubstituteCheck: TCheckBox;
    CaseLabel: TLabel;
    CaseCombo: TComboBox;
    CounterGroup: TLayout;
    CounterLabel: TLabel;
    CounterStartLabel: TLabel;
    CounterStartEdit: TNumberBox;
    CounterStepLabel: TLabel;
    CounterStepEdit: TNumberBox;
    CounterDigitsLabel: TLabel;
    CounterDigitsEdit: TNumberBox;
    TemplatesLabel: TLabel;
    TemplatesCombo: TComboBox;
    HintLabel: TLabel;
    BottomPanel: TLayout;
    StatusLabel: TLabel;
    ExecuteButton: TButton;
    UndoButton: TButton;
    ProtocolButton: TButton;
    CloseButton: TButton;
    PreviewGrid: TStringGrid;
    OldNameColumn: TStringColumn;
    ExtensionColumn: TStringColumn;
    NewNameColumn: TStringColumn;
    SizeColumn: TStringColumn;
    ModifiedColumn: TStringColumn;
    LocationColumn: TStringColumn;
    procedure PreviewChanged(Sender: TObject);
    procedure EditKeyUp(Sender: TObject; var Key: Word; var KeyChar: WideChar;
      Shift: TShiftState);
    procedure MaskEditEnter(Sender: TObject);
    procedure PlaceholderClick(Sender: TObject);
    procedure TemplateChanged(Sender: TObject);
    procedure ExecuteClick(Sender: TObject);
    procedure UndoClick(Sender: TObject);
    procedure ProtocolClick(Sender: TObject);
    procedure CloseClick(Sender: TObject);
  private
    FPresenter: TMultiRenamePresenter;
    FSettings: TMultiRenameSettings;
    FLastMaskTarget: TEdit;
    FLanguage: IUiLanguage;
    FTemplates: TArray<TMultiRenameTemplate>;
    FLastStatus: string;
    FChanging: Boolean;
    procedure ApplyLanguage;
    function ReadSettings: TMultiRenameSettings;
  public
    procedure Attach(const AEntries: TArray<TFileEntry>;
      const AExistingNames: TArray<string>;
      const AExecutor: IMultiRenameExecutor;
      const ATemplates: TArray<TMultiRenameTemplate>;
      const ALanguage: IUiLanguage);
    destructor Destroy; override;
    procedure ShowMultiRenamePlan(const APlan: TMultiRenamePlan);
    procedure ShowMultiRenameStatus(const AText: string;
      ACanExecute, ACanUndo: Boolean);
  end;

implementation

{$R *.fmx}

procedure TMultiRenameForm.ApplyLanguage;
begin
  Caption := UiText(FLanguage, 'multi.title', 'Multi-rename');
  NameMaskLabel.Text := UiText(FLanguage, 'multi.name_mask', 'File name mask');
  ExtMaskLabel.Text := UiText(FLanguage, 'multi.ext_mask', 'Extension');
  SearchLabel.Text := UiText(FLanguage, 'multi.search', 'Search for');
  ReplaceLabel.Text := UiText(FLanguage, 'multi.replace', 'Replace with');
  ReplaceOnceCheck.Text := UiText(FLanguage, 'multi.replace_once', '1x');
  ReplaceExtensionCheck.Text := UiText(FLanguage, 'multi.replace_ext', '[E]');
  RegexCheck.Text := UiText(FLanguage, 'multi.regex', 'RegEx');
  SubstituteCheck.Text := UiText(FLanguage, 'multi.substitute', 'Subst.');
  CaseLabel.Text := UiText(FLanguage, 'multi.case', 'Upper/lower case');
  CounterLabel.Text := UiText(FLanguage, 'multi.counter', 'Counter parameters [C]');
  CounterStartLabel.Text := UiText(FLanguage, 'multi.counter_start', 'Start at');
  CounterStepLabel.Text := UiText(FLanguage, 'multi.counter_step', 'Step');
  CounterDigitsLabel.Text := UiText(FLanguage, 'multi.counter_digits', 'Digits');
  TemplatesLabel.Text := UiText(FLanguage, 'multi.templates', 'F2 Operation templates');
  HintLabel.Text := UiText(FLanguage, 'multi.hint', 'Preview updates automatically.');
  StatusLabel.Text := UiText(FLanguage, 'multi.click_execute',
    'Click Execute to rename.');
  ExecuteButton.Text := UiText(FLanguage, 'multi.execute', 'Execute');
  UndoButton.Text := UiText(FLanguage, 'multi.undo', 'Undo');
  ProtocolButton.Text := UiText(FLanguage, 'multi.protocol', 'Log');
  CloseButton.Text := UiText(FLanguage, 'multi.close', 'Close');
  OldNameColumn.Header := UiText(FLanguage, 'multi.column.old', 'Old name');
  ExtensionColumn.Header := UiText(FLanguage, 'multi.column.ext', 'Ext');
  NewNameColumn.Header := UiText(FLanguage, 'multi.column.new', 'New name');
  SizeColumn.Header := UiText(FLanguage, 'multi.column.size', 'Size');
  ModifiedColumn.Header := UiText(FLanguage, 'multi.column.date', 'Date');
  LocationColumn.Header := UiText(FLanguage, 'multi.column.location', 'Location');
  CaseCombo.Items.Clear;
  CaseCombo.Items.Add(UiText(FLanguage, 'multi.case.none', 'No change'));
  CaseCombo.Items.Add(UiText(FLanguage, 'multi.case.upper', 'Uppercase'));
  CaseCombo.Items.Add(UiText(FLanguage, 'multi.case.lower', 'Lowercase'));
  CaseCombo.Items.Add(UiText(FLanguage, 'multi.case.first', 'First letter uppercase'));
  CaseCombo.ItemIndex := 0;
end;

function TMultiRenameForm.ReadSettings: TMultiRenameSettings;
begin
  Result := DefaultMultiRenameSettings;
  Result.NameMask := NameMaskEdit.Text;
  Result.ExtensionMask := ExtMaskEdit.Text;
  Result.SearchText := SearchEdit.Text;
  Result.ReplaceText := ReplaceEdit.Text;
  Result.ReplaceOnce := ReplaceOnceCheck.IsChecked;
  Result.ReplaceExtension := ReplaceExtensionCheck.IsChecked;
  Result.UseRegex := RegexCheck.IsChecked;
  Result.Substitute := SubstituteCheck.IsChecked;
  if (CaseCombo.ItemIndex >= 0) and (CaseCombo.ItemIndex <= Ord(High(TMultiRenameCase))) then
    Result.CaseMode := TMultiRenameCase(CaseCombo.ItemIndex);
  Result.CounterStart := Round(CounterStartEdit.Value);
  Result.CounterStep := Round(CounterStepEdit.Value);
  Result.CounterDigits := EnsureRange(Round(CounterDigitsEdit.Value), 1, 12);
end;

procedure TMultiRenameForm.PreviewChanged(Sender: TObject);
begin
  if FChanging or not Assigned(FPresenter) then
    Exit;
  FSettings := ReadSettings;
  FPresenter.SetSettings(FSettings);
end;

procedure TMultiRenameForm.EditKeyUp(Sender: TObject; var Key: Word;
  var KeyChar: WideChar; Shift: TShiftState);
begin
  PreviewChanged(Sender);
end;

procedure TMultiRenameForm.MaskEditEnter(Sender: TObject);
begin
  if Sender = ExtMaskEdit then
    FLastMaskTarget := ExtMaskEdit
  else
    FLastMaskTarget := NameMaskEdit;
end;

procedure TMultiRenameForm.PlaceholderClick(Sender: TObject);
var
  Token: string;
begin
  if FChanging or not (Sender is TButton) then
    Exit;
  case TButton(Sender).Tag of
    1: Token := '[N]';
    2: Token := '[E]';
    3: Token := '[C]';
    4: Token := '[YMD]';
    5: Token := '[hms]';
    6: Token := '[N2-]';
    7: Token := '[E1-2]';
  else
    Exit;
  end;
  if FLastMaskTarget = nil then
    FLastMaskTarget := NameMaskEdit;
  FLastMaskTarget.Text := FLastMaskTarget.Text + Token;
  FLastMaskTarget.SetFocus;
  PreviewChanged(nil);
end;

procedure TMultiRenameForm.TemplateChanged(Sender: TObject);
begin
  if FChanging or not Assigned(FPresenter) then
    Exit;
  if (TemplatesCombo.ItemIndex < 0) or
    (TemplatesCombo.ItemIndex > High(FTemplates)) then
    Exit;
  NameMaskEdit.Text := FTemplates[TemplatesCombo.ItemIndex].Pattern;
  FLastMaskTarget := NameMaskEdit;
  PreviewChanged(nil);
end;

procedure TMultiRenameForm.ExecuteClick(Sender: TObject);
begin
  if Assigned(FPresenter) then
    FPresenter.Execute;
end;

procedure TMultiRenameForm.UndoClick(Sender: TObject);
begin
  if Assigned(FPresenter) then
    FPresenter.Undo;
end;

procedure TMultiRenameForm.ProtocolClick(Sender: TObject);
begin
  if FLastStatus = '' then
    TDialogService.ShowMessage(UiText(FLanguage, 'multi.log_empty', 'No operations yet.'))
  else
    TDialogService.ShowMessage(FLastStatus);
end;

procedure TMultiRenameForm.CloseClick(Sender: TObject);
begin
  Close;
end;

procedure TMultiRenameForm.Attach(const AEntries: TArray<TFileEntry>;
  const AExistingNames: TArray<string>; const AExecutor: IMultiRenameExecutor;
  const ATemplates: TArray<TMultiRenameTemplate>; const ALanguage: IUiLanguage);
var
  Index: Integer;
begin
  FLanguage := ALanguage;
  FTemplates := ATemplates;
  NameMaskEdit.OnChange := PreviewChanged;
  ExtMaskEdit.OnChange := PreviewChanged;
  SearchEdit.OnChange := PreviewChanged;
  ReplaceEdit.OnChange := PreviewChanged;
  NameMaskEdit.OnKeyUp := EditKeyUp;
  ExtMaskEdit.OnKeyUp := EditKeyUp;
  SearchEdit.OnKeyUp := EditKeyUp;
  ReplaceEdit.OnKeyUp := EditKeyUp;
  NameMaskEdit.OnEnter := MaskEditEnter;
  ExtMaskEdit.OnEnter := MaskEditEnter;
  FChanging := True;
  try
    ApplyLanguage;
    FSettings := DefaultMultiRenameSettings;
    NameMaskEdit.Text := FSettings.NameMask;
    ExtMaskEdit.Text := FSettings.ExtensionMask;
    SearchEdit.Text := FSettings.SearchText;
    ReplaceEdit.Text := FSettings.ReplaceText;
    ReplaceOnceCheck.IsChecked := FSettings.ReplaceOnce;
    ReplaceExtensionCheck.IsChecked := FSettings.ReplaceExtension;
    RegexCheck.IsChecked := FSettings.UseRegex;
    SubstituteCheck.IsChecked := FSettings.Substitute;
    CaseCombo.ItemIndex := Ord(FSettings.CaseMode);
    CounterStartEdit.Value := FSettings.CounterStart;
    CounterStepEdit.Value := FSettings.CounterStep;
    CounterDigitsEdit.Value := FSettings.CounterDigits;
    TemplatesCombo.Items.Clear;
    for Index := 0 to High(FTemplates) do
      TemplatesCombo.Items.Add(FTemplates[Index].Name);
    TemplatesCombo.ItemIndex := -1;
    FLastMaskTarget := NameMaskEdit;
  finally
    FChanging := False;
  end;
  FPresenter := TMultiRenamePresenter.Create(Self, AEntries, AExistingNames,
    AExecutor, DefaultRegexEngine);
  ApplyDialogFont(Self);
  FocusNameOnOpen(Self, NameMaskEdit, nekWhole);
end;

destructor TMultiRenameForm.Destroy;
begin
  FPresenter.Free;
  inherited;
end;

procedure TMultiRenameForm.ShowMultiRenamePlan(const APlan: TMultiRenamePlan);
var
  Index: Integer;
  Item: TMultiRenameItem;
  Extension: string;
  Format: TFileFormatSettings;
begin
  Format := DefaultFileFormatSettings;
  PreviewGrid.BeginUpdate;
  try
    PreviewGrid.RowCount := Length(APlan.Items);
    for Index := 0 to High(APlan.Items) do
    begin
      Item := APlan.Items[Index];
      PreviewGrid.Cells[0, Index] := Item.OldName;
      Extension := ExtractFileExt(Item.Entry.Name);
      if Extension <> '' then
        Delete(Extension, 1, 1);
      PreviewGrid.Cells[1, Index] := Extension;
      PreviewGrid.Cells[2, Index] := Item.NewName;
      if Item.Entry.IsDirectory then
        PreviewGrid.Cells[3, Index] := ''
      else
        PreviewGrid.Cells[3, Index] := FileSizeText(Item.Entry.SizeBytes, Format);
      PreviewGrid.Cells[4, Index] := FileFormatDateText(Item.Entry.ModifiedAt, Format);
      PreviewGrid.Cells[5, Index] := ExtractFileDir(Item.Entry.Location.Path);
    end;
  finally
    PreviewGrid.EndUpdate;
  end;
end;

procedure TMultiRenameForm.ShowMultiRenameStatus(const AText: string;
  ACanExecute, ACanUndo: Boolean);
begin
  StatusLabel.Text := AText;
  ExecuteButton.Enabled := ACanExecute;
  UndoButton.Enabled := ACanUndo;
  FLastStatus := AText;
end;

end.
