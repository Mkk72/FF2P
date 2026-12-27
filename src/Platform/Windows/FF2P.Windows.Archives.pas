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
    FSettings: TArchiveSettings;
    FProgress: TArchiveProgressHandler;
    FLastPercent: Integer;
    function SevenZipPath: string;
    function RarPath: string;
    function RunTool(const AExecutable, AParameters, AWorkingDirectory: string;
      out AExitCode: Cardinal): Boolean;
    procedure ParseLastPercent(const AText: string);
  public
    constructor Create(const ABaseDirectory: string); overload;
    constructor Create(const ABaseDirectory: string;
      const ASettings: TArchiveSettings); overload;
    function Pack(const ARequest: TArchivePackRequest): TOperationOutcome;
    function Extract(const ARequest: TArchiveExtractRequest): TOperationOutcome;
    function Test(const AArchivePath, APassword: string): TOperationOutcome;
    procedure SetProgressHandler(const AHandler: TArchiveProgressHandler);
  end;

implementation

uses
  System.Classes,
  System.IOUtils,
  System.Math,
  Winapi.Windows;

constructor TWindowsArchiveEngine.Create(const ABaseDirectory: string);
begin
  Create(ABaseDirectory, DefaultArchiveSettings);
end;

constructor TWindowsArchiveEngine.Create(const ABaseDirectory: string;
  const ASettings: TArchiveSettings);
begin
  inherited Create;
  FBaseDirectory := ABaseDirectory;
  FSettings := ASettings;
end;

function TWindowsArchiveEngine.SevenZipPath: string;
var
  Configured: string;
begin
  Configured := FSettings.SevenZipPath.Trim;
  if Configured <> '' then
  begin
    if ExtractFileDrive(Configured) = '' then
      Configured := TPath.Combine(FBaseDirectory, Configured);
    Exit(Configured);
  end;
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
  Security: TSecurityAttributes;
  ReadPipe, WritePipe: THandle;
  Capture: Boolean;
  Buffer: array[0..4095] of AnsiChar;
  Read: DWORD;
  Text, Chunk: string;
begin
  Result := False;
  AExitCode := Cardinal(-1);
  CommandLine := '"' + AExecutable + '" ' + AParameters;
  UniqueString(CommandLine);
  Capture := Assigned(FProgress) and (Pos('-bsp1', AParameters) > 0);
  ReadPipe := 0;
  WritePipe := 0;
  Startup := Default(TStartupInfoW);
  Startup.cb := SizeOf(Startup);
  if Capture then
  begin
    Security := Default(TSecurityAttributes);
    Security.nLength := SizeOf(Security);
    Security.bInheritHandle := True;
    if not CreatePipe(ReadPipe, WritePipe, @Security, 0) then
      Exit(False);
    SetHandleInformation(ReadPipe, HANDLE_FLAG_INHERIT, 0);
    Startup.dwFlags := STARTF_USESTDHANDLES;
    Startup.hStdOutput := WritePipe;
    Startup.hStdError := WritePipe;
    Startup.hStdInput := GetStdHandle(STD_INPUT_HANDLE);
  end;
  if not CreateProcessW(PWideChar(AExecutable), PWideChar(CommandLine), nil, nil, Capture,
    CREATE_NO_WINDOW, nil, PWideChar(AWorkingDirectory), Startup, Process) then
  begin
    if Capture then
    begin
      CloseHandle(ReadPipe);
      CloseHandle(WritePipe);
    end;
    Exit(False);
  end;
  if Capture then
  begin
    CloseHandle(WritePipe);
    FLastPercent := -1;
    Text := '';
    repeat
      if not ReadFile(ReadPipe, Buffer, SizeOf(Buffer), Read, nil) then
        Break;
      if Read = 0 then
        Break;
      SetLength(Chunk, Read);
      Move(Buffer[0], Chunk[1], Read);
      Text := Text + Chunk;
      ParseLastPercent(Text);
    until False;
    CloseHandle(ReadPipe);
  end;
  try
    if WaitForSingleObject(Process.hProcess, INFINITE) <> WAIT_OBJECT_0 then
      Exit(False);
    Result := GetExitCodeProcess(Process.hProcess, AExitCode);
  finally
    CloseHandle(Process.hThread);
    CloseHandle(Process.hProcess);
  end;
