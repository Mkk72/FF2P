unit FF2P.Windows.ExternalPrograms;

interface

uses
  FF2P.Core.FilePorts,
  FF2P.Core.Operations,
  FF2P.Presentation.ExternalPrograms;

type
  TWindowsExternalProgramLauncher = class(TInterfacedObject, IExternalProgramLauncher)
  private
    FBaseDirectory: string;
  public
    constructor Create(const ABaseDirectory: string);
    function Launch(const AExecutable: string; const AFile: TFileLocation): TOperationOutcome;
  end;

function LaunchPowerShellCommand(const AExecutable, ACommand, ADirectory: string): TOperationOutcome;
function SelectExistingExecutable(const AConfigured: string;
  const ACandidates: TArray<string>): string;
function ResolvePowerShellExecutable(const AConfigured: string): string;

implementation

uses
  System.IOUtils,
  System.NetEncoding,
  System.SysUtils,
  Winapi.Windows,
  FF2P.Windows.Paths;

function LaunchPowerShellCommand(const AExecutable, ACommand, ADirectory: string): TOperationOutcome;
var
  Arguments, Encoded, Executable: string;
  Startup: TStartupInfoW;
  Process: TProcessInformation;
begin
  Executable := ResolvePowerShellExecutable(AExecutable);
  if (Executable = '') or not TPath.IsPathRooted(Executable) or
    not TFile.Exists(Executable) then
    Exit(TOperationOutcome.Create(osFailed,
      'PowerShell 7 executable not found: ' + Executable));
  if not TDirectory.Exists(ADirectory) then
    Exit(TOperationOutcome.Create(osFailed, 'Open a folder before running a command'));
  Encoded := TNetEncoding.Base64.EncodeBytesToString(TEncoding.Unicode.GetBytes(ACommand));
  Arguments := '"' + Executable + '" -NoLogo -NoExit -EncodedCommand ' +
    Encoded.Replace(#13, '').Replace(#10, '');
  UniqueString(Arguments);
  Startup := Default(TStartupInfoW);
  Startup.cb := SizeOf(Startup);
  if not CreateProcessW(PWideChar(Executable), PWideChar(Arguments), nil, nil, False,
    CREATE_NEW_CONSOLE, nil, PWideChar(ADirectory), Startup, Process) then
    Exit(TOperationOutcome.Create(osFailed, SysErrorMessage(GetLastError)));
  CloseHandle(Process.hThread);
  CloseHandle(Process.hProcess);
  Result := TOperationOutcome.Create(osSucceeded);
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
