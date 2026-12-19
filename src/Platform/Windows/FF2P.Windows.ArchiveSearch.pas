unit FF2P.Windows.ArchiveSearch;

interface

uses
  FF2P.Core.ArchiveFileSystem,
  FF2P.Core.FilePorts,
  FF2P.Core.FileSearch,
  FF2P.Core.Operations;

type
  TArchiveAwareSearchText = class(TInterfacedObject,
    ISearchFileText, ISearchFileContent, ISearchFileHash)
  private
    FInner: ISearchFileText;
    FCatalog: IArchiveCatalog;
    function TryMaterialize(const AFile: TFileLocation;
      out ALocalPath: string): Boolean;
  public
    constructor Create(const AInner: ISearchFileText; const ACatalog: IArchiveCatalog);
    function Contains(const AFile: TFileLocation; const AText: string;
      AMatchCase: Boolean; const AContext: TOperationContext): Boolean;
    function Matches(const AFile: TFileLocation; const AText: string;
      const AOptions: TContentSearchOptions; AMatchCase: Boolean;
      const AContext: TOperationContext): Boolean;
    function Hash(const AFile: TFileLocation;
      const AContext: TOperationContext): string;
  end;

implementation

uses
  System.SysUtils,
  FF2P.Windows.Paths;

constructor TArchiveAwareSearchText.Create(const AInner: ISearchFileText;
  const ACatalog: IArchiveCatalog);
begin
  inherited Create;
  FInner := AInner;
  FCatalog := ACatalog;
end;

function TArchiveAwareSearchText.TryMaterialize(const AFile: TFileLocation;
  out ALocalPath: string): Boolean;
var
  Location: TArchiveLocation;
begin
  ALocalPath := AFile.Path;
  if ParseArchiveLocation(AFile.Path, Location) and Location.IsArchive and
    (Location.InternalPath <> '') then
  begin
    Result := FCatalog.Materialize(Location.ArchivePath, Location.InternalPath,
      False, ALocalPath).Status = osSucceeded;
    Exit;
  end;
  Result := True;
end;

function TArchiveAwareSearchText.Contains(const AFile: TFileLocation;
  const AText: string; AMatchCase: Boolean;
  const AContext: TOperationContext): Boolean;
var
  LocalPath: string;
begin
  Result := TryMaterialize(AFile, LocalPath) and
    FInner.Contains(LocalLocation(LocalPath), AText, AMatchCase, AContext);
end;

function TArchiveAwareSearchText.Matches(const AFile: TFileLocation;
  const AText: string; const AOptions: TContentSearchOptions;
  AMatchCase: Boolean; const AContext: TOperationContext): Boolean;
var
  LocalPath: string;
  Content: ISearchFileContent;
begin
  if not TryMaterialize(AFile, LocalPath) then
    Exit(False);
  if Supports(FInner, ISearchFileContent, Content) then
    Result := Content.Matches(LocalLocation(LocalPath), AText, AOptions,
      AMatchCase, AContext)
  else
    Result := FInner.Contains(LocalLocation(LocalPath), AText, AMatchCase, AContext);
end;

function TArchiveAwareSearchText.Hash(const AFile: TFileLocation;
  const AContext: TOperationContext): string;
var
  LocalPath: string;
  Hasher: ISearchFileHash;
begin
  Result := '';
  if not TryMaterialize(AFile, LocalPath) then
    Exit;
  if Supports(FInner, ISearchFileHash, Hasher) then
    Result := Hasher.Hash(LocalLocation(LocalPath), AContext);
end;

end.
