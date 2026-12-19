unit FF2P.Windows.NtfsPermissions;

interface

uses
  System.SysUtils,
  FF2P.Core.Operations;

type
  TFilePermission = record
    Trustee: string;
    Access: string;
    IsInherited: Boolean;
  end;

function GetNtfsPermissions(const APath: string;
  out AEntries: TArray<TFilePermission>): TOperationOutcome;
function GrantNtfsPermission(const APath, ATrustee, ARights: string;
  AInherit: Boolean; ADeny: Boolean = False): TOperationOutcome;
function RemoveNtfsPermission(const APath, ATrustee: string): TOperationOutcome;

implementation

uses
  Winapi.Windows;

function Quote(const AValue: string): string;
begin
  Result := '"' + AValue + '"';
end;

function RunIcacls(const AArguments: string; out AOutput: string): TOperationOutcome;
var
  CommandLine: string;
  Startup: TStartupInfoW;
  Process: TProcessInformation;
  Security: TSecurityAttributes;
  ReadPipe, WritePipe: THandle;
  Buffer: array[0..8191] of AnsiChar;
  Read: DWORD;
  Bytes: TBytes;
  ExitCode: DWORD;
begin
  AOutput := '';
  CommandLine := 'icacls ' + AArguments;
  UniqueString(CommandLine);
  Security := Default(TSecurityAttributes);
  Security.nLength := SizeOf(Security);
  Security.bInheritHandle := True;
  if not CreatePipe(ReadPipe, WritePipe, @Security, 0) then
    Exit(TOperationOutcome.Create(osFailed, 'Could not create icacls pipe'));
  try
    SetHandleInformation(ReadPipe, HANDLE_FLAG_INHERIT, 0);
    Startup := Default(TStartupInfoW);
    Startup.cb := SizeOf(Startup);
    Startup.dwFlags := STARTF_USESTDHANDLES;
    Startup.hStdOutput := WritePipe;
    Startup.hStdError := WritePipe;
    Startup.hStdInput := GetStdHandle(STD_INPUT_HANDLE);
    if not CreateProcessW(nil, PWideChar(CommandLine), nil, nil, True,
      CREATE_NO_WINDOW, nil, nil, Startup, Process) then
      Exit(TOperationOutcome.Create(osFailed, 'Could not start icacls'));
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
        AOutput := TEncoding.Default.GetString(Bytes);
      WaitForSingleObject(Process.hProcess, INFINITE);
      GetExitCodeProcess(Process.hProcess, ExitCode);
      if ExitCode = 0 then
        Result := TOperationOutcome.Create(osSucceeded)
      else
        Result := TOperationOutcome.Create(osFailed,
          Trim(AOutput));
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

function GetNtfsPermissions(const APath: string;
  out AEntries: TArray<TFilePermission>): TOperationOutcome;
var
  Output, Line, Trustee, Access: string;
  Lines: TArray<string>;
  Position: Integer;
  Permission: TFilePermission;
begin
  AEntries := nil;
  Result := RunIcacls(Quote(APath), Output);
  if Result.Status <> osSucceeded then
    Exit;
  Lines := Output.Split([#13#10, #10, #13]);
  for Line in Lines do
  begin
    if (Pos(':', Line) = 0) or (Pos('(', Line) = 0) then
      Continue;
    Position := LastDelimiter(':', Line);
    if Position <= 1 then
      Continue;
    Trustee := Trim(Copy(Line, 1, Position - 1));
    Access := Trim(Copy(Line, Position + 1, MaxInt));
    if Trustee = '' then
      Continue;
    Permission.Trustee := Trustee;
    Permission.Access := Access;
    Permission.IsInherited := Pos('(I)', Access) > 0;
    AEntries := AEntries + [Permission];
  end;
  Result := TOperationOutcome.Create(osSucceeded);
end;

function GrantNtfsPermission(const APath, ATrustee, ARights: string;
  AInherit: Boolean; ADeny: Boolean): TOperationOutcome;
var
  Rights, Output: string;
  Mode: string;
begin
  Rights := '(' + UpperCase(ARights.Trim) + ')';
  if AInherit then
    Rights := '(OI)(CI)' + Rights;
  if ADeny then
    Mode := ' /deny '
  else
    Mode := ' /grant:r ';
  Result := RunIcacls(Quote(APath) + Mode +
    Quote(ATrustee.Trim + ':' + Rights), Output);
end;

function RemoveNtfsPermission(const APath, ATrustee: string): TOperationOutcome;
var
  Output: string;
begin
  Result := RunIcacls(Quote(APath) + ' /remove ' + Quote(ATrustee.Trim),
    Output);
end;

end.
