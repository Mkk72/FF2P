unit FF2P.Storage.FileViewJson;

interface

uses
  System.SysUtils,
  System.JSON,
  System.Generics.Collections,
  System.IOUtils,
  System.RegularExpressions,
  Winapi.Windows,
  FF2P.Presentation.FileView;

type
  TFileViewJsonStore = class(TInterfacedObject, IFileViewStore)
  private
    FRoot: string;
    function ProfileFile(const AId: string): string;
  public
    constructor Create(const ARoot: string);
    function Load(const AId: string): TFileViewSettings;
    procedure Save(const AId: string; const ASettings: TFileViewSettings);
  end;

implementation

const
  ColumnKeys: array[TDetailColumn] of string = ('hideExtension', 'hideSize', 'hideModified');
  ScopeKeys: array[TRowColorScope] of string = ('all', 'files', 'folders');

procedure ReadSecondarySort(const AData: TJSONValue; var ASettings: TFileViewSettings);
var
  Value, Item: TJSONValue;
  Index, Column: Integer;
  Seen: set of TFileSort;
begin
  Value := AData.FindValue('secondarySort');
  if not Assigned(Value) then
    Exit;
  if Value.ClassType <> TJSONArray then
    raise EConvertError.Create('Secondary sort must be an array');
  if ASettings.Sort = fsUnsorted then
    raise EConvertError.Create('Secondary sort requires a primary sort column');
  Seen := [ASettings.Sort];
  SetLength(ASettings.SecondarySort, TJSONArray(Value).Count);
  for Index := 0 to High(ASettings.SecondarySort) do
  begin
    Item := TJSONArray(Value).Items[Index];
    Column := Item.GetValue<Integer>('column', -1);
    if (Column < Ord(Low(TFileSort))) or (Column >= Ord(fsUnsorted)) then
      raise EConvertError.Create('Invalid secondary sort column');
    if TFileSort(Column) in Seen then
      raise EConvertError.Create('Duplicate sort column');
    Include(Seen, TFileSort(Column));
    ASettings.SecondarySort[Index].Column := TFileSort(Column);
    ASettings.SecondarySort[Index].Reverse := Item.GetValue<Boolean>('reverse', False);
  end;
end;

procedure WriteSecondarySort(const AData: TJSONObject; const AKeys: TArray<TFileSortKey>);
var
  Keys: TJSONArray;
  Item: TJSONObject;
  Key: TFileSortKey;
begin
  if Length(AKeys) = 0 then
    Exit;
  Keys := TJSONArray.Create;
  AData.AddPair('secondarySort', Keys);
  for Key in AKeys do
  begin
    Item := TJSONObject.Create;
    Keys.AddElement(Item);
    Item.AddPair('column', TJSONNumber.Create(Ord(Key.Column)));
    Item.AddPair('reverse', TJSONBool.Create(Key.Reverse));
  end;
end;

function ReadRowColors(const AData: TJSONValue): TArray<TRowColorRule>;
var
  Rows: TJSONArray;
  Value, Item: TJSONValue;
  Index: Integer;
  Scope: TRowColorScope;
  ScopeKey, Hex: string;
  Color: UInt64;
begin
  Result := nil;
  Value := AData.FindValue('rowColors');
  if not Assigned(Value) then
    Exit;
  if Value.ClassType <> TJSONArray then
    raise EConvertError.Create('Row colors must be an array');
  Rows := TJSONArray(Value);
  SetLength(Result, Rows.Count);
  for Index := 0 to Rows.Count - 1 do
  begin
    Item := Rows.Items[Index];
    ScopeKey := Item.GetValue<string>('scope', 'all');
    for Scope := Low(TRowColorScope) to High(TRowColorScope) do
      if ScopeKey = ScopeKeys[Scope] then
        Break;
    if ScopeKey <> ScopeKeys[Scope] then
      raise EConvertError.Create('Invalid row color scope');
    Hex := Item.GetValue<string>('background', '');
    if not TRegEx.IsMatch(Hex, '\A#[0-9A-Fa-f]{8}\z') or
      not TryStrToUInt64('$' + Copy(Hex, 2, 8), Color) then
      raise EConvertError.Create('Row background must use #AARRGGBB');
    Result[Index].Scope := Scope;
    Result[Index].NameMask := Item.GetValue<string>('mask', '');
    Result[Index].Path := Item.GetValue<string>('path', '');
    Result[Index].Background := Cardinal(Color);
  end;
