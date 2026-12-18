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

  TBundledSearchTemplateStore = class(TInterfacedObject, ISearchTemplateStore)
  private
    FUser: ISearchTemplateStore;
  public
    constructor Create(const AUser: ISearchTemplateStore);
    function Names: TArray<string>;
    function TryLoad(const AName: string; out ATemplate: TSearchTemplate): Boolean;
    procedure Save(const ATemplate: TSearchTemplate);
    procedure Remove(const AName: string);
  end;

implementation

uses
  System.Classes,
  System.SysUtils,
  FF2P.Core.FileSearch,
  FF2P.Core.FilePorts,
  FF2P.Storage.SettingsIni;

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
begin
  SaveIniAtomically(AIni, FFileName);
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
  Encodings: Integer;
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
    ATemplate.NameRegex := Ini.ReadBool(Key, 'NameRegex', False);
    ATemplate.ContentOptions.WholeWords := Ini.ReadBool(Key, 'ContentWholeWords', False);
    ATemplate.ContentOptions.UseRegex := Ini.ReadBool(Key, 'ContentRegex', False);
    ATemplate.ContentOptions.Hex := Ini.ReadBool(Key, 'ContentHex', False);
    ATemplate.ContentOptions.Exclude := Ini.ReadBool(Key, 'ContentExclude', False);
    ATemplate.ContentOptions.OfficeXml := Ini.ReadBool(Key, 'ContentOfficeXml', False);
    Encodings := Ini.ReadInteger(Key, 'ContentEncodings', 3);
    ATemplate.ContentOptions.Encodings := [];
    if Encodings and 1 <> 0 then Include(ATemplate.ContentOptions.Encodings, steAnsi);
    if Encodings and 2 <> 0 then Include(ATemplate.ContentOptions.Encodings, steAscii);
    if Encodings and 4 <> 0 then Include(ATemplate.ContentOptions.Encodings, steUtf16);
    if Encodings and 8 <> 0 then Include(ATemplate.ContentOptions.Encodings, steUtf8);
    ATemplate.Criteria.Depth := Ini.ReadString(Key, 'Depth', '');
    ATemplate.Criteria.MinBytes := Ini.ReadString(Key, 'MinBytes', '');
    ATemplate.Criteria.MaxBytes := Ini.ReadString(Key, 'MaxBytes', '');
    ATemplate.Criteria.FirstDay := Ini.ReadString(Key, 'FirstDay', '');
    ATemplate.Criteria.LastDay := Ini.ReadString(Key, 'LastDay', '');
    ATemplate.Criteria.DateMode := TSearchDateMode(Ini.ReadInteger(Key, 'DateMode', 0));
    ATemplate.Criteria.DateValue := Ini.ReadString(Key, 'DateValue', '');
    ATemplate.Criteria.DateUnit := TSearchDateUnit(Ini.ReadInteger(Key, 'DateUnit', 0));
    ATemplate.Criteria.SizeOperator := TSearchSizeOperator(Ini.ReadInteger(Key, 'SizeOperator', 0));
    ATemplate.Criteria.SizeValue := Ini.ReadString(Key, 'SizeValue', '');
    ATemplate.Criteria.SizeUnit := TSearchSizeUnit(Ini.ReadInteger(Key, 'SizeUnit', 0));
    ATemplate.Criteria.IncludeDirectories := Ini.ReadBool(Key, 'IncludeDirectories', False);
    ATemplate.Criteria.DuplicateByName := Ini.ReadBool(Key, 'DuplicateByName', False);
    ATemplate.Criteria.DuplicateBySize := Ini.ReadBool(Key, 'DuplicateBySize', False);
    ATemplate.Criteria.DuplicateByContent := Ini.ReadBool(Key, 'DuplicateByContent', False);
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
  Encodings: Integer;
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
    Ini.WriteBool(Key, 'NameRegex', ATemplate.NameRegex);
    Ini.WriteBool(Key, 'ContentWholeWords', ATemplate.ContentOptions.WholeWords);
    Ini.WriteBool(Key, 'ContentRegex', ATemplate.ContentOptions.UseRegex);
    Ini.WriteBool(Key, 'ContentHex', ATemplate.ContentOptions.Hex);
    Ini.WriteBool(Key, 'ContentExclude', ATemplate.ContentOptions.Exclude);
    Ini.WriteBool(Key, 'ContentOfficeXml', ATemplate.ContentOptions.OfficeXml);
    Encodings := 0;
    if steAnsi in ATemplate.ContentOptions.Encodings then Inc(Encodings, 1);
    if steAscii in ATemplate.ContentOptions.Encodings then Inc(Encodings, 2);
    if steUtf16 in ATemplate.ContentOptions.Encodings then Inc(Encodings, 4);
    if steUtf8 in ATemplate.ContentOptions.Encodings then Inc(Encodings, 8);
    Ini.WriteInteger(Key, 'ContentEncodings', Encodings);
    Ini.WriteString(Key, 'Depth', ATemplate.Criteria.Depth);
    Ini.WriteString(Key, 'MinBytes', ATemplate.Criteria.MinBytes);
    Ini.WriteString(Key, 'MaxBytes', ATemplate.Criteria.MaxBytes);
    Ini.WriteString(Key, 'FirstDay', ATemplate.Criteria.FirstDay);
    Ini.WriteString(Key, 'LastDay', ATemplate.Criteria.LastDay);
    Ini.WriteInteger(Key, 'DateMode', Ord(ATemplate.Criteria.DateMode));
    Ini.WriteString(Key, 'DateValue', ATemplate.Criteria.DateValue);
    Ini.WriteInteger(Key, 'DateUnit', Ord(ATemplate.Criteria.DateUnit));
    Ini.WriteInteger(Key, 'SizeOperator', Ord(ATemplate.Criteria.SizeOperator));
    Ini.WriteString(Key, 'SizeValue', ATemplate.Criteria.SizeValue);
    Ini.WriteInteger(Key, 'SizeUnit', Ord(ATemplate.Criteria.SizeUnit));
    Ini.WriteBool(Key, 'IncludeDirectories', ATemplate.Criteria.IncludeDirectories);
    Ini.WriteBool(Key, 'DuplicateByName', ATemplate.Criteria.DuplicateByName);
    Ini.WriteBool(Key, 'DuplicateBySize', ATemplate.Criteria.DuplicateBySize);
    Ini.WriteBool(Key, 'DuplicateByContent', ATemplate.Criteria.DuplicateByContent);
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

