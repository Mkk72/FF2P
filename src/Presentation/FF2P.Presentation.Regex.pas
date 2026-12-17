unit FF2P.Presentation.Regex;

interface

uses
  System.SysUtils;

type
  TTextRegexFlag = (trfIgnoreCase, trfMultiLine, trfSingleLine);
  TTextRegexFlags = set of TTextRegexFlag;

  TRegexMatch = record
    Success: Boolean;
    Index, Length: Integer;
    Groups: TArray<string>;
  end;

  IRegexEngine = interface
    function Match(const AText, APattern: string; const AOptions: TTextRegexFlags;
      out AMatch: TRegexMatch; out AError: string): Boolean;
    function Replace(const AText, APattern, AReplacement: string;
      const AOptions: TTextRegexFlags; AReplaceFirst: Boolean;
      out AResult, AError: string): Boolean;
    function Substitute(const AText, APattern, AReplacement: string;
      const AOptions: TTextRegexFlags; out AResult, AError: string): Boolean;
  end;

  TPcreRegexEngine = class(TInterfacedObject, IRegexEngine)
  public
    function Match(const AText, APattern: string; const AOptions: TTextRegexFlags;
      out AMatch: TRegexMatch; out AError: string): Boolean;
    function Replace(const AText, APattern, AReplacement: string;
      const AOptions: TTextRegexFlags; AReplaceFirst: Boolean;
      out AResult, AError: string): Boolean;
    function Substitute(const AText, APattern, AReplacement: string;
      const AOptions: TTextRegexFlags; out AResult, AError: string): Boolean;
  end;

function DefaultRegexEngine: IRegexEngine;
function RegexEscapeLiteral(const AText: string): string;
function RegexEscapeReplacement(const AText: string): string;

implementation

uses
  System.RegularExpressions;

function ToRegExOptions(const AOptions: TTextRegexFlags): TRegExOptions;
begin
  Result := [];
  if trfIgnoreCase in AOptions then
    Include(Result, TRegExOption.roIgnoreCase);
  if trfMultiLine in AOptions then
    Include(Result, TRegExOption.roMultiLine);
  if trfSingleLine in AOptions then
    Include(Result, TRegExOption.roSingleLine);
end;

function TPcreRegexEngine.Match(const AText, APattern: string;
  const AOptions: TTextRegexFlags; out AMatch: TRegexMatch; out AError: string): Boolean;
var
  RegEx: TRegEx;
  ResultMatch: TMatch;
  Index: Integer;
begin
  AMatch := Default(TRegexMatch);
  AError := '';
  try
    RegEx := TRegEx.Create(APattern, ToRegExOptions(AOptions));
    ResultMatch := RegEx.Match(AText);
    AMatch.Success := ResultMatch.Success;
    AMatch.Index := ResultMatch.Index;
    AMatch.Length := ResultMatch.Length;
    SetLength(AMatch.Groups, ResultMatch.Groups.Count);
    for Index := 0 to ResultMatch.Groups.Count - 1 do
      AMatch.Groups[Index] := ResultMatch.Groups[Index].Value;
  except
    on Error: Exception do
    begin
      AError := Error.Message;
      Exit(False);
    end;
  end;
  Result := True;
end;

function TPcreRegexEngine.Replace(const AText, APattern, AReplacement: string;
  const AOptions: TTextRegexFlags; AReplaceFirst: Boolean;
  out AResult, AError: string): Boolean;
var
  RegEx: TRegEx;
  Options: TRegExOptions;
  Found: TMatch;
begin
  AResult := AText;
  AError := '';
  Options := ToRegExOptions(AOptions);
  try
    RegEx := TRegEx.Create(APattern, Options);
    if AReplaceFirst then
    begin
      Found := RegEx.Match(AText);
      if Found.Success then
        AResult := Copy(AText, 1, Found.Index - 1) + Found.Result(AReplacement) +
          Copy(AText, Found.Index + Found.Length, MaxInt);
    end
    else
      AResult := RegEx.Replace(AText, AReplacement);
  except
    on Error: Exception do
    begin
      AError := Error.Message;
      Exit(False);
    end;
  end;
  Result := True;
end;

function TPcreRegexEngine.Substitute(const AText, APattern, AReplacement: string;
  const AOptions: TTextRegexFlags; out AResult, AError: string): Boolean;
var
  RegEx: TRegEx;
  Found: TMatch;
begin
  AResult := AText;
  AError := '';
  try
    RegEx := TRegEx.Create(APattern, ToRegExOptions(AOptions));
    Found := RegEx.Match(AText);
    if Found.Success then
      AResult := Found.Result(AReplacement);
  except
    on Error: Exception do
    begin
      AError := Error.Message;
      Exit(False);
    end;
  end;
  Result := True;
end;

function DefaultRegexEngine: IRegexEngine;
begin
  Result := TPcreRegexEngine.Create;
end;

function RegexEscapeLiteral(const AText: string): string;
var
  Ch: Char;
begin
  Result := '';
  for Ch in AText do
  begin
    if Pos(Ch, '\^$.|?*+()[]{}') > 0 then
      Result := Result + '\';
    Result := Result + Ch;
  end;
end;

function RegexEscapeReplacement(const AText: string): string;
begin
  Result := StringReplace(AText, '$', '$$', [rfReplaceAll]);
end;

end.
