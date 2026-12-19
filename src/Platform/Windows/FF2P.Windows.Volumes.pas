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
  FF2P.Windows.FileSources,
  FF2P.Windows.PluginHost;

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
  Host: TPluginHost;
  Plugin: TWFXPlugin;
  Plugins: TArray<TWFXPlugin>;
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
  Host := GlobalPluginHost;
  if Assigned(Host) then
  begin
    Plugins := Host.WFXPlugins;
    for Plugin in Plugins do
      if Plugin.Load then
      begin
        Root := 'wfx:' + Plugin.Name + '\';
        SetLength(ADrives, Length(ADrives) + 1);
        ADrives[High(ADrives)] := Default(TDriveEntry);
        ADrives[High(ADrives)].Root := Root;
        ADrives[High(ADrives)].LabelText := Plugin.RootName + ' (WFX)';
      end;
  end;
  Result := True;
end;

end.
