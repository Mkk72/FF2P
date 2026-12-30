unit FF2P.Core.FileSelection;

interface

uses
  System.SysUtils,
  System.Classes,
  System.Math,
  System.Masks,
  System.Generics.Collections,
  FF2P.Core.FilePorts;

type
  TTransferMask = class
  private
    FPatterns: TObjectList<TMask>;
  public
    constructor Create(const APattern: string);
    destructor Destroy; override;
    function Accepts(const AName: string): Boolean;
    function SelectSources(const ASources: TArray<TFileLocation>;
      const AEntries: TArray<TFileEntry>): TArray<TFileLocation>;
  end;

  TSelectionScope = (ssAllItems, ssFiles, ssFolders);
  TEntryCriterion = (ecBaseName, ecExtension, ecFullName, ecFolder);

  TFileSelectionSnapshot = record
    Marked: TArray<TFileLocation>;
    Cursor: TFileLocation;
  end;

  TFileSelection = class
  private
    FEntries: TArray<TFileEntry>;
    FMarks: TArray<Boolean>;
    FRangeBase: TArray<Boolean>;
    FSaved: TArray<TFileLocation>;
    FCursor, FAnchor: Integer;
    function ContainsIndex(AIndex: Integer): Boolean;
    function CanMark(AIndex: Integer): Boolean;
    function MarkedLocations: TArray<TFileLocation>;
    procedure EndRange;
  public
    constructor Create;
    procedure Replace(const AEntries: TArray<TFileEntry>; APreserve: Boolean);
    procedure SetCursor(AIndex: Integer);
    procedure TrackCursor(AIndex: Integer);
    procedure Step(ADelta: Integer; AExtend: Boolean);
    procedure Toggle(AIndex: Integer; AAdvance: Boolean);
    procedure ExtendTo(AIndex: Integer);
    procedure MarkAll(AValue: Boolean; AScope: TSelectionScope);
    procedure Invert(AScope: TSelectionScope);
    procedure MarkMask(const APattern: string; AValue: Boolean; AScope: TSelectionScope);
    procedure MarkMatching(ACriterion: TEntryCriterion; AValue: Boolean; AScope: TSelectionScope);
    procedure MarkLocations(const ALocations: TArray<TFileLocation>);
    procedure Save;
    procedure Restore;
    function CaptureSnapshot: TFileSelectionSnapshot;
    procedure RestoreSnapshot(const ASnapshot: TFileSelectionSnapshot);
    function Locations: TArray<TFileLocation>;
    function Marks: TArray<Boolean>;
    property Cursor: Integer read FCursor;
  end;

function MaskPatterns(const APattern: string): TArray<string>;

implementation

function LocationKey(const ALocation: TFileLocation): string;
begin
  Result := ALocation.ProviderId + #0 + ALocation.Path;
end;

function InScope(const AEntry: TFileEntry; AScope: TSelectionScope): Boolean;
begin
  Result := (AEntry.Name <> '..') and ((AScope = ssAllItems) or ((AScope = ssFolders) = AEntry.IsDirectory));
end;

function MaskPatterns(const APattern: string): TArray<string>;
var
  Index, Start: Integer;
  InSet: Boolean;
  Pattern: string;

  procedure AddPattern(const AValue: string);
  begin
    Pattern := AValue.Trim;
    if Pattern = '*.*' then
      Pattern := '*';
    if Pattern <> '' then
      Result := Result + [Pattern];
  end;

begin
  Result := nil;
  InSet := False;
  Start := 1;
  for Index := 1 to Length(APattern) do
    case APattern[Index] of
      '[': InSet := True;
      ']': InSet := False;
      ';':
        if not InSet then
        begin
          AddPattern(Copy(APattern, Start, Index - Start));
          Start := Index + 1;
        end;
    end;
  AddPattern(Copy(APattern, Start, MaxInt));
  if Length(Result) = 0 then
    AddPattern(APattern);
end;

function BaseName(const AEntry: TFileEntry): string;
begin
  Result := ChangeFileExt(AEntry.Name, '');
end;

function Extension(const AEntry: TFileEntry): string;
begin
  Result := ExtractFileExt(AEntry.Name);
end;

function FullName(const AEntry: TFileEntry): string;
begin
  Result := AEntry.Name;
end;

function Folder(const AEntry: TFileEntry): string;
begin
  Result := AEntry.Location.ProviderId + #0 + ExtractFilePath(AEntry.Location.Path);
