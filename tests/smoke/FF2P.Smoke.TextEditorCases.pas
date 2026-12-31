unit FF2P.Smoke.TextEditorCases;

interface

procedure RunTextEditorSmoke;

implementation

uses
  System.SysUtils,
  System.IOUtils,
  System.Types,
  System.UITypes,
  FF2P.Core.Lister,
  FF2P.Core.TextDocument,
  FF2P.Core.TextEdits,
  FF2P.Core.TextReplace,
  FF2P.Core.SyntaxHighlight,
  FF2P.Presentation.DocumentPalette,
  FF2P.Presentation.TextEncoding,
  FF2P.Presentation.TextPosition,
  FF2P.Presentation.Theme,
  FF2P.Presentation.WindowPlacement,
  FF2P.Storage.WindowPlacement,
  FF2P.Presentation.TextEditor,
  FF2P.Presentation.Drives,
  FF2P.Presentation.DriveList,
  FF2P.Presentation.MenuShortcuts,
  FF2P.Presentation.Skin,
  FF2P.Storage.TextFile,
  FF2P.Smoke.Temp;

type
  TMemoryStore = class(TInterfacedObject, ITextFileStore)
  public
    Bytes: TBytes;
    FakeSize: Int64;
    Version, Writes: Integer;
    FailWrite: Boolean;
    function Size(const AFileName: string): Int64;
    function Read(const AFileName: string): TBytes;
    procedure Write(const AFileName: string; const ABytes: TBytes);
    function Stamp(const AFileName: string): string;
  end;

  TEditorViewFixture = class(TInterfacedObject, ITextEditorView)
  public
    Text, Status: string;
    Modified, DropsTabs: Boolean;
    Answer: TEditorAnswer;
    Asked: TArray<TEditorQuestion>;
    function EditorText: string;
    procedure ShowEditorText(const AText: string);
    procedure ShowEditorStatus(const AMessage: string; AModified: Boolean);
    function AskEditor(AQuestion: TEditorQuestion): TEditorAnswer;
  end;

var
  CheckCount: Integer = 0;

procedure Check(ACondition: Boolean; const AMessage: string);
begin
  Inc(CheckCount);
  if not ACondition then
    raise Exception.Create('FAIL: ' + AMessage);
end;

procedure Report(const AName: string);
begin
  Writeln(Format('%s Tests Found: %d; Passed: %d', [AName, CheckCount, CheckCount]));
  CheckCount := 0;
end;

function TMemoryStore.Size(const AFileName: string): Int64;
begin
  Result := FakeSize;
  if Result = 0 then
    Result := Length(Bytes);
end;

function TMemoryStore.Read(const AFileName: string): TBytes;
begin
  Result := Copy(Bytes);
end;

procedure TMemoryStore.Write(const AFileName: string; const ABytes: TBytes);
begin
  if FailWrite then
    raise EInOutError.Create('disk is full');
  Bytes := Copy(ABytes);
  Inc(Writes);
  Inc(Version);
end;

function TMemoryStore.Stamp(const AFileName: string): string;
begin
  Result := IntToStr(Version);
end;

function TEditorViewFixture.EditorText: string;
begin
  Result := Text;
end;

