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

implementation

uses
  System.IOUtils,
  System.NetEncoding,
  System.SysUtils,
  Winapi.Windows,
  FF2P.Windows.Paths;

function LaunchPowerShellCommand(const AExecutable, ACommand, ADirectory: string): TOperationOutcome;
var
  Arguments, Encoded: string;
  Startup: TStartupInfoW;
  Process: TProcessInformation;
begin
  if not TPath.IsPathRooted(AExecutable) or not TFile.Exists(AExecutable) then
    Exit(TOperationOutcome.Create(osFailed, 'PowerShell 7 executable not found: ' + AExecutable));
  if not TDirectory.Exists(ADirectory) then
    Exit(TOperationOutcome.Create(osFailed, 'Open a folder before running a command'));
  Encoded := TNetEncoding.Base64.EncodeBytesToString(TEncoding.Unicode.GetBytes(ACommand));
  Arguments := '"' + AExecutable + '" -NoLogo -NoExit -EncodedCommand ' + Encoded.Replace(#13, '').Replace(#10, '');
  UniqueString(Arguments);
  Startup := Default(TStartupInfoW);
  Startup.cb := SizeOf(Startup);
  if not CreateProcessW(PWideChar(AExecutable), PWideChar(Arguments), nil, nil, False,
    CREATE_NEW_CONSOLE, nil, PWideChar(ADirectory), Startup, Process) then
    Exit(TOperationOutcome.Create(osFailed, SysErrorMessage(GetLastError)));
  CloseHandle(Process.hThread);
  CloseHandle(Process.hProcess);
  Result := TOperationOutcome.Create(osSucceeded);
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
