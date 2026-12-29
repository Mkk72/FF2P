unit FF2P.Fmx.ViewerForm;

interface

uses
  System.Classes,
  System.Generics.Collections,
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
  FF2P.Windows.PageRenderer,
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
    DocumentPaint: TPaintBox;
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
    procedure DocumentPaintPaint(Sender: TObject; ACanvas: TCanvas);
    procedure MarkdownPaintPaint(Sender: TObject; ACanvas: TCanvas);
    procedure MarkdownPaintMouseDown(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Single);
    procedure MarkdownScrollResized(Sender: TObject);
    procedure ImageScrollResized(Sender: TObject);
    procedure ViewerShow(Sender: TObject);
    procedure ViewportChanged(Sender: TObject; const OldPos, NewPos: TPointF;
      const ContentSizeChanged: Boolean);
    procedure ViewerMouseWheel(Sender: TObject; Shift: TShiftState;
      WheelDelta: Integer; var Handled: Boolean);
  private
    FViewer: TFileViewer;
    FLanguage: IUiLanguage;
    FDisplayPath: string;
    FOffset, FNextOffset: Int64;
    FChangingText: Boolean;
    FErrorText: string;
    FKind: TViewerFileKind;
    FPages: IPageRenderer;
    FStrip: TDocumentStrip;
    FPageCache: TObjectDictionary<Integer, FMX.Graphics.TBitmap>;
    FCurrentPage: Integer;
    FFailedPage: Integer;
    FPageStatus: string;
    FSearchText: string;
    FSearchOptions: TContentSearchOptions;
    FSearchMatchCase, FSearchReverse: Boolean;
    FFilePath: string;
    FDocumentKind: TViewerDocumentKind;
    FViewMode: TViewerPresentationMode;
    FViewModeUpdating: Boolean;
    FTextZoom, FImageZoom: Single;
    FImageUpdating: Boolean;
    FOriginalWidth, FOriginalHeight: Integer;
    FPreviewActive: Boolean;
    FInputWindow: NativeUInt;
    FMarkdownRenderer: TMarkdownRenderer;
    FMarkdownDoc: TMarkdownDocument;
    procedure InstallViewerInputHook;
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
    function ScrollNavigation(AKey: Word): Boolean;
    function ScrollText(ADelta: Single): Boolean;
    procedure ExtendText(const AStep: TTextScrollStep);
    procedure DisplayPage(const APage: TViewerPage);
    procedure LoadPage(AOffset: Int64);
    procedure PageReady(AIndex: Integer; const APage: TPagePixels);
    procedure OpenPages(const ASource: IPageSource);
    procedure LayoutPages;
    procedure UpdatePageStatus;
    procedure JumpPage(ADirection: Integer);
    function ScrollDocument(ADelta: Single): Boolean;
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
    function PageAvailable(AIndex: Integer): Boolean;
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
  Winapi.CommCtrl,
  Winapi.Messages,
  Winapi.ShellAPI;

function ViewerWindowProc(AWnd: HWND; AMsg: UINT; AWParam: WPARAM;
  ALParam: LPARAM; AId: UINT_PTR; AReference: DWORD_PTR): LRESULT; stdcall;
var
  Owner: TViewerForm;
  Handled: Boolean;
  WheelDelta: Integer;
begin
  Owner := TViewerForm(AReference);
  if Assigned(Owner) and Owner.Visible and (AMsg = WM_MOUSEWHEEL) and
    ((AWParam and MK_SHIFT) = 0) then
  begin
    WheelDelta := SmallInt((AWParam shr 16) and $FFFF);
    Handled := False;
    if (AWParam and MK_CONTROL) <> 0 then
      Owner.ViewerMouseWheel(Owner, [ssCtrl], WheelDelta, Handled)
    else
      Owner.ViewerMouseWheel(Owner, [], WheelDelta, Handled);
    if Handled then
      Exit(0);
  end;
  if Assigned(Owner) and Owner.Visible and (AMsg = WM_KEYDOWN) and
    (AWParam in [vkUp, vkDown, vkPrior, vkNext]) and
    (GetKeyState(VK_CONTROL) >= 0) and (GetKeyState(VK_SHIFT) >= 0) and
    (GetKeyState(VK_MENU) >= 0) and not Owner.ViewModeCombo.IsFocused and
    not Owner.EncodingCombo.IsFocused then
  begin
    if Owner.ScrollNavigation(AWParam) then
      Exit(0);
  end;
  if AMsg = WM_NCDESTROY then
  begin
    RemoveWindowSubclass(AWnd, ViewerWindowProc, AId);
    Owner.FInputWindow := 0;
  end;
  Result := DefSubclassProc(AWnd, AMsg, AWParam, ALParam);
