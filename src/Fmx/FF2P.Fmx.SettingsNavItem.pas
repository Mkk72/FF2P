unit FF2P.Fmx.SettingsNavItem;

interface

uses
  System.Classes,
  System.UITypes,
  FMX.Types,
  FMX.Controls,
  FMX.Forms,
  FMX.Objects,
  FMX.StdCtrls;

type
  TSettingsNavItem = class(TFrame)
    Card: TRectangle;
    CaptionLabel: TLabel;
    procedure ItemMouseEnter(Sender: TObject);
    procedure ItemMouseLeave(Sender: TObject);
  private
    FActive, FHovered: Boolean;
    procedure ApplyState;
  public
    procedure ShowItem(const ATitle: string; AActive: Boolean);
    procedure SetActive(AActive: Boolean);
    procedure ApplyTheme;
    function IsActive: Boolean;
    function Title: string;
  end;

implementation

{$R *.fmx}

uses
  FF2P.Presentation.Theme;

const
  NavFillColor = TAlphaColor($FFF4F7FC);
  NavHoverColor = TAlphaColor($FFE4EDFA);
  NavActiveColor = TAlphaColor($FF2F6BFF);
  NavTextColor = TAlphaColor($FF1F2D48);
  NavActiveTextColor = TAlphaColor($FFFFFFFF);

procedure TSettingsNavItem.ShowItem(const ATitle: string; AActive: Boolean);
begin
  CaptionLabel.Text := ATitle;
  FHovered := False;
  FActive := AActive;
  ApplyState;
end;

procedure TSettingsNavItem.SetActive(AActive: Boolean);
begin
  if FActive = AActive then
    Exit;
  FActive := AActive;
  ApplyState;
end;

function TSettingsNavItem.IsActive: Boolean;
begin
  Result := FActive;
end;

function TSettingsNavItem.Title: string;
begin
  Result := CaptionLabel.Text;
end;

procedure TSettingsNavItem.ApplyState;
begin
  if AppThemeMode = atmDark then
  begin
    if FActive then
    begin
      Card.Fill.Color := AppTheme.ActiveAccent;
      CaptionLabel.TextSettings.FontColor := TAlphaColor($FFFFFFFF);
      Exit;
    end;
    if FHovered then
      Card.Fill.Color := AppTheme.HoverSurface
    else
      Card.Fill.Color := AppTheme.Surface;
    CaptionLabel.TextSettings.FontColor := AppTheme.TextPrimary;
    Exit;
  end;
  if FActive then
  begin
    Card.Fill.Color := NavActiveColor;
    CaptionLabel.TextSettings.FontColor := NavActiveTextColor;
    Exit;
  end;
  if FHovered then
    Card.Fill.Color := NavHoverColor
  else
    Card.Fill.Color := NavFillColor;
  CaptionLabel.TextSettings.FontColor := NavTextColor;
end;

procedure TSettingsNavItem.ApplyTheme;
begin
  ApplyState;
end;

procedure TSettingsNavItem.ItemMouseEnter(Sender: TObject);
begin
  FHovered := True;
  ApplyState;
end;

procedure TSettingsNavItem.ItemMouseLeave(Sender: TObject);
begin
  FHovered := False;
  ApplyState;
end;

end.
