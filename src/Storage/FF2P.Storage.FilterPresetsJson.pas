unit FF2P.Storage.FilterPresetsJson;

interface

uses
  FF2P.Presentation.Search;

type
  TFileFilterPreset = record
    Name, Mask: string;
    Hidden: Boolean;
  end;

  TFilterPresetsJson = class(TInterfacedObject, IFileFilterPresetStore)
  private
    FLegacyFile, FStarterFile, FImportedDirectory, FProfileDirectory: string;
    function ReadItems: TArray<TFileFilterPreset>;
    procedure WritePreset(const APreset: TFileFilterPreset);
  public
    constructor Create(const AProfileFile, ADefaultFile: string; const AImportedDirectory: string = '');
    function Names: TArray<string>;
    function TryLoad(const AName: string; out AMask: string): Boolean;
    procedure Save(const AName, AMask: string);
    procedure Remove(const AName: string);
  end;

implementation

uses
  System.Classes,
  System.Hash,
  System.SysUtils,
  System.JSON,
  System.IOUtils,
  Winapi.Windows;

function PresetIndex(const AItems: TArray<TFileFilterPreset>; const AName: string): Integer;
var
  Index: Integer;
begin
  for Index := 0 to High(AItems) do
    if SameText(AItems[Index].Name, AName) then
      Exit(Index);
  Result := -1;
end;

constructor TFilterPresetsJson.Create(const AProfileFile, ADefaultFile, AImportedDirectory: string);
begin
  inherited Create;
  FLegacyFile := AProfileFile;
  FStarterFile := ADefaultFile;
  FImportedDirectory := AImportedDirectory;
  FProfileDirectory := ChangeFileExt(AProfileFile, '');
end;

function ReadDocument(const AFileName: string): TArray<TFileFilterPreset>;
var
  Data, Items, Item, MaskValue: TJSONValue;
  Preset: TFileFilterPreset;
begin
  Result := nil;
  if (AFileName = '') or not TFile.Exists(AFileName) then
    Exit;
  Data := TJSONObject.ParseJSONValue(TFile.ReadAllText(AFileName, TEncoding.UTF8));
  try
    if not Assigned(Data) or (Data.ClassType <> TJSONObject) or
      (Data.GetValue<Integer>('version', 0) <> 1) then
      raise EConvertError.Create('Invalid filter preset document');
    Items := Data.FindValue('presets');
    if not Assigned(Items) or (Items.ClassType <> TJSONArray) then
      raise EConvertError.Create('Filter presets must be an array');
    for Item in TJSONArray(Items) do
    begin
      if Item.ClassType <> TJSONObject then
        raise EConvertError.Create('Invalid filter preset entry');
      Preset.Name := Item.GetValue<string>('name', '').Trim;
      MaskValue := Item.FindValue('mask');
      if (Preset.Name = '') or not Assigned(MaskValue) or
        (MaskValue.ClassType <> TJSONString) or (PresetIndex(Result, Preset.Name) >= 0) then
        raise EConvertError.Create('Filter presets need a unique name and a string mask');
      Preset.Mask := MaskValue.Value;
      Preset.Hidden := Item.GetValue<Boolean>('hidden', False);
      Result := Result + [Preset];
    end;
  finally
    Data.Free;
  end;
end;

procedure OverlayPresetFile(var AItems: TArray<TFileFilterPreset>; const AFileName: string);
var
  Preset: TFileFilterPreset;
  Index: Integer;
begin
  for Preset in ReadDocument(AFileName) do
  begin
    Index := PresetIndex(AItems, Preset.Name);
    if Index >= 0 then
      AItems[Index] := Preset
    else
      AItems := AItems + [Preset];
  end;
end;

procedure OverlayPresetDirectory(var AItems: TArray<TFileFilterPreset>; const ADirectory: string);
var
  Files: TStringList;
  Path: string;
begin
  if (ADirectory = '') or not TDirectory.Exists(ADirectory) then
    Exit;
  Files := TStringList.Create;
  try
    for Path in TDirectory.GetFiles(ADirectory, '*.json') do
      Files.Add(Path);
    Files.Sort;
    for Path in Files do
      OverlayPresetFile(AItems, Path);
  finally
    Files.Free;
  end;
end;

function TFilterPresetsJson.ReadItems: TArray<TFileFilterPreset>;
begin
  Result := nil;
  if not TFile.Exists(FLegacyFile) then
    OverlayPresetFile(Result, FStarterFile);
  OverlayPresetDirectory(Result, FImportedDirectory);
  OverlayPresetFile(Result, FLegacyFile);
  OverlayPresetDirectory(Result, FProfileDirectory);
end;

procedure TFilterPresetsJson.WritePreset(const APreset: TFileFilterPreset);
var
  Path, Temp: string;
  Data, Item: TJSONObject;
  Items: TJSONArray;
begin
  TDirectory.CreateDirectory(FProfileDirectory);
  Path := TPath.Combine(FProfileDirectory, THashSHA2.GetHashString(APreset.Name.ToUpperInvariant) + '.json');
  Temp := TPath.Combine(FProfileDirectory, TPath.GetRandomFileName);
  Data := TJSONObject.Create;
  try
    Data.AddPair('version', TJSONNumber.Create(1));
    Items := TJSONArray.Create;
    Data.AddPair('presets', Items);
    Item := TJSONObject.Create;
    Items.AddElement(Item);
    Item.AddPair('name', APreset.Name);
    Item.AddPair('mask', APreset.Mask);
    if APreset.Hidden then
      Item.AddPair('hidden', TJSONBool.Create(True));
    TFile.WriteAllBytes(Temp, TEncoding.UTF8.GetBytes(Data.ToJSON));
    if not MoveFileExW(PWideChar(Temp), PWideChar(Path),
      MOVEFILE_REPLACE_EXISTING or MOVEFILE_WRITE_THROUGH) then
      RaiseLastOSError;
  finally
    Data.Free;
    if TFile.Exists(Temp) then
      TFile.Delete(Temp);
  end;
end;

function TFilterPresetsJson.Names: TArray<string>;
var
  Preset: TFileFilterPreset;
begin
  Result := nil;
  for Preset in ReadItems do
    if not Preset.Hidden then
      Result := Result + [Preset.Name];
end;

function TFilterPresetsJson.TryLoad(const AName: string; out AMask: string): Boolean;
var
  Items: TArray<TFileFilterPreset>;
  Index: Integer;
begin
  AMask := '';
  Items := ReadItems;
  Index := PresetIndex(Items, AName);
  Result := (Index >= 0) and not Items[Index].Hidden;
  if Result then
    AMask := Items[Index].Mask;
end;

procedure TFilterPresetsJson.Save(const AName, AMask: string);
var
  Preset: TFileFilterPreset;
begin
  Preset := Default(TFileFilterPreset);
  Preset.Name := AName.Trim;
  if Preset.Name = '' then
    raise EArgumentException.Create('Filter preset name is required');
  Preset.Mask := AMask;
  WritePreset(Preset);
end;

procedure TFilterPresetsJson.Remove(const AName: string);
var
  Preset: TFileFilterPreset;
  Mask: string;
begin
  if not TryLoad(AName, Mask) then
    Exit;
  Preset := Default(TFileFilterPreset);
  Preset.Name := AName.Trim;
  Preset.Hidden := True;
  WritePreset(Preset);
end;

end.