end;

constructor TViewerForm.Create(AOwner: TComponent);
begin
  inherited;
  OnClose := ViewerClose;
  OnKeyDown := ViewerKeyDown;
  OnShow := ViewerShow;
  ContentMemo.OnKeyDown := ViewerKeyDown;
  ContentMemo.OnViewportPositionChange := ViewportChanged;
  ImageScroll.OnViewportPositionChange := ViewportChanged;
  MarkdownPaint.OnPaint := MarkdownPaintPaint;
  MarkdownPaint.OnMouseDown := MarkdownPaintMouseDown;
  MarkdownScroll.OnResize := MarkdownScrollResized;
  ImageScroll.OnResize := ImageScrollResized;
  ImageScroll.OnMouseWheel := ViewerMouseWheel;
  ContentImage.OnMouseWheel := ViewerMouseWheel;
  DocumentPaint.OnMouseWheel := ViewerMouseWheel;
  ContentMemo.OnMouseWheel := ViewerMouseWheel;
  MarkdownScroll.OnMouseWheel := ViewerMouseWheel;
  MarkdownPaint.OnMouseWheel := ViewerMouseWheel;
  OnMouseWheel := ViewerMouseWheel;
  FTextZoom := 1;
  FImageZoom := 1;
  FImageUpdating := False;
  InstallViewerInputHook;
  FPageCache := TObjectDictionary<Integer, FMX.Graphics.TBitmap>.Create([doOwnsValues]);
  FMarkdownRenderer := TMarkdownRenderer.Create;
end;

destructor TViewerForm.Destroy;
begin
  if FInputWindow <> 0 then
    RemoveWindowSubclass(FInputWindow, ViewerWindowProc, UINT_PTR(Self));
  ImageScroll.OnViewportPositionChange := nil;
  ContentMemo.OnViewportPositionChange := nil;
  DocumentPaint.OnPaint := nil;
  FStrip.Count := 0;
  FPageCache.Free;
  FMarkdownRenderer.Free;
  FViewer.Free;
  if Assigned(FPages) then
    FPages.Detach;
  inherited;
end;

procedure TViewerForm.InstallViewerInputHook;
var
  Wnd: HWND;
begin
  if FInputWindow <> 0 then
    Exit;
  Wnd := WindowHandleToPlatform(Handle).Wnd;
  if (Wnd <> 0) and SetWindowSubclass(Wnd, ViewerWindowProc, UINT_PTR(Self), DWORD_PTR(Self)) then
    FInputWindow := Wnd;
end;

procedure TViewerForm.ViewportChanged(Sender: TObject; const OldPos, NewPos: TPointF;
  const ContentSizeChanged: Boolean);
var
  Step: TTextScrollStep;
begin
  if Sender = ImageScroll then
  begin
    if DocumentPaint.Visible and not FImageUpdating then
    begin
      UpdatePageStatus;
      DocumentPaint.Repaint;
    end;
    Exit;
  end;
  if (Sender <> ContentMemo) or FChangingText or ContentSizeChanged or (OldPos.Y = NewPos.Y) or
    not Assigned(FViewer) or IsFormattedDocument or (FViewer.Mode <> vmText) then
    Exit;
  Step := TTextScrollStep.Plan(OldPos.Y, ContentMemo.ContentBounds.Height,
    ContentMemo.ViewportSize.Height, NewPos.Y - OldPos.Y, FOffset > 0, FNextOffset < FViewer.TotalSize);
  if Step.Extend then
    ExtendText(Step);
