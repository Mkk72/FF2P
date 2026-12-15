unit FF2P.Windows.FileSources;

interface

uses
  System.SysUtils,
  System.DateUtils,
  System.Generics.Collections,
  Winapi.Windows,
  FF2P.Core.FilePorts,
  FF2P.Core.FileSearch,
  FF2P.Core.Operations,
  FF2P.Windows.Paths;

type
  TWindowsDirectoryReader = class(TInterfacedObject, IDirectoryReader)
    function List(const ADirectory: TFileLocation; const AContext: TOperationContext;
      out AEntries: TArray<TFileEntry>): TOperationOutcome;
  end;

  TWindowsSearchText = class(TInterfacedObject, ISearchFileText)
    function Contains(const AFile: TFileLocation; const AText: string; AMatchCase: Boolean;
      const AContext: TOperationContext): Boolean;
  end;

  TWindowsVolumeReader = class(TInterfacedObject, IVolumeReader)
    function ListVolumes(out AVolumes: TArray<TVolumeInfo>): TOperationOutcome;
  end;

implementation

uses
  System.Classes, System.StrUtils;

function FindFirstFileExLong(lpFileName: PWideChar; fInfoLevelId: DWORD;
  lpFindFileData: Pointer; fSearchOp: DWORD; lpSearchFilter: Pointer;
  dwAdditionalFlags: DWORD): THandle; stdcall; external 'kernel32.dll' name 'FindFirstFileExW';

const
  IoctlStorageQueryProperty = $002D1400;
  StorageDevicePropertyValue = 0;
  BusTypeUsbValue = 7;

type
  TStoragePropertyQuery = record
    PropertyId: DWORD;
    QueryType: DWORD;
    AdditionalParameters: array[0..3] of Byte;
  end;

  TStorageDeviceDescriptor = packed record
    Version: DWORD;
    Size: DWORD;
    DeviceType: Byte;
    DeviceTypeModifier: Byte;
    RemovableMedia: Byte;
    CommandQueueing: Byte;
    VendorIdOffset: DWORD;
    ProductIdOffset: DWORD;
    ProductRevisionOffset: DWORD;
    SerialNumberOffset: DWORD;
    BusType: DWORD;
  end;
  PStorageDeviceDescriptor = ^TStorageDeviceDescriptor;

function IsUsbVolume(const ARoot: string): Boolean;
var
  Handle: THandle;
  Query: TStoragePropertyQuery;
  Buffer: array[0..1023] of Byte;
  BytesReturned: DWORD;
  DevicePath: string;
begin
  Result := False;
  if Length(ARoot) < 2 then
    Exit;
  DevicePath := '\\.\' + Copy(ARoot, 1, 2);
  Handle := CreateFileW(PWideChar(DevicePath), 0, FILE_SHARE_READ or FILE_SHARE_WRITE,
    nil, OPEN_EXISTING, 0, 0);
  if Handle = INVALID_HANDLE_VALUE then
    Exit;
  try
    ZeroMemory(@Query, SizeOf(Query));
    Query.PropertyId := StorageDevicePropertyValue;
    if DeviceIoControl(Handle, IoctlStorageQueryProperty, @Query, SizeOf(Query),
      @Buffer, SizeOf(Buffer), BytesReturned, nil) then
      Result := PStorageDeviceDescriptor(@Buffer)^.BusType = BusTypeUsbValue;
  finally
    CloseHandle(Handle);
  end;
end;

function TWindowsSearchText.Contains(const AFile: TFileLocation; const AText: string;
  AMatchCase: Boolean; const AContext: TOperationContext): Boolean;
var
  Stream: TFileStream;
  Reader: TStreamReader;
  Line: string;
begin
  Result := False;
  Stream := TFileStream.Create(RequireLocalPath(AFile), fmOpenRead or fmShareDenyNone);
  try
    Reader := TStreamReader.Create(Stream, TEncoding.UTF8, True);
    try
      while not Reader.EndOfStream and not CancellationRequested(AContext) do
      begin
        Line := Reader.ReadLine;
        if AMatchCase then
          Result := ContainsStr(Line, AText)
        else
          Result := ContainsText(Line, AText);
        if Result then
          Exit;
      end;
    finally
      Reader.Free;
    end;
  finally
    Stream.Free;
  end;
end;

function EntryFromFindData(const APath: string; const AData: TWin32FindDataW): TFileEntry;
const
  WindowsAttributes: array[TFileAttribute] of DWORD =
    (FILE_ATTRIBUTE_READONLY, FILE_ATTRIBUTE_HIDDEN, FILE_ATTRIBUTE_SYSTEM,
     FILE_ATTRIBUTE_ARCHIVE, FILE_ATTRIBUTE_COMPRESSED, FILE_ATTRIBUTE_ENCRYPTED);
var
  Modified: TSystemTime;
  Attribute: TFileAttribute;
