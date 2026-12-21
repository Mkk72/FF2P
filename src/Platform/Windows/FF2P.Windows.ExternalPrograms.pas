unit FF2P.Windows.ExternalPrograms;

interface

uses
  Winapi.Windows,
  FF2P.Core.FilePorts,
  FF2P.Core.Operations,
  FF2P.Presentation.CommandLine,
  FF2P.Presentation.ExternalPrograms;

type
  TWindowsExternalProgramLauncher = class(TInterfacedObject, IExternalProgramLauncher)
  private
    FBaseDirectory: string;
  public
    constructor Create(const ABaseDirectory: string);
    function Launch(const AExecutable: string; const AFile: TFileLocation): TOperationOutcome;
  end;

  TPowerShellConsole = class(TInterfacedObject, IShellConsole)
  private
    FExecutable: string;
    FProcess: THandle;
    FProcessId: DWORD;
    FWindow: HWND;
    function ProcessAlive: Boolean;
    function EnsureStarted: Boolean;
    function InjectText(const AText: string): Boolean;
  public
    constructor Create(const AExecutable: string);
    destructor Destroy; override;
    function Send(const ACommand, ADirectory: string): TOperationOutcome;
    procedure SyncDirectory(const ADirectory: string);
    function ShowWindow: Boolean;
  end;

function SelectExistingExecutable(const AConfigured: string;
  const ACandidates: TArray<string>): string;
function ResolvePowerShellExecutable(const AConfigured: string): string;

implementation

uses
  System.IOUtils,
  System.SysUtils,
  FF2P.Windows.Paths;

type
  TShellKeyEvent = record
    KeyDown: BOOL;
    RepeatCount: Word;
    VirtualKeyCode: Word;
    VirtualScanCode: Word;
    UnicodeChar: WideChar;
    ControlKeyState: DWORD;
  end;

  TShellInputRecord = record
    EventType: Word;
    Reserved: Word;
    KeyEvent: TShellKeyEvent;
  end;

function WriteShellConsoleInput(h: THandle; const ARecords: TShellInputRecord;
  ACount: DWORD; out AWritten: DWORD): BOOL; stdcall;
  external 'kernel32.dll' name 'WriteConsoleInputW';

function QuotePowerShellLiteral(const AValue: string): string;
begin
  Result := '''' + StringReplace(AValue, '''', '''''', [rfReplaceAll]) + '''';
end;

function TPowerShellConsole.ProcessAlive: Boolean;
var
  Code: DWORD;
begin
  Result := False;
  if (FProcess = 0) or (FProcess = INVALID_HANDLE_VALUE) then
    Exit;
  if GetExitCodeProcess(FProcess, Code) and (Code = STILL_ACTIVE) then
    Result := True;
end;

constructor TPowerShellConsole.Create(const AExecutable: string);
begin
  inherited Create;
  FExecutable := AExecutable;
  FProcess := 0;
  FProcessId := 0;
  FWindow := 0;
end;

destructor TPowerShellConsole.Destroy;
begin
  if FProcess <> 0 then
  begin
    TerminateProcess(FProcess, 0);
    WaitForSingleObject(FProcess, 500);
    CloseHandle(FProcess);
    FProcess := 0;
  end;
  inherited Destroy;
end;

function TPowerShellConsole.EnsureStarted: Boolean;
var
  Arguments: string;
  Startup: TStartupInfo;
  ProcessInfo: TProcessInformation;
begin
  if ProcessAlive then
    Exit(True);
  if FProcess <> 0 then
  begin
    CloseHandle(FProcess);
    FProcess := 0;
    FProcessId := 0;
    FWindow := 0;
  end;
  if (FExecutable = '') or not TFile.Exists(FExecutable) then
    Exit(False);
  Arguments := '"' + FExecutable + '" -NoLogo -NoExit';
  UniqueString(Arguments);
  Startup := Default(TStartupInfo);
  Startup.cb := SizeOf(Startup);
  Startup.dwFlags := STARTF_USESHOWWINDOW;
  Startup.wShowWindow := SW_SHOWMINNOACTIVE;
  if not CreateProcessW(PWideChar(FExecutable), PWideChar(Arguments), nil, nil,
    False, CREATE_NEW_CONSOLE, nil, nil, Startup, ProcessInfo) then
    Exit(False);
  FProcess := ProcessInfo.hProcess;
  FProcessId := ProcessInfo.dwProcessId;
  CloseHandle(ProcessInfo.hThread);
  Sleep(350);
  Result := ProcessAlive;
