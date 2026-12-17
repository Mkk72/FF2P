unit FF2P.Storage.SettingsSchema;

interface

uses
  System.SysUtils;

const
  CurrentSettingsSchemaVersion = 1;

type
  TSettingsMigrationResult = record
    OldVersion: Integer;
    NewVersion: Integer;
    BackupPath: string;
    Error: string;
  end;

function ReadSettingsSchemaVersion(const AProfileDirectory: string): Integer;
function EnsureSettingsSchema(const AProfileDirectory: string): TSettingsMigrationResult;

implementation

uses
  System.IniFiles,
  System.IOUtils,
  FF2P.Storage.SettingsIni;

const
  SettingsFiles: array[0..7] of string = (
    'ff2p.ini', 'workspace-session.ini', 'panel-navigation.ini',
    'keybindings.json', 'bookmarks.json', 'aliases.json', 'filter-presets.json',
    'search-templates.ini'
  );
  SettingsDirectories: array[0..2] of string = ('views', 'toolbars', 'quickfolders');

function SettingsIniName(const AProfileDirectory: string): string;
begin
  Result := TPath.Combine(AProfileDirectory, 'ff2p.ini');
end;

function ReadSettingsSchemaVersion(const AProfileDirectory: string): Integer;
var
  Ini: TMemIniFile;
  FileName: string;
begin
  Result := 0;
  if AProfileDirectory = '' then
    Exit;
  FileName := SettingsIniName(AProfileDirectory);
  if not TFile.Exists(FileName) then
    Exit;
  Ini := TMemIniFile.Create(FileName, TEncoding.UTF8);
  try
    Result := Ini.ReadInteger('Schema', 'Version', 0);
  finally
    Ini.Free;
  end;
end;

procedure CopyDirectory(const ASource, ATarget: string);
var
  FileName, SubDirectory: string;
begin
  TDirectory.CreateDirectory(ATarget);
  for FileName in TDirectory.GetFiles(ASource) do
    TFile.Copy(FileName, TPath.Combine(ATarget, TPath.GetFileName(FileName)), False);
  for SubDirectory in TDirectory.GetDirectories(ASource) do
    CopyDirectory(SubDirectory, TPath.Combine(ATarget, TPath.GetFileName(SubDirectory)));
end;

function HasSettingsData(const AProfileDirectory: string): Boolean;
var
  FileName: string;
begin
  Result := False;
  for FileName in SettingsFiles do
    if TFile.Exists(TPath.Combine(AProfileDirectory, FileName)) then
      Exit(True);
  for FileName in SettingsDirectories do
    if TDirectory.Exists(TPath.Combine(AProfileDirectory, FileName)) then
      Exit(True);
end;

function MakeBackup(const AProfileDirectory: string; AOldVersion, ANewVersion: Integer): string;
var
  Base, Candidate: string;
  FileName, DirectoryName: string;
  Suffix: Integer;
begin
  Base := TPath.Combine(AProfileDirectory, 'backups');
  Candidate := TPath.Combine(Base, Format('schema-%d-to-%d-%s',
    [AOldVersion, ANewVersion, FormatDateTime('yyyymmdd-hhmmss', Now)]));
  Suffix := 1;
  while TDirectory.Exists(Candidate) do
  begin
    Inc(Suffix);
    Candidate := TPath.Combine(Base, Format('schema-%d-to-%d-%s-%d',
      [AOldVersion, ANewVersion, FormatDateTime('yyyymmdd-hhmmss', Now), Suffix]));
  end;
  TDirectory.CreateDirectory(Candidate);
  for FileName in SettingsFiles do
  begin
    DirectoryName := TPath.Combine(AProfileDirectory, FileName);
    if TFile.Exists(DirectoryName) then
      TFile.Copy(DirectoryName, TPath.Combine(Candidate, FileName), False);
  end;
  for DirectoryName in SettingsDirectories do
  begin
    FileName := TPath.Combine(AProfileDirectory, DirectoryName);
    if TDirectory.Exists(FileName) then
      CopyDirectory(FileName, TPath.Combine(Candidate, DirectoryName));
  end;
  Result := Candidate;
end;

procedure MigrateSettingsSchema(const AProfileDirectory: string;
  AOldVersion, ANewVersion: Integer);
begin
  // Version 1 only marks the profile with an explicit schema version.
  // Existing INI and JSON keys stay compatible with older builds.
  // Future migrations are added as explicit steps here when a format changes.
end;

function EnsureSettingsSchema(const AProfileDirectory: string): TSettingsMigrationResult;
var
  Ini: TMemIniFile;
  FileName: string;
begin
  Result := Default(TSettingsMigrationResult);
  Result.OldVersion := ReadSettingsSchemaVersion(AProfileDirectory);
  Result.NewVersion := Result.OldVersion;
  if Result.OldVersion > CurrentSettingsSchemaVersion then
  begin
    Result.Error := Format('Settings schema %d is newer than supported %d',
      [Result.OldVersion, CurrentSettingsSchemaVersion]);
    Exit;
  end;
  if (Result.OldVersion = CurrentSettingsSchemaVersion) or (AProfileDirectory = '') then
    Exit;
  try
    if HasSettingsData(AProfileDirectory) then
      Result.BackupPath := MakeBackup(AProfileDirectory, Result.OldVersion,
        CurrentSettingsSchemaVersion);
    MigrateSettingsSchema(AProfileDirectory, Result.OldVersion,
      CurrentSettingsSchemaVersion);
    FileName := SettingsIniName(AProfileDirectory);
    TDirectory.CreateDirectory(AProfileDirectory);
    Ini := TMemIniFile.Create(FileName, TEncoding.UTF8);
    try
      Ini.WriteInteger('Schema', 'Version', CurrentSettingsSchemaVersion);
      SaveIniAtomically(Ini, FileName);
    finally
      Ini.Free;
    end;
    Result.NewVersion := CurrentSettingsSchemaVersion;
  except
    on Error: Exception do
      Result.Error := Error.Message;
  end;
end;

end.
