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
    procedure Attach(const AAppearance: TFilePanelAppearance);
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

procedure TColorSettingsForm.Attach(const AAppearance: TFilePanelAppearance);
begin
  MarkColorEdit.Text := '#' + IntToHex(AAppearance.MarkColor, 8);
  CursorColorEdit.Text := '#' + IntToHex(AAppearance.CursorColor, 8);
  SelectedColorEdit.Text := '#' + IntToHex(AAppearance.SelectedTextColor, 8);
  SelectedBoldCheck.IsChecked := AAppearance.SelectedTextBold;
  HeaderColorEdit.Text := '#' + IntToHex(AAppearance.HeaderActiveColor, 8);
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
