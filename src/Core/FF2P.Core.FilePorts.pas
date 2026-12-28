unit FF2P.Core.FilePorts;

interface

uses
  FF2P.Core.Operations;

type
  TFileLocation = record
    ProviderId: string;
    Path: string;
  end;

  TFileAttribute = (fatReadOnly, fatHidden, fatSystem, fatArchive, fatCompressed, fatEncrypted);
  TFileAttributes = set of TFileAttribute;
  TAttributeChange = (acUnchanged, acSet, acClear);
  TAttributeChanges = array[TFileAttribute] of TAttributeChange;

  TFileEntry = record
    Location: TFileLocation;
    Name: string;
    RelativePath: string;
    IsDirectory: Boolean;
    IsReparsePoint: Boolean;
    Attributes: TFileAttributes;
    SizeBytes: Int64;
    ModifiedAt: TDateTime;
  end;

  IDirectoryReader = interface
    function List(const ADirectory: TFileLocation; const AContext: TOperationContext;
      out AEntries: TArray<TFileEntry>): TOperationOutcome;
  end;

  ICopyExclusions = interface
    function IsExcluded(const APath: string): Boolean;
    procedure Exclude(const APath: string);
  end;

  TCopyRequest = record
    Sources: TArray<TFileLocation>;
    Destination: TFileLocation;
    Name: string;
    ExcludedPaths: TArray<string>;
    Exclusions: ICopyExclusions;
  end;

  IFileCopy = interface
    function Copy(const ARequest: TCopyRequest; const AContext: TOperationContext): TOperationOutcome;
  end;

  IFileMove = interface
    function Move(const ASources: TArray<TFileLocation>; const ADestination: TFileLocation;
      const AContext: TOperationContext): TOperationOutcome;
  end;

  IFileRename = interface
    function Rename(const ASource: TFileLocation; const ANewName: string;
      const AContext: TOperationContext): TOperationOutcome;
  end;

  TDeleteDisposition = (ddRecycle, ddPermanent);

  IFileDelete = interface
    function Delete(const ASources: TArray<TFileLocation>; ADisposition: TDeleteDisposition;
      const AContext: TOperationContext): TOperationOutcome;
  end;

  IDirectoryCreate = interface
    function CreateDirectory(const AParent: TFileLocation; const AName: string;
      const AContext: TOperationContext): TOperationOutcome;
  end;

  ITextFileCreate = interface
    function CreateTextFile(const AParent: TFileLocation; const AName: string;
      const AContext: TOperationContext): TOperationOutcome;
  end;

  IShortcutCreate = interface
    function CreateShortcut(const ATarget: TFileLocation; const ADestination: TFileLocation;
      const AName: string; const AContext: TOperationContext): TOperationOutcome;
  end;

  IFileAttributes = interface
    function SetAttributes(const ALocation: TFileLocation; const AAttributes: TFileAttributes;
      const AContext: TOperationContext): TOperationOutcome;
    function ApplyAttributes(const ALocation: TFileLocation; const AChanges: TAttributeChanges;
      ARecursive: Boolean; ASetModified: Boolean; const AModifiedAt: TDateTime;
      const AContext: TOperationContext): TOperationOutcome;
  end;

  IFileProperties = interface
    function ShowProperties(const ALocations: TArray<TFileLocation>;
      const AContext: TOperationContext): TOperationOutcome;
  end;

  IFileOpen = interface
    function Open(const ALocation: TFileLocation; const AContext: TOperationContext): TOperationOutcome;
  end;

  IFileVerbLauncher = interface
    function Launch(const ALocation: TFileLocation; const AVerb: string;
      const AContext: TOperationContext): TOperationOutcome;
  end;

  ISystemContextMenu = interface
    function Show(const ATargets: TArray<TFileLocation>; ABackground: Boolean;
      AScreenX, AScreenY: Integer): TOperationOutcome;
  end;

  TVolumeKind = (vkUnknown, vkFixed, vkFloppy, vkOptical, vkFlash, vkNetwork);

  TVolumeInfo = record
    Root: TFileLocation;
    Kind: TVolumeKind;
    LabelText: string;
    RemoteName: string;
  end;

  IAliasTargets = interface
    function TryTarget(const AName: string; out ATarget: string): Boolean;
  end;

  IVolumeReader = interface
    function ListVolumes(out AVolumes: TArray<TVolumeInfo>): TOperationOutcome;
  end;

function ApplyNameMask(const AName, AMask: string): string;
function NewCopyExclusions: ICopyExclusions;

implementation

uses
  System.SysUtils;

type
  TCopyExclusions = class(TInterfacedObject, ICopyExclusions)
  private
    FPaths: TArray<string>;
  public
    function IsExcluded(const APath: string): Boolean;
    procedure Exclude(const APath: string);
  end;

function NormalizedExclusionPath(const APath: string): string;
begin
  Result := APath.Trim.Replace('/', '\');
  if Result.StartsWith('\\?\UNC\') then
    Result := '\\' + Copy(Result, 9, MaxInt)
  else if Result.StartsWith('\\?\') then
    Result := Copy(Result, 5, MaxInt);
  Result := ExcludeTrailingPathDelimiter(Result);
end;

function NewCopyExclusions: ICopyExclusions;
begin
  Result := TCopyExclusions.Create;
end;

function TCopyExclusions.IsExcluded(const APath: string): Boolean;
var
  Index: Integer;
  Normalized: string;
begin
  Normalized := NormalizedExclusionPath(APath);
  TMonitor.Enter(Self);
  try
    for Index := 0 to High(FPaths) do
      if SameText(FPaths[Index], Normalized) then
        Exit(True);
    Result := False;
  finally
    TMonitor.Exit(Self);
  end;
end;

procedure TCopyExclusions.Exclude(const APath: string);
var
  Normalized: string;
  Index: Integer;
begin
  Normalized := NormalizedExclusionPath(APath);
  if Normalized = '' then
    Exit;
  TMonitor.Enter(Self);
  try
    for Index := 0 to High(FPaths) do
      if SameText(FPaths[Index], Normalized) then
        Exit;
    FPaths := FPaths + [Normalized];
  finally
    TMonitor.Exit(Self);
  end;
end;

function ApplyNameMask(const AName, AMask: string): string;
var
  Index: Integer;
begin
  if AMask.Trim = '' then
    Exit(AName);
  Result := AMask;
  Index := Pos('*', Result);
  if Index > 0 then
    Result := Copy(Result, 1, Index - 1) + ChangeFileExt(AName, '') +
      Copy(Result, Index + 1, MaxInt);
end;

end.
