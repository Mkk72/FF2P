unit FF2P.Windows.Everything;

interface

uses
  Winapi.Windows,
  FF2P.Core.FilePorts,
  FF2P.Core.FileSearch,
  FF2P.Core.Operations;

type
  TEverythingNameIndex = class(TInterfacedObject, ISearchNameIndex)
  public
    function Find(const ANameMask, ARoot: string; ANameRegex, AMatchCase: Boolean;
      out AEntries: TArray<TFileEntry>): TOperationOutcome;
  end;

function EverythingSearchExecutable: string;
function EverythingSearchAvailable: Boolean;

implementation

uses
  System.Classes,
  System.IOUtils,
  System.SysUtils,
  FF2P.Windows.Paths;

function EverythingSearchExecutable: string;
var
  Base: string;
  Candidates: TArray<string>;
  Candidate: string;
begin
  Base := ExtractFilePath(ParamStr(0));
  SetLength(Candidates, 5);
  Candidates[0] := TPath.Combine(Base, 'Modules\Everything\es.exe');
  Candidates[1] := TPath.Combine(GetEnvironmentVariable('ProgramFiles'),
    'Everything\es.exe');
  Candidates[2] := TPath.Combine(GetEnvironmentVariable('ProgramFiles(x86)'),
    'Everything\es.exe');
  Candidates[3] := TPath.Combine(Base, 'es.exe');
  Candidates[4] := 'es.exe';
  for Candidate in Candidates do
    if (Candidate <> '') and FileExists(Candidate) then
      Exit(Candidate);
  Result := '';
end;

function EverythingSearchAvailable: Boolean;
begin
  Result := EverythingSearchExecutable <> '';
end;

function RunEs(const AExecutable, AParameters: string; out AOutput: string;
  out AExitCode: Cardinal): Boolean;
var
  CommandLine: string;
  Startup: TStartupInfoW;
  Process: TProcessInformation;
  Security: TSecurityAttributes;
  ReadPipe, WritePipe: THandle;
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

function EntryFromPath(const APath: string): TFileEntry;
const
  WindowsAttributes: array[FF2P.Core.FilePorts.TFileAttribute] of DWORD =
    (FILE_ATTRIBUTE_READONLY, FILE_ATTRIBUTE_HIDDEN, FILE_ATTRIBUTE_SYSTEM,
     FILE_ATTRIBUTE_ARCHIVE, FILE_ATTRIBUTE_COMPRESSED, FILE_ATTRIBUTE_ENCRYPTED);
var
  Attribute: FF2P.Core.FilePorts.TFileAttribute;
  Attributes: DWORD;
begin
  Result := Default(TFileEntry);
  Result.Location := LocalLocation(APath);
  Result.Name := ExtractFileName(ExcludeTrailingPathDelimiter(APath));
  Result.IsDirectory := TDirectory.Exists(APath);
  Attributes := GetFileAttributesW(PWideChar(APath));
  Result.IsReparsePoint := (Attributes <> INVALID_FILE_ATTRIBUTES) and
    ((Attributes and FILE_ATTRIBUTE_REPARSE_POINT) <> 0);
  for Attribute := Low(FF2P.Core.FilePorts.TFileAttribute) to
    High(FF2P.Core.FilePorts.TFileAttribute) do
    if (Attributes <> INVALID_FILE_ATTRIBUTES) and
      ((Attributes and WindowsAttributes[Attribute]) <> 0) then
      Include(Result.Attributes, Attribute);
  if not Result.IsDirectory then
    Result.SizeBytes := TFile.GetSize(APath);
  Result.ModifiedAt := TFile.GetLastWriteTimeUtc(APath);
end;

function TEverythingNameIndex.Find(const ANameMask, ARoot: string;
  ANameRegex, AMatchCase: Boolean; out AEntries: TArray<TFileEntry>): TOperationOutcome;
var
  Executable, Parameters, Output, Line, Mask: string;
  Lines: TArray<string>;
  ExitCode: Cardinal;
  Entry: TFileEntry;
begin
  AEntries := nil;
  Executable := EverythingSearchExecutable;
  if Executable = '' then
    Exit(TOperationOutcome.Create(osUnavailable, 'Everything CLI (es.exe) is not installed'));
  Mask := ANameMask.Trim;
  if Mask = '' then
    Mask := '*';
  Parameters := '-n 100000 -full-path -path "' + ARoot + '"';
  if ANameRegex then
    Parameters := Parameters + ' -regex';
  if AMatchCase then
    Parameters := Parameters + ' -case';
  Parameters := Parameters + ' "' + Mask + '"';
  if not RunEs(Executable, Parameters, Output, ExitCode) then
    Exit(TOperationOutcome.Create(osUnavailable, 'Could not start Everything CLI'));
  if (ExitCode = 7) or (ExitCode = 8) then
    Exit(TOperationOutcome.Create(osUnavailable,
      'Everything is not running or is unavailable'));
  if ExitCode <> 0 then
    Exit(TOperationOutcome.Create(osFailed,
      Format('Everything CLI failed (exit %d)', [ExitCode])));
  Lines := Output.Split([#13#10, #10, #13]);
  for Line in Lines do
    if (Line.Trim <> '') and (TFile.Exists(Line.Trim) or TDirectory.Exists(Line.Trim)) then
    begin
      Entry := EntryFromPath(Line.Trim);
      AEntries := AEntries + [Entry];
    end;
  Result := TOperationOutcome.Create(osSucceeded);
end;

end.
