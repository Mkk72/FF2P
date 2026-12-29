unit FF2P.Windows.NetworkConnections;

interface

uses
  FF2P.Core.Operations,
  FF2P.Presentation.NetworkConnections,
  FF2P.Windows.PluginHost;

type
  TWindowsMappedDrivePort = class(TInterfacedObject, IMappedDrivePort)
  public
    function List: TArray<TConnectionRecord>;
    function UsedDriveLetters: string;
    function Connect(const ARecord: TConnectionRecord): TOperationOutcome;
    function Disconnect(const ARecord: TConnectionRecord): TOperationOutcome;
  end;

  TWinScpRemotePort = class(TInterfacedObject, IRemoteConnectionPort)
  private
    FHost: TPluginHost;
  public
    constructor Create(const AHost: TPluginHost);
    function IsConnected(const APluginName: string): Boolean;
    function Connect(const ARecord: TConnectionRecord;
      out APluginName: string): TOperationOutcome;
    procedure Disconnect(const APluginName: string);
  end;

  TWinScpConnectionTester = class(TInterfacedObject, IRemoteConnectionTester)
  public
    function Test(const ARecord: TConnectionRecord; out AMessage: string): Boolean;
  end;

function LaunchPuttyConnection(const ARecord: TConnectionRecord;
  out AError: string): Boolean;
function TestPuttyConnection(const ARecord: TConnectionRecord;
  out AMessage: string): Boolean;
function FindPuttyExecutable: string;
function FindPlinkExecutable: string;

implementation

uses
  System.Classes,
  System.IOUtils,
  System.SysUtils,
  Winapi.Windows,
  FF2P.Windows.NetworkDrives,
  FF2P.Windows.WinScp;

function TWindowsMappedDrivePort.List: TArray<TConnectionRecord>;
var
  Connections: TArray<TNetworkConnection>;
  Index: Integer;
  Rec: TConnectionRecord;
begin
  Result := nil;
  ListNetworkConnections(Connections);
  for Index := 0 to High(Connections) do
  begin
    if Connections[Index].LocalName = '' then
      Continue;
    Rec := Default(TConnectionRecord);
    Rec.Id := 'net:' + UpperCase(Connections[Index].LocalName);
    Rec.Kind := nckNet;
    Rec.Name := Connections[Index].LocalName;
    Rec.LocalName := Connections[Index].LocalName;
    Rec.RemoteName := Connections[Index].RemoteName;
    Result := Result + [Rec];
  end;
end;

function TWindowsMappedDrivePort.UsedDriveLetters: string;
var
  LengthNeeded, Written: DWORD;
  Buffer: TArray<WideChar>;
  Drive: PWideChar;
begin
  Result := '';
  LengthNeeded := GetLogicalDriveStringsW(0, nil);
  if LengthNeeded = 0 then
    Exit;
  repeat
    SetLength(Buffer, LengthNeeded);
    Written := GetLogicalDriveStringsW(LengthNeeded, @Buffer[0]);
    if Written = 0 then
      Exit;
    if Written < LengthNeeded then
      Break;
    LengthNeeded := Written;
  until False;
  Drive := @Buffer[0];
  while Drive^ <> #0 do
  begin
    Result := Result + UpperCase(Drive^);
    Inc(Drive, lstrlenW(Drive) + 1);
  end;
end;

function TWindowsMappedDrivePort.Connect(
  const ARecord: TConnectionRecord): TOperationOutcome;
begin
  Result := ConnectNetworkDrive(ARecord.LocalName, ARecord.RemoteName,
    ARecord.UserName, ARecord.Password, False);
end;

function TWindowsMappedDrivePort.Disconnect(
  const ARecord: TConnectionRecord): TOperationOutcome;
begin
  Result := DisconnectNetworkDrive(ARecord.LocalName, True);
end;

constructor TWinScpRemotePort.Create(const AHost: TPluginHost);
begin
  inherited Create;
  FHost := AHost;
end;

function TWinScpRemotePort.IsConnected(const APluginName: string): Boolean;
begin
  Result := Assigned(FHost) and (APluginName <> '') and
    Assigned(FHost.WFXForName(APluginName));
end;

function TWinScpRemotePort.Connect(const ARecord: TConnectionRecord;
  out APluginName: string): TOperationOutcome;
var
  BaseName, PluginName: string;
  Suffix: Integer;
  Plugin: TWinScpPlugin;
