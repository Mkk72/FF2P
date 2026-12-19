unit FF2P.Windows.ArchiveWrite;

interface

uses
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
      AAdd: Boolean; const AContext: TOperationContext): TOperationOutcome;
  public
    constructor Create(const AEngine: IArchiveEngine;
      const ACatalog: IArchiveCatalog);
    function AddFiles(const AArchivePath, AInternalDirectory: string;
      const ASources: TArray<TFileLocation>; const ARequestName: string;
      const AContext: TOperationContext): TOperationOutcome;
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
  System.Generics.Collections,
  System.IOUtils,
  System.SysUtils,
  Winapi.Windows,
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
  Entry, TargetEntry, ChildTarget: string;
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
      if not CopyTreeToStaging(Entry, ChildTarget, APolicy, ASkipped) then
        Exit(False);
    end
    else
    begin
      if TFile.Exists(ChildTarget) then
      begin
        if APolicy = cpSkip then
          Continue;
        if APolicy = cpKeepBoth then
          ChildTarget := UniqueStagedPath(ChildTarget)
        else if (APolicy = cpReplaceOlder) and
          (TFile.GetLastWriteTimeUtc(Entry) <= TFile.GetLastWriteTimeUtc(ChildTarget)) then
          Continue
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
  out ASkipped: Boolean): TOperationOutcome;
var
  Format: TArchiveFormat;
  TempArchive: string;
  Items: TArray<string>;
  Item: string;
  Index: Integer;
begin
  Result := TOperationOutcome.Create(osSucceeded);
  ASkipped := False;
  Format := ArchiveFormatFromExtension(AArchivePath);
  TempArchive := TPath.Combine(TPath.GetTempPath,
    'ff2p-archive-edit-' + IntToHex(Random(MaxInt), 8) + '.' + ArchiveFormatExtension(Format));
  Items := nil;
  for Item in TDirectory.GetFileSystemEntries(AStaging) do
    Items := Items + [ExtractFileName(Item)];
  if Length(Items) = 0 then
  begin
    try
      if TFile.Exists(AArchivePath) then
        TFile.Delete(AArchivePath);
      Exit(TOperationOutcome.Create(osSucceeded));
    except
      on E: Exception do
        Exit(TOperationOutcome.Create(osFailed, E.Message));
    end;
  end;
  Result := AEngine.Pack(BuildPackRequest(AStaging, TempArchive, Items, Format,
    9, True, False));
  if Result.Status <> osSucceeded then
    Exit;
  try
    if TFile.Exists(AArchivePath) then
      TFile.Delete(AArchivePath);
    TFile.Move(TempArchive, AArchivePath);
  except
    on E: Exception do
      Result := TOperationOutcome.Create(osFailed, E.Message);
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
  AAdd: Boolean; const AContext: TOperationContext): TOperationOutcome;
var
  Staging, TargetDirectory, TargetPath, SourceName, LocalPath: string;
  Location: TArchiveLocation;
  Source: TFileLocation;
  Index: Integer;
  Policy: TConflictPolicy;
  Skipped, AnyChanged: Boolean;
  CopyOutcome: TOperationOutcome;
  CurrentArchive, Remaining, InternalPrefix: string;
  Internal, FirstSegment, RestInternal, NestedPath: string;
  NestedPaths: TArray<string>;
  Position: Integer;
