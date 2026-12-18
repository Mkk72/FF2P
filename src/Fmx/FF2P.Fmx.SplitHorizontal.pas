unit FF2P.Fmx.SplitHorizontal;

interface

uses
  System.Classes,
  System.UITypes,
  FMX.Types,
  FMX.Controls,
  FMX.Forms,
  FMX.Layouts,
  FMX.StdCtrls,
  FMX.Objects,
  FF2P.Presentation.SplitRatio;

type
  TSplitHorizontalFrame = class(TFrame, ISplitRatioView)
    FirstSlot: TLayout;
    Divider: TSplitter;
    DividerLine: TRectangle;
    SecondSlot: TLayout;
    procedure SplitResize(Sender: TObject);
    procedure DividerMouseUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Single);
    procedure DividerDblClick(Sender: TObject);
  private
    FPresenter: TSplitRatioPresenter;
    procedure ShowFirstWidth(AWidth: Single);
  public
    destructor Destroy; override;
    procedure ConfigureRatio(AStore: ISplitRatioStore; ASkinId, ASplitId: string);
    procedure SetRatio(ARatio: Integer);
  end;

implementation

{$R *.fmx}

destructor TSplitHorizontalFrame.Destroy;
begin
  FPresenter.Free;
  FPresenter := nil;
  inherited;
end;

procedure TSplitHorizontalFrame.ConfigureRatio(AStore: ISplitRatioStore;
  ASkinId, ASplitId: string);
begin
  FPresenter := TSplitRatioPresenter.Create(Self, AStore, ASkinId, ASplitId);
  SplitResize(Self);
end;

procedure TSplitHorizontalFrame.SetRatio(ARatio: Integer);
begin
  if Assigned(FPresenter) then
  begin
    FPresenter.SetRatio(ARatio);
    SplitResize(Self);
  end;
end;

procedure TSplitHorizontalFrame.ShowFirstWidth(AWidth: Single);
begin
  FirstSlot.Width := AWidth;
end;

procedure TSplitHorizontalFrame.SplitResize(Sender: TObject);
begin
  if Assigned(FPresenter) then
    FPresenter.Resize(Width, Divider.Width, Divider.MinSize);
end;

procedure TSplitHorizontalFrame.DividerMouseUp(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Single);
begin
  if Assigned(FPresenter) and (Button = TMouseButton.mbLeft) then
    FPresenter.FinishDrag(Width, Divider.Width, Divider.MinSize, FirstSlot.Width);
end;

procedure TSplitHorizontalFrame.DividerDblClick(Sender: TObject);
begin
  if Assigned(FPresenter) then
    FPresenter.Reset(Width, Divider.Width, Divider.MinSize);
end;

end.
