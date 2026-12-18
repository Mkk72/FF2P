unit FF2P.Fmx.DriveBar;

interface

uses
  System.Classes,
  System.Math,
  System.SysUtils,
  System.Types,
  System.UITypes,
  System.Generics.Collections,
  FMX.Types,
  FMX.Graphics,
  FMX.Controls,
  FMX.Forms,
  FMX.StdCtrls,
  FMX.Layouts,
  FMX.TextLayout,
  FF2P.Core.FilePorts,
  FF2P.Presentation.Drives,
  FF2P.Presentation.Language,
  FF2P.Presentation.Skin,
  FF2P.Fmx.FrameHost,
  FF2P.Fmx.AppFonts,
  FF2P.Fmx.DriveButton,
  FF2P.Fmx.ToolbarIcons,
  FF2P.Fmx.StripScroll;

type
  TDriveBarFrame = class(TFrame, IDriveBarView)
    DriveScroll: THorzScrollBox;
    DriveButtons: TFlowLayout;
    RefreshSlot, RefreshRow: TLayout;
    RefreshButton: TButton;
    StatusText: TLabel;
    procedure DriveClick(Sender: TObject);
    procedure RefreshClick(Sender: TObject);
    procedure ScrollResized(Sender: TObject);
  private
    FPresenter: TDriveBarPresenter;
    FScroll: THorizontalStripScroll;
    FButtons: TObjectList<TDriveButtonFrame>;
    FPaddingTop, FPaddingBottom: Integer;
    FLanguage: IUiLanguage;
  public
    destructor Destroy; override;
    procedure Attach(APresenter: TDriveBarPresenter; APaddingTop, APaddingBottom: Integer);
    procedure BindStripHeight(const AChanged: TProc<Single>);
    procedure ShowDrives(const AItems: TArray<TDriveItem>); overload;
    procedure ShowDrives(const ATitles: TArray<string>); overload;
    procedure ShowDriveStatus(const AMessage: string);
    procedure ApplyLanguage(const ALanguage: IUiLanguage);
  end;

  TDriveBarFactory = class(TInterfacedObject, IFrameFactory)
  private
    FReader: IVolumeReader;
    FPaddingTop, FPaddingBottom: Integer;
    FOpenLocation: TSkinOpenLocation;
    FLanguage: IUiLanguage;
  public
    constructor Create(const AReader: IVolumeReader; const AOpenLocation: TSkinOpenLocation;
      APaddingTop, APaddingBottom: Integer; const ALanguage: IUiLanguage);
    function MakeFrame(const ASpec: TFrameSpec): TFrameInstance;
  end;

implementation

{$R *.fmx}

procedure MarkUsbIcon(ABitmap: TBitmap);
var
  Width, Height: Single;
  Badge: TRectF;
begin
  if not Assigned(ABitmap) or (ABitmap.Width <= 0) or (ABitmap.Height <= 0) then
    Exit;
  Width := ABitmap.Width;
  Height := ABitmap.Height;
  if not ABitmap.Canvas.BeginScene then
    Exit;
  try
    Badge := RectF(Width * 0.45, Height * 0.6, Width, Height);
    ABitmap.Canvas.Fill.Color := TAlphaColorRec.Dodgerblue;
    ABitmap.Canvas.FillRect(Badge, 1, 1, AllCorners, 1);
    ABitmap.Canvas.Fill.Color := TAlphaColorRec.White;
    ABitmap.Canvas.Font.Size := Max(6, Round(Height * 0.3));
    ABitmap.Canvas.FillText(Badge, 'USB', False, 1, [], TTextAlign.Center, TTextAlign.Center);
  finally
    ABitmap.Canvas.EndScene;
  end;
end;

destructor TDriveBarFrame.Destroy;
begin
  FreeAndNil(FScroll);
  FButtons.Free;
  FPresenter.Free;
  inherited;
end;

procedure TDriveBarFrame.Attach(APresenter: TDriveBarPresenter; APaddingTop, APaddingBottom: Integer);
begin
  FPresenter := APresenter;
  FPaddingTop := APaddingTop;
  FPaddingBottom := APaddingBottom;
  RefreshButton.Margins.Top := APaddingTop;
  RefreshButton.Margins.Bottom := APaddingBottom;
  FButtons := TObjectList<TDriveButtonFrame>.Create;
  FScroll := THorizontalStripScroll.Create(DriveScroll, DriveButtons);
  FPresenter.Refresh;
end;

procedure TDriveBarFrame.ShowDrives(const AItems: TArray<TDriveItem>);
const
  DriveLabelPadding = 4;
  DriveIconWidth = 16;
  DriveIconGap = 2;
  DriveMaxButtonWidth = 140;
var
  Index: Integer;
  Button: TDriveButtonFrame;
  Metric: TTextLayout;
  Widths: TArray<Single>;
  IconSource: string;
  HasIcon: Boolean;
