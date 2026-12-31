unit FF2P.Presentation.WindowPlacement;

interface

uses
  System.Types;

type
  TFormPlacement = record
    Left, Top, Width, Height: Integer;
    Maximized: Boolean;
    function Known: Boolean;
    function Bounds: TRect;
  end;

{ Keeps the window on one of the screens and moves it aside when another window
  already stands on the same place. The first screen is used when the remembered
  one is gone. }
function FitPlacement(const APlacement: TFormPlacement; const AWorkAreas: TArray<TRect>;
  const AOccupied: TArray<TPoint>): TFormPlacement;

implementation

uses
  System.Math;

const
  MinimumWidth = 480;
  MinimumHeight = 320;
  CascadeStep = 28;

function TFormPlacement.Known: Boolean;
begin
  Result := (Width > 0) and (Height > 0);
end;

function TFormPlacement.Bounds: TRect;
begin
  Result := TRect.Create(TPoint.Create(Left, Top), Width, Height);
end;

function CommonArea(const AFirst, ASecond: TRect): Int64;
var
  Common: TRect;
begin
  Common := TRect.Intersect(AFirst, ASecond);
  Result := 0;
  if (Common.Width > 0) and (Common.Height > 0) then
    Result := Int64(Common.Width) * Common.Height;
end;

function BestArea(const ABounds: TRect; const AWorkAreas: TArray<TRect>): TRect;
var
  Area: TRect;
begin
  Result := AWorkAreas[0];
  for Area in AWorkAreas do
    if CommonArea(ABounds, Area) > CommonArea(ABounds, Result) then
      Result := Area;
end;

function IsOccupied(ALeft, ATop: Integer; const AOccupied: TArray<TPoint>): Boolean;
var
  Corner: TPoint;
begin
  for Corner in AOccupied do
    if (Abs(Corner.X - ALeft) < CascadeStep div 2) and (Abs(Corner.Y - ATop) < CascadeStep div 2) then
      Exit(True);
  Result := False;
end;

function FitPlacement(const APlacement: TFormPlacement; const AWorkAreas: TArray<TRect>;
  const AOccupied: TArray<TPoint>): TFormPlacement;
var
  Area: TRect;
  Attempt: Integer;
begin
  Result := APlacement;
  if not APlacement.Known or (Length(AWorkAreas) = 0) then
    Exit;
  Area := BestArea(APlacement.Bounds, AWorkAreas);
  Result.Width := Min(Max(APlacement.Width, MinimumWidth), Area.Width);
  Result.Height := Min(Max(APlacement.Height, MinimumHeight), Area.Height);
  Result.Left := EnsureRange(APlacement.Left, Area.Left, Area.Right - Result.Width);
  Result.Top := EnsureRange(APlacement.Top, Area.Top, Area.Bottom - Result.Height);
  for Attempt := 0 to High(AOccupied) do
  begin
    if not IsOccupied(Result.Left, Result.Top, AOccupied) then
      Break;
    Inc(Result.Left, CascadeStep);
    Inc(Result.Top, CascadeStep);
    // Start again from the corner instead of leaving the screen.
    if Result.Left + Result.Width > Area.Right then
      Result.Left := Area.Left;
    if Result.Top + Result.Height > Area.Bottom then
      Result.Top := Area.Top;
  end;
end;

end.