end;

procedure TWindowsArchiveEngine.SetProgressHandler(const AHandler: TArchiveProgressHandler);
begin
  FProgress := AHandler;
end;

procedure TWindowsArchiveEngine.ParseLastPercent(const AText: string);
var
  P, J, Value: Integer;
  Digits: string;
begin
  P := AText.LastIndexOf('%');
  if P <= 0 then
    Exit;
  J := P - 1;
  while (J >= 1) and (AText[J] = ' ') do
    Dec(J);
  Digits := '';
  while (J >= 1) and (AText[J] in ['0'..'9']) do
  begin
    Digits := AText[J] + Digits;
    Dec(J);
  end;
  if Digits = '' then
    Exit;
  Value := StrToIntDef(Digits, -1);
  if (Value >= 0) and (Value <= 100) and (Value <> FLastPercent) then
  begin
    FLastPercent := Value;
    if Assigned(FProgress) then
      FProgress(Value);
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
        if ARequest.Password <> '' then
          Params := Params + '-p' + ARequest.Password + ' ';
        if ARequest.VolumeSize > 0 then
          Params := Params + '-v' + IntToStr(ARequest.VolumeSize) + 'm ';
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
        if ARequest.TgzSourceTar <> '' then
        begin
          if not TFile.Exists(ARequest.TgzSourceTar) then
            Exit(TOperationOutcome.Create(osFailed,
              'Tar source not found: ' + ARequest.TgzSourceTar));
          Params := 'a -tgzip -mx=' +
            IntToStr(Max(0, Min(9, ARequest.Compression))) + ' -y ';
          if Assigned(FProgress) then
            Params := Params + '-bsp1 ';
          Params := Params + '"' + ARequest.ArchivePath + '" "' +
            ARequest.TgzSourceTar + '"';
          if not RunTool(Tool, Params, ExtractFileDir(ARequest.TgzSourceTar),
            ExitCode) then
            Exit(TOperationOutcome.Create(osFailed, 'Could not start ' + Tool));
          if ExitCode > 1 then
            Exit(TOperationOutcome.Create(osFailed,
              '7-Zip finished with code ' + IntToStr(ExitCode)));
        end
        else
        begin
          TempDir := TPath.Combine(TPath.GetTempPath,
            'ff2p-archive-' + IntToHex(Random(MaxInt), 8));
          TDirectory.CreateDirectory(TempDir);
          try
            if ARequest.TgzTarMemberName <> '' then
              TempTar := TPath.Combine(TempDir, ARequest.TgzTarMemberName)
            else
              TempTar := TPath.Combine(TempDir,
                TPath.GetFileNameWithoutExtension(ARequest.ArchivePath) + '.tar');
            ListPath := TPath.Combine(TempDir, 'list.txt');
            WriteListFile(ListPath, ARequest.Items);
            Params := 'a -ttar -scsUTF-8 -y ';
            if Assigned(FProgress) then
              Params := Params + '-bsp1 ';
            Params := Params + '"' + TempTar + '" @"' + ListPath + '"';
            if not RunTool(Tool, Params, ARequest.BaseDirectory, ExitCode) then
              Exit(TOperationOutcome.Create(osFailed, 'Could not start ' + Tool));
            if ExitCode > 1 then
              Exit(TOperationOutcome.Create(osFailed,
                '7-Zip finished with code ' + IntToStr(ExitCode)));
            Params := 'a -tgzip -y ';
            if Assigned(FProgress) then
              Params := Params + '-bsp1 ';
            Params := Params + '"' + ARequest.ArchivePath + '" "' + TempTar + '"';
            if not RunTool(Tool, Params, TempDir, ExitCode) then
              Exit(TOperationOutcome.Create(osFailed, 'Could not start ' + Tool));
            if ExitCode > 1 then
              Exit(TOperationOutcome.Create(osFailed,
                '7-Zip finished with code ' + IntToStr(ExitCode)));
          finally
            if TDirectory.Exists(TempDir) then
              TDirectory.Delete(TempDir, True);
          end;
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
          if ARequest.Format = afZip then
          begin
            if FSettings.ZipUnicode then
              Params := Params + '-mcu=on '
            else
              Params := Params + '-mcu=off ';
          end;
          if Assigned(FProgress) then
            Params := Params + '-bsp1 ';
          if FSettings.SevenZipThreads > 0 then
            Params := Params + '-mmt=' + IntToStr(FSettings.SevenZipThreads) + ' ';
          if (ARequest.Format = af7z) and not FSettings.SevenZipSolid then
            Params := Params + '-ms=off ';
          if (ARequest.Format = af7z) and FSettings.SevenZipEncryptNames and
            (ARequest.Password <> '') then
            Params := Params + '-mhe=on ';
          if (ARequest.Format = af7z) and ARequest.Sfx then
            Params := Params + '-sfx"' + ExtractFilePath(Tool) + '7z.sfx" ';
          if ARequest.Password <> '' then
            Params := Params + '-p' + ARequest.Password + ' ';
          if ARequest.VolumeSize > 0 then
            Params := Params + '-v' + IntToStr(ARequest.VolumeSize) + 'm ';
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
      if ARequest.Password <> '' then
        Params := Params + '-p' + ARequest.Password + ' ';
      case ARequest.Overwrite of
        aoSkip: Params := Params + '-o- ';
        aoOverwrite, aoRename: Params := Params + '-o+ ';
      end;
      Params := Params + '"' + ARequest.ArchivePath + '"';
      if (ARequest.Mask <> '') and (ARequest.Mask <> '*.*') then
        Params := Params + ' "' + ARequest.Mask + '"';
      Params := Params + ' "' + IncludeTrailingPathDelimiter(Destination) + '"';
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
      if Assigned(FProgress) then
        Params := Params + '-bsp1 ';
      if ARequest.Password <> '' then
        Params := Params + '-p' + ARequest.Password + ' ';
      case ARequest.Overwrite of
        aoSkip: Params := Params + '-aos ';
        aoRename: Params := Params + '-aou ';
      end;
      Params := Params + '-o"' + Destination + '" "' + ARequest.ArchivePath + '"';
      if (ARequest.Mask <> '') and (ARequest.Mask <> '*.*') then
        Params := Params + ' "' + ARequest.Mask + '"';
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

