unit FF2P.Fmx.ToolbarTile;

interface

uses
  System.Classes, FMX.Types, FMX.Controls, FMX.Forms, FMX.Objects, FMX.StdCtrls,
  FF2P.Presentation.Toolbar;

type
  TToolbarTile = class(TFrame)
    SystemButton: TButton;
    Border: TRectangle;
    Icon: TImage;
    CaptionLabel, GlyphLabel: TLabel;
  public
    procedure ShowItem(const AItem: TToolbarItem; const AStyle: TToolbarAppearance);
  end;

implementation

uses FF2P.Fmx.ToolbarIcons;

{$R *.fmx}

procedure TToolbarTile.ShowItem(const AItem: TToolbarItem; const AStyle: TToolbarAppearance);
begin
  SystemButton.Visible := not AStyle.Flat and AStyle.SystemStyle;
  Border.Visible := not AStyle.Flat and not AStyle.SystemStyle;
  Icon.Visible := LoadToolbarIcon(AItem.Icon, Icon.Bitmap);
  Icon.Height := AStyle.DisplaySize;
  GlyphLabel.Visible := not Icon.Visible;
  GlyphLabel.Height := AStyle.DisplaySize;
  GlyphLabel.Text := '';
  if IsToolbarGlyph(AItem.Icon) then
    GlyphLabel.Text := AItem.Icon;
  CaptionLabel.Text := AItem.Caption;
  Realign;
end;

end.
