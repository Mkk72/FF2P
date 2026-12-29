unit FF2P.Windows.WinScp;

interface

uses
  FF2P.Core.FilePorts,
  FF2P.Core.Operations,
  FF2P.Windows.PluginHost;

type
  TWinScpPlugin = class(TWFXPlugin)
  private
    FProtocol, FHostName, FUserName, FPassword: string;
    FPort: Integer;
    FHostKey: string;
    FSkipHostKeyCheck: Boolean;
    function Executable: string;
    function SessionUrl: string;
    function OpenCommand: string;
    function RemotePath(const ARemotePath: string): string;
    function RunScript(const AScript: string; const AWithXml: Boolean;
      out AOutput, AXml: string): Boolean;
    function RunSimple(const ACommand: string): Integer;
  public
    constructor Create(const AName, AProtocol, AHostName: string;
      APort: Integer; const AUserName, APassword, AHostKey: string;
      ASkipHostKeyCheck: Boolean);
    function Load: Boolean; override;
    function Test(out AMessage: string): Boolean;
    function RootName: string; override;
    function List(const ARemotePath: string;
      out AEntries: TArray<TFileEntry>): TOperationOutcome; override;
    function GetFile(const ARemotePath, ALocalPath: string): Integer; override;
    function PutFile(const ALocalPath, ARemotePath: string): Integer; override;
    function DeleteFile(const ARemotePath: string): Boolean; override;
    function RemoveDir(const ARemotePath: string): Boolean; override;
    function MkDir(const ARemotePath: string): Boolean; override;
  end;

var
  WinScpConfiguredPath: string = '';
  WinScpDefaultProtocol: string = 'SFTP';
  WinScpDefaultPort: Integer = 0;

implementation

uses
  System.Classes,
  System.IOUtils,
  System.RegularExpressions,
  System.SysUtils,
  Winapi.Windows,
  FF2P.Windows.PluginApi;

