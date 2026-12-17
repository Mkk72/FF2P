unit FF2P.Fmx.BookmarkMenu;

interface

uses
  System.Classes,
  FMX.Types,
  FMX.Forms,
  FMX.Layouts,
  FMX.Objects,
  FMX.Effects;

type
  TBookmarkMenuFrame = class(TFrame)
    Card: TRectangle;
    PanelGlow: TGlowEffect;
    Scroll: TVertScrollBox;
    Items: TFlowLayout;
    InsertLine: TRectangle;
  end;

implementation

{$R *.fmx}

end.
