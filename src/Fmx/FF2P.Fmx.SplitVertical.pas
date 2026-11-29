unit FF2P.Fmx.SplitVertical;

interface

uses
  System.Classes,
  FMX.Types,
  FMX.Controls,
  FMX.Forms,
  FMX.Layouts,
  FMX.StdCtrls,
  FMX.Objects,
  FF2P.Presentation.Skin;

type
  TSplitVerticalFrame = class(TFrame)
    FirstSlot: TLayout;
    Divider: TSplitter;
    DividerLine: TRectangle;
    SecondSlot: TLayout;
  private
    FScrollReserve: Single;
  public
    procedure SetScrollReserve(AReserve: Single);
  end;

implementation

{$R *.fmx}

procedure TSplitVerticalFrame.SetScrollReserve(AReserve: Single);
var
  Height: Single;
begin
  if FScrollReserve = AReserve then
    Exit;
  Height := AdjustStripHeight(FirstSlot.Height, FScrollReserve, AReserve);
  FScrollReserve := AReserve;
  FirstSlot.Height := Height;
end;

end.
