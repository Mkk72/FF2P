unit FF2P.Presentation.Drives;

interface

uses
  FF2P.Core.FilePorts,
  FF2P.Core.Operations,
  FF2P.Presentation.Skin;

type
  IDriveBarView = interface
    procedure ShowDrives(const ATitles: TArray<string>);
    procedure ShowDriveStatus(const AMessage: string);
  end;

  TDriveBarPresenter = class
  private
    FView: IDriveBarView;
    FReader: IVolumeReader;
    FOpenLocation: TSkinOpenLocation;
    FFrameId: string;
    FVolumes: TArray<TVolumeInfo>;
  public
    constructor Create(const AFrameId: string; const AView: IDriveBarView;
      const AReader: IVolumeReader; const AOpenLocation: TSkinOpenLocation);
    procedure Refresh;
    procedure OpenDrive(AIndex: Integer);
  end;

function DriveButtonsWidth(AButtonWidth: Single; ACount: Integer): Single;

implementation

function DriveButtonsWidth(AButtonWidth: Single; ACount: Integer): Single;
begin
  Result := AButtonWidth * ACount;
end;

constructor TDriveBarPresenter.Create(const AFrameId: string; const AView: IDriveBarView;
  const AReader: IVolumeReader; const AOpenLocation: TSkinOpenLocation);
begin
  inherited Create;
  FFrameId := AFrameId;
  FView := AView;
  FReader := AReader;
  FOpenLocation := AOpenLocation;
end;

procedure TDriveBarPresenter.Refresh;
const
  DriveSuffix: array[Boolean] of string = ('', ' (net)');
var
  Volumes: TArray<TVolumeInfo>;
  Titles: TArray<string>;
  Outcome: TOperationOutcome;
  Index: Integer;
begin
  Outcome := FReader.ListVolumes(Volumes);
  if Outcome.Status <> osSucceeded then
  begin
    FView.ShowDriveStatus(Outcome.MessageText);
    Exit;
  end;
  FVolumes := Volumes;
  SetLength(Titles, Length(Volumes));
  for Index := 0 to High(Volumes) do
    Titles[Index] := Volumes[Index].Root.Path + DriveSuffix[Volumes[Index].IsNetwork];
  FView.ShowDrives(Titles);
  FView.ShowDriveStatus('');
end;

procedure TDriveBarPresenter.OpenDrive(AIndex: Integer);
begin
  if (AIndex < 0) or (AIndex >= Length(FVolumes)) then
    Exit;
  if FOpenLocation(FFrameId, FVolumes[AIndex].Root.Path) then
    FView.ShowDriveStatus('')
  else
    FView.ShowDriveStatus('No file panel is bound to this drive bar');
end;

end.