end;

type
  TEntryValue = function(const AEntry: TFileEntry): string;

const
  EntryValue: array[TEntryCriterion] of TEntryValue = (BaseName, Extension, FullName, Folder);

constructor TFileSelection.Create;
begin
  inherited Create;
  FCursor := -1;
  FAnchor := -1;
end;

function TFileSelection.ContainsIndex(AIndex: Integer): Boolean;
begin
  Result := (AIndex >= 0) and (AIndex < Length(FEntries));
end;

function TFileSelection.CanMark(AIndex: Integer): Boolean;
begin
  Result := ContainsIndex(AIndex) and (FEntries[AIndex].Name <> '..');
end;

procedure TFileSelection.EndRange;
begin
  FRangeBase := nil;
  FAnchor := FCursor;
end;

procedure TFileSelection.Replace(const AEntries: TArray<TFileEntry>; APreserve: Boolean);
var
  Previous: TArray<TFileLocation>;
  CurrentKey: string;
  Index: Integer;
begin
  if APreserve then
  begin
    Previous := MarkedLocations;
    if ContainsIndex(FCursor) then
      CurrentKey := LocationKey(FEntries[FCursor].Location);
  end;
  FEntries := AEntries;
  FMarks := nil;
  SetLength(FMarks, Length(FEntries));
  FCursor := -1;
  if APreserve then
  begin
    MarkLocations(Previous);
    if CurrentKey <> '' then
      for Index := 0 to High(FEntries) do
        if LocationKey(FEntries[Index].Location) = CurrentKey then
        begin
          FCursor := Index;
          Break;
        end;
  end;
  EndRange;
end;

procedure TFileSelection.SetCursor(AIndex: Integer);
begin
  TrackCursor(AIndex);
  EndRange;
end;

procedure TFileSelection.TrackCursor(AIndex: Integer);
begin
  FCursor := -1;
  if ContainsIndex(AIndex) then
    FCursor := AIndex;
end;

procedure TFileSelection.Step(ADelta: Integer; AExtend: Boolean);
var
  Next: Integer;
begin
  if Length(FEntries) = 0 then
    Exit;
  Next := EnsureRange(FCursor + ADelta, 0, High(FEntries));
  if AExtend then
    ExtendTo(Next)
  else
    SetCursor(Next);
end;

procedure TFileSelection.Toggle(AIndex: Integer; AAdvance: Boolean);
begin
  if not CanMark(AIndex) then
    Exit;
  FMarks[AIndex] := not FMarks[AIndex];
  SetCursor(AIndex);
  if AAdvance then
    Step(1, False);
end;

procedure TFileSelection.ExtendTo(AIndex: Integer);
var
  Index: Integer;
begin
  if not ContainsIndex(AIndex) then
    Exit;
  if not ContainsIndex(FAnchor) then
    FAnchor := AIndex;
  if Length(FRangeBase) = 0 then
    FRangeBase := System.Copy(FMarks);
  FMarks := System.Copy(FRangeBase);
  for Index := Min(FAnchor, AIndex) to Max(FAnchor, AIndex) do
    if CanMark(Index) then
      FMarks[Index] := True;
  FCursor := AIndex;
end;

procedure TFileSelection.MarkAll(AValue: Boolean; AScope: TSelectionScope);
var
  Index: Integer;
begin
  for Index := 0 to High(FEntries) do
    if InScope(FEntries[Index], AScope) then
      FMarks[Index] := AValue;
  EndRange;
end;

procedure TFileSelection.Invert(AScope: TSelectionScope);
var
  Index: Integer;
begin
  for Index := 0 to High(FEntries) do
    if InScope(FEntries[Index], AScope) then
      FMarks[Index] := not FMarks[Index];
  EndRange;
end;

constructor TTransferMask.Create(const APattern: string);
begin
  inherited Create;
  FPatterns := TObjectList<TMask>.Create;
  for var Pattern in MaskPatterns(APattern) do
    FPatterns.Add(TMask.Create(Pattern));
  if (APattern.Trim <> '') and (FPatterns.Count = 0) then
    raise EArgumentException.Create('Enter a file mask');
end;

destructor TTransferMask.Destroy;
begin
  FPatterns.Free;
  inherited;
end;

function TTransferMask.Accepts(const AName: string): Boolean;
begin
  for var Pattern in FPatterns do
    if Pattern.Matches(AName) then
      Exit(True);
  Result := FPatterns.Count = 0;
