unit FF2P.Presentation.FileView;

interface

uses
  System.SysUtils,
  System.Types,
  System.Character,
  System.Masks,
  System.Generics.Collections,
  System.Generics.Defaults,
  FF2P.Core.FilePorts,
  FF2P.Presentation.Language;

type
  TFileSort = (fsName, fsExtension, fsSize, fsModified, fsUnsorted);
  TFileColumn = fsName..fsModified;
  TFileColumnWidths = array[TFileColumn] of Integer;
  TDetailColumn = (dcExtension, dcSize, dcModified);
  TDetailColumns = set of TDetailColumn;
  TRowColorScope = (rcAll, rcFiles, rcFolders);
  TRowColorRule = record
    Scope: TRowColorScope;
    NameMask, Path: string;
    Background: Cardinal;
  end;

  TFileRowIcon = (riNone, riFile, riFolder, riFolderGeneric, riGeneric);

  TFileIconMode = (fimAll, fimPrograms, fimStandard);

  TFileSortKey = record
    Column: TFileSort;
    Reverse: Boolean;
  end;

  TFilePanelAppearance = record
    RowHeight, ColumnsPaddingTop, ColumnsPaddingBottom: Integer;
    MarkColor, CursorColor: Cardinal;
    CursorInactiveColor: Cardinal;
    CursorBorderColor: Cardinal;
    CursorInactiveBorderColor: Cardinal;
    CursorBorderWidth: Integer;
    SelectedTextColor: Cardinal;
    SelectedTextBold: Boolean;
    HeaderActiveColor: Cardinal;
    BackgroundColor, AlternateBackgroundColor: Cardinal;
    TextColor, CursorTextColor, HeaderTextColor, StatusTextColor: Cardinal;
    InverseCursor, InverseSelection, UseSystemCursor: Boolean;
    DarkTheme: Boolean;
  end;

  TFileDateFormat = (fdfDayMonthYear, fdfYearMonthDay, fdfMonthDayYear);
  TFileTimeFormat = (ftf24Hour, ftf12Hour);
  TFileSeparator = (fssSpace, fssComma, fssNone);
  TFileDecimalSeparator = (fdsDot, fdsComma);
  TFileSizeMode = (fsmKilo, fsmBytes, fsmAuto);

  TFileFormatSettings = record
    DateOrder: TFileDateFormat;
    TimeFormat: TFileTimeFormat;
    ThousandSeparator: TFileSeparator;
    DecimalSeparator: TFileDecimalSeparator;
    PanelSize: TFileSizeMode;
    StatusSize: TFileSizeMode;
    AlignValues: Boolean;
    ColumnSeparators: Boolean;
  end;

  TFileViewSettings = record
    Sort: TFileSort;
    Reverse: Boolean;
    SecondarySort: TArray<TFileSortKey>;
    Pattern: string;
    Detailed: Boolean;
    DirectoriesFirst: Boolean;
    Hidden: TDetailColumns;
    HideFileIcons, HideFolderIcons, HideDriveIcons: Boolean;
    ShowIconOverlays: Boolean;
    IconSize: Integer;
    SpecialFolderIcons: Boolean;
    HideNetworkIcons: Boolean;
    IconMode: TFileIconMode;
    ShowHidden, ShowSystem, IgnoreEnabled: Boolean;
    IgnoreMasks: TArray<string>;
    RowColors: TArray<TRowColorRule>;
  end;

  TFileDetailRow = record
    Name, Extension, SizeText, ModifiedText: string;
    Icon: TFileRowIcon;
    Background: Cardinal;
    Warning: Boolean;
    IsFolder: Boolean;
  end;

  IFileViewStore = interface
    function Load(const AId: string): TFileViewSettings;
    procedure Save(const AId: string; const ASettings: TFileViewSettings);
  end;

  IFileMaskHistory = interface
    function Masks: TArray<string>;
    procedure Remember(const AMask: string);
  end;

  IFileColumnWidthStore = interface
    function LoadWidths(const ASkin, APanel: string): TFileColumnWidths;
    procedure SaveWidth(const ASkin, APanel: string; AColumn: TFileColumn; AWidth: Integer);
  end;

  IFileColumnWidthView = interface
    procedure ShowColumnWidth(AColumn: TFileColumn; AWidth: Integer);
  end;

  TFileColumnWidthPresenter = class
  private
    FView: IFileColumnWidthView;
    FStore: IFileColumnWidthStore;
    FSkin, FPanel: string;
    FWidths: TFileColumnWidths;
  public
    constructor Create(const AView: IFileColumnWidthView; const AStore: IFileColumnWidthStore;
      const ASkin, APanel: string);
    procedure Restore;
    procedure ChangeWidth(AColumn: TFileColumn; AWidth: Single);
  end;

  IFileSummaryView = interface
    procedure ShowSummary(const AText: string);
  end;

  IFileDetailsView = interface
    procedure ShowViewSettings(const ASettings: TFileViewSettings);
    procedure ShowDetails(const ARows: TArray<TFileDetailRow>);
  end;

function RememberFileMask(const AHistory: TArray<string>; const AMask: string; ALimit: Integer = 25): TArray<string>;
procedure FileHeaderTextBounds(const ABounds: TRectF; ASorted: Boolean;
  out ACaption, AIndicator: TRectF);
function DefaultFilePanelAppearance: TFilePanelAppearance;
function DarkFilePanelAppearance: TFilePanelAppearance;
function DarkFilePanelAppearanceFor(const ASettings: TFilePanelAppearance): TFilePanelAppearance;
function HexColorText(AColor: Cardinal): string;
function TryParseHexColor(const AText: string; out AColor: Cardinal): Boolean;
function FileRowBackground(ABase: Cardinal; AMarked, ACursor: Boolean;
  const AAppearance: TFilePanelAppearance): Cardinal;
