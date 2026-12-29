unit FF2P.Presentation.TransferConflicts;

interface

uses
  System.SysUtils,
  FF2P.Core.FilePorts,
  FF2P.Core.Operations;

type
  TConflictKind = (ckNone, ckSameFile, ckFileVsDirectory, ckDirectoryVsFile, ckCaseOnly);

  TConflictAction = (caReplace, caSkip, caReplaceOlder, caRename, caCancel);

  TTransferConflict = record
    Kind: TConflictKind;
    Source: TFileLocation;
    Destination: TFileLocation;
    SourceSize: Int64;
    DestinationSize: Int64;
    SourceModified: TDateTime;
    DestinationModified: TDateTime;
    SourceIsDirectory: Boolean;
    DestinationIsDirectory: Boolean;
    SameLocation: Boolean;
    SourceAttributes: TFileAttributes;
    DestinationAttributes: TFileAttributes;
  end;

  IConflictMetadata = interface
    function TryDescribe(const ASource, ADestination: TFileLocation;
      out AConflict: TTransferConflict): Boolean;
  end;

  TConflictDecision = record
    Action: TConflictAction;
    ApplyToAll: Boolean;
    NewName: string;
  end;

  TConflictRenameError = (creNone, creEmpty, creInvalid, creExists);

  IFileConflictPrompt = interface
    function Resolve(const AConflict: TTransferConflict): TConflictDecision;
  end;

  TPathExistsProbe = reference to function(const APath: string): Boolean;

  TConflictResolver = class
  public
    class function IsOlder(const AConflict: TTransferConflict): Boolean; static;
    class function CanReplace(const AConflict: TTransferConflict): Boolean; static;
    class function Suggest(const AConflict: TTransferConflict): TConflictAction; static;
    class function Applied(const AConflict: TTransferConflict;
      const AAction: TConflictAction): TConflictAction; static;
    class function ApplyPolicy(const AConflict: TTransferConflict;
      const APolicy: TConflictPolicy): TConflictAction; static;
    class function NeedsPrompt(const AConflict: TTransferConflict): Boolean; static;
  end;

function DefaultConflictAction: TConflictAction;
function ConflictActionCaption(const AAction: TConflictAction): string;
function ConflictKindText(const AConflict: TTransferConflict): string;
function ConflictKindKey(const AKind: TConflictKind): string;
function ConflictPolicyCaption(const APolicy: TConflictPolicy): string;
function ConflictPolicyKey(const APolicy: TConflictPolicy): string;
function ConflictActionToPolicy(const AAction: TConflictAction): TConflictPolicy;
function ConflictPolicyToAction(const APolicy: TConflictPolicy): TConflictAction;
function UniqueConflictPath(const APath: string; AIsDirectory: Boolean;
  const AExists: TPathExistsProbe): string;
function ValidateConflictRename(const AConflict: TTransferConflict;
  const ANewName: string; const AExists: TPathExistsProbe;
  out AError: TConflictRenameError): Boolean;

function PlanMoveNames(const ASources: TArray<TFileLocation>;
  const AContext: TOperationContext; const AExists: TPathExistsProbe;
  out ANames: TArray<string>): TOperationOutcome;

implementation

uses
  System.Classes;

function DefaultConflictAction: TConflictAction;
begin
  // Safe default: keep both files, exactly like the quiet Shell mode.
  Result := caRename;
end;

class function TConflictResolver.IsOlder(const AConflict: TTransferConflict): Boolean;
begin
  Result := AConflict.SourceModified < AConflict.DestinationModified;
end;

class function TConflictResolver.CanReplace(const AConflict: TTransferConflict): Boolean;
begin
  Result := (AConflict.Kind in [ckSameFile, ckCaseOnly]) and not AConflict.SameLocation and
    not AConflict.SourceIsDirectory and not AConflict.DestinationIsDirectory;
end;

class function TConflictResolver.Suggest(const AConflict: TTransferConflict): TConflictAction;
begin
  Result := DefaultConflictAction;
  if AConflict.Kind = ckNone then
    Result := caReplace;
end;

class function TConflictResolver.Applied(const AConflict: TTransferConflict;
  const AAction: TConflictAction): TConflictAction;
begin
  if AAction = caReplaceOlder then
  begin
    if IsOlder(AConflict) then
      Result := caSkip
    else
      Result := caReplace;
  end
  else
    Result := AAction;
