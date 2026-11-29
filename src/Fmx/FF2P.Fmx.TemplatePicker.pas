unit FF2P.Fmx.TemplatePicker;

interface

uses
  System.Classes,
  FMX.Types,
  FMX.Controls,
  FMX.StdCtrls,
  FMX.Layouts,
  FMX.ListBox,
  FMX.Edit,
  FMX.Forms,
  FF2P.Presentation.Language,
  FF2P.Presentation.TemplatePicker;

type
  TTemplatePickerFrame = class(TFrame, ITemplatePickerView)
    NamesBox: TListBox;
    NameEdit: TEdit;
    PreviewText: TLabel;
    ErrorText: TLabel;
    LoadButton: TButton;
    SaveButton: TButton;
    DeleteButton: TButton;
    procedure SelectionChanged(Sender: TObject);
    procedure LoadClick(Sender: TObject);
    procedure SaveClick(Sender: TObject);
    procedure DeleteClick(Sender: TObject);
  private
    FPresenter: TTemplatePickerPresenter;
    FUpdating: Boolean;
    function SelectedName: string;
    procedure ShowTemplates(const ANames: TArray<string>; const ASelected: string);
    procedure ShowPreview(const AText: string);
    procedure ShowError(const AText: string);
  public
    destructor Destroy; override;
    procedure Attach(const AActions: TTemplatePickerActions; const ALanguage: IUiLanguage);
  end;

implementation

uses
  System.SysUtils;

{$R *.fmx}

destructor TTemplatePickerFrame.Destroy;
begin
  FreeAndNil(FPresenter);
  inherited;
end;

procedure TTemplatePickerFrame.Attach(const AActions: TTemplatePickerActions;
  const ALanguage: IUiLanguage);
begin
  NameEdit.TextPrompt := UiText(ALanguage, 'search.template_name', 'Template name');
  LoadButton.Text := UiText(ALanguage, 'search.template_load', 'Load');
  SaveButton.Text := UiText(ALanguage, 'search.template_save', 'Save');
  DeleteButton.Text := UiText(ALanguage, 'search.template_delete', 'Delete');
  FPresenter := TTemplatePickerPresenter.Create(Self, AActions);
  FPresenter.Refresh;
end;

procedure TTemplatePickerFrame.ShowTemplates(const ANames: TArray<string>; const ASelected: string);
var
  Name: string;
begin
  FUpdating := True;
  NamesBox.Items.BeginUpdate;
  try
    NamesBox.Items.Clear;
    for Name in ANames do
      NamesBox.Items.Add(Name);
    NamesBox.ItemIndex := NamesBox.Items.IndexOf(ASelected);
    NameEdit.Text := SelectedName;
    LoadButton.Enabled := NamesBox.ItemIndex >= 0;
    DeleteButton.Enabled := LoadButton.Enabled;
  finally
    NamesBox.Items.EndUpdate;
    FUpdating := False;
  end;
end;

function TTemplatePickerFrame.SelectedName: string;
begin
  if NamesBox.ItemIndex >= 0 then
    Exit(NamesBox.Items[NamesBox.ItemIndex]);
  Result := '';
end;

procedure TTemplatePickerFrame.ShowPreview(const AText: string);
begin
  PreviewText.Text := AText;
  PreviewText.Hint := AText;
end;

procedure TTemplatePickerFrame.ShowError(const AText: string);
begin
  ErrorText.Text := AText;
end;

procedure TTemplatePickerFrame.SelectionChanged(Sender: TObject);
begin
  if FUpdating or not Assigned(FPresenter) then
    Exit;
  NameEdit.Text := SelectedName;
  LoadButton.Enabled := NamesBox.ItemIndex >= 0;
  DeleteButton.Enabled := LoadButton.Enabled;
  FPresenter.Select(SelectedName);
end;

procedure TTemplatePickerFrame.LoadClick(Sender: TObject);
begin
  FPresenter.Load(SelectedName);
end;

procedure TTemplatePickerFrame.SaveClick(Sender: TObject);
begin
  FPresenter.Save(NameEdit.Text);
end;

procedure TTemplatePickerFrame.DeleteClick(Sender: TObject);
begin
  FPresenter.Remove(SelectedName);
end;

end.