end;

procedure TViewerForm.ViewerShow(Sender: TObject);
begin
  InstallViewerInputHook;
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
  Original: FMX.Graphics.TBitmap;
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
  ImageFitSize(ViewW, ViewH, FOriginalWidth, FOriginalHeight, FImageZoom, DisplayW, DisplayH);
  if FPreviewActive and PreviewTooSmall(DisplayW, DisplayH,
    ContentImage.Bitmap.Width, ContentImage.Bitmap.Height) then
  begin
    Original := FMX.Graphics.TBitmap.Create;
    try
      try
        Original.LoadFromFile(FFilePath);
        if Original.IsEmpty then
          raise EReadError.Create(UiText(FLanguage, 'viewer.cannot_open', 'Cannot open file'));
        ContentImage.Bitmap.Assign(Original);
        FPreviewActive := False;
        StatusLabel.Text := Format(UiText(FLanguage, 'viewer.image.status',
          'Image %d x %d'), [FOriginalWidth, FOriginalHeight]);
      except
        on Error: Exception do
          StatusLabel.Text := Error.Message;
      end;
    finally
      Original.Free;
    end;
  end;
  if (DisplayW <= 0) or (DisplayH <= 0) then
    Exit;
  SetImageDisplaySize(DisplayW, DisplayH);
end;

procedure TViewerForm.LayoutImage;
begin
  case FKind of
    vfkImage: LayoutRasterImage;
    vfkPdf, vfkDjVu: LayoutPages;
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
  if WheelDelta = 0 then
    Exit;
  if not (ssCtrl in Shift) then
  begin
    if Shift = [] then
      Handled := ScrollDocument(-WheelDelta * 0.4) or ScrollText(-WheelDelta * 0.4);
    Exit;
  end;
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
    FMarkdownRenderer.Paint(ACanvas, MarkdownPaint.Width, MarkdownScroll.ViewportPosition.Y,
      MarkdownScroll.ViewportPosition.Y + MarkdownScroll.Height);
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
var
  ImageSize: TPointF;
begin
  Result := False;
  FErrorText := '';
  FPreviewActive := False;
  InstallViewerInputHook;
  FLanguage := ALanguage;
  FDisplayPath := ADisplayPath;
  FFilePath := AFilePath;
  FViewer.Free;
  FViewer := nil;
  if Assigned(FPages) then
    FPages.Detach;
  FPages := nil;
  FStrip := Default(TDocumentStrip);
  FPageCache.Clear;
  DocumentPaint.Visible := False;
  ImageScroll.ViewportPosition := PointF(0, 0);
  FFailedPage := -1;
  FCurrentPage := 0;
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
          if (FDocumentKind in [tdHtml, tdJson, tdXml]) and FViewer.PreferPagedText then
          begin
            FViewMode := vpmText;
            FillViewModeItems;
          end;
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
          try
            ImageSize := TBitmapCodecManager.GetImageSize(AFilePath);
          except
            on Exception do ImageSize := Default(TPointF);
          end;
          FOriginalWidth := Round(ImageSize.X);
          FOriginalHeight := Round(ImageSize.Y);
          if NeedsImagePreview(FOriginalWidth, FOriginalHeight) then
          begin
            try
              ContentImage.Bitmap.LoadThumbnailFromFile(AFilePath, ViewerPreviewSide, ViewerPreviewSide, False);
              FPreviewActive := not ContentImage.Bitmap.IsEmpty;
            except
              on Exception do FPreviewActive := False;
            end;
          end;
          if not FPreviewActive then
          begin
            ContentImage.Bitmap.LoadFromFile(AFilePath);
            FOriginalWidth := ContentImage.Bitmap.Width;
            FOriginalHeight := ContentImage.Bitmap.Height;
          end;
          ContentImage.WrapMode := TImageWrapMode.Fit;
          ImageScroll.Visible := True;
          ContentImage.Visible := True;
          ContentMemo.Visible := False;
          MarkdownScroll.Visible := False;
          PreviousButton.Enabled := False;
          NextButton.Enabled := False;
          LayoutRasterImage;
          StatusLabel.Text := Format(UiText(FLanguage, 'viewer.image.status',
            'Image %d x %d'), [FOriginalWidth, FOriginalHeight]);
          Result := True;
        end;
      vfkPdf:
        begin
          FFailedPage := -1;
          FPageStatus := UiText(FLanguage, 'viewer.pdf.status', 'Page %d of %d');
          OpenPages(OpenPdfSource(AFilePath));
          Result := FErrorText = '';
        end;
      vfkDjVu:
        begin
          FFailedPage := -1;
          FPageStatus := UiText(FLanguage, 'viewer.djvu.status', 'Page %d of %d');
          OpenPages(OpenDjvuSource(AFilePath));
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

