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
  end;

  IConflictMetadata = interface
    function TryDescribe(const ASource, ADestination: TFileLocation;
      out AConflict: TTransferConflict): Boolean;
  end;

  TConflictDecision = record
    Action: TConflictAction;
    ApplyToAll: Boolean;
  end;

  IFileConflictPrompt = interface
    function Resolve(const AConflict: TTransferConflict): TConflictDecision;
  end;

  TConflictResolver = class
  public
    class function IsOlder(const AConflict: TTransferConflict): Boolean; static;
    class function Suggest(const AConflict: TTransferConflict): TConflictAction; static;
    class function Applied(const AConflict: TTransferConflict;
      const AAction: TConflictAction): TConflictAction; static;
    class function NeedsPrompt(const AConflict: TTransferConflict): Boolean; static;
  end;

function DefaultConflictAction: TConflictAction;
function ConflictActionCaption(const AAction: TConflictAction): string;
function ConflictKindText(const AConflict: TTransferConflict): string;
function ConflictKindKey(const AKind: TConflictKind): string;

implementation

function DefaultConflictAction: TConflictAction;
begin
  // Safe default: keep both files, exactly like the quiet Shell mode.
  Result := caRename;
end;

class function TConflictResolver.IsOlder(const AConflict: TTransferConflict): Boolean;
begin
  Result := AConflict.SourceModified < AConflict.DestinationModified;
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
    caRename: Result := 'Rename';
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

end.
