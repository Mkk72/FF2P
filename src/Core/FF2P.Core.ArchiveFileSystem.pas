unit FF2P.Core.ArchiveFileSystem;

interface

uses
  System.SysUtils,
  System.Generics.Collections,
  FF2P.Core.FilePorts,
  FF2P.Core.Operations,
  FF2P.Core.Archives;

type
  TArchiveLocation = record
    ArchivePath: string;
    InternalPath: string;
    IsArchive: Boolean;
  end;

  TArchiveEntry = record
    Path: string;
    IsDirectory: Boolean;
    SizeBytes: Int64;
    ModifiedAt: TDateTime;
    Encrypted: Boolean;
  end;

  TArchiveDirectoryEntry = record
    Name: string;
    InternalPath: string;
    IsDirectory: Boolean;
    SizeBytes: Int64;
    ModifiedAt: TDateTime;
    Encrypted: Boolean;
  end;

  IArchiveCatalog = interface
    function ListEntries(const AArchivePath: string;
      out AEntries: TArray<TArchiveEntry>): TOperationOutcome;
    function Materialize(const AArchivePath, AInternalPath: string;
      AWholeArchive: Boolean; out ALocalPath: string): TOperationOutcome;
  end;

function NormalizeArchivePath(const APath: string): string;
function NormalizeArchiveInternalPath(const APath: string): string;
function ParseArchiveLocation(const APath: string;
  out ALocation: TArchiveLocation): Boolean;
function IsLocalArchiveFile(const APath: string): Boolean;
function BuildArchiveLocationPath(const AArchivePath,
  AInternalPath: string): string;
function Parse7zListing(const AText: string;
  out AEntries: TArray<TArchiveEntry>): Boolean;
function ArchiveDirectoryEntries(const AEntries: TArray<TArchiveEntry>;
  const AInternalPath: string): TArray<TArchiveDirectoryEntry>;
function IsExecutableArchiveEntry(const AInternalPath: string): Boolean;
function IsArchiveFileLocation(const APath: string): Boolean;
function IsArchiveDirectoryTarget(const AName, APath: string): Boolean;
function ResolveArchiveLocation(const ACatalog: IArchiveCatalog;
  const APath: string; out ACurrentArchive, ARemaining,
  AInternalPrefix: string): Boolean;
function MaterializeArchiveLocation(const ACatalog: IArchiveCatalog;
  const APath: string; AWholeArchive: Boolean;
  out ALocalPath: string): TOperationOutcome;

implementation

uses
  System.IOUtils,
  System.DateUtils,
  System.Math;

