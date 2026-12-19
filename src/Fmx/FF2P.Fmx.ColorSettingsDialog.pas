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
  FMX.Objects,
  FMX.StdCtrls,
  FMX.Edit,
  FMX.Colors,
  FMX.NumberBox,
  FF2P.Fmx.AppFonts,
  FF2P.Presentation.Language,
  FF2P.Presentation.FileView;

type
  TColorSettingsForm = class(TForm)
    Background: TRectangle;
    HintLabel: TLabel;
    MarkLabel: TLabel;
    MarkColorBox: TComboColorBox;
    CursorLabel: TLabel;
    CursorColorBox: TComboColorBox;
    CursorInactiveLabel: TLabel;
    CursorInactiveColorBox: TComboColorBox;
    CursorBorderLabel: TLabel;
    CursorBorderColorBox: TComboColorBox;
    CursorInactiveBorderLabel: TLabel;
    CursorInactiveBorderColorBox: TComboColorBox;
    CursorBorderWidthLabel: TLabel;
    CursorBorderWidthBox: TNumberBox;
    SelectedLabel: TLabel;
    SelectedColorBox: TComboColorBox;
    SelectedBoldCheck: TCheckBox;
    HeaderLabel: TLabel;
    HeaderColorBox: TComboColorBox;
    Footer: TLayout;
    OkButton: TButton;
    CancelButton: TButton;
  private
    FAppearance: TFilePanelAppearance;
  public
    procedure Attach(const AAppearance: TFilePanelAppearance;
      const ALanguage: IUiLanguage = nil);
    function TryAppearance(out AAppearance: TFilePanelAppearance): Boolean;
  end;

implementation

uses
  System.SysUtils;

{$R *.fmx}

procedure ApplyLightText(AObject: TFmxObject);
var
  Index: Integer;
  Child: TFmxObject;
  Text: TTextControl;
begin
  if (AObject is TLabel) or (AObject is TCheckBox) then
  begin
    Text := TTextControl(AObject);
    Text.StyledSettings := Text.StyledSettings - [TStyledSetting.FontColor];
    Text.TextSettings.FontColor := TAlphaColor($FF1F2D48);
  end;
  for Index := 0 to AObject.ChildrenCount - 1 do
  begin
    Child := AObject.Children[Index];
    if Assigned(Child) then
      ApplyLightText(Child);
  end;
end;

procedure TColorSettingsForm.Attach(const AAppearance: TFilePanelAppearance;
  const ALanguage: IUiLanguage);
begin
  FAppearance := AAppearance;
  Caption := UiText(ALanguage, 'color.caption', 'Element colors');
  HintLabel.Text := UiText(ALanguage, 'color.hint',
    'Click a color swatch to choose color and transparency.');
  MarkLabel.Text := UiText(ALanguage, 'color.mark', 'Marked row background:');
  CursorLabel.Text := UiText(ALanguage, 'color.cursor', 'Cursor row background:');
  CursorInactiveLabel.Text := UiText(ALanguage,
    'settings.colors.cursor_inactive', 'Inactive cursor row background:');
  CursorBorderLabel.Text := UiText(ALanguage, 'settings.colors.cursor_border',
    'Cursor border color:');
  CursorInactiveBorderLabel.Text := UiText(ALanguage,
    'settings.colors.cursor_inactive_border', 'Inactive cursor border color:');
  CursorBorderWidthLabel.Text := UiText(ALanguage,
    'settings.colors.cursor_border_width', 'Cursor border width (px):');
  SelectedLabel.Text := UiText(ALanguage, 'color.selected',
    'Marked row text color:');
  SelectedBoldCheck.Text := UiText(ALanguage, 'color.bold',
    'Bold text for marked rows');
  HeaderLabel.Text := UiText(ALanguage, 'color.header',
    'Active panel header color:');
  OkButton.Text := UiText(ALanguage, 'common.ok', 'OK');
  CancelButton.Text := UiText(ALanguage, 'common.cancel', 'Cancel');
  MarkColorBox.Color := TAlphaColor(AAppearance.MarkColor);
  CursorColorBox.Color := TAlphaColor(AAppearance.CursorColor);
  CursorInactiveColorBox.Color := TAlphaColor(AAppearance.CursorInactiveColor);
  CursorBorderColorBox.Color := TAlphaColor(AAppearance.CursorBorderColor);
  CursorInactiveBorderColorBox.Color :=
    TAlphaColor(AAppearance.CursorInactiveBorderColor);
  CursorBorderWidthBox.Value := AAppearance.CursorBorderWidth;
  SelectedColorBox.Color := TAlphaColor(AAppearance.SelectedTextColor);
  SelectedBoldCheck.IsChecked := AAppearance.SelectedTextBold;
  HeaderColorBox.Color := TAlphaColor(AAppearance.HeaderActiveColor);
  ApplyDialogFont(Self);
  ApplyLightText(Self);
end;

function TColorSettingsForm.TryAppearance(out AAppearance: TFilePanelAppearance): Boolean;
var
  Width: Integer;
begin
  AAppearance := FAppearance;
  AAppearance.MarkColor := Cardinal(MarkColorBox.Color);
  AAppearance.CursorColor := Cardinal(CursorColorBox.Color);
  AAppearance.CursorInactiveColor := Cardinal(CursorInactiveColorBox.Color);
  AAppearance.CursorBorderColor := Cardinal(CursorBorderColorBox.Color);
  AAppearance.CursorInactiveBorderColor :=
    Cardinal(CursorInactiveBorderColorBox.Color);
  Width := Round(CursorBorderWidthBox.Value);
  if Width < 0 then
    Width := 0
  else if Width > 8 then
    Width := 8;
  AAppearance.CursorBorderWidth := Width;
  AAppearance.SelectedTextColor := Cardinal(SelectedColorBox.Color);
  AAppearance.HeaderActiveColor := Cardinal(HeaderColorBox.Color);
  AAppearance.SelectedTextBold := SelectedBoldCheck.IsChecked;
  Result := True;
end;

end.
