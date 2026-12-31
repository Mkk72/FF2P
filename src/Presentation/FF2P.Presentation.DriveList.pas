unit FF2P.Presentation.DriveList;

interface

uses
  System.SysUtils,
  FF2P.Presentation.Drives,
  FF2P.Presentation.Language;

type
  TDriveListEntryKind = (dlkDrive, dlkComputer, dlkDocuments, dlkNetwork);

  TDriveListEntry = record
    Kind: TDriveListEntryKind;
    Key: string;
    Title: string;
    Path: string;
    RemoteName: string;
    IconAsset: string;
    IconStock: Integer;
    IsNetwork: Boolean;
  end;

  TDriveListEntries = TArray<TDriveListEntry>;

  TDriveListAction = (dlaNone, dlaMove, dlaPick, dlaCancel);
  TDriveListStep = record
    Action: TDriveListAction;
    Index: Integer;
  end;

const
  DriveListComputerAsset = 'computer.png';
  DriveListDocumentsAsset = 'documents.png';

function BuildDriveList(const AItems: TArray<TDriveItem>;
  const ALanguage: IUiLanguage = nil): TDriveListEntries;
function DriveListEntryMatchesPath(const AEntry: TDriveListEntry;
  const APath: string): Boolean;
function DriveListTargetPath(const AEntry: TDriveListEntry;
  const AOppositePath: string; AGoToRoot: Boolean): string;
function DriveListInitialIndex(const AEntries: TDriveListEntries;
  const ATargetPath, AOppositePath: string): Integer;

function DriveLetterIndex(const AEntries: TDriveListEntries; AKey: Word; AChar: Char): Integer;
{ What a key without Ctrl and Alt does in the list with the cursor on ACurrent. }
function DriveListKeyStep(const AEntries: TDriveListEntries; ACurrent, APageSize: Integer;
  AKey: Word; AChar: Char): TDriveListStep;

implementation

uses
  System.Math,
  System.UITypes;

function DriveLetterIndex(const AEntries: TDriveListEntries; AKey: Word; AChar: Char): Integer;
const
  RussianKeys: string = #$424#$418#$421#$412#$423#$410#$41f#$420#$428#$41e#$41b#$414#$42c +
    #$422#$429#$417#$419#$41a#$42b#$415#$413#$41c#$426#$427#$41d#$42f;
var
  Letter: string;
  Index: Integer;
begin
  if (AKey >= Ord('A')) and (AKey <= Ord('Z')) then
    Letter := Char(AKey)
  else
  begin
    Letter := string(AChar).ToUpper;
    Index := Pos(Letter, RussianKeys);
    if Index > 0 then
      Letter := Char(Ord('A') + Index - 1);
  end;
  Result := -1;
  for Index := 0 to High(AEntries) do
    if (AEntries[Index].Kind = dlkDrive) and (Length(AEntries[Index].Path) >= 2) and
      (AEntries[Index].Path[2] = ':') and SameText(AEntries[Index].Key, Letter) then
      Exit(Index);
end;

function DriveListKeyStep(const AEntries: TDriveListEntries; ACurrent, APageSize: Integer;
  AKey: Word; AChar: Char): TDriveListStep;
type
  TCursorMove = record
    Key: Word;
    Rows, Pages, Lists: Integer;
  end;
const
  Moves: array[0..5] of TCursorMove = (
    (Key: vkUp; Rows: -1), (Key: vkDown; Rows: 1),
    (Key: vkPrior; Pages: -1), (Key: vkNext; Pages: 1),
    (Key: vkHome; Lists: -1), (Key: vkEnd; Lists: 1));
var
  Move: TCursorMove;
begin
  Result.Action := dlaNone;
  Result.Index := ACurrent;
  if AKey = vkEscape then
    Result.Action := dlaCancel
  else if AKey = vkReturn then
    Result.Action := dlaPick
  else
  begin
    for Move in Moves do
      if (Move.Key = AKey) and (Length(AEntries) > 0) then
      begin
        Result.Action := dlaMove;
        Result.Index := EnsureRange(ACurrent + Move.Rows + Move.Pages * Max(1, APageSize) +
          Move.Lists * Integer(Length(AEntries)), 0, Integer(High(AEntries)));
        Exit;
      end;
    Result.Index := DriveLetterIndex(AEntries, AKey, AChar);
    if Result.Index >= 0 then
      Result.Action := dlaPick
    else
      Result.Index := ACurrent;
  end;
