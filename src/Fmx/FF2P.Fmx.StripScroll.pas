unit FF2P.Fmx.StripScroll;

interface

uses
  System.SysUtils,
  FMX.Controls,
  FMX.Layouts;

type
  THorizontalStripScroll = class
  private
    FViewport: THorzScrollBox;
    FContent: TControl;
    FHeightChanged: TProc<Single>;
  public
    constructor Create(AViewport: THorzScrollBox; AContent: TControl);
    procedure BindHeight(const AHeightChanged: TProc<Single>);
    procedure Refresh;
  end;

  THorizontalControlRow = class
  private
    FViewport: THorzScrollBox;
    FContent: TControl;
    FFixedControls: TArray<TControl>;
    FMinimumFieldWidth: Single;
    FScroll: THorizontalStripScroll;
    FUpdating: Boolean;
    procedure ResizeRow(AReserve: Single);
  public
    constructor Create(AViewport: THorzScrollBox; AContent: TControl;
      const AFixedControls: array of TControl; AMinimumFieldWidth: Single = 0);
    destructor Destroy; override;
    procedure Refresh;
  end;

implementation

uses
  FF2P.Presentation.Skin;

constructor THorizontalStripScroll.Create(AViewport: THorzScrollBox; AContent: TControl);
begin
  inherited Create;
  FViewport := AViewport;
  FContent := AContent;
end;

procedure THorizontalStripScroll.BindHeight(const AHeightChanged: TProc<Single>);
begin
  FHeightChanged := AHeightChanged;
  Refresh;
end;

procedure THorizontalStripScroll.Refresh;
var
  Reserve: Single;
begin
  Reserve := HorizontalScrollReserve(FViewport.Width, FContent.Width, FViewport.Tag);
  if FViewport.ShowScrollBars <> (Reserve > 0) then
    FViewport.ShowScrollBars := Reserve > 0;
  if Assigned(FHeightChanged) then
    FHeightChanged(Reserve);
end;

constructor THorizontalControlRow.Create(AViewport: THorzScrollBox; AContent: TControl;
  const AFixedControls: array of TControl; AMinimumFieldWidth: Single);
var
  Index: Integer;
begin
  inherited Create;
  FViewport := AViewport;
  FContent := AContent;
  FMinimumFieldWidth := AMinimumFieldWidth;
  SetLength(FFixedControls, Length(AFixedControls));
  for Index := 0 to High(AFixedControls) do
    FFixedControls[Index] := AFixedControls[Index];
  FScroll := THorizontalStripScroll.Create(FViewport, FContent);
  FScroll.BindHeight(ResizeRow);
end;

destructor THorizontalControlRow.Destroy;
begin
  FScroll.Free;
  inherited;
end;

procedure THorizontalControlRow.ResizeRow(AReserve: Single);
var
  Height: Single;
begin
  Height := AdjustStripHeight(FContent.Height, 0, AReserve);
  if FViewport.Height <> Height then
    FViewport.Height := Height;
end;

procedure THorizontalControlRow.Refresh;
var
  Control: TControl;
  Widths: TArray<Single>;
begin
  if FUpdating then
    Exit;
  FUpdating := True;
  try
    Widths := nil;
    for Control in FFixedControls do
      if Control.Visible then
        Widths := Widths + [Control.Width];
    FContent.Width := HorizontalRowWidth(FViewport.Width, FMinimumFieldWidth, Widths);
    FScroll.Refresh;
  finally
    FUpdating := False;
  end;
end;

end.
