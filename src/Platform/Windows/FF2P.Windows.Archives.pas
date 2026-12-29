unit FF2P.Windows.Archives;

interface

uses
  System.SysUtils,
  FF2P.Core.Archives,
  FF2P.Core.Operations;

type
  TVerifiedArchiveSource = record
  private
    FPath, FExtracted: string;
    FDirectory: Boolean;
  public
    class function Verify(const ASource, ACopy: string): TVerifiedArchiveSource; static;
    procedure RemoveIfUnchanged;
  end;

  TWindowsArchiveEngine = class(TInterfacedObject, IArchiveEngine)
  private
    FBaseDirectory: string;
    FSettings: TArchiveSettings;
    FProgress: TArchiveProgressHandler;
    FLastPercent: Integer;
    function PackStaged(const ARequest: TArchivePackRequest): TOperationOutcome;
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
  System.Generics.Collections,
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

function MatchesExtracted(const ASource: TStream; const ACopy: string): Boolean;
var
  Saved: TFileStream;
  Buffer1, Buffer2: TBytes;
  Count: Integer;
begin
  Result := False;
  Saved := TFileStream.Create(ACopy, fmOpenRead or fmShareDenyWrite);
  try
    if ASource.Size <> Saved.Size then
      Exit;
    SetLength(Buffer1, 65536);
    SetLength(Buffer2, Length(Buffer1));
    repeat
      Count := ASource.Read(Buffer1[0], Length(Buffer1));
      if (Saved.Read(Buffer2[0], Count) <> Count) or
        not CompareMem(@Buffer1[0], @Buffer2[0], Count) then
        Exit;
    until Count = 0;
    Result := True;
  finally
    Saved.Free;
  end;
end;

class function TVerifiedArchiveSource.Verify(const ASource, ACopy: string): TVerifiedArchiveSource;
var
  Source: TFileStream;
begin
  if (FileGetAttr(ASource) and FILE_ATTRIBUTE_REPARSE_POINT) <> 0 then
    raise EInOutError.Create('Cannot verify link or missing source: ' + ASource);
  Result.FPath := ASource;
  Result.FExtracted := ACopy;
  Result.FDirectory := TDirectory.Exists(ASource);
  if Result.FDirectory then
  begin
    if not TDirectory.Exists(ACopy) then
      raise EInOutError.Create('Directory missing from archive: ' + ASource);
    Exit;
  end;
  Source := TFileStream.Create(ASource, fmOpenRead or fmShareDenyWrite);
  try
    if not MatchesExtracted(Source, ACopy) then
      raise EInOutError.Create('File missing or changed during packing: ' + ASource);
  finally
    Source.Free;
  end;
end;

function SetDeletionInfo(AFile: THandle; AClass: Integer; AData: Pointer;
  ASize: DWORD): BOOL; stdcall; external 'kernel32.dll' name 'SetFileInformationByHandle';

procedure TVerifiedArchiveSource.RemoveIfUnchanged;
const
  FileDispositionInfo = 4;
  DeleteAccess = $00010000;
var
  Handle: THandle;
  Source: THandleStream;
  MarkDelete: BOOL;
  Info: TByHandleFileInformation;
begin
  if FDirectory then
  begin
    if not RemoveDirectoryW(PWideChar(FPath)) then
      RaiseLastOSError;
    Exit;
  end;
  // Compare and mark the very same file for deletion. Deny concurrent writes and renames.
  Handle := CreateFileW(PWideChar(FPath), GENERIC_READ or DeleteAccess, FILE_SHARE_READ,
    nil, OPEN_EXISTING, FILE_FLAG_OPEN_REPARSE_POINT or FILE_FLAG_SEQUENTIAL_SCAN, 0);
  if Handle = INVALID_HANDLE_VALUE then
    RaiseLastOSError;
  try
    if not GetFileInformationByHandle(Handle, Info) then
      RaiseLastOSError;
    if (Info.dwFileAttributes and FILE_ATTRIBUTE_REPARSE_POINT) <> 0 then
      raise EInOutError.Create('Source became a link: ' + FPath);
    Source := THandleStream.Create(Handle);
    try
      if not MatchesExtracted(Source, FExtracted) then
        raise EInOutError.Create('Source changed after verification: ' + FPath);
      MarkDelete := True;
      if not SetDeletionInfo(Handle, FileDispositionInfo, @MarkDelete, SizeOf(MarkDelete)) then
        RaiseLastOSError;
    finally
      Source.Free;
    end;
  finally
    CloseHandle(Handle);
  end;
