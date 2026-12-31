unit FF2P.Core.TextReplace;

interface

uses
  FF2P.Core.FileSearch,
  FF2P.Core.TextEdits;

type
  TReplaceQuery = record
    Find, Replacement: string;
    Options: TContentSearchOptions;
    MatchCase: Boolean;
  end;

  { Change is applied first, the selection is counted in the changed text. }
  TReplaceStep = record
    Change: TTextChange;
    Found: Boolean;
    SelStart, SelLength: Integer;
  end;

{ Replaces the selection when it is a match and goes to the next match, round
  the end of the text. A selection that is not a match is left alone. }
function PlanReplaceNext(const AText: string; ASelStart, ASelLength: Integer;
  const AQuery: TReplaceQuery): TReplaceStep;
{ One change for all matches, so that one undo takes everything back. }
function PlanReplaceAll(const AText: string; const AQuery: TReplaceQuery;
  out ACount: Integer): TTextChange;

implementation

uses
  System.SysUtils,
  System.RegularExpressions,
  FF2P.Core.SearchText;

function TryQueryRegex(const AQuery: TReplaceQuery; out ARegex: TRegEx): Boolean;
var
  Pattern: string;
  Options: TRegExOptions;
begin
  Result := TrySearchPattern(AQuery.Find, AQuery.Options, AQuery.MatchCase, Pattern, Options);
  if Result then
    ARegex := TRegEx.Create(Pattern, Options + [roNotEmpty]);
end;

{ Group references such as $1 work only for regular expressions. }
function ReplacementFor(const AMatch: TMatch; const AQuery: TReplaceQuery): string;
begin
  if AQuery.Options.UseRegex then
    Result := AMatch.Result(AQuery.Replacement)
  else
    Result := AQuery.Replacement;
end;

function PlanReplaceNext(const AText: string; ASelStart, ASelLength: Integer;
  const AQuery: TReplaceQuery): TReplaceStep;
var
  Regex: TRegEx;
  Match: TMatch;
  Text: string;
  From: Integer;
begin
  Result := Default(TReplaceStep);
  if not TryQueryRegex(AQuery, Regex) then
    Exit;
  Text := AText;
  From := ASelStart;
  Match := Regex.Match(Text, From + 1);
  if Match.Success and (ASelLength > 0) and (Match.Index = ASelStart + 1) and
    (Match.Length = ASelLength) then
  begin
    Result.Change.Start := ASelStart;
    Result.Change.Length := ASelLength;
    Result.Change.Replacement := ReplacementFor(Match, AQuery);
    Result.Change.Changed := True;
    Text := AText.Substring(0, ASelStart) + Result.Change.Replacement +
      AText.Substring(ASelStart + ASelLength);
    From := ASelStart + Result.Change.Replacement.Length;
    Match := Regex.Match(Text, From + 1);
  end;
  if not Match.Success and (From > 0) then
    Match := Regex.Match(Text);
  Result.Found := Match.Success;
  if Result.Found then
  begin
    Result.SelStart := Match.Index - 1;
    Result.SelLength := Match.Length;
  end;
end;

function PlanReplaceAll(const AText: string; const AQuery: TReplaceQuery;
  out ACount: Integer): TTextChange;
var
  Regex: TRegEx;
  Match: TMatch;
  Builder: TStringBuilder;
  Last: Integer;
begin
  Result := Default(TTextChange);
  ACount := 0;
  if not TryQueryRegex(AQuery, Regex) then
    Exit;
  Builder := TStringBuilder.Create;
  try
    Last := 0;
    // One by one: a match can build its replacement only until the next search.
    Match := Regex.Match(AText);
    while Match.Success do
    begin
      if ACount = 0 then
        Result.Start := Match.Index - 1
      else
        Builder.Append(AText, Last, Match.Index - 1 - Last);
      Builder.Append(ReplacementFor(Match, AQuery));
      Last := Match.Index - 1 + Match.Length;
      Inc(ACount);
      Match := Match.NextMatch;
    end;
    if ACount = 0 then
      Exit;
    Result.Length := Last - Result.Start;
    Result.Replacement := Builder.ToString;
    Result.Changed := Result.Replacement <> AText.Substring(Result.Start, Result.Length);
  finally
    Builder.Free;
  end;
end;

end.
