unit FF2P.Core.TextDocument;

interface

uses
  System.SysUtils,
  FF2P.Core.Lister;

type
  TTextLine = record
    Text: string;
    Ending: string;
  end;

  { A text file decoded without losses. Encoding is never veAuto here. }
  TTextDocument = record
    Encoding: TViewerEncoding;
    HasBom: Boolean;
    Ending: string;
    Lines: TArray<TTextLine>;
    function Text: string;
  end;

{ False when the bytes cannot be written back exactly as they were read:
  such a file is binary or uses another encoding and must not be edited. }
function TryDecodeDocument(const ABytes: TBytes; AEncoding: TViewerEncoding;
  out ADocument: TTextDocument): Boolean;
{ Untouched lines keep their own endings, new lines get the prevailing one. }
function WithText(const ADocument: TTextDocument; const AText: string): TTextDocument;
{ False when the encoding has no room for some characters of the text. }
function TryEncodeDocument(const ADocument: TTextDocument; out ABytes: TBytes): Boolean;
function SplitTextLines(const AText: string): TArray<TTextLine>;
{ The same text with CRLF endings, the only ones an edit control works with. }
function NormalizeEndings(const AText: string): string;

implementation

uses
  System.Math;

const
  CrLf = #13#10;

function EncodingFor(AKind: TViewerEncoding): TEncoding;
begin
  case AKind of
    veAnsi: Result := TEncoding.Default;
    veUtf16Le: Result := TEncoding.Unicode;
    veUtf16Be: Result := TEncoding.BigEndianUnicode;
  else
    Result := TEncoding.UTF8;
  end;
end;

function StartsWithBytes(const ABytes, APrefix: TBytes): Boolean;
begin
  Result := (Length(APrefix) > 0) and (Length(ABytes) >= Length(APrefix)) and
    CompareMem(@ABytes[0], @APrefix[0], Length(APrefix));
end;

function SameBytes(const ALeft, ARight: TBytes): Boolean;
begin
  Result := (Length(ALeft) = Length(ARight)) and
    ((Length(ALeft) = 0) or CompareMem(@ALeft[0], @ARight[0], Length(ALeft)));
end;

function TryDecode(const ABytes: TBytes; AKind: TViewerEncoding; out AText: string): Boolean;
var
  Encoding: TEncoding;