end;

class function TConflictResolver.ApplyPolicy(const AConflict: TTransferConflict;
  const APolicy: TConflictPolicy): TConflictAction;
begin
  if not NeedsPrompt(AConflict) then
    Exit(caReplace);
  case APolicy of
    cpReplace:
      if CanReplace(AConflict) then
        Result := caReplace
      else
        Result := caSkip;
    cpSkip:
      Result := caSkip;
    cpReplaceOlder:
      if not CanReplace(AConflict) then
        Result := caSkip
      else
        Result := Applied(AConflict, caReplaceOlder);
  else
    Result := caRename;
  end;
end;

class function TConflictResolver.NeedsPrompt(const AConflict: TTransferConflict): Boolean;
begin
  Result := AConflict.Kind <> ckNone;
end;

function ConflictActionCaption(const AAction: TConflictAction): string;
begin
  case AAction of
    caReplace: Result := 'Replace';
    caSkip: Result := 'Skip';
    caReplaceOlder: Result := 'Replace older';
    caRename: Result := 'Keep both';
    caCancel: Result := 'Cancel';
  else
    Result := '';
  end;
end;

function ConflictKindText(const AConflict: TTransferConflict): string;
begin
  case AConflict.Kind of
    ckFileVsDirectory: Result := 'A file cannot replace a folder';
    ckDirectoryVsFile: Result := 'A folder cannot replace a file';
    ckCaseOnly: Result := 'The names differ only in case';
    ckSameFile: Result := 'The same name exists';
  else
    Result := '';
  end;
end;

function ConflictKindKey(const AKind: TConflictKind): string;
begin
  case AKind of
    ckFileVsDirectory: Result := 'conflict.file_vs_directory';
    ckDirectoryVsFile: Result := 'conflict.directory_vs_file';
    ckCaseOnly: Result := 'conflict.case_only';
  else
    Result := 'conflict.same_name';
  end;
end;

function ConflictPolicyCaption(const APolicy: TConflictPolicy): string;
begin
  case APolicy of
    cpReplace: Result := 'Replace';
    cpSkip: Result := 'Skip';
    cpReplaceOlder: Result := 'Replace older';
  else
    Result := 'Keep both';
  end;
end;

function ConflictPolicyKey(const APolicy: TConflictPolicy): string;
begin
  case APolicy of
    cpReplace: Result := 'conflict.replace';
    cpSkip: Result := 'conflict.skip';
    cpReplaceOlder: Result := 'conflict.replace_older';
  else
    Result := 'conflict.keep_both';
  end;
end;

function ConflictActionToPolicy(const AAction: TConflictAction): TConflictPolicy;
begin
  case AAction of
    caReplace: Result := cpReplace;
    caSkip: Result := cpSkip;
    caReplaceOlder: Result := cpReplaceOlder;
  else
    Result := cpKeepBoth;
  end;
end;

function ConflictPolicyToAction(const APolicy: TConflictPolicy): TConflictAction;
begin
  case APolicy of
    cpReplace: Result := caReplace;
    cpSkip: Result := caSkip;
    cpReplaceOlder: Result := caReplaceOlder;
  else
    Result := caRename;
  end;
end;

procedure SplitRenameName(const AName: string; AIsDirectory: Boolean;
  out ABase, AExtension: string);
var
  Dot: Integer;
begin
  if AIsDirectory then
  begin
    ABase := AName;
    AExtension := '';
    Exit;
  end;
  Dot := LastDelimiter('.', AName);
  if (Dot <= 1) or (Dot = Length(AName)) then
  begin
    ABase := AName;
    AExtension := '';
  end
  else
  begin
    ABase := Copy(AName, 1, Dot - 1);
    AExtension := Copy(AName, Dot, MaxInt);
  end;
end;

function UniqueConflictPath(const APath: string; AIsDirectory: Boolean;
  const AExists: TPathExistsProbe): string;
const
  MaxAttempts = 10000;
var
  Directory, Name, Base, Extension, Candidate: string;
  Index: Integer;
