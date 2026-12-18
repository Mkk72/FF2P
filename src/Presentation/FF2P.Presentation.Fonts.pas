unit FF2P.Presentation.Fonts;

interface

uses
  System.SysUtils;

type
  TFontSpec = record
    Name: string;
    Size: Integer;
    Bold: Boolean;
    Color: Cardinal;
  end;

  TUiFontSettings = record
    Panel, Main, Dialog: TFontSpec;
    UseDpi: Boolean;
    Dpi: Integer;
    FitDialogs: Boolean;
  end;

function DefaultFontSpec(const AName: string; ASize: Integer;
  ABold: Boolean = False): TFontSpec;
function DefaultUiFontSettings: TUiFontSettings;
function SameFontSpec(const ALeft, ARight: TFontSpec): Boolean;
function SameUiFontSettings(const ALeft, ARight: TUiFontSettings): Boolean;
function FontSpecText(const ASpec: TFontSpec): string;

implementation

function DefaultFontSpec(const AName: string; ASize: Integer;
  ABold: Boolean): TFontSpec;
begin
  Result.Name := AName;
  Result.Size := ASize;
  Result.Bold := ABold;
  Result.Color := 0;
end;

function DefaultUiFontSettings: TUiFontSettings;
begin
  Result.Panel := DefaultFontSpec('Microsoft Sans Serif', 8, True);
  Result.Main := DefaultFontSpec('Microsoft Sans Serif', 8, True);
  Result.Dialog := DefaultFontSpec('Microsoft Sans Serif', 8);
  Result.UseDpi := False;
  Result.Dpi := 96;
  Result.FitDialogs := True;
end;

function SameFontSpec(const ALeft, ARight: TFontSpec): Boolean;
begin
  Result := SameText(ALeft.Name, ARight.Name) and (ALeft.Size = ARight.Size) and
    (ALeft.Bold = ARight.Bold) and (ALeft.Color = ARight.Color);
end;

function SameUiFontSettings(const ALeft, ARight: TUiFontSettings): Boolean;
begin
  Result := SameFontSpec(ALeft.Panel, ARight.Panel) and
    SameFontSpec(ALeft.Main, ARight.Main) and
    SameFontSpec(ALeft.Dialog, ARight.Dialog) and
    (ALeft.UseDpi = ARight.UseDpi) and (ALeft.Dpi = ARight.Dpi) and
    (ALeft.FitDialogs = ARight.FitDialogs);
end;

function FontSpecText(const ASpec: TFontSpec): string;
begin
  Result := ASpec.Name + ',' + IntToStr(ASpec.Size);
  if ASpec.Bold then
    Result := Result + ',b';
end;

end.
