unit FF2P.Windows.FileCopy;

interface

uses
  System.SysUtils,
  Winapi.Windows,
  FF2P.Core.FilePorts,
  FF2P.Core.Operations,
  FF2P.Presentation.TransferConflicts,
  FF2P.Windows.Conflicts,
  FF2P.Windows.Paths,
  FF2P.Windows.ShellSession;

type
  TCopyFileEx = class(TInterfacedObject, IFileCopy)
  private
    FSettings: TShellSettings;
    FMetadata: IConflictMetadata;
  public
    constructor Create(const ASettings: TShellSettings);
    function Copy(const ARequest: TCopyRequest;
      const AContext: TOperationContext): TOperationOutcome;
  end;

  TFileCopyRouter = class(TInterfacedObject, IFileCopy)
  private
    FForeground, FBackground: IFileCopy;
  public
    constructor Create(const AForeground, ABackground: IFileCopy);
    function Copy(const ARequest: TCopyRequest;
      const AContext: TOperationContext): TOperationOutcome;
  end;

implementation

uses
  System.IOUtils;

function CanonicalDirectory(const APath: string): string;
var
  Current, Parent, Tail: string;
  Handle: THandle;
  LengthNeeded: DWORD;
begin
  Current := ExcludeTrailingPathDelimiter(TPath.GetFullPath(APath));
  Tail := '';
  // Resolve the existing parent as well as the source so junctions and
  // short names cannot turn a distinct-looking destination into recursion.
  while not DirectoryExists(Current) do
  begin
    Parent := ExcludeTrailingPathDelimiter(ExtractFileDir(Current));
    if (Parent = '') or SameText(Current, Parent) then
      Break;
    Tail := PathDelim + ExtractFileName(Current) + Tail;
    Current := Parent;
  end;
  Result := IncludeTrailingPathDelimiter(Current + Tail);
  Handle := CreateFileW(PWideChar(Current), 0,
    FILE_SHARE_READ or FILE_SHARE_WRITE or FILE_SHARE_DELETE, nil,
    OPEN_EXISTING, FILE_FLAG_BACKUP_SEMANTICS, 0);
  if Handle = INVALID_HANDLE_VALUE then
    Exit;
  try
    LengthNeeded := GetFinalPathNameByHandleW(Handle, nil, 0, 0);
    if LengthNeeded = 0 then
      Exit;
    SetLength(Current, LengthNeeded);
    LengthNeeded := GetFinalPathNameByHandleW(Handle, PWideChar(Current), LengthNeeded, 0);
    if (LengthNeeded > 0) and (LengthNeeded < DWORD(Length(Current))) then
    begin
      SetLength(Current, LengthNeeded);
      Result := IncludeTrailingPathDelimiter(Current + Tail);
    end;
  finally
    CloseHandle(Handle);
  end;
end;

function SameOrDescendant(const ASource, ATarget: string): Boolean;
var
  Source, Target: string;
begin
  Source := IncludeTrailingPathDelimiter(TPath.GetFullPath(ASource));
  Target := IncludeTrailingPathDelimiter(TPath.GetFullPath(ATarget));
  Result := Target.StartsWith(Source, True) or
    CanonicalDirectory(Target).StartsWith(CanonicalDirectory(Source), True);
end;

type
  PCopyFileContext = ^TCopyFileContext;
  TCopyFileContext = record
    Context: TOperationContext;
    SourcePath: string;
  end;

function WaitWhilePaused(const AContext: TOperationContext): Boolean;
begin
  Result := True;
  if not Assigned(AContext.PauseControl) then
    Exit;
  while AContext.PauseControl.IsPaused do
  begin
    if AContext.IsCancelled then
      Exit(False);
    Sleep(25);
  end;
end;

function ProgressRoutine(TotalFileSize, TotalBytesTransferred, StreamSize,
  StreamBytesTransferred: LARGE_INTEGER; StreamNumber, CallbackReason: DWORD;
  SourceFile, DestinationFile: THandle; Data: Pointer): DWORD; stdcall;
var
  Progress: PCopyFileContext;
