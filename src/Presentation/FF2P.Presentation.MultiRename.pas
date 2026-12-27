unit FF2P.Presentation.MultiRename;

interface

uses
  System.SysUtils,
  FF2P.Core.FilePorts,
  FF2P.Core.Operations,
  FF2P.Presentation.Regex;

const
  MultiRenameCommandId = 'files.multi-rename';

type
  TMultiRenameCase = (mrcNoChange, mrcUpper, mrcLower, mrcFirstUpper);

  TMultiRenameSettings = record
    NameMask, ExtensionMask: string;
    SearchText, ReplaceText: string;
    ReplaceOnce, ReplaceExtension, UseRegex, Substitute: Boolean;
    CaseMode: TMultiRenameCase;
    CounterStart, CounterStep, CounterDigits: Integer;
  end;

  TMultiRenameItem = record
    Entry: TFileEntry;
    OldName, NewName, Error: string;
    Changed, Valid, Conflict: Boolean;
  end;

  TMultiRenamePlan = record
    Items: TArray<TMultiRenameItem>;
    ErrorCount, ConflictCount, ChangedCount: Integer;
  end;

  TMultiRenameAppliedItem = record
    OldLocation: TFileLocation;
    OldName, NewName: string;
  end;

  TMultiRenameOutcome = record
    Succeeded, Failed: Integer;
    MessageText: string;
    Applied: TArray<TMultiRenameAppliedItem>;
  end;

  IMultiRenameExecutor = interface
    function Execute(const APlan: TMultiRenamePlan): TMultiRenameOutcome;
    function Undo: TMultiRenameOutcome;
    function CanUndo: Boolean;
  end;

  TMultiRenameExecutor = class(TInterfacedObject, IMultiRenameExecutor)
  private
    FPort: IFileRename;
    FApplied: TArray<TMultiRenameAppliedItem>;
  public
    constructor Create(const APort: IFileRename);
    function Execute(const APlan: TMultiRenamePlan): TMultiRenameOutcome;
    function Undo: TMultiRenameOutcome;
    function CanUndo: Boolean;
  end;

  IMultiRenameView = interface
    procedure ShowMultiRenamePlan(const APlan: TMultiRenamePlan);
    procedure ShowMultiRenameStatus(const AText: string; ACanExecute, ACanUndo: Boolean);
  end;

  TMultiRenamePresenter = class
  private
    FView: IMultiRenameView;
    FEntries: TArray<TFileEntry>;
    FExistingNames: TArray<string>;
    FExecutor: IMultiRenameExecutor;
    FRegex: IRegexEngine;
    FSettings: TMultiRenameSettings;
    FPlan: TMultiRenamePlan;
    procedure Refresh;
    function CanExecute: Boolean;
    function PreviewStatus: string;
    procedure ReplaceExistingName(const AOldName, ANewName: string);
  public
    constructor Create(const AView: IMultiRenameView;
      const AEntries: TArray<TFileEntry>; const AExistingNames: TArray<string>;
      const AExecutor: IMultiRenameExecutor; const ARegex: IRegexEngine = nil);
    procedure SetSettings(const ASettings: TMultiRenameSettings);
    procedure Execute;
    procedure Undo;
    property Settings: TMultiRenameSettings read FSettings;
    property Plan: TMultiRenamePlan read FPlan;
  end;

function DefaultMultiRenameSettings: TMultiRenameSettings;
function BuildMultiRenamePlan(const AEntries: TArray<TFileEntry>;
  const ASettings: TMultiRenameSettings;
  const AExistingNames: TArray<string>;
  const ARegex: IRegexEngine = nil): TMultiRenamePlan;
function ExpandCreateName(const AText, ACursorName, AParentName: string;
  ACursorIsDirectory: Boolean; const ANow: TDateTime): string;

implementation

function DefaultMultiRenameSettings: TMultiRenameSettings;
begin
  Result := Default(TMultiRenameSettings);
  Result.NameMask := '[N]';
  Result.ExtensionMask := '[E]';
  Result.CounterStart := 1;
  Result.CounterStep := 1;
  Result.CounterDigits := 1;
end;

function SplitEntryName(const AEntry: TFileEntry; const ARegex: IRegexEngine;
  out ABase, AExtension: string): Boolean;
var
  Engine: IRegexEngine;
  Match: TRegexMatch;
  ErrorText: string;
