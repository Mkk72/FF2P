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
  Root: string;
  LabelBuffer: array[0..MAX_PATH] of WideChar;
  FreeAvailable, Total: Int64;
  MaxComponentLength, FileSystemFlags: DWORD;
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
    Root := Volumes[Index].Root.Path;
    ADrives[Index].Root := Root;
    FillChar(LabelBuffer, SizeOf(LabelBuffer), 0);
    if GetVolumeInformationW(PWideChar(Root), @LabelBuffer[0], Length(LabelBuffer), nil,
      MaxComponentLength, FileSystemFlags, nil, 0) then
      ADrives[Index].LabelText := string(PWideChar(@LabelBuffer[0]));
    FreeAvailable := 0;
    Total := 0;
    if GetDiskFreeSpaceExW(PWideChar(Root), @FreeAvailable, @Total, nil) then
    begin
      ADrives[Index].FreeBytes := FreeAvailable;
      ADrives[Index].TotalBytes := Total;
    end;
  end;
  Result := True;
end;

end.
