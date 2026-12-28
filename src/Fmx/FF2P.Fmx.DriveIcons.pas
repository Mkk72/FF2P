unit FF2P.Fmx.DriveIcons;

interface

uses
  FMX.Graphics,
  FF2P.Presentation.Drives;

function LoadDriveAsset(const AAssetName: string;
  ABitmap: FMX.Graphics.TBitmap): Boolean;
function LoadDriveKindIcon(const AKind: TDriveIconKind;
  ABitmap: FMX.Graphics.TBitmap): Boolean;

implementation

uses
  System.SysUtils,
  System.IOUtils,
  FF2P.Fmx.ToolbarIcons;

function LoadDriveAsset(const AAssetName: string;
  ABitmap: FMX.Graphics.TBitmap): Boolean;
var
  AssetPath: string;
begin
  Result := False;
  if AAssetName = '' then
    Exit;
  AssetPath := TPath.Combine(TPath.Combine(ExtractFilePath(ParamStr(0)),
    'assets\driveicons'), AAssetName);
  if not TFile.Exists(AssetPath) then
    Exit;
  Result := LoadToolbarIcon(AssetPath, ABitmap);
end;

function LoadDriveKindIcon(const AKind: TDriveIconKind;
  ABitmap: FMX.Graphics.TBitmap): Boolean;
begin
  Result := LoadDriveAsset(DriveIconAssetName(AKind), ABitmap);
end;

end.
