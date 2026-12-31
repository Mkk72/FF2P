unit FF2P.Core.SearchText;

interface

uses
  System.SysUtils,
  System.RegularExpressions,
  FF2P.Core.FileSearch;

function DefaultContentSearchOptions: TContentSearchOptions;
function MatchesContentBytes(const AData: TBytes; const APattern: string;
  const AOptions: TContentSearchOptions; AMatchCase: Boolean): Boolean;
{ The regular expression that finds APattern under these options. False when the
  pattern is empty or is not a valid hex code. }
function TrySearchPattern(const APattern: string; const AOptions: TContentSearchOptions;
  AMatchCase: Boolean; out ARegex: string; out ARegexOptions: TRegExOptions): Boolean;
function FindTextMatch(const AText, APattern: string;
  const AOptions: TContentSearchOptions; AMatchCase: Boolean; AStart: Integer;
  AReverse: Boolean; out AIndex, ALength: Integer): Boolean;

implementation

uses
  System.Classes,
  System.StrUtils;

function DefaultContentSearchOptions: TContentSearchOptions;
begin
  Result := Default(TContentSearchOptions);
  Result.Encodings := [steAnsi, steUtf8];
end;

function DecodedMatches(const AText, APattern: string; const AOptions: TContentSearchOptions;
  AMatchCase: Boolean): Boolean;
var
  Pattern: string;
  Options: TRegExOptions;
begin
  Options := [roSingleLine];
  if not AMatchCase then
    Options := Options + [roIgnoreCase];
  if AOptions.UseRegex then
  begin
    Pattern := APattern;
    if AOptions.WholeWords then
      Pattern := '(?<!\w)(?:' + Pattern + ')(?!\w)';
    Result := TRegEx.IsMatch(AText, Pattern, Options);
    Exit;
  end;
  if AOptions.WholeWords then
  begin
    Pattern := '(?<!\w)' + TRegEx.Escape(APattern) + '(?!\w)';
    Result := TRegEx.IsMatch(AText, Pattern, Options);
    Exit;
  end;
  if AMatchCase then
    Result := ContainsStr(AText, APattern)
  else
    Result := ContainsText(AText, APattern);
end;

function HexPatternBytes(const AText: string; out ABytes: TBytes): Boolean;
var
  Clean: string;
  Index, HighDigit, LowDigit: Integer;
  Ch: Char;

  function DigitValue(ACh: Char): Integer;
  begin
    case ACh of
      '0'..'9': Result := Ord(ACh) - Ord('0');
      'a'..'f': Result := Ord(ACh) - Ord('a') + 10;
      'A'..'F': Result := Ord(ACh) - Ord('A') + 10;
    else
      Result := -1;
    end;
  end;

begin
  Clean := '';
  for Ch in AText do
    if not CharInSet(Ch, [' ', #9, #10, #13]) then
      Clean := Clean + Ch;
  if (Clean = '') or (Length(Clean) mod 2 <> 0) then
    Exit(False);
  SetLength(ABytes, Length(Clean) div 2);
  for Index := 0 to High(ABytes) do
  begin
    HighDigit := DigitValue(Clean[Index * 2 + 1]);
    LowDigit := DigitValue(Clean[Index * 2 + 2]);
    if (HighDigit < 0) or (LowDigit < 0) then
      Exit(False);
    ABytes[Index] := Byte((HighDigit shl 4) or LowDigit);
  end;
  Result := True;
end;

function HexPatternText(const AText: string; out AValue: string): Boolean;
var
  Bytes: TBytes;
begin
  AValue := '';
  if not HexPatternBytes(AText, Bytes) then
    Exit(False);
  AValue := TEncoding.Default.GetString(Bytes);
  Result := True;
end;

function BytesContain(const AData, ANeedle: TBytes): Boolean;
var
  Index, NeedleIndex: Integer;
  Same: Boolean;
begin
  Result := False;
  if Length(ANeedle) = 0 then
    Exit;
  for Index := 0 to Length(AData) - Length(ANeedle) do
  begin
    Same := True;
    for NeedleIndex := 0 to High(ANeedle) do
      if AData[Index + NeedleIndex] <> ANeedle[NeedleIndex] then
      begin
        Same := False;
        Break;
      end;
    if Same then
      Exit(True);
  end;
end;

function MatchesContentBytes(const AData: TBytes; const APattern: string;
  const AOptions: TContentSearchOptions; AMatchCase: Boolean): Boolean;
var
  Needle: TBytes;
  Encodings: TSearchTextEncodings;
  Encoding: TSearchTextEncoding;
  Text: string;
  Matched: Boolean;

  procedure TestEncoding(AEncoding: TEncoding);
  begin
    if Matched then
      Exit;
    Text := AEncoding.GetString(AData, 0, Length(AData));
    Matched := DecodedMatches(Text, APattern, AOptions, AMatchCase);
  end;

begin
  if AOptions.Hex then
  begin
    if not HexPatternBytes(APattern, Needle) then
      Exit(False);
    Result := BytesContain(AData, Needle);
    Exit;
  end;
  Matched := False;
  Encodings := AOptions.Encodings;
  if Encodings = [] then
    Encodings := [steAnsi, steUtf8];
  for Encoding in Encodings do
  begin
    case Encoding of
      steAnsi: TestEncoding(TEncoding.Default);
      steAscii: TestEncoding(TEncoding.ASCII);
      steUtf16: TestEncoding(TEncoding.Unicode);
      steUtf8: TestEncoding(TEncoding.UTF8);
    end;
    if Matched then
      Break;
  end;
  Result := Matched;
end;

function TrySearchPattern(const APattern: string; const AOptions: TContentSearchOptions;
  AMatchCase: Boolean; out ARegex: string; out ARegexOptions: TRegExOptions): Boolean;
var
  PlainPattern: string;
begin
  Result := False;
  if APattern = '' then
    Exit;
  PlainPattern := APattern;
  if AOptions.Hex and not HexPatternText(APattern, PlainPattern) then
    Exit;
  ARegexOptions := [roSingleLine];
  if not AMatchCase then
    ARegexOptions := ARegexOptions + [roIgnoreCase];
  if AOptions.UseRegex and not AOptions.Hex then
    ARegex := PlainPattern
  else
    ARegex := TRegEx.Escape(PlainPattern);
  if AOptions.WholeWords then
    ARegex := '(?<!\w)(?:' + ARegex + ')(?!\w)';
  Result := True;
end;

function FindTextMatch(const AText, APattern: string;
  const AOptions: TContentSearchOptions; AMatchCase: Boolean; AStart: Integer;
  AReverse: Boolean; out AIndex, ALength: Integer): Boolean;
var
  Pattern: string;
  Options: TRegExOptions;
  Matches: TMatchCollection;
  Match: TMatch;
  Position, MatchStart, MatchLength: Integer;
begin
  AIndex := 0;
  ALength := 0;
  Result := False;
  if not TrySearchPattern(APattern, AOptions, AMatchCase, Pattern, Options) then
    Exit;
  Matches := TRegEx.Matches(AText, Pattern, Options);
  MatchStart := -1;
  MatchLength := 0;
  for Match in Matches do
  begin
    Position := Match.Index - 1;
    if AReverse then
    begin
      if Position < AStart then
      begin
        MatchStart := Position;
        MatchLength := Match.Length;
      end;
    end
    else if Position >= AStart then
    begin
      MatchStart := Position;
      MatchLength := Match.Length;
      Break;
    end;
  end;
  if MatchStart < 0 then
    Exit;
  AIndex := MatchStart;
  ALength := MatchLength;
  Result := True;
end;

end.