procedure TViewerForm.PageReady(AIndex: Integer; const APage: TPagePixels);
var
  Bitmap: FMX.Graphics.TBitmap;
  Data: TBitmapData;
  Row: Integer;
begin
  if FPageCache.ContainsKey(AIndex) then
    Exit;
  if (APage.Error <> '') or (Length(APage.Pixels) = 0) then
  begin
    FFailedPage := AIndex;
    FErrorText := UiText(FLanguage, APage.Error, 'Could not render document page');
    StatusLabel.Text := FErrorText;
    Exit;
  end;
  Bitmap := FMX.Graphics.TBitmap.Create;
  try
    Bitmap.SetSize(APage.Width, APage.Height);
    if not Bitmap.Map(TMapAccess.Write, Data) then
      Exit;
    try
      for Row := 0 to APage.Height - 1 do
        Move(APage.Pixels[Row * APage.Width * 4], Data.GetScanline(Row)^, APage.Width * 4);
    finally
      Bitmap.Unmap(Data);
    end;
    FPageCache.Add(AIndex, Bitmap);
    Bitmap := nil;
    DocumentPaint.Repaint;
  finally
    Bitmap.Free;
  end;
end;

function TViewerForm.PageAvailable(AIndex: Integer): Boolean;
begin
  Result := FPageCache.ContainsKey(AIndex);
end;

procedure TViewerForm.OpenPages(const ASource: IPageSource);
begin
  FStrip.Count := ASource.Count;
  FPages := CreatePageRenderer(ASource, PageReady);
  ContentMemo.Visible := False;
  MarkdownScroll.Visible := False;
  ContentImage.Visible := False;
  DocumentPaint.Visible := True;
  ImageScroll.Visible := True;
  LayoutPages;
  FPages.Request(0, 0, FStrip.Width, FStrip.Height);
  UpdatePageStatus;
end;

procedure TViewerForm.LayoutPages;
var
  OldPitch, W, H: Integer;
  Pos: TPointF;
begin
  if FStrip.Count <= 0 then
    Exit;
  Pos := ImageScroll.ViewportPosition;
  OldPitch := FStrip.Pitch;
  PdfRenderTarget(Max(Single(64), ImageScroll.Width - 20),
    Max(Single(64), ImageScroll.Height - 20), FImageZoom, W, H);
  if (FStrip.Width = W) and (FStrip.Height = H) then
    Exit;
  FPageCache.Clear;
  FFailedPage := -1;
  FStrip.Width := W;
  FStrip.Height := H;
  DocumentPaint.SetBounds(0, 0, Max(ImageScroll.Width - 20, Single(W)), FStrip.TotalHeight);
  ImageScroll.ViewportPosition := PointF(Pos.X, FStrip.RestoreTop(OldPitch, Pos.Y));
  UpdatePageStatus;
  DocumentPaint.Repaint;
end;

procedure TViewerForm.DocumentPaintPaint(Sender: TObject; ACanvas: TCanvas);
var
  First, Last, Index: Integer;
  Top, Left: Single;
  Page: FMX.Graphics.TBitmap;
