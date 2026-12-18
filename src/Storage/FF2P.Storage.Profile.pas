unit FF2P.Storage.Profile;

interface

function ApplicationProfileDirectory: string;
function LegacyProfileDirectory: string;
procedure MigrateLegacyProfile(const ALegacyDirectory,
  AApplicationDirectory: string);

implementation

uses
  System.SysUtils,
  System.IOUtils;

function ApplicationProfileDirectory: string;
begin
  Result := TPath.Combine(ExtractFileDir(ParamStr(0)), 'Res');
end;

function LegacyProfileDirectory: string;
var
  Base: string;
begin
  Base := GetEnvironmentVariable('APPDATA');
  if Base = '' then
    Base := TPath.GetHomePath;
  Result := TPath.Combine(Base, 'FF2P');
end;

procedure CopyProfileDirectory(const ASource, ADestination: string);
var
  FileName, DirectoryName, Target: string;
begin
  TDirectory.CreateDirectory(ADestination);
  for FileName in TDirectory.GetFiles(ASource) do
  begin
    Target := TPath.Combine(ADestination, TPath.GetFileName(FileName));
    if not TFile.Exists(Target) then
      TFile.Copy(FileName, Target);
  end;
  for DirectoryName in TDirectory.GetDirectories(ASource) do
    CopyProfileDirectory(DirectoryName,
      TPath.Combine(ADestination, TPath.GetFileName(
        ExcludeTrailingPathDelimiter(DirectoryName))));
end;

procedure MigrateLegacyProfile(const ALegacyDirectory,
  AApplicationDirectory: string);
begin
  try
    if (ALegacyDirectory = '') or (AApplicationDirectory = '') then
      Exit;
    if SameText(ExcludeTrailingPathDelimiter(ALegacyDirectory),
      ExcludeTrailingPathDelimiter(AApplicationDirectory)) then
      Exit;
    if not TDirectory.Exists(ALegacyDirectory) then
      Exit;
    if TFile.Exists(TPath.Combine(AApplicationDirectory, 'ff2p.ini')) then
      Exit;
    CopyProfileDirectory(ALegacyDirectory, AApplicationDirectory);
  except
    // Keep the application startable if the profile cannot be copied.
  end;
end;

end.