begin
  AText := '';
  if Length(ABytes) = 0 then
    Exit(True);
  Encoding := EncodingFor(AKind);
  try
    AText := Encoding.GetString(ABytes);
    // An edit control stops at the null character, so the rest would be lost.
    Result := (Pos(#0, AText) = 0) and SameBytes(Encoding.GetBytes(AText), ABytes);
  except
    on EEncodingError do
      Result := False;
  end;
end;

function SplitTextLines(const AText: string): TArray<TTextLine>;
var
  Start, Index, Count: Integer;
  Line: TTextLine;
begin
  SetLength(Result, 64);
  Count := 0;
  Start := 1;
  Index := 1;
  while Index <= Length(AText) do
  begin
    if (AText[Index] <> #13) and (AText[Index] <> #10) then
    begin
      Inc(Index);
      Continue;
    end;
    Line.Text := Copy(AText, Start, Index - Start);
    if (AText[Index] = #13) and (Index < Length(AText)) and (AText[Index + 1] = #10) then
      Line.Ending := CrLf
    else
      Line.Ending := AText[Index];
    Inc(Index, Length(Line.Ending));
    Start := Index;
    if Count = Length(Result) then
      SetLength(Result, Count * 2);
    Result[Count] := Line;
    Inc(Count);
  end;
  Line.Text := Copy(AText, Start, MaxInt);
  Line.Ending := '';
  SetLength(Result, Count + 1);
  Result[Count] := Line;
end;

function JoinLines(const ALines: TArray<TTextLine>; const AEnding: string): string;
var
  Builder: TStringBuilder;
  Line: TTextLine;
begin
  Builder := TStringBuilder.Create;
  try
    for Line in ALines do
    begin
      Builder.Append(Line.Text);
      if (AEnding <> '') and (Line.Ending <> '') then
        Builder.Append(AEnding)
      else
        Builder.Append(Line.Ending);
    end;
    Result := Builder.ToString;
  finally
    Builder.Free;
  end;
end;

function NormalizeEndings(const AText: string): string;
begin
  Result := JoinLines(SplitTextLines(AText), CrLf);
end;

function PrevailingEnding(const ALines: TArray<TTextLine>): string;
const
  Endings: array[0..2] of string = (CrLf, #10, #13);
var
  Counts: array[0..2] of Integer;
  Line: TTextLine;
  Index, Best: Integer;
begin
  FillChar(Counts, SizeOf(Counts), 0);
  for Line in ALines do
    for Index := 0 to High(Endings) do
      if Line.Ending = Endings[Index] then
        Inc(Counts[Index]);
  Best := 0;
  for Index := 1 to High(Endings) do
    if Counts[Index] > Counts[Best] then
      Best := Index;
  Result := Endings[Best];
end;

function TTextDocument.Text: string;
begin
  Result := JoinLines(Lines, '');
end;

function TryDecodeDocument(const ABytes: TBytes; AEncoding: TViewerEncoding;
  out ADocument: TTextDocument): Boolean;
const
  Marked: array[0..2] of TViewerEncoding = (veUtf8, veUtf16Le, veUtf16Be);
  Guesses: array[0..1] of TViewerEncoding = (veUtf8, veAnsi);
var
  Kind: TViewerEncoding;
  Preamble: TBytes;
  Text: string;
begin
  ADocument := Default(TTextDocument);
  ADocument.Encoding := AEncoding;
  Text := '';
  Result := False;
  for Kind in Marked do
  begin
    Preamble := EncodingFor(Kind).GetPreamble;
    if ((AEncoding = veAuto) or (AEncoding = Kind)) and StartsWithBytes(ABytes, Preamble) then
    begin
      ADocument.Encoding := Kind;
      ADocument.HasBom := True;
      Result := TryDecode(Copy(ABytes, Length(Preamble), MaxInt), Kind, Text);
      Break;
    end;
  end;
  if not ADocument.HasBom then
    if AEncoding <> veAuto then
      Result := TryDecode(ABytes, AEncoding, Text)
    else
      for Kind in Guesses do
      begin
        ADocument.Encoding := Kind;
        Result := TryDecode(ABytes, Kind, Text);
        if Result then
          Break;
      end;
  if not Result then
    Exit;
  ADocument.Lines := SplitTextLines(Text);
  ADocument.Ending := PrevailingEnding(ADocument.Lines);
end;

function WithText(const ADocument: TTextDocument; const AText: string): TTextDocument;
var
  Old, New: TArray<TTextLine>;
  Head, Tail, Common, Index: Integer;
begin
  Result := ADocument;
  Old := ADocument.Lines;
  New := SplitTextLines(AText);
  Common := Min(Length(Old), Length(New));
  Head := 0;
  while (Head < Common) and (Old[Head].Text = New[Head].Text) do
    Inc(Head);
  Tail := 0;
  while (Tail < Common - Head) and
    (Old[High(Old) - Tail].Text = New[High(New) - Tail].Text) do
    Inc(Tail);
  for Index := 0 to High(New) - 1 do
  begin
    New[Index].Ending := '';
    if Index < Head then
      New[Index].Ending := Old[Index].Ending
    else if Index > High(New) - Tail then
      New[Index].Ending := Old[High(Old) - (High(New) - Index)].Ending;
    if New[Index].Ending = '' then
      New[Index].Ending := ADocument.Ending;
  end;
  Result.Lines := New;
end;

function TryEncodeDocument(const ADocument: TTextDocument; out ABytes: TBytes): Boolean;
var
  Encoding: TEncoding;
  Text: string;
begin
  Encoding := EncodingFor(ADocument.Encoding);
  Text := ADocument.Text;
  ABytes := nil;
  try
    ABytes := Encoding.GetBytes(Text);
    Result := (Text = '') or (Encoding.GetString(ABytes) = Text);
  except
    on EEncodingError do
      Result := False;
  end;
  if Result and ADocument.HasBom then
    ABytes := Encoding.GetPreamble + ABytes;
end;

end.
