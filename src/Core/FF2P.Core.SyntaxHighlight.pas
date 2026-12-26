unit FF2P.Core.SyntaxHighlight;

interface

uses
  System.SysUtils;

type
  THighlightKind = (hlkPlain, hlkKeyword, hlkType, hlkBuiltin, hlkString,
    hlkNumber, hlkComment, hlkOperator, hlkPunctuation, hlkVariable,
    hlkAttributeName, hlkAttributeValue, hlkTag, hlkKey, hlkPreprocessor,
    hlkConstant, hlkDecorator, hlkFunction, hlkInserted, hlkDeleted,
    hlkMeta, hlkDirective, hlkProperty, hlkSelector);

  THighlightToken = record
    Kind: THighlightKind;
    Text: string;
  end;

  THighlightLine = TArray<THighlightToken>;
  THighlightLines = TArray<THighlightLine>;

function HighlightLanguageName(const AInfo: string): string;
function DetectHighlightLanguage(const ACode: string): string;
function HighlightLanguageFor(const ACode, AInfo: string): string;
function HighlightCode(const ACode, ALanguageInfo: string): THighlightLines;
function SupportedHighlightLanguages: TArray<string>;

implementation

uses
  System.Generics.Collections;

type
  THighlightFamily = (hfPlain, hfPascal, hfCLike, hfPython, hfSql, hfJson,
    hfMarkup, hfCss, hfShell, hfPowerShell, hfRuby, hfLua, hfYaml, hfToml,
    hfDiff, hfBatch);

  THighlighter = class
  private
    FCode: string;
    FPos: Integer;
    FLanguage: string;
    FFamily: THighlightFamily;
    FIgnoreCase: Boolean;
    FWords: TDictionary<string, THighlightKind>;
    FOutput: TArray<THighlightToken>;
    procedure AppendToken(AKind: THighlightKind; const AText: string);
    procedure Emit(AKind: THighlightKind; AStart, AEndExclusive: Integer);
    procedure EmitWhitespace;
    function Peek(AOffset: Integer): Char;
    function StartsAt(const AText: string): Boolean;
    function ReadWord(out AWord: string): Boolean;
    function IsLang(const AValues: array of string): Boolean;
    procedure EmitWordKind(const AWord: string);
    procedure EmitOperatorRun;
    procedure EmitNumber;
    procedure EmitQuoted(AQuote: Char; ADoubled, AEscape, AMultiline: Boolean);
    procedure EmitLineComment(const AMarker: string);
    procedure EmitBlockComment(const AOpen, AClose: string;
      ADirectiveAllowed: Boolean);
    procedure BuildWords;
    procedure InitLanguage;
    procedure TokenizePascal;
    procedure TokenizeCLike;
    procedure TokenizePython;
    procedure TokenizeSql;
    procedure TokenizeJson;
    procedure TokenizeMarkup;
    procedure TokenizeCss;
    procedure TokenizeShell;
    procedure TokenizePowerShell;
    procedure TokenizeRuby;
    procedure TokenizeLua;
    procedure TokenizeYaml;
    procedure TokenizeToml;
    procedure TokenizeDiff;
    procedure TokenizeBatch;
    procedure Tokenize;
  public
    constructor Create(const ACode, ALanguage: string);
    destructor Destroy; override;
    function Run: THighlightLines;
  end;

