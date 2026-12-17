unit FF2P.Storage.KeyBindingsJson;

interface

uses
  System.SysUtils,
  System.IOUtils,
  System.JSON,
  Winapi.Windows,
  FF2P.Presentation.KeyBindings;

type
  TKeyBindingsJsonStore = class(TInterfacedObject, IKeyBindingStore)
  private
    FPath: string;
  public
    constructor Create(const APath: string);
    function Load: TKeyBindingOverrides;
    procedure Save(const AOverrides: TKeyBindingOverrides);
  end;

implementation

constructor TKeyBindingsJsonStore.Create(const APath: string);
begin
  inherited Create;
  FPath := APath;
end;

function TKeyBindingsJsonStore.Load: TKeyBindingOverrides;
var
  Document: TJSONValue;
  ObjectValue: TJSONObject;
  RawOverrides: TJSONArray;
  Entry: TJSONObject;
  Index: Integer;
begin
  if not TFile.Exists(FPath) then
    Exit(nil);
  Document := TJSONObject.ParseJSONValue(TFile.ReadAllText(FPath, TEncoding.UTF8));
  try
    if not Assigned(Document) or (Document.ClassType <> TJSONObject) then
      raise EConvertError.Create('Invalid key bindings file');
    ObjectValue := TJSONObject(Document);
    if ObjectValue.GetValue<Integer>('version') <> 1 then
      raise EConvertError.Create('Unsupported key bindings file version');
    RawOverrides := ObjectValue.GetValue<TJSONArray>('overrides');
    if not Assigned(RawOverrides) then
      raise EConvertError.Create('Invalid key bindings file');
    SetLength(Result, RawOverrides.Count);
    for Index := 0 to RawOverrides.Count - 1 do
    begin
      if RawOverrides.Items[Index].ClassType <> TJSONObject then
        raise EConvertError.Create('Invalid key binding entry');
      Entry := TJSONObject(RawOverrides.Items[Index]);
      Result[Index].Id := Entry.GetValue<string>('id');
      if Result[Index].Id = '' then
        raise EConvertError.Create('Invalid key binding identifier');
      Result[Index].Trigger := Entry.GetValue<string>('trigger');
    end;
  finally
    Document.Free;
  end;
end;

procedure TKeyBindingsJsonStore.Save(const AOverrides: TKeyBindingOverrides);
var
  Document, Entry: TJSONObject;
  RawOverrides: TJSONArray;
  Override: TKeyBindingOverride;
  Directory, Temporary: string;
begin
  Directory := ExtractFileDir(FPath);
  TDirectory.CreateDirectory(Directory);
  Temporary := TPath.Combine(Directory, '.keybindings-' + TPath.GetRandomFileName);
  Document := TJSONObject.Create;
  try
    Document.AddPair('version', TJSONNumber.Create(1));
    RawOverrides := TJSONArray.Create;
    Document.AddPair('overrides', RawOverrides);
    for Override in AOverrides do
    begin
      Entry := TJSONObject.Create;
      RawOverrides.AddElement(Entry);
      Entry.AddPair('id', Override.Id);
      Entry.AddPair('trigger', Override.Trigger);
    end;
    TFile.WriteAllBytes(Temporary, TEncoding.UTF8.GetBytes(Document.ToJSON));
    if not MoveFileExW(PWideChar(Temporary), PWideChar(FPath),
      MOVEFILE_REPLACE_EXISTING or MOVEFILE_WRITE_THROUGH) then
      RaiseLastOSError;
  finally
    Document.Free;
    if TFile.Exists(Temporary) then
      TFile.Delete(Temporary);
  end;
end;

end.