begin
  ABase := AEntry.Name;
  AExtension := '';
  if AEntry.IsDirectory then
    Exit(True);
  Engine := ARegex;
  if not Assigned(Engine) then
    Engine := DefaultRegexEngine;
  if not Engine.Match(AEntry.Name, '^(.+)\.([^.]*)$', [], Match, ErrorText) then
    Exit(True);
  if Match.Success and (Length(Match.Groups) >= 3) then
  begin
    ABase := Match.Groups[1];
    AExtension := Match.Groups[2];
  end;
  Result := True;
end;

function RangePart(const AValue, ARange: string; out AResult, AError: string): Boolean;
var
  StartValue, EndValue, Count, Len, CommaPos, DashPos: Integer;
  StartText, EndText: string;
begin
  AResult := AValue;
  AError := '';
  if ARange = '' then
    Exit(True);
  Len := Length(AValue);
  CommaPos := Pos(',', ARange);
  if CommaPos > 0 then
  begin
    StartText := Copy(ARange, 1, CommaPos - 1);
    EndText := Copy(ARange, CommaPos + 1, MaxInt);
    if not TryStrToInt(StartText, StartValue) or not TryStrToInt(EndText, Count) then
    begin
      AError := 'Invalid range [' + ARange + ']';
      Exit(False);
    end;
    if StartValue < 0 then
      StartValue := Len + StartValue + 1;
    if StartValue < 1 then
      StartValue := 1;
    if Count < 0 then
      Count := 0;
    AResult := Copy(AValue, StartValue, Count);
    Exit(True);
  end;
  DashPos := Pos('-', ARange);
  if DashPos > 0 then
  begin
    StartText := Copy(ARange, 1, DashPos - 1);
    EndText := Copy(ARange, DashPos + 1, MaxInt);
    if (StartText = '') or not TryStrToInt(StartText, StartValue) then
    begin
      AError := 'Invalid range [' + ARange + ']';
      Exit(False);
    end;
    if EndText = '' then
      EndValue := Len
    else if not TryStrToInt(EndText, EndValue) then
    begin
      AError := 'Invalid range [' + ARange + ']';
      Exit(False);
    end;
    if StartValue < 0 then
      StartValue := Len + StartValue + 1;
    if EndValue < 0 then
      EndValue := Len + EndValue + 1;
    if StartValue < 1 then
      StartValue := 1;
    if EndValue > Len then
      EndValue := Len;
    if EndValue < StartValue then
      AResult := ''
    else
      AResult := Copy(AValue, StartValue, EndValue - StartValue + 1);
    Exit(True);
  end;
  AError := 'Invalid range [' + ARange + ']';
  Result := False;
end;

function ExpandPlaceholder(const AToken, ABase, AExtension, AParent, ACounter: string;
  const AEntry: TFileEntry; out AResult, AError: string): Boolean;
var
  Range: string;
begin
  AResult := '';
  AError := '';
  if AToken = 'N' then
    AResult := ABase
  else if (AToken <> '') and (AToken[1] = 'N') then
  begin
    Range := Copy(AToken, 2, MaxInt);
    Result := RangePart(ABase, Range, AResult, AError);
    Exit;
  end
  else if AToken = 'E' then
    AResult := AExtension
  else if (AToken <> '') and (AToken[1] = 'E') then
  begin
    Range := Copy(AToken, 2, MaxInt);
    Result := RangePart(AExtension, Range, AResult, AError);
    Exit;
  end
  else if AToken = 'P' then
    AResult := AParent
  else if (AToken <> '') and (AToken[1] = 'P') then
  begin
    Range := Copy(AToken, 2, MaxInt);
    Result := RangePart(AParent, Range, AResult, AError);
    Exit;
  end
  else if AToken = 'C' then
    AResult := ACounter
  else if AToken = 'YMD' then
    AResult := FormatDateTime('yyyymmdd', AEntry.ModifiedAt)
  else if AToken = 'YMDhms' then
    AResult := FormatDateTime('yyyymmddhhnnss', AEntry.ModifiedAt)
  else if AToken = 'hms' then
    AResult := FormatDateTime('hhnnss', AEntry.ModifiedAt)
  else if AToken = 'Y' then
    AResult := FormatDateTime('yyyy', AEntry.ModifiedAt)
  else if AToken = 'M' then
    AResult := FormatDateTime('mm', AEntry.ModifiedAt)
  else if AToken = 'D' then
    AResult := FormatDateTime('dd', AEntry.ModifiedAt)
  else if AToken = 'h' then
    AResult := FormatDateTime('hh', AEntry.ModifiedAt)
  else if AToken = 'm' then
    AResult := FormatDateTime('nn', AEntry.ModifiedAt)
  else if AToken = 's' then
    AResult := FormatDateTime('ss', AEntry.ModifiedAt)
  else
  begin
    AError := 'Unknown placeholder [' + AToken + ']';
    Exit(False);
  end;
  Result := True;
