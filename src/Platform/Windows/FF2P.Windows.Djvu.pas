unit FF2P.Windows.Djvu;

interface

uses
  System.SysUtils,
  Winapi.Windows;

type
  TDjVuRenderResult = record
    Width, Height: Integer;
    Pixels: TBytes;
  end;

  TWindowsDjvuDocument = class
  private
    FFileName: string;
    FToolDirectory: string;
    FPageCount: Integer;
    FLastError: string;
  public
    constructor Create(const AFileName: string);
    function RenderPage(AIndex, AMaxWidth, AMaxHeight: Integer;
      out AResult: TDjVuRenderResult): Boolean;
    property PageCount: Integer read FPageCount;
    property LastError: string read FLastError;
  end;

implementation

uses
  System.Classes,
  System.IOUtils,
  System.Math;

function FindToolDirectory: string;
var
  Base: string;
  Candidates: TArray<string>;
  Directory: string;
begin
  Base := ExtractFilePath(ParamStr(0));
  SetLength(Candidates, 4);
  Candidates[0] := TPath.Combine(Base, 'Modules\DjVu');
  Candidates[1] := TPath.Combine(Base, 'Modules\DjVuLibre');
  Candidates[2] := TPath.Combine(Base, 'DjVuLibre');
  Candidates[3] := Base;
  for Directory in Candidates do
    if FileExists(TPath.Combine(Directory, 'ddjvu.exe')) and
      FileExists(TPath.Combine(Directory, 'djvused.exe')) then
      Exit(Directory);
  Result := '';
end;

function RunProcess(const AExecutable, AParameters: string;
  out AOutput: string; out AExitCode: Cardinal): Boolean;
var
  CommandLine: string;
  Startup: TStartupInfoW;
  Process: TProcessInformation;
  Security: TSecurityAttributes;
  ReadPipe, WritePipe: THandle;
  Buffer: array[0..8191] of AnsiChar;
  Read, Available: DWORD;
  Started: UInt64;
  Bytes: TBytes;
begin
  AOutput := '';
  AExitCode := Cardinal(-1);
  Result := False;
  if not FileExists(AExecutable) then
    Exit;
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
    if not CreateProcessW(PWideChar(AExecutable), PWideChar(CommandLine), nil, nil,
      True, CREATE_NO_WINDOW, nil, nil, Startup, Process) then
      Exit;
    try
      CloseHandle(WritePipe);
      WritePipe := 0;
      Started := GetTickCount64;
      repeat
        if GetTickCount64 - Started > 30000 then
        begin
          TerminateProcess(Process.hProcess, ERROR_TIMEOUT);
          WaitForSingleObject(Process.hProcess, 2000);
          Exit;
        end;
        if not PeekNamedPipe(ReadPipe, nil, 0, nil, @Available, nil) then
          Break;
        if Available = 0 then
        begin
          if WaitForSingleObject(Process.hProcess, 15) <> WAIT_OBJECT_0 then
            Continue;
          // The tool may have emitted its output between Peek and process exit.
          if not PeekNamedPipe(ReadPipe, nil, 0, nil, @Available, nil) or (Available = 0) then
            Break;
        end;
        if not ReadFile(ReadPipe, Buffer, SizeOf(Buffer), Read, nil) then
          Break;
        if Read = 0 then
          Break;
        SetLength(Bytes, Length(Bytes) + Read);
        Move(Buffer[0], Bytes[Length(Bytes) - Read], Read);
      until False;
      if Length(Bytes) > 0 then
        AOutput := TEncoding.UTF8.GetString(Bytes);
      if WaitForSingleObject(Process.hProcess, 1000) <> WAIT_OBJECT_0 then
      begin
        TerminateProcess(Process.hProcess, ERROR_TIMEOUT);
        Exit;
      end;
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

function ParsePpm(const AData: TBytes; out AWidth, AHeight: Integer;
  out ARgb: TBytes): Boolean;
var
  Position: Integer;
  Magic, WidthText, HeightText, MaxText: string;
  Count: Integer;
  function NextToken(out AValue: string): Boolean;
  var
    Start, Index: Integer;
  begin
    AValue := '';
    Result := False;
    while Position < Length(AData) do
    begin
      case AData[Position] of
        9, 10, 12, 13, 32:
          Inc(Position);
        Ord('#'):
          while (Position < Length(AData)) and (AData[Position] <> 10) do
            Inc(Position);
      else
        Break;
      end;
    end;
    if Position >= Length(AData) then
      Exit;
    Start := Position;
    while (Position < Length(AData)) and
      not (AData[Position] in [9, 10, 12, 13, 32, Ord('#')]) do
      Inc(Position);
    SetLength(AValue, Position - Start);
    if Position > Start then
      for Index := 0 to Position - Start - 1 do
        AValue[Index + 1] := Char(AData[Start + Index]);
    Result := AValue <> '';
  end;