function DimmedCursorColor(ACursor, ABackground: Cardinal;
  ADimPercent: Integer = 70): Cardinal;
function CursorBackgroundColor(const AAppearance: TFilePanelAppearance;
  ABackground: Cardinal; AInactive: Boolean): Cardinal;
function FileSortDirection(const ASettings: TFileViewSettings; AColumn: TFileSort;
  out AReverse: Boolean): Boolean;
function DefaultFileSortReverse(AColumn: TFileSort): Boolean;
function CompareFileNames(const ALeft, ARight: string): Integer;
function ChangeFileSort(const ASettings: TFileViewSettings; AColumn: TFileSort;
  AAdditive: Boolean): TFileViewSettings;
function DefaultFileViewSettings: TFileViewSettings;
function ChangeShowHiddenFiles(const ASettings: TFileViewSettings): TFileViewSettings;
function ChangeShowSystemFiles(const ASettings: TFileViewSettings): TFileViewSettings;
function ChangeShowHiddenSystemFiles(const ASettings: TFileViewSettings): TFileViewSettings;
function ChangeIgnoreListEnabled(const ASettings: TFileViewSettings): TFileViewSettings;
function ParseIgnoreMasks(const AText: string): TArray<string>;
function ChangeIgnoreMasks(const ASettings: TFileViewSettings; const AText: string): TFileViewSettings;
function SetFileVisibility(const ASettings: TFileViewSettings;
  AShowHidden, AShowSystem, AIgnoreEnabled: Boolean;
  const AIgnoreText: string): TFileViewSettings;
function IgnoreMasksText(const ASettings: TFileViewSettings): string;
function IgnoreMaskForPath(const APath: string; AWithPath: Boolean): string;
function AppendIgnoreMaskText(const AText, AMask: string): string;
function VisibleEntries(const AEntries: TArray<TFileEntry>;
  const ASettings: TFileViewSettings; const ARevealPath: string = ''): TArray<TFileEntry>;
function FileSizeText(ASize: Int64): string; overload;
function FileSizeText(ASize: Int64; const AFormat: TFileFormatSettings): string; overload;
function FileSizeUnitText(ASize: Int64): string; overload;
function FileSizeUnitText(ASize: Int64; const AFormat: TFileFormatSettings): string; overload;
function FileSummaryText(const AEntries: TArray<TFileEntry>;
  const AMarks: TArray<Boolean>): string; overload;
function FileSummaryText(const AEntries: TArray<TFileEntry>; const AMarks: TArray<Boolean>;
  const AFormat: TFileFormatSettings; const ALanguage: IUiLanguage = nil): string; overload;
function DefaultFileFormatSettings: TFileFormatSettings;
function SameFileFormatSettings(const ALeft, ARight: TFileFormatSettings): Boolean;
function FileFormatDateText(const AValue: TDateTime; const AFormat: TFileFormatSettings): string;
function FileDisplayName(const AEntry: TFileEntry): string;
procedure ValidateRowColors(const ARules: TArray<TRowColorRule>);
function SameRowColors(const ALeft, ARight: TArray<TRowColorRule>): Boolean;
function FileRowIcon(const AEntry: TFileEntry; const ASettings: TFileViewSettings): TFileRowIcon;
function IsPerFileIconExtension(const AExtension: string): Boolean;
function FileDetail(const AEntry: TFileEntry;
  const ARules: TArray<TRowColorRule> = nil): TFileDetailRow; overload;
function FileDetail(const AEntry: TFileEntry; const ARules: TArray<TRowColorRule>;
  const AFormat: TFileFormatSettings; const ALanguage: IUiLanguage = nil): TFileDetailRow; overload;
function FileDetailValueAlignsTrailing(const AColumn: TFileColumn;
  AAlignValues: Boolean): Boolean;
function FileDetailHeaderAlignsTrailing(const AColumn: TFileColumn): Boolean;
function FileDetailHeaderAlignsCenter(const AColumn: TFileColumn): Boolean;
function FileDetailValueBounds(const ABounds: TRectF; const AColumn: TFileColumn;
  AAlignValues: Boolean): TRectF;
function FileDetailLines(const AEntries: TArray<TFileEntry>;
  const AHeader: TArray<string>; const ALanguage: IUiLanguage = nil): TArray<string>;

implementation

uses
  System.DateUtils,
  System.Math,
  FF2P.Core.FileSelection;

const
  MaxFileColumnWidth = 32767;
  FileDetailValueRightPadding = 8;

constructor TFileColumnWidthPresenter.Create(const AView: IFileColumnWidthView;
  const AStore: IFileColumnWidthStore; const ASkin, APanel: string);
begin
  inherited Create;
  FView := AView;
  FStore := AStore;
  FSkin := ASkin;
  FPanel := APanel;
end;

procedure TFileColumnWidthPresenter.Restore;
var
  Column: TFileColumn;
begin
  FWidths := FStore.LoadWidths(FSkin, FPanel);
  for Column := Low(TFileColumn) to High(TFileColumn) do
    if (FWidths[Column] > 0) and (FWidths[Column] <= MaxFileColumnWidth) then
      FView.ShowColumnWidth(Column, FWidths[Column]);
end;

procedure TFileColumnWidthPresenter.ChangeWidth(AColumn: TFileColumn; AWidth: Single);
var
  Width: Integer;