begin
  Result := PROGRESS_CONTINUE;
  if Data = nil then
    Exit;
  Progress := PCopyFileContext(Data);
  if Progress.Context.IsCancelled then
    Exit(PROGRESS_CANCEL);
  if not WaitWhilePaused(Progress.Context) then
    Exit(PROGRESS_CANCEL);
  if Assigned(Progress.Context.FileProgress) then
    Progress.Context.FileProgress.ReportFile(Progress.SourcePath,
      TotalBytesTransferred.QuadPart, TotalFileSize.QuadPart);
  if Assigned(Progress.Context.Progress) then
    Progress.Context.Progress.Report(TotalBytesTransferred.QuadPart,
      TotalFileSize.QuadPart);
end;

function LocalPathExists(const APath: string): Boolean;
begin
  Result := GetFileAttributesW(PWideChar(APath)) <> INVALID_FILE_ATTRIBUTES;
end;

function CopyOutcome(ASucceeded, ASkipped, AFailed: Integer;
  const AFirstError: string; ACancelled: Boolean): TOperationOutcome;
var
  Details: string;
begin
  Details := '';
  if ASkipped > 0 then
    Details := Format('Skipped: %d', [ASkipped]);
  if AFailed > 0 then
  begin
    if Details <> '' then
      Details := Details + '; ';
    if AFirstError <> '' then
      Details := Details + Format('Failed: %d: %s', [AFailed, AFirstError])
    else
      Details := Details + Format('Failed: %d', [AFailed]);
  end;
  if ACancelled then
  begin
    if ASucceeded > 0 then
      Result := TOperationOutcome.Create(osPartial, Details)
    else
      Result := TOperationOutcome.Create(osCancelled);
    Exit;
  end;
  if AFailed > 0 then
  begin
    if ASucceeded > 0 then
      Result := TOperationOutcome.Create(osPartial, Details)
    else
      Result := TOperationOutcome.Create(osFailed, Details);
  end
  else if ASkipped > 0 then
    Result := TOperationOutcome.Create(osPartial, Details)
  else
    Result := TOperationOutcome.Create(osSucceeded);
end;

constructor TCopyFileEx.Create(const ASettings: TShellSettings);
begin
  inherited Create;
  FSettings := ASettings;
  FMetadata := TWindowsConflictMetadata.Create;
end;

function TCopyFileEx.Copy(const ARequest: TCopyRequest;
  const AContext: TOperationContext): TOperationOutcome;