begin
  if (FStrip.Count = 0) or (FStrip.Height = 0) or not Assigned(FPages) then
    Exit;
  Top := ImageScroll.ViewportPosition.Y;
  First := FStrip.PageAt(Top);
  Last := FStrip.PageAt(Top + ImageScroll.Height - 1);
  for Index in FPageCache.Keys.ToArray do
    if (Index < First - 1) or (Index > Last + 1) then
      FPageCache.Remove(Index);
  FPages.Request(First, Last, FStrip.Width, FStrip.Height);
  for Index := First to Last do
  begin
    if not FPageCache.TryGetValue(Index, Page) then
      Continue;
    Left := (DocumentPaint.Width - Page.Width) / 2;
    Top := FStrip.PageTop(Index);
    ACanvas.DrawBitmap(Page, RectF(0, 0, Page.Width, Page.Height),
      RectF(Left, Top, Left + Page.Width, Top + Page.Height), 1);
  end;
end;

procedure TViewerForm.UpdatePageStatus;
begin
  if FStrip.Count <= 0 then
    Exit;
  FCurrentPage := FStrip.ActivePage(ImageScroll.ViewportPosition.Y, ImageScroll.Height - 20);
  PreviousButton.Enabled := FCurrentPage > 0;
  NextButton.Enabled := FCurrentPage + 1 < FStrip.Count;
  if FCurrentPage = FFailedPage then
    StatusLabel.Text := FErrorText
  else
    StatusLabel.Text := Format(FPageStatus, [FCurrentPage + 1, FStrip.Count]);
end;

procedure TViewerForm.JumpPage(ADirection: Integer);
begin
  ImageScroll.ViewportPosition := PointF(ImageScroll.ViewportPosition.X,
    FStrip.PageTop(FCurrentPage + ADirection));
  UpdatePageStatus;
end;

function TViewerForm.ScrollDocument(ADelta: Single): Boolean;
var
  Pos: TPointF;
begin
  Result := DocumentPaint.Visible and (FStrip.Count > 0);
  if not Result then
    Exit;
  Pos := ImageScroll.ViewportPosition;
  Pos.Y := FStrip.ScrollTo(Pos.Y, ImageScroll.Height - 20, ADelta);
  ImageScroll.ViewportPosition := Pos;
  UpdatePageStatus;
end;

procedure TViewerForm.HighlightSearchMatch(AIndex, ALength: Integer);
begin
  FChangingText := True;
  try
    ContentMemo.SelStart := AIndex;
    ContentMemo.SelLength := ALength;
    ContentMemo.SetFocus;
  finally
    FChangingText := False;
  end;
end;

procedure TViewerForm.OpenSearchDialog;
var
  Dialog: TViewerSearchForm;
begin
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
  Page, Shared: TViewerPage;
  SearchOffset: Int64;
  MatchesPage: TFunc<string, Boolean>;
  MatchesWindow: TFunc<TViewerPage, Boolean>;
  Overlap: Integer;

  SearchVisible: TFunc<string, Int64, Int64, Boolean>;
