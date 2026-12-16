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
  end;

implementation

{$R *.fmx}

procedure TSettingsNavGroup.ShowGroup(const ATitle: string);
begin
  CaptionLabel.Text := ATitle;
end;

end.
