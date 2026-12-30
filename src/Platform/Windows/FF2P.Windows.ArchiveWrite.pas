unit FF2P.Windows.ArchiveWrite;

interface

uses
  System.Generics.Collections,
  FF2P.Windows.VerifiedSources,
  FF2P.Core.ArchiveFileSystem,
  FF2P.Core.Archives,
  FF2P.Core.FilePorts,
  FF2P.Core.Operations;

type
  TArchiveWriter = class
  private
    FEngine: IArchiveEngine;
    FCatalog: IArchiveCatalog;
    function ModifyArchive(const AArchivePath, AInternalDirectory: string;
      const ASources: TArray<TFileLocation>; const ARequestName: string;
      AAdd: Boolean; const AContext: TOperationContext;
      const AStored: TArray<Boolean> = nil;
      const AVerified: TList<TVerifiedSource> = nil;
      const AWorkDirs: TList<string> = nil): TOperationOutcome;
  public
    constructor Create(const AEngine: IArchiveEngine;
      const ACatalog: IArchiveCatalog);
    function AddFiles(const AArchivePath, AInternalDirectory: string;
      const ASources: TArray<TFileLocation>; const ARequestName: string;
      const AContext: TOperationContext): TOperationOutcome;
    function StageMove(const AArchivePath, AInternalDirectory: string;
      const ASources: TArray<TFileLocation>; const AContext: TOperationContext;
      out AStored: TArray<Boolean>): TOperationOutcome;
    function DeleteItems(const AArchivePath: string;
      const AInternalPaths: TArray<string>;
      const AContext: TOperationContext): TOperationOutcome;
    function Materialize(const ASourcePath: string; AWholeArchive: Boolean;
      out ALocalPath: string): TOperationOutcome;
  end;

  TArchiveWriteFileCopy = class(TInterfacedObject, IFileCopy)
  private
    FInner: IFileCopy;
    FWriter: TArchiveWriter;
  public
    constructor Create(const AInner: IFileCopy; const AWriter: TArchiveWriter);
    function Copy(const ARequest: TCopyRequest;
      const AContext: TOperationContext): TOperationOutcome;
  end;

  TArchiveWriteFileMove = class(TInterfacedObject, IFileMove)
  private
    FInner: IFileMove;
    FWriter: TArchiveWriter;
  public
    constructor Create(const AInner: IFileMove; const AWriter: TArchiveWriter);
    function Move(const ASources: TArray<TFileLocation>;
      const ADestination: TFileLocation;
      const AContext: TOperationContext): TOperationOutcome;
  end;

  TArchiveWriteFileDelete = class(TInterfacedObject, IFileDelete)
  private
    FInner: IFileDelete;
    FWriter: TArchiveWriter;
  public
    constructor Create(const AInner: IFileDelete; const AWriter: TArchiveWriter);
    function Delete(const ASources: TArray<TFileLocation>;
      ADisposition: TDeleteDisposition;
      const AContext: TOperationContext): TOperationOutcome;
  end;

implementation

uses
  System.IOUtils,
  System.SysUtils,
  Winapi.Windows,
  FF2P.Presentation.TransferConflicts,
  FF2P.Windows.IsoImage,
  FF2P.Core.Signatures,
  FF2P.Windows.Paths;

function UniqueStagedPath(const APath: string): string;
var
  Directory, Stem, Extension: string;
  Index: Integer;
begin
  Directory := ExtractFileDir(APath);
  Extension := ExtractFileExt(APath);
  Stem := ChangeFileExt(ExtractFileName(APath), '');
  Index := 2;
  repeat
    Result := TPath.Combine(Directory,
      Stem + ' (' + IntToStr(Index) + ')' + Extension);
    Inc(Index);
  until not TFile.Exists(Result) and not TDirectory.Exists(Result);
end;

function CopyTreeToStaging(const ASource: string; ATarget: string;
  APolicy: TConflictPolicy; out ASkipped: Boolean): Boolean;
var
  Entry, ChildTarget: string;
  ChildSkipped: Boolean;