begin
  if (AWidth < 1) or (AWidth > MaxFileColumnWidth) then
    Exit;
  Width := Round(AWidth);
  if FWidths[AColumn] = Width then
    Exit;
  FStore.SaveWidth(FSkin, FPanel, AColumn, Width);
  FWidths[AColumn] := Width;
end;

function RememberFileMask(const AHistory: TArray<string>; const AMask: string; ALimit: Integer): TArray<string>;
var
  Mask, Previous: string;
begin
  Mask := AMask.Trim;
  if Mask = '' then
    Exit(Copy(AHistory));
  Result := [Mask];
  for Previous in AHistory do
  begin
    if Length(Result) >= ALimit then
      Break;
    if not SameText(Previous, Mask) then
      Result := Result + [Previous];
  end;
end;

procedure FileHeaderTextBounds(const ABounds: TRectF; ASorted: Boolean;
  out ACaption, AIndicator: TRectF);
begin
  AIndicator := ABounds;
  AIndicator.Inflate(-4, 0);
  ACaption := AIndicator;
  if ASorted then
    ACaption.Right := ACaption.Right - 12;
end;

function DefaultFilePanelAppearance: TFilePanelAppearance;
begin
  Result.RowHeight := 19;
  Result.ColumnsPaddingTop := 1;
  Result.ColumnsPaddingBottom := 1;
  Result.MarkColor := $FFD8EBFF;
  Result.CursorColor := $FF9BCDF7;
  Result.CursorInactiveColor := $FFD6E8FA;
  Result.CursorBorderColor := $FFB9D2EE;
  Result.CursorInactiveBorderColor := $FFB9D2EE;
  Result.CursorBorderWidth := 1;
  Result.SelectedTextColor := $FFFF0000;
  Result.SelectedTextBold := True;
  Result.HeaderActiveColor := $FFB9D2EE;
  Result.BackgroundColor := $FFFFFFFF;
  Result.AlternateBackgroundColor := $FFF4F7FC;
  Result.TextColor := $FF000000;
  Result.CursorTextColor := $FF000000;
  Result.HeaderTextColor := $FF1F2D48;
  Result.StatusTextColor := $FF000000;
  Result.InverseCursor := True;
  Result.InverseSelection := True;
  Result.UseSystemCursor := False;
  Result.DarkTheme := False;
end;

function DarkFilePanelAppearance: TFilePanelAppearance;
begin
  Result := DefaultFilePanelAppearance;
  Result.DarkTheme := True;
  Result.MarkColor := $FF31415A;
  Result.CursorColor := $FF2B5A9E;
  Result.CursorInactiveColor := $FF26364A;
  Result.CursorBorderColor := $FF4B6A8A;
  Result.CursorInactiveBorderColor := $FF3A4A5E;
  Result.HeaderActiveColor := $FF334155;
  Result.BackgroundColor := $FF1E2430;
  Result.AlternateBackgroundColor := $FF252D3B;
  Result.TextColor := $FFE6EDF7;
  Result.CursorTextColor := $FFFFFFFF;
  Result.HeaderTextColor := $FFE6EDF7;
  Result.StatusTextColor := $FFE6EDF7;
  Result.SelectedTextColor := $FFFFC857;
end;

function DarkFilePanelAppearanceFor(const ASettings: TFilePanelAppearance): TFilePanelAppearance;
var
  Dark: TFilePanelAppearance;
begin
  Dark := DarkFilePanelAppearance;
  Result := ASettings;
  Result.MarkColor := Dark.MarkColor;
  Result.CursorColor := Dark.CursorColor;
  Result.CursorInactiveColor := Dark.CursorInactiveColor;
  Result.CursorBorderColor := Dark.CursorBorderColor;
  Result.CursorInactiveBorderColor := Dark.CursorInactiveBorderColor;
  Result.HeaderActiveColor := Dark.HeaderActiveColor;
  Result.BackgroundColor := Dark.BackgroundColor;
  Result.AlternateBackgroundColor := Dark.AlternateBackgroundColor;
  Result.TextColor := Dark.TextColor;
  Result.CursorTextColor := Dark.CursorTextColor;
  Result.HeaderTextColor := Dark.HeaderTextColor;
  Result.StatusTextColor := Dark.StatusTextColor;
  Result.SelectedTextColor := Dark.SelectedTextColor;
  Result.DarkTheme := True;
end;

function HexColorText(AColor: Cardinal): string;
begin
  Result := '#' + IntToHex(AColor, 8);
end;

function TryParseHexColor(const AText: string; out AColor: Cardinal): Boolean;
var
  Text: string;
begin
  AColor := 0;
  Text := Trim(AText);
  if (Text <> '') and (Text[1] = '#') then
    Delete(Text, 1, 1);
  if Length(Text) = 6 then
    Text := 'FF' + Text;
  Result := (Length(Text) = 8) and TryStrToUInt('$' + Text, AColor);
end;

function FileRowBackground(ABase: Cardinal; AMarked, ACursor: Boolean;
  const AAppearance: TFilePanelAppearance): Cardinal;
begin
  if ACursor and AAppearance.InverseCursor then
    Exit(AAppearance.CursorColor);
  if AMarked and AAppearance.InverseSelection then
    Exit(AAppearance.MarkColor);
  Result := ABase;
end;

function BlendColorChannel(AFrom, ATo, AToPercent: Integer): Integer;
begin
  Result := AFrom + Round((ATo - AFrom) * AToPercent / 100);
end;

function DimmedCursorColor(ACursor, ABackground: Cardinal;
  ADimPercent: Integer): Cardinal;
var
  DimPercent: Integer;