end;

procedure WriteRowColors(const AData: TJSONObject; const ARules: TArray<TRowColorRule>);
var
  Rows: TJSONArray;
  Item: TJSONObject;
  Rule: TRowColorRule;
begin
  if Length(ARules) = 0 then
    Exit;
  Rows := TJSONArray.Create;
  AData.AddPair('rowColors', Rows);
  for Rule in ARules do
  begin
    Item := TJSONObject.Create;
    Rows.AddElement(Item);
    Item.AddPair('scope', ScopeKeys[Rule.Scope]);
    Item.AddPair('mask', Rule.NameMask);
    Item.AddPair('path', Rule.Path);
    Item.AddPair('background', '#' + IntToHex(Rule.Background, 8));
  end;
end;

procedure ReadIgnoreMasks(const AData: TJSONValue; var ASettings: TFileViewSettings);
var
  Value: TJSONValue;
  Item: TJSONValue;
  Index: Integer;
begin
  Value := AData.FindValue('ignoreMasks');
  if not Assigned(Value) then
    Exit;
  if Value.ClassType <> TJSONArray then
    raise EConvertError.Create('Ignore masks must be an array');
  SetLength(ASettings.IgnoreMasks, TJSONArray(Value).Count);
  for Index := 0 to High(ASettings.IgnoreMasks) do
  begin
    Item := TJSONArray(Value).Items[Index];
    if Item.ClassType <> TJSONString then
      raise EConvertError.Create('Ignore mask must be a string');
    ASettings.IgnoreMasks[Index] := Item.GetValue<string>;
  end;
end;

procedure WriteIgnoreMasks(const AData: TJSONObject; const AMasks: TArray<string>);
var
  Items: TJSONArray;
  Mask: string;
begin
  if Length(AMasks) = 0 then
    Exit;
  Items := TJSONArray.Create;
  AData.AddPair('ignoreMasks', Items);
  for Mask in AMasks do
    Items.AddElement(TJSONString.Create(Mask));
end;

constructor TFileViewJsonStore.Create(const ARoot: string);
begin
  inherited Create;
  FRoot := ARoot;
end;

function TFileViewJsonStore.ProfileFile(const AId: string): string;
begin
  if not TRegEx.IsMatch(AId, '\A[a-z][a-z0-9.-]*\z') then
    raise EArgumentException.Create('Invalid file view profile identifier');
  Result := TPath.Combine(FRoot, AId + '.json');
end;

function TFileViewJsonStore.Load(const AId: string): TFileViewSettings;
var
  Path: string;
  Data: TJSONValue;
  Sort: Integer;
  Column: TDetailColumn;
begin
  Result := DefaultFileViewSettings;
  Path := ProfileFile(AId);
  if not TFile.Exists(Path) then
    Exit;

  Data := TJSONObject.ParseJSONValue(TFile.ReadAllText(Path, TEncoding.UTF8));
  try
    if not Assigned(Data) or (Data.ClassType <> TJSONObject) then
      raise EConvertError.Create('Invalid file view profile');
    if Data.GetValue<Integer>('version', 0) <> 1 then
      raise EConvertError.Create('Unsupported file view profile');
    Sort := Data.GetValue<Integer>('sort', 0);
    if (Sort < Ord(Low(TFileSort))) or (Sort > Ord(High(TFileSort))) then
      raise EConvertError.Create('Invalid sort order in file view profile');
    Result.Sort := TFileSort(Sort);
    Result.Reverse := Data.GetValue<Boolean>('reverse', False);
    ReadSecondarySort(Data, Result);
    Result.Detailed := Data.GetValue<Boolean>('detailed', Result.Detailed);
    Result.DirectoriesFirst := Data.GetValue<Boolean>('directoriesFirst',
      Result.DirectoriesFirst);
    Result.HideFileIcons := Data.GetValue<Boolean>('hideFileIcons', False);
    Result.HideFolderIcons := Data.GetValue<Boolean>('hideFolderIcons', False);
    Result.HideDriveIcons := Data.GetValue<Boolean>('hideDriveIcons', False);
    Result.ShowIconOverlays := Data.GetValue<Boolean>('showIconOverlays', True);
    Result.IconSize := Data.GetValue<Integer>('iconSize', Result.IconSize);
    if (Result.IconSize < 12) or (Result.IconSize > 32) then
      Result.IconSize := 16;
    Result.SpecialFolderIcons := Data.GetValue<Boolean>('specialFolderIcons', True);
    Result.HideNetworkIcons := Data.GetValue<Boolean>('hideNetworkIcons', False);
    if SameText(Data.GetValue<string>('iconMode', 'all'), 'programs') then
      Result.IconMode := fimPrograms
    else if SameText(Data.GetValue<string>('iconMode', 'all'), 'standard') then
      Result.IconMode := fimStandard
    else
      Result.IconMode := fimAll;
    Result.ShowHidden := Data.GetValue<Boolean>('showHidden', Result.ShowHidden);
    Result.ShowSystem := Data.GetValue<Boolean>('showSystem', Result.ShowSystem);
    Result.IgnoreEnabled := Data.GetValue<Boolean>('ignoreEnabled', Result.IgnoreEnabled);
    ReadIgnoreMasks(Data, Result);
    Result.Pattern := Data.GetValue<string>('filter', '');
    Result.RowColors := ReadRowColors(Data);
    for Column := Low(TDetailColumn) to High(TDetailColumn) do
      if Data.GetValue<Boolean>(ColumnKeys[Column], False) then
        Include(Result.Hidden, Column);
  finally
    Data.Free;
  end;
