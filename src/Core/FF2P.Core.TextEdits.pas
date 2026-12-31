unit FF2P.Core.TextEdits;

interface

type
  TTextEdit = (teIndent, teOutdent, teSeparateParagraphs, teRemoveExtraBlankLines,
    teCollapseSpaces, teTrimLineEnds, teUpperCase, teLowerCase);

  { Replace Length characters from zero-based Start with Replacement. }
  TTextChange = record
    Start, Length: Integer;
    Replacement: string;
    Changed: Boolean;
  end;

{ Line operations always take whole lines. Without a selection an indent and
  a letter case touch the current line, the others the whole text. }
function PlanTextEdit(const AText: string; ASelStart, ASelLength: Integer;
  AEdit: TTextEdit): TTextChange;

implementation

uses
  System.SysUtils,
  System.Math,
  FF2P.Core.TextDocument;

type
  TLineEdit = function(const ALine: string): string;
  TLinesEdit = function(const ALines: TArray<string>): TArray<string>;
  TTextEditRule = record
    Line: TLineEdit;
    Lines: TLinesEdit;
    CurrentLineOnly: Boolean;
    ExactSelection: Boolean;
  end;

const
  LineBreak = #13#10;
  IndentText = #9;
  IndentSpaces = 4;

function IndentLine(const ALine: string): string;
begin
  Result := ALine;
  if ALine <> '' then
    Result := IndentText + ALine;
end;

function OutdentLine(const ALine: string): string;
var
  Spaces: Integer;
begin
  if ALine.StartsWith(IndentText) then
    Exit(ALine.Substring(1));
  Spaces := 0;
  while (Spaces < IndentSpaces) and (Spaces < ALine.Length) and (ALine.Chars[Spaces] = ' ') do
    Inc(Spaces);
  Result := ALine.Substring(Spaces);
end;

function TrimLineEnd(const ALine: string): string;
begin
  Result := ALine.TrimRight([' ', #9]);
end;

{ The indent of the line stays: it is not a gap between words. }
function CollapseLineSpaces(const ALine: string): string;
var
  Index, Indent: Integer;
begin
  Indent := 0;
  while (Indent < ALine.Length) and CharInSet(ALine.Chars[Indent], [' ', #9]) do
    Inc(Indent);
  Result := ALine.Substring(0, Indent);
  for Index := Indent to ALine.Length - 1 do
    if (ALine.Chars[Index] <> ' ') or (ALine.Chars[Index - 1] <> ' ') then
      Result := Result + ALine.Chars[Index];
end;

function UpperLine(const ALine: string): string;
begin
  Result := ALine.ToUpper;
end;

function LowerLine(const ALine: string): string;
begin
  Result := ALine.ToLower;
end;

function WithoutExtraBlanks(const ALines: TArray<string>): TArray<string>;
var
  Line: string;
  Blank, WasBlank: Boolean;
begin
  Result := nil;
  WasBlank := False;
  for Line in ALines do
  begin
    Blank := Line.Trim = '';
    if not (Blank and WasBlank) then
      Result := Result + [Line];
    WasBlank := Blank;
  end;
end;

function WithSeparatedParagraphs(const ALines: TArray<string>): TArray<string>;
var
  Index: Integer;
begin
  Result := nil;
  for Index := 0 to High(ALines) do
  begin
    if (Index > 0) and (ALines[Index].Trim <> '') and (ALines[Index - 1].Trim <> '') then
      Result := Result + [''];
    Result := Result + [ALines[Index]];
  end;
end;

const
  Rules: array[TTextEdit] of TTextEditRule = (
    (Line: IndentLine; CurrentLineOnly: True),
    (Line: OutdentLine; CurrentLineOnly: True),
    (Lines: WithSeparatedParagraphs),
    (Lines: WithoutExtraBlanks),
    (Line: CollapseLineSpaces),
    (Line: TrimLineEnd),
    (Line: UpperLine; CurrentLineOnly: True; ExactSelection: True),
    (Line: LowerLine; CurrentLineOnly: True; ExactSelection: True));

function PlanTextEdit(const AText: string; ASelStart, ASelLength: Integer;
  AEdit: TTextEdit): TTextChange;
var
  Rule: TTextEditRule;
  First, Last, Index: Integer;
  Lines: TArray<string>;
  Parts: TArray<TTextLine>;
begin
  Rule := Rules[AEdit];
  First := EnsureRange(ASelStart, 0, AText.Length);
  Last := EnsureRange(ASelStart + ASelLength, First, AText.Length);
  if (Last = First) and not Rule.CurrentLineOnly then
  begin
    First := 0;
    Last := AText.Length;
  end
  else if (Last = First) or not Rule.ExactSelection then
  begin
    // A selection that ends right after a line break does not include the next line.
    if (Last > First) and (AText.Chars[Last - 1] = #10) then
      Dec(Last, 2);
    Last := Max(First, Last);
    while (First > 0) and not CharInSet(AText.Chars[First - 1], [#10, #13]) do
      Dec(First);
    while (Last < AText.Length) and not CharInSet(AText.Chars[Last], [#10, #13]) do
      Inc(Last);
  end;
  Result.Start := First;
  Result.Length := Last - First;
  Parts := SplitTextLines(AText.Substring(First, Last - First));
  SetLength(Lines, System.Length(Parts));
  for Index := 0 to High(Parts) do
  begin
    Lines[Index] := Parts[Index].Text;
    if Assigned(Rule.Line) then
      Lines[Index] := Rule.Line(Lines[Index]);
  end;
  if Assigned(Rule.Lines) then
    Lines := Rule.Lines(Lines);
  Result.Replacement := string.Join(LineBreak, Lines);
  Result.Changed := Result.Replacement <> AText.Substring(First, Last - First);
end;

end.
