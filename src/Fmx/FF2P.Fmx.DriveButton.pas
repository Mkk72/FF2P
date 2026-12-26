unit FF2P.Fmx.DriveButton;

interface

uses
  System.Classes,
  FMX.Types,
  FMX.Forms,
  FMX.StdCtrls,
  FMX.Layouts,
  FMX.Objects;

type
  TDriveButtonFrame = class(TFrame)
    ChooseDrive: TSpeedButton;
    DriveContent: TLayout;
    DriveIcon: TImage;
    DriveCaption: TLabel;
  end;

implementation

{$R *.fmx}

end.