end;

procedure VerifySource(const ASource, ACopy: string; const AVerified: TList<TVerifiedArchiveSource>);
var
  Entry: string;
  Verified: TVerifiedArchiveSource;
begin
  Verified := TVerifiedArchiveSource.Verify(ASource, ACopy);
  if Verified.FDirectory then
    for Entry in TDirectory.GetFileSystemEntries(ASource) do
      VerifySource(Entry, TPath.Combine(ACopy, ExtractFileName(Entry)), AVerified);
  AVerified.Add(Verified);
end;

function TWindowsArchiveEngine.Pack(const ARequest: TArchivePackRequest): TOperationOutcome;
var
  Pending: TArchivePackRequest;
  Destination, Work, Staged, FirstVolume, Output, VerifiedDir, Item, Source: string;
  Outputs: TArray<string>;
  Verified: TList<TVerifiedArchiveSource>;
  Index: Integer;
begin
  try
    if Length(ARequest.Items) = 0 then
      Exit(TOperationOutcome.Create(osFailed, 'No files selected for archiving'));
    if not TDirectory.Exists(ARequest.BaseDirectory) then
      Exit(TOperationOutcome.Create(osFailed, 'Directory not found: ' + ARequest.BaseDirectory));
    if ARequest.ArchivePath.Trim = '' then
      Exit(TOperationOutcome.Create(osFailed, 'Archive path is empty'));
    Destination := ExpandFileName(ARequest.ArchivePath);
    Work := TPath.Combine(ExtractFileDir(Destination), 'ff2p-pack-' + TGUID.NewGuid.ToString);
    for Item in ARequest.Items do
    begin
      Source := ExcludeTrailingPathDelimiter(ExpandFileName(TPath.Combine(ARequest.BaseDirectory, Item)));
      if SameText(Destination, Source) or
        Destination.StartsWith(IncludeTrailingPathDelimiter(Source), True) then
        Exit(TOperationOutcome.Create(osFailed, 'Archive destination is inside the selection'));
      if ARequest.DeleteSources and not Source.StartsWith(
        IncludeTrailingPathDelimiter(ExpandFileName(ARequest.BaseDirectory)), True) then
        Exit(TOperationOutcome.Create(osFailed, 'Source outside the packing directory'));
    end;
    if not CreateDir(Work) then
      RaiseLastOSError;
    Verified := TList<TVerifiedArchiveSource>.Create;
    try
      Pending := ARequest;
      Pending.ArchivePath := TPath.Combine(Work, ExtractFileName(Destination));
      Pending.DeleteSources := False;
      Result := PackStaged(Pending);
      if Result.Status <> osSucceeded then
        Exit;
      Outputs := TDirectory.GetFiles(Work);
      if Length(Outputs) = 0 then
        Exit(TOperationOutcome.Create(osFailed, 'Archiver produced no output'));
      TArray.Sort<string>(Outputs);
      FirstVolume := Outputs[0];
      if (ARequest.VolumeSize = 0) and ((Length(Outputs) <> 1) or
        not SameText(FirstVolume, Pending.ArchivePath)) then
        Exit(TOperationOutcome.Create(osFailed, 'Unexpected archive output name'));
      Result := Test(FirstVolume, ARequest.Password);
      if Result.Status <> osSucceeded then
        Exit;
      if ARequest.DeleteSources then
      begin
        VerifiedDir := TPath.Combine(Work, 'verify');
        Result := Extract(BuildExtractRequest(FirstVolume, VerifiedDir, aoOverwrite, False,
          '', ARequest.Password));
        if Result.Status <> osSucceeded then
          Exit;
        for Item in ARequest.Items do
        begin
          Source := ExpandFileName(TPath.Combine(ARequest.BaseDirectory, Item));
          VerifySource(Source, TPath.Combine(VerifiedDir, ExtractRelativePath(
            IncludeTrailingPathDelimiter(ExpandFileName(ARequest.BaseDirectory)), Source)), Verified);
        end;
      end;
      if ARequest.VolumeSize > 0 then
      begin
        // Never mix a new set of volumes with an existing set.
        for Staged in Outputs do
          if FileExists(TPath.Combine(ExtractFileDir(Destination), ExtractFileName(Staged))) then
            Exit(TOperationOutcome.Create(osFailed, 'Volume already exists: ' + ExtractFileName(Staged)));
        for Staged in Outputs do
        begin
          Output := TPath.Combine(ExtractFileDir(Destination), ExtractFileName(Staged));
          TFile.Move(Staged, Output);
        end;
      end
      else if not MoveFileExW(PWideChar(FirstVolume), PWideChar(Destination),
        MOVEFILE_REPLACE_EXISTING or MOVEFILE_WRITE_THROUGH) then
        RaiseLastOSError;
      // The archive is published. Stop on the first changed, busy or non-empty source.
      for Index := 0 to Verified.Count - 1 do
      try
        Verified[Index].RemoveIfUnchanged;
      except
        on E: Exception do
          Exit(TOperationOutcome.Create(osPartial,
            'Archive saved. Source retained: ' + Verified[Index].FPath + ' (' + E.Message + ')'));
      end;
      Result := TOperationOutcome.Create(osSucceeded);
    finally
      Verified.Free;
      if TDirectory.Exists(Work) then
        TDirectory.Delete(Work, True);
    end;
  except
    on E: Exception do
      Result := TOperationOutcome.Create(osFailed, E.Message);
  end;
