unit FF2P.Fmx.SettingsNavGroup;

interface

uses
  System.Classes,
  FMX.Types,
  FMX.Controls,
  FMX.Forms,
  FMX.Objects,
  FMX.StdCtrls;

type
  TSettingsNavGroup = class(TFrame)
    CaptionLabel: TLabel;
    Divider: TRectangle;
  public
    procedure ShowGroup(const ATitle: string);
    procedure ApplyTheme;
  end;

implementation

{$R *.fmx}

uses
  System.UITypes,
  FF2P.Presentation.Theme;

procedure TSettingsNavGroup.ShowGroup(const ATitle: string);
begin
  CaptionLabel.Text := ATitle;
  ApplyTheme;
end;

procedure TSettingsNavGroup.ApplyTheme;
begin
  if AppThemeMode = atmDark then
  begin
    CaptionLabel.TextSettings.FontColor := AppTheme.SidebarMuted;
    Divider.Fill.Color := AppTheme.Border;
  end
  else
  begin
    CaptionLabel.TextSettings.FontColor := TAlphaColor($FF8FAAD4);
    Divider.Fill.Color := TAlphaColor($FF2C3F61);
  end;
end;

end.
