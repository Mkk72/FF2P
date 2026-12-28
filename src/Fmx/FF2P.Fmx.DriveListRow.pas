unit FF2P.Fmx.DriveListRow;

interface

uses
  System.Classes,
  System.UITypes,
  FMX.Types,
  FMX.Controls,
  FMX.Controls.Presentation,
  FMX.Forms,
  FMX.Objects,
  FMX.StdCtrls,
  FF2P.Presentation.DriveList;

type
  TDriveListRowFrame = class(TFrame)
    Surface: TRectangle;
    DriveIcon: TImage;
    KeyLabel: TLabel;
    Divider: TRectangle;
    TitleLabel: TLabel;
  private
    FSelected: Boolean;
  public
    procedure ShowEntry(const AEntry: TDriveListEntry);
    procedure SetSelected(const ASelected: Boolean);
  end;

implementation

uses
  FF2P.Fmx.DriveIcons,
  FF2P.Fmx.ToolbarIcons;

{$R *.fmx}

const
  RowBackground = $FFFFFFFF;
  RowSelectedBackground = $FF2563EB;
  RowText = $FF1F2937;
  RowSelectedText = $FFFFFFFF;
  RowDivider = $FFC7CED8;
  RowSelectedDivider = $FF93C5FD;

procedure TDriveListRowFrame.ShowEntry(const AEntry: TDriveListEntry);
var
  HasIcon: Boolean;
begin
  KeyLabel.Text := AEntry.Key;
  TitleLabel.Text := AEntry.Title;
  HasIcon := (AEntry.IconAsset <> '') and
    LoadDriveAsset(AEntry.IconAsset, DriveIcon.Bitmap);
  if (not HasIcon) and (AEntry.IconStock <> 0) then
    HasIcon := LoadStockIcon(AEntry.IconStock, DriveIcon.Bitmap);
  DriveIcon.Visible := HasIcon;
end;

procedure TDriveListRowFrame.SetSelected(const ASelected: Boolean);
begin
  if FSelected = ASelected then
    Exit;
  FSelected := ASelected;
  if ASelected then
  begin
    Surface.Fill.Color := RowSelectedBackground;
    KeyLabel.TextSettings.FontColor := RowSelectedText;
    TitleLabel.TextSettings.FontColor := RowSelectedText;
    Divider.Fill.Color := RowSelectedDivider;
  end
  else
  begin
    Surface.Fill.Color := RowBackground;
    KeyLabel.TextSettings.FontColor := RowText;
    TitleLabel.TextSettings.FontColor := RowText;
    Divider.Fill.Color := RowDivider;
  end;
end;

end.
