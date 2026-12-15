unit FF2P.Windows.Volumes;

interface

uses
  System.SysUtils;

type
  TDriveEntry = record
    Root: string;
    LabelText: string;
    FreeBytes: Int64;
    TotalBytes: Int64;
  end;

function EnumerateDrives(out ADrives: TArray<TDriveEntry>): Boolean;

implementation

uses
  Winapi.Windows,
  FF2P.Core.FilePorts,
  FF2P.Core.Operations,
  FF2P.Windows.FileSources;

function EnumerateDrives(out ADrives: TArray<TDriveEntry>): Boolean;
var
  Reader: TWindowsVolumeReader;
  Volumes: TArray<TVolumeInfo>;
  Outcome: TOperationOutcome;
  Index: Integer;
begin
  ADrives := nil;
  Reader := TWindowsVolumeReader.Create;
  Outcome := Reader.ListVolumes(Volumes);
  if Outcome.Status <> osSucceeded then
    Exit(False);
  SetLength(ADrives, Length(Volumes));
  for Index := 0 to High(Volumes) do
  begin
    ADrives[Index] := Default(TDriveEntry);
    ADrives[Index].Root := Volumes[Index].Root.Path;
  end;
  Result := True;
end;

end.