begin
  if ADimPercent < 0 then
    DimPercent := 0
  else if ADimPercent > 100 then
    DimPercent := 100
  else
    DimPercent := ADimPercent;
  Result := (ACursor and $FF000000) or
    (Cardinal(BlendColorChannel((ACursor shr 16) and $FF,
      (ABackground shr 16) and $FF, DimPercent)) shl 16) or
    (Cardinal(BlendColorChannel((ACursor shr 8) and $FF,
      (ABackground shr 8) and $FF, DimPercent)) shl 8) or
    Cardinal(BlendColorChannel(ACursor and $FF, ABackground and $FF, DimPercent));
end;

function CursorBackgroundColor(const AAppearance: TFilePanelAppearance;
  ABackground: Cardinal; AInactive: Boolean): Cardinal;
begin
  if not AInactive then
    Exit(AAppearance.CursorColor);
  if AAppearance.CursorInactiveColor <> 0 then
    Exit(AAppearance.CursorInactiveColor);
  Result := DimmedCursorColor(AAppearance.CursorColor, ABackground);
end;

function FileSortDirection(const ASettings: TFileViewSettings; AColumn: TFileSort;
  out AReverse: Boolean): Boolean;
var
  Key: TFileSortKey;
begin
  AReverse := False;
  if AColumn = ASettings.Sort then
  begin
    AReverse := ASettings.Reverse;
    Exit(True);
  end;
  for Key in ASettings.SecondarySort do
    if Key.Column = AColumn then
    begin
      AReverse := Key.Reverse;
      Exit(True);
    end;
  Result := False;
end;

function DefaultFileSortReverse(AColumn: TFileSort): Boolean;
begin
  Result := AColumn = fsModified;
end;

function CompareFileNames(const ALeft, ARight: string): Integer;
var
  I, J, LA, LB, Start1, Start2, S1, S2, Len1, Len2, K: Integer;
  C1, C2, L1, L2: Char;
  Digit1, Digit2: Boolean;
begin
  LA := Length(ALeft);
  LB := Length(ARight);
  I := 1;
  J := 1;
  while (I <= LA) and (J <= LB) do
  begin
    C1 := ALeft[I];
    C2 := ARight[J];
    Digit1 := (C1 >= '0') and (C1 <= '9');
    Digit2 := (C2 >= '0') and (C2 <= '9');
    if Digit1 and Digit2 then
    begin
      Start1 := I;
      while (I <= LA) and (ALeft[I] >= '0') and (ALeft[I] <= '9') do
        Inc(I);
      Start2 := J;
      while (J <= LB) and (ARight[J] >= '0') and (ARight[J] <= '9') do
        Inc(J);
      S1 := Start1;
      while (S1 < I) and (ALeft[S1] = '0') do
        Inc(S1);
      S2 := Start2;
      while (S2 < J) and (ARight[S2] = '0') do
        Inc(S2);
      Len1 := I - S1;
      Len2 := J - S2;
      if Len1 <> Len2 then
        Exit(Ord(Len1 > Len2) - Ord(Len1 < Len2));
      for K := 0 to Len1 - 1 do
        if ALeft[S1 + K] <> ARight[S2 + K] then
          Exit(Ord(ALeft[S1 + K] > ARight[S2 + K]) -
            Ord(ALeft[S1 + K] < ARight[S2 + K]));
      if (S1 - Start1) <> (S2 - Start2) then
        Exit(Ord((S1 - Start1) > (S2 - Start2)) -
          Ord((S1 - Start1) < (S2 - Start2)));
      Continue;
    end;
    if TCharacter.IsLetter(C1) <> TCharacter.IsLetter(C2) then
    begin
      if TCharacter.IsLetter(C1) then
        Exit(1)
      else
        Exit(-1);
    end;
    if TCharacter.IsLetter(C1) then
    begin
      L1 := TCharacter.ToLower(C1);
      L2 := TCharacter.ToLower(C2);
    end
    else
    begin
      L1 := C1;
      L2 := C2;
    end;
    if L1 <> L2 then
      Exit(Ord(L1 > L2) - Ord(L1 < L2));
    Inc(I);
    Inc(J);
  end;
  if (I > LA) and (J > LB) then
    Result := CompareStr(ALeft, ARight)
  else if I > LA then
    Result := -1
  else
    Result := 1;
end;

function ChangeFileSort(const ASettings: TFileViewSettings; AColumn: TFileSort;
  AAdditive: Boolean): TFileViewSettings;
var
  Index: Integer;
  Key: TFileSortKey;
begin
  Result := ASettings;
  if not AAdditive or (ASettings.Sort = fsUnsorted) then
  begin
    Result.Sort := AColumn;
    if AColumn = ASettings.Sort then
      Result.Reverse := not ASettings.Reverse
    else
      Result.Reverse := DefaultFileSortReverse(AColumn);
    Result.SecondarySort := nil;
    Exit;
  end;
  if AColumn = ASettings.Sort then
  begin
    Result.Reverse := not ASettings.Reverse;
    Exit;
  end;
  Result.SecondarySort := Copy(ASettings.SecondarySort);
  for Index := 0 to High(Result.SecondarySort) do
    if Result.SecondarySort[Index].Column = AColumn then
    begin
      Result.SecondarySort[Index].Reverse := not Result.SecondarySort[Index].Reverse;
      Exit;
    end;
  Key.Column := AColumn;
  Key.Reverse := DefaultFileSortReverse(AColumn);
  Result.SecondarySort := Result.SecondarySort + [Key];
end;

