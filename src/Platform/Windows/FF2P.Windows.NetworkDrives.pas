unit FF2P.Windows.NetworkDrives;

interface

uses
  System.SysUtils,
  FF2P.Core.Operations;

type
  TNetworkConnection = record
    LocalName, RemoteName, Provider: string;
  end;

procedure ListNetworkConnections(out AConnections: TArray<TNetworkConnection>);
function NetworkDriveRemote(const ALocalName: string; out ARemoteName: string): Boolean;
function ConnectNetworkDrive(const ALocalName, ARemoteName, AUserName,
  APassword: string; APersistent: Boolean): TOperationOutcome;
function DisconnectNetworkDrive(const ALocalName: string;
  AForce: Boolean): TOperationOutcome;
function OpenDiskManagement: TOperationOutcome;
function OpenNetworkPlaces: TOperationOutcome;
function OpenMapNetworkDriveDialog: TOperationOutcome;

implementation

uses
  Winapi.Windows,
  Winapi.ShellAPI,
  FF2P.Windows.Paths;

type
  TNetResourceW = record
    dwScope, dwType, dwDisplayType, dwUsage: DWORD;
    lpLocalName, lpRemoteName, lpComment, lpProvider: PWideChar;
  end;
  PNetResourceW = ^TNetResourceW;

const
  RESOURCE_CONNECTED = 1;
  RESOURCETYPE_DISK = 1;
  CONNECT_UPDATE_PROFILE = 1;

function WNetAddConnection2W(var ANetResource: TNetResourceW;
  APassword, AUserName: PWideChar; AFlags: DWORD): DWORD; stdcall;
  external 'mpr.dll' name 'WNetAddConnection2W';
function WNetCancelConnection2W(AName: PWideChar; AFlags: DWORD;
  AForce: BOOL): DWORD; stdcall; external 'mpr.dll' name 'WNetCancelConnection2W';
function WNetOpenEnumW(AScope, AType, AUsage: DWORD; ANetResource: Pointer;
  out AEnum: THandle): DWORD; stdcall; external 'mpr.dll' name 'WNetOpenEnumW';
function WNetEnumResourceW(AEnum: THandle; var ACount: DWORD;
  ABuffer: Pointer; var ABufferSize: DWORD): DWORD; stdcall;
  external 'mpr.dll' name 'WNetEnumResourceW';
function WNetCloseEnum(AEnum: THandle): DWORD; stdcall;
  external 'mpr.dll' name 'WNetCloseEnum';
function WNetGetConnectionW(ALocalName: LPCWSTR; ARemoteName: LPWSTR;
  var ALength: DWORD): DWORD; stdcall;
  external 'mpr.dll' name 'WNetGetConnectionW';

function PtrToWideString(APointer: PWideChar): string;
begin
  if APointer = nil then
    Result := ''
  else
    Result := string(APointer);
end;

procedure ListNetworkConnections(out AConnections: TArray<TNetworkConnection>);
var
  EnumHandle: THandle;
  Buffer: Pointer;
  BufferSize, Count: DWORD;
  Code: DWORD;
  Index: Integer;
  Resource: PNetResourceW;
  Connection: TNetworkConnection;
begin
  AConnections := nil;
  if WNetOpenEnumW(RESOURCE_CONNECTED, RESOURCETYPE_DISK, 0, nil,
    EnumHandle) <> NO_ERROR then
    Exit;
  BufferSize := 64 * 1024;
  GetMem(Buffer, BufferSize);
  try
    repeat
      Count := Cardinal(-1);
      Code := WNetEnumResourceW(EnumHandle, Count, Buffer, BufferSize);
      if (Code <> NO_ERROR) and (Code <> ERROR_MORE_DATA) then
        Break;
      for Index := 0 to Integer(Count) - 1 do
      begin
        Resource := PNetResourceW(NativeUInt(Buffer) +
          NativeUInt(Index) * SizeOf(TNetResourceW));
        Connection.LocalName := PtrToWideString(Resource.lpLocalName);
        Connection.RemoteName := PtrToWideString(Resource.lpRemoteName);
        Connection.Provider := PtrToWideString(Resource.lpProvider);
        AConnections := AConnections + [Connection];
      end;
      if Code = NO_ERROR then
        Break;
    until False;
  finally
    FreeMem(Buffer);
    WNetCloseEnum(EnumHandle);
  end;
