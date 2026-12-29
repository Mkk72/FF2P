unit FF2P.Core.Markdown;

interface

uses
  System.SysUtils;

type
  TMarkdownInlineKind = (mikText, mikCode, mikImage);

  TMarkdownInline = record
    Kind: TMarkdownInlineKind;
    Text: string;
    Url: string;
    Bold, Italic, Strike: Boolean;
  end;

  TMarkdownInlines = TArray<TMarkdownInline>;

  TMarkdownBlockKind = (mbHeading, mbParagraph, mbCode, mbListItem, mbQuote,
    mbRule, mbTable, mbImage);

  TMarkdownTableAlign = (mtaLeft, mtaCenter, mtaRight);

  TMarkdownTableCell = record
    Inlines: TMarkdownInlines;
    Align: TMarkdownTableAlign;
  end;

  TMarkdownTableRow = TArray<TMarkdownTableCell>;

  TMarkdownBlock = record
    Kind: TMarkdownBlockKind;
    Level: Integer;
    Ordered: Boolean;
    Ordinal: Integer;
    TaskState: Integer;
    QuoteLevel: Integer;
    Info: string;
    Text: string;
    Inlines: TMarkdownInlines;
    Url: string;
    Rows: TArray<TMarkdownTableRow>;
    TableHasHeader: Boolean;
  end;

  TMarkdownDocument = record
    Blocks: TArray<TMarkdownBlock>;
  end;

function ParseMarkdown(const AText: string): TMarkdownDocument;
function ParseMarkdownInlines(const AText: string): TMarkdownInlines;
function MarkdownPlainText(const ADocument: TMarkdownDocument): string;
function MarkdownInlineText(const AInlines: TMarkdownInlines): string;
function IsMarkdownFileName(const AFileName: string): Boolean;

implementation

type
  TStringArray = TArray<string>;

function IsEscapable(AChar: Char): Boolean;
begin
  Result := Pos(AChar, '\`*_{}[]()#+-.!~|<>') > 0;
end;

function DecodeEntity(const AEntity: string): string;
var
  Code: Integer;
begin
  if AEntity = 'amp' then
    Result := '&'
  else if AEntity = 'lt' then
    Result := '<'
  else if AEntity = 'gt' then
    Result := '>'
  else if AEntity = 'quot' then
    Result := '"'
  else if AEntity = 'apos' then
    Result := ''''
  else if AEntity = 'nbsp' then
    Result := ' '
  else if (Length(AEntity) > 1) and (AEntity[1] = '#') then
  begin
    try
      if (Length(AEntity) > 2) and (AEntity[2] in ['x', 'X']) then
        Code := StrToInt('$' + Copy(AEntity, 3, MaxInt))
      else
        Code := StrToInt(Copy(AEntity, 2, MaxInt));
      if (Code > 0) and (Code <= $10FFFF) then
        Result := Char(Code)
      else
        Result := '';
    except
      Result := '';
    end;
  end
  else
    Result := '';
end;

procedure AppendInline(var AInlines: TMarkdownInlines; AKind: TMarkdownInlineKind;
  const AText, AUrl: string; ABold, AItalic, AStrike: Boolean);
var
  Index: Integer;
begin
  if (AText = '') and (AKind <> mikImage) then
    Exit;
  if Length(AInlines) > 0 then
  begin
    Index := High(AInlines);
    if (AInlines[Index].Kind = AKind) and (AInlines[Index].Url = AUrl) and
      (AInlines[Index].Bold = ABold) and (AInlines[Index].Italic = AItalic) and
      (AInlines[Index].Strike = AStrike) then
    begin
      AInlines[Index].Text := AInlines[Index].Text + AText;
      Exit;
    end;
  end;
  SetLength(AInlines, Length(AInlines) + 1);
  Index := High(AInlines);
  AInlines[Index].Kind := AKind;
  AInlines[Index].Text := AText;
  AInlines[Index].Url := AUrl;
  AInlines[Index].Bold := ABold;
  AInlines[Index].Italic := AItalic;
  AInlines[Index].Strike := AStrike;
end;

function IsWordChar(AChar: Char): Boolean;
begin
  Result := CharInSet(AChar, ['0'..'9', 'A'..'Z', 'a'..'z']) or (Ord(AChar) > 127);
end;

function TryParseLinkTarget(const AText: string; AOpen: Integer;
  out AUrl: string; out AClose: Integer): Boolean;
var
  Index, Depth, EndQuote: Integer;
  Target: string;
begin
  Result := False;
  AUrl := '';
  AClose := AOpen;
  if (AOpen > Length(AText)) or (AText[AOpen] <> '(') then
    Exit;
  Index := AOpen + 1;
  while (Index <= Length(AText)) and (AText[Index] = ' ') do
    Inc(Index);
  if (Index <= Length(AText)) and (AText[Index] = '<') then
  begin
    Inc(Index);
    while (Index <= Length(AText)) and (AText[Index] <> '>') do
    begin
      Target := Target + AText[Index];
      Inc(Index);
    end;
    if (Index <= Length(AText)) and (AText[Index] = '>') then
      Inc(Index);
  end
  else
  begin
    Depth := 0;
    while Index <= Length(AText) do
    begin
      if AText[Index] = '\' then
      begin
        if Index < Length(AText) then
        begin
          Target := Target + AText[Index + 1];
          Inc(Index, 2);
          Continue;
        end;
      end;
      if AText[Index] = '(' then
        Inc(Depth)
      else if AText[Index] = ')' then
      begin
        if Depth = 0 then
          Break;
        Dec(Depth);
      end
      else if (AText[Index] <= ' ') and (Depth = 0) then
        Break;
      Target := Target + AText[Index];
      Inc(Index);
    end;
  end;
  while (Index <= Length(AText)) and (AText[Index] = ' ') do
    Inc(Index);
  if (Index <= Length(AText)) and (AText[Index] in ['"', '''']) then
  begin
    EndQuote := Ord(AText[Index]);
    Inc(Index);
    while (Index <= Length(AText)) and (Ord(AText[Index]) <> EndQuote) do
      Inc(Index);
    if (Index <= Length(AText)) and (Ord(AText[Index]) = EndQuote) then
      Inc(Index);
    while (Index <= Length(AText)) and (AText[Index] = ' ') do
      Inc(Index);
  end;
  if (Index <= Length(AText)) and (AText[Index] = ')') then
  begin
    AUrl := Target.Trim;
    AClose := Index;
    Result := True;
  end;
