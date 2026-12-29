unit FF2P.Fmx.MarkdownView;

interface

uses
  System.SysUtils,
  System.Types,
  System.UITypes,
  System.Math,
  FMX.Types,
  FMX.Graphics,
  FMX.TextLayout,
  FF2P.Core.Markdown,
  FF2P.Core.SyntaxHighlight;

type
  TMarkdownLinkHit = record
    Rect: TRectF;
    Url: string;
  end;

  TMarkdownTextStyle = record
    Family: string;
    Size: Single;
    Bold, Italic: Boolean;
    Color: TAlphaColor;
  end;

  TMarkdownAtom = record
    Text, Family, Url: string;
    Size: Single;
    Bold, Italic, Strike, IsCode, IsSpace, IsBreak: Boolean;
    Color: TAlphaColor;
    Width, Height: Single;
  end;

  TMarkdownPaintKind = (mpkRect, mpkText, mpkBitmap);

  TMarkdownPaintOp = record
    Kind: TMarkdownPaintKind;
    Rect: TRectF;
    Text, Family: string;
    FontSize: Single;
    Bold, Italic, WordWrap: Boolean;
    Color, FillColor: TAlphaColor;
    Radius: Single;
    Align: TTextAlign;
    Bitmap: TBitmap;
  end;

  TMarkdownRenderer = class
  private
    FDocument: TMarkdownDocument;
    FBaseDirectory: string;
    FWidth, FHeight, FLayoutZoom: Single;
    FZoom: Single;
    FOps: TArray<TMarkdownPaintOp>;
    FOpCount: Integer;
    FLinks: TArray<TMarkdownLinkHit>;
    FBitmaps: TArray<TBitmap>;
    FHighlightedCodeBlocks: Integer;
    procedure Clear;
    function AppendOp: Integer;
    procedure AddRect(const ARect: TRectF; AColor: TAlphaColor; ARadius: Single = 0);
    procedure AddText(const ARect: TRectF; const AText, AFamily: string; ASize: Single;
      ABold, AItalic: Boolean; AColor: TAlphaColor; AAlign: TTextAlign;
      AWordWrap: Boolean = False);
    procedure AddLine(X1, Y1, X2, Y2: Single; AColor: TAlphaColor; AThickness: Single = 1);
    function MeasureText(const AText, AFamily: string; ASize: Single;
      ABold, AItalic: Boolean; out AWidth, AHeight: Single): Boolean;
    function MeasureInlinesWidth(const AInlines: TMarkdownInlines;
      const AStyle: TMarkdownTextStyle): Single;
    function LayoutInlines(const AInlines: TMarkdownInlines; ALeft, ATop, AWidth: Single;
      const AStyle: TMarkdownTextStyle; AAlign: TTextAlign; AEmit: Boolean): Single;
    procedure BuildAtoms(const AInlines: TMarkdownInlines;
      const AStyle: TMarkdownTextStyle; out AAtoms: TArray<TMarkdownAtom>);
    procedure RenderBlock(const ABlock: TMarkdownBlock; ALeft, AAvail: Single; var AY: Single);
    procedure RenderCode(const ABlock: TMarkdownBlock; ALeft, AAvail: Single; var AY: Single);
    procedure RenderTable(const ABlock: TMarkdownBlock; ALeft, AAvail: Single; var AY: Single);
    procedure RenderImage(const ABlock: TMarkdownBlock; ALeft, AAvail: Single; var AY: Single);
    function BodyStyle: TMarkdownTextStyle;
    function HeadingStyle(ALevel: Integer): TMarkdownTextStyle;
  public
    constructor Create;
    destructor Destroy; override;
    procedure SetDocument(const ADocument: TMarkdownDocument; const ABaseDirectory: string);
    procedure Layout(const AWidth: Single);
    procedure Paint(const ACanvas: TCanvas; const AWidth, ATop, ABottom: Single);
    function LinkAt(const AX, AY: Single): string;
    property Height: Single read FHeight;
    property Width: Single read FWidth;
    property HighlightedCodeBlocks: Integer read FHighlightedCodeBlocks;
    property Zoom: Single read FZoom write FZoom;
  end;

implementation

uses
  System.IOUtils;

const
  ColorBackground = TAlphaColor($FFFFFFFF);
  ColorText = TAlphaColor($FF1F2937);
  ColorHeading = TAlphaColor($FF111827);
  ColorMuted = TAlphaColor($FF4B5563);
  ColorLink = TAlphaColor($FF1D4ED8);
  ColorCodeBg = TAlphaColor($FFF3F4F6);
  ColorCodeText = TAlphaColor($FF111827);
  ColorBorder = TAlphaColor($FFD1D5DB);
  ColorRule = TAlphaColor($FFE5E7EB);
  ColorHeaderBg = TAlphaColor($FFF3F4F6);
  ColorQuoteBar = TAlphaColor($FFD1D5DB);
  BodyFont = 'Segoe UI';
  CodeFont = 'Consolas';

type
  TMarkdownLinePiece = record
    X: Single;
    Atom: Integer;
  end;

