unit FF2P.Core.FileSearch;

interface

uses
  FF2P.Core.ArchiveFileSystem,
  FF2P.Core.FilePorts,
  FF2P.Core.Operations;

type
  TSearchTextEncoding = (steAnsi, steAscii, steUtf16, steUtf8);
  TSearchTextEncodings = set of TSearchTextEncoding;

  TContentSearchOptions = record
    WholeWords, UseRegex, Hex, Exclude, OfficeXml: Boolean;
    Encodings: TSearchTextEncodings;
  end;

  TFileSearchCriteria = record
    MaxDepth: Integer;
    MinBytes, MaxBytes: Int64;
    HasMinBytes, HasMaxBytes: Boolean;
    ModifiedFrom, ModifiedBefore: TDateTime;
    RequiredAttributes: TFileAttributes;
    IncludeDirectories: Boolean;
  end;

  ISearchProgress = interface
    procedure Visit(const APath: string);
    procedure Match(const AEntry: TFileEntry);
  end;

  ISearchFilePredicate = interface
    function Matches(const AFile: TFileLocation; AIsDirectory: Boolean): Boolean;
  end;

  TFileSearchRequest = record
    Progress: ISearchProgress;
    Root: TFileLocation;
    NameMask, Content: string;
    Recursive, MatchCase: Boolean;
    Criteria: TFileSearchCriteria;
    NameRegex: Boolean;
    ContentOptions: TContentSearchOptions;
    OnlySelected: Boolean;
    SelectedPaths: TArray<string>;
    SearchArchives: Boolean;
    UseEverything: Boolean;
    PluginFilter: ISearchFilePredicate;
    DuplicateByName, DuplicateBySize, DuplicateByContent: Boolean;
  end;

  ISearchFileText = interface
    function Contains(const AFile: TFileLocation; const AText: string; AMatchCase: Boolean;
      const AContext: TOperationContext): Boolean;
  end;

  ISearchFileContent = interface
    ['{6D6D3D6A-4A49-4F65-9B3A-5E9F0B1C8A21}']
    function Matches(const AFile: TFileLocation; const AText: string;
      const AOptions: TContentSearchOptions; AMatchCase: Boolean;
      const AContext: TOperationContext): Boolean;
  end;

  ISearchFileHash = interface
    ['{A0B7C5D4-7E6F-4A1B-8C2D-3F4E5A6B7C8D}']
    function Hash(const AFile: TFileLocation; const AContext: TOperationContext): string;
  end;

  ISearchNameIndex = interface
    function Find(const ANameMask, ARoot: string; ANameRegex, AMatchCase: Boolean;
      out AEntries: TArray<TFileEntry>): TOperationOutcome;
  end;

  TFileSearch = class(TInterfacedObject,
    IOperation<TFileSearchRequest, TArray<TFileEntry>>)
  private
    FDirectories: IDirectoryReader;
    FText: ISearchFileText;
    FNameIndex: ISearchNameIndex;
  public
    constructor Create(const ADirectories: IDirectoryReader; const AText: ISearchFileText;
      const ANameIndex: ISearchNameIndex = nil);
    function Execute(const AInput: TFileSearchRequest; const AContext: TOperationContext;
      out AOutput: TArray<TFileEntry>): TOperationOutcome;
  end;

implementation

uses
  System.Classes,
  System.Generics.Collections,
  System.Masks,
  System.RegularExpressions,
  System.SysUtils;

type
  TSearchDirectory = record
    Location: TFileLocation;
    Depth: Integer;
  end;

function MatchesCriteria(const AEntry: TFileEntry; const ACriteria: TFileSearchCriteria): Boolean;
begin
  if AEntry.IsDirectory then
    Exit(ACriteria.RequiredAttributes <= AEntry.Attributes);
  Result := (not ACriteria.HasMinBytes or (AEntry.SizeBytes >= ACriteria.MinBytes)) and
    (not ACriteria.HasMaxBytes or (AEntry.SizeBytes <= ACriteria.MaxBytes)) and
    ((ACriteria.ModifiedFrom = 0) or (AEntry.ModifiedAt >= ACriteria.ModifiedFrom)) and
    ((ACriteria.ModifiedBefore = 0) or ((AEntry.ModifiedAt > 0) and
      (AEntry.ModifiedAt < ACriteria.ModifiedBefore))) and
    (ACriteria.RequiredAttributes <= AEntry.Attributes);
