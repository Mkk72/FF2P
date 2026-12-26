unit FF2P.Core.Html;

interface

uses
  System.SysUtils,
  FF2P.Core.Markdown;

function IsHtmlFileName(const AFileName: string): Boolean;
function ParseHtml(const AHtml: string): TMarkdownDocument;
function ParseHtmlWithTitle(const AHtml: string; out ATitle: string): TMarkdownDocument;

implementation

uses
  System.Generics.Collections,
  System.StrUtils;

type
  THtmlNodeKind = (hnText, hnElement);

  THtmlNode = class
  public
    Kind: THtmlNodeKind;
    Tag: string;
    Text: string;
    Attrs: TDictionary<string, string>;
    Children: TObjectList<THtmlNode>;
    constructor Create(AKind: THtmlNodeKind);
    destructor Destroy; override;
    function Attr(const AName: string): string;
    procedure AddChild(ANode: THtmlNode);
    procedure AddText(const AText: string);
  end;

function IsHtmlFileName(const AFileName: string): Boolean;
var
  Extension: string;
begin
  Extension := LowerCase(ExtractFileExt(AFileName));
  Result := (Extension = '.html') or (Extension = '.htm') or
    (Extension = '.xhtml') or (Extension = '.shtml');
end;

function DecodeHtmlEntities(const AText: string): string;
var
  I, J, Code: Integer;
  Entity, Replacement: string;