function TWindowsArchiveEngine.Test(const AArchivePath, APassword: string): TOperationOutcome;
var
  Tool, Params: string;
  ExitCode: Cardinal;
  IsRar: Boolean;
begin
  try
    if not TFile.Exists(AArchivePath) then
      Exit(TOperationOutcome.Create(osFailed, 'Archive not found: ' + AArchivePath));
    IsRar := SameText(ExtractFileExt(AArchivePath), '.rar');
    if IsRar then
    begin
      Tool := RarPath;
      if not TFile.Exists(Tool) then
        Exit(TOperationOutcome.Create(osFailed, 'RAR tool not found: ' + Tool));
      Params := 't -y ';
      if APassword <> '' then
        Params := Params + '-p' + APassword + ' ';
      Params := Params + '"' + AArchivePath + '"';
    end
    else
    begin
      Tool := SevenZipPath;
      if not TFile.Exists(Tool) then
        Exit(TOperationOutcome.Create(osFailed, '7-Zip tool not found: ' + Tool));
      Params := 't -y ';
      if Assigned(FProgress) then
        Params := Params + '-bsp1 ';
      if APassword <> '' then
        Params := Params + '-p' + APassword + ' ';
      Params := Params + '"' + AArchivePath + '"';
    end;
    if not RunTool(Tool, Params, ExtractFileDir(AArchivePath), ExitCode) then
      Exit(TOperationOutcome.Create(osFailed, 'Could not start ' + Tool));
    if ExitCode > 1 then
      Exit(TOperationOutcome.Create(osFailed,
        'Archive test failed with code ' + IntToStr(ExitCode)));
    Result := TOperationOutcome.Create(osSucceeded);
  except
    on E: Exception do
      Result := TOperationOutcome.Create(osFailed, E.Message);
  end;
end;

end.
