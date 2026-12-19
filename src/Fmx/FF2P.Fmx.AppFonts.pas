unit FF2P.Fmx.AppFonts;

interface

uses
  System.Classes,
  System.SysUtils,
  System.Math,
  System.Types,
  System.Rtti,
  System.UITypes,
  FMX.Types,
  FMX.Graphics,
  FMX.Controls,
  FMX.Forms,
  FMX.Grid,
  FMX.Menus,
  Winapi.CommDlg,
  Winapi.Windows,
  FF2P.Presentation.Fonts,
  FF2P.Presentation.Theme;

procedure SetCurrentUiFonts(const ASettings: TUiFontSettings);
function GetCurrentUiFonts: TUiFontSettings;
procedure ApplyMainWindowFont(ARoot: TFmxObject);
procedure ApplyDialogFont(AForm: TCommonCustomForm);
procedure ApplyDialogGeometry(AForm: TCommonCustomForm;
  const AFonts: TUiFontSettings);
procedure ApplyDialogFontsToOpenForms(AMainForm: TCommonCustomForm);
procedure ApplyGridFont(AGrid: TStringGrid; const ASpec: TFontSpec);
procedure ApplyFontToControlTree(ARoot: TFmxObject; const ASpec: TFontSpec;
  APreserveLarge: Boolean = True);
function PickUiFont(const ACurrent: TFontSpec; out ASelected: TFontSpec): Boolean;

implementation

type
  TUiFontsHolder = class
  public
    class var Settings: TUiFontSettings;
    class var Loaded: Boolean;
  end;

procedure SetCurrentUiFonts(const ASettings: TUiFontSettings);
begin
  TUiFontsHolder.Settings := ASettings;
  TUiFontsHolder.Loaded := True;
end;

function GetCurrentUiFonts: TUiFontSettings;
begin
  if not TUiFontsHolder.Loaded then
  begin
    TUiFontsHolder.Settings := DefaultUiFontSettings;
    TUiFontsHolder.Loaded := True;
  end;
  Result := TUiFontsHolder.Settings;
end;

function TextSettingsObject(AObject: TObject): TObject;
var
  Context: TRttiContext;
  Prop: TRttiProperty;
  Value: TValue;
begin
  Result := nil;
  if not Assigned(AObject) then
    Exit;
  Prop := Context.GetType(AObject.ClassType).GetProperty('TextSettings');
  if not Assigned(Prop) then
    Exit;
  Value := Prop.GetValue(AObject);
  if Value.IsObject then
    Result := Value.AsObject;
end;

function FontObject(AObject: TObject): TFont;
var
  TextSettings: TObject;
  Context: TRttiContext;
  Prop: TRttiProperty;
  Value: TValue;
begin
  Result := nil;
  if AObject is TTextControl then
  begin
    Result := TTextControl(AObject).TextSettings.Font;
    Exit;
  end;
  if AObject is TStringGrid then
  begin
    Result := TStringGrid(AObject).TextSettings.Font;
    Exit;
  end;
  if AObject is TMenuItem then
  begin
    Result := TMenuItem(AObject).Font;
    Exit;
  end;
  TextSettings := TextSettingsObject(AObject);
  if not Assigned(TextSettings) then
    Exit;
  Prop := Context.GetType(TextSettings.ClassType).GetProperty('Font');
  if not Assigned(Prop) then
    Exit;
  Value := Prop.GetValue(TextSettings);
  if Value.IsObject then
    Result := TFont(Value.AsObject);
end;

function IsIconFont(const AFont: TFont): Boolean;
begin
  Result := SameText(AFont.Family, 'Segoe MDL2 Assets') or
    SameText(AFont.Family, 'Segoe Fluent Icons') or
    SameText(AFont.Family, 'Segoe UI Symbol');
end;

procedure ApplyFontToObject(AObject: TObject; const ASpec: TFontSpec;
  APreserveLarge: Boolean);
var
  Font: TFont;
  Large: Boolean;
  PreserveBold: Boolean;
begin
  if not Assigned(AObject) or (ASpec.Name = '') or (ASpec.Size <= 0) then
    Exit;
  if AObject is TTextControl then
    TTextControl(AObject).StyledSettings :=
      TTextControl(AObject).StyledSettings -
      [TStyledSetting.Family, TStyledSetting.Style, TStyledSetting.Size];
  Font := FontObject(AObject);
  if not Assigned(Font) or IsIconFont(Font) then
    Exit;
  Large := APreserveLarge and (Font.Size > 16);
  PreserveBold := APreserveLarge and (TFontStyle.fsBold in Font.Style) and
    (AObject is TTextControl) and
    (TTextControl(AObject).TextSettings.FontColor = AppTheme.Accent);
  Font.Family := ASpec.Name;
  if ASpec.Color <> 0 then
  begin
    if AObject is TTextControl then
    begin
      TTextControl(AObject).StyledSettings :=
        TTextControl(AObject).StyledSettings - [TStyledSetting.FontColor];
      TTextControl(AObject).TextSettings.FontColor := ASpec.Color;
    end
    else if AObject is TMenuItem then
      TMenuItem(AObject).FontColor := ASpec.Color
    else if AObject is TStringGrid then
      TStringGrid(AObject).TextSettings.FontColor := ASpec.Color;
  end;
  if Large then
    Exit;
  Font.Size := ASpec.Size;
  if not PreserveBold then
  begin
    if ASpec.Bold then
      Font.Style := Font.Style + [TFontStyle.fsBold]
    else
      Font.Style := Font.Style - [TFontStyle.fsBold];
  end;
  if ASpec.Italic then
    Font.Style := Font.Style + [TFontStyle.fsItalic]
  else
    Font.Style := Font.Style - [TFontStyle.fsItalic];
