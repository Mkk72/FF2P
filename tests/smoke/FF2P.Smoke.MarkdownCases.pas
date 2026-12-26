unit FF2P.Smoke.MarkdownCases;

interface

procedure RunMarkdownSmoke;

implementation

uses
  System.SysUtils,
  FF2P.Core.Markdown;

procedure Check(ACondition: Boolean; const AMessage: string);
begin
  if not ACondition then
    raise Exception.Create('FAIL: ' + AMessage);
  Writeln('PASS: ', AMessage);
end;

procedure RunMarkdownSmoke;
var
  Doc: TMarkdownDocument;
  Blocks: TArray<TMarkdownBlock>;
  Inlines: TMarkdownInlines;
  Item: TMarkdownInline;
  HasLink, HasBold, HasItalic, HasCode, HasStrike: Boolean;
  Plain: string;
begin
  Doc := ParseMarkdown('# Title' + #10#10 +
    'Hello **bold** and *italic* with `code` and [link](https://example.com).' + #10#10 +
    'Second paragraph' + #10 + 'continues here.');
  Blocks := Doc.Blocks;
  Check((Length(Blocks) = 3) and (Blocks[0].Kind = mbHeading) and
    (Blocks[0].Level = 1) and (MarkdownInlineText(Blocks[0].Inlines) = 'Title') and
    (Blocks[1].Kind = mbParagraph) and (Blocks[2].Kind = mbParagraph) and
    (MarkdownInlineText(Blocks[2].Inlines) = 'Second paragraph continues here.'),
    'markdown headings and paragraphs are parsed and soft-wrapped');
  Inlines := Blocks[1].Inlines;
  HasBold := False;
  HasItalic := False;
  HasCode := False;
  HasLink := False;
  for Item in Inlines do
  begin
    if (Item.Text = 'bold') and Item.Bold then
      HasBold := True;
    if (Item.Text = 'italic') and Item.Italic then
      HasItalic := True;
    if (Item.Kind = mikCode) and (Item.Text = 'code') then
      HasCode := True;
    if (Item.Text = 'link') and (Item.Url = 'https://example.com') then
      HasLink := True;
  end;
  Check(HasBold and HasItalic and HasCode and HasLink,
    'bold, italic, inline code and links become inline runs');

  Doc := ParseMarkdown('- one' + #10 + '- two' + #10 + '  - nested' + #10 +
    '1. first' + #10 + '2. second' + #10 + '- [x] done' + #10 + '- [ ] todo');
  Blocks := Doc.Blocks;
  Check((Length(Blocks) = 7) and (Blocks[0].Kind = mbListItem) and
    (Blocks[0].Level = 0) and not Blocks[0].Ordered and
    (MarkdownInlineText(Blocks[0].Inlines) = 'one') and
    (Blocks[2].Level = 1) and (MarkdownInlineText(Blocks[2].Inlines) = 'nested') and
    Blocks[3].Ordered and (Blocks[3].Ordinal = 1) and
    Blocks[4].Ordered and (Blocks[4].Ordinal = 2) and
    (Blocks[5].TaskState = 2) and (MarkdownInlineText(Blocks[5].Inlines) = 'done') and
    (Blocks[6].TaskState = 1) and (MarkdownInlineText(Blocks[6].Inlines) = 'todo'),
    'bullet, nested, numbered and task list items are parsed');

  Doc := ParseMarkdown('```pascal' + #10 + 'WriteLn(1);' + #10 + '```' + #10#10 +
    '> quoted **text**' + #10#10 + '---' + #10#10 + '![alt](pic.png)');
  Blocks := Doc.Blocks;
  Check((Length(Blocks) = 4) and (Blocks[0].Kind = mbCode) and
    (Blocks[0].Info = 'pascal') and (Blocks[0].Text = 'WriteLn(1);') and
    (Blocks[1].Kind = mbParagraph) and (Blocks[1].QuoteLevel = 1) and
    (MarkdownInlineText(Blocks[1].Inlines) = 'quoted text') and
    (Blocks[2].Kind = mbRule) and (Blocks[3].Kind = mbImage) and
    (Blocks[3].Info = 'alt') and (Blocks[3].Url = 'pic.png'),
    'fenced code, blockquotes, rules and images are parsed');

  Doc := ParseMarkdown('before' + #10#10 + '    line1' + #10 + '    line2' +
    #10#10 + 'after');
  Blocks := Doc.Blocks;
  Check((Length(Blocks) = 3) and (Blocks[0].Kind = mbParagraph) and
    (Blocks[1].Kind = mbCode) and (Blocks[1].Text = 'line1' + #10 + 'line2') and
    (Blocks[2].Kind = mbParagraph),
    'indented code blocks keep their lines without surrounding paragraphs');

  Doc := ParseMarkdown('| Name | Qty |' + #10 + '| :--- | ---: |' + #10 +
    '| Alpha | 1 |' + #10 + '| Beta | 2 |');
  Blocks := Doc.Blocks;
  Check((Length(Blocks) = 1) and (Blocks[0].Kind = mbTable) and
    (Length(Blocks[0].Rows) = 3) and (Length(Blocks[0].Rows[0]) = 2) and
    (Blocks[0].Rows[0][0].Align = mtaLeft) and
    (Blocks[0].Rows[0][1].Align = mtaRight) and
    (MarkdownInlineText(Blocks[0].Rows[0][1].Inlines) = 'Qty') and
    (MarkdownInlineText(Blocks[0].Rows[2][0].Inlines) = 'Beta'),
    'pipe tables keep headers, cells and column alignment');

  Doc := ParseMarkdown('2 \* 3 &amp; <https://example.com>' + '  ' + #10 + 'next');
  Blocks := Doc.Blocks;
  HasLink := False;
  for Item in Blocks[0].Inlines do
    if (Item.Text = 'https://example.com') and (Item.Url = 'https://example.com') then
      HasLink := True;
  Plain := MarkdownInlineText(Blocks[0].Inlines);
  Check(HasLink and (Pos('2 * 3 &', Plain) = 1) and
    (Pos(#10 + 'next', Plain) > 0) and
    (MarkdownPlainText(Doc) = '2 * 3 & https://example.com' + #10 + 'next' + #10),
    'escapes, entities, autolinks and hard line breaks survive parsing');

  Doc := ParseMarkdown('Sub' + #10 + '---' + #10#10 + '~~gone~~ and _soft_');
  Blocks := Doc.Blocks;
  HasStrike := False;
  HasItalic := False;
  for Item in Blocks[1].Inlines do
  begin
    if (Item.Text = 'gone') and Item.Strike then
      HasStrike := True;
    if (Item.Text = 'soft') and Item.Italic then
      HasItalic := True;
  end;
  Check((Blocks[0].Kind = mbHeading) and (Blocks[0].Level = 2) and
    (MarkdownInlineText(Blocks[0].Inlines) = 'Sub') and HasStrike and HasItalic,
    'setext headings, strikethrough and underscore emphasis are parsed');
  Check(IsMarkdownFileName('README.md') and IsMarkdownFileName('notes.MARKDOWN') and
    not IsMarkdownFileName('readme.txt'),
    'markdown file names are recognized by extension');
  Doc := ParseMarkdown('File <code>.ini and <b>tag</b>');
  Check(MarkdownInlineText(Doc.Blocks[0].Inlines) = 'File <code>.ini and <b>tag</b>',
    'unknown angle-bracket placeholders stay visible as text');

  Writeln('Markdown Core Tests Found: 10; Passed: 10');
end;

end.
