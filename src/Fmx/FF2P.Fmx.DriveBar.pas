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
  FMX.Menus,
  FMX.TextLayout,
  FF2P.Core.FilePorts,
  FF2P.Core.Operations,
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
    DriveMenu: TPopupMenu;
    MenuDisconnectDrive: TMenuItem;
    MenuDiskManagement: TMenuItem;
    procedure DriveClick(Sender: TObject);
    procedure DriveMouseDown(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Single);
    procedure DriveMenuClick(Sender: TObject);
    procedure RefreshClick(Sender: TObject);
    procedure ScrollResized(Sender: TObject);
    procedure StripReserveChanged(AReserve: Single);
  private
    FPresenter: TDriveBarPresenter;
    FScroll: THorizontalStripScroll;
    FHeightChanged: TProc<Single>;
    FButtons: TObjectList<TDriveButtonFrame>;
    FDriveItems: TArray<TDriveItem>;
    FMenuDriveIndex: Integer;
    FSelectedDriveIndex: Integer;
    FPaddingTop, FPaddingBottom: Integer;
    FLanguage: IUiLanguage;
  public
    destructor Destroy; override;
    procedure Attach(APresenter: TDriveBarPresenter; APaddingTop, APaddingBottom: Integer);
    procedure BindStripHeight(const AChanged: TProc<Single>);
    procedure ShowDrives(const AItems: TArray<TDriveItem>); overload;
    procedure ShowDrives(const ATitles: TArray<string>); overload;
    procedure ShowSelectedDrive(const APath: string);
    procedure ShowDriveStatus(const AMessage: string);
    procedure ApplyLanguage(const ALanguage: IUiLanguage);
    property SelectedDriveIndex: Integer read FSelectedDriveIndex;
  end;

  TDriveBarFactory = class(TInterfacedObject, IFrameFactory)
  private
    FReader: IVolumeReader;
    FPaddingTop, FPaddingBottom: Integer;
    FOpenLocation: TSkinOpenLocation;
    FLanguage: IUiLanguage;
    FPathProvider: TDrivePathProvider;
    FAdditionalDrives: TDriveItemProvider;
  public
    constructor Create(const AReader: IVolumeReader; const AOpenLocation: TSkinOpenLocation;
      APaddingTop, APaddingBottom: Integer; const ALanguage: IUiLanguage;
      const APathProvider: TDrivePathProvider = nil;
      const AAdditionalDrives: TDriveItemProvider = nil);
    function MakeFrame(const ASpec: TFrameSpec): TFrameInstance;
  end;

var
  DriveIconsVisible: Boolean;
  NetworkIconsVisible: Boolean;

implementation

{$R *.fmx}

uses
  FF2P.Windows.NetworkDrives;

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
  FDriveItems := AItems;
  FSelectedDriveIndex := -1;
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
        Button.ChooseDrive.OnMouseDown := DriveMouseDown;
        Button.DriveCaption.Text := AItems[Index].Title;
        if DriveIconsVisible then
        begin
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
        end;
        if not DriveIconsVisible then
          HasIcon := False;
        if AItems[Index].IsNetwork and not NetworkIconsVisible then
          HasIcon := False;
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

procedure TDriveBarFrame.ShowSelectedDrive(const APath: string);
var
  Index: Integer;
begin
  FSelectedDriveIndex := -1;
  for Index := 0 to FButtons.Count - 1 do
  begin
    if (Index <= High(FDriveItems)) and DrivePathMatches(FDriveItems[Index].Path, APath) then
    begin
      FSelectedDriveIndex := Index;
      FButtons[Index].ChooseDrive.IsPressed := True;
      FButtons[Index].DriveCaption.TextSettings.Font.Style :=
        FButtons[Index].DriveCaption.TextSettings.Font.Style + [TFontStyle.fsBold];
    end
    else
    begin
      FButtons[Index].ChooseDrive.IsPressed := False;
      FButtons[Index].DriveCaption.TextSettings.Font.Style :=
        FButtons[Index].DriveCaption.TextSettings.Font.Style - [TFontStyle.fsBold];
    end;
  end;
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
  FHeightChanged := AChanged;
  FScroll.BindHeight(StripReserveChanged);