function DefaultFileViewSettings: TFileViewSettings;
begin
  Result := Default(TFileViewSettings);
  Result.Detailed := True;
  Result.DirectoriesFirst := True;
  Result.IgnoreEnabled := True;
  Result.IconMode := fimAll;
  Result.ShowIconOverlays := True;
  Result.IconSize := 16;
  Result.SpecialFolderIcons := True;
end;

function ChangeShowHiddenFiles(const ASettings: TFileViewSettings): TFileViewSettings;
begin
  Result := ASettings;
  Result.ShowHidden := not Result.ShowHidden;
end;

function ChangeShowSystemFiles(const ASettings: TFileViewSettings): TFileViewSettings;
begin
  Result := ASettings;
  Result.ShowSystem := not Result.ShowSystem;
end;

function ChangeShowHiddenSystemFiles(const ASettings: TFileViewSettings): TFileViewSettings;
begin
  Result := ASettings;
  if Result.ShowHidden and Result.ShowSystem then
  begin
    Result.ShowHidden := False;
    Result.ShowSystem := False;
  end
  else
  begin
    Result.ShowHidden := True;
    Result.ShowSystem := True;
  end;
end;

function ChangeIgnoreListEnabled(const ASettings: TFileViewSettings): TFileViewSettings;
begin
  Result := ASettings;
  Result.IgnoreEnabled := not Result.IgnoreEnabled;
end;

function ParseIgnoreMasks(const AText: string): TArray<string>;
var
  Part: string;
  Mask: string;
