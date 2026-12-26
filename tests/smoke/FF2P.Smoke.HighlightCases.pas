unit FF2P.Smoke.HighlightCases;

interface

procedure RunHighlightSmoke;

implementation

uses
  System.SysUtils,
  FF2P.Core.SyntaxHighlight;

var
  CheckCount: Integer = 0;

procedure Check(ACondition: Boolean; const AMessage: string);
begin
  Inc(CheckCount);
  if not ACondition then
    raise Exception.Create('FAIL: ' + AMessage);
  Writeln('PASS: ', AMessage);
end;

function Reconstruct(const ALines: THighlightLines): string;
var
  I, J: Integer;
begin
  Result := '';
  for I := 0 to High(ALines) do
  begin
    for J := 0 to High(ALines[I]) do
      Result := Result + ALines[I][J].Text;
    if I < High(ALines) then
      Result := Result + #10;
  end;
end;

function HasToken(const ALines: THighlightLines; const AText: string;
  AKind: THighlightKind): Boolean;
var
  I, J: Integer;
begin
  Result := False;
  for I := 0 to High(ALines) do
    for J := 0 to High(ALines[I]) do
      if (ALines[I][J].Kind = AKind) and (ALines[I][J].Text = AText) then
        Exit(True);
end;

function HasTokenContaining(const ALines: THighlightLines; const AText: string;
  AKind: THighlightKind): Boolean;
var
  I, J: Integer;
begin
  Result := False;
  for I := 0 to High(ALines) do
    for J := 0 to High(ALines[I]) do
      if (ALines[I][J].Kind = AKind) and (Pos(AText, ALines[I][J].Text) > 0) then
        Exit(True);
end;

function HasLanguage(const ALangs: TArray<string>; const AName: string): Boolean;
var
  Index: Integer;
begin
  Result := False;
  for Index := 0 to High(ALangs) do
    if ALangs[Index] = AName then
      Exit(True);
end;

procedure RunHighlightSmoke;
var
  Code, Js, Ts, Go, Rust, Php, Ruby, Lua, Sql, Json, Html, Css, Bash, Ps,
    Yaml, Toml, Ini, Diff, Batch, R, Perl: string;
  H: THighlightLines;
  Langs: TArray<string>;
  I, J: Integer;
