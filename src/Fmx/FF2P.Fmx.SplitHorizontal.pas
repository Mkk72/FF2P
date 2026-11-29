unit FF2P.Fmx.SplitHorizontal;

interface

uses
  System.Classes,
  FMX.Types,
  FMX.Controls,
  FMX.Forms,
  FMX.Layouts,
  FMX.StdCtrls,
  FMX.Objects;

type
  TSplitHorizontalFrame = class(TFrame)
    FirstSlot: TLayout;
    Divider: TSplitter;
    DividerLine: TRectangle;
    SecondSlot: TLayout;
  end;

implementation

{$R *.fmx}

end.