end;

procedure ApplyMenuItemFont(AItem: TMenuItem; const ASpec: TFontSpec;
  APreserveLarge: Boolean);
var
  Index: Integer;
begin
  if not Assigned(AItem) then
    Exit;
  ApplyFontToObject(AItem, ASpec, APreserveLarge);
  for Index := 0 to AItem.ItemsCount - 1 do
    ApplyMenuItemFont(AItem.Items[Index], ASpec, APreserveLarge);
end;

procedure RecalcMenuBar(AMenu: TMenuBar);
var
  Index: Integer;
  Item: TMenuItem;
  Size: TPointF;
  MaxHeight: Single;
begin
  MaxHeight := 0;
  for Index := 0 to AMenu.ItemsCount - 1 do
  begin
    Item := AMenu.Items[Index];
    Size := Item.CalcRenderSize;
    if Size.X > 0 then
      Item.Width := Ceil(Size.X);
    if Size.Y > MaxHeight then
      MaxHeight := Size.Y;
  end;
  if (MaxHeight > 0) and (MaxHeight + 4 > AMenu.Height) then
    AMenu.Height := Ceil(MaxHeight + 4);
end;

procedure ApplyFontTree(AObject: TFmxObject; const ASpec: TFontSpec;
  APreserveLarge: Boolean);
var
  Index: Integer;
begin
  if not Assigned(AObject) then
    Exit;
  if (AObject is TControl) and (TControl(AObject).Tag = 7777) then
    Exit;
  if AObject is TMenuBar then
  begin
    for Index := 0 to TMenuBar(AObject).ItemsCount - 1 do
      ApplyMenuItemFont(TMenuBar(AObject).Items[Index], ASpec, APreserveLarge);
    RecalcMenuBar(TMenuBar(AObject));
  end;
  if AObject is TMenuItem then
    ApplyFontToObject(AObject, ASpec, APreserveLarge);
  if AObject is TControl then
    ApplyFontToObject(AObject, ASpec, APreserveLarge);
  for Index := 0 to AObject.ChildrenCount - 1 do
    ApplyFontTree(AObject.Children[Index], ASpec, APreserveLarge);
end;

procedure ApplyMainWindowFont(ARoot: TFmxObject);
begin
  if not Assigned(ARoot) then
    Exit;
  ApplyFontTree(ARoot, GetCurrentUiFonts.Main, True);
end;

procedure ApplyFontToControlTree(ARoot: TFmxObject; const ASpec: TFontSpec;
  APreserveLarge: Boolean);
begin
  if not Assigned(ARoot) then
    Exit;
  ApplyFontTree(ARoot, ASpec, APreserveLarge);
end;

procedure ApplyDialogFont(AForm: TCommonCustomForm);
var
  Fonts: TUiFontSettings;
  DialogFont: TFontSpec;
  Scale: Single;
begin
  if not Assigned(AForm) then
    Exit;
  Fonts := GetCurrentUiFonts;
  DialogFont := Fonts.Dialog;
  if Fonts.UseDpi and (Fonts.Dpi > 0) then
  begin
    Scale := Fonts.Dpi / 96.0;
    DialogFont.Size := Round(DialogFont.Size * Scale);
  end;
  ApplyFontTree(AForm, DialogFont, True);
  ApplyDialogGeometry(AForm, Fonts);
end;

procedure ApplyDialogGeometry(AForm: TCommonCustomForm;
  const AFonts: TUiFontSettings);
var
  TargetScale, PreviousScale: Single;
  TagValue: NativeInt;