begin
  Result := False;
  SearchVisible :=
    function(AText: string; AFirst, ALast: Int64): Boolean
    begin
      if not (FSearchOptions.WholeWords or FSearchOptions.UseRegex) then
        Exit(FindTextMatch(AText, FSearchText, FSearchOptions, FSearchMatchCase,
          StartIndex, not AForward, MatchIndex, MatchLength));
      Result := FViewer.MatchWithContext(AText, AFirst, ALast,
        function(AGuarded: string; APrefix, ALength: Integer): Boolean
        begin
          Result := FindTextMatch(AGuarded, FSearchText, FSearchOptions, FSearchMatchCase,
            StartIndex + APrefix, not AForward, MatchIndex, MatchLength);
          Dec(MatchIndex, APrefix);
          Result := Result and (MatchIndex >= 0) and (MatchIndex + MatchLength <= ALength);
        end);
    end;
  if IsFormattedDocument and (FSearchText = '') then
  begin
    if AOpenDialogIfEmpty then
      OpenSearchDialog;
    Exit;
  end;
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
  StartIndex := ContentMemo.SelStart;
  if AForward then
    Inc(StartIndex, ContentMemo.SelLength)
  else if ContentMemo.SelLength = 0 then
    StartIndex := Length(ContentMemo.Text);
  try
    Result := SearchVisible(ContentMemo.Text, FOffset, FNextOffset);
    if Result then
    begin
      HighlightSearchMatch(MatchIndex, MatchLength);
      Exit;
    end;
    MatchesPage :=
      function(AContent: string): Boolean
      begin
        if AForward then
          StartIndex := 0
        else
          StartIndex := Length(AContent);
        Result := FindTextMatch(AContent, FSearchText, FSearchOptions, FSearchMatchCase,
          StartIndex, not AForward, MatchIndex, MatchLength);
      end;
    Overlap := 0;
    SearchOffset := FOffset;
    if AForward then
      SearchOffset := FViewer.LastPageStart(FOffset, FNextOffset);
    MatchesWindow := nil;
    if FSearchOptions.WholeWords or FSearchOptions.Hex or FSearchOptions.UseRegex then
      MatchesWindow :=
        function(Candidate: TViewerPage): Boolean
        begin
          if AForward then
            StartIndex := 0
          else
            StartIndex := Length(Candidate.Content);
          Result := SearchVisible(Candidate.Content, Candidate.Offset, Candidate.NextOffset);
        end
    else
      Overlap := Length(FSearchText) - 1;
    // Search the join with the last visible page before later, independent matches.
    if Assigned(MatchesWindow) and AForward and (FNextOffset < FViewer.TotalSize) and
      FViewer.ReadScrollWindow(FOffset, FNextOffset, True, Page, Shared) then
    begin
      StartIndex := Max(0, StartIndex - (Length(ContentMemo.Text) - Length(Shared.Content)));
      Result := SearchVisible(Page.Content, Page.Offset, Page.NextOffset);
    end;
    if not Result then
      Result := FViewer.FindPage(SearchOffset, AForward, MatchesPage, Page, Overlap, MatchesWindow);
    if Result then
    begin
      if (Page.Offset <> FOffset) or (Page.NextOffset <> FNextOffset) or
        (Page.Content <> ContentMemo.Text) then
        DisplayPage(Page);
      // Use the memo's normalized line endings to compute selection offsets.
      if not AForward then
        StartIndex := Length(ContentMemo.Text);
      Result := SearchVisible(ContentMemo.Text, FOffset, FNextOffset);
    end;
  except
    on Error: Exception do
    begin
      StatusLabel.Text := Error.Message;
      Exit(False);
    end;
  end;
  if Result then
    HighlightSearchMatch(MatchIndex, MatchLength)
  else
    StatusLabel.Text := UiText(FLanguage, 'viewer.search.not_found', 'Text not found');
end;

procedure TViewerForm.SearchInitial(const AText: string;
  const AOptions: TContentSearchOptions; AMatchCase: Boolean);
begin
  if AText = '' then
    Exit;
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

procedure TViewerForm.ExtendText(const AStep: TTextScrollStep);
var
  Window, Shared: TViewerPage;
  SharedHeight: Single;
begin
  FChangingText := True;
  try
    try
      if not FViewer.ReadScrollWindow(FOffset, FNextOffset, AStep.Forward, Window, Shared) then
      begin
        StatusLabel.Text := UiText(FLanguage, 'viewer.cannot_open', 'Cannot open file');
        Exit;
      end;
      // Measure only the retained text, using the memo's actual font and wrapping.
      if (Shared.Offset <> FOffset) or (Shared.NextOffset <> FNextOffset) then
        ContentMemo.Text := Shared.Content;
      SharedHeight := ContentMemo.ContentBounds.Height;
      DisplayPage(Window);
      ContentMemo.ViewportPosition := PointF(0, AStep.AnchoredTop(SharedHeight,
        ContentMemo.ContentBounds.Height, ContentMemo.ViewportSize.Height));
    except
      on Error: Exception do
        StatusLabel.Text := Error.Message;
    end;
  finally
    FChangingText := False;
  end;
