unit FF2P.Smoke.ViewerZoomCases;

interface

procedure RunViewerZoomSmoke;

implementation

uses
  System.SysUtils,
  System.Math,
  FF2P.Core.ViewerZoom;

var
  CheckCount: Integer = 0;

procedure Check(ACondition: Boolean; const AMessage: string);
begin
  Inc(CheckCount);
  if not ACondition then
    raise Exception.Create('FAIL: ' + AMessage);
  Writeln('PASS: ', AMessage);
end;

procedure RunViewerZoomSmoke;
var
  Strip: TDocumentStrip;
  TextLimits, ImageLimits: TViewerZoomLimits;
  Zoom: Single;
  DisplayW, DisplayH: Single;
  MaxW, MaxH, Index: Integer;
begin
  CheckCount := 0;
  Strip.Count := 3;
  Strip.Height := 600;
  Check((Strip.TotalHeight = 1816) and (Strip.PageTop(1) = 608) and
    (Strip.PageAt(590) = 0) and (Strip.PageAt(650) = 1),
    'document viewport can span two pages with a gap');
  Check((Strip.ScrollTo(0, 600, -48) = 0) and (Strip.ScrollTo(1200, 600, 48) = 1216) and
    (Strip.ScrollTo(620, 600, -48) = 572), 'scroll reverses and clamps at both ends');
  Check((Strip.ActivePage(0, 600) = 0) and (Strip.ActivePage(380, 600) = 1) and
    (Strip.ActivePage(1216, 600) = 2), 'status follows the page at the viewport centre');
  Check(Abs(Strip.RestoreTop(304, 456) - 912) < 0.01,
    'document zoom preserves the relative page position');
  TextLimits := TextZoomLimits;
  ImageLimits := ImageZoomLimits;

  Check((WheelNotches(120) = 1) and (WheelNotches(-120) = -1) and
    (WheelNotches(240) = 2) and (WheelNotches(-240) = -2) and
    (WheelNotches(60) = 1) and (WheelNotches(-60) = -1) and
    (WheelNotches(0) = 0),
    'wheel deltas convert into whole zoom notches including small and multi-notch deltas');

  Zoom := NextZoom(TextLimits, 1.0, 120);
  Check((Zoom > 1.0) and (Abs(Zoom - TextLimits.StepFactor) < 0.0001),
    'Ctrl+wheel up increases the text zoom by the configured step');
  Check(Abs(NextZoom(TextLimits, Zoom, -120) - 1.0) < 0.0001,
    'Ctrl+wheel down returns the text zoom to its previous value');
  for Index := 1 to 20 do
    Zoom := NextZoom(TextLimits, Zoom, 120);
  Check(Abs(Zoom - TextLimits.MaxFactor) < 0.0001,
    'text zoom is clamped at its maximum');
  for Index := 1 to 40 do
    Zoom := NextZoom(TextLimits, Zoom, -120);
  Check(Abs(Zoom - TextLimits.MinFactor) < 0.0001,
    'text zoom is clamped at its minimum');
  Check(NextZoom(TextLimits, 1.25, 0) = 1.25,
    'a zero wheel delta leaves the zoom unchanged');

  Zoom := NextZoom(ImageLimits, 1.0, 120);
  Check((Zoom > 1.0) and (Abs(Zoom - ImageLimits.StepFactor) < 0.0001),
    'Ctrl+wheel up increases the image zoom by the configured step');
  for Index := 1 to 25 do
    Zoom := NextZoom(ImageLimits, Zoom, 120);
  Check((Abs(Zoom - ImageLimits.MaxFactor) < 0.0001) and
    (NextZoom(ImageLimits, 0.5, -120) > 0) and
    (Abs(NextZoom(ImageLimits, 0.3, -120) - ImageLimits.MinFactor) < 0.0001),
    'image zoom is clamped at its minimum and maximum');

  Check((Abs(TextFontSizeForZoom(1.0) - 11.0) < 0.001) and
    (Abs(TextFontSizeForZoom(2.0) - 22.0) < 0.001) and
    (TextFontSizeForZoom(0.1) >= 6.5) and
    (TextFontSizeForZoom(10) <= 40.0),
    'text zoom maps to a readable font size within the configured bounds');

  Check(not NeedsImagePreview(2000, 2000) and NeedsImagePreview(4096, 3072),
    'only images above the pixel limit start with a preview');
  Check(not PreviewTooSmall(1600, 1200, 1600, 1200) and
    PreviewTooSmall(1600, 1202, 1600, 1200) and PreviewTooSmall(1602, 1200, 1600, 1200),
    'either axis can require the original pixels');
  ImageFitSize(800, 600, 400, 300, 1.0, DisplayW, DisplayH);
  Check((Abs(DisplayW - 800) < 0.001) and (Abs(DisplayH - 600) < 0.001),
    'an image fits the viewport at zoom 1 preserving its aspect');
  ImageFitSize(800, 600, 400, 300, 2.0, DisplayW, DisplayH);
  Check((Abs(DisplayW - 1600) < 0.001) and (Abs(DisplayH - 1200) < 0.001),
    'zooming an image in doubles its displayed size');
  ImageFitSize(800, 600, 400, 300, 0.5, DisplayW, DisplayH);
  Check((Abs(DisplayW - 400) < 0.001) and (Abs(DisplayH - 300) < 0.001),
    'zooming an image out halves its displayed size');
  ImageFitSize(800, 600, 0, 0, 1.0, DisplayW, DisplayH);
  Check((DisplayW = 0) and (DisplayH = 0),
    'an empty bitmap produces no displayed image size');

  PdfRenderTarget(900, 600, 1.0, MaxW, MaxH);
  Check((MaxW = 900) and (MaxH = 600),
    'PDF renders at the viewport size at zoom 1');
  PdfRenderTarget(900, 600, 2.0, MaxW, MaxH);
  Check((MaxW = 1800) and (MaxH = 1200),
    'PDF renders at a higher resolution when zoomed in');
  PdfRenderTarget(900, 600, 0.5, MaxW, MaxH);
  Check((MaxW = 450) and (MaxH = 300),
    'PDF renders at a lower resolution when zoomed out');
  PdfRenderTarget(4000, 3000, 6.0, MaxW, MaxH);
  Check((MaxW <= 4096) and (MaxH <= 4096) and
    (Int64(MaxW) * MaxH <= 12000000),
    'very large PDF render targets are capped by side and pixel count');
  PdfRenderTarget(32, 32, 0.1, MaxW, MaxH);
  Check((MaxW >= 32) and (MaxH >= 32),
    'tiny render targets keep a safe minimum size');

  Writeln(Format('Viewer Zoom Core Tests Found: %d; Passed: %d', [CheckCount, CheckCount]));
end;

end.
