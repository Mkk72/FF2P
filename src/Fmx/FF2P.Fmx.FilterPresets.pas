unit FF2P.Fmx.FilterPresets;

interface

uses
  System.UITypes,
  FMX.Forms,
  FMX.Layouts,
  FMX.StdCtrls,
  FF2P.Fmx.AppFonts,
  FF2P.Fmx.TemplatePicker,
  FF2P.Presentation.Language,
  FF2P.Presentation.Search;

type
  TFilterPresetsForm = class(TForm)
    TemplateSlot: TLayout;
    CloseButton: TButton;
  private
    FSelectedMask: string;
    procedure AcceptMask(AMask: string);
  public
    procedure Attach(const AStore: IFileFilterPresetStore; const ACurrentMask: string;
      const ALanguage: IUiLanguage);
    property SelectedMask: string read FSelectedMask;
  end;

implementation

{$R *.fmx}

procedure TFilterPresetsForm.Attach(const AStore: IFileFilterPresetStore;
  const ACurrentMask: string; const ALanguage: IUiLanguage);
var
  Picker: TTemplatePickerFrame;
begin
  Caption := UiText(ALanguage, 'panel.filter.presets', 'Filter presets');
  CloseButton.Text := UiText(ALanguage, 'common.cancel', 'Cancel');
  Picker := TTemplatePickerFrame.Create(Self);
  Picker.Parent := TemplateSlot;
  Picker.Attach(FileFilterTemplatePicker(AStore, ACurrentMask, AcceptMask), ALanguage);
  ApplyDialogFont(Self);
end;

procedure TFilterPresetsForm.AcceptMask(AMask: string);
begin
  FSelectedMask := AMask;
  ModalResult := mrOk;
end;

end.
