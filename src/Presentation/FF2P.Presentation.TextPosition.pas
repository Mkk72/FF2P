unit FF2P.Presentation.TextPosition;

interface

uses
  FF2P.Presentation.Language;

{ Both numbers are zero-based here and one-based for the user. }
function TextPositionCaption(const ALanguage: IUiLanguage; ALine, AColumn: Integer): string;
{ Reads a line number typed by the user. A number past the end means the last line. }
function TryLineIndex(const AText: string; ALineCount: Integer; out AIndex: Integer): Boolean;

implementation

uses
  System.SysUtils,
  System.Math;

function TextPositionCaption(const ALanguage: IUiLanguage; ALine, AColumn: Integer): string;
begin
  Result := Format(UiText(ALanguage, 'editor.position', 'Ln %d, Col %d'),
    [ALine + 1, AColumn + 1]);
end;

function TryLineIndex(const AText: string; ALineCount: Integer; out AIndex: Integer): Boolean;
var
  Number: Integer;
begin
  AIndex := 0;
  Result := TryStrToInt(AText.Trim, Number) and (Number > 0) and (ALineCount > 0);
  if Result then
    AIndex := Min(Number, ALineCount) - 1;
end;

end.
