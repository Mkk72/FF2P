unit FF2P.Presentation.SplitRatio;

interface

type
  ISplitRatioStore = interface
    function LoadRatio(const ASkinId, ASplitId: string): Integer;
    procedure SaveRatio(const ASkinId, ASplitId: string; ARatio: Integer);
  end;

  ISplitRatioView = interface
    procedure ShowFirstWidth(AWidth: Single);
  end;

  TSplitRatioPresenter = class
  private
    FView: ISplitRatioView;
    FStore: ISplitRatioStore;
    FSkinId, FSplitId: string;
    FRatio: Integer;
    FShownWidth: Single;
    procedure ChangeRatio(ARatio: Integer);
  public
    constructor Create(const AView: ISplitRatioView; const AStore: ISplitRatioStore;
      const ASkinId, ASplitId: string);
    procedure Resize(AWidth, ADividerWidth, AMinimumWidth: Single);
    procedure FinishDrag(AWidth, ADividerWidth, AMinimumWidth, AFirstWidth: Single);
    procedure Reset(AWidth, ADividerWidth, AMinimumWidth: Single);
    procedure SetRatio(ARatio: Integer);
  end;

implementation

uses
  System.Math;

const
  RatioScale = 1000;
  EqualRatio = RatioScale div 2;

constructor TSplitRatioPresenter.Create(const AView: ISplitRatioView; const AStore: ISplitRatioStore;
  const ASkinId, ASplitId: string);
var
  SavedRatio: Integer;
begin
  inherited Create;
  FView := AView;
  FStore := AStore;
  FSkinId := ASkinId;
  FSplitId := ASplitId;
  FRatio := EqualRatio;
  if FStore = nil then
    Exit;
  SavedRatio := FStore.LoadRatio(FSkinId, FSplitId);
  if (SavedRatio > 0) and (SavedRatio < RatioScale) then
    FRatio := SavedRatio;
end;

procedure TSplitRatioPresenter.Resize(AWidth, ADividerWidth, AMinimumWidth: Single);
var
  Available, Minimum: Integer;
begin
  Available := Max(0, Round(AWidth - ADividerWidth));
  Minimum := Min(Available div 2, Max(0, Round(AMinimumWidth)));
  FShownWidth := EnsureRange(Round(Available * (FRatio / RatioScale)), Minimum, Available - Minimum);
  FView.ShowFirstWidth(FShownWidth);
end;

procedure TSplitRatioPresenter.ChangeRatio(ARatio: Integer);
begin
  if ARatio = FRatio then
    Exit;
  if FStore <> nil then
    FStore.SaveRatio(FSkinId, FSplitId, ARatio);
  FRatio := ARatio;
end;

procedure TSplitRatioPresenter.FinishDrag(AWidth, ADividerWidth, AMinimumWidth, AFirstWidth: Single);
var
  Available: Single;
begin
  Available := AWidth - ADividerWidth;
  if (Available < 2) or SameValue(AFirstWidth, FShownWidth, 0.5) then
    Exit;
  if Available > 2 * AMinimumWidth then
    ChangeRatio(EnsureRange(Round(RatioScale * (AFirstWidth / Available)), 1, RatioScale - 1));
  Resize(AWidth, ADividerWidth, AMinimumWidth);
end;

procedure TSplitRatioPresenter.Reset(AWidth, ADividerWidth, AMinimumWidth: Single);
begin
  ChangeRatio(EqualRatio);
  Resize(AWidth, ADividerWidth, AMinimumWidth);
end;

procedure TSplitRatioPresenter.SetRatio(ARatio: Integer);
begin
  ChangeRatio(EnsureRange(ARatio, 1, RatioScale - 1));
end;

end.
