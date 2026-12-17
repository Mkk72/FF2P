unit FF2P.Storage.MultiRenameTemplates;

interface

uses
  System.SysUtils;

type
  TMultiRenameTemplate = record
    Name, Pattern: string;
  end;

function LoadMultiRenameTemplates(const ADirectory: string): TArray<TMultiRenameTemplate>;

implementation

uses
  System.Classes,
  System.Generics.Collections,
  System.IOUtils,
  System.JSON;

function LoadMultiRenameTemplates(const ADirectory: string): TArray<TMultiRenameTemplate>;
var
  Files: TArray<string>;
  FileName: string;
  Json: TJSONValue;
  Obj: TJSONObject;
  Pattern: TJSONValue;
  Item: TMultiRenameTemplate;
begin
  Result := nil;
  if not TDirectory.Exists(ADirectory) then
    Exit;
  Files := TDirectory.GetFiles(ADirectory, '*.json');
  TArray.Sort<string>(Files);
  for FileName in Files do
  begin
    try
      Json := TJSONObject.ParseJSONValue(TFile.ReadAllText(FileName, TEncoding.UTF8));
      try
        if Json is TJSONObject then
        begin
          Obj := TJSONObject(Json);
          Pattern := Obj.GetValue('pattern');
          if (Pattern <> nil) and (Pattern is TJSONString) then
          begin
            Item.Name := TPath.GetFileNameWithoutExtension(FileName);
            Item.Pattern := TJSONString(Pattern).Value;
            Result := Result + [Item];
          end;
        end;
      finally
        Json.Free;
      end;
    except
      // Ignore malformed presets; the mask fields remain usable.
    end;
  end;
end;

end.
