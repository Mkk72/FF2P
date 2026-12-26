unit FF2P.Smoke.StructuredCases;

interface

procedure RunStructuredSmoke;

implementation

uses
  System.SysUtils,
  FF2P.Core.Markdown,
  FF2P.Core.StructuredFormat;

var
  CheckCount: Integer = 0;

procedure Check(ACondition: Boolean; const AMessage: string);
begin
  Inc(CheckCount);
  if not ACondition then
    raise Exception.Create('FAIL: ' + AMessage);
  Writeln('PASS: ', AMessage);
end;

procedure RunStructuredSmoke;
var
  OutText, Again: string;
  Doc: TMarkdownDocument;
  Ok: Boolean;
  JsonInput: string;
  JsonExpected: string;
  XmlInput: string;
  XmlExpected: string;
begin
  CheckCount := 0;

  JsonInput :=
    '{"name":"FF2P","version":1.5,"enabled":true,"items":[1,2,{"nested":"a\"b"}],' +
    '"none":null,"unicode":"\u041F\u0440\u0438\u0432\u0435\u0442",' +
    '"emptyObj":{},"emptyArr":[]}';
  JsonExpected :=
    '{' + #10 +
    '  "name": "FF2P",' + #10 +
    '  "version": 1.5,' + #10 +
    '  "enabled": true,' + #10 +
    '  "items": [' + #10 +
    '    1,' + #10 +
    '    2,' + #10 +
    '    {' + #10 +
    '      "nested": "a\"b"' + #10 +
    '    }' + #10 +
    '  ],' + #10 +
    '  "none": null,' + #10 +
    '  "unicode": "\u041F\u0440\u0438\u0432\u0435\u0442",' + #10 +
    '  "emptyObj": {},' + #10 +
    '  "emptyArr": []' + #10 +
    '}';
  Ok := FormatJson(JsonInput, OutText);
  Check(Ok and (OutText = JsonExpected),
    'JSON objects, arrays, primitives, escapes and key order are pretty-printed');
  Check(FormatJson(OutText, Again) and (Again = OutText),
    'pretty-printed JSON is stable when formatted again');
  Check(not FormatJson('{"a":1,}', OutText) and (OutText = '{"a":1,}'),
    'invalid JSON reports failure and keeps the source untouched');
  Check(not FormatJson('', OutText) and not FormatJson('[1,2', OutText),
    'empty and truncated JSON are rejected');

  Doc := FormatStructuredDocument('{"a":1,"b":[2,3]}', sfJson, Ok);
  Check(Ok and (Length(Doc.Blocks) = 1) and (Doc.Blocks[0].Kind = mbCode) and
    (Doc.Blocks[0].Info = 'json') and
    (Doc.Blocks[0].Text = '{' + #10 + '  "a": 1,' + #10 + '  "b": [' + #10 +
      '    2,' + #10 + '    3' + #10 + '  ]' + #10 + '}'),
    'JSON formatting produces a highlighted json code document');
  Doc := FormatStructuredDocument('{"a":}', sfJson, Ok);
  Check((not Ok) and (Doc.Blocks[0].Info = 'json') and
    (Doc.Blocks[0].Text = '{"a":}'),
    'invalid JSON still renders safely as a code document');

  XmlInput :=
    '<?xml version="1.0" encoding="UTF-8"?>' + #10 +
    '<!-- Library -->' + #10 +
    '<library count="2">' + #10 +
    '  <book id="1">' + #10 +
    '    <title>Alpha</title>' + #10 +
    '    <tags><tag>one</tag><tag>two</tag></tags>' + #10 +
    '    <description>Line one &amp; more</description>' + #10 +
    '    <empty />' + #10 +
    '    <note><![CDATA[a < b]]></note>' + #10 +
    '  </book>' + #10 +
    '  <book id="2"><title>Beta</title></book>' + #10 +
    '</library>';
  XmlExpected :=
    '<?xml version="1.0" encoding="UTF-8"?>' + #10 +
    '<!-- Library -->' + #10 +
    '<library count="2">' + #10 +
    '  <book id="1">' + #10 +
    '    <title>Alpha</title>' + #10 +
    '    <tags>' + #10 +
    '      <tag>one</tag>' + #10 +
    '      <tag>two</tag>' + #10 +
    '    </tags>' + #10 +
    '    <description>Line one &amp; more</description>' + #10 +
    '    <empty />' + #10 +
    '    <note><![CDATA[a < b]]></note>' + #10 +
    '  </book>' + #10 +
    '  <book id="2">' + #10 +
    '    <title>Beta</title>' + #10 +
    '  </book>' + #10 +
    '</library>';
  Ok := FormatXml(XmlInput, OutText);
  Check(Ok and (OutText = XmlExpected),
    'XML declaration, comments, nested elements, attributes, leaf text and CDATA are pretty-printed');
  Check(FormatXml(OutText, Again) and (Again = OutText),
    'pretty-printed XML is stable when formatted again');
  Check(FormatXml('<item attr="a>b">x &amp; y</item>', OutText) and
    (OutText = '<item attr="a>b">x &amp; y</item>'),
    'XML tag end detection respects quotes and keeps text entities');
  Check(not FormatXml('<a><b></a>', OutText) and (OutText = '<a><b></a>'),
    'mismatched XML reports failure and keeps the source untouched');
  Check(not FormatXml('<a><b>', OutText) and
    not FormatXml('plain text', OutText) and not FormatXml('', OutText),
    'unclosed, non-XML and empty input are rejected');

  Doc := FormatStructuredDocument('<root><a/><b>text</b></root>', sfXml, Ok);
  Check(Ok and (Length(Doc.Blocks) = 1) and (Doc.Blocks[0].Kind = mbCode) and
    (Doc.Blocks[0].Info = 'xml') and
    (Doc.Blocks[0].Text = '<root>' + #10 + '  <a/>' + #10 +
      '  <b>text</b>' + #10 + '</root>'),
    'XML formatting produces a highlighted xml code document');
  Doc := FormatStructuredDocument('<root><a></root>', sfXml, Ok);
  Check((not Ok) and (Doc.Blocks[0].Info = 'xml') and
    (Doc.Blocks[0].Text = '<root><a></root>'),
    'invalid XML still renders safely as a code document');

  Check(IsJsonFileName('data.JSON') and IsJsonFileName('config.json') and
    not IsJsonFileName('app.js') and not IsJsonFileName('config.jsonc') and
    not IsJsonFileName('data.xml'),
    'JSON file names are recognized without claiming JavaScript or XML');
  Check(IsXmlFileName('page.XML') and IsXmlFileName('project.dproj') and
    IsXmlFileName('schema.xsd') and IsXmlFileName('icon.svg') and
    not IsXmlFileName('page.html') and not IsXmlFileName('page.xhtml') and
    not IsXmlFileName('readme.md') and not IsXmlFileName('app.json'),
    'XML file names are recognized without claiming HTML, Markdown or JSON');

  Writeln(Format('Structured Core Tests Found: %d; Passed: %d', [CheckCount, CheckCount]));
end;

end.