begin
  Widths := nil;
  DriveButtons.BeginUpdate;
  try
    FButtons.Clear;
    Metric := TTextLayoutManager.DefaultTextLayout.Create;
    try
      Metric.WordWrap := False;
      for Index := 0 to High(AItems) do
      begin
        Button := TDriveButtonFrame.Create(nil);
        FButtons.Add(Button);
        Button.ChooseDrive.Margins.Top := FPaddingTop;
        Button.ChooseDrive.Margins.Bottom := FPaddingBottom;
        Button.ChooseDrive.Tag := Index;
        Button.ChooseDrive.OnClick := DriveClick;
        Button.DriveCaption.Text := AItems[Index].Title;
        if AItems[Index].IconStock <> 0 then
          HasIcon := LoadStockIcon(AItems[Index].IconStock, Button.DriveIcon.Bitmap)
        else
        begin
          if AItems[Index].IconPath <> '' then
            IconSource := AItems[Index].IconPath
          else
            IconSource := AItems[Index].Path;
          HasIcon := (IconSource <> '') and LoadDriveIcon(IconSource, Button.DriveIcon.Bitmap);
        end;
        if HasIcon and (AItems[Index].IconStock = 7) then
          MarkUsbIcon(Button.DriveIcon.Bitmap);
        Button.DriveIcon.Visible := HasIcon;
        Button.Parent := DriveButtons;
        Metric.Font.Assign(Button.DriveCaption.TextSettings.Font);
        Metric.Text := AItems[Index].Title;
        if HasIcon then
          Button.Width := Min(DriveButtonWidth(Metric.TextWidth, DriveLabelPadding, 0) +
            DriveIconWidth + DriveIconGap, Single(DriveMaxButtonWidth))
        else
          Button.Width := Min(DriveButtonWidth(Metric.TextWidth, DriveLabelPadding, 0),
            Single(DriveMaxButtonWidth));
        Widths := Widths + [Button.Width];
      end;
    finally
      Metric.Free;
    end;
    DriveButtons.Width := DriveButtonsSpan(Widths);
  finally
    DriveButtons.EndUpdate;
  end;
  FScroll.Refresh;
end;

procedure TDriveBarFrame.ShowDrives(const ATitles: TArray<string>);
var
  Items: TArray<TDriveItem>;
  Index: Integer;
begin
  SetLength(Items, Length(ATitles));
  for Index := 0 to High(ATitles) do
  begin
    Items[Index].Path := '';
    Items[Index].IconPath := '';
    Items[Index].Title := ATitles[Index];
  end;
  ShowDrives(Items);
end;

procedure TDriveBarFrame.BindStripHeight(const AChanged: TProc<Single>);
begin
  FScroll.BindHeight(AChanged);
end;

procedure TDriveBarFrame.ScrollResized(Sender: TObject);
begin
  if Assigned(FScroll) then
    FScroll.Refresh;
end;

procedure TDriveBarFrame.ShowDriveStatus(const AMessage: string);
begin
  StatusText.Text := AMessage;
  StatusText.Visible := AMessage <> '';
end;

procedure TDriveBarFrame.ApplyLanguage(const ALanguage: IUiLanguage);
begin
  FLanguage := ALanguage;
  RefreshButton.Text := UiText(ALanguage, 'panel.refresh', 'Refresh');
end;

procedure TDriveBarFrame.DriveClick(Sender: TObject);
begin
  FPresenter.OpenDrive(TButton(Sender).Tag);
end;

procedure TDriveBarFrame.RefreshClick(Sender: TObject);
begin
  FPresenter.Refresh;
end;

constructor TDriveBarFactory.Create(const AReader: IVolumeReader; const AOpenLocation: TSkinOpenLocation;
      APaddingTop, APaddingBottom: Integer; const ALanguage: IUiLanguage);
begin
  inherited Create;
  FReader := AReader;
  FPaddingTop := APaddingTop;
  FPaddingBottom := APaddingBottom;
  FOpenLocation := AOpenLocation;
  FLanguage := ALanguage;
end;

function TDriveBarFactory.MakeFrame(const ASpec: TFrameSpec): TFrameInstance;
var
  View: TDriveBarFrame;
begin
  Result := Default(TFrameInstance);
  View := TDriveBarFrame.Create(nil);
  try
    View.ApplyLanguage(FLanguage);
    View.TagString := ASpec.Id;
    View.Attach(TDriveBarPresenter.Create(ASpec.Id, View, FReader, FOpenLocation),
      FPaddingTop, FPaddingBottom);
    ApplyFontToControlTree(View, GetCurrentUiFonts.Drives);
    Result.View := View;
    Result.BindStripHeight := View.BindStripHeight;
  except
    View.Free;
    raise;
  end;
end;

end.