end;

procedure TDriveBarFrame.StripReserveChanged(AReserve: Single);
begin
  if Assigned(FHeightChanged) then
    FHeightChanged(AReserve);
  if Assigned(Parent) and (Parent is TControl) then
  begin
    if Abs(Height - TControl(Parent).Height) > 0.5 then
      Height := TControl(Parent).Height;
    if Assigned(DriveScroll) and
      (Abs(DriveScroll.Height - Height) > 0.5) then
      DriveScroll.Height := Height;
  end;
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
  if Assigned(MenuDisconnectDrive) then
    MenuDisconnectDrive.Text := UiText(ALanguage, 'network.disconnect', 'Disconnect');
  if Assigned(MenuDiskManagement) then
    MenuDiskManagement.Text := UiText(ALanguage, 'network.disk_management',
      'Disk management');
end;

procedure TDriveBarFrame.DriveClick(Sender: TObject);
begin
  FPresenter.OpenDrive(TControl(Sender).Tag);
end;

procedure TDriveBarFrame.DriveMouseDown(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Single);
var
  ScreenPoint: TPointF;
  RemoteName: string;
begin
  if Button <> TMouseButton.mbRight then
    Exit;
  if not Assigned(DriveMenu) then
    Exit;
  FMenuDriveIndex := TControl(Sender).Tag;
  if (FMenuDriveIndex < 0) or (FMenuDriveIndex >= Length(FDriveItems)) then
    Exit;
  MenuDisconnectDrive.Visible := NetworkDriveRemote(
    FDriveItems[FMenuDriveIndex].Path, RemoteName);
  MenuDiskManagement.Visible := True;
  ScreenPoint := TControl(Sender).LocalToScreen(PointF(X, Y));
  DriveMenu.Popup(Round(ScreenPoint.X), Round(ScreenPoint.Y));
end;

procedure TDriveBarFrame.DriveMenuClick(Sender: TObject);
var
  Outcome: TOperationOutcome;
begin
  if (FMenuDriveIndex < 0) or (FMenuDriveIndex >= Length(FDriveItems)) then
    Exit;
  if Sender = MenuDisconnectDrive then
  begin
    Outcome := DisconnectNetworkDrive(FDriveItems[FMenuDriveIndex].Path, True);
    if Outcome.Status = osSucceeded then
    begin
      FPresenter.Refresh;
      RefreshDriveBars;
    end
    else
      ShowDriveStatus(Outcome.MessageText);
    Exit;
  end;
  if Sender = MenuDiskManagement then
  begin
    Outcome := OpenDiskManagement;
    if Outcome.Status <> osSucceeded then
      ShowDriveStatus(Outcome.MessageText);
  end;
end;

procedure TDriveBarFrame.RefreshClick(Sender: TObject);
begin
  FPresenter.Refresh;
end;

constructor TDriveBarFactory.Create(const AReader: IVolumeReader; const AOpenLocation: TSkinOpenLocation;
      APaddingTop, APaddingBottom: Integer; const ALanguage: IUiLanguage;
      const APathProvider: TDrivePathProvider;
      const AAdditionalDrives: TDriveItemProvider);
begin
  inherited Create;
  FReader := AReader;
  FPaddingTop := APaddingTop;
  FPaddingBottom := APaddingBottom;
  FOpenLocation := AOpenLocation;
  FLanguage := ALanguage;
  FPathProvider := APathProvider;
  FAdditionalDrives := AAdditionalDrives;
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
    View.Attach(TDriveBarPresenter.Create(ASpec.Id, View, FReader, FOpenLocation,
      FPathProvider, FAdditionalDrives),
      FPaddingTop, FPaddingBottom);
    ApplyFontToControlTree(View, GetCurrentUiFonts.Drives);
    Result.View := View;
    Result.BindStripHeight := View.BindStripHeight;
  except
    View.Free;
    raise;
  end;
end;

initialization
  DriveIconsVisible := True;
  NetworkIconsVisible := True;
end.