begin
  Result := False;
  AWidth := 0;
  AHeight := 0;
  ARgb := nil;
  Position := 0;
  if not NextToken(Magic) or (Magic <> 'P6') then
    Exit;
  if not NextToken(WidthText) or not TryStrToInt(WidthText, AWidth) or (AWidth <= 0) then
    Exit;
  if not NextToken(HeightText) or not TryStrToInt(HeightText, AHeight) or
    (AHeight <= 0) then
    Exit;
  if not NextToken(MaxText) or (MaxText <> '255') then
    Exit;
  if (Position >= Length(AData)) or not (AData[Position] in [9, 10, 12, 13, 32]) then
    Exit;
  Inc(Position);
  Count := AWidth * AHeight * 3;
  if Position + Count > Length(AData) then
    Exit;
  SetLength(ARgb, Count);
  Move(AData[Position], ARgb[0], Count);
  Result := True;
end;

constructor TWindowsDjvuDocument.Create(const AFileName: string);
var
  Output: string;
  ExitCode: Cardinal;
  Tool: string;
begin
  inherited Create;
  FFileName := AFileName;
  FToolDirectory := FindToolDirectory;
  if FToolDirectory = '' then
    raise Exception.Create('DjVuLibre tools are not available');
  if not FileExists(AFileName) then
    raise Exception.Create('DjVu file not found');
  Tool := TPath.Combine(FToolDirectory, 'djvused.exe');
  if not RunProcess(Tool, '-e n "' + FFileName + '"', Output, ExitCode) or
    (ExitCode <> 0) then
    raise Exception.Create('Could not read DjVu document');
  if not TryStrToInt(Trim(Output), FPageCount) then
    raise Exception.Create('Could not determine DjVu page count');
  if FPageCount <= 0 then
    raise Exception.Create('DjVu document has no pages');
end;

function TWindowsDjvuDocument.RenderPage(AIndex, AMaxWidth, AMaxHeight: Integer;
  out AResult: TDjVuRenderResult): Boolean;
var
  Tool, OutputPath, Output: string;
  ExitCode: Cardinal;
  Data: TBytes;
  Width, Height: Integer;
  Rgb: TBytes;
begin
  AResult := Default(TDjVuRenderResult);
  Result := False;
  FLastError := '';
  if (AIndex < 0) or (AIndex >= FPageCount) then
  begin
    FLastError := 'Invalid DjVu page index';
    Exit;
  end;
  if (AMaxWidth <= 0) or (AMaxHeight <= 0) then
  begin
    FLastError := 'Invalid DjVu render size';
    Exit;
  end;
  Tool := TPath.Combine(FToolDirectory, 'ddjvu.exe');
  OutputPath := TPath.Combine(TPath.GetTempPath, 'FF2P\Djvu',
    'page-' + TGUID.NewGuid.ToString + '.ppm');
  try
    TDirectory.CreateDirectory(ExtractFileDir(OutputPath));
    if not RunProcess(Tool,
      '-format=ppm -page=' + IntToStr(AIndex + 1) + ' -size=' +
      IntToStr(AMaxWidth) + 'x' + IntToStr(AMaxHeight) + ' "' + FFileName +
      '" "' + OutputPath + '"', Output, ExitCode) or (ExitCode <> 0) then
    begin
      FLastError := Format('ddjvu failed (exit %d): %s', [ExitCode, Output]);
      Exit;
    end;
    if not FileExists(OutputPath) then
    begin
      FLastError := 'ddjvu produced no output: ' + Output;
      Exit;
    end;
    Data := TFile.ReadAllBytes(OutputPath);
    if not ParsePpm(Data, Width, Height, Rgb) then
    begin
      FLastError := 'ddjvu output is not a valid PPM image';
      Exit;
    end;
    AResult.Width := Width;
    AResult.Height := Height;
    SetLength(AResult.Pixels, Length(Rgb));
    Move(Rgb[0], AResult.Pixels[0], Length(Rgb));
    Result := True;
  finally
    if FileExists(OutputPath) then
      TFile.Delete(OutputPath);
  end;
end;

end.