begin
  Result := True;
  ASkipped := False;
  if TDirectory.Exists(ATarget) then
  begin
    if APolicy = cpSkip then
    begin
      ASkipped := True;
      Exit;
    end;
    if APolicy = cpKeepBoth then
      ATarget := UniqueStagedPath(ATarget);
  end
  else if TFile.Exists(ATarget) then
  begin
    if APolicy = cpSkip then
    begin
      ASkipped := True;
      Exit;
    end;
    if APolicy = cpKeepBoth then
      ATarget := UniqueStagedPath(ATarget)
    else
      TFile.Delete(ATarget);
  end;
  TDirectory.CreateDirectory(ATarget);
  for Entry in TDirectory.GetFileSystemEntries(ASource) do
  begin
    ChildTarget := TPath.Combine(ATarget, ExtractFileName(Entry));
    if TDirectory.Exists(Entry) then
    begin
      if not CopyTreeToStaging(Entry, ChildTarget, APolicy, ChildSkipped) then
        Exit(False);
      ASkipped := ASkipped or ChildSkipped;
    end
    else
    begin
      if TFile.Exists(ChildTarget) then
      begin
        if (APolicy = cpSkip) or ((APolicy = cpReplaceOlder) and
          (TFile.GetLastWriteTimeUtc(Entry) <= TFile.GetLastWriteTimeUtc(ChildTarget))) then
        begin
          ASkipped := True;
          Continue;
        end;
        if APolicy = cpKeepBoth then
          ChildTarget := UniqueStagedPath(ChildTarget)
        else
          TFile.Delete(ChildTarget);
      end;
      TFile.Copy(Entry, ChildTarget, True);
    end;
  end;
end;

function CopyOneToStaging(const ASource: string; ATarget: string; APolicy: TConflictPolicy;
  out ASkipped: Boolean): Boolean;
var
  TargetName: string;
  Directory: string;
begin
  Result := True;
  ASkipped := False;
  if TDirectory.Exists(ASource) then
  begin
    Result := CopyTreeToStaging(ASource, ATarget, APolicy, ASkipped);
    Exit;
  end;
  if TFile.Exists(ATarget) then
  begin
    if APolicy = cpSkip then
    begin
      ASkipped := True;
      Exit;
    end;
    if APolicy = cpKeepBoth then
      ATarget := UniqueStagedPath(ATarget)
    else if (APolicy = cpReplaceOlder) and
      (TFile.GetLastWriteTimeUtc(ASource) <= TFile.GetLastWriteTimeUtc(ATarget)) then
    begin
      ASkipped := True;
      Exit;
    end
    else
      TFile.Delete(ATarget);
  end;
  Directory := ExtractFileDir(ATarget);
  if Directory <> '' then
    TDirectory.CreateDirectory(Directory);
  TargetName := ExtractFileName(ATarget);
  if TargetName <> '' then
    TFile.Copy(ASource, ATarget, True);
end;

function Repack(const AEngine: IArchiveEngine; const AStaging,
  AArchivePath: string; AAdd, ADelete: Boolean;
  out ASkipped: Boolean; const ATgzTarMemberName, AVolumeLabel: string;
  const AContext: TOperationContext): TOperationOutcome;
var
  Format: TArchiveFormat;
  TempArchive: string;
  Items: TArray<string>;
  Item: string;
  Index: Integer;
  Request: TArchivePackRequest;