var
  Source: TFileLocation;
  SourcePath, DestinationDirectory, DestinationPath, DesiredName, FirstError: string;
  SourceAttributes: DWORD;
  IsDirectory: Boolean;
  DestinationLocation: TFileLocation;
  Conflict: TTransferConflict;
  Action: TConflictAction;
  Progress: TCopyFileContext;
  Cancel: BOOL;
  Index, Succeeded, Skipped, Failed, Processed, OutcomeSucceeded, OutcomeSkipped,
    OutcomeFailed: Integer;
  CancelledNow, ItemFailedNow: Boolean;

  procedure ReportItems;
  begin
    if Assigned(AContext.ItemProgress) then
      AContext.ItemProgress.ReportItems(Processed, Length(ARequest.Sources),
        Succeeded, Skipped, Failed);
  end;

  function ExcludedPath(const APath: string): Boolean;
  var
    Index: Integer;
  begin
    if Assigned(ARequest.Exclusions) and ARequest.Exclusions.IsExcluded(APath) then
      Exit(True);
    for Index := 0 to High(ARequest.ExcludedPaths) do
      if SameText(ExcludeTrailingPathDelimiter(ARequest.ExcludedPaths[Index]),
        ExcludeTrailingPathDelimiter(APath)) then
        Exit(True);
    Result := False;
  end;

  function EnsureDirectory(const APath: string; out AError: DWORD): Boolean;
  var
    Attributes: DWORD;
  begin
    if CreateDir(APath) then
      Exit(True);
    AError := GetLastError;
    Attributes := GetFileAttributesW(PWideChar(APath));
    if (Attributes <> INVALID_FILE_ATTRIBUTES) and
      ((Attributes and FILE_ATTRIBUTE_DIRECTORY) <> 0) then
      Exit(True);
    if AError = 0 then
      AError := ERROR_ALREADY_EXISTS;
    Result := False;
  end;

  function ResolveNestedConflict(const ASourcePath, ADestinationPath: string;
    APolicy: TConflictPolicy; out ATargetPath: string): Boolean;
  var
    SourceLocation, TargetLocation: TFileLocation;
    NestedConflict: TTransferConflict;
    NestedAction: TConflictAction;
  begin
    ATargetPath := ADestinationPath;
    SourceLocation := Default(TFileLocation);
    SourceLocation.Path := ASourcePath;
    TargetLocation := SourceLocation;
    TargetLocation.Path := ADestinationPath;
    if FMetadata.TryDescribe(SourceLocation, TargetLocation, NestedConflict) then
    begin
      NestedAction := TConflictResolver.ApplyPolicy(NestedConflict, APolicy);
      if NestedAction = caSkip then
        Exit(False);
      if NestedAction = caRename then
        ATargetPath := UniqueConflictPath(ADestinationPath,
          NestedConflict.SourceIsDirectory, LocalPathExists);
    end;
    Result := True;
  end;

  procedure CopyOneFile(const ASourcePath, ADestinationPath: string);
  var
    ErrorCode: Integer;
  begin
    Progress.SourcePath := ASourcePath;
    Cancel := False;
    if not CopyFileExW(PWideChar(ASourcePath), PWideChar(ADestinationPath),
      @ProgressRoutine, @Progress, @Cancel, 0) then
    begin
      ErrorCode := GetLastError;
      if (ErrorCode = ERROR_REQUEST_ABORTED) or AContext.IsCancelled then
      begin
        CancelledNow := True;
        Exit;
      end;
      Inc(OutcomeFailed);
      ItemFailedNow := True;
      if FirstError = '' then
        FirstError := Format('Cannot copy %s (%d)', [ASourcePath, ErrorCode]);
    end
    else
      Inc(OutcomeSucceeded);
  end;

  procedure CopyTree(const ASourceDirectory, ADestinationDirectory: string;
    APolicy: TConflictPolicy);
  var
    Search: TSearchRec;
    SourceChild, DestinationChild, TargetPath: string;
    ErrorCode: DWORD;
    ChildIsDirectory: Boolean;
  begin
    if not EnsureDirectory(ADestinationDirectory, ErrorCode) then
    begin
      Inc(OutcomeFailed);
      ItemFailedNow := True;
      if FirstError = '' then
        FirstError := Format('Cannot create %s (%d)', [ADestinationDirectory, ErrorCode]);
      Exit;
    end;
    Inc(OutcomeSucceeded);
    if System.SysUtils.FindFirst(IncludeTrailingPathDelimiter(ASourceDirectory) + '*', faAnyFile, Search) <> 0 then
    begin
      ErrorCode := GetLastError;
      Inc(OutcomeFailed);
      ItemFailedNow := True;
      if FirstError = '' then
        FirstError := Format('Cannot read %s (%d)', [ASourceDirectory, ErrorCode]);
      Exit;
    end;
    try
      repeat
        if (Search.Name = '.') or (Search.Name = '..') then
          Continue;
        if not WaitWhilePaused(AContext) or AContext.IsCancelled then
        begin
          CancelledNow := True;
          Exit;
        end;
        SourceChild := IncludeTrailingPathDelimiter(ASourceDirectory) + Search.Name;
        DestinationChild := IncludeTrailingPathDelimiter(ADestinationDirectory) + Search.Name;
        if ExcludedPath(SourceChild) then
          Continue;
        if not ResolveNestedConflict(SourceChild, DestinationChild, APolicy, TargetPath) then
        begin
          Inc(OutcomeSkipped);
          Continue;
        end;
        ChildIsDirectory := (Search.Attr and faDirectory) <> 0;
        if ChildIsDirectory then
        begin
          if (Search.Attr and Integer(FILE_ATTRIBUTE_REPARSE_POINT)) <> 0 then
          begin
            Inc(OutcomeSkipped);
            Continue;
          end;
          CopyTree(SourceChild, TargetPath, APolicy);
          if CancelledNow then
            Exit;
        end
        else
        begin
          CopyOneFile(SourceChild, TargetPath);
          if CancelledNow then
            Exit;
        end;
      until System.SysUtils.FindNext(Search) <> 0;
    finally
      System.SysUtils.FindClose(Search);
    end;
  end;

