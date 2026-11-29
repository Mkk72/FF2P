unit FF2P.Storage.SearchTemplates;

interface

uses
  System.IniFiles,
  FF2P.Presentation.Search;

type
  TSearchTemplateIni = class(TInterfacedObject, ISearchTemplateStore)
  private
    FFileName: string;
    function Open: TMemIniFile;
    procedure Commit(AIni: TMemIniFile);
  public
    constructor Create(const AFileName: string);
    function Names: TArray<string>;
    function TryLoad(const AName: string; out ATemplate: TSearchTemplate): Boolean;
    procedure Save(const ATemplate: TSearchTemplate);
    procedure Remove(const AName: string);
  end;

implementation

uses
  System.Classes,
  System.SysUtils,
  System.IOUtils,
  FF2P.Core.FilePorts
  {$IFDEF MSWINDOWS}
  , Winapi.Windows
  {$ENDIF}
  ;

const
  TemplatePrefix = 'Template.';

function Section(const AName: string): string;
var
  Name: string;
begin
  Name := AName.Trim;
  if (Name = '') or (Length(Name) > 80) or Name.Contains('[') or Name.Contains(']') or
    Name.Contains(#13) or Name.Contains(#10) or Name.Contains(#0) then
    raise EArgumentException.Create('Invalid search template name');
  Result := TemplatePrefix + Name;
end;

constructor TSearchTemplateIni.Create(const AFileName: string);
begin
  inherited Create;
  FFileName := AFileName;
end;

function TSearchTemplateIni.Open: TMemIniFile;
begin
  Result := TMemIniFile.Create(FFileName, TEncoding.UTF8);
  Result.AutoSave := False;
end;

procedure TSearchTemplateIni.Commit(AIni: TMemIniFile);
var
  Directory, Temp: string;
begin
  Directory := ExtractFileDir(FFileName);
  TDirectory.CreateDirectory(Directory);
  Temp := TPath.Combine(Directory, TPath.GetRandomFileName);
  try
    AIni.Rename(Temp, False);
    AIni.UpdateFile;
    {$IFDEF MSWINDOWS}
    if not MoveFileExW(PWideChar(Temp), PWideChar(FFileName), MOVEFILE_REPLACE_EXISTING or
      MOVEFILE_WRITE_THROUGH) then
      RaiseLastOSError;
    {$ELSE}
    if not RenameFile(Temp, FFileName) then
      RaiseLastOSError;
    {$ENDIF}
  finally
    if TFile.Exists(Temp) then
      TFile.Delete(Temp);
  end;
end;

function TSearchTemplateIni.Names: TArray<string>;
var
  Ini: TMemIniFile;
  Sections, Found: TStringList;
  Key: string;
begin
  Ini := Open;
  Sections := TStringList.Create;
  Found := TStringList.Create;
  try
    Ini.ReadSections(Sections);
    for Key in Sections do
      if Key.StartsWith(TemplatePrefix) then
        Found.Add(Key.Substring(Length(TemplatePrefix)));
    Found.Sort;
    Result := Found.ToStringArray;
  finally
    Found.Free;
    Sections.Free;
    Ini.Free;
  end;
end;

function TSearchTemplateIni.TryLoad(const AName: string; out ATemplate: TSearchTemplate): Boolean;
var
  Ini: TMemIniFile;
  Key: string;
  Attributes: Integer;
  Attribute: TFileAttribute;
begin
  ATemplate := Default(TSearchTemplate);
  Key := Section(AName);
  Ini := Open;
  try
    Result := Ini.SectionExists(Key);
    if not Result then
      Exit;
    ATemplate.Name := AName.Trim;
    ATemplate.Path := Ini.ReadString(Key, 'Path', '');
    ATemplate.Mask := Ini.ReadString(Key, 'Mask', '');
    ATemplate.Content := Ini.ReadString(Key, 'Content', '');
    ATemplate.Recursive := Ini.ReadBool(Key, 'Recursive', True);
    ATemplate.MatchCase := Ini.ReadBool(Key, 'MatchCase', False);
    ATemplate.Criteria.Depth := Ini.ReadString(Key, 'Depth', '');
    ATemplate.Criteria.MinBytes := Ini.ReadString(Key, 'MinBytes', '');
    ATemplate.Criteria.MaxBytes := Ini.ReadString(Key, 'MaxBytes', '');
    ATemplate.Criteria.FirstDay := Ini.ReadString(Key, 'FirstDay', '');
    ATemplate.Criteria.LastDay := Ini.ReadString(Key, 'LastDay', '');
    Attributes := Ini.ReadInteger(Key, 'Attributes', 0);
    for Attribute := Low(TFileAttribute) to High(TFileAttribute) do
      if Attributes and (1 shl Ord(Attribute)) <> 0 then
        Include(ATemplate.Criteria.RequiredAttributes, Attribute);
  finally
    Ini.Free;
  end;
end;

procedure TSearchTemplateIni.Save(const ATemplate: TSearchTemplate);
var
  Ini: TMemIniFile;
  Key: string;
  Attributes: Integer;
  Attribute: TFileAttribute;
begin
  Key := Section(ATemplate.Name);
  Ini := Open;
  try
    Ini.WriteString(Key, 'Path', ATemplate.Path);
    Ini.WriteString(Key, 'Mask', ATemplate.Mask);
    Ini.WriteString(Key, 'Content', ATemplate.Content);
    Ini.WriteBool(Key, 'Recursive', ATemplate.Recursive);
    Ini.WriteBool(Key, 'MatchCase', ATemplate.MatchCase);
    Ini.WriteString(Key, 'Depth', ATemplate.Criteria.Depth);
    Ini.WriteString(Key, 'MinBytes', ATemplate.Criteria.MinBytes);
    Ini.WriteString(Key, 'MaxBytes', ATemplate.Criteria.MaxBytes);
    Ini.WriteString(Key, 'FirstDay', ATemplate.Criteria.FirstDay);
    Ini.WriteString(Key, 'LastDay', ATemplate.Criteria.LastDay);
    Attributes := 0;
    for Attribute in ATemplate.Criteria.RequiredAttributes do
      Attributes := Attributes or (1 shl Ord(Attribute));
    Ini.WriteInteger(Key, 'Attributes', Attributes);
    Commit(Ini);
  finally
    Ini.Free;
  end;
end;

procedure TSearchTemplateIni.Remove(const AName: string);
var
  Ini: TMemIniFile;
  Key: string;
begin
  Key := Section(AName);
  Ini := Open;
  try
    if Ini.SectionExists(Key) then
    begin
      Ini.EraseSection(Key);
      Commit(Ini);
    end;
  finally
    Ini.Free;
  end;
end;

end.