begin
  Result := TOperationOutcome.Create(osSucceeded);
  ASkipped := False;
  Format := ArchiveFormatFromExtension(AArchivePath);
  TempArchive := TPath.Combine(ExtractFileDir(ExpandFileName(AArchivePath)),
    'ff2p-archive-edit-' + TGUID.NewGuid.ToString + '.' + ArchiveFormatExtension(Format));
  Items := nil;
  for Item in TDirectory.GetFileSystemEntries(AStaging) do
    Items := Items + [ExtractFileName(Item)];
  if Length(Items) = 0 then
  begin
    if Format = afIso then
      Exit(TOperationOutcome.Create(osFailed, 'Cannot remove the last item from an ISO image'));
    try
      if TFile.Exists(AArchivePath) then
        TFile.Delete(AArchivePath);
      Exit(TOperationOutcome.Create(osSucceeded));
    except
      on E: Exception do
        Exit(TOperationOutcome.Create(osFailed, E.Message));
    end;
  end;
  Request := BuildPackRequest(AStaging, TempArchive, Items, Format, 9, True, False);
  if Format = afIso then
    Request.VolumeLabel := AVolumeLabel;
  if (Format = afTgz) and (ATgzTarMemberName <> '') then
    Request.TgzTarMemberName := ATgzTarMemberName;
  if AContext.IsCancelled then
    Exit(TOperationOutcome.Create(osCancelled));
  Result := AEngine.Pack(Request);
  if Result.Status = osSucceeded then
    Result := AEngine.Test(TempArchive, Request.Password);
  if (Result.Status = osSucceeded) and AContext.IsCancelled then
    Result := TOperationOutcome.Create(osCancelled);
  if Result.Status <> osSucceeded then
  begin
    if TFile.Exists(TempArchive) then
      TFile.Delete(TempArchive);
    Exit;
  end;
  try
    if not MoveFileExW(PWideChar(TempArchive), PWideChar(AArchivePath),
      MOVEFILE_REPLACE_EXISTING or MOVEFILE_WRITE_THROUGH) then
      RaiseLastOSError;
  except
    on E: Exception do
    begin
      Result := TOperationOutcome.Create(osFailed, E.Message);
      Winapi.Windows.DeleteFileW(PWideChar(TempArchive));
    end;
  end;
end;

function RepackTgzFromTar(const AEngine: IArchiveEngine;
  const ASourceTar, AArchivePath: string; out ASkipped: Boolean): TOperationOutcome;
var
  TempArchive: string;
  Request: TArchivePackRequest;
begin
  Result := TOperationOutcome.Create(osSucceeded);
  ASkipped := False;
  TempArchive := TPath.Combine(ExtractFileDir(ExpandFileName(AArchivePath)),
    'ff2p-archive-edit-' + TGUID.NewGuid.ToString + '.tgz');
  Request := Default(TArchivePackRequest);
  Request.ArchivePath := TempArchive;
  Request.BaseDirectory := ExtractFileDir(ASourceTar);
  Request.Items := [ExtractFileName(ASourceTar)];
  Request.Format := afTgz;
  Request.Compression := 9;
  Request.Recursive := False;
  Request.TgzSourceTar := ASourceTar;
  Request.TgzTarMemberName := ExtractFileName(ASourceTar);
  Result := AEngine.Pack(Request);
  if Result.Status = osSucceeded then
    Result := AEngine.Test(TempArchive, Request.Password);
  if Result.Status <> osSucceeded then
  begin
    if TFile.Exists(TempArchive) then
      TFile.Delete(TempArchive);
    Exit;
  end;
  try
    if not MoveFileExW(PWideChar(TempArchive), PWideChar(AArchivePath),
      MOVEFILE_REPLACE_EXISTING or MOVEFILE_WRITE_THROUGH) then
      RaiseLastOSError;
  except
    on E: Exception do
    begin
      if TFile.Exists(TempArchive) then
        try
          TFile.Delete(TempArchive);
        except
        end;
      Result := TOperationOutcome.Create(osFailed, E.Message);
    end;
  end;
end;

function IsTgzSingleTarStaging(const AStaging: string;
  out ATarName: string): Boolean;
var
  Entries: TArray<string>;
begin
  Result := False;
  ATarName := '';
  Entries := TDirectory.GetFileSystemEntries(AStaging);
  if (Length(Entries) = 1) and TFile.Exists(Entries[0]) and
    SameText(ExtractFileExt(Entries[0]), '.tar') then
  begin
    ATarName := ExtractFileName(Entries[0]);
    Result := True;
  end;
end;

