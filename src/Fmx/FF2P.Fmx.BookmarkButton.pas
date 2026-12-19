unit FF2P.Fmx.BookmarkButton;

interface

uses
  System.Classes,
  System.UITypes,
  FMX.Types,
  FMX.Forms,
  FMX.StdCtrls,
  FMX.Effects,
  FMX.Objects,
  FMX.Graphics;

type
  TBookmarkButtonFrame = class(TFrame)
    Button: TRectangle;
    Icon: TImage;
    Caption: TLabel;
    Glow: TGlowEffect;
  private
    procedure ActivateKey(Sender: TObject; var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
  public
    constructor Create(AOwner: TComponent); override;
    procedure ApplyTheme;
    procedure ShowOutline(AVisible: Boolean);
    procedure ShowHover(AHovered: Boolean);
  end;

implementation

uses
  FF2P.Presentation.Theme;

{$R *.fmx}

constructor TBookmarkButtonFrame.Create(AOwner: TComponent);
begin
  inherited;
  Button.CanFocus := True;
  Button.TabStop := True;
  Button.OnKeyDown := ActivateKey;
end;

procedure TBookmarkButtonFrame.ApplyTheme;
begin
  Caption.TextSettings.FontColor := AppTheme.TextPrimary;
  Button.Stroke.Color := AppTheme.Accent;
end;

procedure TBookmarkButtonFrame.ActivateKey(Sender: TObject; var Key: Word; var KeyChar: WideChar;
  Shift: TShiftState);
begin
  if ((Key = vkReturn) or (Key = vkSpace)) and Assigned(Button.OnClick) then
  begin
    Button.OnClick(Button);
    Key := 0;
    KeyChar := #0;
  end;
end;

procedure TBookmarkButtonFrame.ShowOutline(AVisible: Boolean);
const
  Kind: array[Boolean] of TBrushKind = (TBrushKind.None, TBrushKind.Solid);
begin
  Button.Stroke.Kind := Kind[AVisible];
end;

procedure TBookmarkButtonFrame.ShowHover(AHovered: Boolean);
const
  Kind: array[Boolean] of TBrushKind = (TBrushKind.None, TBrushKind.Solid);
begin
  Button.Fill.Kind := Kind[AHovered];
  if AHovered then
    Button.Fill.Color := AppTheme.HoverSurface;
  Glow.Enabled := AHovered;
end;

end.
