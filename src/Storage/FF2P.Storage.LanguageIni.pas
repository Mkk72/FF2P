unit FF2P.Storage.LanguageIni;

interface

uses
  FF2P.Presentation.Language;

function LoadUiLanguage(const ADirectory, ACode: string): IUiLanguage;
function UiLanguageOptions(const ADirectory: string): TLanguageOptions;

implementation

uses
  System.Classes,
  System.Generics.Collections,
  System.IniFiles,
  System.IOUtils,
  System.RegularExpressions,
  System.SysUtils;

type
  TIniUiLanguage = class(TInterfacedObject, IUiLanguage)
  private
    FStrings: TDictionary<string, string>;
    procedure Load(const AFileName: string);
  public
    constructor Create(const ADirectory, ACode: string);
    destructor Destroy; override;
    function Text(const AKey, AFallback: string): string;
  end;

constructor TIniUiLanguage.Create(const ADirectory, ACode: string);
begin
  inherited Create;
  FStrings := TDictionary<string, string>.Create;
  Load(TPath.Combine(ADirectory, 'en.ini'));
  if not SameText(ACode, 'en') and TRegEx.IsMatch(ACode, '\A[A-Za-z0-9][A-Za-z0-9-]{0,31}\z') then
    Load(TPath.Combine(ADirectory, ACode + '.ini'));
end;

destructor TIniUiLanguage.Destroy;
begin
  FStrings.Free;
  inherited;
end;

procedure TIniUiLanguage.Load(const AFileName: string);
var
  Ini: TMemIniFile;
  Keys: TStringList;
  Key, Value: string;
begin
  if not TFile.Exists(AFileName) then
    Exit;
  Ini := TMemIniFile.Create(AFileName, TEncoding.UTF8);
  try
    Keys := TStringList.Create;
    try
      Ini.ReadSection('Strings', Keys);
      for Key in Keys do
      begin
        Value := Ini.ReadString('Strings', Key, '');
        if Value <> '' then
          FStrings.AddOrSetValue(Key, Value);
      end;
    finally
      Keys.Free;
    end;
  finally
    Ini.Free;
  end;
end;

function TIniUiLanguage.Text(const AKey, AFallback: string): string;
begin
  if not FStrings.TryGetValue(AKey, Result) then
    Result := AFallback;
end;

function LoadUiLanguage(const ADirectory, ACode: string): IUiLanguage;
begin
  Result := TIniUiLanguage.Create(ADirectory, ACode);
end;

function UiLanguageOptions(const ADirectory: string): TLanguageOptions;
var
  FileName, Code: string;
  Option: TLanguageOption;
begin
  Result := nil;
  if not TDirectory.Exists(ADirectory) then
    Exit;
  for FileName in TDirectory.GetFiles(ADirectory, '*.ini') do
  begin
    Code := TPath.GetFileNameWithoutExtension(FileName);
    if not TRegEx.IsMatch(Code, '\A[A-Za-z0-9][A-Za-z0-9-]{0,31}\z') then
      Continue;
    Option.Code := Code;
    Option.Name := LoadUiLanguage(ADirectory, Code).Text('language.name', Code);
    Result := Result + [Option];
  end;
end;

end.
