unit FF2P.Presentation.NameEdit;

interface

type
  TNameEditKind = (nekWhole, nekFile, nekFolder);

  TNameRange = record
    Start, Length: Integer;
  end;

{ The part of an edit that should be selected when a dialog opens. nekWhole takes
  the entire text; nekFile takes the last path segment without its extension, so
  typing replaces the name and keeps both the folder and the file type; nekFolder
  takes the last segment with its dots. }
function NameEditRange(const AText: string; AKind: TNameEditKind): TNameRange;
{ How to select the target of an operation on AItemName. Several items have no
  common name: their target is a folder path, edited as a whole. }
function OperationNameKind(const AItemName: string; AFolders: Integer): TNameEditKind;

implementation

uses
  System.SysUtils;

function NameEditRange(const AText: string; AKind: TNameEditKind): TNameRange;
var
  Name, Extension: string;
begin
  Result.Start := 0;
  Result.Length := AText.Length;
  if AKind = nekWhole then
    Exit;
  Name := ExtractFileName(AText);
  if Name = '' then
    Exit;
  Result.Start := AText.Length - Name.Length;
  Result.Length := Name.Length;
  if AKind = nekFolder then
    Exit;
  Extension := ExtractFileExt(Name);
  // A name like .gitignore consists of its extension only.
  if Extension.Length < Name.Length then
    Dec(Result.Length, Extension.Length);
end;

function OperationNameKind(const AItemName: string; AFolders: Integer): TNameEditKind;
begin
  if AItemName = '' then
    Result := nekWhole
  else if AFolders > 0 then
    Result := nekFolder
  else
    Result := nekFile;
end;

end.
