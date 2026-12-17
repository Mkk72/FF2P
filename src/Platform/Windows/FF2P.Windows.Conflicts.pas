unit FF2P.Windows.Conflicts;

interface

uses
  System.SysUtils,
  System.IOUtils,
  Winapi.Windows,
  FF2P.Core.FilePorts,
  FF2P.Presentation.TransferConflicts;

type
  TWindowsConflictMetadata = class(TInterfacedObject, IConflictMetadata)
  public
    function TryDescribe(const ASource, ADestination: TFileLocation;
      out AConflict: TTransferConflict): Boolean;
  end;

implementation

const
  WindowsAttributes: array[TFileAttribute] of DWORD = (
    FILE_ATTRIBUTE_READONLY, FILE_ATTRIBUTE_HIDDEN, FILE_ATTRIBUTE_SYSTEM,
    FILE_ATTRIBUTE_ARCHIVE, FILE_ATTRIBUTE_COMPRESSED, FILE_ATTRIBUTE_ENCRYPTED);

function TWindowsConflictMetadata.TryDescribe(const ASource, ADestination: TFileLocation;
  out AConflict: TTransferConflict): Boolean;
var
  SourcePath, DestinationPath: string;
  SourceAttributes, DestinationAttributes: DWORD;
  Attribute: TFileAttribute;
begin
  Result := False;
  AConflict := Default(TTransferConflict);
  SourcePath := ExcludeTrailingPathDelimiter(ASource.Path);
  DestinationPath := ExcludeTrailingPathDelimiter(ADestination.Path);
  if (SourcePath = '') or (DestinationPath = '') then
    Exit;
  DestinationAttributes := GetFileAttributesW(PWideChar(DestinationPath));
  if DestinationAttributes = INVALID_FILE_ATTRIBUTES then
    Exit;
  AConflict.Source := ASource;
  AConflict.Destination := ADestination;
  AConflict.DestinationIsDirectory := (DestinationAttributes and FILE_ATTRIBUTE_DIRECTORY) <> 0;
  SourceAttributes := GetFileAttributesW(PWideChar(SourcePath));
  if SourceAttributes <> INVALID_FILE_ATTRIBUTES then
    AConflict.SourceIsDirectory := (SourceAttributes and FILE_ATTRIBUTE_DIRECTORY) <> 0;
  for Attribute := Low(TFileAttribute) to High(TFileAttribute) do
  begin
    if (SourceAttributes <> INVALID_FILE_ATTRIBUTES) and
      (SourceAttributes and WindowsAttributes[Attribute] <> 0) then
      Include(AConflict.SourceAttributes, Attribute);
    if DestinationAttributes and WindowsAttributes[Attribute] <> 0 then
      Include(AConflict.DestinationAttributes, Attribute);
  end;
  if SameText(SourcePath, DestinationPath) then
  begin
    AConflict.Kind := ckSameFile;
    AConflict.SameLocation := True;
  end
  else if AConflict.SourceIsDirectory and not AConflict.DestinationIsDirectory then
    AConflict.Kind := ckDirectoryVsFile
  else if not AConflict.SourceIsDirectory and AConflict.DestinationIsDirectory then
    AConflict.Kind := ckFileVsDirectory
  else if SameText(ExtractFileName(SourcePath), ExtractFileName(DestinationPath)) and
    not SameStr(ExtractFileName(SourcePath), ExtractFileName(DestinationPath)) then
    AConflict.Kind := ckCaseOnly
  else
    AConflict.Kind := ckSameFile;
  if not AConflict.DestinationIsDirectory then
  begin
    AConflict.DestinationSize := TFile.GetSize(DestinationPath);
    AConflict.DestinationModified := TFile.GetLastWriteTime(DestinationPath);
  end;
  if (SourceAttributes <> INVALID_FILE_ATTRIBUTES) and not AConflict.SourceIsDirectory then
  begin
    AConflict.SourceSize := TFile.GetSize(SourcePath);
    AConflict.SourceModified := TFile.GetLastWriteTime(SourcePath);
  end;
  Result := True;
end;

end.