begin
  APluginName := '';
  if not Assigned(FHost) then
    Exit(TOperationOutcome.Create(osFailed, 'Plugin host is not available'));
  if ARecord.RemoteName.Trim = '' then
    Exit(TOperationOutcome.Create(osFailed, 'Host name is required'));
  BaseName := ARecord.Name.Trim;
  if BaseName = '' then
    BaseName := 'FTP ' + ARecord.RemoteName.Trim;
  BaseName := BaseName.Replace('\', '_').Replace('/', '_').Replace(':', '_');
  PluginName := BaseName;
  Suffix := 2;
  while Assigned(FHost.WFXForName(PluginName)) do
  begin
    PluginName := BaseName + ' (' + IntToStr(Suffix) + ')';
    Inc(Suffix);
  end;
  if not ValidSftpTrust(ARecord) then
    Exit(TOperationOutcome.Create(osFailed, 'SFTP host key fingerprint required'));
  Plugin := TWinScpPlugin.Create(PluginName, ARecord.Protocol, ARecord.RemoteName,
    ARecord.Port, ARecord.UserName, ARecord.Password, ARecord.HostKey,
    ARecord.SkipHostKeyCheck);
  FHost.RegisterWFXPlugin(Plugin);
  APluginName := PluginName;
  Result := TOperationOutcome.Create(osSucceeded);
end;

procedure TWinScpRemotePort.Disconnect(const APluginName: string);
begin
  if Assigned(FHost) and (APluginName <> '') then
    FHost.UnregisterWFXPlugin(APluginName);
end;

function TWinScpConnectionTester.Test(const ARecord: TConnectionRecord;
  out AMessage: string): Boolean;
var
  Plugin: TWinScpPlugin;
begin
  if not ValidSftpTrust(ARecord) then
  begin
    AMessage := 'SFTP host key fingerprint required';
    Exit(False);
  end;
  Plugin := TWinScpPlugin.Create(ARecord.Name, ARecord.Protocol,
    ARecord.RemoteName, ARecord.Port, ARecord.UserName, ARecord.Password, ARecord.HostKey,
    ARecord.SkipHostKeyCheck);
  try
    Result := Plugin.Test(AMessage);
  finally
    Plugin.Free;
  end;
  if (not Result) and SameText(ARecord.Protocol, 'SFTP') and
    (Pos('not installed', AMessage) > 0) then
    Result := TestPuttyConnection(ARecord, AMessage);
end;

function FindOnPath(const AFileName: string): string;
var
  PathValue, Directory, PathDirectory: string;
  Parts: TArray<string>;
begin
  Result := '';
  PathValue := GetEnvironmentVariable('PATH');
  Parts := PathValue.Split([';']);
  for Directory in Parts do
  begin
    PathDirectory := Directory.Trim.Trim(['"']);
    if PathDirectory = '' then
      Continue;
    if TFile.Exists(TPath.Combine(PathDirectory, AFileName)) then
      Exit(TPath.Combine(PathDirectory, AFileName));
  end;
end;

function FindPuttyTool(const AFileName: string): string;
var
  Base: string;
  Candidates: TArray<string>;
  Candidate: string;
begin
  Base := ExtractFilePath(ParamStr(0));
  Candidates := [
    TPath.Combine(Base, 'Modules\Putty\' + AFileName),
    TPath.Combine(GetEnvironmentVariable('ProgramFiles'), 'PuTTY\' + AFileName),
    TPath.Combine(GetEnvironmentVariable('ProgramFiles(x86)'), 'PuTTY\' + AFileName)
  ];
  for Candidate in Candidates do
    if (Candidate <> '') and TFile.Exists(Candidate) then
      Exit(Candidate);
  Result := FindOnPath(AFileName);
end;

function FindPuttyExecutable: string;
begin
  Result := FindPuttyTool('putty.exe');
end;

function FindPlinkExecutable: string;
begin
  Result := FindPuttyTool('plink.exe');
end;

function QuoteArgument(const AValue: string): string;
begin
  Result := '"' + AValue.Replace('"', '\"') + '"';
end;

function RunCaptureProcess(const AExecutable, AParameters: string;
  out AOutput: string; out AExitCode: Cardinal): Boolean;
var
  CommandLine: string;
  Startup: TStartupInfoW;
  Process: TProcessInformation;
  Security: TSecurityAttributes;
  ReadPipe, WritePipe: THandle;
  Buffer: array[0..4095] of AnsiChar;
  Read: DWORD;
  Bytes: TBytes;
begin
  AOutput := '';
  AExitCode := Cardinal(-1);
  Result := False;
  CommandLine := QuoteArgument(AExecutable) + ' ' + AParameters;
  UniqueString(CommandLine);
  Security := Default(TSecurityAttributes);
  Security.nLength := SizeOf(Security);
  Security.bInheritHandle := True;
  if not CreatePipe(ReadPipe, WritePipe, @Security, 0) then
    Exit;
  try
    SetHandleInformation(ReadPipe, HANDLE_FLAG_INHERIT, 0);
    Startup := Default(TStartupInfoW);
    Startup.cb := SizeOf(Startup);
    Startup.dwFlags := STARTF_USESTDHANDLES;
    Startup.hStdOutput := WritePipe;
    Startup.hStdError := WritePipe;
    Startup.hStdInput := GetStdHandle(STD_INPUT_HANDLE);
    if not CreateProcessW(PWideChar(AExecutable), PWideChar(CommandLine),
      nil, nil, True, CREATE_NO_WINDOW, nil, nil, Startup, Process) then
      Exit;
    try
      CloseHandle(WritePipe);
      WritePipe := 0;
      repeat
        if not ReadFile(ReadPipe, Buffer, SizeOf(Buffer), Read, nil) then
          Break;
        if Read = 0 then
          Break;
        SetLength(Bytes, Length(Bytes) + Read);
        Move(Buffer[0], Bytes[Length(Bytes) - Read], Read);
      until False;
      if Length(Bytes) > 0 then
        AOutput := TEncoding.UTF8.GetString(Bytes);
      WaitForSingleObject(Process.hProcess, INFINITE);
      GetExitCodeProcess(Process.hProcess, AExitCode);
      Result := True;
    finally
      CloseHandle(Process.hThread);
      CloseHandle(Process.hProcess);
    end;
  finally
    if WritePipe <> 0 then
      CloseHandle(WritePipe);
    if ReadPipe <> 0 then
      CloseHandle(ReadPipe);
  end;
end;

function PuttyArguments(const ARecord: TConnectionRecord; AExitCommand: Boolean): string;
var
  Port: Integer;
  Host: string;
begin
  Host := ARecord.RemoteName.Trim;
  Port := ARecord.Port;
  if Port <= 0 then
    Port := 22;
  Result := '-ssh -P ' + IntToStr(Port);
  if SameText(ARecord.Protocol, 'SFTP') and not ARecord.SkipHostKeyCheck and
    (ARecord.HostKey.Trim <> '') then
    Result := Result + ' -hostkey ' + QuoteArgument(ARecord.HostKey.Trim);
  if ARecord.UserName.Trim <> '' then
    Result := Result + ' -l ' + QuoteArgument(ARecord.UserName.Trim);
  if ARecord.Password <> '' then
    Result := Result + ' -pw ' + QuoteArgument(ARecord.Password);
  Result := Result + ' ' + QuoteArgument(Host);
  if AExitCommand then
    Result := Result + ' ' + QuoteArgument('exit');
end;

function LaunchPuttyConnection(const ARecord: TConnectionRecord;
  out AError: string): Boolean;
var
  Executable, Arguments, CommandLine: string;
  Startup: TStartupInfoW;
  Process: TProcessInformation;
  ErrorCode: DWORD;
begin
  Result := False;
  AError := '';
  if ARecord.RemoteName.Trim = '' then
  begin
    AError := 'Host name is required';
    Exit;
  end;
  Executable := FindPuttyExecutable;
  if Executable = '' then
  begin
    AError := 'PuTTY (putty.exe) is not found';
    Exit;
  end;
  Arguments := PuttyArguments(ARecord, False);
  CommandLine := QuoteArgument(Executable) + ' ' + Arguments;
  UniqueString(CommandLine);
  Startup := Default(TStartupInfoW);
  Startup.cb := SizeOf(Startup);
  if not CreateProcessW(PWideChar(Executable), PWideChar(CommandLine), nil, nil,
    False, 0, nil, nil, Startup, Process) then
  begin
    ErrorCode := GetLastError;
    AError := SysErrorMessage(ErrorCode);
    Exit;
  end;
  CloseHandle(Process.hThread);
  CloseHandle(Process.hProcess);
  Result := True;
end;

function TestPuttyConnection(const ARecord: TConnectionRecord;
  out AMessage: string): Boolean;
var
  Executable: string;
  Output: string;
  ExitCode: Cardinal;
begin
  Result := False;
  AMessage := '';
  if ARecord.RemoteName.Trim = '' then
  begin
    AMessage := 'Host name is required';
    Exit;
  end;
  if not ValidSftpTrust(ARecord) then
  begin
    AMessage := 'SFTP host key fingerprint required';
    Exit;
  end;
  Executable := FindPlinkExecutable;
  if Executable = '' then
  begin
    AMessage := 'PuTTY link tool (plink.exe) is not found';
    Exit;
  end;
  if not RunCaptureProcess(Executable, '-batch ' + PuttyArguments(ARecord, True),
    Output, ExitCode) then
  begin
    AMessage := 'Could not start plink.exe';
    Exit;
  end;
  Result := ExitCode = 0;
  if Result then
    AMessage := 'PuTTY: connection established'
  else
  begin
    AMessage := Trim(Output);
    if AMessage = '' then
      AMessage := 'PuTTY connection test failed';
  end;
  if (ARecord.Password <> '') and (Pos(ARecord.Password, AMessage) > 0) then
    AMessage := AMessage.Replace(ARecord.Password, '***');
end;

end.
