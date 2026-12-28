unit FF2P.Fmx.DriveIcons;

interface

uses
  FMX.Graphics,
  FF2P.Presentation.Drives;

function LoadDriveKindIcon(const AKind: TDriveIconKind;
  ABitmap: FMX.Graphics.TBitmap): Boolean;

implementation

uses
  System.SysUtils,
  System.IOUtils,
  FF2P.Fmx.ToolbarIcons;

function LoadDriveKindIcon(const AKind: TDriveIconKind;
  ABitmap: FMX.Graphics.TBitmap): Boolean;
var
  AssetName, AssetPath: string;
begin
  Result := False;
  if AKind = dikNone then
    Exit;
  AssetName := DriveIconAssetName(AKind);
  if AssetName = '' then
    Exit;
  AssetPath := TPath.Combine(TPath.Combine(ExtractFilePath(ParamStr(0)),
    'assets\driveicons'), AssetName);
  if not TFile.Exists(AssetPath) then
    Exit;
  Result := LoadToolbarIcon(AssetPath, ABitmap);
end;

end.
