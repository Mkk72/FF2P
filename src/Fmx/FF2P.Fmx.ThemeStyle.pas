unit FF2P.Fmx.ThemeStyle;

interface

function ApplyDarkFMXStyle: Boolean;
procedure ApplyLightFMXStyle;

implementation

uses
  System.SysUtils,
  System.IOUtils,
  FMX.Styles;

function ApplyDarkFMXStyle: Boolean;
const
  StyleNames: array[0..2] of string = ('Windows10Dark', 'Win10ModernDark', 'Dark');
var
  Index: Integer;
  FileName: string;
begin
  for Index := 0 to High(StyleNames) do
    if TStyleManager.TrySetStyleFromResource(StyleNames[Index]) then
      Exit(True);
  FileName := TPath.Combine(TPath.Combine(ExtractFilePath(ParamStr(0)), 'Styles'),
    'PolarDark.style');
  if TFile.Exists(FileName) then
  try
    Result := TStyleManager.SetStyleFromFile(FileName);
    Exit;
  except
    Result := False;
    Exit;
  end;
  Result := False;
end;

procedure ApplyLightFMXStyle;
const
  StyleNames: array[0..2] of string = ('Windows10', 'Windows', 'Light');
var
  Index: Integer;
begin
  for Index := 0 to High(StyleNames) do
    if TStyleManager.TrySetStyleFromResource(StyleNames[Index]) then
      Exit;
  TStyleManager.SetStyle(nil);
end;

end.
