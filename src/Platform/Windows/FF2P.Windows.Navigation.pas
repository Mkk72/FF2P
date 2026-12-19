unit FF2P.Windows.Navigation;

interface

uses
  System.SysUtils,
  FF2P.Core.FilePorts,
  FF2P.Presentation.FilePanel,
  FF2P.Windows.Paths,
  FF2P.Windows.Aliases;

type
  TWindowsLocationNavigator = class(TInterfacedObject, ILocationNavigator)
  private
    FAliases: IAliasTargets;
  public
    constructor Create(const AAliases: IAliasTargets = nil);
    function FromText(const AText: string): TFileLocation;
    function TryParent(const ALocation: TFileLocation; out AParent: TFileLocation): Boolean;
  end;

procedure WindowsDocumentPaths(out ADocuments, APublicDocuments: string);

implementation

uses
  Winapi.ShlObj,
  Winapi.ActiveX;

function KnownFolderPath(const AId: TGUID): string;
var
  Path: PWideChar;
  Status: HRESULT;
begin
  Path := nil;
  Status := SHGetKnownFolderPath(AId, KF_FLAG_DONT_VERIFY, 0, Path);
  try
    if Status < 0 then
      raise EOSError.CreateFmt('Cannot read Windows Documents folder (0x%.8x)', [Cardinal(Status)]);
    Result := Path;
  finally
    CoTaskMemFree(Path);
  end;
end;

procedure WindowsDocumentPaths(out ADocuments, APublicDocuments: string);
const
  DocumentsId: TGUID = '{FDD39AD0-238F-46AF-ADB4-6C85480369C7}';
  PublicDocumentsId: TGUID = '{ED4824AF-DCE4-45A8-81E2-FC7965083634}';
begin
  ADocuments := KnownFolderPath(DocumentsId);
  APublicDocuments := KnownFolderPath(PublicDocumentsId);
end;

constructor TWindowsLocationNavigator.Create(const AAliases: IAliasTargets);
begin
  inherited Create;
  FAliases := AAliases;
end;

function TWindowsLocationNavigator.FromText(const AText: string): TFileLocation;
begin
  if LowerCase(AText.Trim).StartsWith('wfx:') then
  begin
    Result.ProviderId := 'wfx';
    Result.Path := AText.Trim;
    Exit;
  end;
  Result := LocalLocation(ResolveWindowsAlias(AText.Trim, FAliases));
end;

function TWindowsLocationNavigator.TryParent(const ALocation: TFileLocation;
  out AParent: TFileLocation): Boolean;
var
  Path, Root, Parent: string;
  Position: Integer;
begin
  AParent := Default(TFileLocation);
  if ALocation.Path = '' then
    Exit(False);
  if LowerCase(ALocation.Path).StartsWith('wfx:') then
  begin
    Path := ExcludeTrailingPathDelimiter(ALocation.Path);
    Position := LastDelimiter('\', Path);
    if Position <= Length('wfx:') then
      Exit(False);
    AParent.ProviderId := 'wfx';
    AParent.Path := Copy(Path, 1, Position - 1);
    Exit(True);
  end;
  Path := ExcludeTrailingPathDelimiter(ALocation.Path);
  Root := ExtractFileDrive(ALocation.Path);
  if SameText(Path, Root) then
    Exit(False);
  Parent := ExtractFileDir(Path);
  Result := (Parent <> '') and (Length(Parent) >= Length(Root));
  if Result then
  begin
    if SameText(Parent, Root) then
      Parent := IncludeTrailingPathDelimiter(Root);
    AParent := LocalLocation(Parent);
  end;
end;

end.