begin
  if not Assigned(AForm) or (AForm.ClientWidth <= 0) or (AForm.ClientHeight <= 0) then
    Exit;
  if AFonts.FitDialogs then
  begin
    TargetScale := AFonts.Dialog.Size;
    if AFonts.UseDpi and (AFonts.Dpi > 0) then
      TargetScale := TargetScale * AFonts.Dpi / 96.0;
    TargetScale := TargetScale / 8.0;
  end
  else
    TargetScale := 1.0;
  if TargetScale < 0.5 then
    TargetScale := 0.5
  else if TargetScale > 4.0 then
    TargetScale := 4.0;
  TagValue := AForm.Tag;
  if (TagValue >= 100) and (TagValue <= 10000) then
    PreviousScale := TagValue / 1000.0
  else
    PreviousScale := 1.0;
  if Abs(TargetScale - PreviousScale) < 0.001 then
    Exit;
  AForm.ClientWidth := Max(1, Round(AForm.ClientWidth / PreviousScale * TargetScale));
  AForm.ClientHeight := Max(1, Round(AForm.ClientHeight / PreviousScale * TargetScale));
  AForm.Tag := Round(TargetScale * 1000);
end;

procedure ApplyDialogFontsToOpenForms(AMainForm: TCommonCustomForm);
var
  Index: Integer;
begin
  for Index := 0 to Screen.FormCount - 1 do
    if Screen.Forms[Index] <> AMainForm then
      ApplyDialogFont(Screen.Forms[Index]);
end;

procedure ApplyGridFont(AGrid: TStringGrid; const ASpec: TFontSpec);
begin
  if not Assigned(AGrid) or (ASpec.Name = '') or (ASpec.Size <= 0) then
    Exit;
  AGrid.TextSettings.Font.Family := ASpec.Name;
  AGrid.TextSettings.Font.Size := ASpec.Size;
  if ASpec.Bold then
    AGrid.TextSettings.Font.Style := AGrid.TextSettings.Font.Style +
      [TFontStyle.fsBold]
  else
    AGrid.TextSettings.Font.Style := AGrid.TextSettings.Font.Style -
      [TFontStyle.fsBold];
  if ASpec.Italic then
    AGrid.TextSettings.Font.Style := AGrid.TextSettings.Font.Style +
      [TFontStyle.fsItalic]
  else
    AGrid.TextSettings.Font.Style := AGrid.TextSettings.Font.Style -
      [TFontStyle.fsItalic];
  AGrid.TextSettings.FontColor := TAlphaColors.Null;
  AGrid.Repaint;
end;

function AlphaToColorRef(AColor: Cardinal): COLORREF;
begin
  if AColor = 0 then
    Result := 0
  else
    Result := COLORREF(((AColor and $FF) shl 16) or
      (((AColor shr 8) and $FF) shl 8) or ((AColor shr 16) and $FF));
end;

function ColorRefToAlpha(AColor: COLORREF): Cardinal;
begin
  Result := $FF000000 or (Cardinal(AColor and $FF) shl 16) or
    (Cardinal((AColor shr 8) and $FF) shl 8) or
    Cardinal((AColor shr 16) and $FF);
end;

function PickUiFont(const ACurrent: TFontSpec; out ASelected: TFontSpec): Boolean;
var
  LogFont: TLogFont;
  Choose: TChooseFont;
  DC: HDC;
  PixelsPerInch: Integer;
begin
  ASelected := ACurrent;
  PixelsPerInch := 96;
  DC := GetDC(0);
  if DC <> 0 then
  try
    if GetDeviceCaps(DC, LOGPIXELSY) > 0 then
      PixelsPerInch := GetDeviceCaps(DC, LOGPIXELSY);
  finally
    ReleaseDC(0, DC);
  end;
  FillChar(LogFont, SizeOf(LogFont), 0);
  LogFont.lfHeight := -MulDiv(ACurrent.Size, PixelsPerInch, 72);
  if ACurrent.Bold then
    LogFont.lfWeight := FW_BOLD
  else
    LogFont.lfWeight := FW_NORMAL;
  if ACurrent.Italic then
    LogFont.lfItalic := 1;
  LogFont.lfCharSet := DEFAULT_CHARSET;
  LogFont.lfQuality := DEFAULT_QUALITY;
  StrPLCopy(LogFont.lfFaceName, ACurrent.Name, LF_FACESIZE - 1);
  FillChar(Choose, SizeOf(Choose), 0);
  Choose.lStructSize := SizeOf(Choose);
  Choose.hwndOwner := GetActiveWindow;
  Choose.lpLogFont := @LogFont;
  Choose.rgbColors := AlphaToColorRef(ACurrent.Color);
  Choose.Flags := CF_SCREENFONTS or CF_INITTOLOGFONTSTRUCT;
  Result := ChooseFont(Choose);
  if not Result then
    Exit;
  ASelected.Name := LogFont.lfFaceName;
  ASelected.Size := MulDiv(-LogFont.lfHeight, 72, PixelsPerInch);
  if ASelected.Size < 6 then
    ASelected.Size := 6
  else if ASelected.Size > 72 then
    ASelected.Size := 72;
  ASelected.Bold := LogFont.lfWeight >= FW_BOLD;
  ASelected.Italic := LogFont.lfItalic <> 0;
  if (ACurrent.Color = 0) and (Choose.rgbColors = 0) then
    ASelected.Color := 0
  else
    ASelected.Color := ColorRefToAlpha(Choose.rgbColors);
end;

end.
