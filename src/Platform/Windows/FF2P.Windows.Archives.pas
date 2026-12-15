unit FF2P.Windows.Archives;

interface

uses
  System.SysUtils,
  FF2P.Core.Archives,
  FF2P.Core.Operations;

type
  TWindowsArchiveEngine = class(TInterfacedObject, IArchiveEngine)
  private
    FBaseDirectory: string;
    function SevenZipPath: string;
    function RarPath: string;
    function RunTool(const AExecutable, AParameters, AWorkingDirectory: string;
      out AExitCode: Cardinal): Boolean;
  public
    constructor Create(const ABaseDirectory: string);
    function Pack(const ARequest: TArchivePackRequest): TOperationOutcome;
    function Extract(const ARequest: TArchiveExtractRequest): TOperationOutcome;
  end;

implementation

uses
  System.Classes,
  System.IOUtils,
  System.Math,
  Winapi.Windows;

constructor TWindowsArchiveEngine.Create(const ABaseDirectory: string);
begin
  inherited Create;
  FBaseDirectory := ABaseDirectory;
end;

function TWindowsArchiveEngine.SevenZipPath: string;
begin
  if SizeOf(Pointer) = 8 then
    Result := TPath.Combine(FBaseDirectory, 'Modules\Total7zip\64\7z.exe')
  else
    Result := TPath.Combine(FBaseDirectory, 'Modules\Total7zip\7z.exe');
end;

function TWindowsArchiveEngine.RarPath: string;
begin
  if SizeOf(Pointer) = 8 then
    Result := TPath.Combine(FBaseDirectory, 'Modules\arc\Rar64.exe')
  else
    Result := TPath.Combine(FBaseDirectory, 'Modules\arc\Rar.exe');
end;

function TWindowsArchiveEngine.RunTool(const AExecutable, AParameters,
  AWorkingDirectory: string; out AExitCode: Cardinal): Boolean;
var
  Startup: TStartupInfoW;
  Process: TProcessInformation;
  CommandLine: string;
begin
  Result := False;
  AExitCode := Cardinal(-1);
  CommandLine := '"' + AExecutable + '" ' + AParameters;
  UniqueString(CommandLine);
  Startup := Default(TStartupInfoW);
  Startup.cb := SizeOf(Startup);
  if not CreateProcessW(PWideChar(AExecutable), PWideChar(CommandLine), nil, nil, False,
    CREATE_NO_WINDOW, nil, PWideChar(AWorkingDirectory), Startup, Process) then
    Exit(False);
  try
    if WaitForSingleObject(Process.hProcess, INFINITE) <> WAIT_OBJECT_0 then
      Exit(False);
    Result := GetExitCodeProcess(Process.hProcess, AExitCode);
  finally
    CloseHandle(Process.hThread);
    CloseHandle(Process.hProcess);
  end;
end;

procedure WriteListFile(const APath: string; const AItems: TArray<string>);
var
  Text: string;
  Index: Integer;
begin
  Text := '';
  for Index := 0 to High(AItems) do
    Text := Text + AItems[Index] + sLineBreak;
  TFile.WriteAllBytes(APath, TEncoding.UTF8.GetBytes(Text));
end;

function TWindowsArchiveEngine.Pack(const ARequest: TArchivePackRequest): TOperationOutcome;
var
  ListPath, TempDir, TempTar, Tool, Params, FormatSwitch, ItemPath: string;
  ExitCode: Cardinal;
  Index: Integer;
  Success: Boolean;