function NormalizeNewlines(const AText: string): string;
begin
  Result := AText.Replace(#13#10, #10).Replace(#13, #10);
end;

function SplitPlainLines(const AText: string): THighlightLines;
var
  Start, Index, LineIndex: Integer;
  Token: THighlightToken;
begin
  Result := nil;
  SetLength(Result, 1);
  LineIndex := 0;
  Start := 1;
  for Index := 1 to Length(AText) do
    if AText[Index] = #10 then
    begin
      Token.Kind := hlkPlain;
      Token.Text := Copy(AText, Start, Index - Start);
      if Token.Text <> '' then
      begin
        SetLength(Result[LineIndex], Length(Result[LineIndex]) + 1);
        Result[LineIndex][High(Result[LineIndex])] := Token;
      end;
      Inc(LineIndex);
      SetLength(Result, LineIndex + 1);
      Start := Index + 1;
    end;
  if Start <= Length(AText) then
  begin
    Token.Kind := hlkPlain;
    Token.Text := Copy(AText, Start, MaxInt);
    if Token.Text <> '' then
    begin
      SetLength(Result[LineIndex], Length(Result[LineIndex]) + 1);
      Result[LineIndex][High(Result[LineIndex])] := Token;
    end;
  end;
end;

function HighlightLanguageName(const AInfo: string): string;
var
  S: string;
begin
  S := LowerCase(Trim(AInfo));
  if S.StartsWith('language-') then
    Delete(S, 1, 9);
  if S.StartsWith('{.') and S.EndsWith('}') then
    S := Copy(S, 3, Length(S) - 3);
  if Pos(' ', S) > 0 then
    S := Copy(S, 1, Pos(' ', S) - 1);
  if Pos(#9, S) > 0 then
    S := Copy(S, 1, Pos(#9, S) - 1);
  if (S = 'pascal') or (S = 'pas') or (S = 'dpr') or (S = 'dpk') or
    (S = 'delphi') or (S = 'objectpascal') or (S = 'object-pascal') or
    (S = 'delphipascal') or (S = 'pp') then
    Result := 'pascal'
  else if S = 'c' then
    Result := 'c'
  else if (S = 'cpp') or (S = 'c++') or (S = 'cc') or (S = 'cxx') or
    (S = 'hpp') or (S = 'hh') or (S = 'hxx') or (S = 'ino') or
    (S = 'cplusplus') then
    Result := 'cpp'
  else if (S = 'csharp') or (S = 'c#') or (S = 'cs') or (S = 'dotnet') then
    Result := 'csharp'
  else if (S = 'java') then
    Result := 'java'
  else if (S = 'kotlin') or (S = 'kt') or (S = 'kts') then
    Result := 'kotlin'
  else if (S = 'scala') or (S = 'sc') then
    Result := 'scala'
  else if S = 'dart' then
    Result := 'dart'
  else if S = 'swift' then
    Result := 'swift'
  else if (S = 'javascript') or (S = 'js') or (S = 'jsx') or (S = 'node') or
    (S = 'nodejs') then
    Result := 'javascript'
  else if (S = 'typescript') or (S = 'ts') or (S = 'tsx') then
    Result := 'typescript'
  else if (S = 'python') or (S = 'py') or (S = 'python3') or (S = 'py3') then
    Result := 'python'
  else if (S = 'go') or (S = 'golang') then
    Result := 'go'
  else if (S = 'rust') or (S = 'rs') then
    Result := 'rust'
  else if (S = 'php') or (S = 'phtml') then
    Result := 'php'
  else if (S = 'ruby') or (S = 'rb') then
    Result := 'ruby'
  else if S = 'lua' then
    Result := 'lua'
  else if (S = 'r') or (S = 'rscript') then
    Result := 'r'
  else if (S = 'perl') or (S = 'pl') or (S = 'pm') then
    Result := 'perl'
  else if (S = 'sql') or (S = 'mysql') or (S = 'postgres') or
    (S = 'postgresql') or (S = 'sqlite') or (S = 'plsql') or (S = 'tsql') or
    (S = 'mssql') or (S = 'oracle') then
    Result := 'sql'
  else if (S = 'json') or (S = 'jsonc') or (S = 'json5') then
    Result := 'json'
  else if (S = 'html') or (S = 'htm') or (S = 'xhtml') then
    Result := 'html'
  else if (S = 'xml') or (S = 'svg') or (S = 'xaml') then
    Result := 'xml'
  else if (S = 'css') or (S = 'scss') or (S = 'sass') or (S = 'less') then
    Result := 'css'
  else if (S = 'bash') or (S = 'sh') or (S = 'zsh') or (S = 'ksh') or
    (S = 'shell') or (S = 'console') or (S = 'shellscript') then
    Result := 'bash'
  else if (S = 'dockerfile') or (S = 'docker') then
    Result := 'dockerfile'
  else if (S = 'makefile') or (S = 'make') or (S = 'mk') then
    Result := 'makefile'
  else if (S = 'powershell') or (S = 'ps1') or (S = 'pwsh') or
    (S = 'posh') then
    Result := 'powershell'
  else if (S = 'yaml') or (S = 'yml') then
    Result := 'yaml'
  else if S = 'toml' then
    Result := 'toml'
  else if (S = 'ini') or (S = 'cfg') or (S = 'conf') or (S = 'properties') or
    (S = 'editorconfig') or (S = 'env') or (S = 'gitconfig') then
    Result := 'ini'
  else if (S = 'diff') or (S = 'patch') then
    Result := 'diff'
  else if (S = 'batch') or (S = 'bat') or (S = 'cmd') or (S = 'dosbatch') then
    Result := 'batch'
  else
    Result := '';
end;

function SupportedHighlightLanguages: TArray<string>;
begin
  Result := ['pascal', 'c', 'cpp', 'csharp', 'java', 'kotlin', 'scala', 'dart',
    'swift', 'javascript', 'typescript', 'python', 'go', 'rust', 'php', 'ruby',
    'lua', 'r', 'perl', 'sql', 'json', 'html', 'xml', 'css', 'bash',
    'powershell', 'batch', 'yaml', 'toml', 'ini', 'diff', 'dockerfile',
    'makefile'];
end;

function OnlyWords(const AText: string): string;
var
  Index: Integer;
  C: Char;
begin
  Result := AText;
  for Index := 1 to Length(Result) do
  begin
    C := Result[Index];
    if not (C in ['A'..'Z', 'a'..'z', '0'..'9', '_']) then
      Result[Index] := ' ';
  end;
end;

function HasWord(const AWords, AWordLower: string): Boolean;
begin
  Result := Pos(' ' + AWordLower + ' ', ' ' + AWords + ' ') > 0;
end;

function DetectHighlightLanguage(const ACode: string): string;
var
  Text, Lower, Words, FirstLine: string;
  P: Integer;
begin
  Result := '';
  Text := NormalizeNewlines(ACode);
  if Trim(Text) = '' then
    Exit;
  Lower := LowerCase(Text);
  FirstLine := Lower;
  P := Pos(#10, FirstLine);
  if P > 0 then
    FirstLine := Copy(FirstLine, 1, P - 1);
  if FirstLine.StartsWith('#!') then
  begin
    if (Pos('python', FirstLine) > 0) then
      Exit('python');
    if (Pos('pwsh', FirstLine) > 0) or (Pos('powershell', FirstLine) > 0) then
      Exit('powershell');
    if Pos('node', FirstLine) > 0 then
      Exit('javascript');
    if Pos('ruby', FirstLine) > 0 then
      Exit('ruby');
    if Pos('lua', FirstLine) > 0 then
      Exit('lua');
    if Pos('php', FirstLine) > 0 then
      Exit('php');
    Exit('bash');
  end;
  if Pos('<?php', Lower) > 0 then
    Exit('php');
  if (Pos('<!doctype html', Lower) > 0) or (Pos('<html', Lower) > 0) then
    Exit('html');
  if Pos('<?xml', Lower) > 0 then
    Exit('xml');
  if (Pos('diff --git', Lower) > 0) or
    ((Pos('@@ ', Lower) > 0) and (Pos('+++ ', Lower) > 0) and
    (Pos('--- ', Lower) > 0)) then
    Exit('diff');
  Words := OnlyWords(Lower);
  if HasWord(Words, 'begin') and
    (HasWord(Words, 'procedure') or HasWord(Words, 'function') or
    HasWord(Words, 'program') or HasWord(Words, 'unit') or
    HasWord(Words, 'implementation') or HasWord(Words, 'uses')) then
    Exit('pascal');
  if (Trim(Text).StartsWith('{') or Trim(Text).StartsWith('[')) and
    (Pos('":', Lower) > 0) and (Pos(';', Text) = 0) and
    (Pos('{', Text) = 1) then
    Exit('json');
  if HasWord(Words, 'select') and
    (HasWord(Words, 'from') or HasWord(Words, 'where') or
    HasWord(Words, 'insert') or HasWord(Words, 'update') or
    HasWord(Words, 'delete')) then
    Exit('sql');
  if Pos('#include', Lower) > 0 then
  begin
    if (Pos('std::', Lower) > 0) or (Pos('cout', Lower) > 0) or
      (Pos('template<', Lower) > 0) then
      Exit('cpp');
    Exit('c');
  end;
  if Pos('using system', Lower) > 0 then
    Exit('csharp');
  if Pos('public static void main', Lower) > 0 then
    Exit('java');
  if (Pos('def ', Lower) > 0) or (Pos('import ', Lower) = 1) or
    (Pos('from ', Lower) = 1) then
    Exit('python');
  if (Pos('package main', Lower) > 0) or (Pos('func main', Lower) > 0) then
    Exit('go');
  if (Pos('fn main', Lower) > 0) or (Pos('println!', Lower) > 0) then
    Exit('rust');
  if (Pos('const ', Lower) > 0) or (Pos('let ', Lower) > 0) or
    (Pos('=>', Lower) > 0) or (Pos('console.log', Lower) > 0) or
    (Pos('function ', Lower) > 0) then
  begin
    if (Pos(': string', Lower) > 0) or (Pos(': number', Lower) > 0) or
      (Pos('interface ', Lower) > 0) then
      Exit('typescript');
    Exit('javascript');
  end;
  if (Pos('<', Text) > 0) and (Pos('>', Text) > 0) and
    (Pos('</', Lower) > 0) then
    Exit('html');
  if (Pos('{', Text) > 0) and (Pos(':', Text) > 0) and (Pos(';', Text) > 0) and
    ((Pos('color', Lower) > 0) or (Pos('background', Lower) > 0) or
    (Pos('margin', Lower) > 0)) then
    Exit('css');
  if (Pos('def ', Lower) > 0) and HasWord(Words, 'end') then
    Exit('ruby');
  if (Pos('function ', Lower) > 0) and HasWord(Words, 'end') then
    Exit('lua');
end;

function HighlightLanguageFor(const ACode, AInfo: string): string;
begin
  Result := HighlightLanguageName(AInfo);
  if (Result = '') and (Trim(AInfo) = '') then
    Result := DetectHighlightLanguage(ACode);
end;

function HighlightCode(const ACode, ALanguageInfo: string): THighlightLines;
var
  Text, Lang: string;
  Highlighter: THighlighter;
begin
  Text := NormalizeNewlines(ACode);
  Lang := HighlightLanguageName(ALanguageInfo);
  if (Lang = '') and (Trim(ALanguageInfo) = '') then
    Lang := DetectHighlightLanguage(Text);
  if Lang = '' then
    Exit(SplitPlainLines(Text));
  Highlighter := THighlighter.Create(Text, Lang);
  try
    Result := Highlighter.Run;
  finally
    Highlighter.Free;
  end;
end;

{ THighlighter }

constructor THighlighter.Create(const ACode, ALanguage: string);
begin
  inherited Create;
  FCode := ACode;
  FLanguage := ALanguage;
  FWords := TDictionary<string, THighlightKind>.Create;
  FPos := 1;
  InitLanguage;
end;

destructor THighlighter.Destroy;
begin
  FWords.Free;
  inherited;
end;

procedure THighlighter.InitLanguage;
begin
  if FLanguage = 'pascal' then
    FFamily := hfPascal
  else if (FLanguage = 'c') or (FLanguage = 'cpp') or (FLanguage = 'csharp') or
    (FLanguage = 'java') or (FLanguage = 'kotlin') or (FLanguage = 'scala') or
    (FLanguage = 'dart') or (FLanguage = 'swift') or
    (FLanguage = 'javascript') or (FLanguage = 'typescript') or
    (FLanguage = 'go') or (FLanguage = 'rust') or (FLanguage = 'php') then
    FFamily := hfCLike
  else if FLanguage = 'python' then
    FFamily := hfPython
  else if FLanguage = 'sql' then
    FFamily := hfSql
  else if FLanguage = 'json' then
    FFamily := hfJson
  else if (FLanguage = 'html') or (FLanguage = 'xml') then
    FFamily := hfMarkup
  else if FLanguage = 'css' then
    FFamily := hfCss
  else if (FLanguage = 'bash') or (FLanguage = 'dockerfile') or
    (FLanguage = 'makefile') then
    FFamily := hfShell
  else if FLanguage = 'powershell' then
    FFamily := hfPowerShell
  else if (FLanguage = 'ruby') or (FLanguage = 'r') or (FLanguage = 'perl') then
    FFamily := hfRuby
  else if FLanguage = 'lua' then
    FFamily := hfLua
  else if FLanguage = 'yaml' then
    FFamily := hfYaml
  else if (FLanguage = 'toml') or (FLanguage = 'ini') then
    FFamily := hfToml
  else if FLanguage = 'diff' then
    FFamily := hfDiff
  else if FLanguage = 'batch' then
    FFamily := hfBatch
  else
    FFamily := hfPlain;
  FIgnoreCase := (FLanguage = 'pascal') or (FLanguage = 'sql') or
    (FLanguage = 'powershell') or (FLanguage = 'batch') or
    (FLanguage = 'html') or (FLanguage = 'xml') or (FLanguage = 'css') or
    (FLanguage = 'dockerfile') or (FLanguage = 'yaml') or
    (FLanguage = 'toml') or (FLanguage = 'ini');
  BuildWords;
end;

procedure THighlighter.BuildWords;
var
  P, Start, WStart: Integer;
  W: string;

  procedure Add(const AList: string; AKind: THighlightKind);
  begin
    P := 1;
    while P <= Length(AList) do
    begin
      while (P <= Length(AList)) and (AList[P] <= ' ') do
        Inc(P);
      if P > Length(AList) then
        Break;
      WStart := P;
      while (P <= Length(AList)) and (AList[P] > ' ') do
        Inc(P);
      W := Copy(AList, WStart, P - WStart);
      if FIgnoreCase then
        W := LowerCase(W);
      FWords.AddOrSetValue(W, AKind);
    end;
  end;

  procedure AddCCommon;
  begin
    Add('break case continue default do else for goto if return sizeof static ' +
      'struct switch typedef union volatile while const enum extern inline ' +
      'register restrict _Alignas _Alignof _Atomic _Bool _Complex _Generic ' +
      '_Imaginary _Noreturn _Static_assert _Thread_local', hlkKeyword);
    Add('bool char char8_t char16_t char32_t wchar_t short int long float double ' +
      'signed unsigned void size_t ptrdiff_t int8_t int16_t int32_t int64_t ' +
      'uint8_t uint16_t uint32_t uint64_t uintptr_t intptr_t', hlkType);
    Add('true false nullptr NULL EOF', hlkConstant);
    Add('printf scanf puts putchar malloc calloc realloc free memcpy memset ' +
      'strlen strcpy strcmp fopen fclose fread fwrite exit abort assert', hlkBuiltin);
  end;

begin
  if FLanguage = 'pascal' then
    begin
        Add('and array as asm begin case class const constructor destructor ' +
          'dispinterface div do downto else end except exports file ' +
          'finalization finally for function goto if implementation in ' +
          'inherited initialization inline interface is label library mod nil ' +
          'not object of on operator or out packed procedure program property ' +
          'raise record repeat resourcestring set shl shr then threadvar to ' +
          'try type unit until uses var while with xor private protected ' +
          'public published strict sealed abstract virtual override overload ' +
          'reintroduce static inline stdcall cdecl safecall register winapi ' +
          'external forward deprecated platform experimental assembler local ' +
          'absolute final readonly', hlkKeyword);
        Add('Integer Cardinal ShortInt SmallInt LongInt Int64 UInt64 Byte Word ' +
          'LongWord NativeInt NativeUInt Boolean ByteBool WordBool LongBool ' +
          'Char WideChar AnsiChar String AnsiString UnicodeString WideString ' +
          'ShortString Single Double Extended Currency Comp Real Real48 ' +
          'Pointer TObject TClass TComponent TForm TFrame TControl TLabel ' +
          'TEdit TMemo TButton TStringList TList TArray TDictionary ' +
          'TObjectList TThread Exception IInterface IUnknown TBitmap TCanvas ' +
          'TDateTime TColor TAlphaColor TFontSpec TPointF TRectF TStream ' +
          'TFileStream TMemoryStream TStringBuilder TStopwatch TVarRec PChar ' +
          'PAnsiChar PWideChar PByte TProc TFunc TAction TNotifyEvent ' +
          'TModalResult TOperationOutcome TFileEntry', hlkType);
        Add('WriteLn Write ReadLn Read Inc Dec SetLength Length High Low Ord ' +
          'Chr Assigned FreeAndNil New Dispose Exit Break Continue Abs Sqrt ' +
          'Round Trunc Int Sqr StrToInt TryStrToInt IntToStr Format FormatFloat ' +
          'FloatToStr StrToFloat TryStrToFloat Copy Delete Insert Pos ' +
          'LastDelimiter ExtractFileName ExtractFileExt ExtractFileDir ' +
          'Include Exclude Move FillChar SizeOf Ptr Addr ReallocMem GetMem ' +
          'FreeMem Now Date Time MillisecondsBetween FileOpen FileRead ' +
          'FileWrite FileClose', hlkBuiltin);
        Add('True False Nil Self Result', hlkConstant);
      end;
  if FLanguage = 'c' then
    begin
        AddCCommon;
        Add('auto', hlkKeyword);
      end;
  if FLanguage = 'cpp' then
    begin
        AddCCommon;
        Add('auto class namespace template typename this virtual override ' +
          'final public private protected friend operator new delete try catch ' +
          'throw using std explicit mutable noexcept nullptr constexpr decltype ' +
          'typeid dynamic_cast static_cast reinterpret_cast const_cast co_await ' +
          'co_return co_yield concept requires module import export', hlkKeyword);
        Add('string wstring vector map set unordered_map unordered_set array ' +
          'pair tuple unique_ptr shared_ptr weak_ptr optional variant function ' +
          'thread mutex ostringstream stringstream istringstream cout cin cerr ' +
          'endl', hlkType);
      end;
  if FLanguage = 'csharp' then
    begin
        Add('abstract as base break case catch checked class const continue ' +
          'default delegate do else enum event explicit extern finally fixed ' +
          'for foreach goto if implicit in interface internal is lock namespace ' +
          'new operator out override params private protected public readonly ' +
          'ref return sealed sizeof stackalloc static struct switch this throw ' +
          'try typeof unchecked unsafe using virtual while async await get set ' +
          'init value record with where yield nameof when partial global ' +
          'required file scoped', hlkKeyword);
        Add('bool byte char decimal double float int long object sbyte short ' +
          'string uint ulong ushort void dynamic var', hlkType);
        Add('Console Math Convert String Enumerable List Dictionary Task Debug ' +
          'Guid DateTime TimeSpan Environment', hlkBuiltin);
        Add('true false null', hlkConstant);
      end;
  if FLanguage = 'java' then
    begin
        Add('abstract assert break case catch class const continue default do ' +
          'else enum extends final finally for goto if implements import ' +
          'instanceof interface native new package private protected public ' +
          'return static strictfp super switch synchronized this throw throws ' +
          'transient try volatile while var record sealed permits yield module ' +
          'requires exports opens uses provides to with transitive', hlkKeyword);
        Add('boolean byte char double float int long short void String Object ' +
          'Integer Long Double Boolean Character List Map Set ArrayList ' +
          'HashMap Exception RuntimeException System Math Thread', hlkType);
        Add('true false null', hlkConstant);
      end;
  if FLanguage = 'kotlin' then
    begin
        Add('as break class continue do else for fun if in interface is object ' +
          'package return super this throw try typealias typeof val var when ' +
          'while by catch constructor delegate dynamic field file finally get ' +
          'import init param property receiver set setparam where actual ' +
          'abstract annotation companion const crossinline data enum expect ' +
          'external final infix inline inner internal lateinit noinline open ' +
          'operator out override private protected public reified sealed suspend ' +
          'tailrec vararg', hlkKeyword);
        Add('Int Long Short Byte Float Double Boolean Char String Unit Any ' +
          'Nothing Array List MutableList Map MutableMap Set HashMap ArrayList ' +
          'Pair Triple', hlkType);
        Add('true false null', hlkConstant);
      end;
  if FLanguage = 'scala' then
    begin
        Add('abstract case catch class def do else extends final finally for ' +
          'forSome if implicit import lazy match new object override package ' +
          'private protected return sealed super this throw trait try type val ' +
          'var while with yield given using enum export extension then', hlkKeyword);
        Add('Int Long Short Byte Float Double Boolean Char String Unit Any ' +
          'Nothing List Seq Map Set Option Some None Either Left Right Future ' +
          'Array Vector', hlkType);
        Add('true false null', hlkConstant);
      end;
  if FLanguage = 'dart' then
    begin
        Add('abstract as assert async await break case catch class const ' +
          'continue covariant default deferred do dynamic else enum export ' +
          'extends extension external factory final finally for Function get ' +
          'hide if implements import in interface is late library mixin new ' +
          'on operator part required rethrow return set show static super ' +
          'switch sync this throw try typedef var while with yield', hlkKeyword);
        Add('int double num bool String List Map Set Object void Future Stream',
          hlkType);
        Add('true false null', hlkConstant);
      end;
  if FLanguage = 'swift' then
    begin
        Add('associatedtype class deinit enum extension fileprivate func ' +
          'import init inout internal let open operator private protocol public ' +
          'rethrows static struct subscript typealias var break case continue ' +
          'default defer do else fallthrough for guard if in repeat return ' +
          'throw switch where while as catch is super self Self throw throws ' +
          'true try async await actor some any nonisolated isolated consuming ' +
          'borrowing package macro', hlkKeyword);
        Add('Int Int8 Int16 Int32 Int64 UInt UInt8 UInt16 UInt32 UInt64 Float ' +
          'Double Bool String Character Void Any AnyObject Array Dictionary Set ' +
          'Optional Result Error', hlkType);
        Add('true false nil', hlkConstant);
      end;
  if FLanguage = 'javascript' then
    begin
        Add('async await break case catch class const continue debugger default ' +
          'delete do else export extends finally for from function get if ' +
          'import in instanceof let new of return set static super switch this ' +
          'throw try typeof var void while with yield', hlkKeyword);
        Add('console window document navigator location localStorage ' +
          'sessionStorage fetch Promise Math JSON Object Array String Number ' +
          'Boolean Symbol Map Set WeakMap WeakSet Date RegExp Error TypeError ' +
          'RangeError SyntaxError ReferenceError parseInt parseFloat isNaN ' +
          'isFinite setTimeout setInterval clearTimeout clearInterval require ' +
          'module exports process Buffer globalThis', hlkBuiltin);
        Add('true false null undefined NaN Infinity', hlkConstant);
      end;
  if FLanguage = 'typescript' then
    begin
        Add('async await break case catch class const continue debugger default ' +
          'delete do else export extends finally for from function get if ' +
          'import in instanceof let new of return set static super switch this ' +
          'throw try typeof var void while with yield abstract any as asserts ' +
          'bigint boolean declare enum implements infer interface is keyof ' +
          'module namespace never number object override private protected ' +
          'public readonly satisfies string symbol type unknown unique', hlkKeyword);
        Add('any boolean number string symbol bigint void never unknown object ' +
          'Object Array Promise Partial Required Pick Omit Record Exclude ' +
          'Extract ReturnType Parameters Awaited Readonly Map Set Date RegExp',
          hlkType);
        Add('console window document fetch JSON Math parseInt parseFloat ' +
          'setTimeout setInterval require module exports process Buffer',
          hlkBuiltin);
        Add('true false null undefined NaN Infinity', hlkConstant);
      end;
  if FLanguage = 'python' then
    begin
        Add('and as assert async await break class continue def del elif else ' +
          'except finally for from global if import in is lambda nonlocal not ' +
          'or pass raise return try while with yield match case', hlkKeyword);
        Add('int float complex bool str bytes bytearray list tuple dict set ' +
          'frozenset range object type Exception ValueError TypeError KeyError ' +
          'IndexError RuntimeError StopIteration', hlkType);
        Add('print len open input range enumerate zip map filter sum min max ' +
          'sorted reversed abs round divmod pow all any isinstance issubclass ' +
          'hasattr getattr setattr delattr super property classmethod ' +
          'staticmethod repr format ord chr hex oct bin id hash iter next slice ' +
          'vars dir help breakpoint eval exec compile globals locals memoryview',
          hlkBuiltin);
        Add('True False None', hlkConstant);
      end;
  if FLanguage = 'go' then
    begin
        Add('break case chan const continue default defer else fallthrough for ' +
          'func go goto if import interface map package range return select ' +
          'struct switch type var', hlkKeyword);
        Add('bool byte complex64 complex128 error float32 float64 int int8 ' +
          'int16 int32 int64 rune string uint uint8 uint16 uint32 uint64 ' +
          'uintptr any comparable', hlkType);
        Add('append cap close complex copy delete imag len make new panic print ' +
          'println real recover', hlkBuiltin);
        Add('true false iota nil', hlkConstant);
      end;
  if FLanguage = 'rust' then
    begin
        Add('as async await break const continue crate dyn else enum extern fn ' +
          'for if impl in let loop match mod move mut pub ref return self Self ' +
          'static struct super trait type unsafe use where while abstract become ' +
          'box do final macro override priv typeof unsized virtual yield try ' +
          'union', hlkKeyword);
        Add('bool char str i8 i16 i32 i64 i128 isize u8 u16 u32 u64 u128 usize ' +
          'f32 f64 String Vec Option Result Box Rc Arc HashMap HashSet BTreeMap ' +
          'Cow Path', hlkType);
        Add('println print format vec matches assert panic todo unimplemented ' +
          'unreachable write writeln dbg', hlkBuiltin);
        Add('true false None Some Ok Err', hlkConstant);
      end;
  if FLanguage = 'php' then
    begin
        Add('abstract and array as break callable case catch class clone const ' +
          'continue declare default die do echo else elseif empty enddeclare ' +
          'endfor endforeach endif endswitch endwhile eval exit extends final ' +
          'finally fn for foreach function global goto if implements include ' +
          'include_once instanceof insteadof interface isset list match ' +
          'namespace new or print private protected public readonly require ' +
          'require_once return static switch throw trait try unset use var while ' +
          'xor yield', hlkKeyword);
        Add('int float bool string array object mixed void iterable self parent ' +
          'static', hlkType);
        Add('count strlen str_replace strtolower strtoupper array_map ' +
          'array_filter array_merge in_array explode implode json_encode ' +
          'json_decode file_get_contents file_put_contents sprintf printf ' +
          'var_dump print_r', hlkBuiltin);
        Add('true false null', hlkConstant);
      end;
  if FLanguage = 'sql' then
    begin
        Add('select from where join inner left right full outer cross on as and ' +
          'or not in is null like ilike between group by order having limit ' +
          'offset insert into values update set delete create table view index ' +
          'unique primary key foreign references alter drop add column constraint ' +
          'default distinct union all exists case when then else end asc desc ' +
          'with recursive returning begin commit rollback transaction if while ' +
          'loop declare cursor fetch next procedure function trigger replace ' +
          'temporary temp materialized schema database use explain analyze over ' +
          'partition row_number rank dense_rank cast coalesce nullif', hlkKeyword);
        Add('count sum avg min max abs round lower upper length substring trim ' +
          'now current_date current_timestamp date_trunc concat string_agg ' +
          'json_agg row_number', hlkBuiltin);
        Add('int integer bigint smallint tinyint varchar nvarchar char nchar text ' +
          'date datetime timestamp timestamptz time boolean bool decimal numeric ' +
          'float real double serial bigserial uuid json jsonb blob bytea', hlkType);
        Add('null true false', hlkConstant);
      end;
  if FLanguage = 'json' then
    begin
        Add('true false null', hlkConstant);
      end;
  if FLanguage = 'css' then
    begin
        Add('display position top right bottom left width height min-width ' +
          'max-width min-height max-height margin padding border background ' +
          'color font font-size font-family font-weight line-height text-align ' +
          'text-decoration overflow flex flex-direction justify-content ' +
          'align-items gap grid grid-template-columns grid-template-rows cursor ' +
          'opacity visibility z-index content transform transition box-shadow ' +
          'border-radius white-space word-wrap list-style', hlkBuiltin);
        Add('solid none auto inherit initial unset block inline inline-block ' +
          'flex grid absolute relative fixed sticky static hidden visible ' +
          'center left right top bottom middle normal bold italic underline ' +
          'pointer transparent currentColor', hlkConstant);
      end;
  if FLanguage = 'bash' then
    begin
        Add('if then else elif fi for while until do done case esac in function ' +
          'select time coproc', hlkKeyword);
        Add('echo printf read cd export local source alias unset exit return test ' +
          'eval exec set shift trap wait builtin command type declare typeset ' +
          'readonly mapfile readarray let pwd pushd popd umask ulimit unalias ' +
          'true false', hlkBuiltin);
        Add('true false', hlkConstant);
      end;
  if FLanguage = 'batch' then
    begin
        Add('if else for in do call goto exit setlocal endlocal shift not exist ' +
          'defined errorlevel', hlkKeyword);
        Add('echo set cd copy move del erase mkdir md rmdir rd type dir cls start',
          hlkBuiltin);
        Add('true false', hlkConstant);
      end;
  if FLanguage = 'dockerfile' then
    begin
        Add('from run cmd label maintainer expose env add copy entrypoint volume ' +
          'user workdir arg onbuild stopsignal healthcheck shell', hlkKeyword);
        Add('apt-get apk yum dnf pip npm npx pnpm yarn go cargo dotnet make cmake ' +
          'git curl wget chmod chown mkdir rm cp mv echo cd set', hlkBuiltin);
      end;
  if FLanguage = 'makefile' then
    begin
        Add('ifeq ifneq ifdef ifndef else endif include define endef override ' +
          'export unexport vpath', hlkKeyword);
        Add('echo cd rm cp mv mkdir make gcc g++ clang test clean all install ' +
          'build run', hlkBuiltin);
      end;
  if FLanguage = 'powershell' then
    begin
        Add('if elseif else switch for foreach while do until break continue ' +
          'return function param begin process end try catch finally throw trap ' +
          'class enum filter in', hlkKeyword);
        Add('write-host write-output write-error get-childitem get-content ' +
          'set-content get-item set-item remove-item copy-item move-item ' +
          'new-item get-process stop-process start-process select-object ' +
          'where-object foreach-object sort-object measure-object get-command ' +
          'test-path join-path split-path resolve-path get-location set-location ' +
          'get-date get-variable set-variable out-string out-file', hlkFunction);
        Add('true false null', hlkConstant);
      end;
  if FLanguage = 'ruby' then
    begin
        Add('alias and begin break case class def defined do else elsif end ' +
          'ensure false for if in module next nil not or redo rescue retry ' +
          'return self super then true undef unless until when while yield ' +
          'require require_relative include extend attr_reader attr_writer ' +
          'attr_accessor lambda proc raise', hlkKeyword);
        Add('puts print p gets loop each map select reject reduce inject ' +
          'length size push pop shift unshift join split strip chomp to_s to_i ' +
          'to_f new initialize', hlkBuiltin);
        Add('true false nil', hlkConstant);
      end;
  if FLanguage = 'r' then
    begin
        Add('if else repeat while function for in next break return library ' +
          'require', hlkKeyword);
        Add('c list vector matrix data.frame mean median sum min max sd var ' +
          'length nrow ncol seq rep paste print cat read.csv write.csv ' +
          'ggplot aes', hlkBuiltin);
        Add('TRUE FALSE NULL NA NaN Inf', hlkConstant);
      end;
  if FLanguage = 'perl' then
    begin
        Add('my our local use no package sub if elsif else unless while until ' +
          'for foreach do last next redo return die warn print say open close ' +
          'chomp chop push pop shift unshift keys values each sort map grep ' +
          'length scalar exists defined ref bless eval', hlkKeyword);
        Add('true false undef', hlkConstant);
      end;
  if FLanguage = 'lua' then
    begin
        Add('function local end if then else elseif for in do while repeat ' +
          'until return break and or not nil true false goto require', hlkKeyword);
        Add('print pairs ipairs tonumber tostring type error assert pcall ' +
          'xpcall setmetatable getmetatable rawget rawset rawlen table string ' +
          'math io os coroutine', hlkBuiltin);
      end;
end;

function THighlighter.Peek(AOffset: Integer): Char;
begin
  if (FPos + AOffset >= 1) and (FPos + AOffset <= Length(FCode)) then
    Result := FCode[FPos + AOffset]
  else
    Result := #0;
end;

function THighlighter.StartsAt(const AText: string): Boolean;
begin
  Result := (AText <> '') and
    (Copy(FCode, FPos, Length(AText)) = AText);
end;

procedure THighlighter.AppendToken(AKind: THighlightKind; const AText: string);
var
  Index: Integer;
begin
  if AText = '' then
    Exit;
  if (Length(FOutput) > 0) and (FOutput[High(FOutput)].Kind = AKind) then
    FOutput[High(FOutput)].Text := FOutput[High(FOutput)].Text + AText
  else
  begin
    SetLength(FOutput, Length(FOutput) + 1);
    Index := High(FOutput);
    FOutput[Index].Kind := AKind;
    FOutput[Index].Text := AText;
  end;
end;

procedure THighlighter.Emit(AKind: THighlightKind; AStart, AEndExclusive: Integer);
begin
  if AEndExclusive > AStart then
    AppendToken(AKind, Copy(FCode, AStart, AEndExclusive - AStart));
end;

procedure THighlighter.EmitWhitespace;
var
  Start: Integer;
begin
  Start := FPos;
  while (FPos <= Length(FCode)) and (FCode[FPos] <= ' ') do
    Inc(FPos);
  Emit(hlkPlain, Start, FPos);
end;

function THighlighter.IsLang(const AValues: array of string): Boolean;
var
  I: Integer;
begin
  for I := 0 to High(AValues) do
    if FLanguage = AValues[I] then
      Exit(True);
  Result := False;
end;

function THighlighter.ReadWord(out AWord: string): Boolean;
var
  Start: Integer;
begin
  Result := False;
  AWord := '';
  if FPos > Length(FCode) then
    Exit;
  if not ((FCode[FPos] in ['A'..'Z', 'a'..'z', '_']) or (Ord(FCode[FPos]) > 127)) then
    Exit;
  Start := FPos;
  while (FPos <= Length(FCode)) and
    ((FCode[FPos] in ['A'..'Z', 'a'..'z', '0'..'9', '_']) or
    (Ord(FCode[FPos]) > 127) or
    ((FCode[FPos] = '$') and (IsLang(['javascript', 'typescript', 'php'])))) do
    Inc(FPos);
  AWord := Copy(FCode, Start, FPos - Start);
  Result := True;
end;

procedure THighlighter.EmitOperatorRun;
var
  Start: Integer;
begin
  Start := FPos;
  while (FPos <= Length(FCode)) and
    (FCode[FPos] in ['+', '-', '*', '/', '%', '=', '<', '>', '!', '&', '|', '^',
    '~', '?', ':', '@', ';', '.']) do
    Inc(FPos);
  Emit(hlkOperator, Start, FPos);
end;

procedure THighlighter.EmitNumber;
var
  Start: Integer;
  C: Char;
begin
  Start := FPos;
  if (Peek(0) = '0') and (Peek(1) in ['x', 'X']) then
  begin
    Inc(FPos, 2);
    while (FPos <= Length(FCode)) and
      (FCode[FPos] in ['0'..'9', 'a'..'f', 'A'..'F', '_']) do
      Inc(FPos);
  end
  else if (Peek(0) = '0') and (Peek(1) in ['b', 'B']) then
  begin
    Inc(FPos, 2);
    while (FPos <= Length(FCode)) and (FCode[FPos] in ['0', '1', '_']) do
      Inc(FPos);
  end
  else
  begin
    while (FPos <= Length(FCode)) and (FCode[FPos] in ['0'..'9', '_']) do
      Inc(FPos);
    if (FPos <= Length(FCode)) and (FCode[FPos] = '.') and
      (Peek(1) in ['0'..'9']) then
    begin
      Inc(FPos);
      while (FPos <= Length(FCode)) and (FCode[FPos] in ['0'..'9', '_']) do
        Inc(FPos);
    end;
    if (FPos <= Length(FCode)) and (FCode[FPos] in ['e', 'E']) and
      ((Peek(1) in ['0'..'9']) or
      ((Peek(1) in ['+', '-']) and (Peek(2) in ['0'..'9']))) then
    begin
      Inc(FPos);
      if FCode[FPos] in ['+', '-'] then
        Inc(FPos);
      while (FPos <= Length(FCode)) and (FCode[FPos] in ['0'..'9']) do
        Inc(FPos);
    end;
  end;
  while (FPos <= Length(FCode)) and (FCode[FPos] in ['A'..'Z', 'a'..'z', '0'..'9',
    '_']) do
    Inc(FPos);
  Emit(hlkNumber, Start, FPos);
end;

procedure THighlighter.EmitQuoted(AQuote: Char; ADoubled, AEscape, AMultiline: Boolean);
var
  Start, Delims: Integer;
  Triple: Boolean;
  C: Char;
begin
  Start := FPos;
  Triple := AMultiline and (Peek(0) = AQuote) and (Peek(1) = AQuote) and
    (Peek(2) = AQuote) and
    ((AQuote = '"') or (IsLang(['python', 'ruby'])));
  Delims := 1;
  if Triple then
    Delims := 3;
  Inc(FPos, Delims);
  while FPos <= Length(FCode) do
  begin
    C := FCode[FPos];
    if AEscape and (C = '\') and (FPos < Length(FCode)) then
    begin
      Inc(FPos, 2);
      Continue;
    end;
    if Triple then
    begin
      if (Peek(0) = AQuote) and (Peek(1) = AQuote) and (Peek(2) = AQuote) then
      begin
        Inc(FPos, 3);
        Break;
      end;
    end
    else if C = AQuote then
    begin
      if ADoubled and (Peek(1) = AQuote) then
      begin
        Inc(FPos, 2);
        Continue;
      end;
      Inc(FPos);
      Break;
    end;
    if (not AMultiline) and (not Triple) and (C = #10) then
      Break;
    Inc(FPos);
  end;
  Emit(hlkString, Start, FPos);
end;

procedure THighlighter.EmitLineComment(const AMarker: string);
var
  Start: Integer;
begin
  Start := FPos;
  Inc(FPos, Length(AMarker));
  while (FPos <= Length(FCode)) and (FCode[FPos] <> #10) do
    Inc(FPos);
  Emit(hlkComment, Start, FPos);
end;

procedure THighlighter.EmitBlockComment(const AOpen, AClose: string;
  ADirectiveAllowed: Boolean);
var
  Start, Depth, AfterOpen: Integer;
  Kind: THighlightKind;
  Directive: Boolean;
begin
  Start := FPos;
  AfterOpen := FPos + Length(AOpen);
  Directive := ADirectiveAllowed and (AfterOpen <= Length(FCode)) and
    (FCode[AfterOpen] = '$');
  if Directive then
    Kind := hlkDirective
  else
    Kind := hlkComment;
  Depth := 1;
  Inc(FPos, Length(AOpen));
  while (FPos <= Length(FCode)) and (Depth > 0) do
  begin
    if StartsAt(AClose) then
    begin
      Inc(FPos, Length(AClose));
      Dec(Depth);
      if Depth = 0 then
        Break;
      Continue;
    end;
    if (AOpen <> AClose) and StartsAt(AOpen) and
      (IsLang(['pascal', 'sql', 'css', 'javascript', 'typescript'])) then
    begin
      Inc(Depth);
      Inc(FPos, Length(AOpen));
      Continue;
    end;
    Inc(FPos);
  end;
  Emit(Kind, Start, FPos);
end;

procedure THighlighter.EmitWordKind(const AWord: string);
var
  Key: string;
  Kind: THighlightKind;
begin
  if not FWords.TryGetValue(AWord, Kind) then
  begin
    if FIgnoreCase then
    begin
      Key := LowerCase(AWord);
      if not FWords.TryGetValue(Key, Kind) then
        Kind := hlkPlain;
    end
    else
      Kind := hlkPlain;
  end;
  AppendToken(Kind, AWord);
end;

procedure THighlighter.Tokenize;
begin
  case FFamily of
    hfPascal: TokenizePascal;
    hfCLike: TokenizeCLike;
    hfPython: TokenizePython;
    hfSql: TokenizeSql;
    hfJson: TokenizeJson;
    hfMarkup: TokenizeMarkup;
    hfCss: TokenizeCss;
    hfShell: TokenizeShell;
    hfPowerShell: TokenizePowerShell;
    hfRuby: TokenizeRuby;
    hfLua: TokenizeLua;
    hfYaml: TokenizeYaml;
    hfToml: TokenizeToml;
    hfDiff: TokenizeDiff;
    hfBatch: TokenizeBatch;
  end;
end;

function THighlighter.Run: THighlightLines;
var
  Token: THighlightToken;
  LineIndex, Index: Integer;
  Part: string;
  BeginPos: Integer;
begin
  Tokenize;
  Result := nil;
  SetLength(Result, 1);
  LineIndex := 0;
  for Token in FOutput do
  begin
    BeginPos := 1;
    for Index := 1 to Length(Token.Text) do
      if Token.Text[Index] = #10 then
      begin
        Part := Copy(Token.Text, BeginPos, Index - BeginPos);
        if Part <> '' then
        begin
          SetLength(Result[LineIndex], Length(Result[LineIndex]) + 1);
          Result[LineIndex][High(Result[LineIndex])].Kind := Token.Kind;
          Result[LineIndex][High(Result[LineIndex])].Text := Part;
        end;
        Inc(LineIndex);
        SetLength(Result, LineIndex + 1);
        BeginPos := Index + 1;
      end;
    if BeginPos <= Length(Token.Text) then
    begin
      Part := Copy(Token.Text, BeginPos, MaxInt);
      if Part <> '' then
      begin
        SetLength(Result[LineIndex], Length(Result[LineIndex]) + 1);
        Result[LineIndex][High(Result[LineIndex])].Kind := Token.Kind;
        Result[LineIndex][High(Result[LineIndex])].Text := Part;
      end;
    end;
  end;
end;

procedure THighlighter.TokenizePascal;
var
  Start: Integer;
  Word: string;
begin
  while FPos <= Length(FCode) do
  begin
    if FCode[FPos] <= ' ' then
    begin
      EmitWhitespace;
      Continue;
    end;
    if StartsAt('//') then
    begin
      EmitLineComment('//');
      Continue;
    end;
    if FCode[FPos] = '{' then
    begin
      EmitBlockComment('{', '}', True);
      Continue;
    end;
    if StartsAt('(*') then
    begin
      EmitBlockComment('(*', '*)', True);
      Continue;
    end;
    if FCode[FPos] = '''' then
    begin
      EmitQuoted('''', True, False, True);
      Continue;
    end;
    if FCode[FPos] = '#' then
    begin
      Start := FPos;
      Inc(FPos);
      if Peek(0) = '$' then
        Inc(FPos);
      while (FPos <= Length(FCode)) and
        (FCode[FPos] in ['0'..'9', 'A'..'F', 'a'..'f']) do
        Inc(FPos);
      Emit(hlkString, Start, FPos);
      Continue;
    end;
    if (FCode[FPos] = '$') and (Peek(1) in ['0'..'9', 'A'..'F', 'a'..'f']) then
    begin
      Start := FPos;
      Inc(FPos);
      while (FPos <= Length(FCode)) and
        (FCode[FPos] in ['0'..'9', 'A'..'F', 'a'..'f', '_']) do
        Inc(FPos);
      Emit(hlkNumber, Start, FPos);
      Continue;
    end;
    if (FCode[FPos] = '%') and (Peek(1) in ['0', '1']) then
    begin
      Start := FPos;
      Inc(FPos);
      while (FPos <= Length(FCode)) and (FCode[FPos] in ['0', '1', '_']) do
        Inc(FPos);
      Emit(hlkNumber, Start, FPos);
      Continue;
    end;
    if FCode[FPos] in ['0'..'9'] then
    begin
      EmitNumber;
      Continue;
    end;
    if ReadWord(Word) then
    begin
      EmitWordKind(Word);
      Continue;
    end;
    if FCode[FPos] in ['+', '-', '*', '/', '=', '<', '>', '!', '&', '|', '^',
      '~', '?', ':', '@'] then
    begin
      EmitOperatorRun;
      Continue;
    end;
    Start := FPos;
    Inc(FPos);
    Emit(hlkPunctuation, Start, FPos);
  end;
end;

procedure THighlighter.TokenizeCLike;
var
  Start, HashCount, Probe: Integer;
  Word: string;
  C: Char;

  function AtLineStart: Boolean;
  var
    I: Integer;
  begin
    I := FPos - 1;
    while (I >= 1) and (FCode[I] in [' ', #9]) do
      Dec(I);
    Result := (I < 1) or (FCode[I] = #10);
  end;

begin
  while FPos <= Length(FCode) do
  begin
    C := FCode[FPos];
    if C <= ' ' then
    begin
      EmitWhitespace;
      Continue;
    end;
    if (FLanguage = 'php') and (StartsAt('<?php') or StartsAt('<?=') or
      StartsAt('<?')) then
    begin
      Start := FPos;
      if StartsAt('<?php') then
        Inc(FPos, 5)
      else if StartsAt('<?=') then
        Inc(FPos, 3)
      else
        Inc(FPos, 2);
      Emit(hlkPreprocessor, Start, FPos);
      Continue;
    end;
    if (FLanguage = 'php') and StartsAt('?>') then
    begin
      Start := FPos;
      Inc(FPos, 2);
      Emit(hlkPreprocessor, Start, FPos);
      Continue;
    end;
    if (C = '#') and (IsLang(['c', 'cpp', 'csharp'])) and AtLineStart then
    begin
      Start := FPos;
      while (FPos <= Length(FCode)) and (FCode[FPos] <> #10) do
        Inc(FPos);
      Emit(hlkPreprocessor, Start, FPos);
      Continue;
    end;
    if (C = '#') and (FLanguage = 'php') then
    begin
      EmitLineComment('#');
      Continue;
    end;
    if StartsAt('//') then
    begin
      EmitLineComment('//');
      Continue;
    end;
    if StartsAt('/*') then
    begin
      EmitBlockComment('/*', '*/', False);
      Continue;
    end;
    if (FLanguage = 'php') and (C = '$') and
      ((Peek(1) in ['A'..'Z', 'a'..'z', '_']) or (Ord(Peek(1)) > 127)) then
    begin
      Start := FPos;
      Inc(FPos);
      while (FPos <= Length(FCode)) and
        ((FCode[FPos] in ['A'..'Z', 'a'..'z', '0'..'9', '_']) or
        (Ord(FCode[FPos]) > 127)) do
        Inc(FPos);
      Emit(hlkVariable, Start, FPos);
      Continue;
    end;
    if (FLanguage = 'csharp') and (StartsAt('$@"') or StartsAt('@$"')) then
    begin
      Start := FPos;
      Inc(FPos, 2);
      Emit(hlkOperator, Start, FPos);
      EmitQuoted('"', True, False, True);
      Continue;
    end;
    if (FLanguage = 'csharp') and StartsAt('@"') then
    begin
      Start := FPos;
      Inc(FPos);
      Emit(hlkOperator, Start, FPos);
      EmitQuoted('"', True, False, True);
      Continue;
    end;
    if (FLanguage = 'csharp') and StartsAt('$"') then
    begin
      Start := FPos;
      Inc(FPos);
      Emit(hlkOperator, Start, FPos);
      EmitQuoted('"', False, True, True);
      Continue;
    end;
    if (FLanguage = 'rust') and (C = '''') then
    begin
      if (Peek(1) = '\') or ((Peek(1) <> #0) and (Peek(2) = '''')) then
        EmitQuoted('''', False, True, False)
      else
      begin
        Start := FPos;
        Inc(FPos);
        Emit(hlkPunctuation, Start, FPos);
      end;
      Continue;
    end;
    if (C = '"') and (IsLang(['java', 'kotlin', 'scala', 'swift', 'dart'])) and
      (Peek(1) = '"') and (Peek(2) = '"') then
    begin
      EmitQuoted('"', False, True, True);
      Continue;
    end;
    if (C = '"') or (C = '''') then
    begin
      EmitQuoted(C, False, True, False);
      Continue;
    end;
    if (C = '`') and (IsLang(['javascript', 'typescript', 'go'])) then
    begin
      EmitQuoted('`', False, FLanguage <> 'go', True);
      Continue;
    end;
    if (FLanguage = 'rust') and (C = 'r') and (Peek(1) in ['"', '#']) then
    begin
      Start := FPos;
      Inc(FPos);
      HashCount := 0;
      while Peek(0) = '#' do
      begin
        Inc(HashCount);
        Inc(FPos);
      end;
      if Peek(0) = '"' then
      begin
        Inc(FPos);
        while FPos <= Length(FCode) do
        begin
          if FCode[FPos] = '"' then
          begin
            Probe := 0;
            while (Probe < HashCount) and (Peek(Probe + 1) = '#') do
              Inc(Probe);
            if Probe = HashCount then
            begin
              Inc(FPos, 1 + HashCount);
              Break;
            end;
          end;
          Inc(FPos);
        end;
      end;
      Emit(hlkString, Start, FPos);
      Continue;
    end;
    if (C = '@') and (IsLang(['java', 'kotlin', 'scala', 'swift', 'dart',
      'javascript', 'typescript'])) and
      ((Peek(1) in ['A'..'Z', 'a'..'z', '_']) or (Ord(Peek(1)) > 127)) then
    begin
      Start := FPos;
      Inc(FPos);
      ReadWord(Word);
      Emit(hlkDecorator, Start, FPos);
      Continue;
    end;
    if C in ['0'..'9'] then
    begin
      EmitNumber;
      Continue;
    end;
    if ReadWord(Word) then
    begin
      EmitWordKind(Word);
      Continue;
    end;
    if C in ['+', '-', '*', '/', '%', '=', '<', '>', '!', '&', '|', '^', '~',
      '?', ':', '@'] then
    begin
      EmitOperatorRun;
      Continue;
    end;
    Start := FPos;
    Inc(FPos);
    Emit(hlkPunctuation, Start, FPos);
  end;
end;

procedure THighlighter.TokenizePython;
var
  Start, Probe: Integer;
  Word: string;
  Prefix: string;
begin
  while FPos <= Length(FCode) do
  begin
    if FCode[FPos] <= ' ' then
    begin
      EmitWhitespace;
      Continue;
    end;
    if FCode[FPos] = '#' then
    begin
      EmitLineComment('#');
      Continue;
    end;
    if (FCode[FPos] = '@') and
      ((Peek(1) in ['A'..'Z', 'a'..'z', '_']) or (Ord(Peek(1)) > 127)) then
    begin
      Start := FPos;
      Inc(FPos);
      ReadWord(Word);
      while StartsAt('.') do
      begin
        Inc(FPos);
        ReadWord(Word);
      end;
      Emit(hlkDecorator, Start, FPos);
      Continue;
    end;
    if FCode[FPos] in ['"', ''''] then
    begin
      EmitQuoted(FCode[FPos], False, True, True);
      Continue;
    end;
    if FCode[FPos] in ['f', 'F', 'r', 'R', 'b', 'B', 'u', 'U'] then
    begin
      Probe := FPos;
      while (Probe <= Length(FCode)) and
        (FCode[Probe] in ['f', 'F', 'r', 'R', 'b', 'B', 'u', 'U']) and
        (Probe - FPos < 2) do
        Inc(Probe);
      if (Probe <= Length(FCode)) and (FCode[Probe] in ['"', '''']) then
      begin
        Prefix := Copy(FCode, FPos, Probe - FPos);
        AppendToken(hlkString, Prefix);
        FPos := Probe;
        EmitQuoted(FCode[FPos], False, True, True);
        Continue;
      end;
    end;
    if (FCode[FPos] in ['0'..'9']) or
      ((FCode[FPos] = '.') and (Peek(1) in ['0'..'9'])) then
    begin
      EmitNumber;
      Continue;
    end;
    if ReadWord(Word) then
    begin
      EmitWordKind(Word);
      Continue;
    end;
    if FCode[FPos] in ['+', '-', '*', '/', '%', '=', '<', '>', '!', '&', '|',
      '^', '~', '?', ':', '@'] then
    begin
      EmitOperatorRun;
      Continue;
    end;
    Start := FPos;
    Inc(FPos);
    Emit(hlkPunctuation, Start, FPos);
  end;
end;

procedure THighlighter.TokenizeSql;
var
  Start, Probe: Integer;
  Word: string;
  Quote, CloseQuote: Char;
begin
  while FPos <= Length(FCode) do
  begin
    if FCode[FPos] <= ' ' then
    begin
      EmitWhitespace;
      Continue;
    end;
    if StartsAt('--') then
    begin
      EmitLineComment('--');
      Continue;
    end;
    if StartsAt('/*') then
    begin
      EmitBlockComment('/*', '*/', False);
      Continue;
    end;
    if FCode[FPos] = '''' then
    begin
      EmitQuoted('''', True, False, True);
      Continue;
    end;
    if FCode[FPos] in ['"', '`'] then
    begin
      Quote := FCode[FPos];
      Start := FPos;
      Inc(FPos);
      while FPos <= Length(FCode) do
      begin
        if FCode[FPos] = Quote then
        begin
          if Peek(1) = Quote then
            Inc(FPos, 2)
          else
          begin
            Inc(FPos);
            Break;
          end;
        end
        else
          Inc(FPos);
      end;
      Emit(hlkKey, Start, FPos);
      Continue;
    end;
    if FCode[FPos] = '[' then
    begin
      Start := FPos;
      Inc(FPos);
      while (FPos <= Length(FCode)) and (FCode[FPos] <> ']') and
        (FCode[FPos] <> #10) do
        Inc(FPos);
      if (FPos <= Length(FCode)) and (FCode[FPos] = ']') then
        Inc(FPos);
      Emit(hlkKey, Start, FPos);
      Continue;
    end;
    if (FCode[FPos] = '@') and
      ((Peek(1) in ['A'..'Z', 'a'..'z', '_']) or (Peek(1) in ['0'..'9'])) then
    begin
      Start := FPos;
      Inc(FPos);
      while (FPos <= Length(FCode)) and
        (FCode[FPos] in ['A'..'Z', 'a'..'z', '0'..'9', '_', '@', '#', '$']) do
        Inc(FPos);
      Emit(hlkVariable, Start, FPos);
      Continue;
    end;
    if (FCode[FPos] = ':') and
      ((Peek(1) in ['A'..'Z', 'a'..'z', '_']) or (Peek(1) in ['0'..'9'])) then
    begin
      Start := FPos;
      Inc(FPos);
      while (FPos <= Length(FCode)) and
        (FCode[FPos] in ['A'..'Z', 'a'..'z', '0'..'9', '_']) do
        Inc(FPos);
      Emit(hlkVariable, Start, FPos);
      Continue;
    end;
    if FCode[FPos] in ['0'..'9'] then
    begin
      EmitNumber;
      Continue;
    end;
    if ReadWord(Word) then
    begin
      EmitWordKind(Word);
      Continue;
    end;
    if FCode[FPos] in ['+', '-', '*', '/', '%', '=', '<', '>', '!', '&', '|',
      '^', '~', '?', ':', '@'] then
    begin
      EmitOperatorRun;
      Continue;
    end;
    Start := FPos;
    Inc(FPos);
    Emit(hlkPunctuation, Start, FPos);
  end;
end;

procedure THighlighter.TokenizeJson;
var
  Start, Probe: Integer;
  Word: string;
begin
  while FPos <= Length(FCode) do
  begin
    if FCode[FPos] <= ' ' then
    begin
      EmitWhitespace;
      Continue;
    end;
    if StartsAt('//') then
    begin
      EmitLineComment('//');
      Continue;
    end;
    if StartsAt('/*') then
    begin
      EmitBlockComment('/*', '*/', False);
      Continue;
    end;
    if (FCode[FPos] = '"') or (FCode[FPos] = '''') then
    begin
      Start := FPos;
      EmitQuoted(FCode[FPos], False, True, False);
      Probe := FPos;
      while (Probe <= Length(FCode)) and (FCode[Probe] <= ' ') do
        Inc(Probe);
      if (Probe <= Length(FCode)) and (FCode[Probe] = ':') and
        (Length(FOutput) > 0) then
        FOutput[High(FOutput)].Kind := hlkKey;
      Continue;
    end;
    if (FCode[FPos] = '-') and (Peek(1) in ['0'..'9']) then
    begin
      AppendToken(hlkNumber, '-');
      Inc(FPos);
      EmitNumber;
      Continue;
    end;
    if FCode[FPos] in ['0'..'9'] then
    begin
      EmitNumber;
      Continue;
    end;
    if ReadWord(Word) then
    begin
      EmitWordKind(Word);
      Continue;
    end;
    Start := FPos;
    Inc(FPos);
    Emit(hlkPunctuation, Start, FPos);
  end;
end;

procedure THighlighter.TokenizeMarkup;
var
  Start, Probe: Integer;
  C: Char;
  Word: string;
begin
  while FPos <= Length(FCode) do
  begin
    if FCode[FPos] <= ' ' then
    begin
      EmitWhitespace;
      Continue;
    end;
    if StartsAt('<!--') then
    begin
      Start := FPos;
      Probe := Pos('-->', Copy(FCode, FPos + 4, MaxInt));
      if Probe > 0 then
        FPos := FPos + 4 + Probe - 1 + 3
      else
        FPos := Length(FCode) + 1;
      Emit(hlkComment, Start, FPos);
      Continue;
    end;
    if StartsAt('<![CDATA[') then
    begin
      Start := FPos;
      Probe := Pos(']]>', Copy(FCode, FPos + 9, MaxInt));
      if Probe > 0 then
        FPos := FPos + 9 + Probe - 1 + 3
      else
        FPos := Length(FCode) + 1;
      Emit(hlkString, Start, FPos);
      Continue;
    end;
    if FCode[FPos] = '&' then
    begin
      Start := FPos;
      Inc(FPos);
      while (FPos <= Length(FCode)) and
        (FCode[FPos] in ['A'..'Z', 'a'..'z', '0'..'9', '#']) do
        Inc(FPos);
      if (FPos <= Length(FCode)) and (FCode[FPos] = ';') then
        Inc(FPos);
      Emit(hlkConstant, Start, FPos);
      Continue;
    end;
    if (FCode[FPos] = '<') and not StartsAt('</') and not StartsAt('<!') and
      not StartsAt('<?') then
    begin
      Start := FPos;
      Inc(FPos);
      Emit(hlkPunctuation, Start, FPos);
      Start := FPos;
      while (FPos <= Length(FCode)) and
        (FCode[FPos] in ['A'..'Z', 'a'..'z', '0'..'9', ':', '_', '-', '.']) do
        Inc(FPos);
      Emit(hlkTag, Start, FPos);
      while FPos <= Length(FCode) do
      begin
        C := FCode[FPos];
        if C = '>' then
        begin
          Start := FPos;
          Inc(FPos);
          Emit(hlkPunctuation, Start, FPos);
          Break;
        end;
        if StartsAt('/>') then
        begin
          Start := FPos;
          Inc(FPos, 2);
          Emit(hlkPunctuation, Start, FPos);
          Break;
        end;
        if C <= ' ' then
        begin
          EmitWhitespace;
          Continue;
        end;
        if (C = '"') or (C = '''') then
        begin
          EmitQuoted(C, False, False, True);
          if (Length(FOutput) > 0) and (FOutput[High(FOutput)].Kind = hlkString) then
            FOutput[High(FOutput)].Kind := hlkAttributeValue;
          Continue;
        end;
        if C = '=' then
        begin
          Start := FPos;
          Inc(FPos);
          Emit(hlkOperator, Start, FPos);
          Continue;
        end;
        if C in ['A'..'Z', 'a'..'z', '_', ':', '@'] then
        begin
          Start := FPos;
          while (FPos <= Length(FCode)) and
            (FCode[FPos] in ['A'..'Z', 'a'..'z', '0'..'9', '_', ':', '-', '.',
            '@']) do
            Inc(FPos);
          Word := Copy(FCode, Start, FPos - Start);
          if not (C = '@') then
            Emit(hlkAttributeName, Start, FPos)
          else
            Emit(hlkAttributeName, Start, FPos);
          Continue;
        end;
        Start := FPos;
        Inc(FPos);
        Emit(hlkPunctuation, Start, FPos);
      end;
      Continue;
    end;
    if (FCode[FPos] = '<') and (StartsAt('</') or StartsAt('<!') or StartsAt('<?')) then
    begin
      Start := FPos;
      if StartsAt('</') then
      begin
        Inc(FPos, 2);
        Emit(hlkPunctuation, Start, FPos);
        Start := FPos;
        while (FPos <= Length(FCode)) and (FCode[FPos] <> '>') and
          (FCode[FPos] > ' ') do
          Inc(FPos);
        Emit(hlkTag, Start, FPos);
        if (FPos <= Length(FCode)) and (FCode[FPos] = '>') then
        begin
          Start := FPos;
          Inc(FPos);
          Emit(hlkPunctuation, Start, FPos);
        end;
      end
      else
      begin
        while (FPos <= Length(FCode)) and (FCode[FPos] <> '>') do
          Inc(FPos);
        if FPos <= Length(FCode) then
          Inc(FPos);
        Emit(hlkPreprocessor, Start, FPos);
      end;
      Continue;
    end;
    Start := FPos;
    while (FPos <= Length(FCode)) and (FCode[FPos] <> '<') and
      (FCode[FPos] <> '&') do
      Inc(FPos);
    if FPos = Start then
      Inc(FPos);
    Emit(hlkPlain, Start, FPos);
  end;
end;

procedure THighlighter.TokenizeCss;
var
  Start, Probe, Depth: Integer;
  InValue: Boolean;
  C, NextC: Char;
  Word: string;
  Kind: THighlightKind;
  HasKind: Boolean;
begin
  Depth := 0;
  InValue := False;
  while FPos <= Length(FCode) do
  begin
    C := FCode[FPos];
    if C <= ' ' then
    begin
      EmitWhitespace;
      Continue;
    end;
    if StartsAt('/*') then
    begin
      EmitBlockComment('/*', '*/', False);
      Continue;
    end;
    if StartsAt('//') and ((FPos = 1) or (FCode[FPos - 1] <= ' ')) then
    begin
      EmitLineComment('//');
      Continue;
    end;
    if (C = '"') or (C = '''') then
    begin
      EmitQuoted(C, False, True, False);
      Continue;
    end;
    if (C = '@') and
      ((Peek(1) in ['A'..'Z', 'a'..'z', '_']) or (Ord(Peek(1)) > 127)) then
    begin
      Start := FPos;
      Inc(FPos);
      while (FPos <= Length(FCode)) and
        (FCode[FPos] in ['A'..'Z', 'a'..'z', '0'..'9', '_', '-']) do
        Inc(FPos);
      Word := LowerCase(Copy(FCode, Start, FPos - Start));
      if (Word = '@media') or (Word = '@import') or (Word = '@charset') or
        (Word = '@font-face') or (Word = '@keyframes') or
        (Word = '@supports') or (Word = '@page') or (Word = '@namespace') or
        (Word = '@layer') or (Word = '@container') or (Word = '@property') or
        (Word = '@mixin') or (Word = '@include') or (Word = '@extend') or
        (Word = '@use') or (Word = '@forward') or (Word = '@function') or
        (Word = '@return') or (Word = '@if') or (Word = '@else') or
        (Word = '@each') or (Word = '@for') or (Word = '@while') then
        Emit(hlkKeyword, Start, FPos)
      else
        Emit(hlkVariable, Start, FPos);
      Continue;
    end;
    if (C = '$') and
      ((Peek(1) in ['A'..'Z', 'a'..'z', '_']) or (Peek(1) = '-')) then
    begin
      Start := FPos;
      Inc(FPos);
      while (FPos <= Length(FCode)) and
        (FCode[FPos] in ['A'..'Z', 'a'..'z', '0'..'9', '_', '-']) do
        Inc(FPos);
      Emit(hlkVariable, Start, FPos);
      Continue;
    end;
    if (C = '-') and (Peek(1) = '-') and
      ((Peek(2) in ['A'..'Z', 'a'..'z', '_']) or (Peek(2) = '-')) then
    begin
      Start := FPos;
      Inc(FPos);
      while (FPos <= Length(FCode)) and
        (FCode[FPos] in ['A'..'Z', 'a'..'z', '0'..'9', '_', '-']) do
        Inc(FPos);
      Emit(hlkVariable, Start, FPos);
      Continue;
    end;
    if (C = '#') and
      ((Peek(1) in ['0'..'9', 'a'..'f', 'A'..'F']) or
      ((Peek(1) = '#') and (Peek(2) in ['0'..'9', 'a'..'f', 'A'..'F']))) then
    begin
      Start := FPos;
      Inc(FPos);
      Probe := 0;
      while (FPos <= Length(FCode)) and
        (FCode[FPos] in ['0'..'9', 'a'..'f', 'A'..'F']) do
      begin
        Inc(FPos);
        Inc(Probe);
      end;
      if (Probe = 3) or (Probe = 4) or (Probe = 6) or (Probe = 8) then
        Emit(hlkNumber, Start, FPos)
      else
        Emit(hlkPlain, Start, FPos);
      Continue;
    end;
    if (C in ['0'..'9']) or ((C = '.') and (Peek(1) in ['0'..'9'])) then
    begin
      Start := FPos;
      while (FPos <= Length(FCode)) and (FCode[FPos] in ['0'..'9', '.']) do
        Inc(FPos);
      if (FPos <= Length(FCode)) and (FCode[FPos] in ['e', 'E']) then
      begin
        Inc(FPos);
        if (FPos <= Length(FCode)) and (FCode[FPos] in ['+', '-']) then
          Inc(FPos);
        while (FPos <= Length(FCode)) and (FCode[FPos] in ['0'..'9']) do
          Inc(FPos);
      end;
      while (FPos <= Length(FCode)) and
        (FCode[FPos] in ['A'..'Z', 'a'..'z', '%']) do
        Inc(FPos);
      Emit(hlkNumber, Start, FPos);
      Continue;
    end;
    if ReadWord(Word) then
    begin
      Probe := FPos;
      while (Probe <= Length(FCode)) and (FCode[Probe] <= ' ') do
        Inc(Probe);
      NextC := #0;
      if Probe <= Length(FCode) then
        NextC := FCode[Probe];
      Kind := hlkPlain;
      HasKind := False;
      if (Depth > 0) and (not InValue) and (NextC = ':') then
        Kind := hlkProperty
      else if NextC = '(' then
        Kind := hlkFunction
      else if InValue then
      begin
        if FIgnoreCase then
          HasKind := FWords.TryGetValue(LowerCase(Word), Kind)
        else
          HasKind := FWords.TryGetValue(Word, Kind);
        if not HasKind then
        begin
          Kind := hlkPlain;
          HasKind := True;
        end;
      end
      else
        Kind := hlkSelector;
      AppendToken(Kind, Word);
      Continue;
    end;
    if C = ':' then
    begin
      Start := FPos;
      Inc(FPos);
      Emit(hlkPunctuation, Start, FPos);
      if Depth > 0 then
        InValue := True;
      Continue;
    end;
    if C = '{' then
    begin
      Start := FPos;
      Inc(FPos);
      Emit(hlkPunctuation, Start, FPos);
      Inc(Depth);
      InValue := False;
      Continue;
    end;
    if C = '}' then
    begin
      Start := FPos;
      Inc(FPos);
      Emit(hlkPunctuation, Start, FPos);
      if Depth > 0 then
        Dec(Depth);
      InValue := False;
      Continue;
    end;
    if C = ';' then
    begin
      Start := FPos;
      Inc(FPos);
      Emit(hlkPunctuation, Start, FPos);
      InValue := False;
      Continue;
    end;
    if C in ['+', '-', '*', '/', '=', '<', '>', '!', '&', '|', '^', '~', '?',
      '@'] then
    begin
      EmitOperatorRun;
      Continue;
    end;
    Start := FPos;
    Inc(FPos);
    if (C in [',', '(', ')', '[', ']', '>', '#', '.']) and InValue then
      Emit(hlkPunctuation, Start, FPos)
    else
      Emit(hlkPunctuation, Start, FPos);
  end;
end;

procedure THighlighter.TokenizeShell;
var
  Start, Probe: Integer;
  C: Char;
  Word: string;
begin
  while FPos <= Length(FCode) do
  begin
    C := FCode[FPos];
    if C <= ' ' then
    begin
      EmitWhitespace;
      Continue;
    end;
    if (C = '#') and ((FPos = 1) or (FCode[FPos - 1] <= ' ') or
      (FCode[FPos - 1] in [';', '|', '&', '(', ')'])) then
    begin
      EmitLineComment('#');
      Continue;
    end;
    if C = '''' then
    begin
      EmitQuoted('''', False, False, True);
      Continue;
    end;
    if C = '"' then
    begin
      EmitQuoted('"', False, True, True);
      Continue;
    end;
    if C = '`' then
    begin
      EmitQuoted('`', False, True, True);
      Continue;
    end;
    if C = '$' then
    begin
      Start := FPos;
      if Peek(1) = '{' then
      begin
        Inc(FPos, 2);
        while (FPos <= Length(FCode)) and (FCode[FPos] <> '}') and
          (FCode[FPos] <> #10) do
          Inc(FPos);
        if (FPos <= Length(FCode)) and (FCode[FPos] = '}') then
          Inc(FPos);
        Emit(hlkVariable, Start, FPos);
        Continue;
      end;
      if Peek(1) = '(' then
      begin
        Inc(FPos, 2);
        Emit(hlkVariable, Start, FPos);
        Continue;
      end;
      if (Peek(1) in ['A'..'Z', 'a'..'z', '_']) or (Peek(1) in ['0'..'9']) or
        (Peek(1) in ['?', '#', '*', '@', '$', '!', '-']) then
      begin
        Inc(FPos);
        while (FPos <= Length(FCode)) and
          (FCode[FPos] in ['A'..'Z', 'a'..'z', '0'..'9', '_']) do
          Inc(FPos);
        Emit(hlkVariable, Start, FPos);
        Continue;
      end;
      Inc(FPos);
      Emit(hlkPunctuation, Start, FPos);
      Continue;
    end;
    if (C = '-') and ((FPos = 1) or (FCode[FPos - 1] <= ' ')) and
      ((Peek(1) in ['A'..'Z', 'a'..'z']) or (Peek(1) = '-')) then
    begin
      Start := FPos;
      Inc(FPos);
      while (FPos <= Length(FCode)) and
        (FCode[FPos] in ['A'..'Z', 'a'..'z', '0'..'9', '-', '_']) do
        Inc(FPos);
      Emit(hlkAttributeName, Start, FPos);
      Continue;
    end;
    if C in ['0'..'9'] then
    begin
      EmitNumber;
      Continue;
    end;
    if ReadWord(Word) then
    begin
      EmitWordKind(Word);
      Continue;
    end;
    if C in ['|', '&', ';', '<', '>', '=', '!', '+', '*', '/', '%', '^', '~',
      '?', ':'] then
    begin
      EmitOperatorRun;
      Continue;
    end;
    Start := FPos;
    Inc(FPos);
    Emit(hlkPunctuation, Start, FPos);
  end;
end;

procedure THighlighter.TokenizePowerShell;
var
  Start, Probe: Integer;
  C, Quote: Char;
  Word, LowerWord, FullWord: string;
  Kind: THighlightKind;
begin
  while FPos <= Length(FCode) do
  begin
    C := FCode[FPos];
    if C <= ' ' then
    begin
      EmitWhitespace;
      Continue;
    end;
    if StartsAt('<#') then
    begin
      EmitBlockComment('<#', '#>', False);
      Continue;
    end;
    if C = '#' then
    begin
      EmitLineComment('#');
      Continue;
    end;
    if StartsAt('@''') or StartsAt('@"') then
    begin
      Start := FPos;
      Quote := FCode[FPos + 1];
      Probe := Pos(#10 + Quote + '@', Copy(FCode, FPos + 2, MaxInt));
      if Probe > 0 then
        FPos := FPos + 2 + Probe - 1 + 3
      else
        FPos := Length(FCode) + 1;
      Emit(hlkString, Start, FPos);
      Continue;
    end;
    if C = '''' then
    begin
      EmitQuoted('''', True, False, True);
      Continue;
    end;
    if C = '"' then
    begin
      Start := FPos;
      Inc(FPos);
      while FPos <= Length(FCode) do
      begin
        if FCode[FPos] = '`' then
        begin
          Inc(FPos, 2);
          Continue;
        end;
        if FCode[FPos] = '"' then
        begin
          if Peek(1) = '"' then
          begin
            Inc(FPos, 2);
            Continue;
          end;
          Inc(FPos);
          Break;
        end;
        Inc(FPos);
      end;
      Emit(hlkString, Start, FPos);
      Continue;
    end;
    if C = '$' then
    begin
      Start := FPos;
      Inc(FPos);
      if Peek(0) = '{' then
      begin
        Inc(FPos);
      while (FPos <= Length(FCode)) and (FCode[FPos] <> '}') and
          (FCode[FPos] <> #10) do
          Inc(FPos);
        if (FPos <= Length(FCode)) and (FCode[FPos] = '}') then
          Inc(FPos);
      end
      else
        while (FPos <= Length(FCode)) and
          (FCode[FPos] in ['A'..'Z', 'a'..'z', '0'..'9', '_', ':', '?', '^']) do
          Inc(FPos);
      Word := Copy(FCode, Start, FPos - Start);
      if LowerCase(Word) = '$true' then
        Kind := hlkConstant
      else if LowerCase(Word) = '$false' then
        Kind := hlkConstant
      else if LowerCase(Word) = '$null' then
        Kind := hlkConstant
      else
        Kind := hlkVariable;
      Emit(Kind, Start, FPos);
      Continue;
    end;
    if (C = '-') and (Peek(1) in ['A'..'Z', 'a'..'z']) then
    begin
      Probe := FPos + 1;
      while (Probe <= Length(FCode)) and
        (FCode[Probe] in ['A'..'Z', 'a'..'z', '0'..'9']) do
        Inc(Probe);
      LowerWord := LowerCase(Copy(FCode, FPos, Probe - FPos));
      if LowerWord = '-eq' then
      begin
        Emit(hlkOperator, FPos, Probe);
        FPos := Probe;
        Continue;
      end;
      if (LowerWord = '-ne') or (LowerWord = '-gt') or (LowerWord = '-ge') or
        (LowerWord = '-lt') or (LowerWord = '-le') or (LowerWord = '-like') or
        (LowerWord = '-notlike') or (LowerWord = '-match') or
        (LowerWord = '-notmatch') or (LowerWord = '-contains') or
        (LowerWord = '-notcontains') or (LowerWord = '-in') or
        (LowerWord = '-notin') or (LowerWord = '-replace') or
        (LowerWord = '-split') or (LowerWord = '-join') or (LowerWord = '-is') or
        (LowerWord = '-isnot') or (LowerWord = '-as') or (LowerWord = '-and') or
        (LowerWord = '-or') or (LowerWord = '-xor') or (LowerWord = '-not') or
        (LowerWord = '-band') or (LowerWord = '-bor') or (LowerWord = '-bxor') or
        (LowerWord = '-bnot') or (LowerWord = '-shl') or (LowerWord = '-shr') or
        (LowerWord = '-ceq') or (LowerWord = '-cne') or (LowerWord = '-ieq') or
        (LowerWord = '-ine') or (LowerWord = '-f') then
      begin
        Emit(hlkOperator, FPos, Probe);
        FPos := Probe;
        Continue;
      end;
    end;
    if C in ['0'..'9'] then
    begin
      EmitNumber;
      Continue;
    end;
    if ReadWord(Word) then
    begin
      if (FPos <= Length(FCode)) and (FCode[FPos] = '-') and
        (Peek(1) in ['A'..'Z', 'a'..'z']) then
      begin
        Inc(FPos);
        FullWord := Word + '-';
        while FPos <= Length(FCode) do
        begin
          Start := FPos;
          if not ((FCode[FPos] in ['A'..'Z', 'a'..'z']) or
            (FCode[FPos] in ['0'..'9'])) then
            Break;
          while (FPos <= Length(FCode)) and
            (FCode[FPos] in ['A'..'Z', 'a'..'z', '0'..'9']) do
            Inc(FPos);
          FullWord := FullWord + Copy(FCode, Start, FPos - Start);
          if Peek(0) <> '-' then
            Break;
          Inc(FPos);
          FullWord := FullWord + '-';
        end;
        if FWords.TryGetValue(LowerCase(FullWord), Kind) then
          AppendToken(Kind, FullWord)
        else
          AppendToken(hlkFunction, FullWord);
      end
      else
        EmitWordKind(Word);
      Continue;
    end;
    if C in ['+', '-', '*', '/', '%', '=', '<', '>', '!', '&', '|', '^', '~',
      '?', ':', '@'] then
    begin
      EmitOperatorRun;
      Continue;
    end;
    Start := FPos;
    Inc(FPos);
    Emit(hlkPunctuation, Start, FPos);
  end;
end;

procedure THighlighter.TokenizeRuby;
var
  Start, Probe: Integer;
  C: Char;
  Word: string;
begin
  while FPos <= Length(FCode) do
  begin
    C := FCode[FPos];
    if C <= ' ' then
    begin
      EmitWhitespace;
      Continue;
    end;
    if C = '#' then
    begin
      EmitLineComment('#');
      Continue;
    end;
    if (FLanguage = 'ruby') and StartsAt('=begin') and
      ((FPos = 1) or (FCode[FPos - 1] = #10)) then
    begin
      Start := FPos;
      Probe := Pos(#10 + '=end', Copy(FCode, FPos + 6, MaxInt));
      if Probe > 0 then
      begin
        FPos := FPos + 6 + Probe - 1 + 4;
        while (FPos <= Length(FCode)) and (FCode[FPos] <> #10) do
          Inc(FPos);
      end
      else
        FPos := Length(FCode) + 1;
      Emit(hlkComment, Start, FPos);
      Continue;
    end;
    if C in ['"', '''', '`'] then
    begin
      EmitQuoted(C, False, C <> '''', True);
      Continue;
    end;
    if (FLanguage = 'ruby') and (C = ':') and
      ((Peek(1) in ['A'..'Z', 'a'..'z', '_']) or (Ord(Peek(1)) > 127)) then
    begin
      Start := FPos;
      Inc(FPos);
      while (FPos <= Length(FCode)) and
        (FCode[FPos] in ['A'..'Z', 'a'..'z', '0'..'9', '_', '?', '!']) do
        Inc(FPos);
      Emit(hlkConstant, Start, FPos);
      Continue;
    end;
    if (IsLang(['ruby', 'r', 'perl'])) and (C in ['@', '$']) then
    begin
      Start := FPos;
      Inc(FPos);
      if (C = '@') and (Peek(0) = '@') then
        Inc(FPos);
      if (C = '$') and (Peek(0) in ['?', '!', '@', '/', '\', ',', '.', ';',
        '<', '>', '_', '&', '`', '''', '+']) then
        Inc(FPos)
      else
        while (FPos <= Length(FCode)) and
          (FCode[FPos] in ['A'..'Z', 'a'..'z', '0'..'9', '_']) do
          Inc(FPos);
      Emit(hlkVariable, Start, FPos);
      Continue;
    end;
    if (FLanguage = 'perl') and (C = '%') and
      ((Peek(1) in ['A'..'Z', 'a'..'z', '_']) or (Peek(1) in ['+', '-'])) then
    begin
      Start := FPos;
      Inc(FPos);
      while (FPos <= Length(FCode)) and
        (FCode[FPos] in ['A'..'Z', 'a'..'z', '0'..'9', '_']) do
        Inc(FPos);
      Emit(hlkVariable, Start, FPos);
      Continue;
    end;
    if (C in ['0'..'9']) or ((C = '.') and (Peek(1) in ['0'..'9'])) then
    begin
      EmitNumber;
      Continue;
    end;
    if ReadWord(Word) then
    begin
      EmitWordKind(Word);
      Continue;
    end;
    if C in ['+', '-', '*', '/', '%', '=', '<', '>', '!', '&', '|', '^', '~',
      '?', ':', '.'] then
    begin
      EmitOperatorRun;
      Continue;
    end;
    Start := FPos;
    Inc(FPos);
    Emit(hlkPunctuation, Start, FPos);
  end;
end;

procedure THighlighter.TokenizeLua;
var
  Start, Probe: Integer;
  C: Char;
  Word: string;
begin
  while FPos <= Length(FCode) do
  begin
    C := FCode[FPos];
    if C <= ' ' then
    begin
      EmitWhitespace;
      Continue;
    end;
    if StartsAt('--') then
    begin
      if StartsAt('--[[') then
      begin
        Start := FPos;
        Probe := Pos(']]', Copy(FCode, FPos + 4, MaxInt));
        if Probe > 0 then
          FPos := FPos + 4 + Probe - 1 + 2
        else
          FPos := Length(FCode) + 1;
        Emit(hlkComment, Start, FPos);
        Continue;
      end;
      EmitLineComment('--');
      Continue;
    end;
    if (C = '[') and (Peek(1) = '[') then
    begin
      Start := FPos;
      Probe := Pos(']]', Copy(FCode, FPos + 2, MaxInt));
      if Probe > 0 then
        FPos := FPos + 2 + Probe - 1 + 2
      else
        FPos := Length(FCode) + 1;
      Emit(hlkString, Start, FPos);
      Continue;
    end;
    if C in ['"', ''''] then
    begin
      EmitQuoted(C, False, True, True);
      Continue;
    end;
    if (C in ['0'..'9']) or ((C = '.') and (Peek(1) in ['0'..'9'])) then
    begin
      EmitNumber;
      Continue;
    end;
    if ReadWord(Word) then
    begin
      EmitWordKind(Word);
      Continue;
    end;
    if C in ['+', '-', '*', '/', '%', '=', '<', '>', '!', '&', '|', '^', '~',
      '?', ':'] then
    begin
      EmitOperatorRun;
      Continue;
    end;
    Start := FPos;
    Inc(FPos);
    Emit(hlkPunctuation, Start, FPos);
  end;
end;

procedure THighlighter.TokenizeYaml;
var
  LineStart, LineEnd, P, I, J, Colon, HashPos: Integer;
  Line, Word, KeyName: string;
  InQuote: Char;
  LowerWord: string;

  procedure AddPlain(const AText: string);
  begin
    AppendToken(hlkPlain, AText);
  end;

  procedure ScanValue(const AStart, AEndExclusive: Integer);
  var
    K, QStart, QEnd, K2: Integer;
    W: string;
    Q: Char;
    Numeric: Boolean;
  begin
    K := AStart;
    while K < AEndExclusive do
    begin
      if Line[K] <= ' ' then
      begin
        QStart := K;
        while (K < AEndExclusive) and (Line[K] <= ' ') do
          Inc(K);
        AddPlain(Copy(Line, QStart, K - QStart));
        Continue;
      end;
      if (Line[K] = '"') or (Line[K] = '''') then
      begin
        Q := Line[K];
        QStart := K;
        Inc(K);
        while K < AEndExclusive do
        begin
          if (Q = '"') and (Line[K] = '\') and (K + 1 < AEndExclusive) then
            Inc(K, 2)
          else if Line[K] = Q then
          begin
            Inc(K);
            Break;
          end
          else
            Inc(K);
        end;
        AppendToken(hlkString, Copy(Line, QStart, K - QStart));
        Continue;
      end;
      if (Line[K] = '&') or (Line[K] = '*') then
      begin
        QStart := K;
        Inc(K);
        while (K < AEndExclusive) and
          (Line[K] in ['A'..'Z', 'a'..'z', '0'..'9', '_', '-']) do
          Inc(K);
        AppendToken(hlkVariable, Copy(Line, QStart, K - QStart));
        Continue;
      end;
      if Line[K] = '!' then
      begin
        QStart := K;
        while (K < AEndExclusive) and (Line[K] <> ' ') and
          not (Line[K] in [',', ']', '}']) do
          Inc(K);
        AppendToken(hlkType, Copy(Line, QStart, K - QStart));
        Continue;
      end;
      if Line[K] in [',', '[', ']', '{', '}'] then
      begin
        AppendToken(hlkPunctuation, Line[K]);
        Inc(K);
        Continue;
      end;
      if Line[K] in ['|', '>'] then
      begin
        AppendToken(hlkOperator, Line[K]);
        Inc(K);
        Continue;
      end;
      QStart := K;
      while (K < AEndExclusive) and (Line[K] > ' ') and
        not (Line[K] in [',', '[', ']', '{', '}']) do
        Inc(K);
      W := Copy(Line, QStart, K - QStart);
      LowerWord := LowerCase(W);
      if (LowerWord = 'true') or (LowerWord = 'false') or (LowerWord = 'null') or
        (LowerWord = 'yes') or (LowerWord = 'no') or (LowerWord = 'on') or
        (LowerWord = 'off') or (LowerWord = '~') then
        AppendToken(hlkConstant, W)
      else
      begin
        Numeric := (W <> '') and (W[1] in ['0'..'9', '-']);
        if Numeric then
          for K2 := 1 to Length(W) do
            if not (W[K2] in ['0'..'9', '-', '_', '.', '+', 'e', 'E']) then
            begin
              Numeric := False;
              Break;
            end;
        if Numeric then
          AppendToken(hlkNumber, W)
        else
          AppendToken(hlkPlain, W);
      end
    end;
  end;

begin
  P := 1;
  while P <= Length(FCode) do
  begin
    LineStart := P;
    while (P <= Length(FCode)) and (FCode[P] <> #10) do
      Inc(P);
    LineEnd := P - 1;
    Line := Copy(FCode, LineStart, LineEnd - LineStart + 1);
    if Line <> '' then
    begin
      I := 1;
      while (I <= Length(Line)) and (Line[I] in [' ', #9]) do
        Inc(I);
      if I > 1 then
        AddPlain(Copy(Line, 1, I - 1));
      if I <= Length(Line) then
      begin
        if (Trim(Line) = '---') or (Trim(Line) = '...') then
        begin
          AppendToken(hlkMeta, Copy(Line, I, MaxInt));
          I := Length(Line) + 1;
        end
        else if Line[I] = '#' then
        begin
          AppendToken(hlkComment, Copy(Line, I, MaxInt));
          I := Length(Line) + 1;
        end
        else
        begin
          HashPos := 0;
          InQuote := #0;
          for J := I to Length(Line) do
          begin
            if (InQuote <> #0) then
            begin
              if (Line[J] = InQuote) and not ((InQuote = '"') and
                (J > 1) and (Line[J - 1] = '\')) then
                InQuote := #0;
            end
            else if Line[J] in ['"', ''''] then
              InQuote := Line[J]
            else if (Line[J] = '#') and ((J = 1) or (Line[J - 1] in [' ', #9])) then
            begin
              HashPos := J;
              Break;
            end;
          end;
          if HashPos = 0 then
            J := Length(Line) + 1
          else
            J := HashPos - 1;
          if (I <= J) and (Line[I] = '-') and
            ((I = Length(Line)) or (Line[I + 1] in [' ', #9])) then
          begin
            AppendToken(hlkPunctuation, '-');
            Inc(I);
            while (I <= J) and (Line[I] in [' ', #9]) do
            begin
              AddPlain(Line[I]);
              Inc(I);
            end;
          end;
          Colon := 0;
          InQuote := #0;
          for J := I to Length(Line) do
          begin
            if (J = HashPos) and (HashPos > 0) then
              Break;
            if (InQuote <> #0) then
            begin
              if (Line[J] = InQuote) and not ((InQuote = '"') and
                (J > 1) and (Line[J - 1] = '\')) then
                InQuote := #0;
            end
            else if Line[J] in ['"', ''''] then
              InQuote := Line[J]
            else if (Line[J] = ':') and ((J = Length(Line)) or
              (Line[J + 1] in [' ', #9]) or (HashPos = J + 1)) then
            begin
              Colon := J;
              Break;
            end;
          end;
          if Colon > 0 then
          begin
            KeyName := Copy(Line, I, Colon - I);
            AppendToken(hlkKey, KeyName);
            AppendToken(hlkPunctuation, ':');
            Inc(I, Colon - I + 1);
            while (I <= Length(Line)) and (Line[I] in [' ', #9]) and
              ((HashPos = 0) or (I < HashPos)) do
            begin
              AddPlain(Line[I]);
              Inc(I);
            end;
            if HashPos > 0 then
            begin
              ScanValue(I, HashPos);
              AppendToken(hlkComment, Copy(Line, HashPos, MaxInt));
              I := Length(Line) + 1;
            end
            else
            begin
              ScanValue(I, Length(Line) + 1);
              I := Length(Line) + 1;
            end;
          end
          else
          begin
            if HashPos > 0 then
            begin
              ScanValue(I, HashPos);
              AppendToken(hlkComment, Copy(Line, HashPos, MaxInt));
            end
            else
              ScanValue(I, Length(Line) + 1);
            I := Length(Line) + 1;
          end;
        end;
      end;
    end;
    if P <= Length(FCode) then
    begin
      AppendToken(hlkPlain, #10);
      Inc(P);
    end;
  end;
end;

procedure THighlighter.TokenizeToml;
var
  LineStart, LineEnd, P, I, J, K, CommentPos: Integer;
  Line, Word: string;
  LowerWord: string;

  procedure AddPlain(const AText: string);
  begin
    AppendToken(hlkPlain, AText);
  end;

  procedure ScanValue(const AStart, AEndExclusive: Integer);
  var
    K, QStart: Integer;
    W, LowerW: string;
    Q: Char;
  begin
    K := AStart;
    while K < AEndExclusive do
    begin
      if Line[K] <= ' ' then
      begin
        QStart := K;
        while (K < AEndExclusive) and (Line[K] <= ' ') do
          Inc(K);
        AddPlain(Copy(Line, QStart, K - QStart));
        Continue;
      end;
      if Line[K] in ['#', ';'] then
      begin
        AppendToken(hlkComment, Copy(Line, K, AEndExclusive - K + 1));
        Exit;
      end;
      if (Line[K] = '"') or (Line[K] = '''') then
      begin
        Q := Line[K];
        QStart := K;
        Inc(K);
        while K < AEndExclusive do
        begin
          if (Q = '"') and (Line[K] = '\') and (K + 1 < AEndExclusive) then
            Inc(K, 2)
          else if Line[K] = Q then
          begin
            Inc(K);
            Break;
          end
          else
            Inc(K);
        end;
        AppendToken(hlkString, Copy(Line, QStart, K - QStart));
        Continue;
      end;
      if Line[K] in [',', '[', ']', '{', '}'] then
      begin
        AppendToken(hlkPunctuation, Line[K]);
        Inc(K);
        Continue;
      end;
      QStart := K;
      while (K < AEndExclusive) and (Line[K] > ' ') and
        not (Line[K] in [',', '[', ']', '{', '}', '#', ';']) do
        Inc(K);
      W := Copy(Line, QStart, K - QStart);
      LowerW := LowerCase(W);
      if (LowerW = 'true') or (LowerW = 'false') then
        AppendToken(hlkConstant, W)
      else if (W <> '') and (W[1] in ['0'..'9', '-']) then
        AppendToken(hlkNumber, W)
      else
        AppendToken(hlkPlain, W);
    end;
  end;

begin
  P := 1;
  while P <= Length(FCode) do
  begin
    LineStart := P;
    while (P <= Length(FCode)) and (FCode[P] <> #10) do
      Inc(P);
    LineEnd := P - 1;
    Line := Copy(FCode, LineStart, LineEnd - LineStart + 1);
    if Line <> '' then
    begin
      I := 1;
      while (I <= Length(Line)) and (Line[I] in [' ', #9]) do
        Inc(I);
      if I > 1 then
        AddPlain(Copy(Line, 1, I - 1));
      if I <= Length(Line) then
      begin
        if Line[I] in ['#', ';'] then
        begin
          AppendToken(hlkComment, Copy(Line, I, MaxInt));
          I := Length(Line) + 1;
        end
        else if Line[I] = '[' then
        begin
          AppendToken(hlkTag, Copy(Line, I, MaxInt));
          I := Length(Line) + 1;
        end
        else
        begin
          CommentPos := 0;
          for J := I to Length(Line) do
            if Line[J] in ['#', ';'] then
            begin
              CommentPos := J;
              Break;
            end;
          if CommentPos = 0 then
            J := Length(Line) + 1
          else
            J := CommentPos - 1;
          K := I;
          while (K <= J) and (Line[K] > ' ') and (Line[K] <> '=') do
            Inc(K);
          Word := Copy(Line, I, K - I);
          AppendToken(hlkKey, Word);
          I := K;
          if (I <= J) and (I <= Length(Line)) then
          begin
            if Line[I] <= ' ' then
            begin
              while (I <= J) and (I <= Length(Line)) and (Line[I] <= ' ') do
              begin
                AddPlain(Line[I]);
                Inc(I);
              end;
            end;
            if (I <= J) and (I <= Length(Line)) and (Line[I] = '=') then
            begin
              AppendToken(hlkOperator, '=');
              Inc(I);
            end;
            ScanValue(I, J + 1);
          end;
          if CommentPos > 0 then
            AppendToken(hlkComment, Copy(Line, CommentPos, MaxInt));
          I := Length(Line) + 1;
        end;
      end;
    end;
    if P <= Length(FCode) then
    begin
      AppendToken(hlkPlain, #10);
      Inc(P);
    end;
  end;
end;

procedure THighlighter.TokenizeDiff;
var
  Start: Integer;
  Line, Trimmed, LowerLine: string;
  Kind: THighlightKind;
begin
  while FPos <= Length(FCode) do
  begin
    Start := FPos;
    while (FPos <= Length(FCode)) and (FCode[FPos] <> #10) do
      Inc(FPos);
    Line := Copy(FCode, Start, FPos - Start);
    Trimmed := TrimLeft(Line);
    LowerLine := LowerCase(Trimmed);
    if (Trimmed.StartsWith('+++ ')) or (Trimmed.StartsWith('--- ')) or
      Trimmed.StartsWith('@@') or LowerLine.StartsWith('diff ') or
      LowerLine.StartsWith('index ') or LowerLine.StartsWith('new file') or
      LowerLine.StartsWith('deleted file') or LowerLine.StartsWith('rename ') or
      LowerLine.StartsWith('similarity ') then
      Kind := hlkMeta
    else if Trimmed.StartsWith('+') then
      Kind := hlkInserted
    else if Trimmed.StartsWith('-') then
      Kind := hlkDeleted
    else if Trimmed.StartsWith('!') then
      Kind := hlkMeta
    else
      Kind := hlkPlain;
    AppendToken(Kind, Line);
    if FPos <= Length(FCode) then
    begin
      AppendToken(hlkPlain, #10);
      Inc(FPos);
    end;
  end;
end;

procedure THighlighter.TokenizeBatch;
var
  Start, Probe: Integer;
  C: Char;
  Word, LowerWord: string;
begin
  while FPos <= Length(FCode) do
  begin
    C := FCode[FPos];
    if C <= ' ' then
    begin
      EmitWhitespace;
      Continue;
    end;
    if StartsAt('::') then
    begin
      EmitLineComment('::');
      Continue;
    end;
    if (C in ['r', 'R']) and
      (LowerCase(Copy(FCode, FPos, 3)) = 'rem') and
      ((Peek(3) = #0) or (Peek(3) <= ' ')) then
    begin
      EmitLineComment(Copy(FCode, FPos, 3));
      Continue;
    end;
    if C = '"' then
    begin
      EmitQuoted('"', False, False, True);
      Continue;
    end;
    if (C = '%') or (C = '!') then
    begin
      Start := FPos;
      Inc(FPos);
      if C = '%' then
      begin
        Probe := Pos('%', Copy(FCode, FPos, MaxInt));
        if (Probe > 0) and (Probe <= 80) then
          Inc(FPos, Probe)
        else
          while (FPos <= Length(FCode)) and
            (FCode[FPos] in ['A'..'Z', 'a'..'z', '0'..'9', '*', '~', '$', '-']) do
            Inc(FPos);
      end
      else
      begin
        Probe := Pos('!', Copy(FCode, FPos, MaxInt));
        if (Probe > 0) and (Probe <= 80) then
          Inc(FPos, Probe)
        else
          Inc(FPos);
      end;
      Emit(hlkVariable, Start, FPos);
      Continue;
    end;
    if C in ['0'..'9'] then
    begin
      EmitNumber;
      Continue;
    end;
    if (C = ':') and
      ((Peek(1) in ['A'..'Z', 'a'..'z', '_']) or (Peek(1) in ['0'..'9'])) then
    begin
      Start := FPos;
      Inc(FPos);
      while (FPos <= Length(FCode)) and
        (FCode[FPos] in ['A'..'Z', 'a'..'z', '0'..'9', '_', '-']) do
        Inc(FPos);
      Emit(hlkType, Start, FPos);
      Continue;
    end;
    if ReadWord(Word) then
    begin
      LowerWord := LowerCase(Word);
      if LowerWord = 'rem' then
      begin
        Start := FPos - Length(Word);
        while (FPos <= Length(FCode)) and (FCode[FPos] <> #10) do
          Inc(FPos);
        Emit(hlkComment, Start, FPos);
      end
      else
        EmitWordKind(Word);
      Continue;
    end;
    if C in ['|', '&', '<', '>', '=', '!', '+', '-', '*', '/', '^'] then
    begin
      EmitOperatorRun;
      Continue;
    end;
    Start := FPos;
    Inc(FPos);
    Emit(hlkPunctuation, Start, FPos);
  end;
end;

end.