end;

function ParseInline(const AText: string; AStart, AEnd: Integer;
  ABold, AItalic, AStrike: Boolean; const AUrl: string): TMarkdownInlines;
var
  Index, Close, RunLength, OtherRun, EndBracket, TargetClose: Integer;
  TextBuffer, Chunk, Target, Entity: string;
  QuotePos: Integer;
  Output: TMarkdownInlines;

  procedure Flush;
  begin
    if TextBuffer <> '' then
    begin
      AppendInline(Output, mikText, TextBuffer, AUrl, ABold, AItalic, AStrike);
      TextBuffer := '';
    end;
  end;

  function FindClosingBracket(AFrom: Integer): Integer;
  var
    J, Depth: Integer;
  begin
    Result := -1;
    Depth := 0;
    J := AFrom;
    while J <= AEnd do
    begin
      if AText[J] = '\' then
      begin
        Inc(J, 2);
        Continue;
      end;
      if AText[J] = '[' then
        Inc(Depth)
      else if AText[J] = ']' then
      begin
        if Depth = 0 then
          Exit(J);
        Dec(Depth);
      end;
      Inc(J);
    end;
  end;

  function FindDelimiter(const ADelim: string; AFrom: Integer): Integer;
  var
    J: Integer;
    Before, After: Char;
  begin
    Result := -1;
    J := AFrom;
    while J <= AEnd - Length(ADelim) + 1 do
    begin
      if AText[J] = '\' then
      begin
        Inc(J, 2);
        Continue;
      end;
      if Copy(AText, J, Length(ADelim)) = ADelim then
      begin
        Before := #0;
        After := #0;
        if J > AStart then
          Before := AText[J - 1];
        if J + Length(ADelim) <= AEnd then
          After := AText[J + Length(ADelim)];
        if (ADelim = '_') and (After <> #0) and IsWordChar(After) then
        begin
          Inc(J);
          Continue;
        end;
        if (J = AFrom) or (Before <= ' ') then
        begin
          Inc(J);
          Continue;
        end;
        Result := J;
        Exit;
      end;
      Inc(J);
    end;
  end;

  procedure AppendRange(ALeft, ARight: Integer; ABoldFlag, AItalicFlag: Boolean;
    AStrikeFlag: Boolean; const AInnerUrl: string);
  var
    Nested: TMarkdownInlines;
    K: Integer;
  begin
    Nested := ParseInline(AText, ALeft, ARight, ABoldFlag, AItalicFlag, AStrikeFlag,
      AInnerUrl);
    for K := 0 to High(Nested) do
    begin
      SetLength(Output, Length(Output) + 1);
      Output[High(Output)] := Nested[K];
    end;
  end;

begin
  Output := nil;
  TextBuffer := '';
  Index := AStart;
  while Index <= AEnd do
  begin
    if AText[Index] = #10 then
    begin
      Flush;
      AppendInline(Output, mikText, #10, AUrl, ABold, AItalic, AStrike);
      Inc(Index);
      Continue;
    end;
    if AText[Index] = '\' then
    begin
      if (Index < AEnd) and IsEscapable(AText[Index + 1]) then
      begin
        TextBuffer := TextBuffer + AText[Index + 1];
        Inc(Index, 2);
        Continue;
      end;
    end;
    if AText[Index] = '`' then
    begin
      RunLength := 0;
      while (Index + RunLength <= AEnd) and (AText[Index + RunLength] = '`') do
        Inc(RunLength);
      Close := -1;
      OtherRun := 0;
      TargetClose := Index + RunLength;
      while TargetClose <= AEnd do
      begin
        if AText[TargetClose] = '`' then
        begin
          OtherRun := 0;
          while (TargetClose + OtherRun <= AEnd) and
            (AText[TargetClose + OtherRun] = '`') do
            Inc(OtherRun);
          if OtherRun = RunLength then
          begin
            Close := TargetClose;
            Break;
          end;
          Inc(TargetClose, OtherRun);
          Continue;
        end;
        Inc(TargetClose);
      end;
      if Close > 0 then
      begin
        Chunk := Copy(AText, Index + RunLength, Close - Index - RunLength);
        if (Length(Chunk) >= 2) and (Chunk[1] = ' ') and
          (Chunk[Length(Chunk)] = ' ') and (Chunk.Trim <> '') then
          Chunk := Copy(Chunk, 2, Length(Chunk) - 2);
        Flush;
        AppendInline(Output, mikCode, Chunk, AUrl, ABold, AItalic, AStrike);
        Index := Close + RunLength;
        Continue;
      end;
    end;
    if (AText[Index] = '!') and (Index < AEnd) and (AText[Index + 1] = '[') then
    begin
      EndBracket := FindClosingBracket(Index + 2);
      if (EndBracket > 0) and (EndBracket < AEnd) and
        TryParseLinkTarget(AText, EndBracket + 1, Target, TargetClose) then
      begin
        Flush;
        Chunk := Copy(AText, Index + 2, EndBracket - Index - 2);
        AppendInline(Output, mikImage, Chunk, Target, ABold, AItalic, AStrike);
        Index := TargetClose + 1;
        Continue;
      end;
    end;
    if AText[Index] = '[' then
    begin
      EndBracket := FindClosingBracket(Index + 1);
      if (EndBracket > 0) and (EndBracket < AEnd) and
        TryParseLinkTarget(AText, EndBracket + 1, Target, TargetClose) then
      begin
        Flush;
        if Target = '' then
          Target := Copy(AText, Index + 1, EndBracket - Index - 1);
        AppendRange(Index + 1, EndBracket - 1, ABold, AItalic, AStrike, Target);
        Index := TargetClose + 1;
        Continue;
      end;
    end;
    if AText[Index] = '<' then
    begin
      Close := Index + 1;
      while (Close <= AEnd) and (AText[Close] <> '>') and (AText[Close] > ' ') do
        Inc(Close);
      if (Close <= AEnd) and (AText[Close] = '>') then
      begin
        Chunk := Copy(AText, Index + 1, Close - Index - 1);
        if Chunk.StartsWith('http://', True) or Chunk.StartsWith('https://', True) or
          Chunk.StartsWith('mailto:', True) then
        begin
          Flush;
          AppendInline(Output, mikText, Chunk, Chunk, ABold, AItalic, AStrike);
          Index := Close + 1;
          Continue;
        end;
        if SameText(Chunk, 'br') or SameText(Chunk, 'br/') then
        begin
          Flush;
          AppendInline(Output, mikText, #10, AUrl, ABold, AItalic, AStrike);
          Index := Close + 1;
          Continue;
        end;
        TextBuffer := TextBuffer + '<';
        Inc(Index);
        Continue;
      end;
    end;
    if AText[Index] = '&' then
    begin
      QuotePos := Pos(';', Copy(AText, Index + 1, 12));
      if (QuotePos > 0) and (QuotePos <= 10) then
      begin
        Entity := Copy(AText, Index + 1, QuotePos - 1);
        Chunk := DecodeEntity(Entity);
        if Chunk <> '' then
        begin
          TextBuffer := TextBuffer + Chunk;
          Index := Index + QuotePos + 1;
          Continue;
        end;
      end;
    end;
    if (AText[Index] = '~') and (Index < AEnd) and (AText[Index + 1] = '~') then
    begin
      Close := FindDelimiter('~~', Index + 2);
      if Close > 0 then
      begin
        Flush;
        AppendRange(Index + 2, Close - 1, ABold, AItalic, True, AUrl);
        Index := Close + 2;
        Continue;
      end;
    end;
    if (AText[Index] in ['*', '_']) and (Index < AEnd) and
      (AText[Index + 1] = AText[Index]) then
    begin
      if not ((AText[Index] = '_') and (Index > AStart) and
        IsWordChar(AText[Index - 1])) then
      begin
        Close := FindDelimiter(AText[Index] + AText[Index], Index + 2);
        if Close > 0 then
        begin
          Flush;
          AppendRange(Index + 2, Close - 1, True, AItalic, AStrike, AUrl);
          Index := Close + 2;
          Continue;
        end;
      end;
    end;
    if AText[Index] in ['*', '_'] then
    begin
      if (AText[Index] = '*') or ((Index = AStart) or not IsWordChar(AText[Index - 1])) then
      begin
        Close := FindDelimiter(AText[Index], Index + 1);
        if Close > 0 then
        begin
          Flush;
          AppendRange(Index + 1, Close - 1, ABold, True, AStrike, AUrl);
          Index := Close + 1;
          Continue;
        end;
      end;
    end;
    TextBuffer := TextBuffer + AText[Index];
    Inc(Index);
  end;
  Flush;
  Result := Output;
end;

function ParseMarkdownInlines(const AText: string): TMarkdownInlines;
begin
  Result := ParseInline(AText, 1, Length(AText), False, False, False, '');
end;

function MarkdownInlineText(const AInlines: TMarkdownInlines): string;
var
  Item: TMarkdownInline;
begin
  Result := '';
  for Item in AInlines do
    if Item.Kind = mikImage then
      Result := Result + Item.Text
    else
      Result := Result + Item.Text;
end;

function LinesFromText(const AText: string): TStringArray;
var
  Normalized: string;
  Index, Start, Count: Integer;
begin
  Result := nil;
  Normalized := AText;
  Normalized := Normalized.Replace(#13#10, #10);
  Normalized := Normalized.Replace(#13, #10);
  Start := 1;
  Count := 0;
  for Index := 1 to Length(Normalized) do
    if Normalized[Index] = #10 then
    begin
      if Count = Length(Result) then
        SetLength(Result, 64 + Count * 2);
      Result[Count] := Copy(Normalized, Start, Index - Start);
      Inc(Count);
      Start := Index + 1;
    end;
  if Start <= Length(Normalized) then
  begin
    if Count = Length(Result) then
      SetLength(Result, Count + 1);
    Result[Count] := Copy(Normalized, Start, MaxInt);
    Inc(Count);
  end;
  SetLength(Result, Count);
end;

function JoinLines(const ALines: TStringArray): string;
begin
  Result := string.Join(#10, ALines);
end;

function LeadingSpaces(const ALine: string): Integer;
var
  Index: Integer;
begin
  Result := 0;
  Index := 1;
  while (Index <= Length(ALine)) and (ALine[Index] in [' ', #9]) do
  begin
    if ALine[Index] = #9 then
      Inc(Result, 4)
    else
      Inc(Result);
    Inc(Index);
  end;
end;

function SkipSpaces(const ALine: string; ACount: Integer): string;
var
  Index, Seen: Integer;
begin
  Index := 1;
  Seen := 0;
  while (Index <= Length(ALine)) and (Seen < ACount) do
  begin
    if ALine[Index] = #9 then
      Inc(Seen, 4)
    else if ALine[Index] = ' ' then
      Inc(Seen)
    else
      Break;
    Inc(Index);
  end;
  Result := Copy(ALine, Index, MaxInt);
end;

function IsFenceStart(const ALine: string; out AFence: Char; out ACount: Integer;
  out AInfo: string): Boolean;
var
  S: string;
  Index: Integer;
begin
  Result := False;
  AFence := #0;
  ACount := 0;
  AInfo := '';
  S := ALine;
  Index := 1;
  while (Index <= Length(S)) and (S[Index] = ' ') and (Index <= 4) do
    Inc(Index);
  if (Index > Length(S)) or not (S[Index] in ['`', '~']) then
    Exit;
  AFence := S[Index];
  while (Index <= Length(S)) and (S[Index] = AFence) do
  begin
    Inc(ACount);
    Inc(Index);
  end;
  if ACount < 3 then
    Exit;
  AInfo := Copy(S, Index, MaxInt).Trim;
  if (AFence = '`') and (Pos('`', AInfo) > 0) then
    Exit;
  Result := True;
end;

function IsFenceEnd(const ALine: string; AFence: Char; ACount: Integer): Boolean;
var
  S: string;
  Index, Seen: Integer;
begin
  S := ALine;
  Index := 1;
  while (Index <= Length(S)) and (S[Index] = ' ') and (Index <= 4) do
    Inc(Index);
  Seen := 0;
  while (Index <= Length(S)) and (S[Index] = AFence) do
  begin
    Inc(Seen);
    Inc(Index);
  end;
  while (Index <= Length(S)) and (S[Index] = ' ') do
    Inc(Index);
  Result := (Seen >= ACount) and (Index > Length(S));
end;

function TryAtxHeading(const ALine: string; out ALevel: Integer;
  out AText: string): Boolean;
var
  S: string;
  Index, Start: Integer;
begin
  Result := False;
  ALevel := 0;
  AText := '';
  S := ALine;
  Index := 1;
  while (Index <= Length(S)) and (S[Index] = ' ') and (Index <= 4) do
    Inc(Index);
  Start := Index;
  while (Index <= Length(S)) and (S[Index] = '#') do
    Inc(Index);
  ALevel := Index - Start;
  if (ALevel < 1) or (ALevel > 6) then
    Exit;
  if (Index <= Length(S)) and (S[Index] <> ' ') then
    Exit;
  AText := Copy(S, Index, MaxInt).Trim;
  while AText.EndsWith('#') do
  begin
    if (Length(AText) = 1) or (AText[Length(AText) - 1] = ' ') then
      AText := Copy(AText, 1, Length(AText) - 1).TrimRight
    else
      Break;
  end;
  Result := True;
end;

function IsHorizontalRule(const ALine: string): Boolean;
var
  S: string;
  Index, Count: Integer;
  Marker: Char;
begin
  S := ALine.Trim;
  if S = '' then
    Exit(False);
  Marker := #0;
  Count := 0;
  for Index := 1 to Length(S) do
  begin
    if S[Index] = ' ' then
      Continue;
    if Marker = #0 then
    begin
      if not (S[Index] in ['-', '*', '_']) then
        Exit(False);
      Marker := S[Index];
    end
    else if S[Index] <> Marker then
      Exit(False);
    Inc(Count);
  end;
  Result := Count >= 3;
end;

function IsSetextUnderline(const ALine: string; out ALevel: Integer): Boolean;
var
  S: string;
  Index: Integer;
  Marker: Char;
begin
  Result := False;
  ALevel := 0;
  S := ALine;
  Index := 1;
  while (Index <= Length(S)) and (S[Index] = ' ') and (Index <= 4) do
    Inc(Index);
  if Index > Length(S) then
    Exit;
  Marker := S[Index];
  if not (Marker in ['=', '-']) then
    Exit;
  while (Index <= Length(S)) and (S[Index] = Marker) do
    Inc(Index);
  while (Index <= Length(S)) and (S[Index] = ' ') do
    Inc(Index);
  if Index <= Length(S) then
    Exit;
  ALevel := Ord(Marker = '-') + 1;
  Result := True;
end;

function IsQuoteLine(const ALine: string; out AContent: string): Boolean;
var
  S: string;
  Index: Integer;
begin
  S := ALine;
  Index := 1;
  while (Index <= Length(S)) and (S[Index] = ' ') and (Index <= 4) do
    Inc(Index);
  if (Index > Length(S)) or (S[Index] <> '>') then
    Exit(False);
  Inc(Index);
  if (Index <= Length(S)) and (S[Index] = ' ') then
    Inc(Index);
  AContent := Copy(S, Index, MaxInt);
  Result := True;
end;

function TryListMarker(const ALine: string; out AIndent: Integer; out AOrdered: Boolean;
  out AOrdinal: Integer; out ABody: string): Boolean;
var
  S, Marker: string;
  Index, Stop: Integer;
begin
  Result := False;
  AIndent := LeadingSpaces(ALine);
  S := SkipSpaces(ALine, AIndent);
  if S = '' then
    Exit;
  AOrdered := False;
  AOrdinal := 0;
  ABody := '';
  if S[1] in ['-', '*', '+'] then
  begin
    if (Length(S) < 2) or not (S[2] in [' ', #9]) then
      Exit;
    ABody := Copy(S, 3, MaxInt).TrimLeft;
    Result := True;
    Exit;
  end;
  Index := 1;
  while (Index <= Length(S)) and CharInSet(S[Index], ['0'..'9']) and (Index <= 9) do
    Inc(Index);
  if (Index = 1) or (Index > Length(S)) or not (S[Index] in ['.', ')']) then
    Exit;
  Stop := Index;
  if (Stop + 1 > Length(S)) or not (S[Stop + 1] in [' ', #9]) then
    Exit;
  Marker := Copy(S, 1, Stop - 1);
  if not TryStrToInt(Marker, AOrdinal) then
    Exit;
  AOrdered := True;
  ABody := Copy(S, Stop + 2, MaxInt).TrimLeft;
  Result := True;
end;

function SplitTableCells(const ALine: string): TStringArray;
var
  S, Cell: string;
  Index: Integer;
begin
  Result := nil;
  S := ALine.Trim;
  if S.StartsWith('|') then
    Delete(S, 1, 1);
  if S.EndsWith('|') and not S.EndsWith('\|') then
    Delete(S, Length(S), 1);
  Cell := '';
  Index := 1;
  while Index <= Length(S) do
  begin
    if S[Index] = '\' then
    begin
      if (Index < Length(S)) and (S[Index + 1] = '|') then
      begin
        Cell := Cell + '|';
        Inc(Index, 2);
        Continue;
      end;
    end;
    if S[Index] = '|' then
    begin
      Result := Result + [Cell.Trim];
      Cell := '';
    end
    else
      Cell := Cell + S[Index];
    Inc(Index);
  end;
  Result := Result + [Cell.Trim];
end;

function IsTableDelimiter(const ALine: string; out AAligns: TArray<TMarkdownTableAlign>): Boolean;
var
  Cells: TStringArray;
  Index, CharIndex: Integer;
  Cell: string;
  Align: TMarkdownTableAlign;
begin
  Result := False;
  AAligns := nil;
  if Pos('|', ALine) = 0 then
    Exit;
  Cells := SplitTableCells(ALine);
  if Length(Cells) = 0 then
    Exit;
  SetLength(AAligns, Length(Cells));
  for Index := 0 to High(Cells) do
  begin
    Cell := Cells[Index];
    if Cell = '' then
      Exit;
    if Cell.StartsWith(':') then
      Delete(Cell, 1, 1);
    if Cell.EndsWith(':') then
      Delete(Cell, Length(Cell), 1);
    if Length(Cell) = 0 then
      Exit;
    for CharIndex := 1 to Length(Cell) do
      if not (Cell[CharIndex] in ['-', ' ']) then
        Exit;
    if Length(Cell) < 3 then
      Exit;
    if Cells[Index].StartsWith(':') and Cells[Index].EndsWith(':') then
      Align := mtaCenter
    else if Cells[Index].EndsWith(':') then
      Align := mtaRight
    else
      Align := mtaLeft;
    AAligns[Index] := Align;
  end;
  Result := True;
end;

function ParseStandaloneImage(const ALine: string; out AAlt, AUrl: string): Boolean;
var
  S: string;
  EndBracket: Integer;
begin
  Result := False;
  AAlt := '';
  AUrl := '';
  S := ALine.Trim;
  if not S.StartsWith('![') then
    Exit;
  EndBracket := Pos('](', S);
  if EndBracket <= 2 then
    Exit;
  if not S.EndsWith(')') then
    Exit;
  AAlt := Copy(S, 3, EndBracket - 3);
  AUrl := Copy(S, EndBracket + 2, Length(S) - EndBracket - 2).Trim;
  if (AUrl <> '') and (AUrl[1] = '<') and (AUrl[Length(AUrl)] = '>') then
    AUrl := Copy(AUrl, 2, Length(AUrl) - 2);
  Result := AUrl <> '';
end;

function IsBlockStarter(const ALines: TStringArray; AIndex: Integer): Boolean;
var
  Fence: Char;
  Count, Level, Indent, Ordinal: Integer;
  Info, Body: string;
  Ordered: Boolean;
  Quote: string;
  Aligns: TArray<TMarkdownTableAlign>;
begin
  if AIndex >= Length(ALines) then
    Exit(True);
  if Trim(ALines[AIndex]) = '' then
    Exit(True);
  if IsFenceStart(ALines[AIndex], Fence, Count, Info) then
    Exit(True);
  if TryAtxHeading(ALines[AIndex], Level, Body) then
    Exit(True);
  if IsHorizontalRule(ALines[AIndex]) then
    Exit(True);
  if IsQuoteLine(ALines[AIndex], Quote) then
    Exit(True);
  if TryListMarker(ALines[AIndex], Indent, Ordered, Ordinal, Body) then
    Exit(True);
  if ParseStandaloneImage(ALines[AIndex], Info, Body) then
    Exit(True);
  if LeadingSpaces(ALines[AIndex]) >= 4 then
    Exit(True);
  if (AIndex + 1 < Length(ALines)) and IsTableDelimiter(ALines[AIndex + 1], Aligns) and
    (Pos('|', ALines[AIndex]) > 0) then
    Exit(True);
  Result := False;
end;

function ParseBlocks(const ALines: TStringArray; AQuoteLevel: Integer): TArray<TMarkdownBlock>;
var
  Index, J, Level, Indent, Ordinal, TaskState, FenceCount, HeadingLevel: Integer;
  Ordered, HasNext: Boolean;
  Fence: Char;
  Info, Body, Line, Target, Alt, Joined, PrevLine: string;
  Block: TMarkdownBlock;
  QuoteLines, CodeLines, ParaLines: TStringArray;
  Aligns: TArray<TMarkdownTableAlign>;
  HeaderCells, RowCells: TStringArray;
  Row: TMarkdownTableRow;
  Cell: TMarkdownTableCell;
  BlockCount, LineCount: Integer;
  QuotedBlock: TMarkdownBlock;

  procedure AddLine(var ALinesBuffer: TStringArray; const ALine: string);
  begin
    if LineCount = Length(ALinesBuffer) then
      SetLength(ALinesBuffer, 16 + 2 * LineCount);
    ALinesBuffer[LineCount] := ALine;
    Inc(LineCount);
  end;

  procedure AddBlock(const ABlock: TMarkdownBlock);
  begin
    if BlockCount = Length(Result) then
      SetLength(Result, 16 + 2 * BlockCount);
    Result[BlockCount] := ABlock;
    Inc(BlockCount);
  end;

begin
  Result := nil;
  BlockCount := 0;
  Index := 0;
  while Index < Length(ALines) do
  begin
    Line := ALines[Index];
    if Trim(Line) = '' then
    begin
      Inc(Index);
      Continue;
    end;
    if IsFenceStart(Line, Fence, FenceCount, Info) then
    begin
      Inc(Index);
      LineCount := 0;
      while Index < Length(ALines) do
      begin
        if IsFenceEnd(ALines[Index], Fence, FenceCount) then
        begin
          Inc(Index);
          Break;
        end;
        AddLine(CodeLines, ALines[Index]);
        Inc(Index);
      end;
      Block := Default(TMarkdownBlock);
      Block.Kind := mbCode;
      Block.QuoteLevel := AQuoteLevel;
      Block.Info := Info;
      SetLength(CodeLines, LineCount);
      Block.Text := JoinLines(CodeLines);
      AddBlock(Block);
      Continue;
    end;
    if TryAtxHeading(Line, HeadingLevel, Body) then
    begin
      Block := Default(TMarkdownBlock);
      Block.Kind := mbHeading;
      Block.Level := HeadingLevel;
      Block.QuoteLevel := AQuoteLevel;
      Block.Inlines := ParseMarkdownInlines(Body);
      AddBlock(Block);
      Inc(Index);
      Continue;
    end;
    if IsHorizontalRule(Line) then
    begin
      Block := Default(TMarkdownBlock);
      Block.Kind := mbRule;
      Block.QuoteLevel := AQuoteLevel;
      AddBlock(Block);
      Inc(Index);
      Continue;
    end;
    if (Index + 1 < Length(ALines)) and IsSetextUnderline(ALines[Index + 1], Level) and
      not IsBlockStarter(ALines, Index) then
    begin
      Block := Default(TMarkdownBlock);
      Block.Kind := mbHeading;
      Block.Level := Level;
      Block.QuoteLevel := AQuoteLevel;
      Block.Inlines := ParseMarkdownInlines(Line.Trim);
      AddBlock(Block);
      Inc(Index, 2);
      Continue;
    end;
    if IsQuoteLine(Line, Body) then
    begin
      LineCount := 0;
      while (Index < Length(ALines)) and IsQuoteLine(ALines[Index], Body) do
      begin
        AddLine(QuoteLines, Body);
        Inc(Index);
      end;
      SetLength(QuoteLines, LineCount);
      for QuotedBlock in ParseBlocks(QuoteLines, AQuoteLevel + 1) do
        AddBlock(QuotedBlock);
      Continue;
    end;
    if (Index + 1 < Length(ALines)) and (Pos('|', Line) > 0) and
      IsTableDelimiter(ALines[Index + 1], Aligns) then
    begin
      HeaderCells := SplitTableCells(Line);
      Block := Default(TMarkdownBlock);
      Block.Kind := mbTable;
      Block.QuoteLevel := AQuoteLevel;
      Block.TableHasHeader := True;
      SetLength(Block.Rows, 1);
      SetLength(Block.Rows[0], Length(HeaderCells));
      for J := 0 to High(HeaderCells) do
      begin
        Cell := Default(TMarkdownTableCell);
        Cell.Inlines := ParseMarkdownInlines(HeaderCells[J]);
        if J < Length(Aligns) then
          Cell.Align := Aligns[J];
        Block.Rows[0][J] := Cell;
      end;
      Inc(Index, 2);
      while (Index < Length(ALines)) and (Trim(ALines[Index]) <> '') and
        (Pos('|', ALines[Index]) > 0) do
      begin
        RowCells := SplitTableCells(ALines[Index]);
        SetLength(Row, Length(HeaderCells));
        for J := 0 to High(Row) do
        begin
          Cell := Default(TMarkdownTableCell);
          if J < Length(RowCells) then
            Cell.Inlines := ParseMarkdownInlines(RowCells[J]);
          if J < Length(Aligns) then
            Cell.Align := Aligns[J];
          Row[J] := Cell;
        end;
        SetLength(Block.Rows, Length(Block.Rows) + 1);
        Block.Rows[High(Block.Rows)] := Row;
        Inc(Index);
      end;
      AddBlock(Block);
      Continue;
    end;
    if TryListMarker(Line, Indent, Ordered, Ordinal, Body) then
    begin
      TaskState := 0;
      if (Length(Body) >= 3) and (Body[1] = '[') and (Body[3] = ']') and
        (Body[2] in [' ', 'x', 'X']) then
      begin
        if Body[2] in ['x', 'X'] then
          TaskState := 2
        else
          TaskState := 1;
        Body := Copy(Body, 5, MaxInt).TrimLeft;
      end;
      Inc(Index);
      while (Index < Length(ALines)) and (Trim(ALines[Index]) <> '') and
        (LeadingSpaces(ALines[Index]) > Indent) and
        not IsBlockStarter(ALines, Index) do
      begin
        Body := Body + ' ' + ALines[Index].Trim;
        Inc(Index);
      end;
      Block := Default(TMarkdownBlock);
      Block.Kind := mbListItem;
      Block.Level := Indent div 2;
      if Block.Level > 6 then
        Block.Level := 6;
      Block.Ordered := Ordered;
      Block.Ordinal := Ordinal;
      Block.TaskState := TaskState;
      Block.QuoteLevel := AQuoteLevel;
      Block.Inlines := ParseMarkdownInlines(Body);
      AddBlock(Block);
      Continue;
    end;
    if ParseStandaloneImage(Line, Alt, Target) then
    begin
      Block := Default(TMarkdownBlock);
      Block.Kind := mbImage;
      Block.QuoteLevel := AQuoteLevel;
      Block.Info := Alt;
      Block.Url := Target;
      AddBlock(Block);
      Inc(Index);
      Continue;
    end;
    if LeadingSpaces(Line) >= 4 then
    begin
      LineCount := 0;
      while Index < Length(ALines) do
      begin
        if Trim(ALines[Index]) = '' then
        begin
          AddLine(CodeLines, '');
          Inc(Index);
          Continue;
        end;
        if LeadingSpaces(ALines[Index]) >= 4 then
        begin
          AddLine(CodeLines, SkipSpaces(ALines[Index], 4));
          Inc(Index);
          Continue;
        end;
        Break;
      end;
      while (LineCount > 0) and (CodeLines[LineCount - 1] = '') do
        Dec(LineCount);
      Block := Default(TMarkdownBlock);
      Block.Kind := mbCode;
      Block.QuoteLevel := AQuoteLevel;
      SetLength(CodeLines, LineCount);
      Block.Text := JoinLines(CodeLines);
      AddBlock(Block);
      Continue;
    end;
    LineCount := 0;
    while (Index < Length(ALines)) and (Trim(ALines[Index]) <> '') and
      ((Index = 0) or not IsBlockStarter(ALines, Index)) do
    begin
      AddLine(ParaLines, ALines[Index]);
      Inc(Index);
    end;
    if LineCount = 0 then
    begin
      Inc(Index);
      Continue;
    end;
    Joined := '';
    for J := 0 to LineCount - 1 do
    begin
      if J > 0 then
      begin
        PrevLine := ParaLines[J - 1];
        if PrevLine.EndsWith('\') then
        begin
          if Joined.EndsWith('\') then
            Joined := Copy(Joined, 1, Length(Joined) - 1);
          Joined := Joined + #10;
        end
        else if PrevLine.EndsWith('  ') then
          Joined := Joined + #10
        else
          Joined := Joined + ' ';
      end;
      Joined := Joined + ParaLines[J].Trim;
    end;
    Block := Default(TMarkdownBlock);
    Block.Kind := mbParagraph;
    Block.QuoteLevel := AQuoteLevel;
    Block.Inlines := ParseMarkdownInlines(Joined);
    AddBlock(Block);
  end;
  SetLength(Result, BlockCount);
end;

function ParseMarkdown(const AText: string): TMarkdownDocument;
begin
  Result.Blocks := ParseBlocks(LinesFromText(AText), 0);
end;

function MarkdownPlainText(const ADocument: TMarkdownDocument): string;
var
  Block: TMarkdownBlock;
  Row: TMarkdownTableRow;
  Cell: TMarkdownTableCell;
  Index: Integer;
begin
  Result := '';
  for Block in ADocument.Blocks do
  begin
    case Block.Kind of
      mbHeading, mbParagraph, mbQuote:
        Result := Result + MarkdownInlineText(Block.Inlines) + #10;
      mbCode:
        Result := Result + Block.Text + #10;
      mbListItem:
        begin
          if Block.TaskState = 2 then
            Result := Result + '[x] '
          else if Block.TaskState = 1 then
            Result := Result + '[ ] '
          else if Block.Ordered then
            Result := Result + IntToStr(Block.Ordinal) + '. '
          else
            Result := Result + '- ';
          Result := Result + MarkdownInlineText(Block.Inlines) + #10;
        end;
      mbTable:
        for Row in Block.Rows do
        begin
          for Index := 0 to High(Row) do
          begin
            Cell := Row[Index];
            if Index > 0 then
              Result := Result + #9;
            Result := Result + MarkdownInlineText(Cell.Inlines);
          end;
          Result := Result + #10;
        end;
      mbImage:
        Result := Result + Block.Info + #10;
      mbRule:
        Result := Result + #10;
    end;
  end;
end;

function IsMarkdownFileName(const AFileName: string): Boolean;
var
  Extension: string;
begin
  Extension := LowerCase(ExtractFileExt(AFileName));
  Result := (Extension = '.md') or (Extension = '.markdown') or
    (Extension = '.mdown') or (Extension = '.mkd');
end;

end.