function TMarkdownRenderer.BodyStyle: TMarkdownTextStyle;
var
  Z: Single;
begin
  Z := Max(FZoom, 0.2);
  Result.Family := BodyFont;
  Result.Size := 13 * Z;
  Result.Bold := False;
  Result.Italic := False;
  Result.Color := ColorText;
end;

function TMarkdownRenderer.HeadingStyle(ALevel: Integer): TMarkdownTextStyle;
var
  Z: Single;
begin
  Result := BodyStyle;
  Z := Max(FZoom, 0.2);
  Result.Bold := True;
  Result.Color := ColorHeading;
  case ALevel of
    1: Result.Size := 24 * Z;
    2: Result.Size := 20 * Z;
    3: Result.Size := 17 * Z;
    4: Result.Size := 15 * Z;
    5: Result.Size := 14 * Z;
  else
    Result.Size := 13 * Z;
  end;
end;

function TableTextAlign(AAlign: TMarkdownTableAlign): TTextAlign;
begin
  case AAlign of
    mtaCenter: Result := TTextAlign.Center;
    mtaRight: Result := TTextAlign.Trailing;
  else
    Result := TTextAlign.Leading;
  end;
end;

function HighlightKindColor(AKind: THighlightKind): TAlphaColor;
begin
  case AKind of
    hlkKeyword: Result := TAlphaColor($FFCF222E);
    hlkType: Result := TAlphaColor($FF8250DF);
    hlkBuiltin: Result := TAlphaColor($FF0550AE);
    hlkString: Result := TAlphaColor($FF0A3069);
    hlkNumber: Result := TAlphaColor($FF0550AE);
    hlkComment: Result := TAlphaColor($FF6E7781);
    hlkOperator: Result := TAlphaColor($FF57606A);
    hlkPunctuation: Result := TAlphaColor($FF57606A);
    hlkVariable: Result := TAlphaColor($FF953800);
    hlkAttributeName: Result := TAlphaColor($FF0550AE);
    hlkAttributeValue: Result := TAlphaColor($FF0A3069);
    hlkTag: Result := TAlphaColor($FF116329);
    hlkKey: Result := TAlphaColor($FF0550AE);
    hlkPreprocessor: Result := TAlphaColor($FF8250DF);
    hlkConstant: Result := TAlphaColor($FF0550AE);
    hlkDecorator: Result := TAlphaColor($FF8250DF);
    hlkFunction: Result := TAlphaColor($FF8250DF);
    hlkInserted: Result := TAlphaColor($FF116329);
    hlkDeleted: Result := TAlphaColor($FF82071E);
    hlkMeta: Result := TAlphaColor($FF8250DF);
    hlkDirective: Result := TAlphaColor($FF8250DF);
    hlkProperty: Result := TAlphaColor($FF0550AE);
    hlkSelector: Result := TAlphaColor($FF116329);
  else
    Result := TAlphaColor($FF1F2328);
  end;
end;

function ExpandCodeTabs(const AText: string): string;
var
  Index: Integer;
begin
  Result := '';
  for Index := 1 to Length(AText) do
    if AText[Index] = #9 then
      Result := Result + '    '
    else
      Result := Result + AText[Index];
end;

function SplitTextLines(const AText: string): TArray<string>;
var
  Normalized: string;
  Index, Start, Count: Integer;