begin
  Result := TOperationOutcome.Create(osSucceeded);
  if not TFile.Exists(AArchivePath) then
    Exit(TOperationOutcome.Create(osFailed, 'Archive not found: ' + AArchivePath));
  Staging := TPath.Combine(TPath.GetTempPath,
    'ff2p-archive-edit-' + IntToHex(Random(MaxInt), 8));
  TDirectory.CreateDirectory(Staging);
  try
    Result := FEngine.Extract(BuildExtractRequest(AArchivePath, Staging,
      aoOverwrite, False));
    if Result.Status <> osSucceeded then
      Exit;
    Internal := NormalizeArchiveInternalPath(AInternalDirectory);
    Position := Pos('\', Internal);
    if Position > 0 then
    begin
      FirstSegment := Copy(Internal, 1, Position - 1);
      RestInternal := Copy(Internal, Position + 1, MaxInt);
    end
    else
    begin
      FirstSegment := Internal;
      RestInternal := '';
    end;
    if (FirstSegment <> '') and IsArchiveFile(FirstSegment) then
    begin
      NestedPath := TPath.Combine(Staging, FirstSegment);
      if TFile.Exists(NestedPath) then
      begin
        Result := ModifyArchive(NestedPath, RestInternal, ASources,
          ARequestName, AAdd, AContext);
        if Result.Status <> osSucceeded then
          Exit;
        Result := Repack(FEngine, Staging, AArchivePath, AAdd, not AAdd,
          Skipped);
        Exit;
      end;
    end;
    TargetDirectory := Staging;
    if AInternalDirectory <> '' then
      TargetDirectory := TPath.Combine(Staging,
        NormalizeArchiveInternalPath(AInternalDirectory));
    TDirectory.CreateDirectory(TargetDirectory);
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
        Position := Pos('\', Internal);
        if Position > 0 then
        begin
          FirstSegment := Copy(Internal, 1, Position - 1);
          RestInternal := Copy(Internal, Position + 1, MaxInt);
        end
        else
        begin
          FirstSegment := Internal;
          RestInternal := '';
        end;
        if (FirstSegment <> '') and (RestInternal <> '') and
          IsArchiveFile(FirstSegment) then
        begin
          NestedPath := TPath.Combine(Staging, FirstSegment);
          if TFile.Exists(NestedPath) then
          begin
            NestedPaths := [RestInternal];
            Result := DeleteItems(NestedPath, NestedPaths, AContext);
            if Result.Status <> osSucceeded then
              Exit;
            AnyChanged := True;
            Continue;
          end;
        end;
        TargetPath := TPath.Combine(Staging,
          NormalizeArchiveInternalPath(Location.InternalPath));
        if TDirectory.Exists(TargetPath) then
          TDirectory.Delete(TargetPath, True)
        else if TFile.Exists(TargetPath) then
          TFile.Delete(TargetPath)
        else
          Continue;
        AnyChanged := True;
        Continue;
      end;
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
      TargetPath := TPath.Combine(TargetDirectory, SourceName);
      Policy := EffectiveConflictPolicy(AContext, Index);
      if not CopyOneToStaging(LocalPath, TargetPath, Policy, Skipped) then
        Exit(TOperationOutcome.Create(osFailed, 'Could not copy ' + LocalPath));
      if not Skipped then
        AnyChanged := True;
    end;
    if not AnyChanged then
      Exit(TOperationOutcome.Create(osSucceeded));
    Result := Repack(FEngine, Staging, AArchivePath, AAdd, not AAdd, Skipped);
  finally
    if TDirectory.Exists(Staging) then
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
    Exit(FWriter.AddFiles(Destination.ArchivePath, Destination.InternalPath,
      ARequest.Sources, ARequest.Name, AContext));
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
  LocalPath, Path: string;
  Index: Integer;
begin
  if ParseArchiveLocation(ADestination.Path, Destination) and
    Destination.IsArchive then
  begin
    Result := FWriter.AddFiles(Destination.ArchivePath, Destination.InternalPath,
      ASources, '', AContext);
    if Result.Status <> osSucceeded then
      Exit;
    Groups := TDictionary<string, TArray<string>>.Create;
    try
      for Index := 0 to High(ASources) do
      begin
        if ParseArchiveLocation(ASources[Index].Path, SourceLocation) and
          SourceLocation.IsArchive and (SourceLocation.InternalPath <> '') then
        begin
          if not Groups.TryGetValue(SourceLocation.ArchivePath, InternalPaths) then
            InternalPaths := nil;
          InternalPaths := InternalPaths + [SourceLocation.InternalPath];
          Groups.AddOrSetValue(SourceLocation.ArchivePath, InternalPaths);
        end
        else
        begin
          Path := ASources[Index].Path;
          if TDirectory.Exists(Path) then
            TDirectory.Delete(Path, True)
          else if TFile.Exists(Path) then
            TFile.Delete(Path);
        end;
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
