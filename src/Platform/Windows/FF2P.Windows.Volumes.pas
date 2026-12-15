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
  System.Generics.Collections;

function EnumerateDrives(out ADrives: TArray<TDriveEntry>): Boolean;
var
  LengthNeeded, Written: DWORD;
  Buffer: TArray<WideChar>;
  Drive: PWideChar;
  List: TList<TDriveEntry>;
  Entry: TDriveEntry;
  LabelBuffer: array[0..MAX_PATH] of WideChar;
  FreeAvailable, Total: Int64;
  MaxComponentLength, FileSystemFlags: DWORD;
begin
  ADrives := nil;
  LengthNeeded := GetLogicalDriveStringsW(0, nil);
  if LengthNeeded = 0 then
    Exit(False);
  SetLength(Buffer, LengthNeeded);
  Written := GetLogicalDriveStringsW(LengthNeeded, @Buffer[0]);
  if Written = 0 then
    Exit(False);
  List := TList<TDriveEntry>.Create;
  try
    Drive := @Buffer[0];
    while Drive^ <> #0 do
    begin
      Entry := Default(TDriveEntry);
      Entry.Root := string(Drive);
      FillChar(LabelBuffer, SizeOf(LabelBuffer), 0);
      if GetVolumeInformationW(PWideChar(Entry.Root), @LabelBuffer[0], Length(LabelBuffer),
        nil, MaxComponentLength, FileSystemFlags, nil, 0) then
        Entry.LabelText := string(@LabelBuffer[0]);
      FreeAvailable := 0;
      Total := 0;
      if GetDiskFreeSpaceExW(PWideChar(Entry.Root), @FreeAvailable, @Total, nil) then
      begin
        Entry.FreeBytes := FreeAvailable;
        Entry.TotalBytes := Total;
      end;
      List.Add(Entry);
      Inc(Drive, Length(Entry.Root) + 1);
    end;
    ADrives := List.ToArray;
    Result := True;
  finally
    List.Free;
  end;
end;

end.