begin
  try
    if Length(ARequest.Items) = 0 then
      Exit(TOperationOutcome.Create(osFailed, 'No files selected for archiving'));
    if not TDirectory.Exists(ARequest.BaseDirectory) then
      Exit(TOperationOutcome.Create(osFailed, 'Directory not found: ' + ARequest.BaseDirectory));
    if TFile.Exists(ARequest.ArchivePath) then
      TFile.Delete(ARequest.ArchivePath);
    if ARequest.Format = afRar then
    begin
      Tool := RarPath;
      if not TFile.Exists(Tool) then
        Exit(TOperationOutcome.Create(osFailed, 'RAR tool not found: ' + Tool));
      ListPath := TPath.Combine(TPath.GetTempPath,
        'ff2p-archive-' + IntToHex(Random(MaxInt), 8) + '.lst');
      WriteListFile(ListPath, ARequest.Items);
      try
        Params := 'a -y -m' + IntToStr(Max(0, Min(5, ARequest.Compression * 5 div 9))) + ' ';
        if ARequest.Recursive then
          Params := Params + '-r ';
        Params := Params + '"' + ARequest.ArchivePath + '" @"' + ListPath + '"';
        if not RunTool(Tool, Params, ARequest.BaseDirectory, ExitCode) then
          Exit(TOperationOutcome.Create(osFailed, 'Could not start ' + Tool));
        if ExitCode <> 0 then
          Exit(TOperationOutcome.Create(osFailed,
            'RAR finished with code ' + IntToStr(ExitCode)));
      finally
        if TFile.Exists(ListPath) then
          TFile.Delete(ListPath);
      end;
    end
    else
    begin
      Tool := SevenZipPath;
      if not TFile.Exists(Tool) then
        Exit(TOperationOutcome.Create(osFailed, '7-Zip tool not found: ' + Tool));
      if ARequest.Format = afTgz then
      begin
        TempDir := TPath.Combine(TPath.GetTempPath,
          'ff2p-archive-' + IntToHex(Random(MaxInt), 8));
        TDirectory.CreateDirectory(TempDir);
        try
          TempTar := TPath.Combine(TempDir,
            TPath.GetFileNameWithoutExtension(ARequest.ArchivePath) + '.tar');
          ListPath := TPath.Combine(TempDir, 'list.txt');
          WriteListFile(ListPath, ARequest.Items);
          Params := 'a -ttar -y "' + TempTar + '" @"' + ListPath + '"';
          if not RunTool(Tool, Params, ARequest.BaseDirectory, ExitCode) then
            Exit(TOperationOutcome.Create(osFailed, 'Could not start ' + Tool));
          if ExitCode > 1 then
            Exit(TOperationOutcome.Create(osFailed,
              '7-Zip finished with code ' + IntToStr(ExitCode)));
          Params := 'a -tgzip -y "' + ARequest.ArchivePath + '" "' + TempTar + '"';
          if not RunTool(Tool, Params, TempDir, ExitCode) then
            Exit(TOperationOutcome.Create(osFailed, 'Could not start ' + Tool));
          if ExitCode > 1 then
            Exit(TOperationOutcome.Create(osFailed,
              '7-Zip finished with code ' + IntToStr(ExitCode)));
        finally
          if TDirectory.Exists(TempDir) then
            TDirectory.Delete(TempDir, True);
        end;
      end
      else
      begin
        case ARequest.Format of
          afZip: FormatSwitch := '-tzip';
          af7z: FormatSwitch := '-t7z';
          afTar: FormatSwitch := '-ttar';
        else
          FormatSwitch := '-tzip';
        end;
        ListPath := TPath.Combine(TPath.GetTempPath,
          'ff2p-archive-' + IntToHex(Random(MaxInt), 8) + '.lst');
        WriteListFile(ListPath, ARequest.Items);
        try
          Params := 'a ' + FormatSwitch + ' -mx=' +
            IntToStr(Max(0, Min(9, ARequest.Compression))) + ' -y -scsUTF-8 ';
          if not ARequest.Recursive then
            Params := Params + '-r- ';
          Params := Params + '"' + ARequest.ArchivePath + '" @"' + ListPath + '"';
          if not RunTool(Tool, Params, ARequest.BaseDirectory, ExitCode) then
            Exit(TOperationOutcome.Create(osFailed, 'Could not start ' + Tool));
          if ExitCode > 1 then
            Exit(TOperationOutcome.Create(osFailed,
              '7-Zip finished with code ' + IntToStr(ExitCode)));
        finally
          if TFile.Exists(ListPath) then
            TFile.Delete(ListPath);
        end;
      end;
    end;
    Success := True;
    if ARequest.DeleteSources then
      for Index := 0 to High(ARequest.Items) do
      begin
        ItemPath := TPath.Combine(ARequest.BaseDirectory, ARequest.Items[Index]);
        if TDirectory.Exists(ItemPath) then
          TDirectory.Delete(ItemPath, True)
        else if TFile.Exists(ItemPath) then
          TFile.Delete(ItemPath);
      end;
    if Success then
      Result := TOperationOutcome.Create(osSucceeded);
  except
    on E: Exception do
      Result := TOperationOutcome.Create(osFailed, E.Message);
  end;
end;

function TWindowsArchiveEngine.Extract(const ARequest: TArchiveExtractRequest): TOperationOutcome;
var
  Tool, Destination, Params: string;
  ExitCode: Cardinal;
  IsRar: Boolean;
begin
  try
    if not TFile.Exists(ARequest.ArchivePath) then
      Exit(TOperationOutcome.Create(osFailed, 'Archive not found: ' + ARequest.ArchivePath));
    Destination := ARequest.Destination;
    if Destination = '' then
      Destination := ExtractFileDir(ARequest.ArchivePath);
    if ARequest.EachToOwnFolder then
      Destination := TPath.Combine(Destination,
        TPath.GetFileNameWithoutExtension(ARequest.ArchivePath));
    if not TDirectory.Exists(Destination) then
      TDirectory.CreateDirectory(Destination);
    IsRar := SameText(ExtractFileExt(ARequest.ArchivePath), '.rar');
    if IsRar then
    begin
      Tool := RarPath;
      if not TFile.Exists(Tool) then
        Exit(TOperationOutcome.Create(osFailed, 'RAR tool not found: ' + Tool));
      Params := 'x -y ';
      if not ARequest.Overwrite then
        Params := Params + '-o- ';
      Params := Params + '"' + ARequest.ArchivePath + '" "' +
        IncludeTrailingPathDelimiter(Destination) + '"';
      if not RunTool(Tool, Params, ExtractFileDir(ARequest.ArchivePath), ExitCode) then
        Exit(TOperationOutcome.Create(osFailed, 'Could not start ' + Tool));
      if ExitCode > 1 then
        Exit(TOperationOutcome.Create(osFailed,
          'RAR finished with code ' + IntToStr(ExitCode)));
    end
    else
    begin
      Tool := SevenZipPath;
      if not TFile.Exists(Tool) then
        Exit(TOperationOutcome.Create(osFailed, '7-Zip tool not found: ' + Tool));
      Params := 'x -y ';
      if not ARequest.Overwrite then
        Params := Params + '-aos ';
      Params := Params + '-o"' + Destination + '" "' + ARequest.ArchivePath + '"';
      if not RunTool(Tool, Params, ExtractFileDir(ARequest.ArchivePath), ExitCode) then
        Exit(TOperationOutcome.Create(osFailed, 'Could not start ' + Tool));
      if ExitCode > 1 then
        Exit(TOperationOutcome.Create(osFailed,
          '7-Zip finished with code ' + IntToStr(ExitCode)));
    end;
    Result := TOperationOutcome.Create(osSucceeded);
  except
    on E: Exception do
      Result := TOperationOutcome.Create(osFailed, E.Message);
  end;
end;

end.