end;

function TWindowsArchiveEngine.PackStaged(const ARequest: TArchivePackRequest): TOperationOutcome;
var
  ListPath, TempDir, TempTar, Tool, Params, FormatSwitch: string;
  ExitCode: Cardinal;
begin
  try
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
          if ExitCode <> 0 then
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
            if ExitCode <> 0 then
              Exit(TOperationOutcome.Create(osFailed,
                '7-Zip finished with code ' + IntToStr(ExitCode)));
            Params := 'a -tgzip -y ';
            if Assigned(FProgress) then
              Params := Params + '-bsp1 ';
            Params := Params + '"' + ARequest.ArchivePath + '" "' + TempTar + '"';
            if not RunTool(Tool, Params, TempDir, ExitCode) then
              Exit(TOperationOutcome.Create(osFailed, 'Could not start ' + Tool));
            if ExitCode <> 0 then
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
          if ExitCode <> 0 then
            Exit(TOperationOutcome.Create(osFailed,
              '7-Zip finished with code ' + IntToStr(ExitCode)));
        finally
          if TFile.Exists(ListPath) then
            TFile.Delete(ListPath);
        end;
      end;
    end;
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
        aoOverwrite: Params := Params + '-o+ ';
        aoRename: Params := Params + '-or ';
      end;
      Params := Params + '"' + ARequest.ArchivePath + '"';
      if (ARequest.Mask <> '') and (ARequest.Mask <> '*.*') then
        Params := Params + ' "' + ARequest.Mask + '"';
      Params := Params + ' "' + IncludeTrailingPathDelimiter(Destination) + '"';
      if not RunTool(Tool, Params, ExtractFileDir(ARequest.ArchivePath), ExitCode) then
        Exit(TOperationOutcome.Create(osFailed, 'Could not start ' + Tool));
      if ExitCode <> 0 then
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
      if ExitCode <> 0 then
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
    if ExitCode <> 0 then
      Exit(TOperationOutcome.Create(osFailed,
        'Archive test failed with code ' + IntToStr(ExitCode)));
    Result := TOperationOutcome.Create(osSucceeded);
  except
    on E: Exception do
      Result := TOperationOutcome.Create(osFailed, E.Message);
  end;
end;

end.
