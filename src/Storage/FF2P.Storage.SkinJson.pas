unit FF2P.Storage.SkinJson;

interface

uses
  System.SysUtils,
  System.JSON,
  System.IOUtils,
  System.RegularExpressions,
  System.Generics.Collections,
  FF2P.Presentation.Skin;

type
  TJsonSkinSource = class(TInterfacedObject, ISkinSource)
  public
    function Load(const AFileName: string): TSkinDefinition;
    class function Parse(const AJson: string): TSkinDefinition; static;
  end;

implementation

function RequireObject(AValue: TJSONValue; const AName: string): TJSONObject;
begin
  if not Assigned(AValue) or (AValue.ClassType <> TJSONObject) then
    raise EConvertError.CreateFmt('Expected an object for %s', [AName]);
  Result := TJSONObject(AValue);
end;

function RequireArray(AValue: TJSONValue; const AName: string): TJSONArray;
begin
  if not Assigned(AValue) or (AValue.ClassType <> TJSONArray) then
    raise EConvertError.CreateFmt('Expected an array for %s', [AName]);
  Result := TJSONArray(AValue);
end;

function TextValue(AObject: TJSONObject; const AName: string; ARequired: Boolean): string;
var
  Value: TJSONValue;
begin
  Value := AObject.GetValue(AName);
  if not Assigned(Value) and not ARequired then
    Exit('');
  if not Assigned(Value) or (Value.ClassType <> TJSONString) or (Value.Value = '') then
    raise EConvertError.CreateFmt('Expected a non-empty string for %s', [AName]);
  Result := Value.Value;
end;

function ReadId(AObject: TJSONObject; const AName: string; ARequired: Boolean = True): string;
begin
  Result := TextValue(AObject, AName, ARequired);
  if (Result <> '') and not TRegEx.IsMatch(Result, '^[a-z][a-z0-9]*(?:[.-][a-z0-9]+)*$') then
    raise EConvertError.CreateFmt('Invalid identifier for %s: %s', [AName, Result]);
end;

function ReadActionButtons(AOptions: TJSONObject): TArray<TActionButton>;
var
  Value: TJSONValue;
  Buttons: TJSONArray;
  Button: TJSONObject;
  Index, Previous: Integer;
begin
  Result := nil;
  Value := AOptions.GetValue('buttons');
  if not Assigned(Value) then
    Exit;
  Buttons := RequireArray(Value, 'buttons');
  SetLength(Result, Buttons.Count);
  for Index := 0 to High(Result) do
  begin
    Button := RequireObject(Buttons.Items[Index], 'button');
    Result[Index].Id := ReadId(Button, 'id');
    Result[Index].Caption := TextValue(Button, 'label', True);
    Result[Index].Icon := TextValue(Button, 'icon', False);
    for Previous := 0 to Index - 1 do
      if Result[Previous].Id = Result[Index].Id then
        raise EConvertError.CreateFmt('Duplicate action button: %s', [Result[Index].Id]);
  end;
end;

function ReadActionOrientation(AOptions: TJSONObject): TActionOrientation;
var
  Value: string;
begin
  Value := TextValue(AOptions, 'orientation', False);
  if Value = 'vertical' then
    Exit(aoVertical);
  if (Value <> '') and (Value <> 'horizontal') then
    raise EConvertError.CreateFmt('Unknown action orientation: %s', [Value]);
  Result := aoHorizontal;
end;

function ReadNode(AObject: TJSONObject; AIds: TDictionary<string, Byte>): TSkinNode;
var
  Spec: TFrameSpec;
  Axis, RatioId: string;
  Children: TJSONArray;
  Child: TJSONValue;
  Options, SizeValue: TJSONValue;
  FrameOptions: TJSONObject;
  FirstSize: Integer;
