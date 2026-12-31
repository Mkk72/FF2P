unit FF2P.Presentation.DocumentPalette;

interface

uses
  System.UITypes,
  FF2P.Core.SyntaxHighlight,
  FF2P.Presentation.Theme;

type
  { Colors of a formatted document: Markdown, HTML, JSON and XML. }
  TDocumentPalette = record
    Background, Text, Heading, Muted, Link: TAlphaColor;
    CodeBg, CodeText, Border, Rule, HeaderBg, QuoteBar: TAlphaColor;
    Highlight: array[THighlightKind] of TAlphaColor;
  end;

function DocumentPalette(AMode: TAppThemeMode): TDocumentPalette;

implementation

const
  Palettes: array[TAppThemeMode] of TDocumentPalette = (
    (Background: $FFFFFFFF; Text: $FF1F2937; Heading: $FF111827; Muted: $FF4B5563;
      Link: $FF1D4ED8; CodeBg: $FFF3F4F6; CodeText: $FF111827; Border: $FFD1D5DB;
      Rule: $FFE5E7EB; HeaderBg: $FFF3F4F6; QuoteBar: $FFD1D5DB;
      Highlight: (
        $FF1F2328 {plain}, $FFCF222E {keyword}, $FF8250DF {type}, $FF0550AE {builtin},
        $FF0A3069 {string}, $FF0550AE {number}, $FF6E7781 {comment}, $FF57606A {operator},
        $FF57606A {punctuation}, $FF953800 {variable}, $FF0550AE {attribute name},
        $FF0A3069 {attribute value}, $FF116329 {tag}, $FF0550AE {key},
        $FF8250DF {preprocessor}, $FF0550AE {constant}, $FF8250DF {decorator},
        $FF8250DF {function}, $FF116329 {inserted}, $FF82071E {deleted}, $FF8250DF {meta},
        $FF8250DF {directive}, $FF0550AE {property}, $FF116329 {selector})),
    (Background: $FF2B2D3A; Text: $FFE6E9EF; Heading: $FFF9FAFB; Muted: $FFB6C2CF;
      Link: $FF7AB7FF; CodeBg: $FF363948; CodeText: $FFE6EDF3; Border: $FF525669;
      Rule: $FF454959; HeaderBg: $FF363948; QuoteBar: $FF6B7086;
      Highlight: (
        $FFE6EDF3 {plain}, $FFFF8F87 {keyword}, $FFD2A8FF {type}, $FF79C0FF {builtin},
        $FFA5D6FF {string}, $FF79C0FF {number}, $FFA9B3C0 {comment}, $FFC9D1D9 {operator},
        $FFC9D1D9 {punctuation}, $FFFFA657 {variable}, $FF79C0FF {attribute name},
        $FFA5D6FF {attribute value}, $FF7EE787 {tag}, $FF79C0FF {key},
        $FFD2A8FF {preprocessor}, $FF79C0FF {constant}, $FFD2A8FF {decorator},
        $FFD2A8FF {function}, $FF7EE787 {inserted}, $FFFFA198 {deleted}, $FFD2A8FF {meta},
        $FFD2A8FF {directive}, $FF79C0FF {property}, $FF7EE787 {selector})));

function DocumentPalette(AMode: TAppThemeMode): TDocumentPalette;
begin
  Result := Palettes[AMode];
end;

end.