end;

function TViewerForm.ScrollText(ADelta: Single): Boolean;
var
  Pos: TPointF;
  Step: TTextScrollStep;
begin
  Result := Assigned(FViewer) and (FViewer.Mode = vmText) and not IsFormattedDocument and
    ((FOffset > 0) or (FNextOffset < FViewer.TotalSize));
  if not Result then
    Exit;
  Pos := ContentMemo.ViewportPosition;
  Step := TTextScrollStep.Plan(Pos.Y, ContentMemo.ContentBounds.Height,
    ContentMemo.ViewportSize.Height, ADelta, FOffset > 0, FNextOffset < FViewer.TotalSize);
  if Step.Extend then
    ExtendText(Step)
  else
    ContentMemo.ViewportPosition := PointF(Pos.X, Step.Position);
end;

procedure TViewerForm.DisplayPage(const APage: TViewerPage);
var
  WasChanging: Boolean;
begin
  WasChanging := FChangingText;
  FChangingText := True;
  FOffset := APage.Offset;
  FNextOffset := APage.NextOffset;
  ContentMemo.BeginUpdate;
  try
    ContentMemo.WordWrap := FViewer.Mode = vmText;
    ContentMemo.Text := APage.Content;
    ContentMemo.SelStart := 0;
    ContentMemo.SelLength := 0;
  finally
    ContentMemo.EndUpdate;
    FChangingText := WasChanging;
  end;
  PreviousButton.Enabled := not APage.AtStart;
  NextButton.Enabled := not APage.AtEnd;
  StatusLabel.Text := Format(UiText(FLanguage, 'viewer.status',
    'Offset %d of %d'), [FOffset, APage.TotalSize]);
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
    DisplayPage(Page);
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
  if IsFormattedDocument then
    RefreshDocument
  else
    LoadPage(0);
end;

procedure TViewerForm.PreviousClick(Sender: TObject);
begin
  if IsFormattedDocument then
    Exit;
  if DocumentPaint.Visible then
  begin
    JumpPage(-1);
    Exit;
  end;
  if Assigned(FViewer) and (FOffset > 0) then
  begin
    if FViewer.Mode = vmText then
      ExtendText(TTextScrollStep.Adjacent(False))
    else
      LoadPage(Max(0, FOffset - FViewer.PageSize));
  end;
end;

procedure TViewerForm.NextClick(Sender: TObject);
begin
  if IsFormattedDocument then
    Exit;
  if DocumentPaint.Visible then
  begin
    JumpPage(1);
    Exit;
  end;
  if Assigned(FViewer) and (FNextOffset < FViewer.TotalSize) then
  begin
    if FViewer.Mode = vmText then
      ExtendText(TTextScrollStep.Adjacent(True))
    else
      LoadPage(FNextOffset);
  end;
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

function TViewerForm.ScrollNavigation(AKey: Word): Boolean;
var
  Delta: Single;
begin
  Delta := TextFontSizeForZoom(FTextZoom) * 1.4;
  if AKey in [vkPrior, vkNext] then
    Delta := ClientHeight * 0.8;
  if AKey in [vkPrior, vkUp] then
    Delta := -Delta;
  if IsFormattedDocument then
  begin
    MarkdownScroll.ViewportPosition := PointF(0, MarkdownScroll.ViewportPosition.Y + Delta);
    Exit(True);
  end;
  Result := ScrollDocument(Delta) or ScrollText(Delta);
end;

procedure TViewerForm.ViewerKeyDown(Sender: TObject; var Key: Word;
  var KeyChar: WideChar; Shift: TShiftState);
begin
  if (Shift = []) and (Key in [vkUp, vkDown, vkPrior, vkNext]) and ScrollNavigation(Key) then
  begin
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