begin
  if Assigned(AObject.GetValue('frame')) then
  begin
    if Assigned(AObject.GetValue('children')) or Assigned(AObject.GetValue('axis')) then
      raise EConvertError.Create('A frame cannot contain a split');
    Spec := Default(TFrameSpec);
    Spec.Id := ReadId(AObject, 'frame');
    Spec.Kind := ReadId(AObject, 'type');
    if (Spec.Id = 'active') or (Spec.Id = 'peer') or not AIds.TryAdd(Spec.Id, 0) then
      raise EConvertError.CreateFmt('Duplicate or reserved frame ID: %s', [Spec.Id]);
    Options := AObject.GetValue('options');
    if Assigned(Options) then
    begin
      FrameOptions := RequireObject(Options, 'options');
      Spec.InitialDirectory := TextValue(FrameOptions, 'initialDirectory', False);
      Spec.ActionOrientation := ReadActionOrientation(FrameOptions);
      Spec.ActionButtons := ReadActionButtons(FrameOptions);
    end;
    Exit(TSkinNode.CreateFrame(Spec));
  end;

  Axis := TextValue(AObject, 'axis', True);
  if (Axis <> 'horizontal') and (Axis <> 'vertical') then
    raise EConvertError.CreateFmt('Unknown layout axis: %s', [Axis]);
  Children := RequireArray(AObject.GetValue('children'), 'children');
  if Children.Count < 2 then
    raise EConvertError.Create('A split requires at least two children');
  FirstSize := 0;
  SizeValue := AObject.GetValue('firstSize');
  if Assigned(SizeValue) and ((SizeValue.ClassType <> TJSONNumber) or
    not TryStrToInt(SizeValue.Value, FirstSize) or (FirstSize <= 0)) then
    raise EConvertError.Create('firstSize must be a positive integer');
  RatioId := ReadId(AObject, 'ratioId', False);
  if RatioId <> '' then
  begin
    if (Axis <> 'horizontal') or (Children.Count <> 2) then
      raise EConvertError.Create('ratioId requires a horizontal split with two children');
    if not AIds.TryAdd(':ratio:' + RatioId, 0) then
      raise EConvertError.CreateFmt('Duplicate split ratio ID: %s', [RatioId]);
  end;
  Result := TSkinNode.CreateSplit(Axis, FirstSize, RatioId);
  try
    for Child in Children do
      Result.Children.Add(ReadNode(RequireObject(Child, 'child'), AIds));
  except
    Result.Free;
    raise;
  end;
end;

procedure RequireFrame(const AId: string; AIds: TDictionary<string, Byte>);
begin
  if not AIds.ContainsKey(AId) then
    raise EConvertError.CreateFmt('Unknown frame: %s', [AId]);
end;

procedure CheckRole(const AId: string; AIds: TDictionary<string, Byte>);
begin
  if (AId <> '') and (AId <> 'active') and (AId <> 'peer') then
    RequireFrame(AId, AIds);
end;

function ReadBinding(AObject: TJSONObject; AIds: TDictionary<string, Byte>): TSkinBinding;
var
  Trigger: TJSONObject;
begin
  Trigger := RequireObject(AObject.GetValue('trigger'), 'trigger');
  Result.Key := TextValue(Trigger, 'key', False);
  Result.Mouse := TextValue(Trigger, 'mouse', False);
  if (Result.Key = '') and (Result.Mouse = '') then
  begin
    Result.FrameId := ReadId(Trigger, 'frame');
    RequireFrame(Result.FrameId, AIds);
    Result.EventId := ReadId(Trigger, 'event');
  end
  else if ((Result.Key <> '') and (Result.Mouse <> '')) or
    Assigned(Trigger.GetValue('frame')) or Assigned(Trigger.GetValue('event')) then
    raise EConvertError.Create('A trigger must be a key, a mouse gesture or a frame event');
  Result.CommandId := ReadId(AObject, 'command');
  Result.Source := ReadId(AObject, 'source', False);
  Result.Destination := ReadId(AObject, 'destination', False);
  Result.ResultTarget := ReadId(AObject, 'resultTarget', False);
  CheckRole(Result.Source, AIds);
  CheckRole(Result.Destination, AIds);
  CheckRole(Result.ResultTarget, AIds);
end;

class function TJsonSkinSource.Parse(const AJson: string): TSkinDefinition;
var
  Document, Version: TJSONValue;
  ObjectValue: TJSONObject;
  SkinId: string;
  FrameIds: TDictionary<string, Byte>;
  Root: TSkinNode;
  BindingValues: TJSONArray;
  Bindings: TArray<TSkinBinding>;
  Index: Integer;
begin
  Document := TJSONObject.ParseJSONValue(AJson);
  try
    ObjectValue := RequireObject(Document, 'skin');
    Version := ObjectValue.GetValue('version');
    if not Assigned(Version) or (Version.ClassType <> TJSONNumber) or (Version.Value <> '1') then
      raise EConvertError.Create('Unsupported skin version');
    SkinId := ReadId(ObjectValue, 'id');
    BindingValues := RequireArray(ObjectValue.GetValue('bindings'), 'bindings');
    FrameIds := TDictionary<string, Byte>.Create;
    try
      Root := ReadNode(RequireObject(ObjectValue.GetValue('layout'), 'layout'), FrameIds);
      try
        SetLength(Bindings, BindingValues.Count);
        for Index := 0 to High(Bindings) do
          Bindings[Index] := ReadBinding(RequireObject(BindingValues.Items[Index], 'binding'), FrameIds);
        Result := TSkinDefinition.Create(SkinId, Root, Bindings);
        Root := nil;
      finally
        Root.Free;
      end;
    finally
      FrameIds.Free;
    end;
  finally
    Document.Free;
  end;
end;

function TJsonSkinSource.Load(const AFileName: string): TSkinDefinition;
begin
  Result := Parse(TFile.ReadAllText(AFileName, TEncoding.UTF8));
end;

end.