function TgzTargetInternal(const AInternal, ATarName: string;
  AAdd: Boolean): string;
var
  Position: Integer;
  First: string;
begin
  Result := AInternal;
  if not AAdd or (ATarName = '') then
    Exit;
  if AInternal = '' then
    Exit(ATarName);
  Position := Pos('\', AInternal);
  if Position > 0 then
    First := Copy(AInternal, 1, Position - 1)
  else
    First := AInternal;
  if SameText(First, ATarName) then
    Result := ATarName + Copy(AInternal, Length(First) + 1, MaxInt)
  else
    Result := ATarName + '\' + AInternal;
end;

function FindNestedArchive(const AStaging, AInternalDirectory: string;
  out ANestedPath, ANestedInternal: string): Boolean;
var
  Normalized, Prefix, Segment, Candidate, Rest: string;
  Segments: TArray<string>;
  I, J: Integer;
begin
  Result := False;
  ANestedPath := '';
  ANestedInternal := '';
  Normalized := NormalizeArchiveInternalPath(AInternalDirectory);
  if Normalized = '' then
    Exit;
  Segments := Normalized.Split(['\']);
  Prefix := AStaging;
  for I := 0 to High(Segments) do
  begin
    Segment := Segments[I];
    Candidate := TPath.Combine(Prefix, Segment);
    if IsArchiveFile(Segment) and TFile.Exists(Candidate) then
    begin
      Rest := '';
      for J := I + 1 to High(Segments) do
      begin
        if Rest <> '' then
          Rest := Rest + '\';
        Rest := Rest + Segments[J];
      end;
      ANestedPath := Candidate;
      ANestedInternal := Rest;
      Exit(True);
    end;
    if not TDirectory.Exists(Candidate) then
      Exit;
    Prefix := Candidate;
  end;
end;

constructor TArchiveWriter.Create(const AEngine: IArchiveEngine;
  const ACatalog: IArchiveCatalog);
begin
  inherited Create;
  FEngine := AEngine;
  FCatalog := ACatalog;
end;

function TArchiveWriter.ModifyArchive(const AArchivePath, AInternalDirectory: string;
  const ASources: TArray<TFileLocation>; const ARequestName: string;
  AAdd: Boolean; const AContext: TOperationContext;
  const AStored: TArray<Boolean>; const AVerified: TList<TVerifiedSource>;
  const AWorkDirs: TList<string>): TOperationOutcome;
var
  Staging, TargetDirectory, TargetPath, SourceName, LocalPath: string;
  Location: TArchiveLocation;
  Source, Selected: TFileLocation;
  Index: Integer;
  Policy: TConflictPolicy;
  Format: TArchiveFormat;
  Skipped, AnyChanged: Boolean;
  CopyOutcome: TOperationOutcome;
  CurrentArchive, Remaining, InternalPrefix: string;
  Internal, RestInternal, NestedPath, TgzTarName, VolumeLabel: string;
  NestedPaths, MoveNames: TArray<string>;
begin
  Result := TOperationOutcome.Create(osSucceeded);
  if not TFile.Exists(AArchivePath) then
    Exit(TOperationOutcome.Create(osFailed, 'Archive not found: ' + AArchivePath));
  Format := ArchiveFormatFromExtension(AArchivePath);
  VolumeLabel := '';
  if (Format = afIso) or (DetectFileSignature(AArchivePath).ArchiveFormat = dafIso) then
  begin
    if Format <> afIso then
      Exit(TOperationOutcome.Create(osFailed, 'Rename this ISO image to .iso before editing'));
    Result := CheckEditableIso(AArchivePath, VolumeLabel);
    if Result.Status <> osSucceeded then
      Exit;
  end;
  if AContext.IsCancelled then
    Exit(TOperationOutcome.Create(osCancelled));
  Staging := TPath.Combine(TPath.GetTempPath,
    'ff2p-archive-edit-' + TGUID.NewGuid.ToString);
  TDirectory.CreateDirectory(Staging);
  try
    if Assigned(AWorkDirs) then
      AWorkDirs.Add(Staging);
    Result := FEngine.Extract(BuildExtractRequest(AArchivePath, Staging,
      aoOverwrite, False));
    if Result.Status <> osSucceeded then
      Exit;
    if AContext.IsCancelled then
      Exit(TOperationOutcome.Create(osCancelled));
    if Format = afIso then
    begin
      Result := CheckIsoStaging(FCatalog, AArchivePath, Staging);
      if Result.Status <> osSucceeded then
        Exit;
    end;
    Internal := NormalizeArchiveInternalPath(AInternalDirectory);
    TgzTarName := '';
    if Format = afTgz then
      IsTgzSingleTarStaging(Staging, TgzTarName);
    if TgzTarName <> '' then
      Internal := TgzTargetInternal(Internal, TgzTarName, AAdd);
    if FindNestedArchive(Staging, Internal, NestedPath, RestInternal) then
    begin
      Result := ModifyArchive(NestedPath, RestInternal, ASources,
        ARequestName, AAdd, AContext, AStored, AVerified, AWorkDirs);
      if Result.Status <> osSucceeded then
        Exit;
      if (Format = afTgz) and (TgzTarName <> '') and
        TFile.Exists(TPath.Combine(Staging, TgzTarName)) then
        Result := RepackTgzFromTar(FEngine,
          TPath.Combine(Staging, TgzTarName), AArchivePath, Skipped)
      else
        Result := Repack(FEngine, Staging, AArchivePath, AAdd, not AAdd,
          Skipped, TgzTarName, VolumeLabel, AContext);
      Exit;
    end;
    TargetDirectory := Staging;
    if AInternalDirectory <> '' then
      TargetDirectory := TPath.Combine(Staging,
        NormalizeArchiveInternalPath(AInternalDirectory));
    TDirectory.CreateDirectory(TargetDirectory);
    if AStored <> nil then
    begin
      Result := PlanMoveNames(ASources, AContext,
        function(const AName: string): Boolean
        var
          Candidate: string;
        begin
          Candidate := TPath.Combine(TargetDirectory, AName);
          Result := FileExists(Candidate) or DirectoryExists(Candidate);
        end, MoveNames);
      if Result.Status <> osSucceeded then
        Exit;
      // Cleanup of an archive member also removes its descendants.
      for Index := 0 to High(MoveNames) do
      begin
        if MoveNames[Index] = '' then
          Continue;
        TargetPath := BuildArchiveLocationPath(AArchivePath,
          IncludeTrailingPathDelimiter(NormalizeArchiveInternalPath(AInternalDirectory)) + MoveNames[Index]);
        for Selected in ASources do
        begin
          Internal := ExcludeTrailingPathDelimiter(ExpandFileName(Selected.Path));
          if SameText(TargetPath, Internal) or
            TargetPath.StartsWith(IncludeTrailingPathDelimiter(Internal), True) then
            Exit(TOperationOutcome.Create(osFailed, 'Move into selected source: ' + TargetPath));
        end;
      end;
    end;
    AnyChanged := False;
    for Index := 0 to High(ASources) do
    begin
      if AContext.IsCancelled then
        Exit(TOperationOutcome.Create(osCancelled));
      Source := ASources[Index];
      if not AAdd then
      begin
        if not ParseArchiveLocation(Source.Path, Location) or
          not Location.IsArchive or (Location.InternalPath = '') then
          Continue;
        Internal := NormalizeArchiveInternalPath(Location.InternalPath);
        if FindNestedArchive(Staging, Internal, NestedPath, RestInternal) and
          (RestInternal <> '') then
        begin
          NestedPaths := [RestInternal];
          Result := DeleteItems(NestedPath, NestedPaths, AContext);
          if Result.Status <> osSucceeded then
            Exit;
          AnyChanged := True;
          Continue;
        end;
        TargetPath := TPath.Combine(Staging, Internal);
        if TDirectory.Exists(TargetPath) then
          TDirectory.Delete(TargetPath, True)
        else if TFile.Exists(TargetPath) then
          TFile.Delete(TargetPath)
        else
          Continue;
        AnyChanged := True;
        Continue;
      end;
      if (AStored <> nil) and (MoveNames[Index] = '') then
        Continue;
      LocalPath := Source.Path;
      if ParseArchiveLocation(Source.Path, Location) and Location.IsArchive and
        (Location.InternalPath <> '') then
      begin
        Result := MaterializeArchiveLocation(FCatalog, Source.Path, False,
          LocalPath);
        if Result.Status <> osSucceeded then
          Exit;
      end;
      SourceName := ExtractFileName(ExcludeTrailingPathDelimiter(LocalPath));
      if (ARequestName <> '') and (Length(ASources) = 1) then
        SourceName := ARequestName;
      if EffectiveItemName(AContext, Index) <> '' then
        SourceName := EffectiveItemName(AContext, Index);
      if AStored <> nil then
        SourceName := MoveNames[Index];
      TargetPath := TPath.Combine(TargetDirectory, SourceName);
      Policy := EffectiveConflictPolicy(AContext, Index);
      if not CopyOneToStaging(LocalPath, TargetPath, Policy, Skipped) then
        Exit(TOperationOutcome.Create(osFailed, 'Could not copy ' + LocalPath));
      if AStored <> nil then
      begin
        AStored[Index] := not Skipped;
        if not Skipped and SameText(LocalPath, Source.Path) then
          VerifySource(LocalPath, TargetPath, AVerified);
      end;
      AnyChanged := AnyChanged or not Skipped;
    end;
    if not AnyChanged then
      Exit(TOperationOutcome.Create(osSucceeded));
    if (Format = afTgz) and (TgzTarName <> '') and
      TFile.Exists(TPath.Combine(Staging, TgzTarName)) then
      Result := RepackTgzFromTar(FEngine, TPath.Combine(Staging, TgzTarName),
        AArchivePath, Skipped)
    else
      Result := Repack(FEngine, Staging, AArchivePath, AAdd, not AAdd,
        Skipped, TgzTarName, VolumeLabel, AContext);
  finally
    if not Assigned(AWorkDirs) and TDirectory.Exists(Staging) then
      TDirectory.Delete(Staging, True);
  end;
end;

function TArchiveWriter.AddFiles(const AArchivePath, AInternalDirectory: string;
  const ASources: TArray<TFileLocation>; const ARequestName: string;
  const AContext: TOperationContext): TOperationOutcome;
begin
  Result := ModifyArchive(AArchivePath, AInternalDirectory, ASources,
    ARequestName, True, AContext);
end;

function TArchiveWriter.StageMove(const AArchivePath, AInternalDirectory: string;
  const ASources: TArray<TFileLocation>; const AContext: TOperationContext;
  out AStored: TArray<Boolean>): TOperationOutcome;
var
  Verified: TList<TVerifiedSource>;
  WorkDirs: TList<string>;
  Index: Integer;
begin
  SetLength(AStored, Length(ASources));
  Verified := TList<TVerifiedSource>.Create;
  WorkDirs := TList<string>.Create;
  try
    try
      Result := ModifyArchive(AArchivePath, AInternalDirectory, ASources, '', True,
        AContext, AStored, Verified, WorkDirs);
    except
      on E: Exception do
        Exit(TOperationOutcome.Create(osFailed, E.Message));
    end;
    if Result.Status <> osSucceeded then
      Exit;
    for Index := 0 to Verified.Count - 1 do
    begin
      if AContext.IsCancelled then
        Exit(TOperationOutcome.Create(osPartial, 'Cancelled after archiving'));
      try
        Verified[Index].RemoveIfUnchanged;
      except
        on E: Exception do
          Exit(TOperationOutcome.Create(osPartial, 'Archive saved. Source retained: ' + E.Message));
      end;
    end;
  finally
    Verified.Free;
    try
      for Index := WorkDirs.Count - 1 downto 0 do
        try
          if TDirectory.Exists(WorkDirs[Index]) then
            TDirectory.Delete(WorkDirs[Index], True);
        except
          on E: Exception do
            if Result.Status = osSucceeded then
              Result := TOperationOutcome.Create(osPartial, E.Message);
        end;
    finally
      WorkDirs.Free;
    end;
  end;
end;

function TArchiveWriter.DeleteItems(const AArchivePath: string;
  const AInternalPaths: TArray<string>;
  const AContext: TOperationContext): TOperationOutcome;
var
  Sources: TArray<TFileLocation>;
  Index: Integer;
begin
  SetLength(Sources, Length(AInternalPaths));
  for Index := 0 to High(AInternalPaths) do
    Sources[Index] := LocalLocation(BuildArchiveLocationPath(AArchivePath,
      AInternalPaths[Index]));
  Result := ModifyArchive(AArchivePath, '', Sources, '', False, AContext);
end;

function TArchiveWriter.Materialize(const ASourcePath: string; AWholeArchive: Boolean;
  out ALocalPath: string): TOperationOutcome;
begin
  Result := MaterializeArchiveLocation(FCatalog, ASourcePath, AWholeArchive,
    ALocalPath);
end;

constructor TArchiveWriteFileCopy.Create(const AInner: IFileCopy;
  const AWriter: TArchiveWriter);
begin
  inherited Create;
  FInner := AInner;
  FWriter := AWriter;
end;

function TArchiveWriteFileCopy.Copy(const ARequest: TCopyRequest;
  const AContext: TOperationContext): TOperationOutcome;
var
  Destination: TArchiveLocation;
begin
  if ParseArchiveLocation(ARequest.Destination.Path, Destination) and
    Destination.IsArchive then
  begin
    if AContext.Transfer.Enabled then
      Exit(TOperationOutcome.Create(osFailed, 'File masks, CRC and NTFS permissions require a local destination'));
    Exit(FWriter.AddFiles(Destination.ArchivePath, Destination.InternalPath,
      ARequest.Sources, ARequest.Name, AContext));
  end;
  Result := FInner.Copy(ARequest, AContext);
end;

constructor TArchiveWriteFileMove.Create(const AInner: IFileMove;
  const AWriter: TArchiveWriter);
begin
  inherited Create;
  FInner := AInner;
  FWriter := AWriter;
end;

function TArchiveWriteFileMove.Move(const ASources: TArray<TFileLocation>;
  const ADestination: TFileLocation;
  const AContext: TOperationContext): TOperationOutcome;
var
  Destination: TArchiveLocation;
  SourceLocation: TArchiveLocation;
  Groups: TDictionary<string, TArray<string>>;
  InternalPaths: TArray<string>;
  LocalSources: TArray<TFileLocation>;
  Pair: TPair<string, TArray<string>>;
  LocalPath: string;
  Stored: TArray<Boolean>;
  HasSkipped: Boolean;
  Index: Integer;
begin
  if ParseArchiveLocation(ADestination.Path, Destination) and
    Destination.IsArchive then
  begin
    if AContext.Transfer.Enabled then
      Exit(TOperationOutcome.Create(osFailed, 'File masks, CRC and NTFS permissions require a local destination'));
    Result := FWriter.StageMove(Destination.ArchivePath, Destination.InternalPath,
      ASources, AContext, Stored);
    if Result.Status <> osSucceeded then
      Exit;
    Groups := TDictionary<string, TArray<string>>.Create;
    try
      HasSkipped := False;
      for Index := 0 to High(ASources) do
      begin
        if not Stored[Index] then
        begin
          HasSkipped := True;
          Continue;
        end;
        if AContext.IsCancelled then
          Exit(TOperationOutcome.Create(osPartial, 'Cancelled after archiving'));
        if ParseArchiveLocation(ASources[Index].Path, SourceLocation) and
          SourceLocation.IsArchive and (SourceLocation.InternalPath <> '') then
        begin
          if not Groups.TryGetValue(SourceLocation.ArchivePath, InternalPaths) then
            InternalPaths := nil;
          InternalPaths := InternalPaths + [SourceLocation.InternalPath];
          Groups.AddOrSetValue(SourceLocation.ArchivePath, InternalPaths);
        end;
      end;
      for Pair in Groups do
      begin
        Result := FWriter.DeleteItems(Pair.Key, Pair.Value, AContext);
        if Result.Status <> osSucceeded then
          Exit;
      end;
      if HasSkipped then
        Result := TOperationOutcome.Create(osPartial, 'Skipped sources were kept')
      else
        Result := TOperationOutcome.Create(osSucceeded);
    finally
      Groups.Free;
    end;
    Exit;
  end;
  Groups := TDictionary<string, TArray<string>>.Create;
  try
    LocalSources := nil;
    for Index := 0 to High(ASources) do
    begin
      if ParseArchiveLocation(ASources[Index].Path, SourceLocation) and
        SourceLocation.IsArchive and (SourceLocation.InternalPath <> '') then
      begin
        if AContext.Transfer.Enabled then
          Exit(TOperationOutcome.Create(osFailed, 'Filtered or verified move requires local sources'));
        Result := FWriter.Materialize(ASources[Index].Path, True, LocalPath);
        if Result.Status <> osSucceeded then
          Exit;
        LocalSources := LocalSources + [LocalLocation(LocalPath)];
        if not Groups.TryGetValue(SourceLocation.ArchivePath, InternalPaths) then
          InternalPaths := nil;
        InternalPaths := InternalPaths + [SourceLocation.InternalPath];
        Groups.AddOrSetValue(SourceLocation.ArchivePath, InternalPaths);
      end
      else
        LocalSources := LocalSources + [ASources[Index]];
    end;
    if Groups.Count = 0 then
    begin
      Result := FInner.Move(ASources, ADestination, AContext);
      Exit;
    end;
    Result := FInner.Move(LocalSources, ADestination, AContext);
    if Result.Status <> osSucceeded then
      Exit;
    for Pair in Groups do
    begin
      Result := FWriter.DeleteItems(Pair.Key, Pair.Value, AContext);
      if Result.Status <> osSucceeded then
        Exit;
    end;
  finally
    Groups.Free;
  end;
end;

constructor TArchiveWriteFileDelete.Create(const AInner: IFileDelete;
  const AWriter: TArchiveWriter);
begin
  inherited Create;
  FInner := AInner;
  FWriter := AWriter;
end;

function TArchiveWriteFileDelete.Delete(const ASources: TArray<TFileLocation>;
  ADisposition: TDeleteDisposition;
  const AContext: TOperationContext): TOperationOutcome;
var
  Index: Integer;
  Location: TArchiveLocation;
  LocalSources: TArray<TFileLocation>;
  Groups: TDictionary<string, TArray<string>>;
  InternalPaths: TArray<string>;
  Pair: TPair<string, TArray<string>>;
begin
  LocalSources := nil;
  Groups := TDictionary<string, TArray<string>>.Create;
  try
    for Index := 0 to High(ASources) do
      if ParseArchiveLocation(ASources[Index].Path, Location) and
        Location.IsArchive and (Location.InternalPath <> '') then
      begin
        if not Groups.TryGetValue(Location.ArchivePath, InternalPaths) then
          InternalPaths := nil;
        InternalPaths := InternalPaths + [Location.InternalPath];
        Groups.AddOrSetValue(Location.ArchivePath, InternalPaths);
      end
      else
        LocalSources := LocalSources + [ASources[Index]];
    if Length(LocalSources) > 0 then
    begin
      Result := FInner.Delete(LocalSources, ADisposition, AContext);
      if Result.Status <> osSucceeded then
        Exit;
    end;
    for Pair in Groups do
    begin
      Result := FWriter.DeleteItems(Pair.Key, Pair.Value, AContext);
      if Result.Status <> osSucceeded then
        Exit;
    end;
    Result := TOperationOutcome.Create(osSucceeded);
  finally
    Groups.Free;
  end;
end;

end.