function NormalizeArchivePath(const APath: string): string;
begin
  Result := APath.Trim.Replace('/', '\');
  while (Length(Result) > 1) and (Result[Length(Result)] = '\') and
    (Result[Length(Result) - 1] <> ':') do
    Delete(Result, Length(Result), 1);
end;

function NormalizeArchiveInternalPath(const APath: string): string;
var
  Normalized, Segment: string;
  Segments: TArray<string>;
  Index: Integer;
begin
  Normalized := APath.Replace('/', '\').Trim;
  Segments := Normalized.Split(['\']);
  Normalized := '';
  for Index := 0 to High(Segments) do
  begin
    Segment := Segments[Index].Trim;
    if (Segment = '') or (Segment = '.') or (Segment = '..') then
      Continue;
    if Normalized <> '' then
      Normalized := Normalized + '\';
    Normalized := Normalized + Segment;
  end;
  Result := Normalized;
end;

function ParseArchiveLocation(const APath: string;
  out ALocation: TArchiveLocation): Boolean;
var
  Normalized, Drive, Prefix, Remaining, Segment, Candidate: string;
  Position: Integer;
begin
  Result := False;
  ALocation := Default(TArchiveLocation);
  Normalized := NormalizeArchivePath(ExpandFileName(APath));
  Drive := ExtractFileDrive(Normalized);
  if Drive = '' then
    Exit;
  Prefix := IncludeTrailingPathDelimiter(Drive);
  if Length(Normalized) < Length(Prefix) then
    Exit;
  Remaining := Copy(Normalized, Length(Prefix) + 1, MaxInt);
  while Remaining <> '' do
  begin
    Position := Pos('\', Remaining);
    if Position > 0 then
    begin
      Segment := Copy(Remaining, 1, Position - 1);
      Remaining := Copy(Remaining, Position + 1, MaxInt);
    end
    else
    begin
      Segment := Remaining;
      Remaining := '';
    end;
    if Segment = '' then
      Continue;
    Candidate := Prefix + Segment;
    if TDirectory.Exists(Candidate) then
    begin
      Prefix := IncludeTrailingPathDelimiter(Candidate);
      Continue;
    end;
    if IsArchiveFile(Candidate) then
    begin
      ALocation.ArchivePath := Candidate;
      ALocation.InternalPath := NormalizeArchiveInternalPath(Remaining);
      ALocation.IsArchive := True;
      Exit(True);
    end;
    Exit;
  end;
end;

function IsLocalArchiveFile(const APath: string): Boolean;
var
  Location: TArchiveLocation;
begin
  Result := ParseArchiveLocation(APath, Location) and Location.IsArchive and
    (Location.InternalPath = '');
end;

function IsArchiveFileLocation(const APath: string): Boolean;
var
  Location: TArchiveLocation;
begin
  Result := IsLocalArchiveFile(APath);
  if Result then
    Exit;
  Result := ParseArchiveLocation(APath, Location) and Location.IsArchive and
    (Location.InternalPath <> '') and
    IsArchiveFile(ExtractFileName(Location.InternalPath));
end;

function IsArchiveDirectoryTarget(const AName, APath: string): Boolean;
begin
  // MSI packages are installers first: Enter launches them. The explicit
  // "Open as archive" context command navigates them as archives.
  Result := IsArchiveFileLocation(APath) and
    not SameText(ExtractFileExt(AName), '.msi');
end;

function ResolveArchiveLocation(const ACatalog: IArchiveCatalog;
  const APath: string; out ACurrentArchive, ARemaining,
  AInternalPrefix: string): Boolean;
var
  Location: TArchiveLocation;
  Segments: TArray<string>;
  Entries: TArray<TArchiveEntry>;
  I, J, BestIndex: Integer;
  EntryPath, NestedPath, RemainingPath: string;
  Outcome: TOperationOutcome;
begin
  Result := False;
  ACurrentArchive := '';
  ARemaining := '';
  AInternalPrefix := '';
  if not Assigned(ACatalog) or not ParseArchiveLocation(APath, Location) or
    not Location.IsArchive then
    Exit;
  ACurrentArchive := Location.ArchivePath;
  ARemaining := Location.InternalPath;
  while ARemaining <> '' do
  begin
    Segments := ARemaining.Split(['\']);
    BestIndex := -1;
    EntryPath := '';
    for I := 0 to High(Segments) do
    begin
      if EntryPath <> '' then
        EntryPath := EntryPath + '\';
      EntryPath := EntryPath + Segments[I];
      if not IsArchiveFile(Segments[I]) then
        Continue;
      if ACatalog.ListEntries(ACurrentArchive, Entries).Status <> osSucceeded then
        Exit(False);
      for J := 0 to High(Entries) do
        if (not Entries[J].IsDirectory) and SameText(Entries[J].Path, EntryPath) then
        begin
          BestIndex := I;
          Break;
        end;
      if BestIndex >= 0 then
        Break;
    end;
    if BestIndex < 0 then
      Break;
    Outcome := ACatalog.Materialize(ACurrentArchive, EntryPath, False, NestedPath);
    if (Outcome.Status <> osSucceeded) or not TFile.Exists(NestedPath) then
      Break;
    AInternalPrefix := AInternalPrefix + EntryPath + '\';
    ACurrentArchive := NestedPath;
    RemainingPath := '';
    for J := BestIndex + 1 to High(Segments) do
    begin
      if RemainingPath <> '' then
        RemainingPath := RemainingPath + '\';
      RemainingPath := RemainingPath + Segments[J];
    end;
    ARemaining := RemainingPath;
  end;
  Result := True;
end;

function MaterializeArchiveLocation(const ACatalog: IArchiveCatalog;
  const APath: string; AWholeArchive: Boolean;
  out ALocalPath: string): TOperationOutcome;
var
  CurrentArchive, Remaining, InternalPrefix: string;
begin
  ALocalPath := '';
  if not ResolveArchiveLocation(ACatalog, APath, CurrentArchive, Remaining,
    InternalPrefix) then
    Exit(TOperationOutcome.Create(osFailed, 'Archive location is invalid'));
  Result := ACatalog.Materialize(CurrentArchive, Remaining, AWholeArchive,
    ALocalPath);
end;

function BuildArchiveLocationPath(const AArchivePath,
  AInternalPath: string): string;
var
  Internal: string;
begin
  Internal := NormalizeArchiveInternalPath(AInternalPath);
  if Internal = '' then
    Result := NormalizeArchivePath(AArchivePath)
  else
    Result := IncludeTrailingPathDelimiter(NormalizeArchivePath(AArchivePath)) +
      Internal;
end;

function Parse7zDateTime(const AText: string; out AValue: TDateTime): Boolean;
var
  Text: string;
  Year, Month, Day, Hour, Minute, Second: Integer;
begin
  Result := False;
  AValue := 0;
  Text := AText.Trim;
  if Length(Text) < 19 then
    Exit;
  if not TryStrToInt(Copy(Text, 1, 4), Year) then
    Exit;
  if not TryStrToInt(Copy(Text, 6, 2), Month) then
    Exit;
  if not TryStrToInt(Copy(Text, 9, 2), Day) then
    Exit;
  if not TryStrToInt(Copy(Text, 12, 2), Hour) then
    Exit;
  if not TryStrToInt(Copy(Text, 15, 2), Minute) then
    Exit;
  if not TryStrToInt(Copy(Text, 18, 2), Second) then
    Exit;
  try
    AValue := EncodeDate(Year, Month, Day) +
      EncodeTime(Hour, Minute, Second, 0);
    Result := True;
  except
    Result := False;
  end;
end;

function Parse7zListing(const AText: string;
  out AEntries: TArray<TArchiveEntry>): Boolean;
var
  Text, Line, Key, Value, PathValue, FolderValue, ModifiedValue,
    EncryptedValue, SizeValue: string;
  Lines: TArray<string>;
  Index, Separator, EntryCount: Integer;
  Entry: TArchiveEntry;
  Started, HasPath, HasFolderChanged: Boolean;
begin
  AEntries := nil;
  Result := False;
  Text := AText;
  if (Length(Text) > 0) and (Text[1] = #$FEFF) then
    Delete(Text, 1, 1);
  Text := Text.Replace(#13#10, #10).Replace(#13, #10);
  Lines := Text.Split([#10]);
  Started := False;
  PathValue := '';
  FolderValue := '';
  SizeValue := '';
  ModifiedValue := '';
  EncryptedValue := '';
  HasPath := False;
  EntryCount := 0;
  for Index := 0 to High(Lines) do
  begin
    Line := Lines[Index];
    if not Started then
    begin
      if Trim(Line) = '----------' then
        Started := True;
      Continue;
    end;
    if Trim(Line) = '' then
    begin
      if HasPath then
      begin
        Entry := Default(TArchiveEntry);
        Entry.Path := NormalizeArchiveInternalPath(PathValue);
        Entry.IsDirectory := SameText(FolderValue, '+');
        Entry.SizeBytes := StrToInt64Def(SizeValue, 0);
        Entry.Encrypted := SameText(EncryptedValue, '+');
        Parse7zDateTime(ModifiedValue, Entry.ModifiedAt);
        if Entry.Path <> '' then
        begin
          AEntries := AEntries + [Entry];
          Inc(EntryCount);
        end;
        PathValue := '';
        FolderValue := '';
        SizeValue := '';
        ModifiedValue := '';
        EncryptedValue := '';
        HasPath := False;
      end;
      Continue;
    end;
    Separator := Pos(' = ', Line);
    if Separator <= 0 then
      Continue;
    Key := Copy(Line, 1, Separator - 1);
    Value := Copy(Line, Separator + 3, MaxInt);
    if SameText(Key, 'Path') then
    begin
      PathValue := Value;
      HasPath := True;
    end
    else if SameText(Key, 'Folder') then
      FolderValue := Value
    else if SameText(Key, 'Size') then
      SizeValue := Value
    else if SameText(Key, 'Modified') then
      ModifiedValue := Value
    else if SameText(Key, 'Encrypted') then
      EncryptedValue := Value;
  end;
  Result := Started;
end;

function ArchiveDirectoryEntries(const AEntries: TArray<TArchiveEntry>;
  const AInternalPath: string): TArray<TArchiveDirectoryEntry>;
var
  Map: TDictionary<string, TArchiveEntry>;
  Entry, ParentEntry, ChildEntry: TArchiveEntry;
  Parent, Key, Internal: string;
  Values: TArray<TArchiveEntry>;
  Index, ParentIndex: Integer;
  ResultEntry: TArchiveDirectoryEntry;
  Child: TArchiveDirectoryEntry;

  procedure EnsureParentDirectories(const APath: string);
  var
    CurrentParent: string;
    ParentKey: string;
    DirectoryEntry: TArchiveEntry;
  begin
    CurrentParent := ExtractFileDir(APath);
    while CurrentParent <> '' do
    begin
      ParentKey := LowerCase(CurrentParent);
      if not Map.ContainsKey(ParentKey) then
      begin
        DirectoryEntry := Default(TArchiveEntry);
        DirectoryEntry.Path := CurrentParent;
        DirectoryEntry.IsDirectory := True;
        Map.Add(ParentKey, DirectoryEntry);
      end;
      CurrentParent := ExtractFileDir(CurrentParent);
    end;
  end;

begin
  Result := nil;
  Map := TDictionary<string, TArchiveEntry>.Create;
  try
    for Index := 0 to High(AEntries) do
    begin
      Entry := AEntries[Index];
      Entry.Path := NormalizeArchiveInternalPath(Entry.Path);
      if Entry.Path = '' then
        Continue;
      EnsureParentDirectories(Entry.Path);
      Key := LowerCase(Entry.Path);
      if Map.TryGetValue(Key, ParentEntry) then
      begin
        if Entry.IsDirectory then
          Map[Key] := Entry;
      end
      else
        Map.Add(Key, Entry);
    end;
    Internal := NormalizeArchiveInternalPath(AInternalPath);
    Values := Map.Values.ToArray;
    for Index := 0 to High(Values) do
    begin
      Entry := Values[Index];
      Parent := ExtractFileDir(Entry.Path);
      if not SameText(Parent, Internal) then
        Continue;
      ResultEntry := Default(TArchiveDirectoryEntry);
      ResultEntry.Name := ExtractFileName(Entry.Path);
      ResultEntry.InternalPath := Entry.Path;
      ResultEntry.IsDirectory := Entry.IsDirectory;
      ResultEntry.SizeBytes := Entry.SizeBytes;
      ResultEntry.ModifiedAt := Entry.ModifiedAt;
      ResultEntry.Encrypted := Entry.Encrypted;
      Result := Result + [ResultEntry];
    end;
  finally
    Map.Free;
  end;
  for Index := 0 to High(Result) do
    for ParentIndex := Index + 1 to High(Result) do
      if CompareText(Result[ParentIndex].Name, Result[Index].Name) < 0 then
      begin
        Child := Result[Index];
        Result[Index] := Result[ParentIndex];
        Result[ParentIndex] := Child;
      end;
end;

function IsExecutableArchiveEntry(const AInternalPath: string): Boolean;
var
  Extension: string;
begin
  Extension := LowerCase(ExtractFileExt(AInternalPath));
  Result := (Extension = '.exe') or (Extension = '.com') or
    (Extension = '.bat') or (Extension = '.cmd') or
    (Extension = '.ps1') or (Extension = '.scr') or
    (Extension = '.lnk') or (Extension = '.msi');
end;

end.
