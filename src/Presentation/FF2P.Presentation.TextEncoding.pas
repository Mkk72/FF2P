unit FF2P.Presentation.TextEncoding;

interface

uses
  FF2P.Core.Lister,
  FF2P.Presentation.Language;

const
  { Encodings a text can be saved in, in the order of the list. }
  SavedEncodings: array[0..3] of TViewerEncoding = (veUtf8, veAnsi, veUtf16Le, veUtf16Be);

function EncodingName(AEncoding: TViewerEncoding): string;
{ The name for the list: ANSI also tells the code page of this computer. }
function EncodingCaption(AEncoding: TViewerEncoding): string;
{ -1 when a text is never saved in this encoding. }
function SavedEncodingIndex(AEncoding: TViewerEncoding): Integer;
function CanHaveBom(AEncoding: TViewerEncoding): Boolean;
function UsuallyHasBom(AEncoding: TViewerEncoding): Boolean;
{ One line about what the choice means for the file. }
function BomExplanation(const ALanguage: IUiLanguage; AEncoding: TViewerEncoding;
  AHasBom: Boolean): string;

implementation

uses
  System.SysUtils;

type
  TExplanation = record
    Key, Text: string;
  end;

  TEncodingRule = record
    Name: string;
    CanHaveBom, UsuallyHasBom: Boolean;
    Explanation: array[Boolean] of TExplanation;
  end;

const
  Rules: array[TViewerEncoding] of TEncodingRule = (
    (Name: ''),
    (Name: 'UTF-8'; CanHaveBom: True; UsuallyHasBom: False; Explanation: (
      (Key: 'editor.bom.utf8.off'; Text: 'UTF-8 without BOM: the usual choice for web, scripts and Linux'),
      (Key: 'editor.bom.utf8.on'; Text: 'BOM marks the file as UTF-8: needed by Delphi and older programs'))),
    (Name: 'ANSI'; CanHaveBom: False; UsuallyHasBom: False; Explanation: (
      (Key: 'editor.bom.ansi'; Text: 'ANSI has no BOM and holds only the letters of the system language'),
      (Key: 'editor.bom.ansi'; Text: 'ANSI has no BOM and holds only the letters of the system language'))),
    (Name: 'UTF-16 LE'; CanHaveBom: True; UsuallyHasBom: True; Explanation: (
      (Key: 'editor.bom.utf16.off'; Text: 'Without BOM programs may not recognize UTF-16, FF2P included'),
      (Key: 'editor.bom.utf16.on'; Text: 'BOM tells programs that this is UTF-16: better keep it'))),
    (Name: 'UTF-16 BE'; CanHaveBom: True; UsuallyHasBom: True; Explanation: (
      (Key: 'editor.bom.utf16.off'; Text: 'Without BOM programs may not recognize UTF-16, FF2P included'),
      (Key: 'editor.bom.utf16.on'; Text: 'BOM tells programs that this is UTF-16: better keep it'))));

function EncodingName(AEncoding: TViewerEncoding): string;
begin
  Result := Rules[AEncoding].Name;
end;

function EncodingCaption(AEncoding: TViewerEncoding): string;
begin
  Result := EncodingName(AEncoding);
  if AEncoding = veAnsi then
    Result := Format('%s (%d)', [Result, TEncoding.Default.CodePage]);
end;

function SavedEncodingIndex(AEncoding: TViewerEncoding): Integer;
begin
  for Result := 0 to High(SavedEncodings) do
    if SavedEncodings[Result] = AEncoding then
      Exit;
  Result := -1;
end;

function CanHaveBom(AEncoding: TViewerEncoding): Boolean;
begin
  Result := Rules[AEncoding].CanHaveBom;
end;

function UsuallyHasBom(AEncoding: TViewerEncoding): Boolean;
begin
  Result := Rules[AEncoding].UsuallyHasBom;
end;

function BomExplanation(const ALanguage: IUiLanguage; AEncoding: TViewerEncoding;
  AHasBom: Boolean): string;
var
  Explanation: TExplanation;
begin
  Explanation := Rules[AEncoding].Explanation[AHasBom];
  Result := UiText(ALanguage, Explanation.Key, Explanation.Text);
end;

end.
