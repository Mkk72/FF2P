unit FF2P.Fmx.ColorSettingsDialog;

interface

uses
  System.Classes,
  System.UITypes,
  FMX.Types,
  FMX.Controls,
  FMX.Controls.Presentation,
  FMX.Forms,
  FMX.Layouts,
  FMX.StdCtrls,
  FMX.Edit,
  FF2P.Fmx.AppFonts,
  FF2P.Presentation.Language,
  FF2P.Presentation.FileView;

type
  TColorSettingsForm = class(TForm)
    HintLabel: TLabel;
    MarkLabel: TLabel;
    MarkColorEdit: TEdit;
    CursorLabel: TLabel;
    CursorColorEdit: TEdit;
    SelectedLabel: TLabel;
    SelectedColorEdit: TEdit;
    SelectedBoldCheck: TCheckBox;
    HeaderLabel: TLabel;
    HeaderColorEdit: TEdit;
    Footer: TLayout;
    OkButton: TButton;
    CancelButton: TButton;
  public
    procedure Attach(const AAppearance: TFilePanelAppearance;
      const ALanguage: IUiLanguage = nil);
    function TryAppearance(out AAppearance: TFilePanelAppearance): Boolean;
  end;

implementation

uses
  System.SysUtils;

{$R *.fmx}

function ParseHexColor(const AText: string; out AColor: Cardinal): Boolean;
var
  Text: string;
begin
  AColor := 0;
  Text := Trim(AText);
  if (Text <> '') and (Text[1] = '#') then
    Delete(Text, 1, 1);
  Result := (Text <> '') and TryStrToUInt('$' + Text, AColor);
end;

procedure TColorSettingsForm.Attach(const AAppearance: TFilePanelAppearance;
  const ALanguage: IUiLanguage);
begin
  Caption := UiText(ALanguage, 'color.caption', 'Element colors');
  HintLabel.Text := UiText(ALanguage, 'color.hint',
    'Colors are in #AARRGGBB format.');
  MarkLabel.Text := UiText(ALanguage, 'color.mark', 'Marked row background:');
  CursorLabel.Text := UiText(ALanguage, 'color.cursor', 'Cursor row background:');
  SelectedLabel.Text := UiText(ALanguage, 'color.selected',
    'Marked row text color:');
  SelectedBoldCheck.Text := UiText(ALanguage, 'color.bold',
    'Bold text for marked rows');
  HeaderLabel.Text := UiText(ALanguage, 'color.header',
    'Active panel header color:');
  OkButton.Text := UiText(ALanguage, 'common.ok', 'OK');
  CancelButton.Text := UiText(ALanguage, 'common.cancel', 'Cancel');
  MarkColorEdit.Text := '#' + IntToHex(AAppearance.MarkColor, 8);
  CursorColorEdit.Text := '#' + IntToHex(AAppearance.CursorColor, 8);
  SelectedColorEdit.Text := '#' + IntToHex(AAppearance.SelectedTextColor, 8);
  SelectedBoldCheck.IsChecked := AAppearance.SelectedTextBold;
  HeaderColorEdit.Text := '#' + IntToHex(AAppearance.HeaderActiveColor, 8);
  ApplyDialogFont(Self);
end;

function TColorSettingsForm.TryAppearance(out AAppearance: TFilePanelAppearance): Boolean;
begin
  Result := ParseHexColor(MarkColorEdit.Text, AAppearance.MarkColor) and
    ParseHexColor(CursorColorEdit.Text, AAppearance.CursorColor) and
    ParseHexColor(SelectedColorEdit.Text, AAppearance.SelectedTextColor) and
    ParseHexColor(HeaderColorEdit.Text, AAppearance.HeaderActiveColor);
  AAppearance.SelectedTextBold := SelectedBoldCheck.IsChecked;
end;

end.
