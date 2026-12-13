unit FF2P.Storage.ToolbarJson;

interface

uses
  FF2P.Presentation.Toolbar;

type
  TToolbarJson = class(TInterfacedObject, IToolbarStore)
  private
    FDirectory: string;
    function SettingsPath(const AKey: string): string;
  public
    constructor Create(const ADirectory: string);
    function TryLoad(const AKey: string; out AItems: TArray<TToolbarItem>;
      out AStyle: TToolbarAppearance): Boolean;
    procedure Save(const AKey: string; const AItems: TArray<TToolbarItem>;
      const AStyle: TToolbarAppearance);
  end;

implementation

uses
  System.SysUtils, System.IOUtils, System.Hash, System.JSON, Winapi.Windows;

constructor TToolbarJson.Create(const ADirectory: string);
begin
  inherited Create;
  FDirectory := ADirectory;
end;

function TToolbarJson.SettingsPath(const AKey: string): string;
begin
  Result := TPath.Combine(FDirectory, THashSHA2.GetHashString(AKey) + '.json');
end;

function TToolbarJson.TryLoad(const AKey: string; out AItems: TArray<TToolbarItem>;
      out AStyle: TToolbarAppearance): Boolean;
var
  Filename: string;
  Root: TJSONValue;
  Values: TJSONArray;
  Value: TJSONValue;
  Item: TToolbarItem;
  Kind, Mode, Page: Integer;
begin
  AItems := nil;
  AStyle := TToolbarAppearance.Defaults;
  Filename := SettingsPath(AKey);
  Result := TFile.Exists(Filename);
  if not Result then
    Exit;
  Root := TJSONObject.ParseJSONValue(TFile.ReadAllText(Filename, TEncoding.UTF8));
  try
    if not (Root is TJSONObject) or (Root.GetValue<Integer>('version', 0) <> 1) then
      raise EConvertError.Create('Invalid toolbar JSON');
    AStyle.IconSize := Root.GetValue<Integer>('iconSize', AStyle.IconSize);
    AStyle.SmallIconSize := Root.GetValue<Integer>('smallIconSize', AStyle.SmallIconSize);
    AStyle.Small := Root.GetValue<Boolean>('small', AStyle.Small);
    AStyle.Flat := Root.GetValue<Boolean>('flat', AStyle.Flat);
    AStyle.SystemStyle := Root.GetValue<Boolean>('systemStyle', AStyle.SystemStyle);
    Values := Root.GetValue<TJSONArray>('buttons');
    for Value in Values do
    begin
      Kind := Value.GetValue<Integer>('kind');
      Mode := Value.GetValue<Integer>('window', 0);
      Page := Value.GetValue<Integer>('page', 0);
      if (Kind < Ord(Low(TToolbarKind))) or (Kind > Ord(High(TToolbarKind))) or
        (Mode < Ord(Low(TToolbarWindow))) or (Mode > Ord(High(TToolbarWindow))) or
        (Page < Ord(Low(TToolbarPage))) or (Page > Ord(High(TToolbarPage))) then
        raise EConvertError.Create('Invalid toolbar command type or window mode');
      Item.Kind := TToolbarKind(Kind);
      Item.Page := TToolbarPage(Page);
      Item.WindowMode := TToolbarWindow(Mode);
      Item.ButtonWidth := Value.GetValue<Integer>('width', 0);
      Item.Caption := Value.GetValue<string>('caption');
      Item.Icon := Value.GetValue<string>('icon', '');
      Item.Hint := Value.GetValue<string>('hint', '');
      Item.Target := Value.GetValue<string>('target');
      Item.Arguments := Value.GetValue<string>('arguments', '');
      Item.Directory := Value.GetValue<string>('directory', '');
      AItems := AItems + [Item];
    end;
  finally
    Root.Free;
  end;
end;

procedure TToolbarJson.Save(const AKey: string; const AItems: TArray<TToolbarItem>;
      const AStyle: TToolbarAppearance);
var
  Root, Obj: TJSONObject;
  Values: TJSONArray;
  Item: TToolbarItem;
  Filename, Temp: string;
begin
  TDirectory.CreateDirectory(FDirectory);
  Filename := SettingsPath(AKey);
  Temp := Filename + '.' + TGUID.NewGuid.ToString + '.tmp';
  Root := TJSONObject.Create;
  try
    Root.AddPair('version', TJSONNumber.Create(1));
    Root.AddPair('panel', AKey);
    Root.AddPair('iconSize', TJSONNumber.Create(AStyle.IconSize));
    Root.AddPair('smallIconSize', TJSONNumber.Create(AStyle.SmallIconSize));
    Root.AddPair('small', TJSONBool.Create(AStyle.Small));
    Root.AddPair('flat', TJSONBool.Create(AStyle.Flat));
    Root.AddPair('systemStyle', TJSONBool.Create(AStyle.SystemStyle));
    Values := TJSONArray.Create;
    Root.AddPair('buttons', Values);
    for Item in AItems do
    begin
      Obj := TJSONObject.Create;
      Values.AddElement(Obj);
      Obj.AddPair('caption', Item.Caption);
      Obj.AddPair('icon', Item.Icon);
      Obj.AddPair('hint', Item.Hint);
      Obj.AddPair('kind', TJSONNumber.Create(Ord(Item.Kind)));
      Obj.AddPair('page', TJSONNumber.Create(Ord(Item.Page)));
      Obj.AddPair('target', Item.Target);
      Obj.AddPair('arguments', Item.Arguments);
      Obj.AddPair('directory', Item.Directory);
      Obj.AddPair('window', TJSONNumber.Create(Ord(Item.WindowMode)));
      Obj.AddPair('width', TJSONNumber.Create(Item.DisplayWidth));
    end;
    TFile.WriteAllText(Temp, Root.ToJSON, TEncoding.UTF8);
    if not MoveFileEx(PChar(Temp), PChar(Filename), MOVEFILE_REPLACE_EXISTING or MOVEFILE_WRITE_THROUGH) then
      RaiseLastOSError;
  finally
    Root.Free;
    Winapi.Windows.DeleteFile(PChar(Temp));
  end;
end;

end.
