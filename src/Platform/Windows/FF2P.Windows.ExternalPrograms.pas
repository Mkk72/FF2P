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

implementation

uses
  System.IOUtils,
  System.SysUtils,
  Winapi.Windows,
  FF2P.Windows.Paths;

constructor TWindowsExternalProgramLauncher.Create(const ABaseDirectory: string);
begin
  inherited Create;
  FBaseDirectory := ABaseDirectory;
end;

function TWindowsExternalProgramLauncher.Launch(const AExecutable: string;
  const AFile: TFileLocation): TOperationOutcome;
var
  Executable, FilePath, Arguments, Directory: string;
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
