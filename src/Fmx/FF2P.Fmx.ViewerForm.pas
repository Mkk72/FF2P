unit FF2P.Fmx.ViewerForm;

interface

uses
  System.Classes,
  System.SysUtils,
  System.Math,
  System.Types,
  System.UITypes,
  FMX.Types,
  FMX.Controls,
  FMX.Forms,
  FMX.StdCtrls,
  FMX.Layouts,
  FMX.ListBox,
  FMX.Memo,
  FMX.Graphics,
  FMX.Objects,
  FF2P.Core.Lister,
  FF2P.Core.Markdown,
  FF2P.Core.Html,
  FF2P.Core.StructuredFormat,
  FF2P.Core.ViewerZoom,
  FF2P.Core.FileSearch,
  FF2P.Core.SearchText,
  FF2P.Windows.Pdfium,
  FF2P.Windows.Djvu,
  FF2P.Fmx.ViewerSearchForm,
  FF2P.Fmx.MarkdownView,
  FF2P.Presentation.Language;

type
  TViewerDocumentKind = (tdPlain, tdMarkdown, tdHtml, tdJson, tdXml);
  TViewerPresentationMode = (vpmFormatted, vpmText, vpmHex);

  TViewerForm = class(TForm)
    TopBar: TLayout;
    CloseButton: TButton;
    SearchButton: TButton;
    NextButton: TButton;
    PreviousButton: TButton;
    EncodingCombo: TComboBox;
    ViewModeCombo: TComboBox;
    FileLabel: TLabel;
    StatusLabel: TLabel;
    ContentMemo: TMemo;
    ContentImage: TImage;
    ImageScroll: TScrollBox;
    MarkdownScroll: TVertScrollBox;
    MarkdownPaint: TPaintBox;
    procedure ViewerClose(Sender: TObject; var Action: TCloseAction);
    procedure ViewerKeyDown(Sender: TObject; var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
    procedure ViewModeChange(Sender: TObject);
    procedure EncodingChange(Sender: TObject);
    procedure PreviousClick(Sender: TObject);
    procedure NextClick(Sender: TObject);
    procedure CloseClick(Sender: TObject);
    procedure SearchClick(Sender: TObject);
    procedure MarkdownPaintPaint(Sender: TObject; ACanvas: TCanvas);
    procedure MarkdownPaintMouseDown(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Single);
    procedure MarkdownScrollResized(Sender: TObject);
    procedure ImageScrollResized(Sender: TObject);
    procedure ViewerShow(Sender: TObject);
    procedure ViewerMouseWheel(Sender: TObject; Shift: TShiftState;
      WheelDelta: Integer; var Handled: Boolean);
  private
    FViewer: TFileViewer;
    FLanguage: IUiLanguage;
    FDisplayPath: string;
    FOffset, FNextOffset: Int64;
    FErrorText: string;
    FKind: TViewerFileKind;
    FPdf: TWindowsPdfiumDocument;
    FPdfPage: Integer;
    FDjvu: TWindowsDjvuDocument;
    FDjvuPage: Integer;
    FSearchText: string;
    FSearchOptions: TContentSearchOptions;
    FSearchMatchCase, FSearchReverse: Boolean;
    FFilePath: string;
    FDocumentKind: TViewerDocumentKind;
    FViewMode: TViewerPresentationMode;
    FViewModeUpdating: Boolean;
    FTextZoom, FImageZoom: Single;
    FImageUpdating: Boolean;
    FPrevWndProc: NativeInt;
    FWndProcHooked: Boolean;
    FMarkdownRenderer: TMarkdownRenderer;
    FMarkdownDoc: TMarkdownDocument;
    procedure InstallViewerWheelHook;
    procedure ApplyLanguage;
    function IsRichDocument: Boolean;
    function IsFormattedDocument: Boolean;
    function ViewModeComboIndex(AMode: TViewerPresentationMode): Integer;
    procedure FillViewModeItems;
    procedure ShowDocumentView;
    procedure LayoutDocument;
    procedure LayoutImage;
    procedure LayoutRasterImage;
    procedure SetImageDisplaySize(AWidth, AHeight: Single);
    procedure ApplyTextZoom;
    procedure RefreshDocument;
    procedure EnsureRawTextForSearch;
    procedure OpenMarkdownLink(const AUrl: string);
    procedure LoadPage(AOffset: Int64);
    procedure RenderPdfPage(AIndex: Integer);
    procedure RenderDjvuPage(AIndex: Integer);
    procedure FillEncodingItems;
    procedure OpenSearchDialog;
    function FindText(AForward, AOpenDialogIfEmpty: Boolean): Boolean;
    procedure HighlightSearchMatch(AIndex, ALength: Integer);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    function Attach(const ALanguage: IUiLanguage; const AFilePath,
      ADisplayPath: string): Boolean;
    function MarkdownHighlightedBlocks: Integer;
    procedure SelectViewIndex(AIndex: Integer);
    procedure SearchInitial(const AText: string;
      const AOptions: TContentSearchOptions; AMatchCase: Boolean);
    property ErrorText: string read FErrorText;
    property TextZoom: Single read FTextZoom;
    property ImageZoom: Single read FImageZoom;
  end;

implementation

{$R *.fmx}

uses
  System.IOUtils,
  FMX.Platform.Win,
  Winapi.Windows,
  Winapi.Messages,
  Winapi.ShellAPI;

var
  WheelHookOwner: TViewerForm;

function ViewerWindowProc(AWnd: HWND; AMsg: UINT; AWParam: WPARAM;
  ALParam: LPARAM): LRESULT; stdcall;
var
  Owner: TViewerForm;
  Handled: Boolean;
  WheelDelta: Integer;
begin
  Owner := WheelHookOwner;
  if Assigned(Owner) and Owner.Visible and (AMsg = WM_MOUSEWHEEL) and
    ((AWParam and MK_CONTROL) <> 0) then
  begin
    WheelDelta := SmallInt((AWParam shr 16) and $FFFF);
    Handled := False;
    Owner.ViewerMouseWheel(Owner, [ssCtrl], WheelDelta, Handled);
    if Handled then
      Exit(0);
  end;
  if Assigned(Owner) and (Owner.FPrevWndProc <> 0) then
    Result := CallWindowProc(Pointer(Owner.FPrevWndProc), AWnd, AMsg, AWParam,
      ALParam)
  else
    Result := DefWindowProc(AWnd, AMsg, AWParam, ALParam);
end;

constructor TViewerForm.Create(AOwner: TComponent);
begin
  inherited;
  OnClose := ViewerClose;
  OnKeyDown := ViewerKeyDown;
  OnShow := ViewerShow;
  ContentMemo.OnKeyDown := ViewerKeyDown;
  MarkdownPaint.OnPaint := MarkdownPaintPaint;
  MarkdownPaint.OnMouseDown := MarkdownPaintMouseDown;
  MarkdownScroll.OnResize := MarkdownScrollResized;
  ImageScroll.OnResize := ImageScrollResized;
  ImageScroll.OnMouseWheel := ViewerMouseWheel;
  ContentImage.OnMouseWheel := ViewerMouseWheel;
  ContentMemo.OnMouseWheel := ViewerMouseWheel;
  MarkdownScroll.OnMouseWheel := ViewerMouseWheel;
  MarkdownPaint.OnMouseWheel := ViewerMouseWheel;
  OnMouseWheel := ViewerMouseWheel;
  FTextZoom := 1;
  FImageZoom := 1;
  FImageUpdating := False;
  FPrevWndProc := 0;
  FWndProcHooked := False;
  InstallViewerWheelHook;
  FMarkdownRenderer := TMarkdownRenderer.Create;
end;

destructor TViewerForm.Destroy;
begin
  if FWndProcHooked then
  begin
    SetWindowLongPtr(WindowHandleToPlatform(Handle).Wnd, GWLP_WNDPROC,
      FPrevWndProc);
    FWndProcHooked := False;
  end;
  if WheelHookOwner = Self then
    WheelHookOwner := nil;
  FMarkdownRenderer.Free;
  FViewer.Free;
  FPdf.Free;
  FDjvu.Free;
  inherited;
end;

procedure TViewerForm.InstallViewerWheelHook;
var
  Wnd: HWND;
  Old: NativeInt;
begin
  if FWndProcHooked then
    Exit;
  Wnd := WindowHandleToPlatform(Handle).Wnd;
  if Wnd = 0 then
    Exit;
  Old := SetWindowLongPtr(Wnd, GWLP_WNDPROC, NativeInt(@ViewerWindowProc));
  if Old <> 0 then
  begin
    FPrevWndProc := Old;
    FWndProcHooked := True;
    WheelHookOwner := Self;
  end;
end;

procedure TViewerForm.ViewerShow(Sender: TObject);
begin
  InstallViewerWheelHook;
end;

procedure TViewerForm.FillEncodingItems;
var
  Index: Integer;
begin
  Index := EncodingCombo.ItemIndex;
  EncodingCombo.Items.Clear;
  EncodingCombo.Items.Add(UiText(FLanguage, 'viewer.encoding.auto', 'Auto'));
  EncodingCombo.Items.Add(UiText(FLanguage, 'viewer.encoding.utf8', 'UTF-8'));
  EncodingCombo.Items.Add(UiText(FLanguage, 'viewer.encoding.ansi', 'ANSI'));
  EncodingCombo.Items.Add(UiText(FLanguage, 'viewer.encoding.utf16le', 'UTF-16 LE'));
  EncodingCombo.Items.Add(UiText(FLanguage, 'viewer.encoding.utf16be', 'UTF-16 BE'));
  if Index < 0 then
    Index := 0;
  EncodingCombo.ItemIndex := Index;
end;

procedure TViewerForm.ApplyLanguage;
begin
  Caption := UiText(FLanguage, 'viewer.title', 'FF2P Viewer');
  CloseButton.Text := UiText(FLanguage, 'viewer.close', 'Close');
  PreviousButton.Text := UiText(FLanguage, 'viewer.previous', 'Previous');
  NextButton.Text := UiText(FLanguage, 'viewer.next', 'Next');
  SearchButton.Text := UiText(FLanguage, 'viewer.search.button', 'Search');
  FillEncodingItems;
  FillViewModeItems;
  ViewModeCombo.Hint := UiText(FLanguage, 'viewer.view.hint',
    'View: formatted, text or hex');
end;

function TViewerForm.IsRichDocument: Boolean;
begin
  Result := FDocumentKind <> tdPlain;
end;

function TViewerForm.IsFormattedDocument: Boolean;
begin
  Result := IsRichDocument and (FViewMode = vpmFormatted);
end;

function TViewerForm.ViewModeComboIndex(AMode: TViewerPresentationMode): Integer;
begin
  if IsRichDocument then
  begin
    case AMode of
      vpmFormatted: Result := 0;
      vpmText: Result := 1;
    else
      Result := 2;
    end;
  end
  else
  begin
    if AMode = vpmHex then
      Result := 1
    else
      Result := 0;
  end;
end;

procedure TViewerForm.FillViewModeItems;
begin
  FViewModeUpdating := True;
  try
    ViewModeCombo.Items.Clear;
    if IsRichDocument then
    begin
      ViewModeCombo.Items.Add(UiText(FLanguage, 'viewer.view.formatted', 'Formatted'));
      ViewModeCombo.Items.Add(UiText(FLanguage, 'viewer.view.text', 'Text'));
      ViewModeCombo.Items.Add(UiText(FLanguage, 'viewer.view.hex', 'Hex'));
    end
    else
    begin
      ViewModeCombo.Items.Add(UiText(FLanguage, 'viewer.view.text', 'Text'));
      ViewModeCombo.Items.Add(UiText(FLanguage, 'viewer.view.hex', 'Hex'));
    end;
    ViewModeCombo.ItemIndex := ViewModeComboIndex(FViewMode);
  finally
    FViewModeUpdating := False;
  end;
end;

procedure TViewerForm.ShowDocumentView;
begin
  MarkdownScroll.Visible := (FKind = vfkText) and IsFormattedDocument;
  ContentMemo.Visible := (FKind = vfkText) and not MarkdownScroll.Visible;
  ContentImage.Visible := False;
  ImageScroll.Visible := False;
  if MarkdownScroll.Visible then
  begin
    PreviousButton.Enabled := False;
    NextButton.Enabled := False;
  end;
end;

procedure TViewerForm.LayoutDocument;
var
  W: Single;
begin
  if not Assigned(FMarkdownRenderer) or not IsFormattedDocument then
    Exit;
  W := MarkdownPaint.Width;
  if W < 120 then
    W := 820;
  FMarkdownRenderer.Zoom := FTextZoom;
  FMarkdownRenderer.Layout(W);
  MarkdownPaint.Height := Max(FMarkdownRenderer.Height, Single(1));
end;

procedure TViewerForm.ApplyTextZoom;
begin
  if FKind <> vfkText then
    Exit;
  if IsFormattedDocument then
  begin
    if Assigned(FMarkdownRenderer) then
    begin
      FMarkdownRenderer.Zoom := FTextZoom;
      LayoutDocument;
      MarkdownPaint.Repaint;
    end;
  end
  else
  begin
    ContentMemo.TextSettings.Font.Size := TextFontSizeForZoom(FTextZoom);
    ContentMemo.Repaint;
  end;
end;

procedure TViewerForm.SetImageDisplaySize(AWidth, AHeight: Single);
var
  ViewW, ViewH: Single;
begin
  ViewW := ImageScroll.Width - 20;
  ViewH := ImageScroll.Height - 20;
  if ViewW < 64 then
    ViewW := 820;
  if ViewH < 64 then
    ViewH := 620;
  ContentImage.Width := Max(1, AWidth);
  ContentImage.Height := Max(1, AHeight);
  ContentImage.Position.X := Max(0, (ViewW - ContentImage.Width) / 2);
  ContentImage.Position.Y := Max(0, (ViewH - ContentImage.Height) / 2);
end;

procedure TViewerForm.LayoutRasterImage;
var
  ViewW, ViewH, DisplayW, DisplayH: Single;
begin
  if (FKind <> vfkImage) or (ContentImage.Bitmap.Width <= 0) or
    (ContentImage.Bitmap.Height <= 0) then
    Exit;
  ViewW := ImageScroll.Width - 20;
  ViewH := ImageScroll.Height - 20;
  if ViewW < 64 then
    ViewW := 820;
  if ViewH < 64 then
    ViewH := 620;
  ImageFitSize(ViewW, ViewH, ContentImage.Bitmap.Width,
    ContentImage.Bitmap.Height, FImageZoom, DisplayW, DisplayH);
  if (DisplayW <= 0) or (DisplayH <= 0) then
    Exit;
  SetImageDisplaySize(DisplayW, DisplayH);
end;

procedure TViewerForm.LayoutImage;
begin
  case FKind of
    vfkImage: LayoutRasterImage;
    vfkPdf: RenderPdfPage(FPdfPage);
    vfkDjVu: RenderDjvuPage(FDjvuPage);
  end;
end;

procedure TViewerForm.ImageScrollResized(Sender: TObject);
begin
  if FImageUpdating or not ImageScroll.Visible then
    Exit;
  if not (FKind in [vfkImage, vfkPdf, vfkDjVu]) then
    Exit;
  FImageUpdating := True;
  try
    LayoutImage;
  finally
    FImageUpdating := False;
  end;
end;

procedure TViewerForm.ViewerMouseWheel(Sender: TObject; Shift: TShiftState;
  WheelDelta: Integer; var Handled: Boolean);
begin
  Handled := False;
  if not (ssCtrl in Shift) or (WheelDelta = 0) then
    Exit;
  if FKind in [vfkImage, vfkPdf, vfkDjVu] then
  begin
    FImageZoom := NextZoom(ImageZoomLimits, FImageZoom, WheelDelta);
    FImageUpdating := True;
    try
      LayoutImage;
    finally
      FImageUpdating := False;
    end;
  end
  else if FKind = vfkText then
  begin
    FTextZoom := NextZoom(TextZoomLimits, FTextZoom, WheelDelta);
    ApplyTextZoom;
  end
  else
    Exit;
  Handled := True;
end;

procedure TViewerForm.RefreshDocument;
var
  Text: string;
  Count: Integer;
  IsFormatted: Boolean;
begin
  if not Assigned(FViewer) or not Assigned(FMarkdownRenderer) then
    Exit;
  FErrorText := '';
  if not FViewer.ReadAllText(Text) then
  begin
    FErrorText := UiText(FLanguage, 'viewer.cannot_open', 'Cannot open file');
    StatusLabel.Text := FErrorText;
    Exit;
  end;
  IsFormatted := True;
  case FDocumentKind of
    tdHtml: FMarkdownDoc := ParseHtml(Text);
    tdJson:
      FMarkdownDoc := FormatStructuredDocument(Text, sfJson, IsFormatted);
    tdXml:
      FMarkdownDoc := FormatStructuredDocument(Text, sfXml, IsFormatted);
  else
    FMarkdownDoc := ParseMarkdown(Text);
  end;
  FMarkdownRenderer.SetDocument(FMarkdownDoc, ExtractFileDir(FFilePath));
  MarkdownScroll.ViewportPosition := PointF(0, 0);
  MarkdownScroll.Visible := True;
  ContentMemo.Visible := False;
  ContentImage.Visible := False;
  MarkdownPaint.Height := 1;
  LayoutDocument;
  Count := Length(FMarkdownDoc.Blocks);
  case FDocumentKind of
    tdHtml:
      StatusLabel.Text := Format(UiText(FLanguage, 'viewer.html.status',
        'HTML: %d blocks'), [Count]);
    tdJson:
      if IsFormatted then
        StatusLabel.Text := UiText(FLanguage, 'viewer.json.status',
          'JSON: formatted')
      else
        StatusLabel.Text := UiText(FLanguage, 'viewer.json.invalid',
          'JSON: format error - showing source');
    tdXml:
      if IsFormatted then
        StatusLabel.Text := UiText(FLanguage, 'viewer.xml.status',
          'XML: formatted')
      else
        StatusLabel.Text := UiText(FLanguage, 'viewer.xml.invalid',
          'XML: format error - showing source');
  else
    StatusLabel.Text := Format(UiText(FLanguage, 'viewer.markdown.status',
      'Markdown: %d blocks'), [Count]);
  end;
end;

procedure TViewerForm.EnsureRawTextForSearch;
begin
  if IsFormattedDocument then
    SelectViewIndex(ViewModeComboIndex(vpmText));
end;

function IsWebUrl(const AUrl: string): Boolean;
begin
  Result := AUrl.StartsWith('http://', True) or AUrl.StartsWith('https://', True) or
    AUrl.StartsWith('mailto:', True);
end;

procedure TViewerForm.OpenMarkdownLink(const AUrl: string);
var
  Target: string;
begin
  Target := AUrl.Trim;
  if (Target = '') or Target.StartsWith('#') then
    Exit;
  if not IsWebUrl(Target) then
  begin
    if Target.StartsWith('file://', True) then
      Target := Copy(Target, 8, MaxInt)
    else if not TPath.IsPathRooted(Target) then
      Target := TPath.Combine(ExtractFileDir(FFilePath), Target.Replace('/', PathDelim));
    Target := Target.Replace('/', PathDelim);
  end;
  ShellExecuteW(0, 'open', PWideChar(Target), nil, nil, SW_SHOWNORMAL);
end;

procedure TViewerForm.MarkdownPaintPaint(Sender: TObject; ACanvas: TCanvas);
begin
  if IsFormattedDocument and Assigned(FMarkdownRenderer) then
    FMarkdownRenderer.Paint(ACanvas, MarkdownPaint.Width);
end;

procedure TViewerForm.MarkdownPaintMouseDown(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Single);
var
  Url: string;
begin
  if (Button <> TMouseButton.mbLeft) or not IsFormattedDocument or
    not Assigned(FMarkdownRenderer) then
    Exit;
  Url := FMarkdownRenderer.LinkAt(X, Y);
  if Url <> '' then
    OpenMarkdownLink(Url);
end;

procedure TViewerForm.MarkdownScrollResized(Sender: TObject);
begin
  if IsFormattedDocument then
    LayoutDocument;
end;

function TViewerForm.Attach(const ALanguage: IUiLanguage; const AFilePath,
  ADisplayPath: string): Boolean;
begin
  Result := False;
  FErrorText := '';
  InstallViewerWheelHook;
  FLanguage := ALanguage;
  FDisplayPath := ADisplayPath;
  FFilePath := AFilePath;
  FViewer.Free;
  FViewer := nil;
  FPdf.Free;
  FPdf := nil;
  FPdfPage := 0;
  FDjvu.Free;
  FDjvu := nil;
  FDjvuPage := 0;
  FSearchText := '';
  FSearchOptions := Default(TContentSearchOptions);
  FSearchMatchCase := False;
  FSearchReverse := False;
  FTextZoom := 1;
  FImageZoom := 1;
  FImageUpdating := False;
  FKind := ViewerFileKind(AFilePath);
  FDocumentKind := tdPlain;
  if FKind = vfkText then
  begin
    if IsMarkdownFileName(AFilePath) then
      FDocumentKind := tdMarkdown
    else if IsHtmlFileName(AFilePath) then
      FDocumentKind := tdHtml
    else if IsJsonFileName(AFilePath) then
      FDocumentKind := tdJson
    else if IsXmlFileName(AFilePath) then
      FDocumentKind := tdXml;
  end;
  if FDocumentKind <> tdPlain then
    FViewMode := vpmFormatted
  else
    FViewMode := vpmText;
  FViewModeUpdating := False;
  FileLabel.Text := ADisplayPath;
  EncodingCombo.ItemIndex := 0;
  ContentMemo.Text := '';
  ContentImage.Bitmap.SetSize(0, 0);
  ImageScroll.Visible := False;
  MarkdownScroll.Visible := False;
  MarkdownPaint.Height := 1;
  FMarkdownRenderer.SetDocument(Default(TMarkdownDocument), '');
  ApplyLanguage;
  ViewModeCombo.Visible := FKind = vfkText;
  EncodingCombo.Visible := FKind = vfkText;
  PreviousButton.Visible := FKind in [vfkText, vfkPdf, vfkDjVu];
  NextButton.Visible := FKind in [vfkText, vfkPdf, vfkDjVu];
  SearchButton.Visible := FKind = vfkText;
  try
    case FKind of
      vfkText:
        begin
          FViewer := TFileViewer.Create(AFilePath);
          EncodingCombo.ItemIndex := ViewerEncodingIndex(veAuto);
          ContentMemo.StyledSettings := [];
          ContentMemo.TextSettings.Font.Family := 'Consolas';
          ContentMemo.TextSettings.Font.Size := 11;
          ContentImage.Visible := False;
          ShowDocumentView;
          if FViewMode = vpmFormatted then
            RefreshDocument
          else
            LoadPage(0);
          Result := FErrorText = '';
        end;
      vfkImage:
        begin
          ContentImage.Bitmap.LoadFromFile(AFilePath);
          ContentImage.WrapMode := TImageWrapMode.Fit;
          ImageScroll.Visible := True;
          ContentImage.Visible := True;
          ContentMemo.Visible := False;
          MarkdownScroll.Visible := False;
          PreviousButton.Enabled := False;
          NextButton.Enabled := False;
          LayoutRasterImage;
          StatusLabel.Text := Format(UiText(FLanguage, 'viewer.image.status',
            'Image %d x %d'), [ContentImage.Bitmap.Width, ContentImage.Bitmap.Height]);
          Result := True;
        end;
      vfkPdf:
        begin
          FPdf := TWindowsPdfiumDocument.Create(AFilePath);
          ImageScroll.Visible := True;
          ContentImage.Visible := True;
          ContentMemo.Visible := False;
          MarkdownScroll.Visible := False;
          RenderPdfPage(0);
          Result := FErrorText = '';
        end;
      vfkDjVu:
        begin
          FDjvu := TWindowsDjvuDocument.Create(AFilePath);
          ImageScroll.Visible := True;
          ContentImage.Visible := True;
          ContentMemo.Visible := False;
          MarkdownScroll.Visible := False;
          RenderDjvuPage(0);
          Result := FErrorText = '';
        end;
    else
      FErrorText := UiText(FLanguage, 'viewer.unsupported', 'Unsupported format');
    end;
  except
    on Error: Exception do
    begin
      FErrorText := Error.Message;
      StatusLabel.Text := FErrorText;
      Result := False;
    end;
  end;
  FileLabel.Text := ADisplayPath;
end;

procedure TViewerForm.RenderPdfPage(AIndex: Integer);
var
  Data: TBitmapData;
  Rendered: TPdfRenderResult;
  MaxWidth, MaxHeight, Row: Integer;
  ViewW, ViewH: Single;
begin
  FErrorText := '';
  if not Assigned(FPdf) then
    Exit;
  ViewW := ImageScroll.Width - 20;
  ViewH := ImageScroll.Height - 20;
  if ViewW < 64 then
    ViewW := 820;
  if ViewH < 64 then
    ViewH := 620;
  PdfRenderTarget(ViewW, ViewH, FImageZoom, MaxWidth, MaxHeight);
  if not FPdf.RenderPage(AIndex, MaxWidth, MaxHeight, Rendered) then
  begin
    FErrorText := UiText(FLanguage, 'viewer.pdf.render_failed',
      'Could not render PDF page');
    StatusLabel.Text := FErrorText;
    Exit;
  end;
  ContentImage.Bitmap.SetSize(Rendered.Width, Rendered.Height);
  if ContentImage.Bitmap.Map(TMapAccess.Write, Data) then
    try
      for Row := 0 to Rendered.Height - 1 do
        Move(Rendered.Pixels[Row * Rendered.Width * 4],
          Data.GetScanline(Row)^, Rendered.Width * 4);
    finally
      ContentImage.Bitmap.Unmap(Data);
    end;
  SetImageDisplaySize(Rendered.Width, Rendered.Height);
  FPdfPage := AIndex;
  PreviousButton.Enabled := FPdfPage > 0;
  NextButton.Enabled := FPdfPage + 1 < FPdf.PageCount;
  StatusLabel.Text := Format(UiText(FLanguage, 'viewer.pdf.status',
    'Page %d of %d'), [FPdfPage + 1, FPdf.PageCount]);
end;

procedure TViewerForm.RenderDjvuPage(AIndex: Integer);
var
  Data: TBitmapData;
  Rendered: TDjVuRenderResult;
  MaxWidth, MaxHeight, Row, Column: Integer;
  Source, Destination: PByte;
  ViewW, ViewH: Single;
begin
  FErrorText := '';
  if not Assigned(FDjvu) then
    Exit;
  ViewW := ImageScroll.Width - 20;
  ViewH := ImageScroll.Height - 20;
  if ViewW < 64 then
    ViewW := 820;
  if ViewH < 64 then
    ViewH := 620;
  PdfRenderTarget(ViewW, ViewH, FImageZoom, MaxWidth, MaxHeight);
  if not FDjvu.RenderPage(AIndex, MaxWidth, MaxHeight, Rendered) then
  begin
    FErrorText := UiText(FLanguage, 'viewer.djvu.render_failed',
      'Could not render DjVu page');
    StatusLabel.Text := FErrorText;
    Exit;
  end;
  ContentImage.Bitmap.SetSize(Rendered.Width, Rendered.Height);
  if ContentImage.Bitmap.Map(TMapAccess.Write, Data) then
    try
      for Row := 0 to Rendered.Height - 1 do
      begin
        Source := PByte(@Rendered.Pixels[Row * Rendered.Width * 3]);
        Destination := PByte(Data.GetScanline(Row));
        for Column := 0 to Rendered.Width - 1 do
        begin
          Destination[Column * 4] := Source[Column * 3 + 2];
          Destination[Column * 4 + 1] := Source[Column * 3 + 1];
          Destination[Column * 4 + 2] := Source[Column * 3];
          Destination[Column * 4 + 3] := $FF;
        end;
      end;
    finally
      ContentImage.Bitmap.Unmap(Data);
    end;
  SetImageDisplaySize(Rendered.Width, Rendered.Height);
  FDjvuPage := AIndex;
  PreviousButton.Enabled := FDjvuPage > 0;
  NextButton.Enabled := FDjvuPage + 1 < FDjvu.PageCount;
  StatusLabel.Text := Format(UiText(FLanguage, 'viewer.djvu.status',
    'Page %d of %d'), [FDjvuPage + 1, FDjvu.PageCount]);
end;

procedure TViewerForm.HighlightSearchMatch(AIndex, ALength: Integer);
begin
  ContentMemo.SelStart := AIndex;
  ContentMemo.SelLength := ALength;
  ContentMemo.SetFocus;
end;

procedure TViewerForm.OpenSearchDialog;
var
  Dialog: TViewerSearchForm;
begin
  EnsureRawTextForSearch;
  if (FKind <> vfkText) or not Assigned(FViewer) then
  begin
    StatusLabel.Text := UiText(FLanguage, 'viewer.search.text_only',
      'Search is available in text mode');
    Exit;
  end;
  Dialog := TViewerSearchForm.Create(Self);
  try
    Dialog.Attach(FLanguage, FSearchText, FSearchOptions.WholeWords,
      FSearchMatchCase, FSearchReverse, FSearchOptions.Hex, FSearchOptions.UseRegex);
    if Dialog.ShowModal = mrOk then
    begin
      FSearchText := Dialog.SearchText;
      FSearchOptions := Default(TContentSearchOptions);
      FSearchOptions.WholeWords := Dialog.WholeWords;
      FSearchOptions.UseRegex := Dialog.UseRegex;
      FSearchOptions.Hex := Dialog.Hex;
      FSearchMatchCase := Dialog.MatchCase;
      FSearchReverse := Dialog.Reverse;
      if FSearchText <> '' then
        FindText(not FSearchReverse, False);
    end;
  finally
    Dialog.Free;
  end;
end;

function TViewerForm.FindText(AForward, AOpenDialogIfEmpty: Boolean): Boolean;
var
  MatchIndex, MatchLength, StartIndex: Integer;
  CurrentOffset, LastOffset: Int64;
  PageCount, Step: Integer;
begin
  Result := False;
  EnsureRawTextForSearch;
  if (FKind <> vfkText) or not Assigned(FViewer) or (FViewer.Mode <> vmText) then
  begin
    if AOpenDialogIfEmpty then
      StatusLabel.Text := UiText(FLanguage, 'viewer.search.text_only',
        'Search is available in text mode');
    Exit;
  end;
  if FSearchText = '' then
  begin
    if AOpenDialogIfEmpty then
      OpenSearchDialog;
    Exit;
  end;
  PageCount := (FViewer.TotalSize + FViewer.PageSize - 1) div FViewer.PageSize;
  if PageCount < 1 then
    PageCount := 1;
  if FViewer.TotalSize <= 0 then
    LastOffset := 0
  else
    LastOffset := ((FViewer.TotalSize - 1) div FViewer.PageSize) * FViewer.PageSize;
  if AForward then
  begin
    StartIndex := ContentMemo.SelStart + ContentMemo.SelLength;
    CurrentOffset := FOffset;
    for Step := 0 to PageCount do
    begin
      if FindTextMatch(ContentMemo.Text, FSearchText, FSearchOptions,
        FSearchMatchCase, StartIndex, False, MatchIndex, MatchLength) then
      begin
        HighlightSearchMatch(MatchIndex, MatchLength);
        Result := True;
        Exit;
      end;
      if Step = PageCount then
        Break;
      if CurrentOffset >= LastOffset then
        CurrentOffset := 0
      else
        Inc(CurrentOffset, FViewer.PageSize);
      LoadPage(CurrentOffset);
      StartIndex := 0;
    end;
  end
  else
  begin
    if ContentMemo.SelLength > 0 then
      StartIndex := ContentMemo.SelStart
    else
      StartIndex := Length(ContentMemo.Text);
    CurrentOffset := FOffset;
    for Step := 0 to PageCount do
    begin
      if FindTextMatch(ContentMemo.Text, FSearchText, FSearchOptions,
        FSearchMatchCase, StartIndex, True, MatchIndex, MatchLength) then
      begin
        HighlightSearchMatch(MatchIndex, MatchLength);
        Result := True;
        Exit;
      end;
      if Step = PageCount then
        Break;
      if CurrentOffset <= 0 then
        CurrentOffset := LastOffset
      else
        Dec(CurrentOffset, FViewer.PageSize);
      LoadPage(CurrentOffset);
      StartIndex := Length(ContentMemo.Text);
    end;
  end;
  StatusLabel.Text := UiText(FLanguage, 'viewer.search.not_found',
    'Text not found');
end;

procedure TViewerForm.SearchInitial(const AText: string;
  const AOptions: TContentSearchOptions; AMatchCase: Boolean);
begin
  EnsureRawTextForSearch;
  FSearchText := AText;
  FSearchOptions := AOptions;
  FSearchMatchCase := AMatchCase;
  FSearchReverse := False;
  if (FKind = vfkText) and Assigned(FViewer) and (FSearchText <> '') then
  begin
    ContentMemo.SelStart := 0;
    ContentMemo.SelLength := 0;
    FindText(True, False);
  end;
end;

function TViewerForm.MarkdownHighlightedBlocks: Integer;
begin
  if Assigned(FMarkdownRenderer) then
    Result := FMarkdownRenderer.HighlightedCodeBlocks
  else
    Result := 0;
end;

procedure TViewerForm.LoadPage(AOffset: Int64);
var
  Page: TViewerPage;
begin
  FErrorText := '';
  if not Assigned(FViewer) then
    Exit;
  if IsFormattedDocument then
  begin
    RefreshDocument;
    Exit;
  end;
  try
    if not FViewer.ReadPage(AOffset, Page) then
    begin
      FErrorText := UiText(FLanguage, 'viewer.cannot_open', 'Cannot open file');
      StatusLabel.Text := FErrorText;
      Exit;
    end;
    FOffset := Page.Offset;
    FNextOffset := Page.NextOffset;
    ContentMemo.Text := Page.Content;
    PreviousButton.Enabled := not Page.AtStart;
    NextButton.Enabled := not Page.AtEnd;
    StatusLabel.Text := Format(UiText(FLanguage, 'viewer.status',
      'Offset %d of %d'), [FOffset, Page.TotalSize]);
  except
    on Error: Exception do
    begin
      FErrorText := Error.Message;
      StatusLabel.Text := FErrorText;
    end;
  end;
end;

procedure TViewerForm.ViewModeChange(Sender: TObject);
begin
  if FViewModeUpdating then
    Exit;
  SelectViewIndex(ViewModeCombo.ItemIndex);
end;

procedure TViewerForm.SelectViewIndex(AIndex: Integer);
var
  Mode: TViewerPresentationMode;
begin
  if (FKind <> vfkText) or not Assigned(FViewer) or (AIndex < 0) then
    Exit;
  if IsRichDocument then
  begin
    case AIndex of
      0: Mode := vpmFormatted;
      1: Mode := vpmText;
      2: Mode := vpmHex;
    else
      Exit;
    end;
  end
  else
  begin
    case AIndex of
      0: Mode := vpmText;
      1: Mode := vpmHex;
    else
      Exit;
    end;
  end;
  FViewMode := Mode;
  if Mode = vpmHex then
    FViewer.Mode := vmHex
  else
    FViewer.Mode := vmText;
  FViewModeUpdating := True;
  ViewModeCombo.ItemIndex := ViewModeComboIndex(Mode);
  FViewModeUpdating := False;
  ShowDocumentView;
  if Mode = vpmFormatted then
    RefreshDocument
  else
  begin
    ApplyTextZoom;
    LoadPage(0);
  end;
end;

procedure TViewerForm.EncodingChange(Sender: TObject);
begin
  if (FKind <> vfkText) or not Assigned(FViewer) or (EncodingCombo.ItemIndex < 0) then
    Exit;
  FViewer.Encoding := ViewerEncodingFromIndex(EncodingCombo.ItemIndex);
  LoadPage(0);
end;

procedure TViewerForm.PreviousClick(Sender: TObject);
begin
  if IsFormattedDocument then
    Exit;
  if FKind = vfkDjVu then
  begin
    if Assigned(FDjvu) and (FDjvuPage > 0) then
      RenderDjvuPage(FDjvuPage - 1);
    Exit;
  end;
  if FKind = vfkPdf then
  begin
    if Assigned(FPdf) and (FPdfPage > 0) then
      RenderPdfPage(FPdfPage - 1);
    Exit;
  end;
  if Assigned(FViewer) and (FOffset > 0) then
    LoadPage(Max(0, FOffset - FViewer.PageSize));
end;

procedure TViewerForm.NextClick(Sender: TObject);
begin
  if IsFormattedDocument then
    Exit;
  if FKind = vfkDjVu then
  begin
    if Assigned(FDjvu) and (FDjvuPage + 1 < FDjvu.PageCount) then
      RenderDjvuPage(FDjvuPage + 1);
    Exit;
  end;
  if FKind = vfkPdf then
  begin
    if Assigned(FPdf) and (FPdfPage + 1 < FPdf.PageCount) then
      RenderPdfPage(FPdfPage + 1);
    Exit;
  end;
  if Assigned(FViewer) and (FNextOffset > FOffset) then
    LoadPage(FNextOffset);
end;

procedure TViewerForm.CloseClick(Sender: TObject);
begin
  Close;
end;

procedure TViewerForm.SearchClick(Sender: TObject);
begin
  OpenSearchDialog;
end;

procedure TViewerForm.ViewerClose(Sender: TObject; var Action: TCloseAction);
begin
  Action := TCloseAction.caFree;
end;

procedure TViewerForm.ViewerKeyDown(Sender: TObject; var Key: Word;
  var KeyChar: WideChar; Shift: TShiftState);
var
  ScrollY: Single;
begin
  if IsFormattedDocument and ((Key = vkPrior) or (Key = vkNext)) then
  begin
    ScrollY := MarkdownScroll.ViewportPosition.Y;
    if Key = vkPrior then
      ScrollY := Max(Single(0), ScrollY - MarkdownScroll.Height * 0.85)
    else
      ScrollY := ScrollY + MarkdownScroll.Height * 0.85;
    MarkdownScroll.ViewportPosition := PointF(0, ScrollY);
    Key := 0;
    Exit;
  end;
  if Key = vkEscape then
  begin
    Key := 0;
    Close;
  end
  else if Key = vkF7 then
  begin
    Key := 0;
    OpenSearchDialog;
  end
  else if Key = vkF3 then
  begin
    Key := 0;
    FindText(True, True);
  end
  else if Key = vkF5 then
  begin
    Key := 0;
    FindText(False, True);
  end
  else if Key = vkPrior then
  begin
    Key := 0;
    PreviousClick(nil);
  end
  else if Key = vkNext then
  begin
    Key := 0;
    NextClick(nil);
  end;
end;

end.
