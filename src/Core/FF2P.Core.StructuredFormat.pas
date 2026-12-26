unit FF2P.Core.StructuredFormat;

interface

uses
  System.SysUtils,
  FF2P.Core.Markdown;

type
  TStructuredFormatKind = (sfJson, sfXml);

function IsJsonFileName(const AFileName: string): Boolean;
function IsXmlFileName(const AFileName: string): Boolean;
function FormatJson(const AText: string; out AFormatted: string): Boolean;
function FormatXml(const AText: string; out AFormatted: string): Boolean;
function FormatStructuredDocument(const AText: string; AKind: TStructuredFormatKind;
  out AFormatted: Boolean): TMarkdownDocument;

implementation

uses
  System.Generics.Collections,
  System.StrUtils;

function IsJsonFileName(const AFileName: string): Boolean;
var
  Extension: string;
begin
  Extension := LowerCase(ExtractFileExt(AFileName));
  Result := Extension = '.json';
end;

function IsXmlFileName(const AFileName: string): Boolean;
var
  Extension: string;
begin
  Extension := LowerCase(ExtractFileExt(AFileName));
  Result := (Extension = '.xml') or (Extension = '.xsd') or
    (Extension = '.xsl') or (Extension = '.xslt') or (Extension = '.svg') or
    (Extension = '.xaml') or (Extension = '.plist') or (Extension = '.config') or
    (Extension = '.manifest') or (Extension = '.csproj') or
    (Extension = '.vbproj') or (Extension = '.fsproj') or
    (Extension = '.dproj') or (Extension = '.props') or
    (Extension = '.targets') or (Extension = '.resx') or
    (Extension = '.vcxproj') or (Extension = '.nuspec') or
    (Extension = '.rss') or (Extension = '.atom') or (Extension = '.opml');
end;

type
  TJsonFormatter = class
  private
    FText: string;
    FPos: Integer;
    FOut: TStringBuilder;
    FDepth: Integer;
    procedure SkipWhitespace;
    procedure AppendIndent;
    procedure AppendLineBreak;
    function ParseValue: Boolean;
    function ParseObject: Boolean;
    function ParseArray: Boolean;
    function ParseString: Boolean;
    function ParseNumber: Boolean;
    function ParseLiteral(const ALiteral: string): Boolean;
  public
    constructor Create(const AText: string);
    destructor Destroy; override;
    function Format(out AFormatted: string): Boolean;
  end;

constructor TJsonFormatter.Create(const AText: string);
begin
  inherited Create;
  FText := AText;
  FPos := 1;
  FOut := TStringBuilder.Create;
end;

destructor TJsonFormatter.Destroy;
begin
  FOut.Free;
  inherited;
end;

