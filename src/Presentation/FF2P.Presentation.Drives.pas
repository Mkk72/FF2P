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

  TDrivePathProvider = reference to function(const AFrameId: string): string;
  TDriveItemProvider = reference to function: TArray<TDriveItem>;

  IDriveBarView = interface
    procedure ShowDrives(const AItems: TArray<TDriveItem>);
    procedure ShowSelectedDrive(const APath: string);
    procedure ShowDriveStatus(const AMessage: string);
  end;

  TDriveBarPresenter = class
  private
    FView: IDriveBarView;
    FReader: IVolumeReader;
    FOpenLocation: TSkinOpenLocation;
    FFrameId: string;
    FItems: TArray<TDriveItem>;
    FPathProvider: TDrivePathProvider;
    FAdditionalDrives: TDriveItemProvider;
    FSelectedPath: string;
    function BuildItems(out AItems: TArray<TDriveItem>; out AError: string): Boolean;
  public
    constructor Create(const AFrameId: string; const AView: IDriveBarView;
      const AReader: IVolumeReader; const AOpenLocation: TSkinOpenLocation;
      const APathProvider: TDrivePathProvider = nil;
      const AAdditionalDrives: TDriveItemProvider = nil);
    destructor Destroy; override;
    procedure Refresh;
    procedure RefreshIfChanged;
    procedure RefreshSelection;
    procedure OpenDrive(AIndex: Integer);
  end;

function DriveTitle(const ARootPath: string; AIsNetwork: Boolean): string;
function DriveButtonWidth(ATextWidth, ALabelPadding, AControlMargin: Single): Single;
function DriveButtonsSpan(const AWidths: TArray<Single>): Single;
function DrivePathMatches(const ADrivePath, APanelPath: string): Boolean;
function NetworkDriveItem: TDriveItem;
procedure RefreshDriveBars;
procedure RefreshDriveBarSelections;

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

procedure RefreshDriveBarSelections;
var
  Index: Integer;
begin
  for Index := 0 to High(DriveBars) do
    DriveBars[Index].RefreshSelection;
end;

constructor TDriveBarPresenter.Create(const AFrameId: string; const AView: IDriveBarView;
  const AReader: IVolumeReader; const AOpenLocation: TSkinOpenLocation;
  const APathProvider: TDrivePathProvider; const AAdditionalDrives: TDriveItemProvider);
begin
  inherited Create;
  FFrameId := AFrameId;
  FView := AView;
  FReader := AReader;
  FOpenLocation := AOpenLocation;
  FPathProvider := APathProvider;
  FAdditionalDrives := AAdditionalDrives;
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

function DrivePathMatches(const ADrivePath, APanelPath: string): Boolean;
var
  DriveRoot, PanelRoot: string;
begin
  Result := False;
  if (ADrivePath = '') or (APanelPath = '') then
    Exit;
  DriveRoot := ExtractFileDrive(ADrivePath);
  PanelRoot := ExtractFileDrive(APanelPath);
  if (DriveRoot = '') or (PanelRoot = '') then
    Exit;
  Result := SameText(IncludeTrailingPathDelimiter(DriveRoot),
    IncludeTrailingPathDelimiter(PanelRoot));
end;

function NetworkDriveItem: TDriveItem;
begin
  Result.Path := NetworkRoot;
  Result.IconPath := '';
  Result.IconStock := NetworkStockIcon;
  Result.Title := '\';
  Result.IsNetwork := True;
end;

function TDriveBarPresenter.BuildItems(out AItems: TArray<TDriveItem>;
  out AError: string): Boolean;
var
  Volumes: TArray<TVolumeInfo>;
  Outcome: TOperationOutcome;
  Index: Integer;
  Extra: TArray<TDriveItem>;
  Item: TDriveItem;
begin
  AItems := nil;
  AError := '';
  Outcome := FReader.ListVolumes(Volumes);
  if Outcome.Status <> osSucceeded then
  begin
    AError := Outcome.MessageText;
    Exit(False);
  end;
  SetLength(AItems, Length(Volumes));
  for Index := 0 to High(Volumes) do
  begin
    AItems[Index].Path := Volumes[Index].Root.Path;
    AItems[Index].IconPath := '';
    AItems[Index].IconStock := 0;
    AItems[Index].Title := DriveTitle(Volumes[Index].Root.Path, Volumes[Index].IsNetwork);
    AItems[Index].IsNetwork := Volumes[Index].IsNetwork;
    if Volumes[Index].Removable then
      AItems[Index].IconStock := 7
    else
      AItems[Index].IconStock := 0;
  end;
  if Assigned(FAdditionalDrives) then
  begin
    Extra := FAdditionalDrives();
    for Item in Extra do
      if Item.Path <> '' then
        AItems := AItems + [Item];
  end;
  AItems := AItems + [NetworkDriveItem];
  Result := True;
end;

procedure TDriveBarPresenter.Refresh;
var
  Items: TArray<TDriveItem>;
  ErrorText: string;
begin
  if not BuildItems(Items, ErrorText) then
  begin
    FView.ShowDriveStatus(ErrorText);
    Exit;
  end;
  FItems := Items;
  FView.ShowDrives(FItems);
  RefreshSelection;
  FView.ShowDriveStatus('');
end;

procedure TDriveBarPresenter.RefreshSelection;
begin
  FSelectedPath := '';
  if Assigned(FPathProvider) then
    FSelectedPath := FPathProvider(FFrameId);
  FView.ShowSelectedDrive(FSelectedPath);
end;

procedure TDriveBarPresenter.RefreshIfChanged;
var
  Items: TArray<TDriveItem>;
  ErrorText: string;
  Index: Integer;
  Same: Boolean;
begin
  if not BuildItems(Items, ErrorText) then
  begin
    RefreshSelection;
    Exit;
  end;
  Same := Length(FItems) = Length(Items);
  if Same then
    for Index := 0 to High(Items) do
      if not SameText(FItems[Index].Path, Items[Index].Path) or
        (FItems[Index].IsNetwork <> Items[Index].IsNetwork) or
        not SameText(FItems[Index].Title, Items[Index].Title) then
      begin
        Same := False;
        Break;
      end;
  if Same then
  begin
    RefreshSelection;
    Exit;
  end;
  FItems := Items;
  FView.ShowDrives(FItems);
  RefreshSelection;
  FView.ShowDriveStatus('');
end;

procedure TDriveBarPresenter.OpenDrive(AIndex: Integer);
begin
  if (AIndex < 0) or (AIndex >= Length(FItems)) then
    Exit;
  if FOpenLocation(FFrameId, FItems[AIndex].Path) then
  begin
    FView.ShowDriveStatus('');
    RefreshSelection;
  end
  else
    FView.ShowDriveStatus('No file panel is bound to this drive bar');
end;

end.