begin
  CheckCount := 0;
  Code := 'unit Demo;' + #10 +
    'interface' + #10 +
    'uses System.SysUtils;' + #10 +
    'type' + #10 +
    '  TUser = class(TObject)' + #10 +
    '  private' + #10 +
    '    FCount: Integer;' + #10 +
    '  public' + #10 +
    '    constructor Create; override;' + #10 +
    '    function GetName: string;' + #10 +
    '  end;' + #10 +
    'implementation' + #10 +
    '{$IFDEF DEBUG}' + #10 +
    '// line comment' + #10 +
    '{ block comment }' + #10 +
    '(* old comment *)' + #10 +
    'constructor TUser.Create;' + #10 +
    'begin' + #10 +
    '  FCount := $FF + 10;' + #10 +
    '  Result := ''O''''Brien'';' + #10 +
    'end;' + #10 +
    'end.';
  H := HighlightCode(Code, 'delphi');
  Check(HasToken(H, 'unit', hlkKeyword) and HasToken(H, 'class', hlkKeyword) and
    HasToken(H, 'TObject', hlkType) and HasToken(H, 'Integer', hlkType) and
    HasToken(H, 'string', hlkType) and HasToken(H, 'constructor', hlkKeyword) and
    HasToken(H, 'override', hlkKeyword) and HasToken(H, 'function', hlkKeyword) and
    HasToken(H, 'implementation', hlkKeyword) and HasToken(H, 'begin', hlkKeyword),
    'Pascal/Delphi keywords and types are classified');
  Check(HasToken(H, '{$IFDEF DEBUG}', hlkDirective) and
    HasToken(H, '// line comment', hlkComment) and
    HasToken(H, '{ block comment }', hlkComment) and
    HasToken(H, '(* old comment *)', hlkComment) and
    HasToken(H, '$FF', hlkNumber) and HasToken(H, '10', hlkNumber) and
    HasToken(H, '''O''''Brien''', hlkString),
    'Pascal directives, all comment forms, strings and numbers are classified');
  Check(Reconstruct(H) = Code,
    'Pascal highlighting preserves every source character');

  Code := 'BEGIN' + #10 + '  { multi' + #10 + '    line }' + #10 + 'END.';
  H := HighlightCode(Code, 'pas');
  Check(HasToken(H, 'BEGIN', hlkKeyword) and HasToken(H, 'END', hlkKeyword) and
    HasTokenContaining(H, '{ multi', hlkComment) and (Reconstruct(H) = Code),
    'Pascal keywords are case-insensitive and comments may span lines');

  Code := 'import os' + #10 + '# comment' + #10 + '@cache' + #10 +
    'def greet(name: str) -> str:' + #10 + '    msg = f"Hello, {name}!"' + #10 +
    '    return msg' + #10;
  H := HighlightCode(Code, 'py');
  Check(HasToken(H, 'import', hlkKeyword) and HasToken(H, 'def', hlkKeyword) and
    HasToken(H, 'return', hlkKeyword) and HasToken(H, 'str', hlkType) and
    HasToken(H, '# comment', hlkComment) and HasToken(H, '@cache', hlkDecorator) and
    HasToken(H, 'f"Hello, {name}!"', hlkString) and (Reconstruct(H) = Code),
    'Python keywords, types, decorators, comments and f-strings are classified');

  Js := 'const sum = (a, b) => a + b; // add' + #10 +
    'console.log(`sum=${sum}`);';
  H := HighlightCode(Js, 'javascript');
  Check(HasToken(H, 'const', hlkKeyword) and HasToken(H, '// add', hlkComment) and
    HasToken(H, 'console', hlkBuiltin) and
    HasToken(H, '`sum=${sum}`', hlkString) and (Reconstruct(H) = Js),
    'JavaScript keywords, builtins, template strings and comments are classified');
  Ts := 'interface User { name: string; age?: number; }' + #10 +
    'const u: User = { name: "Ann", age: 7 };';
  H := HighlightCode(Ts, 'ts');
  Check(HasToken(H, 'interface', hlkKeyword) and HasToken(H, 'string', hlkType) and
    HasToken(H, 'number', hlkType) and
    HasToken(H, '"Ann"', hlkString) and HasToken(H, '7', hlkNumber),
    'TypeScript adds types and interfaces to the JavaScript lexer');

  Code := '#include <iostream>' + #10 +
    'int main() { std::cout << "hi" << std::endl; return 0; } // done';
  H := HighlightCode(Code, 'c++');
  Check(HasToken(H, '#include <iostream>', hlkPreprocessor) and
    HasToken(H, 'int', hlkType) and HasToken(H, 'return', hlkKeyword) and
    HasToken(H, '"hi"', hlkString) and HasToken(H, '0', hlkNumber) and
    HasToken(H, '// done', hlkComment) and (Reconstruct(H) = Code),
    'C++ preprocessor, keywords, types, strings and comments are classified');
  Code := '#include <stdio.h>' + #10 +
    'int main(void) { printf("ok\n"); return 0; }';
  H := HighlightCode(Code, 'c');
  Check(HasToken(H, '#include <stdio.h>', hlkPreprocessor) and
    HasToken(H, 'int', hlkType) and HasToken(H, 'return', hlkKeyword) and
    HasToken(H, '"ok\n"', hlkString) and HasToken(H, 'printf', hlkBuiltin) and
    HasToken(H, '0', hlkNumber),
    'C lexer classifies includes, types, strings and builtins');

  Code := 'using System;' + #10 +
    'public class Demo { public string Name { get; set; }' + #10 +
    '  public static void Main() { Console.WriteLine("hi"); } }';
  H := HighlightCode(Code, 'cs');
  Check(HasToken(H, 'using', hlkKeyword) and HasToken(H, 'class', hlkKeyword) and
    HasToken(H, 'string', hlkType) and HasToken(H, 'Console', hlkBuiltin) and
    HasToken(H, '"hi"', hlkString),
    'C# keywords, types, builtins and strings are classified');
  Code := 'public class Demo { public static void main(String[] args) {' +
    ' System.out.println("hi"); } }';
  H := HighlightCode(Code, 'java');
  Check(HasToken(H, 'public', hlkKeyword) and HasToken(H, 'String', hlkType) and
    HasToken(H, 'System', hlkType) and HasToken(H, '"hi"', hlkString),
    'Java keywords, types, builtins and strings are classified');
  Code := 'fun main() { val name: String = "hi"; println(name) }';
  H := HighlightCode(Code, 'kt');
  Check(HasToken(H, 'fun', hlkKeyword) and HasToken(H, 'val', hlkKeyword) and
    HasToken(H, 'String', hlkType) and HasToken(H, '"hi"', hlkString),
    'Kotlin keywords, types and strings are classified');
  Code := 'func greet(name: String) -> String { return "hi" }';
  H := HighlightCode(Code, 'swift');
  Check(HasToken(H, 'func', hlkKeyword) and HasToken(H, 'return', hlkKeyword) and
    HasToken(H, 'String', hlkType) and HasToken(H, '"hi"', hlkString),
    'Swift keywords, types and strings are classified');
  Code := 'void main() { final name = "hi"; print(name); }';
  H := HighlightCode(Code, 'dart');
  Check(HasToken(H, 'final', hlkKeyword) and HasToken(H, 'void', hlkType) and
    HasToken(H, '"hi"', hlkString),
    'Dart keywords, types and strings are classified');
  Code := 'object Main { def main(args: Array[String]): Unit = println("hi") }';
  H := HighlightCode(Code, 'scala');
  Check(HasToken(H, 'object', hlkKeyword) and HasToken(H, 'def', hlkKeyword) and
    HasToken(H, 'String', hlkType) and HasToken(H, 'Unit', hlkType) and
    HasToken(H, '"hi"', hlkString),
    'Scala keywords, types and strings are classified');

  Go := 'package main' + #10 + 'import "fmt"' + #10 + 'func main() {' + #10 +
    '    fmt.Println("hi")' + #10 + '}';
  H := HighlightCode(Go, 'golang');
  Check(HasToken(H, 'package', hlkKeyword) and HasToken(H, 'import', hlkKeyword) and
    HasToken(H, 'func', hlkKeyword) and HasToken(H, '"fmt"', hlkString) and
    HasToken(H, '"hi"', hlkString) and (Reconstruct(H) = Go),
    'Go keywords and strings are classified');
  Rust := 'fn main() {' + #10 +
    '    let mut name: String = String::from("hi");' + #10 +
    '    let raw = r#"a "quoted" text"#;' + #10 +
    '    println!("hello {}", name);' + #10 + '}';
  H := HighlightCode(Rust, 'rs');
  Check(HasToken(H, 'fn', hlkKeyword) and HasToken(H, 'let', hlkKeyword) and
    HasToken(H, 'mut', hlkKeyword) and HasToken(H, 'String', hlkType) and
    HasToken(H, '"hi"', hlkString) and
    HasToken(H, 'r#"a "quoted" text"#', hlkString) and
    HasToken(H, 'println', hlkBuiltin),
    'Rust keywords, types, raw strings and macros are classified');

  Php := '<?php' + #10 + '$name = "Ann";' + #10 +
    'echo strlen($name); // len' + #10 + '?>';
  H := HighlightCode(Php, 'php');
  Check(HasToken(H, '<?php', hlkPreprocessor) and HasToken(H, '?>', hlkPreprocessor) and
    HasToken(H, '$name', hlkVariable) and HasToken(H, 'echo', hlkKeyword) and
    HasToken(H, 'strlen', hlkBuiltin) and HasToken(H, '"Ann"', hlkString) and
    HasToken(H, '// len', hlkComment),
    'PHP tags, variables, keywords, builtins and comments are classified');
  Ruby := 'def greet(name)' + #10 + '  puts "Hi, #{name}"' + #10 +
    '  :ok' + #10 + 'end';
  H := HighlightCode(Ruby, 'ruby');
  Check(HasToken(H, 'def', hlkKeyword) and HasToken(H, 'end', hlkKeyword) and
    HasToken(H, 'puts', hlkBuiltin) and HasToken(H, '"Hi, #{name}"', hlkString) and
    HasToken(H, ':ok', hlkConstant),
    'Ruby keywords, builtins, strings and symbols are classified');
  Lua := 'local function sum(a, b)' + #10 + '  return a + b -- add' + #10 + 'end';
  H := HighlightCode(Lua, 'lua');
  Check(HasToken(H, 'local', hlkKeyword) and HasToken(H, 'function', hlkKeyword) and
    HasToken(H, 'return', hlkKeyword) and HasToken(H, 'end', hlkKeyword) and
    HasToken(H, '-- add', hlkComment) and (Reconstruct(H) = Lua),
    'Lua keywords, comments and source text are preserved');

  Sql := 'SELECT id, name FROM users WHERE active = true -- active only' + #10 +
    '/* block */' + #10 + 'INSERT INTO logs(message) VALUES (''O''''Brien'');';
  H := HighlightCode(Sql, 'sql');
  Check(HasToken(H, 'SELECT', hlkKeyword) and HasToken(H, 'FROM', hlkKeyword) and
    HasToken(H, 'INSERT', hlkKeyword) and HasToken(H, 'true', hlkConstant) and
    HasToken(H, '-- active only', hlkComment) and HasToken(H, '/* block */', hlkComment) and
    HasToken(H, '''O''''Brien''', hlkString) and (Reconstruct(H) = Sql),
    'SQL case-insensitive keywords, comments, constants and strings are classified');

  Json := '{"name": "Ann", "age": 7, "active": true, "tags": ["a", "b"], "meta": null}';
  H := HighlightCode(Json, 'json');
  Check(HasToken(H, '"name"', hlkKey) and HasToken(H, '"Ann"', hlkString) and
    HasToken(H, '7', hlkNumber) and HasToken(H, 'true', hlkConstant) and
    HasToken(H, '"tags"', hlkKey) and HasToken(H, '"a"', hlkString) and
    HasToken(H, 'null', hlkConstant) and (Reconstruct(H) = Json),
    'JSON keys, strings, numbers and constants are classified');
  H := HighlightCode('// note' + #10 + '{ "x": 1 }', 'jsonc');
  Check(HasToken(H, '// note', hlkComment) and HasToken(H, '"x"', hlkKey) and
    HasToken(H, '1', hlkNumber), 'JSONC comments are classified');

  Html := '<!DOCTYPE html>' + #10 +
    '<div class="box" data-id="7">Hello &amp; <b>world</b></div>' + #10 +
    '<!-- note -->';
  H := HighlightCode(Html, 'html');
  Check(HasToken(H, '<!DOCTYPE html>', hlkPreprocessor) and
    HasToken(H, 'div', hlkTag) and HasToken(H, 'class', hlkAttributeName) and
    HasToken(H, '"box"', hlkAttributeValue) and HasToken(H, '&amp;', hlkConstant) and
    HasToken(H, 'b', hlkTag) and HasToken(H, '<!-- note -->', hlkComment) and
    (Reconstruct(H) = Html),
    'HTML tags, attributes, values, entities and comments are classified');

  Css := '/* theme */' + #10 + '.card {' + #10 + '  color: #336699;' + #10 +
    '  margin: 12px 1.5rem;' + #10 + '  display: flex;' + #10 + '}';
  H := HighlightCode(Css, 'scss');
  Check(HasToken(H, '/* theme */', hlkComment) and
    HasToken(H, 'card', hlkSelector) and HasToken(H, 'color', hlkProperty) and
    HasToken(H, 'margin', hlkProperty) and HasToken(H, 'display', hlkProperty) and
    HasToken(H, '#336699', hlkNumber) and HasToken(H, '12px', hlkNumber) and
    HasToken(H, '1.5rem', hlkNumber) and HasToken(H, 'flex', hlkConstant) and
    (Reconstruct(H) = Css),
    'CSS properties, selectors, colors, dimensions and constants are classified');

  Bash := '#!/usr/bin/env bash' + #10 + 'name="World"' + #10 +
    'if [ -n "$name" ]; then' + #10 + '  echo "Hello, $name" # greet' + #10 +
    '  echo $name' + #10 + 'fi';
  H := HighlightCode(Bash, 'bash');
  Check(HasToken(H, 'if', hlkKeyword) and HasToken(H, 'then', hlkKeyword) and
    HasToken(H, 'fi', hlkKeyword) and HasToken(H, 'echo', hlkBuiltin) and
    HasToken(H, '"Hello, $name"', hlkString) and HasToken(H, '$name', hlkVariable) and
    HasToken(H, '# greet', hlkComment) and (Reconstruct(H) = Bash),
    'Bash keywords, builtins, variables, strings and comments are classified');
  Ps := '# note' + #10 + '$name = "Ann"' + #10 + 'if ($name -eq "Ann") {' + #10 +
    '    Get-ChildItem -Path . | Where-Object { $_.Name -like "*.md" }' + #10 + '}';
  H := HighlightCode(Ps, 'pwsh');
  Check(HasToken(H, '# note', hlkComment) and HasToken(H, '$name', hlkVariable) and
    HasToken(H, '"Ann"', hlkString) and HasToken(H, 'if', hlkKeyword) and
    HasToken(H, '-eq', hlkOperator) and HasToken(H, 'Get-ChildItem', hlkFunction) and
    HasToken(H, 'Where-Object', hlkFunction) and HasToken(H, '-like', hlkOperator) and
    (Reconstruct(H) = Ps),
    'PowerShell keywords, variables, operators, cmdlets and strings are classified');

  Yaml := 'name: Demo' + #10 + 'items:' + #10 + '  - one' + #10 +
    '  - two # note' + #10 + 'count: 42' + #10 + 'enabled: true' + #10 +
    'path: "C:\Temp"';
  H := HighlightCode(Yaml, 'yaml');
  Check(HasToken(H, 'name', hlkKey) and HasToken(H, 'items', hlkKey) and
    HasToken(H, 'count', hlkKey) and HasToken(H, '42', hlkNumber) and
    HasToken(H, 'true', hlkConstant) and HasToken(H, '"C:\Temp"', hlkString) and
    HasToken(H, '# note', hlkComment) and (Reconstruct(H) = Yaml),
    'YAML keys, scalars, numbers, strings and comments are classified');

  Toml := 'title = "Demo"' + #10 + '[server]' + #10 + 'port = 8080' + #10 +
    'enabled = true # on' + #10 + 'hosts = ["a", "b"]';
  H := HighlightCode(Toml, 'toml');
  Check(HasToken(H, 'title', hlkKey) and HasToken(H, '"Demo"', hlkString) and
    HasToken(H, '[server]', hlkTag) and HasToken(H, 'port', hlkKey) and
    HasToken(H, '8080', hlkNumber) and HasToken(H, 'true', hlkConstant) and
    HasToken(H, '# on', hlkComment) and HasToken(H, '"a"', hlkString) and
    (Reconstruct(H) = Toml),
    'TOML keys, sections, values and comments are classified');
  Ini := '; comment' + #10 + '[ui]' + #10 + 'language = ru' + #10 + 'count = 3';
  H := HighlightCode(Ini, 'ini');
  Check(HasToken(H, '; comment', hlkComment) and HasToken(H, '[ui]', hlkTag) and
    HasToken(H, 'language', hlkKey) and HasToken(H, '3', hlkNumber) and
    (Reconstruct(H) = Ini),
    'INI keys, sections, values and semicolon comments are classified');

  Diff := 'diff --git a/x b/x' + #10 + '--- a/x' + #10 + '+++ b/x' + #10 +
    '@@ -1 +1 @@' + #10 + '-old' + #10 + '+new' + #10 + ' same';
  H := HighlightCode(Diff, 'diff');
  Check(HasToken(H, 'diff --git a/x b/x', hlkMeta) and
    HasToken(H, '--- a/x', hlkMeta) and HasToken(H, '+++ b/x', hlkMeta) and
    HasToken(H, '@@ -1 +1 @@', hlkMeta) and HasToken(H, '-old', hlkDeleted) and
    HasToken(H, '+new', hlkInserted) and (Reconstruct(H) = Diff),
    'diff hunks, file headers and added and removed lines are classified');
  Batch := '@echo off' + #10 + 'set NAME=World' + #10 +
    'if "%NAME%"=="World" echo %NAME%' + #10 + 'rem note';
  H := HighlightCode(Batch, 'bat');
  Check(HasToken(H, 'echo', hlkBuiltin) and HasToken(H, 'set', hlkBuiltin) and
    HasToken(H, 'if', hlkKeyword) and HasToken(H, '%NAME%', hlkVariable) and
    HasToken(H, '"%NAME%"', hlkString) and HasToken(H, 'rem note', hlkComment) and
    (Reconstruct(H) = Batch),
    'Batch keywords, builtins, variables, strings and rem comments are classified');
  R := 'x <- c(1, 2, 3)' + #10 + 'if (TRUE) print(mean(x)) # average';
  H := HighlightCode(R, 'r');
  Check(HasToken(H, '<-', hlkOperator) and HasToken(H, 'if', hlkKeyword) and
    HasToken(H, 'TRUE', hlkConstant) and HasToken(H, 'mean', hlkBuiltin) and
    HasToken(H, '# average', hlkComment) and (Reconstruct(H) = R),
    'R operators, keywords, constants and comments are classified');
  Perl := 'my $name = "Ann";' + #10 + 'print "Hi, $name\n"; # greet' + #10 +
    'if ($name eq "Ann") { }';
  H := HighlightCode(Perl, 'perl');
  Check(HasToken(H, 'my', hlkKeyword) and HasToken(H, '$name', hlkVariable) and
    HasToken(H, '"Ann"', hlkString) and HasToken(H, 'print', hlkKeyword) and
    HasToken(H, '# greet', hlkComment) and HasToken(H, 'if', hlkKeyword) and
    (Reconstruct(H) = Perl),
    'Perl keywords, variables, strings and comments are classified');

  Check((HighlightLanguageName('delphi') = 'pascal') and
    (HighlightLanguageName('objectpascal') = 'pascal') and
    (HighlightLanguageName('c++') = 'cpp') and
    (HighlightLanguageName('c#') = 'csharp') and
    (HighlightLanguageName('ts') = 'typescript') and
    (HighlightLanguageName('py') = 'python') and
    (HighlightLanguageName('pwsh') = 'powershell') and
    (HighlightLanguageName('yml') = 'yaml') and
    (HighlightLanguageName('shell') = 'bash') and
    (HighlightLanguageName('dockerfile') = 'dockerfile'),
    'language aliases resolve to canonical highlighters');
  Check((DetectHighlightLanguage('program Demo;' + #10 + 'begin' + #10 + 'end.') = 'pascal') and
    (DetectHighlightLanguage('{"a": 1}') = 'json') and
    (DetectHighlightLanguage('SELECT * FROM t') = 'sql') and
    (DetectHighlightLanguage('#!/bin/bash' + #10 + 'echo hi') = 'bash') and
    (DetectHighlightLanguage('def f():' + #10 + '  return 1') = 'python') and
    (DetectHighlightLanguage('<!DOCTYPE html>' + #10 + '<p>x</p>') = 'html'),
    'unlabeled code auto-detection recognizes Pascal, JSON, SQL, shell, Python and HTML');
  H := HighlightCode('plain text without a language', '');
  Check((Length(H) = 1) and HasToken(H, 'plain text without a language', hlkPlain),
    'unknown code falls back to plain tokens');
  Langs := SupportedHighlightLanguages;
  Check((Length(Langs) >= 30) and HasLanguage(Langs, 'pascal') and
    HasLanguage(Langs, 'python') and HasLanguage(Langs, 'typescript') and
    HasLanguage(Langs, 'powershell'),
    'the highlighter advertises the popular language set including Pascal');

  Writeln(Format('Highlight Core Tests Found: %d; Passed: %d',
    [CheckCount, CheckCount]));
end;

end.
