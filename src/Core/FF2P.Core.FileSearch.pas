unit FF2P.Core.FileSearch;

interface

uses
  FF2P.Core.FilePorts,
  FF2P.Core.Operations;

type
  TFileSearchCriteria = record
    MaxDepth: Integer;
    MinBytes, MaxBytes: Int64;
    HasMinBytes, HasMaxBytes: Boolean;
    ModifiedFrom, ModifiedBefore: TDateTime;
    RequiredAttributes: TFileAttributes;
  end;

  ISearchProgress = interface
    procedure Visit(const APath: string);
    procedure Match(const AEntry: TFileEntry);
  end;

  TFileSearchRequest = record
    Progress: ISearchProgress;
    Root: TFileLocation;
    NameMask, Content: string;
    Recursive, MatchCase: Boolean;
    Criteria: TFileSearchCriteria;
  end;

  ISearchFileText = interface
    function Contains(const AFile: TFileLocation; const AText: string; AMatchCase: Boolean;
      const AContext: TOperationContext): Boolean;
  end;

  TFileSearch = class(TInterfacedObject,
    IOperation<TFileSearchRequest, TArray<TFileEntry>>)
  private
    FDirectories: IDirectoryReader;
    FText: ISearchFileText;
  public
    constructor Create(const ADirectories: IDirectoryReader; const AText: ISearchFileText);
    function Execute(const AInput: TFileSearchRequest; const AContext: TOperationContext;
      out AOutput: TArray<TFileEntry>): TOperationOutcome;
  end;

implementation

uses
  System.Classes,
  System.Generics.Collections,
  System.Masks,
  System.SysUtils;

type
  TSearchDirectory = record
    Location: TFileLocation;
    Depth: Integer;
  end;

function MatchesCriteria(const AEntry: TFileEntry; const ACriteria: TFileSearchCriteria): Boolean;
begin
  Result := (not ACriteria.HasMinBytes or (AEntry.SizeBytes >= ACriteria.MinBytes)) and
    (not ACriteria.HasMaxBytes or (AEntry.SizeBytes <= ACriteria.MaxBytes)) and
    ((ACriteria.ModifiedFrom = 0) or (AEntry.ModifiedAt >= ACriteria.ModifiedFrom)) and
    ((ACriteria.ModifiedBefore = 0) or ((AEntry.ModifiedAt > 0) and
      (AEntry.ModifiedAt < ACriteria.ModifiedBefore))) and
    (ACriteria.RequiredAttributes <= AEntry.Attributes);
end;

constructor TFileSearch.Create(const ADirectories: IDirectoryReader; const AText: ISearchFileText);
begin
  inherited Create;
  FDirectories := ADirectories;
  FText := AText;
end;

function TFileSearch.Execute(const AInput: TFileSearchRequest; const AContext: TOperationContext;
  out AOutput: TArray<TFileEntry>): TOperationOutcome;
var
  Pending: TStack<TSearchDirectory>;
  Found: TList<TFileEntry>;
  Mask: TMask;
  Directory, Child: TSearchDirectory;
  Entry: TFileEntry;
  Entries: TArray<TFileEntry>;
  Pattern: string;
  Inaccessible: Integer;
begin
  AOutput := nil;
  Pattern := AInput.NameMask.Trim;
  if (Pattern = '') or (Pattern = '*.*') then
    Pattern := '*';
  Mask := TMask.Create(Pattern);
  try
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
            if AInput.Recursive and not Entry.IsReparsePoint and
              ((AInput.Criteria.MaxDepth = 0) or (Directory.Depth < AInput.Criteria.MaxDepth)) then
            begin
              Child.Location := Entry.Location;
              Child.Depth := Directory.Depth + 1;
              Pending.Push(Child);
            end;
            Continue;
          end;
          if not Mask.Matches(Entry.Name) or not MatchesCriteria(Entry, AInput.Criteria) then
            Continue;
          try
            if (AInput.Content = '') or FText.Contains(Entry.Location, AInput.Content,
              AInput.MatchCase, AContext) then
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
  end;
end;

end.