end;

function TPowerShellConsole.InjectText(const AText: string): Boolean;
var
  Index, Count: Integer;
  Input: THandle;
  Records: TArray<TShellInputRecord>;
  Written: DWORD;
  Down, Up: TShellInputRecord;
begin
  Result := False;
  FreeConsole;
  if not AttachConsole(FProcessId) then
    Exit(False);
  try
    Input := CreateFileW(PWideChar('CONIN$'), GENERIC_READ or GENERIC_WRITE,
      FILE_SHARE_READ or FILE_SHARE_WRITE, nil, OPEN_EXISTING, 0, 0);
    if Input = INVALID_HANDLE_VALUE then
      Exit;
    try
      Count := Length(AText) * 2;
      SetLength(Records, Count);
      for Index := 1 to Length(AText) do
      begin
        Down := Default(TShellInputRecord);
        Down.EventType := 1;
        Down.KeyEvent.KeyDown := True;
        Down.KeyEvent.RepeatCount := 1;
        if AText[Index] = #13 then
          Down.KeyEvent.VirtualKeyCode := VK_RETURN;
        Down.KeyEvent.UnicodeChar := AText[Index];
        Records[(Index - 1) * 2] := Down;
        Up := Down;
        Up.KeyEvent.KeyDown := False;
        Records[(Index - 1) * 2 + 1] := Up;
      end;
      Result := WriteShellConsoleInput(Input, Records[0], Count, Written);
      if Result then
        FWindow := GetConsoleWindow;
    finally
      CloseHandle(Input);
    end;
  finally
    FreeConsole;
  end;
end;

function TPowerShellConsole.Send(const ACommand, ADirectory: string): TOperationOutcome;
var
  Command: string;