function BuiltInTemplate(const AName: string; out ATemplate: TSearchTemplate): Boolean;
begin
  ATemplate := Default(TSearchTemplate);
  ATemplate.Name := AName;
  ATemplate.Recursive := True;
  if AName = 'NSIS' then
  begin
    ATemplate.Mask := '*.exe;*.dll';
    ATemplate.Content := 'Nullsoft';
  end
  else if AName = 'VirtualBox' then
    ATemplate.Mask := '*.vdi;*.vbox;*.vmdk;*.vhd;*.vhdx'
  else if AName = 'Архивы' then
    ATemplate.Mask := '*.zip;*.7z;*.rar;*.tar;*.gz;*.bz2;*.xz;*.zst;*.cab;*.iso'
  else if AName = 'Аудио' then
    ATemplate.Mask := '*.mp3;*.wav;*.flac;*.ogg;*.wma;*.aac;*.m4a'
  else if AName = 'Базы данных' then
    ATemplate.Mask := '*.db;*.sqlite;*.sqlite3;*.mdb;*.accdb;*.dbf;*.fdb'
  else if AName = 'Видео' then
    ATemplate.Mask := '*.mp4;*.mkv;*.avi;*.mov;*.wmv;*.webm;*.flv;*.mpg;*.mpeg;*.ts'
  else if AName = 'Временные файлы' then
    ATemplate.Mask := '*.tmp;*.temp;*~;*.bak;*.dmp'
  else if AName = 'Графика' then
    ATemplate.Mask := '*.bmp;*.gif;*.jpg;*.jpeg;*.png;*.tif;*.tiff;*.webp;*.ico;*.svg;*.psd'
  else if AName = 'Загрузочные файлы' then
    ATemplate.Mask := '*.iso;*.img;*.vhd;*.vhdx;*.vmdk;*.wim;*.esd;*.vdi'
  else if AName = 'Изображения' then
    ATemplate.Mask := '*.jpg;*.jpeg;*.png;*.gif;*.bmp;*.tif;*.tiff;*.raw;*.heic;*.webp'
  else if AName = 'Интернет' then
    ATemplate.Mask := '*.html;*.htm;*.mht;*.mhtml;*.url;*.webloc;*.css;*.js'
  else if AName = 'Исполняемые файлы' then
    ATemplate.Mask := '*.exe;*.com;*.bat;*.cmd;*.msi;*.scr;*.dll;*.sys'
  else if AName = 'Каталоги' then
  begin
    ATemplate.Mask := '*';
    ATemplate.Criteria.IncludeDirectories := True;
  end
  else
    Exit(False);
  Result := True;
end;

constructor TBundledSearchTemplateStore.Create(const AUser: ISearchTemplateStore);
begin
  inherited Create;
  FUser := AUser;
end;

function HasTemplateName(const AValues: TArray<string>; const AName: string): Boolean;
var
  Value: string;
begin
  for Value in AValues do
    if Value = AName then
      Exit(True);
  Result := False;
end;

function TBundledSearchTemplateStore.Names: TArray<string>;
const
  BuiltIns: array[0..12] of string = (
    'NSIS', 'VirtualBox', 'Архивы', 'Аудио', 'Базы данных', 'Видео',
    'Временные файлы', 'Графика', 'Загрузочные файлы', 'Изображения',
    'Интернет', 'Исполняемые файлы', 'Каталоги');
var
  Name: string;
  UserNames: TArray<string>;
begin
  Result := nil;
  for Name in BuiltIns do
    Result := Result + [Name];
  if Assigned(FUser) then
    for Name in FUser.Names do
      if not (Name = '') then
      begin
        if not HasTemplateName(Result, Name) then
          Result := Result + [Name];
      end;
end;

function TBundledSearchTemplateStore.TryLoad(const AName: string;
  out ATemplate: TSearchTemplate): Boolean;
begin
  if Assigned(FUser) and FUser.TryLoad(AName, ATemplate) then
    Exit(True);
  Result := BuiltInTemplate(AName, ATemplate);
end;

procedure TBundledSearchTemplateStore.Save(const ATemplate: TSearchTemplate);
begin
  if Assigned(FUser) then
    FUser.Save(ATemplate);
end;

procedure TBundledSearchTemplateStore.Remove(const AName: string);
begin
  if Assigned(FUser) then
    FUser.Remove(AName);
end;

end.
