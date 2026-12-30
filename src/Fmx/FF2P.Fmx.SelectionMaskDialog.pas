unit FF2P.Fmx.SelectionMaskDialog;

interface

uses
  System.Classes,
  System.UITypes,
  FMX.Types,
  FMX.Controls,
  FMX.Controls.Presentation,
  FMX.Forms,
  FMX.Layouts,
  FMX.ListBox,
  FMX.StdCtrls,
  FMX.Edit,
  FF2P.Fmx.AppFonts,
  FF2P.Fmx.NameFocus,
  FF2P.Presentation.NameEdit,
  FF2P.Core.FileSelection,
  FF2P.Presentation.Language,
  FF2P.Presentation.Search,
  FF2P.Presentation.SelectionMask;

type
  TSelectionMaskForm = class(TForm)    PromptLabel: TLabel;
    MaskEdit: TEdit;
    TemplatesLabel: TLabel;
    TemplateList: TListBox;
    Footer: TLayout;
    TemplateButton: TButton;
    ScopeCombo: TComboBox;
    OkButton: TButton;
    CancelButton: TButton;
    procedure TemplateListChange(Sender: TObject);
    procedure TemplateButtonClick(Sender: TObject);
  private
    FStore: IFileFilterPresetStore;
    FLanguage: IUiLanguage;
    function GetSelectedMask: string;
    function GetSelectedScope: TSelectionScope;
  public
    procedure Attach(const ALanguage: IUiLanguage; AMode: TSelectionMaskMode;
      const AStore: IFileFilterPresetStore; const AInitialMask: string;
      AInitialScope: TSelectionScope);
    property SelectedMask: string read GetSelectedMask;
    property SelectedScope: TSelectionScope read GetSelectedScope;
  end;

var
  SelectionMaskDialogEnabled: Boolean = True;

implementation

uses
  System.SysUtils,
  FF2P.Fmx.FilterPresets;

{$R *.fmx}

procedure TSelectionMaskForm.Attach(const ALanguage: IUiLanguage; AMode: TSelectionMaskMode;
  const AStore: IFileFilterPresetStore; const AInitialMask: string;
  AInitialScope: TSelectionScope);
var
  Names: TArray<string>;
  Name: string;
begin
  FStore := AStore;
  FLanguage := ALanguage;
  Caption := SelectionMaskCaption(ALanguage, AMode);
  PromptLabel.Text := SelectionMaskPromptText(ALanguage);
  TemplatesLabel.Text := SelectionMaskTemplatesText(ALanguage);
  TemplateButton.Text := SelectionMaskTemplateButtonText(ALanguage);
  MaskEdit.TextPrompt := UiText(ALanguage, 'selection.mask.placeholder', 'File mask');
  OkButton.Text := UiText(ALanguage, 'common.ok', 'OK');
  CancelButton.Text := UiText(ALanguage, 'common.cancel', 'Cancel');
  MaskEdit.Text := AInitialMask;
  ScopeCombo.Items.Clear;
  for Name in SelectionMaskScopeNames(ALanguage) do
    ScopeCombo.Items.Add(Name);
  ScopeCombo.ItemIndex := Ord(AInitialScope);
  TemplateList.Items.BeginUpdate;
  try
    TemplateList.Items.Clear;
    Names := SelectionMaskTemplateNames(FStore);
    for Name in Names do
      TemplateList.Items.Add(Name);
  finally
    TemplateList.Items.EndUpdate;
  end;
  ApplyDialogFont(Self);
  FocusNameOnOpen(Self, MaskEdit, nekWhole);
end;

function TSelectionMaskForm.GetSelectedMask: string;
begin
  Result := MaskEdit.Text.Trim;
end;

function TSelectionMaskForm.GetSelectedScope: TSelectionScope;
begin
  Result := TSelectionScope(ScopeCombo.ItemIndex);
end;

procedure TSelectionMaskForm.TemplateListChange(Sender: TObject);
var
  Mask: string;
begin
  if (TemplateList.ItemIndex >= 0) and Assigned(FStore) and
    FStore.TryLoad(TemplateList.Items[TemplateList.ItemIndex], Mask) then
    MaskEdit.Text := Mask;
end;

procedure TSelectionMaskForm.TemplateButtonClick(Sender: TObject);
var
  Dialog: TFilterPresetsForm;
begin
  Dialog := TFilterPresetsForm.Create(Self);
  try
    Dialog.Attach(FStore, MaskEdit.Text, FLanguage);
    if Dialog.ShowModal = mrOk then
      MaskEdit.Text := Dialog.SelectedMask;
  finally
    Dialog.Free;
  end;
end;

end.