end;

function ExpandMask(const AMask, ABase, AExtension, AParent, ACounter: string;
  const AEntry: TFileEntry; out AResult, AError: string): Boolean;
var
  Index, EndIndex: Integer;
  Token, Piece: string;
begin
  AResult := '';
  AError := '';
  Index := 1;
  while Index <= Length(AMask) do
  begin
    if AMask[Index] = '[' then
    begin
      EndIndex := Index + 1;
      while (EndIndex <= Length(AMask)) and (AMask[EndIndex] <> ']') do
        Inc(EndIndex);
      if EndIndex > Length(AMask) then
      begin
        AError := 'Unclosed placeholder in mask';
        Exit(False);
      end;
      Token := Copy(AMask, Index + 1, EndIndex - Index - 1);
      if Token = '[' then
        AResult := AResult + '['
      else if Token = ']' then
        AResult := AResult + ']'
      else
      begin
        if not ExpandPlaceholder(Token, ABase, AExtension, AParent, ACounter,
          AEntry, Piece, AError) then
          Exit(False);
        AResult := AResult + Piece;
      end;
      Index := EndIndex + 1;
    end
    else
    begin
      AResult := AResult + AMask[Index];
      Inc(Index);
    end;
  end;
  Result := True;
end;

function ExpandCreateName(const AText, ACursorName, AParentName: string;
  ACursorIsDirectory: Boolean; const ANow: TDateTime): string;
var
  Entry: TFileEntry;
  Base, Extension, Expanded, Error: string;
  DotIndex: Integer;
begin
  Result := AText;
  if Pos('[', AText) = 0 then
    Exit;
  Base := ACursorName;
  Extension := '';
  if not ACursorIsDirectory then
  begin
    DotIndex := LastDelimiter('.', ACursorName);
    if (DotIndex > 1) and (DotIndex < Length(ACursorName)) then
    begin
      Base := Copy(ACursorName, 1, DotIndex - 1);
      Extension := Copy(ACursorName, DotIndex + 1, MaxInt);
    end;
  end;
  Entry := Default(TFileEntry);
  Entry.Name := ACursorName;
  Entry.IsDirectory := ACursorIsDirectory;
  Entry.ModifiedAt := ANow;
  if ExpandMask(AText, Base, Extension, AParentName, '1', Entry, Expanded, Error) then
    Result := Expanded;
end;

function CounterText(const ASettings: TMultiRenameSettings; AIndex: Integer): string;
var
  Value: Int64;
begin
  Value := ASettings.CounterStart + Int64(AIndex) * ASettings.CounterStep;
  Result := IntToStr(Value);
  if Value >= 0 then
  begin
    while Length(Result) < ASettings.CounterDigits do
      Result := '0' + Result;
  end;
end;

function ApplySearchReplace(const AText, ASearch, AReplace: string;
  AOnce, ARegex, ASubstitute: Boolean; const AEngine: IRegexEngine;
  out AResult, AError: string): Boolean;
var
  Engine: IRegexEngine;
  Pattern, Replacement: string;
begin
  AResult := AText;
  AError := '';
  if ASearch = '' then
    Exit(True);
  Engine := AEngine;
  if not Assigned(Engine) then
    Engine := DefaultRegexEngine;
  if ARegex then
    Pattern := ASearch
  else
    Pattern := RegexEscapeLiteral(ASearch);
  if ARegex then
    Replacement := AReplace
  else
    Replacement := RegexEscapeReplacement(AReplace);
  if ASubstitute then
    Result := Engine.Substitute(AText, Pattern, Replacement, [trfIgnoreCase],
      AResult, AError)
  else
    Result := Engine.Replace(AText, Pattern, Replacement, [trfIgnoreCase],
      AOnce, AResult, AError);
end;

