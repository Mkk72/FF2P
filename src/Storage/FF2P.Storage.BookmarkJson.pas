unit FF2P.Storage.BookmarkJson;

interface

uses
  System.SysUtils,
  System.IOUtils,
  System.JSON,
  System.Generics.Collections,
  Winapi.Windows,
  FF2P.Core.Bookmarks;

type
  TBookmarkJsonStore = class(TInterfacedObject, IBookmarkStore)
  private
    FPath: string;
  public
    constructor Create(const APath: string);
    function Load: TArray<TBookmark>;
    procedure Save(const AItems: TArray<TBookmark>);
  end;

implementation

const
  BookmarkKindNames: array[TBookmarkKind] of string = ('folder', 'link');

constructor TBookmarkJsonStore.Create(const APath: string);
begin
  inherited Create;
  FPath := APath;
end;

function TBookmarkJsonStore.Load: TArray<TBookmark>;
var
  Document: TJSONValue;
  ObjectValue: TJSONObject;
  RawItems: TJSONArray;
  Entry: TJSONObject;
  Index: Integer;
  Kind: string;
begin
  if not TFile.Exists(FPath) then
    Exit(nil);
  Document := TJSONObject.ParseJSONValue(TFile.ReadAllText(FPath, TEncoding.UTF8));
  try
    if not Assigned(Document) or (Document.ClassType <> TJSONObject) then
      raise EConvertError.Create('Invalid bookmark file');
    ObjectValue := TJSONObject(Document);
    if ObjectValue.GetValue<Integer>('version') <> 1 then
      raise EConvertError.Create('Unsupported bookmark file version');
    RawItems := ObjectValue.GetValue<TJSONArray>('items');
    SetLength(Result, RawItems.Count);
    for Index := 0 to RawItems.Count - 1 do
    begin
      if RawItems.Items[Index].ClassType <> TJSONObject then
        raise EConvertError.Create('Invalid bookmark entry');
      Entry := TJSONObject(RawItems.Items[Index]);
      Result[Index].Id := Entry.GetValue<string>('id');
      Result[Index].ParentId := Entry.GetValue<string>('parent');
      Result[Index].Title := Entry.GetValue<string>('title');
      Result[Index].Address := Entry.GetValue<string>('address');
      Kind := Entry.GetValue<string>('kind');
      if Kind = BookmarkKindNames[bkFolder] then
        Result[Index].Kind := bkFolder
      else if Kind = BookmarkKindNames[bkLink] then
        Result[Index].Kind := bkLink
      else
        raise EConvertError.CreateFmt('Unknown bookmark kind: %s', [Kind]);
    end;
  finally
    Document.Free;
  end;
end;

procedure TBookmarkJsonStore.Save(const AItems: TArray<TBookmark>);
var
  Document, Entry: TJSONObject;
  RawItems: TJSONArray;
  Item: TBookmark;
  Directory, Temporary: string;
begin
  Directory := ExtractFileDir(FPath);
  TDirectory.CreateDirectory(Directory);
  Temporary := TPath.Combine(Directory, '.bookmark-' + TPath.GetRandomFileName);
  Document := TJSONObject.Create;
  try
    Document.AddPair('version', TJSONNumber.Create(1));
    RawItems := TJSONArray.Create;
    Document.AddPair('items', RawItems);
    for Item in AItems do
    begin
      Entry := TJSONObject.Create;
      RawItems.AddElement(Entry);
      Entry.AddPair('id', Item.Id);
      Entry.AddPair('parent', Item.ParentId);
      Entry.AddPair('title', Item.Title);
      Entry.AddPair('address', Item.Address);
      Entry.AddPair('kind', BookmarkKindNames[Item.Kind]);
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
