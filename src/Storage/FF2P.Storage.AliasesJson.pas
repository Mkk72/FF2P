unit FF2P.Storage.AliasesJson;

interface

uses
  FF2P.Core.FilePorts;

type
  TAliasJsonSource = class(TInterfacedObject, IAliasTargets)
  private
    FFileName: string;
  public
    constructor Create(const AFileName: string);
    function TryTarget(const AName: string; out ATarget: string): Boolean;
  end;

implementation

uses
  System.SysUtils,
  System.JSON,
  System.IOUtils;

constructor TAliasJsonSource.Create(const AFileName: string);
begin
  inherited Create;
  FFileName := AFileName;
end;

function TAliasJsonSource.TryTarget(const AName: string; out ATarget: string): Boolean;
var
  Document: TJSONValue;
  Pair: TJSONPair;
begin
  Result := False;
  ATarget := '';
  if not TFile.Exists(FFileName) then
    Exit;

  Document := TJSONObject.ParseJSONValue(TFile.ReadAllText(FFileName, TEncoding.UTF8));
  try
    if not Assigned(Document) or (Document.ClassType <> TJSONObject) then
      raise EConvertError.Create('aliases.json must contain an object');
    for Pair in TJSONObject(Document) do
      if SameText(Pair.JsonString.Value, AName) then
      begin
        if Result then
          raise EConvertError.Create('Duplicate path alias: @' + AName);
        if (Pair.JsonValue.ClassType <> TJSONString) or (Pair.JsonValue.Value.Trim = '') then
          raise EConvertError.Create('Path alias requires a target: @' + AName);
        ATarget := Pair.JsonValue.Value;
        Result := True;
      end;
  finally
    Document.Free;
  end;
end;

end.