begin
  Result := nil;
  for Part in AText.Split([';', #13, #10]) do
  begin
    Mask := Part.Trim;
    if Mask = '*.*' then
      Mask := '*';
    if Mask <> '' then
      Result := Result + [Mask];
  end;
end;

function ChangeIgnoreMasks(const ASettings: TFileViewSettings;
  const AText: string): TFileViewSettings;
begin
  Result := ASettings;
  Result.IgnoreMasks := ParseIgnoreMasks(AText);
end;

function SetFileVisibility(const ASettings: TFileViewSettings;
  AShowHidden, AShowSystem, AIgnoreEnabled: Boolean;
  const AIgnoreText: string): TFileViewSettings;
begin
  Result := ASettings;
  Result.ShowHidden := AShowHidden;
  Result.ShowSystem := AShowSystem;
  Result.IgnoreEnabled := AIgnoreEnabled;
  Result.IgnoreMasks := ParseIgnoreMasks(AIgnoreText);
end;

function IgnoreMasksText(const ASettings: TFileViewSettings): string;
begin
  Result := string.Join('; ', ASettings.IgnoreMasks);
end;

function IgnoreMaskForPath(const APath: string; AWithPath: Boolean): string;
var
  Entry: string;
begin
  Entry := ExcludeTrailingPathDelimiter(APath.Trim);
  if not AWithPath then
    Entry := ExtractFileName(Entry);
  if Entry = '' then
    Entry := APath.Trim;
  Result := Entry;
end;

function AppendIgnoreMaskText(const AText, AMask: string): string;
var
  Existing: string;
begin
  Result := AText;
  if AMask = '' then
    Exit;
  for Existing in ParseIgnoreMasks(AText) do
    if SameText(Existing, AMask) then
      Exit;
  if Result.Trim = '' then
    Result := AMask
  else
    Result := Result.Trim + '; ' + AMask;
end;

function EntryVisibleInView(const AEntry: TFileEntry;
  const ASettings: TFileViewSettings): Boolean;
begin
  Result := not (((fatHidden in AEntry.Attributes) and not ASettings.ShowHidden) or
    ((fatSystem in AEntry.Attributes) and not ASettings.ShowSystem));
end;

function CompareName(const A, B: TFileEntry): Integer;
begin
  if (A.RelativePath <> '') or (B.RelativePath <> '') then
    Result := CompareFileNames(FileDisplayName(A), FileDisplayName(B))
  else
    Result := CompareFileNames(A.Name, B.Name);
end;

function CompareExtension(const A, B: TFileEntry): Integer;
begin
  Result := CompareText(ExtractFileExt(A.Name), ExtractFileExt(B.Name));
end;

function CompareSize(const A, B: TFileEntry): Integer;
begin
  Result := Ord(A.SizeBytes > B.SizeBytes) - Ord(A.SizeBytes < B.SizeBytes);
end;

function CompareModified(const A, B: TFileEntry): Integer;
begin
  Result := Ord(A.ModifiedAt > B.ModifiedAt) - Ord(A.ModifiedAt < B.ModifiedAt);
end;

type
  TEntryComparator = function(const A, B: TFileEntry): Integer;

function MatchesFileMasks(const AMasks: TObjectList<TMask>; const AName: string): Boolean;
var
  Mask: TMask;
begin
  for Mask in AMasks do
    if Mask.Matches(AName) then
      Exit(True);
  Result := AMasks.Count = 0;
end;


function VisibleEntries(const AEntries: TArray<TFileEntry>;
  const ASettings: TFileViewSettings; const ARevealPath: string): TArray<TFileEntry>;
const
  Comparators: array[TFileSort] of TEntryComparator =
    (CompareName, CompareExtension, CompareSize, CompareModified, nil);
var
  Entries: TList<TFileEntry>;
  Masks, IgnoreMasks: TObjectList<TMask>;
  Item: TFileEntry;
  Compare: TEntryComparator;
  Direction, L, R: Integer;
  Secondary: TArray<TFileSortKey>;
  Pattern: string;
begin
  Entries := TList<TFileEntry>.Create;
  try
    Masks := TObjectList<TMask>.Create;
    IgnoreMasks := TObjectList<TMask>.Create;
    try
      for Pattern in MaskPatterns(ASettings.Pattern) do
        Masks.Add(TMask.Create(Pattern));
      if ASettings.IgnoreEnabled then
        for Pattern in ASettings.IgnoreMasks do
          if Pattern <> '' then
            IgnoreMasks.Add(TMask.Create(Pattern));
      for Item in AEntries do
      begin
        if (ARevealPath <> '') and (Item.Location.Path = ARevealPath) then
        begin
          Entries.Add(Item);
          Continue;
        end;
        if not EntryVisibleInView(Item, ASettings) then
          Continue;
        if (IgnoreMasks.Count > 0) and
          (MatchesFileMasks(IgnoreMasks, Item.Name) or
          ((Item.Location.Path <> '') and
            MatchesFileMasks(IgnoreMasks, Item.Location.Path)) or
          ((Item.RelativePath <> '') and
            MatchesFileMasks(IgnoreMasks, Item.RelativePath))) then
          Continue;
        if MatchesFileMasks(Masks, Item.Name) then
          Entries.Add(Item);
      end;
    finally
      IgnoreMasks.Free;
      Masks.Free;
    end;
    Compare := Comparators[ASettings.Sort];
    Secondary := ASettings.SecondarySort;
    Direction := 1 - 2 * Ord(ASettings.Reverse);
    if Assigned(Compare) then
      Entries.Sort(TComparer<TFileEntry>.Construct(
        function(const A, B: TFileEntry): Integer
        var
          Key: TFileSortKey;
        begin
          if ASettings.DirectoriesFirst then
          begin
            Result := Ord(B.IsDirectory) - Ord(A.IsDirectory);
            if Result <> 0 then
              Exit;
          end;
          Result := Compare(A, B) * Direction;
          if Result <> 0 then
            Exit;
          for Key in Secondary do
          begin
            Result := Comparators[Key.Column](A, B) * (1 - 2 * Ord(Key.Reverse));
            if Result <> 0 then
              Exit;
          end;
          if Result = 0 then
            Result := CompareName(A, B);
          if Result = 0 then
            Result := CompareStr(A.Location.Path, B.Location.Path);
          Result := Result * Direction;
        end));
    Result := Entries.ToArray;
    if not Assigned(Compare) and ASettings.Reverse then
      for L := 0 to Length(Result) div 2 - 1 do
      begin
        R := High(Result) - L;
        Item := Result[L];
        Result[L] := Result[R];
        Result[R] := Item;
      end;
  finally
    Entries.Free;
  end;
end;

function DefaultFileFormatSettings: TFileFormatSettings;
begin
  Result.DateOrder := fdfDayMonthYear;
  Result.TimeFormat := ftf24Hour;
  Result.ThousandSeparator := fssSpace;
  Result.DecimalSeparator := fdsDot;
  Result.PanelSize := fsmBytes;
  Result.StatusSize := fsmKilo;
  Result.AlignValues := False;
  Result.ColumnSeparators := False;
end;

function SameFileFormatSettings(const ALeft, ARight: TFileFormatSettings): Boolean;
begin
  Result := (ALeft.DateOrder = ARight.DateOrder) and
    (ALeft.TimeFormat = ARight.TimeFormat) and
    (ALeft.ThousandSeparator = ARight.ThousandSeparator) and
    (ALeft.DecimalSeparator = ARight.DecimalSeparator) and
    (ALeft.PanelSize = ARight.PanelSize) and
    (ALeft.StatusSize = ARight.StatusSize) and
    (ALeft.AlignValues = ARight.AlignValues) and
    (ALeft.ColumnSeparators = ARight.ColumnSeparators);
end;

function FileDetailValueAlignsTrailing(const AColumn: TFileColumn;
  AAlignValues: Boolean): Boolean;
begin
  Result := (AColumn = fsSize) or (AAlignValues and (AColumn <> fsName));
end;

function FileDetailHeaderAlignsTrailing(const AColumn: TFileColumn): Boolean;
begin
  Result := False;
end;

function FileDetailHeaderAlignsCenter(const AColumn: TFileColumn): Boolean;
begin
  Result := AColumn = fsSize;
end;

function FileDetailValueBounds(const ABounds: TRectF; const AColumn: TFileColumn;
  AAlignValues: Boolean): TRectF;
begin
  Result := ABounds;
  if FileDetailValueAlignsTrailing(AColumn, AAlignValues) then
    Result.Right := Max(Result.Left, Result.Right - FileDetailValueRightPadding);
end;

function ThousandSeparatorChar(const AFormat: TFileFormatSettings): Char;
begin
  case AFormat.ThousandSeparator of
    fssComma: Result := ',';
    fssNone: Result := #0;
  else
    Result := ' ';
  end;
end;

function DecimalSeparatorChar(const AFormat: TFileFormatSettings): Char;
begin
  if AFormat.DecimalSeparator = fdsComma then
    Result := ','
  else
    Result := '.';
end;

function IntegerSizeText(ASize: Int64; const AFormat: TFileFormatSettings): string;
var
  Text: string;
  Separator: Char;
  Index: Integer;
  Negative: Boolean;
begin
  Negative := ASize < 0;
  if Negative then
    ASize := -ASize;
  Text := IntToStr(ASize);
  Separator := ThousandSeparatorChar(AFormat);
  if Separator <> #0 then
  begin
    Index := Length(Text) - 2;
    while Index > 1 do
    begin
      Insert(Separator, Text, Index);
      Dec(Index, 3);
    end;
  end;
  if Negative then
    Result := '-' + Text
  else
    Result := Text;
end;

function FileSizeText(ASize: Int64): string; overload;
begin
  Result := FileSizeText(ASize, DefaultFileFormatSettings);
end;

function FileSizeText(ASize: Int64; const AFormat: TFileFormatSettings): string; overload;
begin
  case AFormat.PanelSize of
    fsmAuto: Result := FileSizeUnitText(ASize, AFormat);
    fsmKilo: Result := IntegerSizeText(ASize div 1024, AFormat) + ' KB';
  else
    Result := IntegerSizeText(ASize, AFormat);
  end;
end;

function FileSizeUnitText(ASize: Int64): string; overload;
begin
  Result := FileSizeUnitText(ASize, DefaultFileFormatSettings);
end;

function FileSizeUnitText(ASize: Int64; const AFormat: TFileFormatSettings): string; overload;
const
  Units: array[0..4] of string = ('B', 'KB', 'MB', 'GB', 'TB');
var
  Value: Double;
  Index: Integer;
  FormatSettings: TFormatSettings;
begin
  Value := ASize;
  Index := 0;
  while (Value >= 1024) and (Index < High(Units)) do
  begin
    Value := Value / 1024;
    Inc(Index);
  end;
  FormatSettings := TFormatSettings.Invariant;
  FormatSettings.DecimalSeparator := DecimalSeparatorChar(AFormat);
  if Index = 0 then
    Result := Format('%.0f %s', [Value, Units[Index]], FormatSettings)
  else
    Result := Format('%.2f %s', [Value, Units[Index]], FormatSettings);
end;

function FileFormatDateText(const AValue: TDateTime;
  const AFormat: TFileFormatSettings): string;
var
  Year, Month, Day, Hour, Minute, Second, Millisecond: Word;
  DateText, TimeText: string;
  Hour12: Integer;
begin
  DecodeDate(AValue, Year, Month, Day);
  DecodeTime(AValue, Hour, Minute, Second, Millisecond);
  case AFormat.DateOrder of
    fdfYearMonthDay: DateText := Format('%.4d-%.2d-%.2d', [Year, Month, Day]);
    fdfMonthDayYear: DateText := Format('%.2d/%.2d/%.4d', [Month, Day, Year]);
  else
    DateText := Format('%.2d.%.2d.%.4d', [Day, Month, Year]);
  end;
  if AFormat.TimeFormat = ftf12Hour then
  begin
    if Hour = 0 then
      Hour12 := 12
    else if Hour > 12 then
      Hour12 := Hour - 12
    else
      Hour12 := Hour;
    TimeText := Format('%.2d:%.2d', [Hour12, Minute]);
    if Hour < 12 then
      TimeText := TimeText + ' AM'
    else
      TimeText := TimeText + ' PM';
  end
  else
    TimeText := Format('%.2d:%.2d', [Hour, Minute]);
  Result := DateText + ' ' + TimeText;
end;

function StatusSizeText(ASize: Int64; const AFormat: TFileFormatSettings;
  const ALanguage: IUiLanguage): string;
begin
  case AFormat.StatusSize of
    fsmBytes: Result := IntegerSizeText(ASize, AFormat) + ' ' +
      UiText(ALanguage, 'files.unit.bytes', #$0411);
    fsmAuto: Result := FileSizeUnitText(ASize, AFormat);
  else
    Result := IntegerSizeText(ASize div 1024, AFormat) + ' ' +
      UiText(ALanguage, 'files.unit.kb', #$041A#$0431);
  end;
end;

function FileSummaryText(const AEntries: TArray<TFileEntry>;
  const AMarks: TArray<Boolean>): string; overload;
begin
  Result := FileSummaryText(AEntries, AMarks, DefaultFileFormatSettings);
end;

function FileSummaryText(const AEntries: TArray<TFileEntry>; const AMarks: TArray<Boolean>;
  const AFormat: TFileFormatSettings; const ALanguage: IUiLanguage): string; overload;
var
  Index, Files, Folders, MarkedFiles, MarkedFolders: Integer;
  Bytes, MarkedBytes: Int64;
  Marked: Boolean;
begin
  Files := 0;
  Folders := 0;
  MarkedFiles := 0;
  MarkedFolders := 0;
  Bytes := 0;
  MarkedBytes := 0;
  for Index := 0 to High(AEntries) do
  begin
    if AEntries[Index].Name = '..' then
      Continue;
    Marked := (Index < Length(AMarks)) and AMarks[Index];
    if AEntries[Index].IsDirectory then
    begin
      Inc(Folders);
      Inc(MarkedFolders, Ord(Marked));
    end
    else
    begin
      Inc(Files);
      Inc(MarkedFiles, Ord(Marked));
      Inc(Bytes, AEntries[Index].SizeBytes);
      if Marked then
        Inc(MarkedBytes, AEntries[Index].SizeBytes);
    end;
  end;
  Result := Format(UiText(ALanguage, 'files.summary',
    '%s '#$0438#$0437' %s, '#$0444#$0430#$0439#$043B#$043E#$0432': %d '#$0438#$0437' %d, '#$043F#$0430#$043F#$043E#$043A': %d '#$0438#$0437' %d'),
    [StatusSizeText(MarkedBytes, AFormat, ALanguage),
     StatusSizeText(Bytes, AFormat, ALanguage),
     MarkedFiles, Files, MarkedFolders, Folders]);
end;

function FileDisplayName(const AEntry: TFileEntry): string;
begin
  if AEntry.RelativePath <> '' then
    Result := AEntry.RelativePath
  else
    Result := AEntry.Name;
  if AEntry.IsDirectory and (AEntry.Name <> '..') then
    Result := Result + '/';
end;

procedure ValidateRowColors(const ARules: TArray<TRowColorRule>);
var
  Rule: TRowColorRule;
begin
  for Rule in ARules do
    if Rule.NameMask <> '' then
      TMask.Create(Rule.NameMask).Free;
end;

function SameRowColors(const ALeft, ARight: TArray<TRowColorRule>): Boolean;
var
  Index: Integer;
begin
  if Length(ALeft) <> Length(ARight) then
    Exit(False);
  for Index := 0 to High(ALeft) do
    if (ALeft[Index].Scope <> ARight[Index].Scope) or
      not SameText(ALeft[Index].NameMask, ARight[Index].NameMask) or
      not SameText(ALeft[Index].Path, ARight[Index].Path) or
      (ALeft[Index].Background <> ARight[Index].Background) then
      Exit(False);
  Result := True;
end;

function RowBackground(const AEntry: TFileEntry; const ARules: TArray<TRowColorRule>): Cardinal;
type
  TRowColorScopes = set of TRowColorScope;
const
  Scopes: array[Boolean] of TRowColorScopes = ([rcAll, rcFiles], [rcAll, rcFolders]);
var
  Rule: TRowColorRule;
begin
  for Rule in ARules do
    if (Rule.Scope in Scopes[AEntry.IsDirectory]) and
      ((Rule.Path = '') or SameText(Rule.Path, AEntry.Location.Path)) and
      ((Rule.NameMask = '') or MatchesMask(AEntry.Name, Rule.NameMask)) then
      Exit(Rule.Background);
  Result := 0;
end;

function IsPerFileIconExtension(const AExtension: string): Boolean;
var
  Extension: string;
begin
  Extension := LowerCase(AExtension);
  if (Extension <> '') and (Extension[1] = '.') then
    Delete(Extension, 1, 1);
  Result := (Extension = 'exe') or (Extension = 'lnk') or (Extension = 'ico') or
    (Extension = 'cur') or (Extension = 'scr') or (Extension = 'cpl') or
    (Extension = 'url') or (Extension = 'website') or (Extension = 'appref-ms');
end;

function FileRowIcon(const AEntry: TFileEntry; const ASettings: TFileViewSettings): TFileRowIcon;
begin
  if AEntry.IsDirectory then
  begin
    if ASettings.HideFolderIcons then
      Result := riNone
    else if ASettings.SpecialFolderIcons then
      Result := riFolder
    else
      Result := riFolderGeneric;
  end
  else if ASettings.HideFileIcons then
    Result := riNone
  else
  begin
    case ASettings.IconMode of
      fimStandard:
        Result := riGeneric;
      fimPrograms:
        if IsPerFileIconExtension(ExtractFileExt(AEntry.Name)) then
          Result := riFile
        else
          Result := riGeneric;
    else
      Result := riFile;
    end;
  end;
end;

function FileDetail(const AEntry: TFileEntry; const ARules: TArray<TRowColorRule>;
  const AFormat: TFileFormatSettings; const ALanguage: IUiLanguage): TFileDetailRow; overload;
var
  Display: string;
begin
  Result := Default(TFileDetailRow);
  if AEntry.RelativePath <> '' then
    Display := AEntry.RelativePath
  else
    Display := AEntry.Name;
  Result.Name := Display;
  Result.Extension := #$00A0;
  if AEntry.Name = '..' then
  begin
    Result.SizeText := #$00A0;
    Result.ModifiedText := #$00A0;
    Exit;
  end;
  Result.SizeText := UiText(ALanguage, 'files.folder_marker',
    '<'#$041F#$0430#$043F#$043A#$0430'>');
  Result.Background := RowBackground(AEntry, ARules);
  Result.Warning := (fatHidden in AEntry.Attributes) or (fatSystem in AEntry.Attributes);
  Result.IsFolder := AEntry.IsDirectory;
  if not AEntry.IsDirectory then
  begin
    Result.Extension := ExtractFileExt(AEntry.Name);
    if Length(Result.Extension) < Length(AEntry.Name) then
    begin
      Result.Name := Copy(Display, 1, Length(Display) - Length(Result.Extension));
      Result.Extension := Copy(Result.Extension, 2, MaxInt);
    end
    else
      Result.Extension := '';
    Result.SizeText := FileSizeText(AEntry.SizeBytes, AFormat);
  end;
  if AEntry.ModifiedAt > 0 then
    Result.ModifiedText := FileFormatDateText(
      TTimeZone.Local.ToLocalTime(AEntry.ModifiedAt), AFormat);
end;

function FileDetail(const AEntry: TFileEntry;
  const ARules: TArray<TRowColorRule>): TFileDetailRow; overload;
begin
  Result := FileDetail(AEntry, ARules, DefaultFileFormatSettings);
end;

function FileDetailLines(const AEntries: TArray<TFileEntry>;
  const AHeader: TArray<string>; const ALanguage: IUiLanguage): TArray<string>;
var
  Row: TFileDetailRow;
  Index: Integer;
  Line: string;
begin
  Result := nil;
  if Length(AEntries) = 0 then
    Exit;
  if Length(AHeader) > 0 then
    Result := Result + [string.Join(#9, AHeader)];
  for Index := 0 to High(AEntries) do
  begin
  Row := FileDetail(AEntries[Index], [], DefaultFileFormatSettings, ALanguage);
    Line := Row.Name + #9 + Row.Extension + #9 + Row.SizeText + #9 + Row.ModifiedText;
    Result := Result + [Line];
  end;
end;

end.