function ApplyCase(const AText: string; ACase: TMultiRenameCase): string;
begin
  case ACase of
    mrcUpper: Result := UpperCase(AText);
    mrcLower: Result := LowerCase(AText);
    mrcFirstUpper:
      if AText = '' then
        Result := ''
      else
        Result := UpperCase(Copy(AText, 1, 1)) + LowerCase(Copy(AText, 2, MaxInt));
  else
    Result := AText;
  end;
end;

function InvalidLeafName(const AName: string): Boolean;
var
  Ch: Char;
begin
  if (AName = '') or (AName = '.') or (AName = '..') then
    Exit(True);
  for Ch in AName do
    if (Ch < #32) or (Pos(Ch, '<>:"/\|?*') > 0) then
      Exit(True);
  if (AName[Length(AName)] = '.') or (AName[Length(AName)] = ' ') then
    Exit(True);
  Result := False;
end;

function SingleItemName(const AEntry: TFileEntry; const ASettings: TMultiRenameSettings;
  const ARegex: IRegexEngine; AIndex: Integer; out ANewName, AError: string): Boolean;
var
  Base, Extension, Parent, Counter, MaskBase, MaskExtension: string;
  FinalBase, FinalExtension: string;
begin
  ANewName := AEntry.Name;
  AError := '';
  SplitEntryName(AEntry, ARegex, Base, Extension);
  Parent := ExtractFileName(ExcludeTrailingPathDelimiter(ExtractFileDir(AEntry.Location.Path)));
  Counter := CounterText(ASettings, AIndex);
  if not ExpandMask(ASettings.NameMask, Base, Extension, Parent, Counter, AEntry,
    MaskBase, AError) then
    Exit(False);
  if not ExpandMask(ASettings.ExtensionMask, Base, Extension, Parent, Counter, AEntry,
    MaskExtension, AError) then
    Exit(False);
  if not ApplySearchReplace(MaskBase, ASettings.SearchText, ASettings.ReplaceText,
    ASettings.ReplaceOnce, ASettings.UseRegex, ASettings.Substitute, ARegex,
    FinalBase, AError) then
    Exit(False);
  FinalExtension := MaskExtension;
  if ASettings.ReplaceExtension then
    if not ApplySearchReplace(MaskExtension, ASettings.SearchText, ASettings.ReplaceText,
      ASettings.ReplaceOnce, ASettings.UseRegex, ASettings.Substitute, ARegex,
      FinalExtension, AError) then
      Exit(False);
  ANewName := FinalBase;
  if FinalExtension <> '' then
  begin
    if FinalExtension[1] = '.' then
      ANewName := ANewName + FinalExtension
    else
      ANewName := ANewName + '.' + FinalExtension;
  end;
  ANewName := ApplyCase(ANewName, ASettings.CaseMode);
  if InvalidLeafName(ANewName) then
  begin
    AError := 'Invalid file name';
    Exit(False);
  end;
  Result := True;
end;

function BuildMultiRenamePlan(const AEntries: TArray<TFileEntry>;
  const ASettings: TMultiRenameSettings;
  const AExistingNames: TArray<string>;
  const ARegex: IRegexEngine): TMultiRenamePlan;
var
  Index, ExistingIndex, OtherIndex: Integer;
  Item: TMultiRenameItem;
  NewName, ErrorText: string;
  ExistsConflict, Duplicate: Boolean;
begin
  Result := Default(TMultiRenamePlan);
  SetLength(Result.Items, Length(AEntries));
  for Index := 0 to High(AEntries) do
  begin
    Item := Default(TMultiRenameItem);
    Item.Entry := AEntries[Index];
    Item.OldName := AEntries[Index].Name;
    Item.NewName := Item.OldName;
    Item.Valid := True;
    if not SingleItemName(AEntries[Index], ASettings, ARegex, Index, NewName, ErrorText) then
    begin
      Item.Valid := False;
      Item.Error := ErrorText;
      Inc(Result.ErrorCount);
    end
    else
    begin
      Item.NewName := NewName;
      Item.Changed := NewName <> Item.OldName;
      ExistsConflict := False;
      if Item.Changed then
        for ExistingIndex := 0 to High(AExistingNames) do
          if SameText(AExistingNames[ExistingIndex], NewName) and
            not SameText(NewName, Item.OldName) then
          begin
            ExistsConflict := True;
            Break;
          end;
      if ExistsConflict then
      begin
        Item.Conflict := True;
        Item.Error := 'A file or folder with this name already exists';
      end;
    end;
    Result.Items[Index] := Item;
  end;
  for Index := 0 to High(Result.Items) do
  begin
    if not Result.Items[Index].Changed or not Result.Items[Index].Valid then
      Continue;
    Duplicate := False;
    for OtherIndex := 0 to High(Result.Items) do
      if (OtherIndex <> Index) and Result.Items[OtherIndex].Changed and
        SameText(Result.Items[Index].NewName, Result.Items[OtherIndex].NewName) then
      begin
        Duplicate := True;
        Break;
      end;
    if Duplicate then
    begin
      Result.Items[Index].Conflict := True;
      Result.Items[Index].Error := 'The new name is duplicated in the selection';
    end;
  end;
  for Index := 0 to High(Result.Items) do
  begin
    if Result.Items[Index].Conflict then
      Inc(Result.ConflictCount);
    if Result.Items[Index].Changed and Result.Items[Index].Valid and
      not Result.Items[Index].Conflict then
      Inc(Result.ChangedCount);
  end;
end;

constructor TMultiRenameExecutor.Create(const APort: IFileRename);
begin
  inherited Create;
  FPort := APort;
end;

function TMultiRenameExecutor.Execute(const APlan: TMultiRenamePlan): TMultiRenameOutcome;
var
  Index: Integer;
  Context: TOperationContext;
  Outcome: TOperationOutcome;
  Applied: TMultiRenameAppliedItem;
begin
  Result := Default(TMultiRenameOutcome);
  for Index := 0 to High(APlan.Items) do
  begin
    if not APlan.Items[Index].Changed or not APlan.Items[Index].Valid or
      APlan.Items[Index].Conflict then
      Continue;
    Context := Default(TOperationContext);
    Context.SuppressProgressUi := True;
    Context.Unattended := True;
    Outcome := FPort.Rename(APlan.Items[Index].Entry.Location,
      APlan.Items[Index].NewName, Context);
    if Outcome.Status = osSucceeded then
    begin
      Applied := Default(TMultiRenameAppliedItem);
      Applied.OldLocation := APlan.Items[Index].Entry.Location;
      Applied.OldName := APlan.Items[Index].OldName;
      Applied.NewName := APlan.Items[Index].NewName;
      FApplied := FApplied + [Applied];
      Result.Applied := Result.Applied + [Applied];
      Inc(Result.Succeeded);
    end
    else
    begin
      Inc(Result.Failed);
      if Result.MessageText = '' then
        Result.MessageText := Outcome.MessageText;
    end;
  end;
  if (Result.Succeeded > 0) and (Result.Failed = 0) then
    Result.MessageText := Format('Renamed: %d', [Result.Succeeded])
  else if Result.MessageText = '' then
    Result.MessageText := Format('Renamed: %d, failed: %d',
      [Result.Succeeded, Result.Failed]);
end;

function TMultiRenameExecutor.Undo: TMultiRenameOutcome;
var
  Index: Integer;
  Context: TOperationContext;
  Outcome: TOperationOutcome;
  Location: TFileLocation;
  Applied: TMultiRenameAppliedItem;
  Remaining: TArray<TMultiRenameAppliedItem>;
begin
  Result := Default(TMultiRenameOutcome);
  Remaining := nil;
  for Index := High(FApplied) downto 0 do
  begin
    Applied := FApplied[Index];
    Location := FApplied[Index].OldLocation;
    Location.Path := IncludeTrailingPathDelimiter(ExtractFileDir(Location.Path)) +
      FApplied[Index].NewName;
    Context := Default(TOperationContext);
    Context.SuppressProgressUi := True;
    Context.Unattended := True;
    Outcome := FPort.Rename(Location, FApplied[Index].OldName, Context);
    if Outcome.Status = osSucceeded then
    begin
      Result.Applied := Result.Applied + [Applied];
      Inc(Result.Succeeded)
    end
    else
    begin
      Inc(Result.Failed);
      if Result.MessageText = '' then
        Result.MessageText := Outcome.MessageText;
      Remaining := Remaining + [FApplied[Index]];
    end;
  end;
  FApplied := Remaining;
  if (Result.Succeeded > 0) and (Result.Failed = 0) then
    Result.MessageText := Format('Restored: %d', [Result.Succeeded])
  else if Result.MessageText = '' then
    Result.MessageText := Format('Restored: %d, failed: %d',
      [Result.Succeeded, Result.Failed]);
end;

function TMultiRenameExecutor.CanUndo: Boolean;
begin
  Result := Length(FApplied) > 0;
end;

constructor TMultiRenamePresenter.Create(const AView: IMultiRenameView;
  const AEntries: TArray<TFileEntry>; const AExistingNames: TArray<string>;
  const AExecutor: IMultiRenameExecutor; const ARegex: IRegexEngine);
begin
  inherited Create;
  FView := AView;
  FEntries := AEntries;
  FExistingNames := AExistingNames;
  FExecutor := AExecutor;
  FRegex := ARegex;
  FSettings := DefaultMultiRenameSettings;
  Refresh;
end;

procedure TMultiRenamePresenter.ReplaceExistingName(const AOldName, ANewName: string);
var
  Index: Integer;
begin
  for Index := 0 to High(FExistingNames) do
    if SameText(FExistingNames[Index], AOldName) then
      FExistingNames[Index] := ANewName;
end;

function TMultiRenamePresenter.CanExecute: Boolean;
begin
  Result := Assigned(FExecutor) and (FPlan.ErrorCount = 0) and
    (FPlan.ConflictCount = 0) and (FPlan.ChangedCount > 0);
end;

function TMultiRenamePresenter.PreviewStatus: string;
begin
  if FPlan.ErrorCount > 0 then
    Result := Format('Errors: %d', [FPlan.ErrorCount])
  else if FPlan.ConflictCount > 0 then
    Result := Format('Conflicts: %d', [FPlan.ConflictCount])
  else if FPlan.ChangedCount = 0 then
    Result := 'No changes'
  else
    Result := Format('Ready to rename: %d', [FPlan.ChangedCount]);
end;

procedure TMultiRenamePresenter.Refresh;
begin
  FPlan := BuildMultiRenamePlan(FEntries, FSettings, FExistingNames, FRegex);
  if Assigned(FView) then
  begin
    FView.ShowMultiRenamePlan(FPlan);
    FView.ShowMultiRenameStatus(PreviewStatus, CanExecute,
      Assigned(FExecutor) and FExecutor.CanUndo);
  end;
end;

procedure TMultiRenamePresenter.SetSettings(const ASettings: TMultiRenameSettings);
begin
  FSettings := ASettings;
  Refresh;
end;

procedure TMultiRenamePresenter.Execute;
var
  Outcome: TMultiRenameOutcome;
  Index: Integer;
  Applied: TMultiRenameAppliedItem;
  Found: Boolean;
begin
  if not Assigned(FExecutor) or not CanExecute then
    Exit;
  Outcome := FExecutor.Execute(FPlan);
  for Applied in Outcome.Applied do
  begin
    Found := False;
    for Index := 0 to High(FEntries) do
      if not Found and SameText(FEntries[Index].Name, Applied.OldName) and
        SameText(FEntries[Index].Location.Path, Applied.OldLocation.Path) then
      begin
        FEntries[Index].Name := Applied.NewName;
        FEntries[Index].Location.Path := IncludeTrailingPathDelimiter(
          ExtractFileDir(FEntries[Index].Location.Path)) + Applied.NewName;
        ReplaceExistingName(Applied.OldName, Applied.NewName);
        Found := True;
      end;
  end;
  Refresh;
  if Assigned(FView) then
    FView.ShowMultiRenameStatus(Outcome.MessageText, CanExecute, FExecutor.CanUndo);
end;

procedure TMultiRenamePresenter.Undo;
var
  Outcome: TMultiRenameOutcome;
  Index: Integer;
  Applied: TMultiRenameAppliedItem;
  Found: Boolean;
begin
  if not Assigned(FExecutor) or not FExecutor.CanUndo then
    Exit;
  Outcome := FExecutor.Undo;
  for Applied in Outcome.Applied do
  begin
    Found := False;
    for Index := 0 to High(FEntries) do
      if not Found and SameText(FEntries[Index].Name, Applied.NewName) and
        SameText(FEntries[Index].Location.Path, IncludeTrailingPathDelimiter(
          ExtractFileDir(Applied.OldLocation.Path)) + Applied.NewName) then
      begin
        FEntries[Index].Name := Applied.OldName;
        FEntries[Index].Location.Path := Applied.OldLocation.Path;
        ReplaceExistingName(Applied.NewName, Applied.OldName);
        Found := True;
      end;
  end;
  Refresh;
  if Assigned(FView) then
    FView.ShowMultiRenameStatus(Outcome.MessageText, CanExecute, FExecutor.CanUndo);
end;

end.
