unit FF2P.Presentation.Drives;

interface

uses
  System.Math,
  System.SysUtils,
  FF2P.Core.FilePorts,
  FF2P.Core.Operations,
  FF2P.Presentation.Skin;

type
  TDriveItem = record
    Path: string;
    IconPath: string;
    IconStock: Integer;
    Title: string;
    IsNetwork: Boolean;
  end;

  IDriveBarView = interface
    procedure ShowDrives(const AItems: TArray<TDriveItem>);
    procedure ShowDriveStatus(const AMessage: string);
  end;

  TDriveBarPresenter = class
  private
    FView: IDriveBarView;
    FReader: IVolumeReader;
    FOpenLocation: TSkinOpenLocation;
    FFrameId: string;
    FItems: TArray<TDriveItem>;
  public
    constructor Create(const AFrameId: string; const AView: IDriveBarView;
      const AReader: IVolumeReader; const AOpenLocation: TSkinOpenLocation);
    destructor Destroy; override;
    procedure Refresh;
    procedure RefreshIfChanged;
    procedure OpenDrive(AIndex: Integer);
  end;

function DriveTitle(const ARootPath: string; AIsNetwork: Boolean): string;
function DriveButtonWidth(ATextWidth, ALabelPadding, AControlMargin: Single): Single;
function DriveButtonsSpan(const AWidths: TArray<Single>): Single;
function NetworkDriveItem: TDriveItem;
procedure RefreshDriveBars;

implementation

uses
  System.Generics.Collections;

var
  DriveBars: TArray<TDriveBarPresenter>;

procedure RefreshDriveBars;
var
  Index: Integer;
begin
  for Index := 0 to High(DriveBars) do
    DriveBars[Index].RefreshIfChanged;
end;

constructor TDriveBarPresenter.Create(const AFrameId: string; const AView: IDriveBarView;
  const AReader: IVolumeReader; const AOpenLocation: TSkinOpenLocation);
begin
  inherited Create;
  FFrameId := AFrameId;
  FView := AView;
  FReader := AReader;
  FOpenLocation := AOpenLocation;
  SetLength(DriveBars, Length(DriveBars) + 1);
  DriveBars[High(DriveBars)] := Self;
end;

destructor TDriveBarPresenter.Destroy;
var
  Index: Integer;
begin
  for Index := 0 to High(DriveBars) do
    if DriveBars[Index] = Self then
    begin
      DriveBars[Index] := DriveBars[High(DriveBars)];
      SetLength(DriveBars, Length(DriveBars) - 1);
      Break;
    end;
  inherited;
end;

const
  NetworkSuffix = ' (net)';
  NetworkRoot = '\\';
  NetworkStockIcon = 9;

function DriveTitle(const ARootPath: string; AIsNetwork: Boolean): string;
begin
  Result := ARootPath;
  if (Length(Result) > 1) and (Result[Length(Result)] = '\') then
    Delete(Result, Length(Result), 1);
  if AIsNetwork then
    Result := Result + NetworkSuffix;
end;

function DriveButtonWidth(ATextWidth, ALabelPadding, AControlMargin: Single): Single;
begin
  Result := Ceil(ATextWidth) + 2 * (ALabelPadding + AControlMargin);
end;

function DriveButtonsSpan(const AWidths: TArray<Single>): Single;
var
  Width: Single;
begin
  Result := 0;
  for Width in AWidths do
    Result := Result + Width;
end;

function NetworkDriveItem: TDriveItem;
begin
  Result.Path := NetworkRoot;
  Result.IconPath := '';
  Result.IconStock := NetworkStockIcon;
  Result.Title := '\';
  Result.IsNetwork := True;
end;

procedure TDriveBarPresenter.Refresh;
var
  Volumes: TArray<TVolumeInfo>;
  Items: TArray<TDriveItem>;
  Outcome: TOperationOutcome;
  Index: Integer;
begin
  Outcome := FReader.ListVolumes(Volumes);
  if Outcome.Status <> osSucceeded then
  begin
    FView.ShowDriveStatus(Outcome.MessageText);
    Exit;
  end;
  SetLength(Items, Length(Volumes) + 1);
  for Index := 0 to High(Volumes) do
  begin
    Items[Index].Path := Volumes[Index].Root.Path;
    Items[Index].IconPath := '';
    Items[Index].IconStock := 0;
    Items[Index].Title := DriveTitle(Volumes[Index].Root.Path, Volumes[Index].IsNetwork);
    Items[Index].IsNetwork := Volumes[Index].IsNetwork;
    if Volumes[Index].Removable then
      Items[Index].IconStock := 7
    else
      Items[Index].IconStock := 0;
  end;
  Items[High(Items)] := NetworkDriveItem;
  FItems := Items;
  FView.ShowDrives(FItems);
  FView.ShowDriveStatus('');
end;

procedure TDriveBarPresenter.RefreshIfChanged;
var
  Volumes: TArray<TVolumeInfo>;
  Outcome: TOperationOutcome;
  Index: Integer;
  Same: Boolean;
begin
  Outcome := FReader.ListVolumes(Volumes);
  if Outcome.Status <> osSucceeded then
    Exit;
  Same := Length(FItems) = Length(Volumes) + 1;
  if Same then
    for Index := 0 to High(Volumes) do
      if not SameText(FItems[Index].Path, Volumes[Index].Root.Path) or
        (FItems[Index].IsNetwork <> Volumes[Index].IsNetwork) then
      begin
        Same := False;
        Break;
      end;
  if Same then
    Exit;
  Refresh;
end;

procedure TDriveBarPresenter.OpenDrive(AIndex: Integer);
begin
  if (AIndex < 0) or (AIndex >= Length(FItems)) then
    Exit;
  if FOpenLocation(FFrameId, FItems[AIndex].Path) then
    FView.ShowDriveStatus('')
  else
    FView.ShowDriveStatus('No file panel is bound to this drive bar');
end;

end.
