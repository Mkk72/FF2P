unit FF2P.Smoke.Temp;

interface

function CreateSmokeRoot(const ASuite: string): string;
procedure RemoveSmokeRoot(const ARoot: string);

implementation

uses
  System.SysUtils,
  System.IOUtils,
  Winapi.Windows,
  FF2P.Windows.Paths;

function TempBase: string;
begin
  Result := ExcludeTrailingPathDelimiter(TPath.GetFullPath(TPath.GetTempPath));
end;

procedure CheckRoot(const ARoot: string);
begin
  if not SameText(ExtractFileDir(ARoot), TempBase) or
    not ExtractFileName(ARoot).StartsWith('FF2P-') then
    raise EArgumentException.Create('A smoke root must be a new FF2P child of Windows TEMP');
  RequireContainedPath(ARoot, ARoot, True);
end;

function CreateSmokeRoot(const ASuite: string): string;
begin
  Result := TPath.GetFullPath(TPath.Combine(TempBase, 'FF2P-' + ASuite + '-' + TPath.GetRandomFileName));
  CheckRoot(Result);
  if not CreateDirectoryW(PWideChar(Result), nil) then
    RaiseLastOSError;
end;

procedure RemoveSmokeRoot(const ARoot: string);

  procedure RemoveDirectory(const ADirectory: string);
  var
    Entry: string;
    Attributes: DWORD;
  begin
    RequireContainedPath(ARoot, ADirectory, True);
    for Entry in TDirectory.GetFileSystemEntries(ADirectory) do
    begin
      RequireContainedPath(ARoot, Entry);
      Attributes := GetFileAttributesW(PWideChar(Entry));
      if Attributes = INVALID_FILE_ATTRIBUTES then
        RaiseLastOSError;
      if Attributes and FILE_ATTRIBUTE_DIRECTORY <> 0 then
        RemoveDirectory(Entry)
      else
        TFile.Delete(Entry);
    end;
    TDirectory.Delete(ADirectory);
  end;

begin
  CheckRoot(ARoot);
  RemoveDirectory(ARoot);
end;

end.