function QuoteScript(const AValue: string): string;
begin
  if AValue.Contains(#13) or AValue.Contains(#10) or AValue.Contains(#0) then
    raise EArgumentException.Create('Invalid character in WinSCP parameter');
  Result := '"' + AValue.Replace('"', '""') + '"';
end;

function XmlDecode(const AValue: string): string;
begin
  Result := StringReplace(AValue, '&quot;', '"', [rfReplaceAll]);
  Result := StringReplace(Result, '&apos;', '''', [rfReplaceAll]);
  Result := StringReplace(Result, '&lt;', '<', [rfReplaceAll]);
  Result := StringReplace(Result, '&gt;', '>', [rfReplaceAll]);
  Result := StringReplace(Result, '&amp;', '&', [rfReplaceAll]);
end;

function XmlValue(const ABlock, AName: string): string;
var
  Match: TMatch;
begin
  Result := '';
  Match := TRegEx.Match(ABlock, '<' + AName + '\s+value="([^"]*)"');
  if Match.Success then
    Result := XmlDecode(Match.Groups[1].Value);
end;

function RemoteChild(const ADirectory, AName: string): string;
begin
  if (ADirectory = '') or (ADirectory = '\') then
    Result := '\' + AName
  else
    Result := ExcludeTrailingPathDelimiter(ADirectory) + '\' + AName;
end;

function RunCapture(const AExecutable, AParameters, AScript: string; out AOutput: string;
  out AExitCode: Cardinal): Boolean;
var
  CommandLine: string;
  Startup: TStartupInfoW;
  Process: TProcessInformation;
  Security: TSecurityAttributes;
  ReadPipe, WritePipe, InputRead, InputWrite: THandle;
  ScriptBytes: TBytes;
  Written: DWORD;
  Buffer: array[0..8191] of AnsiChar;
  Read: DWORD;
  Bytes: TBytes;
begin
  AOutput := '';
  AExitCode := Cardinal(-1);
  Result := False;
  CommandLine := '"' + AExecutable + '" ' + AParameters;
  UniqueString(CommandLine);
  Security := Default(TSecurityAttributes);
  Security.nLength := SizeOf(Security);
  Security.bInheritHandle := True;
  InputRead := 0;
  InputWrite := 0;
  if not CreatePipe(ReadPipe, WritePipe, @Security, 0) then
    Exit;
  try
    SetHandleInformation(ReadPipe, HANDLE_FLAG_INHERIT, 0);
    ScriptBytes := TEncoding.UTF8.GetBytes(AScript);
    if not CreatePipe(InputRead, InputWrite, @Security, Length(ScriptBytes) + 4096) then
      Exit;
    if not SetHandleInformation(InputWrite, HANDLE_FLAG_INHERIT, 0) then
      Exit;
    Startup := Default(TStartupInfoW);
    Startup.cb := SizeOf(Startup);
    Startup.dwFlags := STARTF_USESTDHANDLES;
    Startup.hStdOutput := WritePipe;
    Startup.hStdError := WritePipe;
    Startup.hStdInput := InputRead;
    if not CreateProcessW(PWideChar(AExecutable), PWideChar(CommandLine),
      nil, nil, True, CREATE_NO_WINDOW, nil, nil, Startup, Process) then
      Exit;
    try
      CloseHandle(WritePipe);
      WritePipe := 0;
      CloseHandle(InputRead);
      InputRead := 0;
      if (Length(ScriptBytes) > 0) and
        (not WriteFile(InputWrite, ScriptBytes[0], Length(ScriptBytes), Written, nil) or
         (Written <> DWORD(Length(ScriptBytes)))) then
      begin
        TerminateProcess(Process.hProcess, ERROR_WRITE_FAULT);
        Exit;
      end;
      CloseHandle(InputWrite);
      InputWrite := 0;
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
    if InputWrite <> 0 then
      CloseHandle(InputWrite);
    if InputRead <> 0 then
      CloseHandle(InputRead);
    if Length(ScriptBytes) > 0 then
      FillChar(ScriptBytes[0], Length(ScriptBytes), 0);
    if WritePipe <> 0 then
      CloseHandle(WritePipe);
    if ReadPipe <> 0 then
      CloseHandle(ReadPipe);
  end;
end;

constructor TWinScpPlugin.Create(const AName, AProtocol, AHostName: string;
  APort: Integer; const AUserName, APassword, AHostKey: string;
  ASkipHostKeyCheck: Boolean);
begin
  inherited Create(AName, 'WinSCP');
  FProtocol := UpperCase(AProtocol.Trim);
  FHostName := AHostName;
  FPort := APort;
  FUserName := AUserName;
  FPassword := APassword;
  FHostKey := AHostKey.Trim;
  FSkipHostKeyCheck := ASkipHostKeyCheck;
end;

function TWinScpPlugin.Executable: string;
var
  Base: string;
  Candidate: string;
begin
  Base := ExtractFilePath(ParamStr(0));
  Candidate := WinScpConfiguredPath.Trim;
  if Candidate <> '' then
  begin
    if not TPath.IsPathRooted(Candidate) then
      Candidate := TPath.Combine(Base, Candidate);
    if TFile.Exists(Candidate) then
      Exit(Candidate);
  end;
  Candidate := TPath.Combine(Base, 'Modules\WinSCP\WinSCP.com');
  if TFile.Exists(Candidate) then
    Exit(Candidate);
  Candidate := 'C:\Program Files (x86)\WinSCP\WinSCP.com';
  if TFile.Exists(Candidate) then
    Exit(Candidate);
  Candidate := 'C:\Program Files\WinSCP\WinSCP.com';
  if TFile.Exists(Candidate) then
    Exit(Candidate);
  Result := '';
end;

function TWinScpPlugin.SessionUrl: string;
var
  Scheme: string;
begin
  if FProtocol = 'SFTP' then
    Scheme := 'sftp'
  else if FProtocol = 'FTPS' then
    Scheme := 'ftpes'
  else
    Scheme := 'ftp';
  Result := Scheme + '://';
  if FUserName <> '' then
    Result := Result + FUserName.Replace('%', '%25').Replace('@', '%40').Replace(':', '%3A') + '@';
  Result := Result + FHostName;
  if FPort > 0 then
    Result := Result + ':' + IntToStr(FPort);
  Result := Result + '/';
end;

function TWinScpPlugin.OpenCommand: string;
begin
  Result := 'open ' + QuoteScript(SessionUrl);
  if FPassword <> '' then
    Result := Result + ' -password=' + QuoteScript(FPassword);
  if FProtocol = 'SFTP' then
  begin
    if FSkipHostKeyCheck then
      Result := Result + ' -hostkey="*"'
    else
      Result := Result + ' -hostkey=' + QuoteScript(FHostKey);
  end;
end;

function TWinScpPlugin.RemotePath(const ARemotePath: string): string;
begin
  Result := ARemotePath.Replace('\', '/');
  if (Result = '') or (Result[1] <> '/') then
    Result := '/' + Result;
end;

function TWinScpPlugin.RunScript(const AScript: string; const AWithXml: Boolean;
  out AOutput, AXml: string): Boolean;
var
  XmlPath, Parameters: string;
  ExitCode: Cardinal;
begin
  AOutput := '';
  AXml := '';
  if (FProtocol = 'SFTP') and not FSkipHostKeyCheck and
    ((FHostKey = '') or FHostKey.Contains('*') or SameText(FHostKey, 'acceptnew')) then
    Exit(False);
  if Executable = '' then
    Exit(False);
  XmlPath := TPath.Combine(TPath.GetTempPath,
    'ff2p-winscp-' + TGUID.NewGuid.ToString + '.xml');
  try
    Parameters := '/ini=nul';
    if AWithXml then
      Parameters := Parameters + ' /xmllog=' + QuoteScript(XmlPath);
    Result := RunCapture(Executable, Parameters, AScript, AOutput, ExitCode);
    if Result and (ExitCode <> 0) then
      Result := False;
    if AWithXml and TFile.Exists(XmlPath) then
      AXml := TFile.ReadAllText(XmlPath, TEncoding.UTF8);
  finally
    if TFile.Exists(XmlPath) then
      TFile.Delete(XmlPath);
  end;
end;

function TWinScpPlugin.RunSimple(const ACommand: string): Integer;
var
  Script, Output, Xml: string;
begin
  if Executable = '' then
    Exit(FS_FILE_NOTSUPPORTED);
  Script := 'option batch abort' + sLineBreak + 'option confirm off' +
    sLineBreak + OpenCommand + sLineBreak + ACommand + sLineBreak + 'exit' +
    sLineBreak;
  if not RunScript(Script, False, Output, Xml) then
    Exit(FS_FILE_WRITEERROR);
  Result := FS_FILE_OK;
end;

function TWinScpPlugin.Load: Boolean;
begin
  Loaded := True;
  Result := True;
end;

function TWinScpPlugin.Test(out AMessage: string): Boolean;
var
  Script, Output, Xml: string;
begin
  Result := False;
  AMessage := '';
  if Executable = '' then
  begin
    AMessage := 'WinSCP command-line tool is not installed';
    Exit;
  end;
  Script := 'option batch abort' + sLineBreak + 'option confirm off' +
    sLineBreak + OpenCommand + sLineBreak + 'pwd' + sLineBreak + 'exit' +
    sLineBreak;
  if RunScript(Script, False, Output, Xml) then
  begin
    Result := True;
    AMessage := 'WinSCP: connection established';
  end
  else
  begin
    AMessage := Trim(Output);
    if AMessage = '' then
      AMessage := 'WinSCP connection test failed';
  end;
  if FPassword <> '' then
    AMessage := AMessage.Replace(FPassword.Replace('"', '""'), '***').Replace(FPassword, '***');
end;

function TWinScpPlugin.RootName: string;
begin
  Result := Name;
end;

function TWinScpPlugin.List(const ARemotePath: string;
  out AEntries: TArray<TFileEntry>): TOperationOutcome;
var
  Script, Output, Xml, FileBlock, EntryName: string;
  Matches: TMatchCollection;
  Match: TMatch;
  Entry: TFileEntry;
  Size: Int64;
  Remote: string;
begin
  AEntries := nil;
  if Executable = '' then
    Exit(TOperationOutcome.Create(osUnavailable,
      'WinSCP command-line tool is not installed'));
  Remote := RemotePath(ARemotePath);
  Script := 'option batch abort' + sLineBreak + 'option confirm off' +
    sLineBreak + OpenCommand + sLineBreak + 'ls ' + QuoteScript(Remote) +
    sLineBreak + 'exit' + sLineBreak;
  if not RunScript(Script, True, Output, Xml) then
    Exit(TOperationOutcome.Create(osFailed, 'WinSCP listing failed'));
  Matches := TRegEx.Matches(Xml, '<file>.*?</file>', [roSingleLine]);
  for Match in Matches do
  begin
    FileBlock := Match.Value;
    EntryName := XmlValue(FileBlock, 'filename');
    if (EntryName = '') or (EntryName = '.') or (EntryName = '..') then
      Continue;
    Entry := Default(TFileEntry);
    Entry.Name := EntryName;
    Entry.IsDirectory := SameText(XmlValue(FileBlock, 'type'), 'd');
    Size := StrToInt64Def(XmlValue(FileBlock, 'size'), 0);
    Entry.SizeBytes := Size;
    Entry.Location.ProviderId := 'wfx';
    Entry.Location.Path := 'wfx:' + Name + RemoteChild(ARemotePath, EntryName);
    AEntries := AEntries + [Entry];
  end;
  Result := TOperationOutcome.Create(osSucceeded);
end;

function TWinScpPlugin.GetFile(const ARemotePath, ALocalPath: string): Integer;
var
  Script: string;
  Output, Xml: string;
begin
  Script := 'option batch abort' + sLineBreak + 'option confirm off' +
    sLineBreak + OpenCommand + sLineBreak + 'get ' +
    QuoteScript(RemotePath(ARemotePath)) + ' ' + QuoteScript(ALocalPath) +
    sLineBreak + 'exit' + sLineBreak;
  if not RunScript(Script, False, Output, Xml) then
    Exit(FS_FILE_READERROR);
  Result := FS_FILE_OK;
end;

function TWinScpPlugin.PutFile(const ALocalPath, ARemotePath: string): Integer;
var
  Script: string;
  Output, Xml: string;
begin
  Script := 'option batch abort' + sLineBreak + 'option confirm off' +
    sLineBreak + OpenCommand + sLineBreak + 'put ' + QuoteScript(ALocalPath) +
    ' ' + QuoteScript(RemotePath(ARemotePath)) + sLineBreak + 'exit' +
    sLineBreak;
  if not RunScript(Script, False, Output, Xml) then
    Exit(FS_FILE_WRITEERROR);
  Result := FS_FILE_OK;
end;

function TWinScpPlugin.DeleteFile(const ARemotePath: string): Boolean;
begin
  Result := RunSimple('rm ' + QuoteScript(RemotePath(ARemotePath))) = FS_FILE_OK;
end;

function TWinScpPlugin.RemoveDir(const ARemotePath: string): Boolean;
begin
  Result := RunSimple('rmdir ' + QuoteScript(RemotePath(ARemotePath))) = FS_FILE_OK;
end;

function TWinScpPlugin.MkDir(const ARemotePath: string): Boolean;
begin
  Result := RunSimple('mkdir ' + QuoteScript(RemotePath(ARemotePath))) = FS_FILE_OK;
end;

end.
