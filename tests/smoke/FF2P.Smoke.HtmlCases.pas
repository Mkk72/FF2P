unit FF2P.Smoke.HtmlCases;

interface

procedure RunHtmlSmoke;

implementation

uses
  System.SysUtils,
  FF2P.Core.Html,
  FF2P.Core.Markdown;

var
  CheckCount: Integer = 0;

procedure Check(ACondition: Boolean; const AMessage: string);
begin
  Inc(CheckCount);
  if not ACondition then
    raise Exception.Create('FAIL: ' + AMessage);
  Writeln('PASS: ', AMessage);
end;

function HasInline(const AInlines: TMarkdownInlines; AKind: TMarkdownInlineKind;
  const AText: string; ABold, AItalic: Boolean): Boolean;
var
  Run: TMarkdownInline;
begin
  Result := False;
  for Run in AInlines do
    if (Run.Kind = AKind) and (Run.Text = AText) and (Run.Bold = ABold) and
      (Run.Italic = AItalic) then
      Exit(True);
end;

function HasLink(const AInlines: TMarkdownInlines; const AText, AUrl: string): Boolean;
var
  Run: TMarkdownInline;
begin
  Result := False;
  for Run in AInlines do
    if (Run.Text = AText) and (Run.Url = AUrl) then
      Exit(True);
end;

function InlineImage(const AInlines: TMarkdownInlines; const AAlt, AUrl: string): Boolean;
var
  Run: TMarkdownInline;
begin
  Result := False;
  for Run in AInlines do
    if (Run.Kind = mikImage) and (Run.Text = AAlt) and (Run.Url = AUrl) then
      Exit(True);
end;

procedure RunHtmlSmoke;
var
  Doc: TMarkdownDocument;
  Blocks: TArray<TMarkdownBlock>;
  Title: string;