end;

procedure TFileViewJsonStore.Save(const AId: string; const ASettings: TFileViewSettings);
var
  Path, Temp: string;
  Data: TJSONObject;
  Column: TDetailColumn;
begin
  Path := ProfileFile(AId);
  TDirectory.CreateDirectory(FRoot);
  Temp := TPath.Combine(FRoot, TPath.GetRandomFileName);
  Data := TJSONObject.Create;
  try
    Data.AddPair('version', TJSONNumber.Create(1));
    Data.AddPair('sort', TJSONNumber.Create(Ord(ASettings.Sort)));
    Data.AddPair('reverse', TJSONBool.Create(ASettings.Reverse));
    WriteSecondarySort(Data, ASettings.SecondarySort);
    Data.AddPair('detailed', TJSONBool.Create(ASettings.Detailed));
    Data.AddPair('directoriesFirst', TJSONBool.Create(ASettings.DirectoriesFirst));
    Data.AddPair('hideFileIcons', TJSONBool.Create(ASettings.HideFileIcons));
    Data.AddPair('hideFolderIcons', TJSONBool.Create(ASettings.HideFolderIcons));
    Data.AddPair('hideDriveIcons', TJSONBool.Create(ASettings.HideDriveIcons));
    Data.AddPair('showIconOverlays', TJSONBool.Create(ASettings.ShowIconOverlays));
    Data.AddPair('iconSize', TJSONNumber.Create(ASettings.IconSize));
    Data.AddPair('specialFolderIcons', TJSONBool.Create(ASettings.SpecialFolderIcons));
    Data.AddPair('hideNetworkIcons', TJSONBool.Create(ASettings.HideNetworkIcons));
    case ASettings.IconMode of
      fimPrograms: Data.AddPair('iconMode', 'programs');
      fimStandard: Data.AddPair('iconMode', 'standard');
    else
      Data.AddPair('iconMode', 'all');
    end;
    Data.AddPair('showHidden', TJSONBool.Create(ASettings.ShowHidden));
    Data.AddPair('showSystem', TJSONBool.Create(ASettings.ShowSystem));
    Data.AddPair('ignoreEnabled', TJSONBool.Create(ASettings.IgnoreEnabled));
    WriteIgnoreMasks(Data, ASettings.IgnoreMasks);
    Data.AddPair('filter', ASettings.Pattern);
    for Column := Low(TDetailColumn) to High(TDetailColumn) do
      Data.AddPair(ColumnKeys[Column], TJSONBool.Create(Column in ASettings.Hidden));
    WriteRowColors(Data, ASettings.RowColors);
    TFile.WriteAllBytes(Temp, TEncoding.UTF8.GetBytes(Data.ToJSON));
    if not MoveFileExW(PWideChar(Temp), PWideChar(Path), MOVEFILE_REPLACE_EXISTING or MOVEFILE_WRITE_THROUGH) then
      RaiseLastOSError;
  finally
    Data.Free;
    if TFile.Exists(Temp) then
      TFile.Delete(Temp);
  end;
end;

end.