end;

function NetworkDriveRemote(const ALocalName: string; out ARemoteName: string): Boolean;
var
  Drive: string;
  Buffer: array[0..1023] of WideChar;
  Size: DWORD;
begin
  ARemoteName := '';
  Drive := ALocalName.Trim;
  if (Length(Drive) >= 2) and (Drive[2] = ':') then
    Drive := Copy(Drive, 1, 2)
  else
    Exit(False);
  Size := Length(Buffer);
  FillChar(Buffer, SizeOf(Buffer), 0);
  Result := WNetGetConnectionW(PWideChar(Drive), @Buffer[0], Size) = NO_ERROR;
  if Result then
    ARemoteName := string(PWideChar(@Buffer[0]));
end;

function ConnectNetworkDrive(const ALocalName, ARemoteName, AUserName,
  APassword: string; APersistent: Boolean): TOperationOutcome;
var
  Resource: TNetResourceW;
  LocalName, RemoteName, UserName, Password: string;
  Flags: DWORD;
  Code: DWORD;
begin
  LocalName := ALocalName.Trim;
  RemoteName := ARemoteName.Trim;
  UserName := AUserName.Trim;
  Password := APassword;
  if (LocalName <> '') and (LocalName.EndsWith('\')) then
    LocalName := ExcludeTrailingPathDelimiter(LocalName);
  Resource := Default(TNetResourceW);
  Resource.dwType := RESOURCETYPE_DISK;
  Resource.lpLocalName := PWideChar(LocalName);
  Resource.lpRemoteName := PWideChar(RemoteName);
  Flags := 0;
  if APersistent then
    Flags := CONNECT_UPDATE_PROFILE;
  Code := WNetAddConnection2W(Resource, PWideChar(Password),
    PWideChar(UserName), Flags);
  if Code = NO_ERROR then
    Result := TOperationOutcome.Create(osSucceeded)
  else
    Result := WindowsFailure('Network connection', Code);
end;

function DisconnectNetworkDrive(const ALocalName: string;
  AForce: Boolean): TOperationOutcome;
var
  Code: DWORD;
begin
  if ALocalName.Trim = '' then
    Exit(TOperationOutcome.Create(osFailed, 'A network drive is required'));
  Code := WNetCancelConnection2W(PWideChar(ALocalName.Trim),
    CONNECT_UPDATE_PROFILE, AForce);
  if Code = NO_ERROR then
    Result := TOperationOutcome.Create(osSucceeded)
  else
    Result := WindowsFailure('Network disconnect', Code);
end;

function OpenDiskManagement: TOperationOutcome;
var
  ShellResult: NativeUInt;
begin
  ShellResult := ShellExecuteW(0, 'open', 'diskmgmt.msc', nil, nil,
    SW_SHOWNORMAL);
  if ShellResult > 32 then
    Result := TOperationOutcome.Create(osSucceeded)
  else
    Result := TOperationOutcome.Create(osFailed,
      'Could not start Windows Disk Management');
end;

function OpenNetworkPlaces: TOperationOutcome;
begin
  if ShellExecuteW(0, 'open', 'explorer.exe', 'shell:NetworkPlacesFolder', nil,
    SW_SHOWNORMAL) > 32 then
    Result := TOperationOutcome.Create(osSucceeded)
  else
    Result := TOperationOutcome.Create(osFailed,
      'Could not open Windows Network places');
end;

function OpenMapNetworkDriveDialog: TOperationOutcome;
var
  Info: TShellExecuteInfoW;
begin
  FillChar(Info, SizeOf(Info), 0);
  Info.cbSize := SizeOf(Info);
  Info.fMask := SEE_MASK_NOCLOSEPROCESS;
  Info.lpVerb := 'open';
  Info.lpFile := 'rundll32.exe';
  Info.lpParameters := 'shell32.dll,SHHelpShortcuts_RunDLL Connect';
  Info.nShow := SW_SHOWNORMAL;
  if not ShellExecuteExW(@Info) then
    Exit(TOperationOutcome.Create(osFailed, SysErrorMessage(GetLastError)));
  try
    if Info.hProcess <> 0 then
      WaitForSingleObject(Info.hProcess, INFINITE);
  finally
    if Info.hProcess <> 0 then
      CloseHandle(Info.hProcess);
  end;
  Result := TOperationOutcome.Create(osSucceeded);
end;

end.