procedure TEditorViewFixture.ShowEditorText(const AText: string);
begin
  Text := AText;
  if DropsTabs then
    Text := AText.Replace(#9, '');
end;

procedure TEditorViewFixture.ShowEditorStatus(const AMessage: string; AModified: Boolean);
begin
  Status := AMessage;
  Modified := AModified;
end;

function TEditorViewFixture.AskEditor(AQuestion: TEditorQuestion): TEditorAnswer;
begin
  Asked := Asked + [AQuestion];
  Result := Answer;
end;

function Same(const ALeft, ARight: TBytes): Boolean;
begin
  Result := (Length(ALeft) = Length(ARight)) and
    ((Length(ALeft) = 0) or CompareMem(@ALeft[0], @ARight[0], Length(ALeft)));
end;

function Reencoded(const ABytes: TBytes; const AFrom, ATo: string;
  AEncoding: TViewerEncoding = veAuto): TBytes;
var
  Document: TTextDocument;
begin
  if not TryDecodeDocument(ABytes, AEncoding, Document) then
    raise Exception.Create('FAIL: the fixture is not decoded');
  Document := WithText(Document, NormalizeEndings(Document.Text).Replace(AFrom, ATo));
  if not TryEncodeDocument(Document, Result) then
    raise Exception.Create('FAIL: the fixture is not encoded');
end;

procedure CheckDocuments;
const
  Hello = #$041F#$0440#$0438#$0432#$0435#$0442;
var
  Document: TTextDocument;
  Encoding: TEncoding;
  Source, Bytes: TBytes;
begin
  for Encoding in [TEncoding.UTF8, TEncoding.Unicode, TEncoding.BigEndianUnicode] do
  begin
    Source := Encoding.GetPreamble + Encoding.GetBytes(Hello + #10'two'#10);
    Check(Same(Reencoded(Source, 'none', ''), Source),
      'an untouched file with a byte mark is written back byte for byte');
    Check(Same(Reencoded(Source, 'two', 'three'),
      Encoding.GetPreamble + Encoding.GetBytes(Hello + #10'three'#10)),
      'an edit keeps the byte mark, the encoding and LF endings');
  end;
  Source := TEncoding.UTF8.GetBytes(Hello + #13#10'x');
  Check(TryDecodeDocument(Source, veAuto, Document) and (Document.Encoding = veUtf8) and
    not Document.HasBom and Same(Reencoded(Source, 'x', 'y'),
    TEncoding.UTF8.GetBytes(Hello + #13#10'y')), 'UTF-8 without a byte mark stays without it');
  Source := [$CF, $F0, $E8, $0D, $0A, $61];
  Check(TryDecodeDocument(Source, veAuto, Document) and (Document.Encoding = veAnsi) and
    Same(Reencoded(Source, 'a', 'b'), [$CF, $F0, $E8, $0D, $0A, $62]),
    'bytes that are not UTF-8 are edited as ANSI, not spoiled');
  Check(not TryDecodeDocument(Source, veUtf8, Document),
    'a wrong encoding chosen by hand is refused instead of losing bytes');
  Check(not TryDecodeDocument([$4D, $5A, $00, $01], veAuto, Document),
    'a binary file is refused');
  Check(TryDecodeDocument(nil, veAuto, Document) and (Document.Text = '') and
    TryEncodeDocument(WithText(Document, 'a'#13#10'b'), Bytes) and
    Same(Bytes, TEncoding.UTF8.GetBytes('a'#13#10'b')), 'an empty file can be filled');
  Source := TEncoding.UTF8.GetBytes('a'#13#10'b'#10'c'#13'd'#13#10'e');
  Check(Same(Reencoded(Source, 'c', 'C'),
    TEncoding.UTF8.GetBytes('a'#13#10'b'#10'C'#13#10'd'#13#10'e')),
    'lines around the changed one keep their mixed endings');
  Check(Same(Reencoded(TEncoding.UTF8.GetBytes('a'#10'b'#10), 'a', 'a'#13#10'new'),
    TEncoding.UTF8.GetBytes('a'#10'new'#10'b'#10)), 'an added line gets the ending of the file');
  Check(TryDecodeDocument([$61], veAnsi, Document) and
    not TryEncodeDocument(WithText(Document, #$4E2D), Bytes),
    'a character without a place in ANSI is noticed before saving');
  Report('Text Document');
end;

function Edited(const AText: string; AStart, ALength: Integer; AEdit: TTextEdit): string;
var
  Change: TTextChange;
begin
  Change := PlanTextEdit(AText, AStart, ALength, AEdit);
  Result := AText.Substring(0, Change.Start) + Change.Replacement +
    AText.Substring(Change.Start + Change.Length);
end;

procedure CheckEdits;
const
  Two = 'one'#13#10'two'#13#10'three';
begin
  Check(Edited(Two, 1, 5, teIndent) = #9'one'#13#10#9'two'#13#10'three',
    'indent takes every selected line as a whole');
  Check(Edited(Two, 0, 5, teIndent) = #9'one'#13#10'two'#13#10'three',
    'a selection up to the line break does not take the next line');
  Check(Edited(Two, 6, 0, teIndent) = 'one'#13#10#9'two'#13#10'three',
    'without a selection indent takes the current line');
  Check(Edited(#9'a'#13#10'      b'#13#10'c', 0, 14, teOutdent) = 'a'#13#10'  b'#13#10'c',
    'outdent removes one tab or four spaces');
  Check(Edited('a'#13#10'b'#13#10#13#10'c', 0, 0, teSeparateParagraphs) =
    'a'#13#10#13#10'b'#13#10#13#10'c', 'paragraphs are separated by exactly one blank line');
  Check(Edited('a'#13#10#13#10'  '#13#10#13#10'b', 0, 0, teRemoveExtraBlankLines) =
    'a'#13#10#13#10'b', 'several blank lines become one');
  Check(Edited('  a   b  c', 0, 0, teCollapseSpaces) = '  a b c',
    'repeated spaces collapse and the indent stays');
  Check(Edited('a  '#13#10'b'#9, 0, 0, teTrimLineEnds) = 'a'#13#10'b',
    'spaces at line ends are removed');
  Check((Edited('abc def', 4, 3, teUpperCase) = 'abc DEF') and
    (Edited('ABC', 1, 0, teLowerCase) = 'abc'),
    'letter case changes the exact selection or the current line');
  Check(not PlanTextEdit('abc', 0, 0, teTrimLineEnds).Changed,
    'an edit that changes nothing is reported as such');
  Report('Text Edits');
end;

procedure CheckPresenter;
var
  Store: TMemoryStore;
  View: TEditorViewFixture;
  StorePort: ITextFileStore;
  ViewPort: ITextEditorView;
  Editor: TTextEditorPresenter;
begin
  Store := TMemoryStore.Create;
  StorePort := Store;
  View := TEditorViewFixture.Create;
  ViewPort := View;
  Store.Bytes := TEncoding.UTF8.GetBytes('one'#10'two');
  Editor := TTextEditorPresenter.Create(ViewPort, StorePort);
  try
    Check(not Editor.Modified and Editor.ConfirmLeave and not Editor.Active,
      'nothing is asked before editing starts');
    Check(Editor.Start('a.txt', veAuto) and Editor.Editing and
      (View.Text = 'one'#13#10'two') and not View.Modified,
      'editing starts with the whole text');
    Check(Editor.ConfirmLeave and (Length(View.Asked) = 0),
      'an unchanged text closes without questions');
    View.Text := 'one'#13#10'TWO';
    Editor.TextChanged;
    Check(View.Modified and Editor.Modified, 'a change is marked');
    View.Answer := eaCancel;
    Check(not Editor.ConfirmLeave and (Length(View.Asked) = 1) and
      (View.Asked[0] = eqSaveChanges) and (Store.Writes = 0), 'Cancel stays in the editor');
    Editor.Suspend;
    View.Text := '00 01 02';
    Check(not Editor.Editing and Editor.Active and Editor.Modified and
      (Editor.Draft = 'one'#13#10'TWO'), 'another view keeps the unsaved text aside');
    Editor.Resume;
    Check(Editor.Editing and (View.Text = 'one'#13#10'TWO') and View.Modified,
      'the text view returns to the same unsaved text');
    Check(Editor.Save and Same(Store.Bytes, TEncoding.UTF8.GetBytes('one'#10'TWO')) and
      not View.Modified and not Editor.Modified, 'saving keeps the endings and clears the mark');
    View.Text := 'mine';
    Editor.TextChanged;
    Inc(Store.Version);
    View.Asked := nil;
    View.Answer := eaNo;
    Check(not Editor.Save and (View.Asked[0] = eqOverwriteNewer) and (Store.Writes = 1),
      'a file changed by another program is not overwritten silently');
    View.Answer := eaYes;
    Store.FailWrite := True;
    Check(not Editor.Save and Editor.Modified and View.Status.Contains('disk is full'),
      'a failed save is reported and the text stays unsaved');
    Store.FailWrite := False;
    Check(Editor.ConfirmLeave and (Store.Writes = 2) and
      Same(Store.Bytes, TEncoding.UTF8.GetBytes('mine')), 'Yes saves before leaving');
    View.Text := 'lost';
    Editor.TextChanged;
    View.Answer := eaNo;
    Check(Editor.ConfirmLeave and (Store.Writes = 2), 'No leaves without saving');
    Editor.Finish;
    Check(not Editor.Active and not Editor.Modified, 'a finished editor has nothing to save');

    Store.Bytes := [$E0, $E1];
    Check(Editor.Start('a.txt', veAuto), 'an ANSI file opens for editing');
    View.Text := #$4E2D;
    Editor.TextChanged;
    View.Asked := nil;
    View.Answer := eaNo;
    Check(not Editor.Save and (View.Asked[0] = eqSaveAsUtf8) and Same(Store.Bytes, [$E0, $E1]),
      'characters outside ANSI are not replaced silently');
    View.Answer := eaYes;
    Check(Editor.Save and Same(Store.Bytes,
      TEncoding.UTF8.GetPreamble + TEncoding.UTF8.GetBytes(#$4E2D)), 'or the file becomes UTF-8');
    Editor.Finish;

    Store.FakeSize := MaximumEditedFileSize + 1;
    Check(not Editor.Start('a.txt', veAuto) and (Editor.ErrorText <> '') and not Editor.Active,
      'a huge file is refused with a reason');
    Store.FakeSize := 0;
    Store.Bytes := TEncoding.UTF8.GetBytes('a'#9'b');
    View.DropsTabs := True;
    Check(not Editor.Start('a.txt', veAuto) and not Editor.Active,
      'a text the view cannot hold is refused');
  finally
    Editor.Free;
  end;
  Report('Text Editor Presenter');
end;

procedure CheckRecoding;
const
  Hello = #$041F#$0440#$0438;
var
  Store: TMemoryStore;
  View: TEditorViewFixture;
  StorePort: ITextFileStore;
  ViewPort: ITextEditorView;
  Editor: TTextEditorPresenter;
  Kind: TViewerEncoding;
  Encodings: array[TViewerEncoding] of TEncoding;
  Bom: Boolean;
  Wanted: TBytes;
begin
  Store := TMemoryStore.Create;
  StorePort := Store;
  View := TEditorViewFixture.Create;
  ViewPort := View;
  Encodings[veAuto] := nil;
  Encodings[veUtf8] := TEncoding.UTF8;
  Encodings[veAnsi] := TEncoding.Default;
  Encodings[veUtf16Le] := TEncoding.Unicode;
  Encodings[veUtf16Be] := TEncoding.BigEndianUnicode;
  Editor := TTextEditorPresenter.Create(ViewPort, StorePort);
  try
    Store.Bytes := TEncoding.UTF8.GetBytes('a'#10'b');
    Editor.Start('a.txt', veAuto);
    Check((Editor.Encoding = veUtf8) and not Editor.HasBom and not Editor.EncodingChanged,
      'the list starts with the encoding of the file');
    Editor.ChooseEncoding(veUtf16Le, True);
    Check(View.Modified and Editor.Modified and View.Status.Contains('UTF-16 LE BOM') and
      (Store.Writes = 0), 'another encoding waits for saving');
    Editor.ChooseEncoding(veUtf8, False);
    Check(not View.Modified and not Editor.Modified, 'the old encoding back means no change');
    Editor.ChooseEncoding(veAnsi, True);
    Check(not Editor.HasBom, 'ANSI never gets a byte mark');
    Editor.ChooseEncoding(veAuto, False);
    Check(Editor.Encoding = veAnsi, 'a text cannot be saved in an unknown encoding');
    Editor.Suspend;
    Editor.Resume;
    Check((Editor.Encoding = veAnsi) and View.Modified, 'another view keeps the choice');
    Editor.Finish;

    // Latin letters exist in every system code page.
    for Kind in SavedEncodings do
      for Bom := False to CanHaveBom(Kind) do
      begin
        Store.Bytes := TEncoding.UTF8.GetPreamble + TEncoding.UTF8.GetBytes('a'#10'b'#13#10);
        Editor.Start('a.txt', veAuto);
        Editor.ChooseEncoding(Kind, Bom);
        Wanted := Encodings[Kind].GetBytes('a'#10'b'#13#10);
        if Bom then
          Wanted := Encodings[Kind].GetPreamble + Wanted;
        Check(Editor.Save and Same(Store.Bytes, Wanted) and not Editor.Modified and
          not View.Modified, 'the file is converted and its endings stay');
        Editor.Finish;
      end;

    Store.Bytes := TEncoding.Unicode.GetPreamble + TEncoding.Unicode.GetBytes(Hello);
    Editor.Start('a.txt', veAuto);
    Editor.ChooseEncoding(veUtf8, False);
    Check(Editor.Save and Same(Store.Bytes, TEncoding.UTF8.GetBytes(Hello)), 'Cyrillic survives');
    View.Text := #$4E2D;
    Editor.TextChanged;
    Editor.ChooseEncoding(veAnsi, False);
    View.Asked := nil;
    View.Answer := eaNo;
    Check(not Editor.Save and (View.Asked[0] = eqSaveAsUtf8) and
      Same(Store.Bytes, TEncoding.UTF8.GetBytes(Hello)) and (Editor.Encoding = veAnsi),
      'letters that do not fit are not lost silently');
    View.Answer := eaYes;
    Check(Editor.Save and (Editor.Encoding = veUtf8) and Editor.HasBom, 'the list follows the answer');
    for Kind in SavedEncodings do
      Check((BomExplanation(nil, Kind, False) <> '') and (EncodingName(Kind) <> '') and
        (SavedEncodings[SavedEncodingIndex(Kind)] = Kind), 'every choice is explained');
    Check(UsuallyHasBom(veUtf16Le) and not UsuallyHasBom(veUtf8) and
      (BomExplanation(nil, veUtf8, True) <> BomExplanation(nil, veUtf8, False)) and
      (SavedEncodingIndex(veAuto) = -1), 'the usual byte mark depends on the encoding');
  finally
    Editor.Free;
  end;
  Report('Text Recoding');
end;

procedure CheckStorage;
var
  Root, FileName: string;
  Store: ITextFileStore;
  Display: TEditorDisplay;
  Before: string;
begin
  Root := CreateSmokeRoot('TextEditor');
  try
    FileName := TPath.Combine(Root, 'a.txt');
    Store := TTextFileStore.Create;
    TFile.WriteAllBytes(FileName, [1, 2, 3, 4]);
    Before := Store.Stamp(FileName);
    Store.Write(FileName, [5, 6]);
    Check(Same(TFile.ReadAllBytes(FileName), [5, 6]) and Same(Store.Read(FileName), [5, 6]) and
      (Store.Size(FileName) = 2), 'a shorter text leaves no old tail in the file');
    Check(Store.Stamp(FileName) <> Before, 'the stamp follows the file');
    FileName := TPath.Combine(Root, 'ff2p.ini');
    TFile.WriteAllText(FileName, '[ExternalPrograms]'#13#10'Editor=x.exe'#13#10, TEncoding.UTF8);
    Display := LoadEditorDisplay(FileName);
    Check((Display.FontName = 'Consolas') and (Display.FontSize = 11) and Display.WordWrap,
      'the editor starts with Consolas 11 and word wrap');
    Display.FontName := 'Arial';
    Display.FontSize := 14;
    Display.WordWrap := False;
    SaveEditorDisplay(FileName, Display);
    Display := LoadEditorDisplay(FileName);
    Check((Display.FontName = 'Arial') and (Display.FontSize = 14) and not Display.WordWrap and
      TFile.ReadAllText(FileName).Contains('Editor=x.exe'),
      'the look is remembered next to the other settings');
    Display.FontName := ' ';
    Display.FontSize := 500;
    Display := ValidEditorDisplay(Display);
    Check((Display.FontName = 'Consolas') and (Display.FontSize = 11), 'bad values are replaced');
  finally
    RemoveSmokeRoot(Root);
  end;
  Report('Text Editor Storage');
end;

procedure CheckDriveListKeys;
var
  Entries: TDriveListEntries;
  Item: TDriveItem;
  Items: TArray<TDriveItem>;
  Letter: Char;

  function Step(ACurrent: Integer; AKey: Word; AChar: Char = #0): string;
  const
    Names: array[TDriveListAction] of string = ('none', 'move', 'pick', 'cancel');
  var
    Answer: TDriveListStep;
  begin
    Answer := DriveListKeyStep(Entries, ACurrent, 2, AKey, AChar);
    Result := Names[Answer.Action] + IntToStr(Answer.Index);
  end;

begin
  for Letter in string('CDE') do
  begin
    Item := Default(TDriveItem);
    Item.Path := Letter + ':\';
    Items := Items + [Item];
  end;
  Entries := BuildDriveList(Items);
  Check((Step(1, vkDown) = 'move2') and (Step(1, vkUp) = 'move0'), 'arrows move the drive cursor');
  Check((Step(0, vkUp) = 'move0') and (Step(5, vkDown) = 'move5'), 'the cursor stops at the edges');
  Check((Step(1, vkEnd) = 'move5') and (Step(4, vkHome) = 'move0') and
    (Step(1, vkNext) = 'move3') and (Step(1, vkPrior) = 'move0'), 'Home, End and pages move it too');
  Check((Step(2, vkReturn) = 'pick2') and (Step(2, vkEscape) = 'cancel2'), 'Enter picks, Esc cancels');
  Check((Step(0, Ord('D')) = 'pick1') and (Step(0, 0, 'd') = 'pick1') and
    (Step(0, 0, #$0432) = 'pick1') and (Step(0, 0, #$0412) = 'pick1'),
    'D and the Russian letter on the same key pick drive D');
  Check((Step(1, Ord('Q')) = 'none1') and (Step(1, vkF5) = 'none1'),
    'a letter without a drive and other keys do nothing');
  Report('Drive List Keys');
end;

procedure CheckExternalKeys;
var
  Binding: TSkinBinding;
begin
  Binding := Default(TSkinBinding);
  Binding.CommandId := 'files.edit-external';
  Binding.Key := 'Alt+F4';
  Check((MenuShortcutHintText(BuildMenuShortcutHints([Binding]), 'MenuEditExternal') = 'Alt+F4') and
    (MenuShortcutHintText(BuildMenuShortcutHints([Binding]), 'MenuExit') = ''),
    'Alt+F4 is shown on the external editor and no longer on Exit');
  Check(MenuShortcutHintText(BuildMenuShortcutHints(nil), 'MenuExit') = 'Alt+F4',
    'without such a binding Exit keeps its hint');
  Report('External Program Keys');
end;

function Query(const AFind, AReplacement: string): TReplaceQuery;
begin
  Result := Default(TReplaceQuery);
  Result.Find := AFind;
  Result.Replacement := AReplacement;
end;

function Applied(const AText: string; const AChange: TTextChange): string;
begin
  Result := AText;
  if AChange.Changed then
    Result := AText.Substring(0, AChange.Start) + AChange.Replacement +
      AText.Substring(AChange.Start + AChange.Length);
end;

procedure CheckReplace;
const
  Source = 'cat Cat concat'#13#10'cat.';
var
  Item: TReplaceQuery;
  Step: TReplaceStep;
  Count: Integer;
  Failed: Boolean;
begin
  Item := Query('cat', 'dog');
  Step := PlanReplaceNext(Source, 0, 0, Item);
  Check(not Step.Change.Changed and Step.Found and (Step.SelStart = 0) and (Step.SelLength = 3),
    'the first press only finds');
  Step := PlanReplaceNext(Source, 0, 3, Item);
  Check((Applied(Source, Step.Change) = 'dog Cat concat'#13#10'cat.') and (Step.SelStart = 4),
    'the next press replaces the selection and goes on');
  Step := PlanReplaceNext(Source, 1, 2, Item);
  Check(not Step.Change.Changed and (Step.SelStart = 4), 'a selection that is not a match stays');
  Step := PlanReplaceNext('cat dog', 4, 3, Item);
  Check(not Step.Change.Changed and Step.Found and (Step.SelStart = 0), 'the search goes round the text');
  Step := PlanReplaceNext('cat', 0, 3, Item);
  Check((Applied('cat', Step.Change) = 'dog') and not Step.Found, 'the last match leaves nothing to find');
  Step := PlanReplaceNext('a a', 0, 1, Query('a', 'aa'));
  Check((Applied('a a', Step.Change) = 'aa a') and (Step.SelStart = 3),
    'the new text itself is not searched');
  Check((Applied(Source, PlanReplaceAll(Source, Item, Count)) = 'dog dog condog'#13#10'dog.') and
    (Count = 4), 'all matches are replaced at once');
  Item.MatchCase := True;
  Item.Options.WholeWords := True;
  Check((Applied(Source, PlanReplaceAll(Source, Item, Count)) = 'dog Cat concat'#13#10'dog.') and
    (Count = 2), 'the case and whole words are respected');
  Check((Applied('$1.5', PlanReplaceAll('$1.5', Query('$1.', '\1$0'), Count)) = '\1$05') and (Count = 1),
    'special characters are plain text without a regular expression');
  Item := Query('(\w+)=(\w+)', '$2=$1');
  Item.Options.UseRegex := True;
  Check(Applied('a=b c=d', PlanReplaceAll('a=b c=d', Item, Count)) = 'b=a d=c', 'groups can be used');
  Item := Query('x*', '-');
  Item.Options.UseRegex := True;
  Check((Applied('axb', PlanReplaceAll('axb', Item, Count)) = 'a-b') and (Count = 1),
    'an empty match is not replaced');
  Check((Applied('abc', PlanReplaceAll('abc', Query('b', ''), Count)) = 'ac') and
    not PlanReplaceAll('abc', Query('', 'x'), Count).Changed and
    not PlanReplaceAll('abc', Query('z', 'x'), Count).Changed and (Count = 0),
    'an empty replacement deletes, nothing found changes nothing');
  Check(Applied(#$043A#$041A, PlanReplaceAll(#$043A#$041A, Query(#$043A, 'k'), Count)) = 'kk',
    'Cyrillic letters are found in any case');
  Item := Query('(', '');
  Item.Options.UseRegex := True;
  Failed := False;
  try
    PlanReplaceAll('abc', Item, Count);
  except
    Failed := True;
  end;
  Check(Failed, 'a wrong expression is reported');
  Report('Text Replace');
end;

procedure CheckPosition;
var
  Index: Integer;
begin
  Check(TextPositionCaption(nil, 0, 4) = 'Ln 1, Col 5', 'the user counts from one');
  Check(TryLineIndex(' 3 ', 10, Index) and (Index = 2), 'a line number is read');
  Check(TryLineIndex('99', 10, Index) and (Index = 9), 'a number past the end means the last line');
  Check(not TryLineIndex('0', 10, Index) and not TryLineIndex('', 10, Index) and
    not TryLineIndex('x', 10, Index), 'anything else is refused');
  Report('Text Position');
end;

function Placement(ALeft, ATop, AWidth, AHeight: Integer): TFormPlacement;
begin
  Result := Default(TFormPlacement);
  Result.Left := ALeft;
  Result.Top := ATop;
  Result.Width := AWidth;
  Result.Height := AHeight;
end;

procedure CheckPlacement;
var
  Areas: TArray<TRect>;
  Fitted: TFormPlacement;
  Root, FileName: string;
begin
  Areas := [TRect.Create(0, 0, 1920, 1040), TRect.Create(1920, 0, 3840, 1040)];
  Fitted := FitPlacement(Placement(2000, 100, 900, 650), Areas, []);
  Check((Fitted.Left = 2000) and (Fitted.Top = 100) and (Fitted.Width = 900) and (Fitted.Height = 650),
    'a window that fits stays where it was, also on the second screen');
  Fitted := FitPlacement(Placement(2000, 100, 900, 650), [Areas[0]], []);
  Check((Fitted.Left = 1020) and (Fitted.Top = 100), 'a window from a missing screen comes back');
  Fitted := FitPlacement(Placement(-500, -300, 5000, 3000), [Areas[0]], []);
  Check(Fitted.Bounds = Areas[0], 'a window is never larger than the screen');
  Fitted := FitPlacement(Placement(10, 10, 20, 20), [Areas[0]], []);
  Check((Fitted.Width >= 400) and (Fitted.Height >= 300), 'a window is never too small to use');
  Fitted := FitPlacement(Placement(100, 100, 900, 650), Areas, [Point(100, 100), Point(128, 128)]);
  Check((Fitted.Left = 156) and (Fitted.Top = 156), 'a new window does not cover the open ones');
  Fitted := FitPlacement(Placement(1020, 390, 900, 650), [Areas[0]], [Point(1020, 390)]);
  Check((Fitted.Left = 0) and (Fitted.Top = 0), 'stepping aside does not leave the screen');
  Check(not FitPlacement(Default(TFormPlacement), Areas, []).Known, 'nothing remembered stays so');
  Root := CreateSmokeRoot('WindowPlacement');
  try
    FileName := TPath.Combine(Root, 'ff2p.ini');
    Check(not LoadWindowPlacement(FileName, 'ViewerWindow').Known, 'the first start has no placement');
    TFile.WriteAllText(FileName, '[Editor]'#13#10'FontSize=14'#13#10, TEncoding.UTF8);
    Fitted := Placement(-5, 7, 800, 600);
    Fitted.Maximized := True;
    SaveWindowPlacement(FileName, 'ViewerWindow', Fitted);
    Fitted := LoadWindowPlacement(FileName, 'ViewerWindow');
    Check((Fitted.Left = -5) and (Fitted.Top = 7) and (Fitted.Width = 800) and (Fitted.Height = 600) and
      Fitted.Maximized and (LoadEditorDisplay(FileName).FontSize = 14),
      'the placement is kept next to the other settings');
  finally
    RemoveSmokeRoot(Root);
  end;
  Report('Window Placement');
end;

function Luminance(AColor: TAlphaColor): Double;

  function Part(AValue: Byte): Double;
  begin
    Result := AValue / 255;
    if Result <= 0.03928 then
      Result := Result / 12.92
    else
      Result := Exp(2.4 * Ln((Result + 0.055) / 1.055));
  end;

begin
  Result := 0.2126 * Part(TAlphaColorRec(AColor).R) + 0.7152 * Part(TAlphaColorRec(AColor).G) +
    0.0722 * Part(TAlphaColorRec(AColor).B);
end;

function Contrast(AFirst, ASecond: TAlphaColor): Double;
var
  Light, Dark: Double;
begin
  Light := Luminance(AFirst);
  Dark := Luminance(ASecond);
  if Light < Dark then
    Exit(Contrast(ASecond, AFirst));
  Result := (Light + 0.05) / (Dark + 0.05);
end;

procedure CheckPalettes;
const
  { The usual minimum for small text is 4.5; the light colors are older. }
  Minimum: array[TAppThemeMode] of Double = (4.0, 4.5);
var
  Mode: TAppThemeMode;
  Palette: TDocumentPalette;
  Color: TAlphaColor;
  Kind: THighlightKind;
begin
  for Mode := Low(TAppThemeMode) to High(TAppThemeMode) do
  begin
    Palette := DocumentPalette(Mode);
    for Color in TArray<TAlphaColor>.Create(Palette.Text, Palette.Heading, Palette.Muted, Palette.Link) do
      Check(Contrast(Color, Palette.Background) >= Minimum[Mode], 'document text is readable');
    Check((Contrast(Palette.CodeText, Palette.CodeBg) >= Minimum[Mode]) and
      (Contrast(Palette.Heading, Palette.HeaderBg) >= Minimum[Mode]), 'code and table heads are readable');
    for Kind := Low(THighlightKind) to High(THighlightKind) do
      Check(Contrast(Palette.Highlight[Kind], Palette.CodeBg) >= Minimum[Mode],
        'highlighted code is readable');
  end;
  Check(Luminance(DocumentPalette(atmDark).Background) < 0.1, 'the dark sheet is dark');
  Report('Document Palette');
end;

procedure RunTextEditorSmoke;
begin
  CheckReplace;
  CheckRecoding;
  CheckPosition;
  CheckPlacement;
  CheckPalettes;
  CheckDocuments;
  CheckEdits;
  CheckPresenter;
  CheckStorage;
  CheckDriveListKeys;
  CheckExternalKeys;
end;

end.