end;

constructor TFileSearch.Create(const ADirectories: IDirectoryReader; const AText: ISearchFileText;
  const ANameIndex: ISearchNameIndex);
begin
  inherited Create;
  FDirectories := ADirectories;
  FText := AText;
  FNameIndex := ANameIndex;
end;

function TFileSearch.Execute(const AInput: TFileSearchRequest; const AContext: TOperationContext;
  out AOutput: TArray<TFileEntry>): TOperationOutcome;
var
  Pending: TStack<TSearchDirectory>;
  Found: TList<TFileEntry>;
  Mask: TMask;
  SelectedSet: TDictionary<string, Byte>;
  Duplicates: TDictionary<string, Integer>;
  DuplicateKeys: TArray<string>;
  Directory, Child: TSearchDirectory;
  Entry: TFileEntry;
  Entries: TArray<TFileEntry>;
  IndexEntries: TArray<TFileEntry>;
  Pattern: string;
  Inaccessible: Integer;
  Advanced: ISearchFileContent;
  Hasher: ISearchFileHash;
  Index, Kept: Integer;
  DuplicateMode: Boolean;
  RootPrefix, RelativePath: string;
  EntryDepth: Integer;

  function NameMatches(const AName: string): Boolean;
  var
    Options: TRegExOptions;
  begin
    if AInput.NameRegex then
    begin
      Options := [];
      if not AInput.MatchCase then
        Options := [roIgnoreCase];
      Result := TRegEx.IsMatch(AName, Pattern, Options);
    end
    else
      Result := Mask.Matches(AName);
  end;

  function SelectedAllows(const AEntry: TFileEntry): Boolean;
  var
    SelectedPath: string;
  begin
    if not AInput.OnlySelected then
      Exit(True);
    if not Assigned(SelectedSet) then
      Exit(False);
    if SelectedSet.ContainsKey(LowerCase(AEntry.Location.Path)) then
      Exit(True);
    for SelectedPath in AInput.SelectedPaths do
      if AEntry.Location.Path.StartsWith(IncludeTrailingPathDelimiter(SelectedPath),
        True) then
        Exit(True);
    Result := False;
  end;

  function SelectedAllowsDirectory(const ADirectoryPath: string): Boolean;
  var
    SelectedPath: string;
  begin
    if not AInput.OnlySelected then
      Exit(True);
    if not Assigned(SelectedSet) then
      Exit(False);
    if SelectedSet.ContainsKey(LowerCase(ADirectoryPath)) then
      Exit(True);
    for SelectedPath in AInput.SelectedPaths do
      if ADirectoryPath.StartsWith(IncludeTrailingPathDelimiter(SelectedPath),
        True) or SelectedPath.StartsWith(IncludeTrailingPathDelimiter(ADirectoryPath),
        True) then
        Exit(True);
    Result := False;
  end;

  function ContentMatches(const AEntry: TFileEntry): Boolean;
  begin
    if Supports(FText, ISearchFileContent, Advanced) then
      Result := Advanced.Matches(AEntry.Location, AInput.Content, AInput.ContentOptions,
        AInput.MatchCase, AContext)
    else
      Result := FText.Contains(AEntry.Location, AInput.Content, AInput.MatchCase, AContext);
    if AInput.ContentOptions.Exclude then
      Result := not Result;
  end;

  function DuplicateKey(const AEntry: TFileEntry): string;
  begin
    Result := '';
    if AEntry.IsDirectory then
    begin
      if AInput.DuplicateByName then
        Result := LowerCase(AEntry.Name);
      Exit;
    end;
    if AInput.DuplicateByName then
      Result := Result + LowerCase(AEntry.Name) + #0;
    if AInput.DuplicateBySize then
      Result := Result + IntToStr(AEntry.SizeBytes) + #0;
    if AInput.DuplicateByContent then
      if Supports(FText, ISearchFileHash, Hasher) then
        Result := Result + Hasher.Hash(AEntry.Location, AContext)
      else
        Result := Result + 'no-content-hash';
  end;