begin
  Result := Default(TFileEntry);
  Result.Name := PWideChar(@AData.cFileName[0]);
  Result.Location := LocalLocation(IncludeTrailingPathDelimiter(APath) + Result.Name);
  Result.IsDirectory := (AData.dwFileAttributes and FILE_ATTRIBUTE_DIRECTORY) <> 0;
  Result.IsReparsePoint := (AData.dwFileAttributes and FILE_ATTRIBUTE_REPARSE_POINT) <> 0;
  for Attribute := Low(TFileAttribute) to High(TFileAttribute) do
    if AData.dwFileAttributes and WindowsAttributes[Attribute] <> 0 then
      Include(Result.Attributes, Attribute);
  Result.SizeBytes := (Int64(AData.nFileSizeHigh) shl 32) or AData.nFileSizeLow;
  if FileTimeToSystemTime(AData.ftLastWriteTime, Modified) then
    Result.ModifiedAt := SystemTimeToDateTime(Modified);
end;

function TWindowsDirectoryReader.List(const ADirectory: TFileLocation;
  const AContext: TOperationContext; out AEntries: TArray<TFileEntry>): TOperationOutcome;
const
  FindExInfoBasicValue = 1;
  FindExSearchNameMatchValue = 0;
  FindFirstLargeFetch = 2;
var
  Path, Pattern, Name: string;
  Attributes, ErrorCode: DWORD;
  Data: TWin32FindDataW;
  Handle: THandle;
  Entries: TList<TFileEntry>;
begin
  AEntries := nil;
  if CancellationRequested(AContext) then
    Exit(TOperationOutcome.Create(osCancelled));
  try
    Path := RequireLocalPath(ADirectory);
  except
    on Error: EArgumentException do
      Exit(TOperationOutcome.Create(osFailed, Error.Message));
  end;

  Attributes := GetFileAttributesW(PWideChar(ToExtendedPath(Path)));
  if Attributes = INVALID_FILE_ATTRIBUTES then
    Exit(WindowsFailure(Path, GetLastError));
  if (Attributes and FILE_ATTRIBUTE_DIRECTORY) = 0 then
    Exit(WindowsFailure(Path, ERROR_DIRECTORY));

  Pattern := ToExtendedPath(IncludeTrailingPathDelimiter(Path) + '*');
  Handle := FindFirstFileExLong(PWideChar(Pattern), FindExInfoBasicValue, @Data,
    FindExSearchNameMatchValue, nil, FindFirstLargeFetch);
  if Handle = INVALID_HANDLE_VALUE then
  begin
    ErrorCode := GetLastError;
    if ErrorCode = ERROR_FILE_NOT_FOUND then
      Exit(TOperationOutcome.Create(osSucceeded));
    Exit(WindowsFailure(Path, ErrorCode));
  end;

  try
    Entries := TList<TFileEntry>.Create;
    try
      repeat
        if CancellationRequested(AContext) then
          Exit(TOperationOutcome.Create(osCancelled));
        Name := PWideChar(@Data.cFileName[0]);
        if (Name <> '.') and (Name <> '..') then
          Entries.Add(EntryFromFindData(Path, Data));
      until not FindNextFileW(Handle, Data);
      ErrorCode := GetLastError;
      if ErrorCode <> ERROR_NO_MORE_FILES then
        Exit(WindowsFailure(Path, ErrorCode));
      AEntries := Entries.ToArray;
      Result := TOperationOutcome.Create(osSucceeded);
    finally
      Entries.Free;
    end;
  finally
    Winapi.Windows.FindClose(Handle);
  end;
end;

function TWindowsVolumeReader.ListVolumes(out AVolumes: TArray<TVolumeInfo>): TOperationOutcome;
var
  LengthNeeded, Written: DWORD;
  Buffer: TArray<WideChar>;
  Drive: PWideChar;
  Volume: TVolumeInfo;
  Volumes: TList<TVolumeInfo>;
begin
  AVolumes := nil;
  LengthNeeded := GetLogicalDriveStringsW(0, nil);
  if LengthNeeded = 0 then
    Exit(WindowsFailure('GetLogicalDriveStrings', GetLastError));

  repeat
    SetLength(Buffer, LengthNeeded);
    Written := GetLogicalDriveStringsW(LengthNeeded, @Buffer[0]);
    if Written = 0 then
      Exit(WindowsFailure('GetLogicalDriveStrings', GetLastError));
    if Written < LengthNeeded then
      Break;
    LengthNeeded := Written;
  until False;

  Volumes := TList<TVolumeInfo>.Create;
  try
    Drive := @Buffer[0];
    while Drive^ <> #0 do
    begin
      Volume.Root := LocalLocation(Drive);
      Volume.IsNetwork := GetDriveTypeW(Drive) = DRIVE_REMOTE;
      Volume.Removable := (GetDriveTypeW(Drive) = DRIVE_REMOVABLE) or IsUsbVolume(Drive);
      Volumes.Add(Volume);
      Inc(Drive, Length(Volume.Root.Path) + 1);
    end;
    AVolumes := Volumes.ToArray;
    Result := TOperationOutcome.Create(osSucceeded);
  finally
    Volumes.Free;
  end;
end;

end.