begin
  Result := nil;
  Normalized := AText.Replace(#13#10, #10).Replace(#13, #10);
  Start := 1;
  Count := 0;
  for Index := 1 to Length(Normalized) do
    if Normalized[Index] = #10 then
    begin
      SetLength(Result, Count + 1);
      Result[Count] := Copy(Normalized, Start, Index - Start);
      Inc(Count);
      Start := Index + 1;
    end;
  if Start <= Length(Normalized) then
  begin
    SetLength(Result, Count + 1);
    Result[Count] := Copy(Normalized, Start, MaxInt);
  end;
  if Length(Result) = 0 then
    Result := [''];
end;

constructor TMarkdownRenderer.Create;
begin
  inherited Create;
  FZoom := 1;
end;

destructor TMarkdownRenderer.Destroy;
begin
  Clear;
  inherited;
end;

procedure TMarkdownRenderer.Clear;
var
  Bitmap: TBitmap;
begin
  FOpCount := 0;
  FLayoutZoom := 0;
  SetLength(FOps, 0);
  SetLength(FLinks, 0);
  for Bitmap in FBitmaps do
    Bitmap.Free;
  SetLength(FBitmaps, 0);
  FHighlightedCodeBlocks := 0;
  FHeight := 0;
end;

procedure TMarkdownRenderer.SetDocument(const ADocument: TMarkdownDocument;
  const ABaseDirectory: string);
begin
  FDocument := ADocument;
  FBaseDirectory := ABaseDirectory;
  FWidth := 0;
  Clear;
end;

function TMarkdownRenderer.AppendOp: Integer;
begin
  if FOpCount = Length(FOps) then
    SetLength(FOps, Max(64, FOpCount * 2));
  Result := FOpCount;
  Inc(FOpCount);
end;

procedure TMarkdownRenderer.AddRect(const ARect: TRectF; AColor: TAlphaColor;
  ARadius: Single);
var
  Index: Integer;
begin
  if (ARect.Right <= ARect.Left) or (ARect.Bottom <= ARect.Top) then
    Exit;
  Index := AppendOp;
  FOps[Index].Kind := mpkRect;
  FOps[Index].Rect := ARect;
  FOps[Index].FillColor := AColor;
  FOps[Index].Radius := ARadius;
end;

procedure TMarkdownRenderer.AddLine(X1, Y1, X2, Y2: Single; AColor: TAlphaColor;
  AThickness: Single);
begin
  if Abs(Y2 - Y1) < 0.1 then
    AddRect(RectF(X1, Y1, X2, Y1 + AThickness), AColor)
  else
    AddRect(RectF(X1, Y1, X1 + AThickness, Y2), AColor);
end;

procedure TMarkdownRenderer.AddText(const ARect: TRectF; const AText, AFamily: string;
  ASize: Single; ABold, AItalic: Boolean; AColor: TAlphaColor; AAlign: TTextAlign;
  AWordWrap: Boolean);
var
  Index: Integer;
begin
  if (AText = '') or (ARect.Right <= ARect.Left) then
    Exit;
  Index := AppendOp;
  FOps[Index].Kind := mpkText;
  FOps[Index].Rect := ARect;
  FOps[Index].Text := AText;
  FOps[Index].Family := AFamily;
  FOps[Index].FontSize := ASize;
  FOps[Index].Bold := ABold;
  FOps[Index].Italic := AItalic;
  FOps[Index].WordWrap := AWordWrap;
  FOps[Index].Color := AColor;
  FOps[Index].Align := AAlign;
end;

function TMarkdownRenderer.MeasureText(const AText, AFamily: string; ASize: Single;
  ABold, AItalic: Boolean; out AWidth, AHeight: Single): Boolean;
var
  Layout: TTextLayout;
begin
  AWidth := 0;
  AHeight := 0;
  Result := False;
  if AText = '' then
    Exit;
  Layout := TTextLayoutManager.DefaultTextLayout.Create;
  try
    Layout.Font.Family := AFamily;
    Layout.Font.Size := ASize;
    Layout.Font.Style := [];
    if ABold then
      Layout.Font.Style := Layout.Font.Style + [TFontStyle.fsBold];
    if AItalic then
      Layout.Font.Style := Layout.Font.Style + [TFontStyle.fsItalic];
    Layout.WordWrap := False;
    Layout.Text := AText;
    AWidth := Layout.TextWidth;
    AHeight := Layout.TextHeight;
    Result := True;
  finally
    Layout.Free;
  end;
end;

procedure TMarkdownRenderer.Layout(const AWidth: Single);
var
  Y, Avail: Single;
  Block: TMarkdownBlock;
  Index: Integer;
begin
  if (Abs(FWidth - Max(AWidth, Single(80))) <= 0.5) and (FLayoutZoom = FZoom) then
    Exit;
  Clear;
  FWidth := Max(AWidth, Single(80));
  Y := 18;
  Avail := FWidth - 48;
  if Avail < 80 then
    Avail := 80;
  for Index := 0 to High(FDocument.Blocks) do
  begin
    Block := FDocument.Blocks[Index];
    RenderBlock(Block, 24, Avail, Y);
  end;
  SetLength(FOps, FOpCount);
  FHeight := Max(Y + 14, Single(1));
  FLayoutZoom := FZoom;
end;

procedure TMarkdownRenderer.Paint(const ACanvas: TCanvas; const AWidth, ATop, ABottom: Single);
var
  Op: TMarkdownPaintOp;
  Saved: TCanvasSaveState;
begin
  if Abs(FWidth - AWidth) > 0.5 then
    Layout(AWidth);
  ACanvas.Fill.Kind := TBrushKind.Solid;
  ACanvas.Fill.Color := ColorBackground;
  ACanvas.FillRect(RectF(0, 0, Max(AWidth, FWidth), FHeight), 0, 0, [], 1);
  for Op in FOps do
  begin
    if (Op.Rect.Bottom < ATop) or (Op.Rect.Top > ABottom) then
      Continue;
    case Op.Kind of
      mpkRect:
        begin
          ACanvas.Fill.Kind := TBrushKind.Solid;
          ACanvas.Fill.Color := Op.FillColor;
          ACanvas.FillRect(Op.Rect, Op.Radius, Op.Radius, AllCorners, 1);
        end;
      mpkText:
        begin
          Saved := ACanvas.SaveState;
          try
            ACanvas.Font.Family := Op.Family;
            ACanvas.Font.Size := Op.FontSize;
            ACanvas.Font.Style := [];
            if Op.Bold then
              ACanvas.Font.Style := ACanvas.Font.Style + [TFontStyle.fsBold];
            if Op.Italic then
              ACanvas.Font.Style := ACanvas.Font.Style + [TFontStyle.fsItalic];
            ACanvas.Fill.Kind := TBrushKind.Solid;
            ACanvas.Fill.Color := Op.Color;
            ACanvas.FillText(Op.Rect, Op.Text, Op.WordWrap, 1, [], Op.Align,
              TTextAlign.Center);
          finally
            ACanvas.RestoreState(Saved);
          end;
        end;
      mpkBitmap:
        if Assigned(Op.Bitmap) then
          ACanvas.DrawBitmap(Op.Bitmap,
            RectF(0, 0, Op.Bitmap.Width, Op.Bitmap.Height), Op.Rect, 1);
    end;
  end;
end;

function TMarkdownRenderer.LinkAt(const AX, AY: Single): string;
var
  Hit: TMarkdownLinkHit;
begin
  Result := '';
  for Hit in FLinks do
    if (AX >= Hit.Rect.Left) and (AX <= Hit.Rect.Right) and
      (AY >= Hit.Rect.Top) and (AY <= Hit.Rect.Bottom) then
      Exit(Hit.Url);
end;

procedure TMarkdownRenderer.RenderBlock(const ABlock: TMarkdownBlock;
  ALeft, AAvail: Single; var AY: Single);
var
  X, W, Bottom, QuoteTop, Indent, MarkerLeft, Z: Single;
  Style: TMarkdownTextStyle;
  Marker, MarkerFamily: string;
  Level, Index: Integer;
begin
  Z := Max(FZoom, 0.2);
  X := ALeft + ABlock.QuoteLevel * 16;
  W := AAvail - ABlock.QuoteLevel * 16;
  if W < 80 then
    W := 80;
  QuoteTop := AY;
  case ABlock.Kind of
    mbHeading:
      begin
        Level := ABlock.Level;
        if Level < 1 then
          Level := 1;
        if Level > 6 then
          Level := 6;
        Style := HeadingStyle(Level);
        if AY > 18 then
          AY := AY + IfThen(Level <= 2, 10, 8);
        Bottom := LayoutInlines(ABlock.Inlines, X, AY, W, Style,
          TTextAlign.Leading, True);
        AY := Bottom;
        if Level <= 2 then
        begin
          AddLine(X, AY + 2, X + W, AY + 2, ColorRule, IfThen(Level = 1, 2, 1));
          AY := AY + 12;
        end
        else
          AY := AY + 7;
      end;
    mbParagraph, mbQuote:
      begin
        Style := BodyStyle;
        if ABlock.QuoteLevel > 0 then
          Style.Color := ColorMuted;
        AY := LayoutInlines(ABlock.Inlines, X, AY, W, Style,
          TTextAlign.Leading, True) + 9;
      end;
    mbRule:
      begin
        AY := AY + 8;
        AddLine(X, AY, X + W, AY, ColorRule, 1);
        AY := AY + 12;
      end;
    mbListItem:
      begin
        Style := BodyStyle;
        if ABlock.QuoteLevel > 0 then
          Style.Color := ColorMuted;
        Indent := (28 + ABlock.Level * 20) * Z;
        if Indent > W - 80 then
          Indent := Max(Single(28) * Z, W - 80);
        Marker := '';
        MarkerFamily := BodyFont;
        if ABlock.TaskState = 2 then
        begin
          Marker := #$2611;
          MarkerFamily := 'Segoe UI Symbol';
        end
        else if ABlock.TaskState = 1 then
        begin
          Marker := #$2610;
          MarkerFamily := 'Segoe UI Symbol';
        end
        else if ABlock.Ordered then
          Marker := IntToStr(ABlock.Ordinal) + '.'
        else
          Marker := #$2022;
        MarkerLeft := X + Indent - 26 * Z;
        AddText(RectF(MarkerLeft, AY, MarkerLeft + 22 * Z, AY + 21 * Z), Marker, MarkerFamily,
          Style.Size, False, False, ColorMuted, TTextAlign.Trailing);
        AY := LayoutInlines(ABlock.Inlines, X + Indent, AY, W - Indent, Style,
          TTextAlign.Leading, True) + 4;
      end;
    mbCode:
      RenderCode(ABlock, X, W, AY);
    mbTable:
      RenderTable(ABlock, X, W, AY);
    mbImage:
      RenderImage(ABlock, X, W, AY);
  end;
  if ABlock.QuoteLevel > 0 then
    for Index := 0 to ABlock.QuoteLevel - 1 do
      AddRect(RectF(ALeft + Index * 16 + 4, QuoteTop, ALeft + Index * 16 + 7,
        Max(QuoteTop + 2, AY - 4)), ColorQuoteBar);
end;

procedure TMarkdownRenderer.RenderCode(const ABlock: TMarkdownBlock;
  ALeft, AAvail: Single; var AY: Single);
var
  CodeText, Lang: string;
  Highlighted: THighlightLines;
  Token: THighlightToken;
  Lines: TArray<string>;
  Index, LineHeight, TokenIndex: Integer;
  BlockTop, BlockHeight, X, TokenWidth, TokenHeight, Z, CodeSize, Pad: Single;
  TokenBold, TokenItalic: Boolean;
begin
  Z := Max(FZoom, 0.2);
  LineHeight := Round(18 * Z);
  CodeSize := 12 * Z;
  Pad := 8 * Z;
  CodeText := ExpandCodeTabs(ABlock.Text);
  Lines := SplitTextLines(CodeText);
  Lang := HighlightLanguageFor(CodeText, ABlock.Info);
  Highlighted := nil;
  if Lang <> '' then
  begin
    Highlighted := HighlightCode(CodeText, Lang);
    Inc(FHighlightedCodeBlocks);
  end;
  BlockTop := AY;
  if Length(Highlighted) > Length(Lines) then
    BlockHeight := Length(Highlighted) * LineHeight + 2 * Pad
  else
    BlockHeight := Length(Lines) * LineHeight + 2 * Pad;
  AddRect(RectF(ALeft, BlockTop, ALeft + AAvail, BlockTop + BlockHeight),
    ColorCodeBg, 6);
  for Index := 0 to High(Lines) do
  begin
    if (Lang <> '') and (Index <= High(Highlighted)) then
    begin
      X := ALeft + 10;
      for TokenIndex := 0 to High(Highlighted[Index]) do
      begin
        Token := Highlighted[Index][TokenIndex];
        if Token.Text = '' then
          Continue;
        TokenBold := Token.Kind in [hlkKeyword, hlkDirective, hlkPreprocessor];
        TokenItalic := Token.Kind in [hlkComment, hlkMeta];
        MeasureText(Token.Text, CodeFont, CodeSize, TokenBold, TokenItalic,
          TokenWidth, TokenHeight);
        if Token.Text.Trim = '' then
          TokenWidth := Length(Token.Text) * 6.6 * Z
        else if TokenWidth <= 0 then
          TokenWidth := Length(Token.Text) * 6.6 * Z;
        if Token.Text.Trim <> '' then
          AddText(RectF(X, BlockTop + Pad + Index * LineHeight,
            X + TokenWidth + 1, BlockTop + Pad + (Index + 1) * LineHeight),
            Token.Text, CodeFont, CodeSize, TokenBold, TokenItalic,
            HighlightKindColor(Token.Kind), TTextAlign.Leading);
        X := X + TokenWidth;
      end;
    end
    else
      AddText(RectF(ALeft + 10, BlockTop + Pad + Index * LineHeight,
        ALeft + AAvail - 10, BlockTop + Pad + (Index + 1) * LineHeight),
        Lines[Index], CodeFont, CodeSize, False, False, ColorCodeText, TTextAlign.Leading);
  end;
  AY := BlockTop + BlockHeight + 10;
end;

procedure TMarkdownRenderer.RenderTable(const ABlock: TMarkdownBlock;
  ALeft, AAvail: Single; var AY: Single);
var
  ColCount, RowIndex, ColIndex: Integer;
  ColWidths, Natural, MinWidths: TArray<Single>;
  Atoms: TArray<TMarkdownAtom>;
  Atom: TMarkdownAtom;
  RowHeights: TArray<Single>;
  Total, Scale, X, CellWidth, CellTop, CellHeight, Y, Longest: Single;
  SumMins, OverMin, Factor: Single;
  Style: TMarkdownTextStyle;
  Cell: TMarkdownTableCell;
  Row: TMarkdownTableRow;
begin
  if Length(ABlock.Rows) = 0 then
    Exit;
  ColCount := 0;
  for Row in ABlock.Rows do
    if Length(Row) > ColCount then
      ColCount := Length(Row);
  if ColCount = 0 then
    Exit;
  SetLength(ColWidths, ColCount);
  SetLength(Natural, ColCount);
  SetLength(MinWidths, ColCount);
  for ColIndex := 0 to ColCount - 1 do
  begin
    Natural[ColIndex] := 48;
    MinWidths[ColIndex] := 44;
  end;
  for RowIndex := 0 to High(ABlock.Rows) do
  begin
    Row := ABlock.Rows[RowIndex];
    Style := BodyStyle;
    Style.Bold := (RowIndex = 0) and ABlock.TableHasHeader;
    if Style.Bold then
      Style.Color := ColorHeading;
    for ColIndex := 0 to High(Row) do
    begin
      Cell := Row[ColIndex];
      CellWidth := MeasureInlinesWidth(Cell.Inlines, Style) + 18;
      if CellWidth > Natural[ColIndex] then
        Natural[ColIndex] := CellWidth;
      BuildAtoms(Cell.Inlines, Style, Atoms);
      Longest := 0;
      for Atom in Atoms do
        if not Atom.IsSpace and not Atom.IsBreak and (Atom.Width > Longest) then
          Longest := Atom.Width;
      if Longest + 18 > MinWidths[ColIndex] then
        MinWidths[ColIndex] := Longest + 18;
      if MinWidths[ColIndex] > AAvail * 0.6 then
        MinWidths[ColIndex] := AAvail * 0.6;
    end;
  end;
  Total := 0;
  for ColIndex := 0 to ColCount - 1 do
    Total := Total + Natural[ColIndex];
  Scale := 1;
  if Total > AAvail then
    Scale := AAvail / Total;
  Total := 0;
  for ColIndex := 0 to ColCount - 1 do
  begin
    ColWidths[ColIndex] := Max(MinWidths[ColIndex], Natural[ColIndex] * Scale);
    Total := Total + ColWidths[ColIndex];
  end;
  if Total > AAvail then
  begin
    SumMins := 0;
    OverMin := 0;
    for ColIndex := 0 to ColCount - 1 do
    begin
      SumMins := SumMins + MinWidths[ColIndex];
      OverMin := OverMin + ColWidths[ColIndex] - MinWidths[ColIndex];
    end;
    if (AAvail > SumMins) and (OverMin > 0) then
    begin
      Factor := (AAvail - SumMins) / OverMin;
      Total := 0;
      for ColIndex := 0 to ColCount - 1 do
      begin
        ColWidths[ColIndex] := MinWidths[ColIndex] +
          (ColWidths[ColIndex] - MinWidths[ColIndex]) * Factor;
        Total := Total + ColWidths[ColIndex];
      end;
    end;
  end;
  SetLength(RowHeights, Length(ABlock.Rows));
  for RowIndex := 0 to High(ABlock.Rows) do
  begin
    Row := ABlock.Rows[RowIndex];
    Style := BodyStyle;
    Style.Bold := (RowIndex = 0) and ABlock.TableHasHeader;
    CellHeight := 0;
    for ColIndex := 0 to High(Row) do
    begin
      Cell := Row[ColIndex];
      CellTop := LayoutInlines(Cell.Inlines, 0, 0, ColWidths[ColIndex] - 16,
        Style, TableTextAlign(Cell.Align), False);
      if CellTop > CellHeight then
        CellHeight := CellTop;
    end;
    RowHeights[RowIndex] := CellHeight + 12;
  end;
  Y := AY;
  if ABlock.TableHasHeader then
    AddRect(RectF(ALeft, Y, ALeft + Total, Y + RowHeights[0]), ColorHeaderBg);
  for RowIndex := 0 to High(ABlock.Rows) do
  begin
    Row := ABlock.Rows[RowIndex];
    Style := BodyStyle;
    Style.Bold := (RowIndex = 0) and ABlock.TableHasHeader;
    if Style.Bold then
      Style.Color := ColorHeading;
    X := ALeft;
    for ColIndex := 0 to High(Row) do
    begin
      Cell := Row[ColIndex];
      LayoutInlines(Cell.Inlines, X + 8, Y + 6, ColWidths[ColIndex] - 16,
        Style, TableTextAlign(Cell.Align), True);
      if ColIndex < ColCount - 1 then
        AddLine(X + ColWidths[ColIndex], Y, X + ColWidths[ColIndex],
          Y + RowHeights[RowIndex], ColorRule, 1);
      X := X + ColWidths[ColIndex];
    end;
    AddLine(ALeft, Y + RowHeights[RowIndex], ALeft + Total,
      Y + RowHeights[RowIndex], ColorBorder, 1);
    Y := Y + RowHeights[RowIndex];
  end;
  AddLine(ALeft, AY, ALeft + Total, AY, ColorBorder, 1);
  AY := Y + 12;
end;

procedure TMarkdownRenderer.RenderImage(const ABlock: TMarkdownBlock;
  ALeft, AAvail: Single; var AY: Single);
var
  Path, Url: string;
  Bitmap: TBitmap;
  Scale, DrawW, DrawH: Single;
  Index: Integer;
begin
  Url := ABlock.Url;
  Path := '';
  if not (Url.StartsWith('http://', True) or Url.StartsWith('https://', True) or
    Url.StartsWith('data:', True)) then
  begin
    Path := Url.Replace('/', PathDelim);
    if not TPath.IsPathRooted(Path) then
      Path := TPath.Combine(FBaseDirectory, Path);
    if not TFile.Exists(Path) then
      Path := '';
  end;
  if Path <> '' then
  begin
    Bitmap := TBitmap.Create;
    try
      Bitmap.LoadFromFile(Path);
    except
      Bitmap.Free;
      Bitmap := nil;
    end;
    if Assigned(Bitmap) and (Bitmap.Width > 0) and (Bitmap.Height > 0) then
    begin
      Scale := Min(Single(1), Min(AAvail / Bitmap.Width, Single(640) / Bitmap.Height));
      DrawW := Bitmap.Width * Scale;
      DrawH := Bitmap.Height * Scale;
      SetLength(FBitmaps, Length(FBitmaps) + 1);
      FBitmaps[High(FBitmaps)] := Bitmap;
      Index := AppendOp;
      FOps[Index].Kind := mpkBitmap;
      FOps[Index].Rect := RectF(ALeft, AY, ALeft + DrawW, AY + DrawH);
      FOps[Index].Bitmap := Bitmap;
      AY := AY + DrawH + 10;
      Exit;
    end;
    Bitmap.Free;
  end;
  AddRect(RectF(ALeft, AY, ALeft + AAvail, AY + 36), ColorCodeBg, 5);
  AddText(RectF(ALeft + 10, AY + 8, ALeft + AAvail - 10, AY + 28),
    '[' + ABlock.Info + '] ' + Url, BodyFont, 12, False, True, ColorMuted,
    TTextAlign.Leading);
  AY := AY + 46;
end;

procedure TMarkdownRenderer.BuildAtoms(const AInlines: TMarkdownInlines;
  const AStyle: TMarkdownTextStyle; out AAtoms: TArray<TMarkdownAtom>);
var
  Run: TMarkdownInline;
  RunText, Word, Family: string;
  Index: Integer;
  Size: Single;
  Bold, Italic, IsCode: Boolean;
  Color: TAlphaColor;
  AtomCount: Integer;

  procedure AppendAtom(const AAtom: TMarkdownAtom);
  begin
    if AtomCount = Length(AAtoms) then
      SetLength(AAtoms, Max(16, AtomCount * 2));
    AAtoms[AtomCount] := AAtom;
    Inc(AtomCount);
  end;

  procedure AddSpace;
  var
    Atom: TMarkdownAtom;
    W, H: Single;
  begin
    if (AtomCount = 0) or AAtoms[AtomCount - 1].IsSpace or
      AAtoms[AtomCount - 1].IsBreak then
      Exit;
    Atom := Default(TMarkdownAtom);
    Atom.IsSpace := True;
    Atom.Family := Family;
    Atom.Size := Size;
    Atom.Width := 4;
    MeasureText(' ', Family, Size, Bold, Italic, W, H);
    if W > 0 then
      Atom.Width := W;
    Atom.Height := H;
    if Atom.Height <= 0 then
      Atom.Height := Size * 1.4;
    AppendAtom(Atom);
  end;

  procedure AddWord;
  var
    Atom: TMarkdownAtom;
  begin
    if Word = '' then
      Exit;
    Atom := Default(TMarkdownAtom);
    Atom.Text := Word;
    Atom.Family := Family;
    Atom.Size := Size;
    Atom.Bold := Bold;
    Atom.Italic := Italic;
    Atom.Strike := Run.Strike;
    Atom.IsCode := IsCode;
    Atom.Url := Run.Url;
    Atom.Color := Color;
    MeasureText(Word, Family, Size, Bold, Italic, Atom.Width, Atom.Height);
    if Atom.Width <= 0 then
      Atom.Width := Length(Word) * Size * 0.55;
    if Atom.Height <= 0 then
      Atom.Height := Size * 1.4;
    AppendAtom(Atom);
    Word := '';
  end;

  procedure AddBreak;
  var
    Atom: TMarkdownAtom;
  begin
    AddWord;
    Atom := Default(TMarkdownAtom);
    Atom.IsBreak := True;
    AppendAtom(Atom);
  end;

begin
  AAtoms := nil;
  AtomCount := 0;
  for Run in AInlines do
  begin
    Family := AStyle.Family;
    Size := AStyle.Size;
    Bold := AStyle.Bold or Run.Bold;
    Italic := AStyle.Italic or Run.Italic;
    IsCode := Run.Kind = mikCode;
    if IsCode then
    begin
      Family := CodeFont;
      if Size > 12 then
        Size := Size - 1;
    end;
    Color := AStyle.Color;
    if IsCode then
      Color := ColorCodeText;
    if Run.Url <> '' then
      Color := ColorLink;
    if Run.Kind = mikImage then
    begin
      RunText := '[' + Run.Text + ']';
      Italic := True;
    end
    else
      RunText := Run.Text;
    Word := '';
    for Index := 1 to Length(RunText) do
      if RunText[Index] = #10 then
      begin
        AddWord;
        AddBreak;
      end
      else if RunText[Index] in [' ', #9] then
      begin
        AddWord;
        AddSpace;
      end
      else
        Word := Word + RunText[Index];
    AddWord;
  end;
  SetLength(AAtoms, AtomCount);
end;

function TMarkdownRenderer.MeasureInlinesWidth(const AInlines: TMarkdownInlines;
  const AStyle: TMarkdownTextStyle): Single;
var
  Atoms: TArray<TMarkdownAtom>;
  Atom: TMarkdownAtom;
begin
  Result := 0;
  BuildAtoms(AInlines, AStyle, Atoms);
  for Atom in Atoms do
  begin
    if Atom.IsBreak then
      Continue;
    Result := Result + Atom.Width;
  end;
end;

function TMarkdownRenderer.LayoutInlines(const AInlines: TMarkdownInlines;
  ALeft, ATop, AWidth: Single; const AStyle: TMarkdownTextStyle;
  AAlign: TTextAlign; AEmit: Boolean): Single;
var
  Atoms: TArray<TMarkdownAtom>;
  Pieces: TArray<TMarkdownLinePiece>;
  Atom: TMarkdownAtom;
  Y, CurX, LineHeight, PendingSpace, LineWidth, Offset, X, LineTop: Single;
  HasContent: Boolean;
  Index: Integer;

  procedure AddPiece(AAtomIndex: Integer; AX: Single);
  begin
    SetLength(Pieces, Length(Pieces) + 1);
    Pieces[High(Pieces)].X := AX;
    Pieces[High(Pieces)].Atom := AAtomIndex;
  end;

  procedure FlushLine;
  var
    Piece: TMarkdownLinePiece;
    PAtom: TMarkdownAtom;
    R: TRectF;
    K: Integer;
    Hit: TMarkdownLinkHit;
  begin
    if not HasContent then
      Exit;
      LineHeight := Max(LineHeight, Single(12));
    LineWidth := CurX;
    Offset := 0;
    if AAlign = TTextAlign.Center then
      Offset := Max(Single(0), (AWidth - LineWidth) / 2)
    else if AAlign = TTextAlign.Trailing then
      Offset := Max(Single(0), AWidth - LineWidth);
    LineTop := Y;
    if AEmit then
      for K := 0 to High(Pieces) do
      begin
        Piece := Pieces[K];
        PAtom := Atoms[Piece.Atom];
        X := ALeft + Offset + Piece.X;
        R := RectF(X, LineTop + (LineHeight - PAtom.Height) / 2, X + PAtom.Width + 1,
          LineTop + (LineHeight + PAtom.Height) / 2);
        if PAtom.IsCode then
          AddRect(RectF(R.Left - 2, R.Top - 1, R.Right + 1, R.Bottom + 1),
            ColorCodeBg, 3);
        AddText(R, PAtom.Text, PAtom.Family, PAtom.Size, PAtom.Bold,
          PAtom.Italic, PAtom.Color, TTextAlign.Leading);
        if PAtom.Url <> '' then
        begin
          AddLine(R.Left, R.Bottom - 1, R.Right - 1, R.Bottom - 1,
            PAtom.Color, 1);
          Hit.Rect := R;
          Hit.Url := PAtom.Url;
          SetLength(FLinks, Length(FLinks) + 1);
          FLinks[High(FLinks)] := Hit;
        end;
        if PAtom.Strike then
          AddLine(R.Left, R.Top + PAtom.Height * 0.55, R.Right - 1,
            R.Top + PAtom.Height * 0.55, PAtom.Color, 1);
      end;
    Y := Y + LineHeight + 3;
    Pieces := nil;
    CurX := 0;
    LineHeight := 0;
    PendingSpace := 0;
    HasContent := False;
  end;

  procedure ExpandWideAtoms;
  var
    Expanded: TArray<TMarkdownAtom>;
    Base, Part: TMarkdownAtom;
    I, J: Integer;
    Word: string;
    W, H: Single;

    procedure PushPart(const AText: string);
    begin
      Part := Base;
      Part.Text := AText;
      MeasureText(AText, Base.Family, Base.Size, Base.Bold, Base.Italic, W, H);
      Part.Width := W;
      if H > 0 then
        Part.Height := H;
      SetLength(Expanded, Length(Expanded) + 1);
      Expanded[High(Expanded)] := Part;
    end;

  begin
    Expanded := nil;
    for I := 0 to High(Atoms) do
    begin
      Base := Atoms[I];
      if Base.IsBreak or Base.IsSpace or (Base.Width <= AWidth) then
      begin
        SetLength(Expanded, Length(Expanded) + 1);
        Expanded[High(Expanded)] := Base;
        Continue;
      end;
      Word := '';
      for J := 1 to Length(Base.Text) do
      begin
        if Word <> '' then
        begin
          MeasureText(Word + Base.Text[J], Base.Family, Base.Size, Base.Bold,
            Base.Italic, W, H);
          if W > AWidth then
          begin
            PushPart(Word);
            Word := Base.Text[J];
            Continue;
          end;
        end;
        Word := Word + Base.Text[J];
      end;
      if Word <> '' then
        PushPart(Word);
    end;
    Atoms := Expanded;
  end;

begin
  Y := ATop;
  CurX := 0;
  LineHeight := 0;
  PendingSpace := 0;
  HasContent := False;
  BuildAtoms(AInlines, AStyle, Atoms);
  ExpandWideAtoms;
  for Index := 0 to High(Atoms) do
  begin
    Atom := Atoms[Index];
    if Atom.IsBreak then
    begin
      if HasContent then
        FlushLine
      else
        Y := Y + Max(Atom.Size * 1.5, Single(16));
      Continue;
    end;
    if Atom.IsSpace then
    begin
      if HasContent then
        PendingSpace := Atom.Width;
      Continue;
    end;
    if HasContent and (CurX + PendingSpace + Atom.Width > AWidth + 0.5) then
      FlushLine;
    if PendingSpace > 0 then
    begin
      CurX := CurX + PendingSpace;
      PendingSpace := 0;
    end;
    if not HasContent then
      LineHeight := 0;
    AddPiece(Index, CurX);
    CurX := CurX + Atom.Width;
    if Atom.Height > LineHeight then
      LineHeight := Atom.Height;
    HasContent := True;
  end;
  FlushLine;
  Result := Y;
end;

end.