begin
  AOutput := nil;
  Pattern := AInput.NameMask.Trim;
  Mask := nil;
  if AInput.NameRegex then
  begin
    if Pattern = '' then
      Pattern := '.*';
  end
  else
  begin
    if (Pattern = '') or (Pattern = '*.*') then
      Pattern := '*';
    Mask := TMask.Create(Pattern);
  end;
  DuplicateMode := AInput.DuplicateByName or AInput.DuplicateBySize or
    AInput.DuplicateByContent;
  SelectedSet := nil;
  try
    if AInput.OnlySelected then
    begin
      SelectedSet := TDictionary<string, Byte>.Create;
      for Index := 0 to High(AInput.SelectedPaths) do
        if AInput.SelectedPaths[Index] <> '' then
          SelectedSet.AddOrSetValue(LowerCase(AInput.SelectedPaths[Index]), 0);
    end;
    if AInput.UseEverything and Assigned(FNameIndex) and not DuplicateMode and
      not AInput.SearchArchives then
    begin
      Result := FNameIndex.Find(Pattern, AInput.Root.Path, AInput.NameRegex,
        AInput.MatchCase, IndexEntries);
      if Result.Status <> osSucceeded then
        Exit;
      Found := TList<TFileEntry>.Create;
      try
        Inaccessible := 0;
        RootPrefix := IncludeTrailingPathDelimiter(
          ExcludeTrailingPathDelimiter(AInput.Root.Path));
        for Entry in IndexEntries do
        begin
          if AContext.IsCancelled then
            Break;
          if Assigned(AInput.Progress) then
            AInput.Progress.Visit(Entry.Location.Path);
          if not Entry.Location.Path.StartsWith(RootPrefix, True) then
            Continue;
          RelativePath := Copy(Entry.Location.Path, Length(RootPrefix) + 1, MaxInt);
          if not AInput.Recursive and
            not SameText(ExcludeTrailingPathDelimiter(ExtractFileDir(Entry.Location.Path)),
              ExcludeTrailingPathDelimiter(AInput.Root.Path)) then
            Continue;
          if AInput.Criteria.MaxDepth > 0 then
          begin
            EntryDepth := 0;
            for Index := 1 to Length(RelativePath) do
              if RelativePath[Index] = '\' then
                Inc(EntryDepth);
            if EntryDepth > AInput.Criteria.MaxDepth then
              Continue;
          end;
          if Entry.IsDirectory then
          begin
            if not AInput.Criteria.IncludeDirectories then
              Continue;
          end
          else if Entry.IsReparsePoint then
            Continue;
          if not SelectedAllows(Entry) or not NameMatches(Entry.Name) or
            not MatchesCriteria(Entry, AInput.Criteria) then
            Continue;
          if Assigned(AInput.PluginFilter) and
            not AInput.PluginFilter.Matches(Entry.Location, Entry.IsDirectory) then
            Continue;
          try
            if (AInput.Content = '') or ContentMatches(Entry) then
            begin
              Found.Add(Entry);
              if Assigned(AInput.Progress) then
                AInput.Progress.Match(Entry);
            end;
          except
            on EInOutError do
              Inc(Inaccessible);
            on EStreamError do
              Inc(Inaccessible);
          end;
        end;
        AOutput := Found.ToArray;
        if AContext.IsCancelled then
          Exit(TOperationOutcome.Create(osCancelled));
        if Inaccessible > 0 then
          Exit(TOperationOutcome.Create(osPartial,
            Format('%d paths could not be read', [Inaccessible])));
        Exit(TOperationOutcome.Create(osSucceeded));
      finally
        Found.Free;
      end;
    end;
    Pending := TStack<TSearchDirectory>.Create;
    Found := TList<TFileEntry>.Create;
    try
      Inaccessible := 0;
      Directory.Location := AInput.Root;
      Directory.Depth := 0;
      Pending.Push(Directory);
      while Pending.Count > 0 do
      begin
        if AContext.IsCancelled then
          Break;
        Directory := Pending.Pop;
        if Assigned(AInput.Progress) then
          AInput.Progress.Visit(Directory.Location.Path);
        Result := FDirectories.List(Directory.Location, AContext, Entries);
        if Result.Status = osCancelled then
          Exit;
        if Result.Status <> osSucceeded then
        begin
          if Directory.Depth = 0 then
            Exit;
          Inc(Inaccessible);
          Continue;
        end;
        for Entry in Entries do
        begin
          if AContext.IsCancelled then
            Break;
          if Assigned(AInput.Progress) then
            AInput.Progress.Visit(Entry.Location.Path);
          if Entry.IsDirectory then
          begin
            if AInput.Criteria.IncludeDirectories and NameMatches(Entry.Name) and
              MatchesCriteria(Entry, AInput.Criteria) and SelectedAllows(Entry) then
            begin
              Found.Add(Entry);
              if Assigned(AInput.Progress) and not DuplicateMode then
                AInput.Progress.Match(Entry);
            end;
            if AInput.Recursive and not Entry.IsReparsePoint and
              ((AInput.Criteria.MaxDepth = 0) or (Directory.Depth < AInput.Criteria.MaxDepth)) and
              SelectedAllowsDirectory(Entry.Location.Path) then
            begin
              Child.Location := Entry.Location;
              Child.Depth := Directory.Depth + 1;
              Pending.Push(Child);
            end;
            Continue;
          end;
          if AInput.SearchArchives and IsArchiveFileLocation(Entry.Location.Path) then
          begin
            if ((AInput.Criteria.MaxDepth = 0) or (Directory.Depth < AInput.Criteria.MaxDepth)) and
              SelectedAllowsDirectory(Entry.Location.Path) then
            begin
              Child.Location := Entry.Location;
              Child.Depth := Directory.Depth + 1;
              Pending.Push(Child);
            end;
            Continue;
          end;
          if not SelectedAllows(Entry) or not NameMatches(Entry.Name) or
            not MatchesCriteria(Entry, AInput.Criteria) then
            Continue;
          if Assigned(AInput.PluginFilter) and
            not AInput.PluginFilter.Matches(Entry.Location, Entry.IsDirectory) then
            Continue;
          try
            if (AInput.Content = '') or ContentMatches(Entry) then
            begin
              Found.Add(Entry);
              if Assigned(AInput.Progress) and not DuplicateMode then
                AInput.Progress.Match(Entry);
            end;
          except
            on EInOutError do
              Inc(Inaccessible);
            on EStreamError do
              Inc(Inaccessible);
          end;
        end;
      end;
      if DuplicateMode and (Found.Count > 0) then
      begin
        SetLength(DuplicateKeys, Found.Count);
        Duplicates := TDictionary<string, Integer>.Create;
        try
          for Index := 0 to Found.Count - 1 do
          begin
            DuplicateKeys[Index] := DuplicateKey(Found[Index]);
            if Duplicates.ContainsKey(DuplicateKeys[Index]) then
              Duplicates[DuplicateKeys[Index]] := Duplicates[DuplicateKeys[Index]] + 1
            else
              Duplicates.Add(DuplicateKeys[Index], 1);
          end;
          Kept := 0;
          for Index := 0 to Found.Count - 1 do
            if Duplicates[DuplicateKeys[Index]] > 1 then
            begin
              Found[Kept] := Found[Index];
              Inc(Kept);
            end;
          Found.Count := Kept;
          if Assigned(AInput.Progress) then
            for Entry in Found do
              AInput.Progress.Match(Entry);
        finally
          Duplicates.Free;
        end;
      end;
      AOutput := Found.ToArray;
      if AContext.IsCancelled then
        Exit(TOperationOutcome.Create(osCancelled));
      if Inaccessible > 0 then
        Exit(TOperationOutcome.Create(osPartial, Format('%d paths could not be read', [Inaccessible])));
      Result := TOperationOutcome.Create(osSucceeded);
    finally
      Found.Free;
      Pending.Free;
    end;
  finally
    Mask.Free;
    SelectedSet.Free;
  end;
end;

end.