end;

function EntryForDrive(const AItem: TDriveItem): TDriveListEntry;
begin
  Result := Default(TDriveListEntry);
  Result.Kind := dlkDrive;
  Result.Path := AItem.Path;
  Result.RemoteName := AItem.RemoteName;
  Result.IsNetwork := AItem.IsNetwork;
  Result.IconStock := AItem.IconStock;
  Result.IconAsset := DriveIconAssetName(AItem.IconKind);
  if AItem.Path.StartsWith('wfx:', True) then
  begin
    Result.Key := '>';
    Result.Title := AItem.Title;
    Exit;
  end;
  if (Length(AItem.Path) >= 2) and (AItem.Path[2] = ':') then
  begin
    Result.Key := LowerCase(AItem.Path[1]);
    if AItem.IsNetwork then
    begin
      if AItem.RemoteName <> '' then
        Result.Title := AItem.RemoteName
      else if AItem.LabelText <> '' then
        Result.Title := AItem.LabelText
      else
        Result.Title := AItem.Path;
    end
    else
      Result.Title := AItem.LabelText;
    Exit;
  end;
  Result.Key := '>';
  Result.Title := AItem.Title;
end;

function SpecialEntry(const AKind: TDriveListEntryKind; const AKey,
  ATitle, AIconAsset: string; const AIsNetwork: Boolean): TDriveListEntry;
begin
  Result := Default(TDriveListEntry);
  Result.Kind := AKind;
  Result.Key := AKey;
  Result.Title := ATitle;
  Result.IconAsset := AIconAsset;
  Result.IsNetwork := AIsNetwork;
  if AIsNetwork then
    Result.IconStock := 9;
end;

function BuildDriveList(const AItems: TArray<TDriveItem>;
  const ALanguage: IUiLanguage): TDriveListEntries;
var
  Item: TDriveItem;
begin
  Result := nil;
  for Item in AItems do
  begin
    // The last drive-bar button is the network root; the compact list exposes
    // it as the trailing '\' entry together with the other special places.
    if Item.IsNetworkRoot then
      Continue;
    Result := Result + [EntryForDrive(Item)];
  end;
  Result := Result + [SpecialEntry(dlkComputer, '+',
    UiText(ALanguage, 'drive.list.computer', 'My Computer'),
    DriveListComputerAsset, False)];
  Result := Result + [SpecialEntry(dlkDocuments, '-',
    UiText(ALanguage, 'drive.list.documents', 'My Documents'),
    DriveListDocumentsAsset, False)];
  Result := Result + [SpecialEntry(dlkNetwork, '\',
    UiText(ALanguage, 'drive.list.network', 'Network / FS plugins'),
    DriveIconAssetName(dikNetwork), True)];
end;

function DriveListEntryMatchesPath(const AEntry: TDriveListEntry;
  const APath: string): Boolean;
var
  Item: TDriveItem;
begin
  Result := False;
  if AEntry.Kind <> dlkDrive then
    Exit;
  Item := Default(TDriveItem);
  Item.Path := AEntry.Path;
  Item.RemoteName := AEntry.RemoteName;
  Item.IsNetwork := AEntry.IsNetwork;
  Result := DriveItemMatchesPath(Item, APath);
end;

function DriveListInitialIndex(const AEntries: TDriveListEntries;
  const ATargetPath, AOppositePath: string): Integer;
var
  Index: Integer;
begin
  for Index := 0 to High(AEntries) do
    if DriveListEntryMatchesPath(AEntries[Index], AOppositePath) then
      Exit(Index);
  for Index := 0 to High(AEntries) do
    if DriveListEntryMatchesPath(AEntries[Index], ATargetPath) then
      Exit(Index);
  if Length(AEntries) > 0 then
    Result := 0
  else
    Result := -1;
end;

function DriveListTargetPath(const AEntry: TDriveListEntry;
  const AOppositePath: string; AGoToRoot: Boolean): string;
begin
  Result := '';
  if AEntry.Kind <> dlkDrive then
    Exit;
  if (not AGoToRoot) and (AOppositePath <> '') and
    DriveListEntryMatchesPath(AEntry, AOppositePath) then
    Result := AOppositePath
  else
    Result := AEntry.Path;
end;

end.