procedure TJsonFormatter.SkipWhitespace;
begin
  while (FPos <= Length(FText)) and (FText[FPos] in [' ', #9, #10, #13]) do
    Inc(FPos);
end;

procedure TJsonFormatter.AppendIndent;
begin
  if FDepth > 0 then
    FOut.Append(StringOfChar(' ', FDepth * 2));
end;

procedure TJsonFormatter.AppendLineBreak;
begin
  FOut.Append(#10);
  AppendIndent;
end;

function TJsonFormatter.Format(out AFormatted: string): Boolean;
begin
  AFormatted := '';
  FDepth := 0;
  FPos := 1;
  SkipWhitespace;
  Result := ParseValue;
  if Result then
  begin
    SkipWhitespace;
    Result := FPos > Length(FText);
  end;
  if Result then
    AFormatted := FOut.ToString;
end;

function TJsonFormatter.ParseValue: Boolean;
begin
  SkipWhitespace;
  if FPos > Length(FText) then
    Exit(False);
  case FText[FPos] of
    '{': Result := ParseObject;
    '[': Result := ParseArray;
    '"': Result := ParseString;
    't': Result := ParseLiteral('true');
    'f': Result := ParseLiteral('false');
    'n': Result := ParseLiteral('null');
    '-', '0'..'9': Result := ParseNumber;
  else
    Result := False;
  end;
end;

function TJsonFormatter.ParseLiteral(const ALiteral: string): Boolean;
begin
  Result := Copy(FText, FPos, Length(ALiteral)) = ALiteral;
  if Result then
  begin
    FOut.Append(ALiteral);
    Inc(FPos, Length(ALiteral));
  end;
end;

function TJsonFormatter.ParseNumber: Boolean;
var
  P: Integer;

  function IsDigit: Boolean;
  begin
    Result := (P <= Length(FText)) and (FText[P] in ['0'..'9']);
  end;

begin
  P := FPos;
  if (P <= Length(FText)) and (FText[P] = '-') then
    Inc(P);
  if not IsDigit then
    Exit(False);
  if FText[P] = '0' then
    Inc(P)
  else
    while IsDigit do
      Inc(P);
  if (P <= Length(FText)) and (FText[P] = '.') then
  begin
    Inc(P);
    if not IsDigit then
      Exit(False);
    while IsDigit do
      Inc(P);
  end;
  if (P <= Length(FText)) and (FText[P] in ['e', 'E']) then
  begin
    Inc(P);
    if (P <= Length(FText)) and (FText[P] in ['+', '-']) then
      Inc(P);
    if not IsDigit then
      Exit(False);
    while IsDigit do
      Inc(P);
  end;
  FOut.Append(Copy(FText, FPos, P - FPos));
  FPos := P;
  Result := True;
end;

function TJsonFormatter.ParseString: Boolean;
var
  Start, P, Index: Integer;
  CharCode: Char;

  function IsHexChar(const AChar: Char): Boolean;
  begin
    Result := AChar in ['0'..'9', 'a'..'f', 'A'..'F'];
  end;

begin
  if (FPos > Length(FText)) or (FText[FPos] <> '"') then
    Exit(False);
  Start := FPos;
  P := FPos + 1;
  while P <= Length(FText) do
  begin
    CharCode := FText[P];
    if CharCode = '"' then
    begin
      Inc(P);
      FOut.Append(Copy(FText, Start, P - Start));
      FPos := P;
      Exit(True);
    end;
    if CharCode = '\' then
    begin
      Inc(P);
      if P > Length(FText) then
        Exit(False);
      if FText[P] = 'u' then
      begin
        if P + 4 > Length(FText) then
          Exit(False);
        for Index := 1 to 4 do
          if not IsHexChar(FText[P + Index]) then
            Exit(False);
        Inc(P, 4);
      end;
      Inc(P);
      Continue;
    end;
    if Ord(CharCode) < 32 then
      Exit(False);
    Inc(P);
  end;
  Result := False;
end;

function TJsonFormatter.ParseObject: Boolean;
begin
  FOut.Append('{');
  Inc(FPos);
  SkipWhitespace;
  if (FPos <= Length(FText)) and (FText[FPos] = '}') then
  begin
    Inc(FPos);
    FOut.Append('}');
    Exit(True);
  end;
  Inc(FDepth);
  while True do
  begin
    AppendLineBreak;
    SkipWhitespace;
    if not ParseString then
      Exit(False);
    SkipWhitespace;
    if (FPos > Length(FText)) or (FText[FPos] <> ':') then
      Exit(False);
    Inc(FPos);
    FOut.Append(': ');
    if not ParseValue then
      Exit(False);
    SkipWhitespace;
    if FPos > Length(FText) then
      Exit(False);
    if FText[FPos] = ',' then
    begin
      Inc(FPos);
      FOut.Append(',');
      Continue;
    end;
    if FText[FPos] = '}' then
    begin
      Inc(FPos);
      Break;
    end;
    Exit(False);
  end;
  Dec(FDepth);
  AppendLineBreak;
  FOut.Append('}');
  Result := True;
end;

function TJsonFormatter.ParseArray: Boolean;
begin
  FOut.Append('[');
  Inc(FPos);
  SkipWhitespace;
  if (FPos <= Length(FText)) and (FText[FPos] = ']') then
  begin
    Inc(FPos);
    FOut.Append(']');
    Exit(True);
  end;
  Inc(FDepth);
  while True do
  begin
    AppendLineBreak;
    SkipWhitespace;
    if not ParseValue then
      Exit(False);
    SkipWhitespace;
    if FPos > Length(FText) then
      Exit(False);
    if FText[FPos] = ',' then
    begin
      Inc(FPos);
      FOut.Append(',');
      Continue;
    end;
    if FText[FPos] = ']' then
    begin
      Inc(FPos);
      Break;
    end;
    Exit(False);
  end;
  Dec(FDepth);
  AppendLineBreak;
  FOut.Append(']');
  Result := True;
end;

function FormatJson(const AText: string; out AFormatted: string): Boolean;
var
  Formatter: TJsonFormatter;
begin
  Formatter := TJsonFormatter.Create(AText);
  try
    Result := Formatter.Format(AFormatted);
  finally
    Formatter.Free;
  end;
  if not Result then
    AFormatted := AText;
end;

type
  TXmlNodeKind = (xnElement, xnText, xnComment, xnCData, xnPI, xnDoctype);

  TXmlNode = class
  public
    Kind: TXmlNodeKind;
    Tag: string;
    Raw: string;
    SelfClosing: Boolean;
    Children: TObjectList<TXmlNode>;
    constructor Create(AKind: TXmlNodeKind);
    destructor Destroy; override;
  end;

constructor TXmlNode.Create(AKind: TXmlNodeKind);
begin
  inherited Create;
  Kind := AKind;
  Children := TObjectList<TXmlNode>.Create;
end;

destructor TXmlNode.Destroy;
begin
  Children.Free;
  inherited;
end;

type
  TXmlFormatter = class
  private
    FText: string;
    FPos: Integer;
    FOut: TStringBuilder;
    FWellFormed: Boolean;
    FElementCount: Integer;
    FRoot: TXmlNode;
    procedure ParseDocument;
    function FindTagEnd(AStart: Integer): Integer;
    procedure ScanDoctype(var AEndPos: Integer);
    procedure AppendLine(AIndent: Integer; const AText: string);
    procedure RenderNode(ANode: TXmlNode; AIndent: Integer);
    procedure RenderRoot;
    function HasStructuralChildren(ANode: TXmlNode): Boolean;
    function LeafContent(ANode: TXmlNode): string;
  public
    constructor Create(const AText: string);
    destructor Destroy; override;
    function Format(out AFormatted: string): Boolean;
  end;

constructor TXmlFormatter.Create(const AText: string);
begin
  inherited Create;
  FText := AText;
  FOut := TStringBuilder.Create;
end;

destructor TXmlFormatter.Destroy;
begin
  FRoot.Free;
  FOut.Free;
  inherited;
end;

function TXmlFormatter.FindTagEnd(AStart: Integer): Integer;
var
  Index: Integer;
  Quote: Char;
begin
  Quote := #0;
  for Index := AStart to Length(FText) do
  begin
    if Quote <> #0 then
    begin
      if FText[Index] = Quote then
        Quote := #0;
    end
    else if FText[Index] in ['"', ''''] then
      Quote := FText[Index]
    else if FText[Index] = '>' then
      Exit(Index);
  end;
  Result := 0;
end;

procedure TXmlFormatter.ScanDoctype(var AEndPos: Integer);
var
  Index, BracketDepth: Integer;
  Quote: Char;
begin
  AEndPos := 0;
  Index := FPos + 2;
  BracketDepth := 0;
  Quote := #0;
  while Index <= Length(FText) do
  begin
    if Quote <> #0 then
    begin
      if FText[Index] = Quote then
        Quote := #0;
    end
    else
    begin
      case FText[Index] of
        '"', '''': Quote := FText[Index];
        '[': Inc(BracketDepth);
        ']': if BracketDepth > 0 then Dec(BracketDepth);
        '>':
          if BracketDepth = 0 then
          begin
            AEndPos := Index;
            Exit;
          end;
      end;
    end;
    Inc(Index);
  end;
end;

procedure TXmlFormatter.ParseDocument;
var
  Stack: TList<TXmlNode>;
  Node: TXmlNode;
  TagStart, TagEnd, NameStart, NameEnd, ClosePos, Index: Integer;
  TagName, Raw: string;
  SelfClosing: Boolean;

  procedure AddNode(AParent: TXmlNode; ANode: TXmlNode);
  begin
    AParent.Children.Add(ANode);
  end;

  function StackTop: TXmlNode;
  begin
    Result := Stack[Stack.Count - 1];
  end;

begin
  FRoot := TXmlNode.Create(xnElement);
  FRoot.Tag := '#document';
  Stack := TList<TXmlNode>.Create;
  try
    Stack.Add(FRoot);
    while FPos <= Length(FText) do
    begin
      if FText[FPos] <> '<' then
      begin
        TagStart := FPos;
        while (FPos <= Length(FText)) and (FText[FPos] <> '<') do
          Inc(FPos);
        Node := TXmlNode.Create(xnText);
        Node.Raw := Copy(FText, TagStart, FPos - TagStart);
        AddNode(StackTop, Node);
        Continue;
      end;
      if Copy(FText, FPos, 4) = '<!--' then
      begin
        ClosePos := PosEx('-->', FText, FPos + 4);
        if ClosePos = 0 then
        begin
          FWellFormed := False;
          Break;
        end;
        Node := TXmlNode.Create(xnComment);
        Node.Raw := Copy(FText, FPos, ClosePos + 3 - FPos);
        AddNode(StackTop, Node);
        FPos := ClosePos + 3;
        Continue;
      end;
      if Copy(FText, FPos, 9) = '<![CDATA[' then
      begin
        ClosePos := PosEx(']]>', FText, FPos + 9);
        if ClosePos = 0 then
        begin
          FWellFormed := False;
          Break;
        end;
        Node := TXmlNode.Create(xnCData);
        Node.Raw := Copy(FText, FPos, ClosePos + 3 - FPos);
        AddNode(StackTop, Node);
        FPos := ClosePos + 3;
        Continue;
      end;
      if Copy(FText, FPos, 2) = '<?' then
      begin
        ClosePos := PosEx('?>', FText, FPos + 2);
        if ClosePos = 0 then
        begin
          FWellFormed := False;
          Break;
        end;
        Node := TXmlNode.Create(xnPI);
        Node.Raw := Copy(FText, FPos, ClosePos + 2 - FPos);
        AddNode(StackTop, Node);
        FPos := ClosePos + 2;
        Continue;
      end;
      if Copy(FText, FPos, 2) = '<!' then
      begin
        ScanDoctype(TagEnd);
        if TagEnd = 0 then
        begin
          FWellFormed := False;
          Break;
        end;
        Node := TXmlNode.Create(xnDoctype);
        Node.Raw := Copy(FText, FPos, TagEnd - FPos + 1);
        AddNode(StackTop, Node);
        FPos := TagEnd + 1;
        Continue;
      end;
      if Copy(FText, FPos, 2) = '</' then
      begin
        TagStart := FPos;
        Inc(FPos, 2);
        while (FPos <= Length(FText)) and (FText[FPos] <= ' ') do
          Inc(FPos);
        NameStart := FPos;
        while (FPos <= Length(FText)) and not (FText[FPos] in [' ', #9, #10,
          #13, '>']) do
          Inc(FPos);
        TagName := Copy(FText, NameStart, FPos - NameStart);
        TagEnd := FindTagEnd(FPos);
        if TagEnd = 0 then
        begin
          FWellFormed := False;
          Break;
        end;
        FPos := TagEnd + 1;
        ClosePos := -1;
        for Index := Stack.Count - 1 downto 1 do
          if Stack[Index].Tag = TagName then
          begin
            ClosePos := Index;
            Break;
          end;
        if ClosePos < 0 then
          FWellFormed := False
        else
        begin
          if ClosePos <> Stack.Count - 1 then
            FWellFormed := False;
          while Stack.Count - 1 >= ClosePos do
            Stack.Delete(Stack.Count - 1);
        end;
        Continue;
      end;
      TagStart := FPos;
      TagEnd := FindTagEnd(TagStart);
      if TagEnd = 0 then
      begin
        FWellFormed := False;
        Break;
      end;
      Raw := Copy(FText, TagStart, TagEnd - TagStart + 1);
      NameStart := TagStart + 1;
      while (NameStart <= TagEnd) and (FText[NameStart] <= ' ') do
        Inc(NameStart);
      NameEnd := NameStart;
      while (NameEnd <= TagEnd) and not (FText[NameEnd] in [' ', #9, #10,
        #13, '>', '/']) do
        Inc(NameEnd);
      TagName := Copy(FText, NameStart, NameEnd - NameStart);
      if (TagName = '') or (TagName[1] = '!') then
      begin
        Node := TXmlNode.Create(xnDoctype);
        Node.Raw := Raw;
        AddNode(StackTop, Node);
        FPos := TagEnd + 1;
        Continue;
      end;
      SelfClosing := Trim(Copy(Raw, 1, Length(Raw) - 1)).EndsWith('/');
      Node := TXmlNode.Create(xnElement);
      Node.Tag := TagName;
      Node.Raw := Raw;
      Node.SelfClosing := SelfClosing;
      AddNode(StackTop, Node);
      Inc(FElementCount);
      FPos := TagEnd + 1;
      if not SelfClosing then
        Stack.Add(Node);
    end;
    if Stack.Count > 1 then
      FWellFormed := False;
  finally
    Stack.Free;
  end;
end;

procedure TXmlFormatter.AppendLine(AIndent: Integer; const AText: string);
begin
  if AIndent > 0 then
    FOut.Append(StringOfChar(' ', AIndent * 2));
  FOut.Append(AText);
  FOut.Append(#10);
end;

function TXmlFormatter.HasStructuralChildren(ANode: TXmlNode): Boolean;
var
  Index: Integer;
begin
  for Index := 0 to ANode.Children.Count - 1 do
    if ANode.Children[Index].Kind in [xnElement, xnComment, xnPI] then
      Exit(True);
  Result := False;
end;

function TXmlFormatter.LeafContent(ANode: TXmlNode): string;
var
  Index: Integer;
  Child: TXmlNode;
begin
  Result := '';
  for Index := 0 to ANode.Children.Count - 1 do
  begin
    Child := ANode.Children[Index];
    case Child.Kind of
      xnText, xnComment, xnCData, xnPI: Result := Result + Child.Raw;
      xnElement, xnDoctype: ;
    end;
  end;
  Result := Result.Trim;
end;

procedure TXmlFormatter.RenderNode(ANode: TXmlNode; AIndent: Integer);
var
  Index: Integer;
  Child: TXmlNode;
  Content, EndTag: string;
begin
  if ANode.SelfClosing then
  begin
    AppendLine(AIndent, ANode.Raw.Trim);
    Exit;
  end;
  EndTag := '</' + ANode.Tag + '>';
  if not HasStructuralChildren(ANode) then
  begin
    Content := LeafContent(ANode);
    AppendLine(AIndent, ANode.Raw + Content + EndTag);
    Exit;
  end;
  AppendLine(AIndent, ANode.Raw.Trim);
  for Index := 0 to ANode.Children.Count - 1 do
  begin
    Child := ANode.Children[Index];
    case Child.Kind of
      xnText:
        if Child.Raw.Trim <> '' then
          AppendLine(AIndent + 1, Child.Raw.Trim);
      xnCData, xnComment, xnPI, xnDoctype:
        AppendLine(AIndent + 1, Child.Raw);
      xnElement:
        RenderNode(Child, AIndent + 1);
    end;
  end;
  AppendLine(AIndent, EndTag);
end;

procedure TXmlFormatter.RenderRoot;
var
  Index: Integer;
  Child: TXmlNode;
begin
  for Index := 0 to FRoot.Children.Count - 1 do
  begin
    Child := FRoot.Children[Index];
    case Child.Kind of
      xnText:
        if Child.Raw.Trim <> '' then
          AppendLine(0, Child.Raw.Trim);
      xnCData, xnComment, xnPI, xnDoctype:
        AppendLine(0, Child.Raw);
      xnElement:
        RenderNode(Child, 0);
    end;
  end;
end;

function TXmlFormatter.Format(out AFormatted: string): Boolean;
begin
  AFormatted := '';
  FWellFormed := True;
  FElementCount := 0;
  FPos := 1;
  ParseDocument;
  if not FWellFormed or (FElementCount = 0) then
    Exit(False);
  RenderRoot;
  if FOut.Length > 0 then
    FOut.Length := FOut.Length - 1;
  AFormatted := FOut.ToString;
  Result := AFormatted <> '';
end;

function FormatXml(const AText: string; out AFormatted: string): Boolean;
var
  Formatter: TXmlFormatter;
begin
  Formatter := TXmlFormatter.Create(AText);
  try
    Result := Formatter.Format(AFormatted);
  finally
    Formatter.Free;
  end;
  if not Result then
    AFormatted := AText;
end;

function FormatStructuredDocument(const AText: string; AKind: TStructuredFormatKind;
  out AFormatted: Boolean): TMarkdownDocument;
var
  Text: string;
  Block: TMarkdownBlock;
  Language: string;
begin
  if AKind = sfJson then
  begin
    AFormatted := FormatJson(AText, Text);
    if not AFormatted then
      Text := AText;
    Language := 'json';
  end
  else
  begin
    AFormatted := FormatXml(AText, Text);
    if not AFormatted then
      Text := AText;
    Language := 'xml';
  end;
  Result := Default(TMarkdownDocument);
  Block := Default(TMarkdownBlock);
  Block.Kind := mbCode;
  Block.Info := Language;
  Block.Text := Text;
  SetLength(Result.Blocks, 1);
  Result.Blocks[0] := Block;
end;

end.