end;

function TTransferMask.SelectSources(const ASources: TArray<TFileLocation>;
  const AEntries: TArray<TFileEntry>): TArray<TFileLocation>;
var
  Directories: TDictionary<string, Boolean>;
  Source: TFileLocation;
  Entry: TFileEntry;
  Count: Integer;
begin
  Directories := TDictionary<string, Boolean>.Create;
  try
    for Entry in AEntries do
      if Entry.IsDirectory then
        Directories.AddOrSetValue(LocationKey(Entry.Location), True);
    SetLength(Result, Length(ASources));
    Count := 0;
    for Source in ASources do
      if Directories.ContainsKey(LocationKey(Source)) or Accepts(ExtractFileName(Source.Path)) then
      begin
        Result[Count] := Source;
        Inc(Count);
      end;
    SetLength(Result, Count);
  finally
    Directories.Free;
  end;
end;

procedure TFileSelection.MarkMask(const APattern: string; AValue: Boolean; AScope: TSelectionScope);
var
  Filter: TTransferMask;
  Index: Integer;
begin
  if APattern.Trim = '' then
    raise EArgumentException.Create('Enter a file mask');
  Filter := TTransferMask.Create(APattern);
  try
    for Index := 0 to High(FEntries) do
      if InScope(FEntries[Index], AScope) and Filter.Accepts(FEntries[Index].Name) then
        FMarks[Index] := AValue;
  finally
    Filter.Free;
  end;
  EndRange;
end;

procedure TFileSelection.MarkMatching(ACriterion: TEntryCriterion; AValue: Boolean;
  AScope: TSelectionScope);
var
  Index: Integer;
  Value: string;
begin
  if not CanMark(FCursor) then
    Exit;
  Value := EntryValue[ACriterion](FEntries[FCursor]);
  for Index := 0 to High(FEntries) do
    if InScope(FEntries[Index], AScope) and SameText(Value, EntryValue[ACriterion](FEntries[Index])) then
      FMarks[Index] := AValue;
  EndRange;
end;

function TFileSelection.MarkedLocations: TArray<TFileLocation>;
var
  Index: Integer;
  Selected: TList<TFileLocation>;
begin
  Selected := TList<TFileLocation>.Create;
  try
    for Index := 0 to High(FMarks) do
      if FMarks[Index] then
        Selected.Add(FEntries[Index].Location);
    Result := Selected.ToArray;
  finally
    Selected.Free;
  end;
end;

procedure TFileSelection.MarkLocations(const ALocations: TArray<TFileLocation>);
var
  Ids: TDictionary<string, Byte>;
  Location: TFileLocation;
  Index: Integer;
begin
  Ids := TDictionary<string, Byte>.Create;
  try
    for Location in ALocations do
      Ids.TryAdd(LocationKey(Location), 0);
    for Index := 0 to High(FEntries) do
      FMarks[Index] := CanMark(Index) and Ids.ContainsKey(LocationKey(FEntries[Index].Location));
  finally
    Ids.Free;
  end;
  EndRange;
end;

procedure TFileSelection.Save;
begin
  FSaved := MarkedLocations;
end;

procedure TFileSelection.Restore;
begin
  MarkLocations(FSaved);
end;

function TFileSelection.CaptureSnapshot: TFileSelectionSnapshot;
begin
  Result := Default(TFileSelectionSnapshot);
  Result.Marked := MarkedLocations;
  if ContainsIndex(FCursor) then
    Result.Cursor := FEntries[FCursor].Location;
end;

procedure TFileSelection.RestoreSnapshot(const ASnapshot: TFileSelectionSnapshot);
var
  Key: string;
  Index: Integer;
begin
  MarkLocations(ASnapshot.Marked);
  Key := LocationKey(ASnapshot.Cursor);
  for Index := 0 to High(FEntries) do
    if LocationKey(FEntries[Index].Location) = Key then
    begin
      SetCursor(Index);
      Exit;
    end;
  EndRange;
end;

function TFileSelection.Locations: TArray<TFileLocation>;
begin
  Result := MarkedLocations;
  if (Length(Result) = 0) and CanMark(FCursor) then
    Result := [FEntries[FCursor].Location];
end;

function TFileSelection.Marks: TArray<Boolean>;
begin
  Result := System.Copy(FMarks);
end;

end.