begin
  Result := '';
  I := 1;
  while I <= Length(AText) do
  begin
    if AText[I] <> '&' then
    begin
      Result := Result + AText[I];
      Inc(I);
      Continue;
    end;
    J := I + 1;
    while (J <= Length(AText)) and (J - I <= 12) and (AText[J] <> ';') and
      (AText[J] > ' ') do
      Inc(J);
    if (J > Length(AText)) or (AText[J] <> ';') then
    begin
      Result := Result + '&';
      Inc(I);
      Continue;
    end;
    Entity := Copy(AText, I + 1, J - I - 1);
    Replacement := '';
    if Entity = 'amp' then
      Replacement := '&'
    else if Entity = 'lt' then
      Replacement := '<'
    else if Entity = 'gt' then
      Replacement := '>'
    else if Entity = 'quot' then
      Replacement := '"'
    else if Entity = 'apos' then
      Replacement := ''''
    else if Entity = 'nbsp' then
      Replacement := ' '
    else if Entity = 'copy' then
      Replacement := #$00A9
    else if Entity = 'reg' then
      Replacement := #$00AE
    else if Entity = 'trade' then
      Replacement := #$2122
    else if Entity = 'mdash' then
      Replacement := #$2014
    else if Entity = 'ndash' then
      Replacement := #$2013
    else if Entity = 'hellip' then
      Replacement := #$2026
    else if Entity = 'laquo' then
      Replacement := #$00AB
    else if Entity = 'raquo' then
      Replacement := #$00BB
    else if Entity = 'lsquo' then
      Replacement := #$2018
    else if Entity = 'rsquo' then
      Replacement := #$2019
    else if Entity = 'ldquo' then
      Replacement := #$201C
    else if Entity = 'rdquo' then
      Replacement := #$201D
    else if Entity = 'times' then
      Replacement := #$00D7
    else if Entity = 'divide' then
      Replacement := #$00F7
    else if Entity = 'euro' then
      Replacement := #$20AC
    else if Entity = 'pound' then
      Replacement := #$00A3
    else if Entity = 'yen' then
      Replacement := #$00A5
    else if Entity = 'deg' then
      Replacement := #$00B0
    else if Entity = 'plusmn' then
      Replacement := #$00B1
    else if Entity = 'middot' then
      Replacement := #$00B7
    else if Entity = 'bull' then
      Replacement := #$2022
    else if Entity = 'larr' then
      Replacement := #$2190
    else if Entity = 'rarr' then
      Replacement := #$2192
    else if Entity = 'uarr' then
      Replacement := #$2191
    else if Entity = 'darr' then
      Replacement := #$2193
    else if (Length(Entity) > 1) and (Entity[1] = '#') then
    begin
      try
        if (Length(Entity) > 2) and (Entity[2] in ['x', 'X']) then
          Code := StrToInt('$' + Copy(Entity, 3, MaxInt))
        else
          Code := StrToInt(Copy(Entity, 2, MaxInt));
        if (Code > 0) and (Code <= $FFFF) then
          Replacement := Char(Code);
      except
        Replacement := '';
      end;
    end;
    if Replacement <> '' then
    begin
      Result := Result + Replacement;
      I := J + 1;
    end
    else
    begin
      Result := Result + Copy(AText, I, J - I + 1);
      I := J + 1;
    end;
  end;
end;

function IsVoidTag(const ATag: string): Boolean;
begin
  Result := (ATag = 'area') or (ATag = 'base') or (ATag = 'br') or
    (ATag = 'col') or (ATag = 'embed') or (ATag = 'hr') or (ATag = 'img') or
    (ATag = 'input') or (ATag = 'link') or (ATag = 'meta') or
    (ATag = 'param') or (ATag = 'source') or (ATag = 'track') or
    (ATag = 'wbr') or (ATag = 'basefont') or (ATag = 'frame');
end;

function IsHtmlBlockTag(const ATag: string): Boolean;
begin
  Result := (ATag = 'address') or (ATag = 'article') or (ATag = 'aside') or
    (ATag = 'blockquote') or (ATag = 'body') or (ATag = 'dd') or
    (ATag = 'details') or (ATag = 'dialog') or (ATag = 'div') or
    (ATag = 'dl') or (ATag = 'dt') or (ATag = 'fieldset') or
    (ATag = 'figcaption') or (ATag = 'figure') or (ATag = 'footer') or
    (ATag = 'form') or (ATag = 'h1') or (ATag = 'h2') or (ATag = 'h3') or
    (ATag = 'h4') or (ATag = 'h5') or (ATag = 'h6') or
    (ATag = 'header') or (ATag = 'hgroup') or (ATag = 'hr') or
    (ATag = 'html') or (ATag = 'li') or (ATag = 'main') or
    (ATag = 'nav') or (ATag = 'ol') or (ATag = 'p') or
    (ATag = 'pre') or (ATag = 'section') or (ATag = 'summary') or
    (ATag = 'table') or (ATag = 'tbody') or (ATag = 'td') or
    (ATag = 'tfoot') or (ATag = 'th') or (ATag = 'thead') or
    (ATag = 'tr') or (ATag = 'ul') or (ATag = 'center') or
    (ATag = 'menu') or (ATag = 'dir') or (ATag = 'search');
end;

function IsRawTextTag(const ATag: string): Boolean;
begin
  Result := (ATag = 'script') or (ATag = 'style') or (ATag = 'title') or
    (ATag = 'noscript') or (ATag = 'template') or (ATag = 'textarea');
end;

{ THtmlNode }

constructor THtmlNode.Create(AKind: THtmlNodeKind);
begin
  inherited Create;
  Kind := AKind;
  Attrs := TDictionary<string, string>.Create;
  Children := TObjectList<THtmlNode>.Create;
end;

destructor THtmlNode.Destroy;
begin
  Attrs.Free;
  Children.Free;
  inherited;
end;

function THtmlNode.Attr(const AName: string): string;
begin
  if not Attrs.TryGetValue(LowerCase(AName), Result) then
    Result := '';
end;

procedure THtmlNode.AddChild(ANode: THtmlNode);
begin
  Children.Add(ANode);
end;

procedure THtmlNode.AddText(const AText: string);
var
  Node: THtmlNode;
begin
  if AText = '' then
    Exit;
  Node := THtmlNode.Create(hnText);
  Node.Text := AText;
  Children.Add(Node);
end;

{ DOM parser }

type
  THtmlDomParser = class
  private
    FHtml, FLower: string;
    FPos: Integer;
    FTitle: string;
    procedure SkipSpaces;
    procedure ReadAttributes(ANode: THtmlNode; out ASelfClosing: Boolean);
    procedure HandleAutoClose(AStack: TList<THtmlNode>; const ATag: string);
    procedure CloseRawTag(AStack: TList<THtmlNode>; const ATag: string);
  public
    constructor Create(const AHtml: string);
    function Parse: THtmlNode;
    property Title: string read FTitle;
  end;

constructor THtmlDomParser.Create(const AHtml: string);
begin
  inherited Create;
  FHtml := AHtml.Replace(#13#10, #10).Replace(#13, #10);
  FLower := LowerCase(FHtml);
  FPos := 1;
  FTitle := '';
end;

procedure THtmlDomParser.SkipSpaces;
begin
  while (FPos <= Length(FHtml)) and (FHtml[FPos] <= ' ') do
    Inc(FPos);
end;

procedure THtmlDomParser.ReadAttributes(ANode: THtmlNode; out ASelfClosing: Boolean);
var
  NameStart, ValueStart: Integer;
  AttrName, AttrValue: string;
  Quote: Char;
begin
  ASelfClosing := False;
  while FPos <= Length(FHtml) do
  begin
    SkipSpaces;
    if FPos > Length(FHtml) then
      Exit;
    if FHtml[FPos] = '>' then
    begin
      Inc(FPos);
      Exit;
    end;
    if (FHtml[FPos] = '/') and (FPos < Length(FHtml)) and (FHtml[FPos + 1] = '>') then
    begin
      Inc(FPos, 2);
      ASelfClosing := True;
      Exit;
    end;
    if FHtml[FPos] = '/' then
    begin
      Inc(FPos);
      Continue;
    end;
    NameStart := FPos;
    while (FPos <= Length(FHtml)) and not (FHtml[FPos] in [' ', #9, #10, #13,
      '=', '>', '/']) do
      Inc(FPos);
    if FPos = NameStart then
    begin
      Inc(FPos);
      Continue;
    end;
    AttrName := LowerCase(Copy(FHtml, NameStart, FPos - NameStart));
    SkipSpaces;
    AttrValue := '';
    if (FPos <= Length(FHtml)) and (FHtml[FPos] = '=') then
    begin
      Inc(FPos);
      SkipSpaces;
      if (FPos <= Length(FHtml)) and (FHtml[FPos] in ['"', '''']) then
      begin
        Quote := FHtml[FPos];
        Inc(FPos);
        ValueStart := FPos;
        while (FPos <= Length(FHtml)) and (FHtml[FPos] <> Quote) do
          Inc(FPos);
        AttrValue := DecodeHtmlEntities(Copy(FHtml, ValueStart, FPos - ValueStart));
        if FPos <= Length(FHtml) then
          Inc(FPos);
      end
      else
      begin
        ValueStart := FPos;
        while (FPos <= Length(FHtml)) and not (FHtml[FPos] in [' ', #9, #10, #13,
          '>']) do
          Inc(FPos);
        AttrValue := DecodeHtmlEntities(Copy(FHtml, ValueStart, FPos - ValueStart));
      end;
    end;
    if not ANode.Attrs.ContainsKey(AttrName) then
      ANode.Attrs.Add(AttrName, AttrValue);
  end;