begin
  Directory := ExtractFileDir(APath);
  Name := ExtractFileName(APath);
  SplitRenameName(Name, AIsDirectory, Base, Extension);
  Result := APath;
  if not Assigned(AExists) then
    Exit;
  for Index := 2 to MaxAttempts do
  begin
    Candidate := Base + ' (' + IntToStr(Index) + ')' + Extension;
    if Directory <> '' then
      Candidate := IncludeTrailingPathDelimiter(Directory) + Candidate;
    if not AExists(Candidate) then
      Exit(Candidate);
  end;
  Result := Candidate;
end;

function IsReservedDeviceName(const AName: string): Boolean;
var
  Base: string;
  Dot: Integer;
begin
  Base := UpperCase(AName);
  Dot := Pos('.', Base);
  if Dot > 0 then
    Base := Copy(Base, 1, Dot - 1);
  Base := Base.Trim;
  if (Base = 'CON') or (Base = 'PRN') or (Base = 'AUX') or (Base = 'NUL') then
    Exit(True);
  Result := (Length(Base) = 4) and
    ((Copy(Base, 1, 3) = 'COM') or (Copy(Base, 1, 3) = 'LPT')) and
    (Base[4] >= '1') and (Base[4] <= '9');
end;

function InvalidConflictLeafName(const AName: string): Boolean;
var
  Ch: Char;
begin
  if (AName = '') or (AName = '.') or (AName = '..') then
    Exit(True);
  for Ch in AName do
    if (Ch < #32) or (Ch in ['<', '>', ':', '"', '/', '\', '|', '?', '*']) then
      Exit(True);
  if (AName[Length(AName)] = '.') or (AName[Length(AName)] = ' ') then
    Exit(True);
  Result := IsReservedDeviceName(AName);
end;

function ValidateConflictRename(const AConflict: TTransferConflict;
  const ANewName: string; const AExists: TPathExistsProbe;
  out AError: TConflictRenameError): Boolean;
var
  Name, TargetPath: string;
begin
  AError := creNone;
  Name := ANewName.Trim;
  if Name = '' then
  begin
    AError := creEmpty;
    Exit(False);
  end;
  if InvalidConflictLeafName(Name) then
  begin
    AError := creInvalid;
    Exit(False);
  end;
  TargetPath := IncludeTrailingPathDelimiter(ExtractFileDir(AConflict.Destination.Path)) + Name;
  if Assigned(AExists) and AExists(TargetPath) then
  begin
    AError := creExists;
    Exit(False);
  end;
  Result := True;
end;

function PlanMoveNames(const ASources: TArray<TFileLocation>;
  const AContext: TOperationContext; const AExists: TPathExistsProbe;
  out ANames: TArray<string>): TOperationOutcome;
var
  Reserved: TStringList;
  Name: string;
  Policy: TConflictPolicy;
  Index: Integer;
  Taken: TPathExistsProbe;
begin
  SetLength(ANames, Length(ASources));
  Reserved := TStringList.Create;
  try
    Reserved.Sorted := True;
    Reserved.CaseSensitive := False;
    Taken :=
      function(const ACandidate: string): Boolean
      begin
        Result := (Reserved.IndexOf(ACandidate) >= 0) or AExists(ACandidate);
      end;
    for Index := 0 to High(ASources) do
    begin
      Name := EffectiveItemName(AContext, Index);
      if Name = '' then
        Name := ExtractFileName(ExcludeTrailingPathDelimiter(
          ASources[Index].Path.Replace('/', '\')));
      if InvalidConflictLeafName(Name) or (Name.Trim = '') then
        Exit(TOperationOutcome.Create(osFailed, 'Invalid destination name: ' + Name));
      Policy := EffectiveConflictPolicy(AContext, Index);
      // Replace applies only to pre-existing targets, never to a preceding selection.
      if (Reserved.IndexOf(Name) >= 0) and (Policy in [cpReplace, cpReplaceOlder]) then
        Exit(TOperationOutcome.Create(osFailed, 'Duplicate move target: ' + Name));
      if (Policy = cpKeepBoth) and Taken(Name) then
      begin
        Name := UniqueConflictPath(Name, False, Taken);
        if Taken(Name) then
          Exit(TOperationOutcome.Create(osFailed, 'No free destination name: ' + Name));
      end;
      if (Policy = cpSkip) and Taken(Name) then
        Name := ''
      else
        Reserved.Add(Name);
      ANames[Index] := Name;
    end;
    Result := TOperationOutcome.Create(osSucceeded);
  finally
    Reserved.Free;
  end;
end;

end.