begin
  if Length(ARequest.Sources) = 0 then
    Exit(TOperationOutcome.Create(osFailed, 'No files were selected'));
  DestinationDirectory := RequireLocalPath(ARequest.Destination);
  Progress.Context := AContext;
  Succeeded := 0;
  Skipped := 0;
  Failed := 0;
  OutcomeSucceeded := 0;
  OutcomeSkipped := 0;
  OutcomeFailed := 0;
  Processed := 0;
  FirstError := '';
  CancelledNow := False;
  ReportItems;
  for Index := 0 to High(ARequest.Sources) do
  begin
    if not WaitWhilePaused(AContext) or AContext.IsCancelled then
    begin
      CancelledNow := True;
      Break;
    end;
    Source := ARequest.Sources[Index];
    SourcePath := RequireLocalPath(Source);
    if ExcludedPath(SourcePath) then
    begin
      Inc(Processed);
      ReportItems;
      Continue;
    end;
    SourceAttributes := GetFileAttributesW(PWideChar(ExcludeTrailingPathDelimiter(SourcePath)));
    IsDirectory := (SourceAttributes <> INVALID_FILE_ATTRIBUTES) and
      ((SourceAttributes and FILE_ATTRIBUTE_DIRECTORY) <> 0);
    DesiredName := EffectiveItemName(AContext, Index);
    if DesiredName = '' then
    begin
      DesiredName := ExtractFileName(ExcludeTrailingPathDelimiter(SourcePath));
      if ARequest.Name <> '' then
        DesiredName := ApplyNameMask(DesiredName, ARequest.Name);
    end;
    DestinationPath := IncludeTrailingPathDelimiter(DestinationDirectory) + DesiredName;
    DestinationLocation := Source;
    DestinationLocation.Path := DestinationPath;
    if FMetadata.TryDescribe(Source, DestinationLocation, Conflict) then
    begin
      Action := TConflictResolver.ApplyPolicy(Conflict,
        EffectiveConflictPolicy(AContext, Index));
      if Action = caSkip then
      begin
        Inc(Skipped);
        Inc(OutcomeSkipped);
        Inc(Processed);
        ReportItems;
        Continue;
      end;
      if Action = caRename then
      begin
        DestinationPath := UniqueConflictPath(DestinationPath, Conflict.SourceIsDirectory,
          LocalPathExists);
        DestinationLocation.Path := DestinationPath;
      end;
    end;
    if IsDirectory and SameOrDescendant(SourcePath, DestinationPath) then
      Exit(CopyOutcome(OutcomeSucceeded, OutcomeSkipped, OutcomeFailed + 1,
        'Cannot copy a folder into itself: ' + SourcePath, False));
    if FSettings.MutationRoot <> '' then
      RequireContainedPath(FSettings.MutationRoot, DestinationPath);
    ItemFailedNow := False;
    if IsDirectory then
    begin
      CopyTree(ExcludeTrailingPathDelimiter(SourcePath),
        ExcludeTrailingPathDelimiter(DestinationPath),
        EffectiveConflictPolicy(AContext, Index));
      if CancelledNow then
        Break;
    end
    else
    begin
      CopyOneFile(SourcePath, DestinationPath);
      if CancelledNow then
        Break;
    end;
    if ItemFailedNow then
      Inc(Failed)
    else
      Inc(Succeeded);
    Inc(Processed);
    ReportItems;
  end;
  ReportItems;
  Result := CopyOutcome(OutcomeSucceeded, OutcomeSkipped, OutcomeFailed, FirstError,
    CancelledNow);
end;

constructor TFileCopyRouter.Create(const AForeground, ABackground: IFileCopy);
begin
  inherited Create;
  FForeground := AForeground;
  FBackground := ABackground;
end;

function TFileCopyRouter.Copy(const ARequest: TCopyRequest;
  const AContext: TOperationContext): TOperationOutcome;
begin
  if AContext.SuppressProgressUi or AContext.Unattended then
    Result := FBackground.Copy(ARequest, AContext)
  else
    Result := FForeground.Copy(ARequest, AContext);
end;

end.