begin
  if not EnsureStarted then
    Exit(TOperationOutcome.Create(osFailed, 'PowerShell 7 could not be started'));
  Command := ACommand.Replace(#13, ' ').Replace(#10, ' ');
  if not InjectText('Set-Location -LiteralPath ' + QuotePowerShellLiteral(ADirectory) +
    #13 + Command + #13) then
    Exit(TOperationOutcome.Create(osFailed, 'PowerShell console is not available'));
  Result := TOperationOutcome.Create(osSucceeded);
end;

procedure TPowerShellConsole.SyncDirectory(const ADirectory: string);
begin
  if ProcessAlive then
    InjectText('Set-Location -LiteralPath ' + QuotePowerShellLiteral(ADirectory) + #13);
end;

function TPowerShellConsole.ShowWindow: Boolean;
var
  Window: HWND;
begin
  if not EnsureStarted then
    Exit(False);
  Window := FWindow;
  if (Window = 0) or not IsWindow(Window) then
  begin
    FreeConsole;
    if AttachConsole(FProcessId) then
    begin
      Window := GetConsoleWindow;
      FreeConsole;
    end
    else
      Window := 0;
    FWindow := Window;
  end;
  if Window = 0 then
    Exit(False);
  if IsIconic(Window) then
    Winapi.Windows.ShowWindow(Window, SW_RESTORE)
  else
    Winapi.Windows.ShowWindow(Window, SW_SHOW);
  SetForegroundWindow(Window);
  Result := True;
end;

function SelectExistingExecutable(const AConfigured: string;
  const ACandidates: TArray<string>): string;
var
  Candidate: string;
begin
  if (AConfigured <> '') and TFile.Exists(AConfigured) then
    Exit(AConfigured);
  for Candidate in ACandidates do
    if (Candidate <> '') and TFile.Exists(Candidate) then
      Exit(Candidate);
  if AConfigured <> '' then
    Exit(AConfigured);
  if Length(ACandidates) > 0 then
    Exit(ACandidates[0]);
  Result := '';
end;

procedure AddPowerShellCandidate(var ACandidates: TArray<string>;
  const ADirectory, AFileName: string);
begin
  if (ADirectory <> '') and (AFileName <> '') then
    ACandidates := ACandidates + [TPath.Combine(ADirectory, AFileName)];
end;

function ResolvePowerShellExecutable(const AConfigured: string): string;
const
  RelativePath = 'PowerShell\7\pwsh.exe';
var
  Candidates: TArray<string>;
  PathValue, Part: string;
  Separator: Integer;
begin
  Candidates := nil;
  AddPowerShellCandidate(Candidates, GetEnvironmentVariable('ProgramW6432'),
    RelativePath);
  AddPowerShellCandidate(Candidates, GetEnvironmentVariable('ProgramFiles'),
    RelativePath);
  AddPowerShellCandidate(Candidates, GetEnvironmentVariable('ProgramFiles(x86)'),
    RelativePath);
  AddPowerShellCandidate(Candidates, GetEnvironmentVariable('LOCALAPPDATA'),
    'Microsoft\WindowsApps\pwsh.exe');
  PathValue := GetEnvironmentVariable('PATH');
  while PathValue <> '' do
  begin
    Separator := Pos(';', PathValue);
    if Separator = 0 then
    begin
      Part := PathValue;
      PathValue := '';
    end
    else
    begin
      Part := Copy(PathValue, 1, Separator - 1);
      Delete(PathValue, 1, Separator);
    end;
    AddPowerShellCandidate(Candidates, Trim(Part), 'pwsh.exe');
  end;
  Result := SelectExistingExecutable(AConfigured, Candidates);
end;

type
  TPackagedProgramPath = record
    Previous, Current: string;
  end;

function PackagedProgramFallback(const AExecutable: string): string;
const
  Paths: array[0..1] of TPackagedProgramPath = (
    (Previous: 'external\Viewer\QuickLook\QuickLook.exe'; Current: DefaultViewerProgram),
    (Previous: 'external\Editor\npp\notepad++.exe'; Current: DefaultEditorProgram));
var
  Entry: TPackagedProgramPath;
begin
  for Entry in Paths do
    if SameText(AExecutable, Entry.Previous) then
      Exit(Entry.Current);
  Result := '';
end;

constructor TWindowsExternalProgramLauncher.Create(const ABaseDirectory: string);
begin
  inherited Create;
  FBaseDirectory := ABaseDirectory;
end;

function TWindowsExternalProgramLauncher.Launch(const AExecutable: string;
  const AFile: TFileLocation): TOperationOutcome;
var
  Executable, FilePath, Arguments, Directory, PackagedPath: string;
  Startup: TStartupInfoW;
  Process: TProcessInformation;
  ErrorCode: DWORD;
begin
  if AExecutable = '' then
    Exit(TOperationOutcome.Create(osFailed, 'No external program configured'));
  try
    Executable := AExecutable;
    if not TPath.IsPathRooted(Executable) then
      Executable := TPath.Combine(FBaseDirectory, Executable);
    Executable := TPath.GetFullPath(Executable);
    if not TFile.Exists(Executable) then
    begin
      PackagedPath := PackagedProgramFallback(AExecutable);
      if (PackagedPath <> '') and TFile.Exists(TPath.Combine(FBaseDirectory, PackagedPath)) then
        Executable := TPath.GetFullPath(TPath.Combine(FBaseDirectory, PackagedPath));
    end;
    if not TFile.Exists(Executable) then
      Exit(TOperationOutcome.Create(osFailed, 'External program not found: ' + Executable));
    FilePath := RequireLocalPath(AFile);
    if not TFile.Exists(FilePath) then
      Exit(TOperationOutcome.Create(osFailed, 'File not found: ' + FilePath));
    Directory := ExtractFileDir(Executable);
    Arguments := '"' + Executable + '" "' + FilePath + '"';
    UniqueString(Arguments);
    Startup := Default(TStartupInfoW);
    Startup.cb := SizeOf(Startup);
    if not CreateProcessW(PWideChar(Executable), PWideChar(Arguments), nil, nil, False, 0,
      nil, PWideChar(Directory), Startup, Process) then
    begin
      ErrorCode := GetLastError;
      Exit(TOperationOutcome.Create(osFailed, SysErrorMessage(ErrorCode)));
    end;
    CloseHandle(Process.hThread);
    CloseHandle(Process.hProcess);
    Result := TOperationOutcome.Create(osSucceeded);
  except
    on Error: Exception do
      Result := TOperationOutcome.Create(osFailed, Error.Message);
  end;
end;

end.
