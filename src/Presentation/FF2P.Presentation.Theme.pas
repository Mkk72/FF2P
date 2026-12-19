unit FF2P.Presentation.Theme;

interface

uses
  System.UITypes;

type
  TAppThemeMode = (atmLight, atmDark);

  TAppTheme = record
    Canvas, Surface, Chrome, SubtleSurface, HoverSurface: TAlphaColor;
    Border, Divider: TAlphaColor;
    TextPrimary, TextSecondary: TAlphaColor;
    Accent, ActiveAccent: TAlphaColor;
    Sidebar, SidebarMuted: TAlphaColor;
    SpaceXS, SpaceS, SpaceM, SpaceL, SpaceXL: Integer;
    FontSmall, FontBody, FontHeading: Integer;
  end;

function AppTheme: TAppTheme;
procedure SetAppThemeMode(AMode: TAppThemeMode);
function AppThemeMode: TAppThemeMode;

implementation

var
  CurrentThemeMode: TAppThemeMode = atmLight;

procedure SetAppThemeMode(AMode: TAppThemeMode);
begin
  CurrentThemeMode := AMode;
end;

function AppThemeMode: TAppThemeMode;
begin
  Result := CurrentThemeMode;
end;

function AppTheme: TAppTheme;
begin
  if CurrentThemeMode = atmDark then
  begin
    Result.Canvas := $FF111827;
    Result.Surface := $FF1F2937;
    Result.Chrome := $FF111827;
    Result.SubtleSurface := $FF1F2937;
    Result.HoverSurface := $FF334155;
    Result.Border := $FF374151;
    Result.Divider := $FF374151;
    Result.TextPrimary := $FFF9FAFB;
    Result.TextSecondary := $FFB6C2CF;
    Result.Accent := $FF60A5FA;
    Result.ActiveAccent := $FF3B82F6;
    Result.Sidebar := $FF0F172A;
    Result.SidebarMuted := $FF94A3B8;
    Result.SpaceXS := 4;
    Result.SpaceS := 8;
    Result.SpaceM := 12;
    Result.SpaceL := 16;
    Result.SpaceXL := 24;
    Result.FontSmall := 11;
    Result.FontBody := 12;
    Result.FontHeading := 13;
    Exit;
  end;
  Result.Canvas := $FFF3F5F9;
  Result.Surface := $FFFFFFFF;
  Result.Chrome := $FFEEF2F7;
  Result.SubtleSurface := $FFF4F7FC;
  Result.HoverSurface := $FFE4EDFA;
  Result.Border := $FFE1E7EF;
  Result.Divider := $FFE7ECF3;
  Result.TextPrimary := $FF1F2D48;
  Result.TextSecondary := $FF5B687A;
  Result.Accent := $FF2563EB;
  Result.ActiveAccent := $FF2F6BFF;
  Result.Sidebar := $FF17253F;
  Result.SidebarMuted := $FF8FAAD4;
  Result.SpaceXS := 4;
  Result.SpaceS := 8;
  Result.SpaceM := 12;
  Result.SpaceL := 16;
  Result.SpaceXL := 24;
  Result.FontSmall := 11;
  Result.FontBody := 12;
  Result.FontHeading := 13;
end;

end.
