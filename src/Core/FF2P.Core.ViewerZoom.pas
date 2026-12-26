unit FF2P.Core.ViewerZoom;

interface

type
  TViewerZoomLimits = record
    MinFactor, MaxFactor, StepFactor: Single;
  end;

function TextZoomLimits: TViewerZoomLimits;
function ImageZoomLimits: TViewerZoomLimits;
function WheelNotches(AWheelDelta: Integer): Integer;
function NextZoom(const ALimits: TViewerZoomLimits; ACurrent: Single;
  AWheelDelta: Integer): Single;
function TextFontSizeForZoom(AZoom: Single): Single;
procedure ImageFitSize(AViewportWidth, AViewportHeight, AImageWidth,
  AImageHeight, AZoom: Single; out AWidth, AHeight: Single);
procedure PdfRenderTarget(AViewportWidth, AViewportHeight, AZoom: Single;
  out AWidth, AHeight: Integer);
procedure LimitImageRenderSize(var AWidth, AHeight: Integer);

implementation

uses
  System.Math;

const
  BaseTextFontSize = 11.0;
  MinTextFontSize = 6.5;
  MaxTextFontSize = 40.0;
  MaxRenderSide = 4096;
  MaxRenderPixels = 12000000;

function TextZoomLimits: TViewerZoomLimits;
begin
  Result.MinFactor := 0.6;
  Result.MaxFactor := 2.6;
  Result.StepFactor := 1.12;
end;

function ImageZoomLimits: TViewerZoomLimits;
begin
  Result.MinFactor := 0.25;
  Result.MaxFactor := 6.0;
  Result.StepFactor := 1.2;
end;

function WheelNotches(AWheelDelta: Integer): Integer;
begin
  Result := AWheelDelta div 120;
  if (Result = 0) and (AWheelDelta <> 0) then
  begin
    if AWheelDelta > 0 then
      Result := 1
    else
      Result := -1;
  end;
end;

function NextZoom(const ALimits: TViewerZoomLimits; ACurrent: Single;
  AWheelDelta: Integer): Single;
var
  Notches: Integer;
begin
  Notches := WheelNotches(AWheelDelta);
  if Notches = 0 then
    Exit(ACurrent);
  Result := EnsureRange(ACurrent * Power(ALimits.StepFactor, Notches),
    ALimits.MinFactor, ALimits.MaxFactor);
end;

function TextFontSizeForZoom(AZoom: Single): Single;
begin
  Result := EnsureRange(BaseTextFontSize * AZoom, MinTextFontSize,
    MaxTextFontSize);
end;

procedure ImageFitSize(AViewportWidth, AViewportHeight, AImageWidth,
  AImageHeight, AZoom: Single; out AWidth, AHeight: Single);
var
  Fit: Single;
begin
  AWidth := 0;
  AHeight := 0;
  if (AImageWidth <= 0) or (AImageHeight <= 0) or
    (AViewportWidth <= 0) or (AViewportHeight <= 0) then
    Exit;
  Fit := Min(AViewportWidth / AImageWidth, AViewportHeight / AImageHeight);
  AWidth := AImageWidth * Fit * AZoom;
  AHeight := AImageHeight * Fit * AZoom;
end;

procedure LimitImageRenderSize(var AWidth, AHeight: Integer);
var
  Scale: Single;
begin
  if AWidth < 32 then
    AWidth := 32;
  if AHeight < 32 then
    AHeight := 32;
  if (AWidth > MaxRenderSide) or (AHeight > MaxRenderSide) then
  begin
    Scale := Min(MaxRenderSide / AWidth, MaxRenderSide / AHeight);
    AWidth := Max(32, Round(AWidth * Scale));
    AHeight := Max(32, Round(AHeight * Scale));
  end;
  if Int64(AWidth) * AHeight > MaxRenderPixels then
  begin
    Scale := Sqrt(MaxRenderPixels / (Int64(AWidth) * AHeight));
    AWidth := Max(32, Round(AWidth * Scale));
    AHeight := Max(32, Round(AHeight * Scale));
  end;
end;

procedure PdfRenderTarget(AViewportWidth, AViewportHeight, AZoom: Single;
  out AWidth, AHeight: Integer);
var
  W, H: Single;
begin
  W := AViewportWidth * AZoom;
  H := AViewportHeight * AZoom;
  if W < 32 then
    W := 32;
  if H < 32 then
    H := 32;
  AWidth := Round(W);
  AHeight := Round(H);
  LimitImageRenderSize(AWidth, AHeight);
end;

end.