begin
  CheckCount := 0;
  Doc := ParseHtmlWithTitle(
    '<!DOCTYPE html><html><head><title>Demo &amp; Test</title>' +
    '<style>h1{color:red}</style><script>alert(1)</script></head><body>' +
    '<h1>Main &amp; Title</h1>' + #10 +
    '<p>Hello <b>bold</b>, <i>italic</i>, <code>x := 1;</code>, ' +
    '<a href="https://example.com/a?x=1&amp;y=2">link</a> and ' +
    '<strong>strong</strong> &mdash; end.</p>' +
    '<p>Second line<br>next line</p></body></html>', Title);
  Blocks := Doc.Blocks;
  Check((Title = 'Demo & Test') and (Length(Blocks) = 3) and
    (Blocks[0].Kind = mbHeading) and (Blocks[0].Level = 1) and
    (MarkdownInlineText(Blocks[0].Inlines) = 'Main & Title'),
    'HTML title, headings and document block structure are parsed');
  Check((Blocks[1].Kind = mbParagraph) and
    HasInline(Blocks[1].Inlines, mikText, 'bold', True, False) and
    HasInline(Blocks[1].Inlines, mikText, 'italic', False, True) and
    HasInline(Blocks[1].Inlines, mikCode, 'x := 1;', False, False) and
    HasLink(Blocks[1].Inlines, 'link', 'https://example.com/a?x=1&y=2') and
    HasInline(Blocks[1].Inlines, mikText, 'strong', True, False) and
    (Pos('Hello ', MarkdownInlineText(Blocks[1].Inlines)) = 1),
    'HTML inline bold, italic, code, links, strong and entities are parsed');
  Check((Blocks[2].Kind = mbParagraph) and
    (MarkdownInlineText(Blocks[2].Inlines) = 'Second line' + #10 + 'next line'),
    'HTML br forces a line break and source whitespace is collapsed');

  Doc := ParseHtml('<ul><li>one</li><li>two<ul><li>nested</li></ul></li></ul>' +
    '<ol start="3"><li>third</li><li>fourth</li></ol>');
  Blocks := Doc.Blocks;
  Check((Length(Blocks) = 5) and (Blocks[0].Kind = mbListItem) and
    not Blocks[0].Ordered and (Blocks[0].Level = 0) and
    (MarkdownInlineText(Blocks[0].Inlines) = 'one') and
    (MarkdownInlineText(Blocks[1].Inlines) = 'two') and
    (Blocks[2].Level = 1) and not Blocks[2].Ordered and
    (MarkdownInlineText(Blocks[2].Inlines) = 'nested') and
    Blocks[3].Ordered and (Blocks[3].Ordinal = 3) and
    (MarkdownInlineText(Blocks[3].Inlines) = 'third') and
    Blocks[4].Ordered and (Blocks[4].Ordinal = 4),
    'HTML nested unordered lists and numbered lists with start are parsed');

  Doc := ParseHtml('<table><thead><tr><th>Name</th><th align="right">Qty</th></tr></thead>' +
    '<tbody><tr><td>A &amp; B</td><td align="right">1</td></tr>' +
    '<tr><td>C</td><td>2</td></tr></tbody></table>');
  Blocks := Doc.Blocks;
  Check((Length(Blocks) = 1) and (Blocks[0].Kind = mbTable) and
    Blocks[0].TableHasHeader and (Length(Blocks[0].Rows) = 3) and
    (MarkdownInlineText(Blocks[0].Rows[0][0].Inlines) = 'Name') and
    (Blocks[0].Rows[0][1].Align = mtaRight) and
    (MarkdownInlineText(Blocks[0].Rows[1][0].Inlines) = 'A & B') and
    (Blocks[0].Rows[1][1].Align = mtaRight) and
    (MarkdownInlineText(Blocks[0].Rows[2][0].Inlines) = 'C'),
    'HTML tables keep header cells, rows, alignment and entities');

  Doc := ParseHtml('<table><tr><td>a</td><td>b</td></tr>' +
    '<tr><td>1</td><td>2</td></tr></table>');
  Blocks := Doc.Blocks;
  Check((Length(Blocks) = 1) and (Blocks[0].Kind = mbTable) and
    not Blocks[0].TableHasHeader and (Length(Blocks[0].Rows) = 2) and
    (MarkdownInlineText(Blocks[0].Rows[0][1].Inlines) = 'b') and
    (MarkdownInlineText(Blocks[0].Rows[1][1].Inlines) = '2'),
    'HTML tables without th/thead are not marked as having a header');

  Doc := ParseHtml('<pre><code class="language-pascal">begin' + #10 +
    '  x := 1;' + #10 + 'end;</code></pre>' +
    '<blockquote><p>Quote <b>bold</b></p><p>Next</p></blockquote><hr>');
  Blocks := Doc.Blocks;
  Check((Length(Blocks) = 4) and (Blocks[0].Kind = mbCode) and
    (Blocks[0].Info = 'pascal') and
    (Blocks[0].Text = 'begin' + #10 + '  x := 1;' + #10 + 'end;') and
    (Blocks[1].Kind = mbParagraph) and (Blocks[1].QuoteLevel = 1) and
    HasInline(Blocks[1].Inlines, mikText, 'bold', True, False) and
    (Blocks[2].Kind = mbParagraph) and (Blocks[2].QuoteLevel = 1) and
    (MarkdownInlineText(Blocks[2].Inlines) = 'Next') and
    (Blocks[3].Kind = mbRule),
    'HTML pre/code with language, blockquotes and horizontal rules are parsed');

  Doc := ParseHtml('<p>Open <a href="docs/page.html">the page</a> or ' +
    '<a href="https://example.com">site</a>.</p>' +
    '<p><img src="images/pic.png" alt="A picture"></p>' +
    '<p>Inline <img src="i.png" alt="icon"> icon</p>');
  Blocks := Doc.Blocks;
  Check((Length(Blocks) = 3) and (Blocks[0].Kind = mbParagraph) and
    HasLink(Blocks[0].Inlines, 'the page', 'docs/page.html') and
    HasLink(Blocks[0].Inlines, 'site', 'https://example.com') and
    (Blocks[1].Kind = mbImage) and (Blocks[1].Info = 'A picture') and
    (Blocks[1].Url = 'images/pic.png') and (Blocks[2].Kind = mbParagraph) and
    InlineImage(Blocks[2].Inlines, 'icon', 'i.png'),
    'HTML links and inline and block images map to rendered links and images');

  Doc := ParseHtml('<!DOCTYPE html><html><body><p>One<p>Two</div>' +
    '<ul><li>a<li>b</ul><script>if (x < 1) {}</script>' +
    '<p>Three &copy; &lt;tag&gt;</p><img src=x.png alt=Y></body></html>');
  Blocks := Doc.Blocks;
  Check((Length(Blocks) = 6) and (Blocks[0].Kind = mbParagraph) and
    (MarkdownInlineText(Blocks[0].Inlines) = 'One') and
    (MarkdownInlineText(Blocks[1].Inlines) = 'Two') and
    (Blocks[2].Kind = mbListItem) and (Blocks[3].Kind = mbListItem) and
    (MarkdownInlineText(Blocks[3].Inlines) = 'b') and
    (MarkdownInlineText(Blocks[4].Inlines) = 'Three ' + #$00A9 + ' <tag>') and
    (Blocks[5].Kind = mbImage) and (Blocks[5].Url = 'x.png') and
    (Blocks[5].Info = 'Y'),
    'HTML tolerates omitted closing tags and skips script and style content');

  Doc := ParseHtml('<p><b>Bold <i>both</i></b> and <s>gone</s> plus ' +
    '<code>a b</code>.</p>');
  Blocks := Doc.Blocks;
  Check((Length(Blocks) = 1) and
    (MarkdownInlineText(Blocks[0].Inlines) = 'Bold both and gone plus a b.') and
    HasInline(Blocks[0].Inlines, mikText, 'Bold ', True, False) and
    HasInline(Blocks[0].Inlines, mikText, 'both', True, True) and
    HasInline(Blocks[0].Inlines, mikCode, 'a b', False, False),
    'HTML nested inline styles keep single spaces between runs');

  Doc := ParseHtml('Plain text &amp; more');
  Blocks := Doc.Blocks;
  Check((Length(Blocks) = 1) and (Blocks[0].Kind = mbParagraph) and
    (MarkdownInlineText(Blocks[0].Inlines) = 'Plain text & more') and
    (Length(ParseHtml('').Blocks) = 0),
    'plain HTML text becomes a paragraph and empty input becomes an empty document');

  Check(IsHtmlFileName('page.HTML') and IsHtmlFileName('index.htm') and
    IsHtmlFileName('doc.xhtml') and not IsHtmlFileName('readme.md') and
    not IsHtmlFileName('data.xml') and not IsHtmlFileName('page.txt'),
    'HTML file names are recognized by extension without claiming XML or Markdown');

  Writeln(Format('HTML Core Tests Found: %d; Passed: %d', [CheckCount, CheckCount]));
end;

end.
