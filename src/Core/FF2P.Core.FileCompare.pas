unit FF2P.Core.FileCompare;

interface

uses
  System.SysUtils,
  System.Generics.Collections,
  FF2P.Core.FilePorts;

type
  TFileCompareItem = record
    Left, Right: TFileLocation;
    HasLeft, HasRight: Boolean;
    Name, Extension: string;
    LeftIsDirectory, RightIsDirectory: Boolean;
    SizeDiffers, DateDiffers: Boolean;
  end;

  TFileCompareResult = record
    Items: TArray<TFileCompareItem>;
    DifferentCount, LeftOnlyCount, RightOnlyCount: Integer;
  end;

function CompareFilePanels(const ALeft, ARight: TArray<TFileEntry>):
  TFileCompareResult;

var
  NtfsTimeCorrection: Boolean = False;

implementation

uses
  System.DateUtils;

function CompareDatesDiffer(const ALeft, ARight: TDateTime): Boolean;
var
  Difference: Double;
begin
  Difference := Abs(ALeft - ARight);
  Result := Difference > 1 / 86400;
  if Result and NtfsTimeCorrection then
    Result := Abs(Difference - 1 / 24) > 1 / 86400;
end;

function CompareFilePanels(const ALeft, ARight: TArray<TFileEntry>):
  TFileCompareResult;
var
  LeftMap, RightMap: TDictionary<string, TFileEntry>;
  LeftPair, RightPair: TPair<string, TFileEntry>;
  LeftEntry, RightEntry: TFileEntry;
  Item: TFileCompareItem;
  LeftSet: TDictionary<string, Byte>;
  Index: Integer;
  SameDate: Boolean;

  procedure AddItem(const AHasLeft, AHasRight: Boolean;
    const ALeftEntry, ARightEntry: TFileEntry);
  var
    NewItem: TFileCompareItem;
  begin
    NewItem := Default(TFileCompareItem);
    NewItem.HasLeft := AHasLeft;
    NewItem.HasRight := AHasRight;
    if AHasLeft then
    begin
      NewItem.Left := ALeftEntry.Location;
      NewItem.Name := ALeftEntry.Name;
      NewItem.Extension := ExtractFileExt(ALeftEntry.Name);
      NewItem.LeftIsDirectory := ALeftEntry.IsDirectory;
    end
    else
    begin
      NewItem.Name := ARightEntry.Name;
      NewItem.Extension := ExtractFileExt(ARightEntry.Name);
    end;
    if AHasRight then
    begin
      NewItem.Right := ARightEntry.Location;
      if NewItem.Name = '' then
      begin
        NewItem.Name := ARightEntry.Name;
        NewItem.Extension := ExtractFileExt(ARightEntry.Name);
      end;
      NewItem.RightIsDirectory := ARightEntry.IsDirectory;
    end;
    if AHasLeft and AHasRight then
    begin
      NewItem.SizeDiffers := (not ALeftEntry.IsDirectory) and
        (not ARightEntry.IsDirectory) and (ALeftEntry.SizeBytes <> ARightEntry.SizeBytes);
      SameDate := not CompareDatesDiffer(ALeftEntry.ModifiedAt,
        ARightEntry.ModifiedAt);
      NewItem.DateDiffers := (not ALeftEntry.IsDirectory) and
        (not ARightEntry.IsDirectory) and not SameDate;
    end;
    Result.Items := Result.Items + [NewItem];
  end;

begin
  Result := Default(TFileCompareResult);
  LeftMap := TDictionary<string, TFileEntry>.Create;
  RightMap := TDictionary<string, TFileEntry>.Create;
  LeftSet := TDictionary<string, Byte>.Create;
  try
    for Index := 0 to High(ALeft) do
    begin
      LeftEntry := ALeft[Index];
      if (LeftEntry.Name = '') or (LeftEntry.Name = '..') then
        Continue;
      LeftMap.AddOrSetValue(LowerCase(LeftEntry.Name), LeftEntry);
      LeftSet.AddOrSetValue(LowerCase(LeftEntry.Name), 0);
    end;
    for Index := 0 to High(ARight) do
    begin
      RightEntry := ARight[Index];
      if (RightEntry.Name = '') or (RightEntry.Name = '..') then
        Continue;
      RightMap.AddOrSetValue(LowerCase(RightEntry.Name), RightEntry);
    end;
    for LeftPair in LeftMap do
    begin
      LeftEntry := LeftPair.Value;
      if RightMap.TryGetValue(LeftPair.Key, RightEntry) then
      begin
        if (LeftEntry.IsDirectory <> RightEntry.IsDirectory) or
          ((not LeftEntry.IsDirectory) and
            ((LeftEntry.SizeBytes <> RightEntry.SizeBytes) or
             CompareDatesDiffer(LeftEntry.ModifiedAt,
               RightEntry.ModifiedAt))) then
        begin
          AddItem(True, True, LeftEntry, RightEntry);
          Inc(Result.DifferentCount);
        end;
      end
      else
      begin
        AddItem(True, False, LeftEntry, Default(TFileEntry));
        Inc(Result.LeftOnlyCount);
      end;
    end;
    for RightPair in RightMap do
    begin
      if not LeftSet.ContainsKey(RightPair.Key) then
      begin
        AddItem(False, True, Default(TFileEntry), RightPair.Value);
        Inc(Result.RightOnlyCount);
      end;
    end;
  finally
    LeftMap.Free;
    RightMap.Free;
    LeftSet.Free;
  end;
end;

end.
