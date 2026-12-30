unit FF2P.Core.FileCommandContext;

interface

uses
  FF2P.Core.FilePorts,
  FF2P.Core.Operations;

type
  TFileCommandContext = record
  strict private
    FSourceDirectory: TFileLocation;
    FDestinationDirectory: TFileLocation;
    FName: string;
    FTransfer: TTransferOptions;
    FBackground: Boolean;
    FReplaceConfirmed: Boolean;
    FRenameConfirmed: Boolean;
    FConflictPolicy: TConflictPolicy;
    FItemPolicies: TArray<TConflictPolicy>;
    FItemNames: TArray<string>;
    FAttributes: TFileAttributes;
    FAttributeChanges: TAttributeChanges;
    FHasAttributeChanges: Boolean;
    FRecursive: Boolean;
    FSetModified: Boolean;
    FModifiedAt: TDateTime;
    FSelectedLocations: TArray<TFileLocation>;
    FExcludedPaths: TArray<string>;
    FExclusions: ICopyExclusions;
  public
    class function Capture(const ASourceDirectory, ADestinationDirectory: TFileLocation;
      const ASelectedLocations: TArray<TFileLocation>; const AName: string = '';
      ABackground: Boolean = False; AReplaceConfirmed: Boolean = False;
      ARenameConfirmed: Boolean = False; const AAttributes: TFileAttributes = []): TFileCommandContext; static;
    procedure ConfigureAttributes(const AChanges: TAttributeChanges; ARecursive: Boolean;
      ASetModified: Boolean; const AModifiedAt: TDateTime);
    procedure ConfigureConflicts(AConflictPolicy: TConflictPolicy;
      const AItemPolicies: TArray<TConflictPolicy>);
    procedure ConfigureItemNames(const AItemNames: TArray<string>);
    procedure ConfigureSources(const ASelectedLocations: TArray<TFileLocation>);
    procedure ConfigureExcludedPaths(const AExcludedPaths: TArray<string>);
    procedure ConfigureExclusions(const AExclusions: ICopyExclusions);
    function CopyRequest: TCopyRequest;
    property Transfer: TTransferOptions read FTransfer write FTransfer;
    property Background: Boolean read FBackground;
    property ReplaceConfirmed: Boolean read FReplaceConfirmed;
    property RenameConfirmed: Boolean read FRenameConfirmed;
    property ConflictPolicy: TConflictPolicy read FConflictPolicy;
    property ItemPolicies: TArray<TConflictPolicy> read FItemPolicies;
    property ItemNames: TArray<string> read FItemNames;
    property Attributes: TFileAttributes read FAttributes;
    property AttributeChanges: TAttributeChanges read FAttributeChanges;
    property HasAttributeChanges: Boolean read FHasAttributeChanges;
    property Recursive: Boolean read FRecursive;
    property SetModified: Boolean read FSetModified;
    property ModifiedAt: TDateTime read FModifiedAt;
    property Name: string read FName;
    property SourceDirectory: TFileLocation read FSourceDirectory;
    property DestinationDirectory: TFileLocation read FDestinationDirectory;
    property Exclusions: ICopyExclusions read FExclusions;
  end;

implementation

class function TFileCommandContext.Capture(
  const ASourceDirectory, ADestinationDirectory: TFileLocation;
  const ASelectedLocations: TArray<TFileLocation>; const AName: string; ABackground: Boolean;
  AReplaceConfirmed: Boolean; ARenameConfirmed: Boolean;
  const AAttributes: TFileAttributes): TFileCommandContext;
begin
  Result.FName := AName;
  Result.FBackground := ABackground;
  Result.FReplaceConfirmed := AReplaceConfirmed;
  Result.FRenameConfirmed := ARenameConfirmed;
  Result.FAttributes := AAttributes;
  Result.FSourceDirectory := ASourceDirectory;
  Result.FDestinationDirectory := ADestinationDirectory;
  Result.FTransfer := Default(TTransferOptions);
  Result.FSelectedLocations := System.Copy(ASelectedLocations);
end;

function TFileCommandContext.CopyRequest: TCopyRequest;
begin
  Result.Sources := System.Copy(FSelectedLocations);
  Result.Destination := FDestinationDirectory;
  Result.Name := FName;
  Result.ExcludedPaths := System.Copy(FExcludedPaths);
  Result.Exclusions := FExclusions;
end;

procedure TFileCommandContext.ConfigureAttributes(const AChanges: TAttributeChanges;
  ARecursive: Boolean; ASetModified: Boolean; const AModifiedAt: TDateTime);
begin
  FAttributeChanges := AChanges;
  FHasAttributeChanges := True;
  FRecursive := ARecursive;
  FSetModified := ASetModified;
  FModifiedAt := AModifiedAt;
end;

procedure TFileCommandContext.ConfigureConflicts(AConflictPolicy: TConflictPolicy;
  const AItemPolicies: TArray<TConflictPolicy>);
begin
  FConflictPolicy := AConflictPolicy;
  FItemPolicies := System.Copy(AItemPolicies);
end;

procedure TFileCommandContext.ConfigureItemNames(const AItemNames: TArray<string>);
begin
  FItemNames := System.Copy(AItemNames);
end;

procedure TFileCommandContext.ConfigureSources(const ASelectedLocations: TArray<TFileLocation>);
begin
  FSelectedLocations := System.Copy(ASelectedLocations);
end;

procedure TFileCommandContext.ConfigureExcludedPaths(const AExcludedPaths: TArray<string>);
begin
  FExcludedPaths := System.Copy(AExcludedPaths);
end;

procedure TFileCommandContext.ConfigureExclusions(const AExclusions: ICopyExclusions);
begin
  FExclusions := AExclusions;
end;

end.