end;

procedure THtmlDomParser.HandleAutoClose(AStack: TList<THtmlNode>; const ATag: string);
  function TopTag: string;
  begin
    if AStack.Count > 0 then
      Result := AStack[AStack.Count - 1].Tag
    else
      Result := '';
  end;

  procedure PopTop;
  begin
    if AStack.Count > 1 then
      AStack.Delete(AStack.Count - 1);
  end;

begin
  if IsHtmlBlockTag(ATag) then
    while TopTag = 'p' do
      PopTop;
  if ATag = 'li' then
    while (TopTag = 'li') or (TopTag = 'p') do
      PopTop
  else if (ATag = 'dt') or (ATag = 'dd') then
    while (TopTag = 'dt') or (TopTag = 'dd') or (TopTag = 'p') do
      PopTop
  else if (ATag = 'td') or (ATag = 'th') then
    while (TopTag = 'td') or (TopTag = 'th') or (TopTag = 'p') do
      PopTop
  else if ATag = 'tr' then
    while (TopTag = 'td') or (TopTag = 'th') or (TopTag = 'tr') or
      (TopTag = 'p') do
      PopTop
  else if (ATag = 'thead') or (ATag = 'tbody') or (ATag = 'tfoot') then
    while (TopTag = 'td') or (TopTag = 'th') or (TopTag = 'tr') or
      (TopTag = 'p') do
      PopTop
  else if ATag = 'option' then
    while TopTag = 'option' do
      PopTop;
end;

procedure THtmlDomParser.CloseRawTag(AStack: TList<THtmlNode>; const ATag: string);
var
  ClosePos, AfterPos, ContentStart: Integer;
  Content, RawText: string;
  Boundary: Char;
begin
  ContentStart := FPos;
  ClosePos := PosEx('</' + ATag, FLower, FPos);
  while ClosePos > 0 do
  begin
    Boundary := #0;
    if ClosePos + Length(ATag) + 2 <= Length(FHtml) then
      Boundary := FHtml[ClosePos + Length(ATag) + 2];
    if (Boundary = '>') or (Boundary <= ' ') then
      Break;
    ClosePos := PosEx('</' + ATag, FLower, ClosePos + 2);
  end;
  if ClosePos = 0 then
  begin
    Content := Copy(FHtml, ContentStart, MaxInt);
    FPos := Length(FHtml) + 1;
  end
  else
  begin
    Content := Copy(FHtml, ContentStart, ClosePos - ContentStart);
    AfterPos := ClosePos + Length(ATag) + 2;
    while (AfterPos <= Length(FHtml)) and (FHtml[AfterPos] <> '>') do
      Inc(AfterPos);
    if AfterPos <= Length(FHtml) then
      FPos := AfterPos + 1
    else
      FPos := Length(FHtml) + 1;
  end;
  if ATag = 'title' then
  begin
    if FTitle = '' then
      FTitle := DecodeHtmlEntities(Trim(Content));
  end
  else if ATag = 'textarea' then
  begin
    RawText := DecodeHtmlEntities(Content);
    if AStack.Count > 0 then
      AStack[AStack.Count - 1].AddText(RawText);
  end;
end;

function THtmlDomParser.Parse: THtmlNode;
var
  Stack: TList<THtmlNode>;
  Node: THtmlNode;
  NameStart, I, ClosePos: Integer;
  Tag, Text: string;
  SelfClosing: Boolean;
