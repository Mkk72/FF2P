unit FF2P.Core.ErrorLog;

interface

type
  TErrorRecord = record
    At: TDateTime;
    Source: string;
    ErrorClass: string;
    Message: string;
    Stack: string;
  end;

  IErrorLog = interface
    ['{5B0B1C0B-3C53-4C40-8C62-5A7E0F0E6B11}']
    procedure Write(const AError: TErrorRecord);
  end;

function FormatErrorRecord(const AError: TErrorRecord; const ABuild: string): string;

implementation

uses
  System.SysUtils;

function Indented(const AText: string): string;
var
  Line: string;
begin
  Result := '';
  for Line in AText.Replace(#13#10, #10).Replace(#13, #10).Split([#10]) do
    if Line.Trim <> '' then
      Result := Result + '  ' + Line.TrimRight + sLineBreak;
end;

function FormatErrorRecord(const AError: TErrorRecord; const ABuild: string): string;
begin
  Result := FormatDateTime('yyyy-mm-dd hh:nn:ss.zzz', AError.At, TFormatSettings.Invariant) +
    ' [' + AError.Source + '] ' + AError.ErrorClass + sLineBreak +
    Indented(AError.Message) +
    '  Build: ' + ABuild + sLineBreak;
  if AError.Stack.Trim <> '' then
    Result := Result + '  Stack:' + sLineBreak + Indented(AError.Stack);
  Result := Result + sLineBreak;
end;

end.