begin
  Result := THtmlNode.Create(hnElement);
  Result.Tag := '#root';
  Stack := TList<THtmlNode>.Create;
  try
    Stack.Add(Result);
    while FPos <= Length(FHtml) do
    begin
      if FHtml[FPos] <> '<' then
      begin
        NameStart := FPos;
        while (FPos <= Length(FHtml)) and (FHtml[FPos] <> '<') do
          Inc(FPos);
        Text := DecodeHtmlEntities(Copy(FHtml, NameStart, FPos - NameStart));
        if Text <> '' then
          Stack[Stack.Count - 1].AddText(Text);
        Continue;
      end;
      if Copy(FHtml, FPos, 4) = '<!--' then
      begin
        ClosePos := Pos('-->', Copy(FHtml, FPos + 4, MaxInt));
        if ClosePos > 0 then
          Inc(FPos, 4 + ClosePos - 1 + 3)
        else
          FPos := Length(FHtml) + 1;
        Continue;
      end;
      if Copy(FHtml, FPos, 9) = '<![CDATA[' then
      begin
        ClosePos := Pos(']]>', Copy(FHtml, FPos + 9, MaxInt));
        if ClosePos > 0 then
        begin
          Stack[Stack.Count - 1].AddText(Copy(FHtml, FPos + 9, ClosePos - 1));
          Inc(FPos, 9 + ClosePos - 1 + 3);
        end
        else
          FPos := Length(FHtml) + 1;
        Continue;
      end;
      if (Copy(FHtml, FPos, 2) = '<!') or (Copy(FHtml, FPos, 2) = '<?') then
      begin
        while (FPos <= Length(FHtml)) and (FHtml[FPos] <> '>') do
          Inc(FPos);
        if FPos <= Length(FHtml) then
          Inc(FPos);
        Continue;
      end;
      if Copy(FHtml, FPos, 2) = '</' then
      begin
        Inc(FPos, 2);
        SkipSpaces;
        NameStart := FPos;
        while (FPos <= Length(FHtml)) and not (FHtml[FPos] in [' ', #9, #10,
          #13, '>']) do
          Inc(FPos);
        Tag := LowerCase(Copy(FHtml, NameStart, FPos - NameStart));
        while (FPos <= Length(FHtml)) and (FHtml[FPos] <> '>') do
          Inc(FPos);
        if FPos <= Length(FHtml) then
          Inc(FPos);
        if Tag <> '' then
          for I := Stack.Count - 1 downto 1 do
            if Stack[I].Tag = Tag then
            begin
              while Stack.Count - 1 >= I do
                Stack.Delete(Stack.Count - 1);
              Break;
            end;
        Continue;
      end;
      Inc(FPos);
      NameStart := FPos;
      while (FPos <= Length(FHtml)) and not (FHtml[FPos] in [' ', #9, #10,
        #13, '>', '/']) do
        Inc(FPos);
      Tag := LowerCase(Copy(FHtml, NameStart, FPos - NameStart));
      if Tag = '' then
      begin
        Stack[Stack.Count - 1].AddText('<');
        Continue;
      end;
      Node := THtmlNode.Create(hnElement);
      Node.Tag := Tag;
      ReadAttributes(Node, SelfClosing);
      if IsRawTextTag(Tag) then
      begin
        CloseRawTag(Stack, Tag);
        Node.Free;
        Continue;
      end;
      HandleAutoClose(Stack, Tag);
      Stack[Stack.Count - 1].AddChild(Node);
      if (not SelfClosing) and not IsVoidTag(Tag) then
        Stack.Add(Node);
    end;
  finally
    Stack.Free;
  end;
end;

{ HTML to document builder }

type
  THtmlPageBuilder = class
  private
    FBlocks: TArray<TMarkdownBlock>;
    FInline: TMarkdownInlines;
    FListDepth: Integer;
    procedure AddBlock(const ABlock: TMarkdownBlock);
    procedure AddInline(AKind: TMarkdownInlineKind; const AText, AUrl: string;
      ABold, AItalic, AStrike: Boolean);
    procedure AppendCollapsed(ANode: THtmlNode; ABold, AItalic, AStrike, ACode: Boolean;
      const AUrl: string);
    procedure WalkInline(ANode: THtmlNode; ABold, AItalic, AStrike, ACode: Boolean;
      const AUrl: string);
    function CollectInline(ANode: THtmlNode): TMarkdownInlines;
    procedure TrimInline(var AInlines: TMarkdownInlines);
    procedure FlushInline(AQuoteLevel: Integer);
    procedure WalkContainer(ANode: THtmlNode; AQuoteLevel: Integer);
    procedure HandleBlock(ANode: THtmlNode; AQuoteLevel: Integer);
    procedure HandleList(ANode: THtmlNode; AQuoteLevel: Integer);
    procedure HandleListItem(ANode: THtmlNode; AOrdered: Boolean; AOrdinal: Integer;
      ALevel, AQuoteLevel: Integer);
    function FlushListItem(AOrdered: Boolean; AOrdinal: Integer; ALevel,
      AQuoteLevel: Integer): Boolean;
    procedure HandleTable(ANode: THtmlNode; AQuoteLevel: Integer);
    procedure HandlePre(ANode: THtmlNode; AQuoteLevel: Integer);
  public
    function Build(ARoot: THtmlNode): TMarkdownDocument;
  end;

procedure THtmlPageBuilder.AddBlock(const ABlock: TMarkdownBlock);
begin
  SetLength(FBlocks, Length(FBlocks) + 1);
  FBlocks[High(FBlocks)] := ABlock;
end;

procedure THtmlPageBuilder.AddInline(AKind: TMarkdownInlineKind; const AText,
  AUrl: string; ABold, AItalic, AStrike: Boolean);
var
  Index: Integer;
begin
  if (AText = '') and (AKind <> mikImage) then
    Exit;
  if Length(FInline) > 0 then
  begin
    Index := High(FInline);
    if (FInline[Index].Kind = AKind) and (FInline[Index].Url = AUrl) and
      (FInline[Index].Bold = ABold) and (FInline[Index].Italic = AItalic) and
      (FInline[Index].Strike = AStrike) then
    begin
      FInline[Index].Text := FInline[Index].Text + AText;
      Exit;
    end;
  end;
  SetLength(FInline, Length(FInline) + 1);
  Index := High(FInline);
  FInline[Index].Kind := AKind;
  FInline[Index].Text := AText;
  FInline[Index].Url := AUrl;
  FInline[Index].Bold := ABold;
  FInline[Index].Italic := AItalic;
  FInline[Index].Strike := AStrike;
end;

function CollapseHtmlWhitespace(const AText: string): string;
var
  Index: Integer;
  PendingSpace: Boolean;
begin
  Result := '';
  PendingSpace := False;
  for Index := 1 to Length(AText) do
    if AText[Index] in [' ', #9, #10, #13] then
      PendingSpace := True
    else
    begin
      if PendingSpace then
        Result := Result + ' ';
      PendingSpace := False;
      Result := Result + AText[Index];
    end;
  if PendingSpace then
    Result := Result + ' ';
end;

procedure THtmlPageBuilder.AppendCollapsed(ANode: THtmlNode; ABold, AItalic,
  AStrike, ACode: Boolean; const AUrl: string);
var
  Text: string;
begin
  Text := CollapseHtmlWhitespace(ANode.Text);
  if Text = '' then
    Exit;
  if (Text = ' ') and (Length(FInline) = 0) then
    Exit;
  if (Length(FInline) > 0) and Text.StartsWith(' ') and
    FInline[High(FInline)].Text.EndsWith(' ') then
    Delete(Text, 1, 1);
  if Text = '' then
    Exit;
  if (Text = ' ') and (Length(FInline) > 0) and
    FInline[High(FInline)].Text.EndsWith(' ') then
    Exit;
  if Text = ' ' then
  begin
    AddInline(mikText, Text, AUrl, ABold, AItalic, AStrike);
    Exit;
  end;
  AddInline(mikText, Text, AUrl, ABold, AItalic, AStrike);
end;

procedure THtmlPageBuilder.WalkInline(ANode: THtmlNode; ABold, AItalic, AStrike,
  ACode: Boolean; const AUrl: string);
var
  Tag, Href, Src, Alt: string;
  Index: Integer;
  Bold, Italic, Strike, Code: Boolean;
begin
  if ANode.Kind = hnText then
  begin
    if ACode then
      AddInline(mikCode, CollapseHtmlWhitespace(ANode.Text), AUrl, ABold, AItalic, AStrike)
    else
      AppendCollapsed(ANode, ABold, AItalic, AStrike, ACode, AUrl);
    Exit;
  end;
  Tag := ANode.Tag;
  if Tag = 'br' then
  begin
    AddInline(mikText, #10, AUrl, ABold, AItalic, AStrike);
    Exit;
  end;
  if Tag = 'img' then
  begin
    Src := ANode.Attr('src');
    Alt := ANode.Attr('alt');
    if Src <> '' then
      AddInline(mikImage, Alt, Src, ABold, AItalic, AStrike);
    Exit;
  end;
  if (Tag = 'script') or (Tag = 'style') or (Tag = 'head') or
    (Tag = 'title') or (Tag = 'noscript') or (Tag = 'template') or
    (Tag = 'meta') or (Tag = 'link') or (Tag = 'base') then
    Exit;
  Bold := ABold or (Tag = 'b') or (Tag = 'strong');
  Italic := AItalic or (Tag = 'i') or (Tag = 'em') or (Tag = 'cite');
  Strike := AStrike or (Tag = 's') or (Tag = 'strike') or (Tag = 'del');
  Code := ACode or (Tag = 'code') or (Tag = 'kbd') or (Tag = 'samp') or
    (Tag = 'tt');
  Href := AUrl;
  if Tag = 'a' then
  begin
    Src := ANode.Attr('href');
    if (Src <> '') and not Src.StartsWith('javascript:', True) then
      Href := Src;
  end;
  for Index := 0 to ANode.Children.Count - 1 do
    WalkInline(ANode.Children[Index], Bold, Italic, Strike, Code, Href);
end;

procedure THtmlPageBuilder.TrimInline(var AInlines: TMarkdownInlines);
var
  Index, J: Integer;
begin
  while (Length(AInlines) > 0) and (AInlines[0].Kind = mikText) do
  begin
    AInlines[0].Text := AInlines[0].Text.TrimLeft;
    if AInlines[0].Text <> '' then
      Break;
    for Index := 0 to High(AInlines) - 1 do
      AInlines[Index] := AInlines[Index + 1];
    SetLength(AInlines, Length(AInlines) - 1);
  end;
  while (Length(AInlines) > 0) and
    (AInlines[High(AInlines)].Kind = mikText) do
  begin
    Index := High(AInlines);
    AInlines[Index].Text := AInlines[Index].Text.TrimRight;
    if AInlines[Index].Text <> '' then
      Break;
    SetLength(AInlines, Length(AInlines) - 1);
  end;
  Index := 0;
  while Index < Length(AInlines) do
  begin
    if (AInlines[Index].Kind = mikText) and (AInlines[Index].Text = '') then
    begin
      for J := Index to High(AInlines) - 1 do
        AInlines[J] := AInlines[J + 1];
      SetLength(AInlines, Length(AInlines) - 1);
      Continue;
    end;
    Inc(Index);
  end;
end;

function THtmlPageBuilder.CollectInline(ANode: THtmlNode): TMarkdownInlines;
var
  Saved: TMarkdownInlines;
  Index: Integer;
begin
  Saved := FInline;
  FInline := nil;
  try
    for Index := 0 to ANode.Children.Count - 1 do
      WalkInline(ANode.Children[Index], False, False, False, False, '');
    Result := FInline;
  finally
    FInline := Saved;
  end;
  TrimInline(Result);
end;

procedure THtmlPageBuilder.FlushInline(AQuoteLevel: Integer);
var
  Index: Integer;
  HasText: Boolean;
  Block: TMarkdownBlock;
  Runs: TMarkdownInlines;
begin
  TrimInline(FInline);
  if Length(FInline) = 0 then
    Exit;
  HasText := False;
  for Index := 0 to High(FInline) do
    if (FInline[Index].Kind <> mikImage) and (FInline[Index].Text.Trim <> '') then
    begin
      HasText := True;
      Break;
    end;
  if not HasText then
  begin
    for Index := 0 to High(FInline) do
      if FInline[Index].Kind = mikImage then
      begin
        Block := Default(TMarkdownBlock);
        Block.Kind := mbImage;
        Block.QuoteLevel := AQuoteLevel;
        Block.Info := FInline[Index].Text;
        Block.Url := FInline[Index].Url;
        AddBlock(Block);
      end;
    FInline := nil;
    Exit;
  end;
  Block := Default(TMarkdownBlock);
  Block.Kind := mbParagraph;
  Block.QuoteLevel := AQuoteLevel;
  Runs := FInline;
  FInline := nil;
  Block.Inlines := Runs;
  AddBlock(Block);
end;

procedure THtmlPageBuilder.WalkContainer(ANode: THtmlNode; AQuoteLevel: Integer);
var
  Index: Integer;
  Child: THtmlNode;
begin
  for Index := 0 to ANode.Children.Count - 1 do
  begin
    Child := ANode.Children[Index];
    if Child.Kind = hnText then
      WalkInline(Child, False, False, False, False, '')
    else if IsHtmlBlockTag(Child.Tag) then
    begin
      FlushInline(AQuoteLevel);
      HandleBlock(Child, AQuoteLevel);
    end
    else
      WalkInline(Child, False, False, False, False, '');
  end;
  FlushInline(AQuoteLevel);
end;

function HtmlHeadingLevel(const ATag: string): Integer;
begin
  if (ATag = 'h1') or (ATag = 'h2') or (ATag = 'h3') or (ATag = 'h4') or
    (ATag = 'h5') or (ATag = 'h6') then
    Result := Ord(ATag[2]) - Ord('0')
  else
    Result := 0;
end;

procedure SetInlineStyle(var AInlines: TMarkdownInlines; ABold, AItalic: Boolean);
var
  Index: Integer;
begin
  for Index := 0 to High(AInlines) do
  begin
    if ABold then
      AInlines[Index].Bold := True;
    if AItalic then
      AInlines[Index].Italic := True;
  end;
end;

procedure THtmlPageBuilder.HandleBlock(ANode: THtmlNode; AQuoteLevel: Integer);
var
  Tag: string;
  Level, Index: Integer;
  Block: TMarkdownBlock;
  Runs: TMarkdownInlines;
begin
  Tag := ANode.Tag;
  if (Tag = 'head') or (Tag = 'script') or (Tag = 'style') or
    (Tag = 'noscript') or (Tag = 'template') or (Tag = 'title') or
    (Tag = 'meta') or (Tag = 'link') then
    Exit;
  Level := HtmlHeadingLevel(Tag);
  if Level > 0 then
  begin
    Block := Default(TMarkdownBlock);
    Block.Kind := mbHeading;
    Block.Level := Level;
    Block.QuoteLevel := AQuoteLevel;
    Block.Inlines := CollectInline(ANode);
    if Length(Block.Inlines) > 0 then
      AddBlock(Block);
    Exit;
  end;
  if Tag = 'p' then
  begin
    for Index := 0 to ANode.Children.Count - 1 do
      WalkInline(ANode.Children[Index], False, False, False, False, '');
    FlushInline(AQuoteLevel);
    Exit;
  end;
  if Tag = 'blockquote' then
  begin
    WalkContainer(ANode, AQuoteLevel + 1);
    Exit;
  end;
  if (Tag = 'ul') or (Tag = 'ol') then
  begin
    HandleList(ANode, AQuoteLevel);
    Exit;
  end;
  if Tag = 'table' then
  begin
    HandleTable(ANode, AQuoteLevel);
    Exit;
  end;
  if Tag = 'pre' then
  begin
    HandlePre(ANode, AQuoteLevel);
    Exit;
  end;
  if Tag = 'hr' then
  begin
    Block := Default(TMarkdownBlock);
    Block.Kind := mbRule;
    Block.QuoteLevel := AQuoteLevel;
    AddBlock(Block);
    Exit;
  end;
  if Tag = 'img' then
  begin
    if ANode.Attr('src') <> '' then
    begin
      Block := Default(TMarkdownBlock);
      Block.Kind := mbImage;
      Block.QuoteLevel := AQuoteLevel;
      Block.Info := ANode.Attr('alt');
      Block.Url := ANode.Attr('src');
      AddBlock(Block);
    end;
    Exit;
  end;
  if (Tag = 'dt') or (Tag = 'summary') then
  begin
    Runs := CollectInline(ANode);
    SetInlineStyle(Runs, True, False);
    if Length(Runs) > 0 then
    begin
      Block := Default(TMarkdownBlock);
      Block.Kind := mbParagraph;
      Block.QuoteLevel := AQuoteLevel;
      Block.Inlines := Runs;
      AddBlock(Block);
    end;
    Exit;
  end;
  if Tag = 'figcaption' then
  begin
    Runs := CollectInline(ANode);
    SetInlineStyle(Runs, False, True);
    if Length(Runs) > 0 then
    begin
      Block := Default(TMarkdownBlock);
      Block.Kind := mbParagraph;
      Block.QuoteLevel := AQuoteLevel;
      Block.Inlines := Runs;
      AddBlock(Block);
    end;
    Exit;
  end;
  WalkContainer(ANode, AQuoteLevel);
end;

function THtmlPageBuilder.FlushListItem(AOrdered: Boolean; AOrdinal: Integer;
  ALevel, AQuoteLevel: Integer): Boolean;
var
  Block: TMarkdownBlock;
begin
  TrimInline(FInline);
  Result := Length(FInline) > 0;
  if not Result then
    Exit;
  Block := Default(TMarkdownBlock);
  Block.Kind := mbListItem;
  Block.Ordered := AOrdered;
  Block.Ordinal := AOrdinal;
  Block.Level := ALevel;
  Block.QuoteLevel := AQuoteLevel;
  Block.Inlines := FInline;
  FInline := nil;
  AddBlock(Block);
end;

procedure THtmlPageBuilder.HandleListItem(ANode: THtmlNode; AOrdered: Boolean;
  AOrdinal: Integer; ALevel, AQuoteLevel: Integer);
var
  Index: Integer;
  Child: THtmlNode;
  Tag: string;
begin
  for Index := 0 to ANode.Children.Count - 1 do
  begin
    Child := ANode.Children[Index];
    if Child.Kind = hnText then
      WalkInline(Child, False, False, False, False, '')
    else
    begin
      Tag := Child.Tag;
      if (Tag = 'ul') or (Tag = 'ol') then
      begin
        FlushListItem(AOrdered, AOrdinal, ALevel, AQuoteLevel);
        HandleList(Child, AQuoteLevel);
      end
      else if (Tag = 'pre') or (Tag = 'table') or (Tag = 'blockquote') or
        (Tag = 'hr') then
      begin
        FlushListItem(AOrdered, AOrdinal, ALevel, AQuoteLevel);
        HandleBlock(Child, AQuoteLevel);
      end
      else if Tag = 'div' then
      begin
        FlushListItem(AOrdered, AOrdinal, ALevel, AQuoteLevel);
        HandleBlock(Child, AQuoteLevel);
      end
      else
        WalkInline(Child, False, False, False, False, '');
    end;
  end;
  FlushListItem(AOrdered, AOrdinal, ALevel, AQuoteLevel);
end;

procedure THtmlPageBuilder.HandleList(ANode: THtmlNode; AQuoteLevel: Integer);
var
  Index, Counter, Level, StartNumber: Integer;
  Ordered: Boolean;
  Child: THtmlNode;
begin
  Ordered := ANode.Tag = 'ol';
  Counter := 1;
  if Ordered and TryStrToInt(ANode.Attr('start'), StartNumber) then
    Counter := StartNumber;
  Inc(FListDepth);
  Level := FListDepth - 1;
  try
    for Index := 0 to ANode.Children.Count - 1 do
    begin
      Child := ANode.Children[Index];
      if Child.Kind <> hnElement then
        Continue;
      if Child.Tag = 'li' then
      begin
        HandleListItem(Child, Ordered, Counter, Level, AQuoteLevel);
        Inc(Counter);
      end
      else if (Child.Tag = 'ul') or (Child.Tag = 'ol') then
        HandleList(Child, AQuoteLevel);
    end;
  finally
    Dec(FListDepth);
  end;
end;

function CssTextAlign(const AStyle: string): TMarkdownTableAlign;
var
  Lower: string;
begin
  Lower := LowerCase(AStyle.Replace(' ', ''));
  if Pos('text-align:center', Lower) > 0 then
    Result := mtaCenter
  else if Pos('text-align:right', Lower) > 0 then
    Result := mtaRight
  else
    Result := mtaLeft;
end;

function CellTextAlign(ANode: THtmlNode): TMarkdownTableAlign;
var
  Value: string;
begin
  Value := LowerCase(ANode.Attr('align'));
  if Value = 'center' then
    Result := mtaCenter
  else if Value = 'right' then
    Result := mtaRight
  else if Value = 'left' then
    Result := mtaLeft
  else
    Result := CssTextAlign(ANode.Attr('style'));
end;

procedure THtmlPageBuilder.HandleTable(ANode: THtmlNode; AQuoteLevel: Integer);
var
  Rows: TArray<TMarkdownTableRow>;
  HasHeader: Boolean;
  ColCount, RowIndex, ColIndex: Integer;
  Block: TMarkdownBlock;
  Empty: TMarkdownTableCell;

  procedure CollectRows(AFrom: THtmlNode; AInHead: Boolean; AFirstOnly: Boolean);
  var
    I, J, ColCount: Integer;
    Child, CellNode: THtmlNode;
    Tag, CellTag: string;
    Row: TMarkdownTableRow;
    Cell: TMarkdownTableCell;
    HasTh: Boolean;

    procedure ProcessRow(ARowNode: THtmlNode);
    var
      J2: Integer;
    begin
      Row := nil;
      HasTh := False;
      for J2 := 0 to ARowNode.Children.Count - 1 do
      begin
        CellNode := ARowNode.Children[J2];
        if CellNode.Kind <> hnElement then
          Continue;
        CellTag := CellNode.Tag;
        if (CellTag <> 'td') and (CellTag <> 'th') then
          Continue;
        Cell := Default(TMarkdownTableCell);
        Cell.Inlines := CollectInline(CellNode);
        Cell.Align := CellTextAlign(CellNode);
        if CellTag = 'th' then
          HasTh := True;
        SetLength(Row, Length(Row) + 1);
        Row[High(Row)] := Cell;
      end;
      if Length(Row) = 0 then
        Exit;
      if Length(Rows) = 0 then
        HasHeader := HasTh or AInHead;
      SetLength(Rows, Length(Rows) + 1);
      Rows[High(Rows)] := Row;
    end;

  begin
    for I := 0 to AFrom.Children.Count - 1 do
    begin
      Child := AFrom.Children[I];
      if Child.Kind <> hnElement then
        Continue;
      Tag := Child.Tag;
      if Tag = 'tr' then
        ProcessRow(Child)
      else if (Tag = 'thead') or (Tag = 'tbody') or (Tag = 'tfoot') then
        CollectRows(Child, AInHead or (Tag = 'thead'), False)
      else if Tag = 'table' then
        Continue
      else
        CollectRows(Child, AInHead, False);
    end;
  end;

begin
  Rows := nil;
  HasHeader := False;
  CollectRows(ANode, False, False);
  if Length(Rows) = 0 then
    Exit;
  ColCount := 0;
  for RowIndex := 0 to High(Rows) do
    if Length(Rows[RowIndex]) > ColCount then
      ColCount := Length(Rows[RowIndex]);
  Empty := Default(TMarkdownTableCell);
  for RowIndex := 0 to High(Rows) do
    while Length(Rows[RowIndex]) < ColCount do
    begin
      SetLength(Rows[RowIndex], Length(Rows[RowIndex]) + 1);
      Rows[RowIndex][High(Rows[RowIndex])] := Empty;
    end;
  Block := Default(TMarkdownBlock);
  Block.Kind := mbTable;
  Block.QuoteLevel := AQuoteLevel;
  Block.TableHasHeader := HasHeader;
  Block.Rows := Rows;
  AddBlock(Block);
end;

procedure THtmlPageBuilder.HandlePre(ANode: THtmlNode; AQuoteLevel: Integer);
var
  Text: string;
  Index: Integer;
  Block: TMarkdownBlock;

  procedure CollectRaw(ANode: THtmlNode);
  var
    I: Integer;
    Child: THtmlNode;
    AttrClass, LowerClass: string;
  begin
    if ANode.Kind = hnText then
    begin
      Text := Text + ANode.Text;
      Exit;
    end;
    if ANode.Tag = 'br' then
    begin
      Text := Text + #10;
      Exit;
    end;
    if ANode.Tag = 'img' then
    begin
      Text := Text + '[' + ANode.Attr('alt') + ']';
      Exit;
    end;
    for I := 0 to ANode.Children.Count - 1 do
      CollectRaw(ANode.Children[I]);
  end;

  function FindLanguage(ANode: THtmlNode): string;
  var
    I, P, Q: Integer;
    Child: THtmlNode;
    ClassName, Token: string;
  begin
    Result := '';
    if ANode.Kind = hnElement then
    begin
      ClassName := ' ' + LowerCase(ANode.Attr('class')) + ' ';
      P := Pos(' language-', ClassName);
      if P = 0 then
        P := Pos(' lang-', ClassName);
      if P > 0 then
      begin
        Q := P + 1;
        while (Q <= Length(ClassName)) and (ClassName[Q] > ' ') do
          Inc(Q);
        Token := Copy(ClassName, P + 1, Q - P - 1);
        if Token.StartsWith('language-') then
          Delete(Token, 1, 9)
        else if Token.StartsWith('lang-') then
          Delete(Token, 1, 5);
        if Token <> '' then
          Exit(Token);
      end;
      for I := 0 to ANode.Children.Count - 1 do
      begin
        Result := FindLanguage(ANode.Children[I]);
        if Result <> '' then
          Exit;
      end;
    end;
  end;

begin
  Text := '';
  CollectRaw(ANode);
  if Text.StartsWith(#10) then
    Delete(Text, 1, 1);
  while Text.EndsWith(#10) do
    Delete(Text, Length(Text), 1);
  Block := Default(TMarkdownBlock);
  Block.Kind := mbCode;
  Block.QuoteLevel := AQuoteLevel;
  Block.Info := FindLanguage(ANode);
  Block.Text := Text;
  AddBlock(Block);
end;

function THtmlPageBuilder.Build(ARoot: THtmlNode): TMarkdownDocument;
begin
  FBlocks := nil;
  FInline := nil;
  FListDepth := 0;
  WalkContainer(ARoot, 0);
  FlushInline(0);
  Result.Blocks := FBlocks;
end;

function ParseHtmlWithTitle(const AHtml: string; out ATitle: string): TMarkdownDocument;
var
  Parser: THtmlDomParser;
  Root: THtmlNode;
  Builder: THtmlPageBuilder;
begin
  ATitle := '';
  Parser := THtmlDomParser.Create(AHtml);
  try
    Root := Parser.Parse;
    try
      ATitle := Parser.Title;
      Builder := THtmlPageBuilder.Create;
      try
        Result := Builder.Build(Root);
      finally
        Builder.Free;
      end;
    finally
      Root.Free;
    end;
  finally
    Parser.Free;
  end;
end;

function ParseHtml(const AHtml: string): TMarkdownDocument;
var
  Title: string;
begin
  Result := ParseHtmlWithTitle(AHtml, Title);
end;

end.
