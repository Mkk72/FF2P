unit FF2P.Fmx.BookmarkDrag;

interface

uses
  System.Classes,
  System.Math,
  System.Types,
  System.Rtti,
  System.UITypes,
  FMX.Controls,
  System.TypInfo,
  FMX.Types,
  FMX.Forms,
  FMX.Platform,
  FMX.Graphics,
  FF2P.Presentation.Bookmarks,
  FF2P.Fmx.FileDrag;

type
  TBookmarkDrop = record
    Path: string;
    LinkId: string;
    Alias, Caption: string;
    Group: Boolean;
  end;

  TBookmarkDragStarter = reference to procedure(const APath: string; ASource: TControl;
    const ACaption: string; AGroup: Boolean);

  TFileBookmarkDrag = class
  private
    FSource: TControl;
    FStart: TBookmarkDragStarter;
    FGesture: TBookmarkDragGesture;
    FPending: TBookmarkDrop;
    FCaption: string;
    FGroup: Boolean;
    procedure BeginPending;
  public
    constructor Create(ASource: TControl; const AStart: TBookmarkDragStarter);
    destructor Destroy; override;
    procedure Arm(const APath, ACaption: string; AGroup: Boolean; X, Y: Single);
    procedure Move(X, Y: Single);
    procedure Cancel;
  end;

  TBookmarkLinkDrag = class
  private
    FGesture: TBookmarkDragGesture;
    FSource: TControl;
    FPendingId: string;
    FOnContext: TMouseEvent;
    procedure MouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Single);
    procedure MouseMove(Sender: TObject; Shift: TShiftState; X, Y: Single);
    procedure BeginPending;
  public
    constructor Create(ASource: TControl);
    destructor Destroy; override;
    procedure AttachRow(ARow: TControl; const AId: string);
    property OnContext: TMouseEvent read FOnContext write FOnContext;
  end;

procedure StartBookmarkDrag(const APath: string; ASource: TControl;
  const ACaption: string = ''; AGroup: Boolean = False);
procedure StartLinkDrag(const ALinkId: string; ASource: TControl);
function TryBookmarkDrag(const AData: TDragObject; out ADrop: TBookmarkDrop): Boolean;
function BookmarkDragData(const APath: string; ASource: TObject;
  const ALinkId: string = ''): TDragObject;

implementation

const
  DragMarker = 'FF2P bookmark folder';

var
  ActiveDrop: TBookmarkDrop;

constructor TFileBookmarkDrag.Create(ASource: TControl; const AStart: TBookmarkDragStarter);
begin
  inherited Create;
  FSource := ASource;
  FStart := AStart;
end;

destructor TFileBookmarkDrag.Destroy;
begin
  Cancel;
  inherited;
end;

procedure TFileBookmarkDrag.Arm(const APath, ACaption: string; AGroup: Boolean; X, Y: Single);
begin
  Cancel;
  FGesture.Arm(APath, X, Y);
  FCaption := ACaption;
  FGroup := AGroup;
end;

procedure TFileBookmarkDrag.Move(X, Y: Single);
var
  Path: string;
begin
  Path := FGesture.Take(X, Y);
  if Path = '' then
    Exit;
  FPending.Path := Path;
  FPending.Caption := FCaption;
  FPending.Group := FGroup;
  TThread.ForceQueue(nil, BeginPending);
end;

procedure TFileBookmarkDrag.Cancel;
begin
  FGesture.Arm('', 0, 0);
  if FPending.Path <> '' then
  begin
    TThread.RemoveQueuedEvents(nil, BeginPending);
    FPending := Default(TBookmarkDrop);
  end;
end;

procedure TFileBookmarkDrag.BeginPending;
var
  Drop: TBookmarkDrop;
begin
  Drop := FPending;
  FPending := Default(TBookmarkDrop);
  FStart(Drop.Path, FSource, Drop.Caption, Drop.Group);
end;

constructor TBookmarkLinkDrag.Create(ASource: TControl);
begin
  inherited Create;
  FSource := ASource;
end;

destructor TBookmarkLinkDrag.Destroy;
begin
  TThread.RemoveQueuedEvents(nil, BeginPending);
  inherited;
end;

procedure TBookmarkLinkDrag.AttachRow(ARow: TControl; const AId: string);
begin
  ARow.TagString := AId;
  ARow.AutoCapture := True;
  ARow.OnMouseDown := MouseDown;
  ARow.OnMouseMove := MouseMove;
end;

procedure TBookmarkLinkDrag.MouseDown(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Single);
begin
  FGesture.Arm('', X, Y);
  if Button = TMouseButton.mbLeft then
    FGesture.Arm(TControl(Sender).TagString, X, Y)
  else if (Button = TMouseButton.mbRight) and Assigned(FOnContext) then
    FOnContext(Sender, Button, Shift, X, Y);
end;

procedure TBookmarkLinkDrag.MouseMove(Sender: TObject; Shift: TShiftState; X, Y: Single);
var
  LinkId: string;
begin
  if not (ssLeft in Shift) then
  begin
    FGesture.Arm('', X, Y);
    Exit;
  end;
  LinkId := FGesture.Take(X, Y);
  if (LinkId = '') or (FPendingId <> '') then
    Exit;
  FPendingId := LinkId;
  // A successful drop can rebuild the rows. Leave the item's mouse handler first.
  TThread.ForceQueue(nil, BeginPending);
end;

procedure TBookmarkLinkDrag.BeginPending;
var
  LinkId: string;
begin
  LinkId := FPendingId;
  FPendingId := '';
  StartLinkDrag(LinkId, FSource);
end;

procedure PaintDragCaption(ABitmap: TBitmap; const ACaption: string);
const
  Padding = 6;
  Height = 26;
  MaxWidth = 480;
var
  Width: Integer;
  Bounds: TRectF;
begin
  if ACaption = '' then
    Exit;
  if not ABitmap.Canvas.BeginScene then
    Exit;
  try
    ABitmap.Canvas.Font.Size := 13;
    Width := Min(MaxWidth, Ceil(ABitmap.Canvas.TextWidth(ACaption)) + 2 * Padding);
  finally
    ABitmap.Canvas.EndScene;
  end;
  ABitmap.SetSize(Width, Height);
  ABitmap.Clear(0);
  if not ABitmap.Canvas.BeginScene then
    Exit;
  try
    ABitmap.Canvas.Fill.Color := $B0D8EBFF;
    ABitmap.Canvas.FillRect(RectF(0, 0, Width, Height), 4, 4, AllCorners, 1);
    ABitmap.Canvas.Font.Size := 13;
    ABitmap.Canvas.Fill.Color := $CD172536;
    Bounds := RectF(Padding, 0, Width - Padding, Height);
    ABitmap.Canvas.FillText(Bounds, ACaption, False, 1, [], TTextAlign.Leading, TTextAlign.Center);
  finally
    ABitmap.Canvas.EndScene;
  end;
end;

procedure StartDrag(const ADrop: TBookmarkDrop; ASource: TControl);
var
  Service: IFMXDragDropService;
  SourceForm: TCommonCustomForm;
  Data: TDragObject;
  Preview: TBitmap;
begin
  if ((ADrop.Path = '') and (ADrop.LinkId = '')) or ((ActiveDrop.Path <> '') or
    (ActiveDrop.LinkId <> '')) or not Assigned(ASource.Root) or
    not (ASource.Root.GetObject is TCommonCustomForm) or
    not TPlatformServices.Current.SupportsPlatformService(IFMXDragDropService, Service) then
    Exit;
  SourceForm := TCommonCustomForm(ASource.Root.GetObject);
  Data := Default(TDragObject);
  Data.Source := ASource;
  Data.Data := DragMarker;
  Preview := TBitmap.Create(1, 1);
  try
    Preview.Clear(0);
    PaintDragCaption(Preview, ADrop.Caption);
    ActiveDrop := ADrop;
    SourceForm.ReleaseCapture;
    Service.BeginDragDrop(SourceForm, Data, Preview);
  finally
    ActiveDrop := Default(TBookmarkDrop);
    FinishFileDrag;
    Preview.Free;
  end;
end;

procedure StartBookmarkDrag(const APath: string; ASource: TControl;
  const ACaption: string; AGroup: Boolean);
var
  Drop: TBookmarkDrop;
begin
  Drop := Default(TBookmarkDrop);
  Drop.Path := APath;
  Drop.Alias := BookmarkDragAlias(APath);
  Drop.Caption := ACaption;
  Drop.Group := AGroup;
  StartDrag(Drop, ASource);
end;

procedure StartLinkDrag(const ALinkId: string; ASource: TControl);
var
  Drop: TBookmarkDrop;
begin
  Drop := Default(TBookmarkDrop);
  Drop.LinkId := ALinkId;
  StartDrag(Drop, ASource);
end;

function BookmarkDragData(const APath: string; ASource: TObject;
  const ALinkId: string): TDragObject;
var
  Payload: TBookmarkDrop;
begin
  Payload := Default(TBookmarkDrop);
  Payload.Path := APath;
  Payload.LinkId := ALinkId;
  Result := Default(TDragObject);
  Result.Source := ASource;
  Result.Data := TValue.From<TBookmarkDrop>(Payload);
end;

function TryBookmarkDrag(const AData: TDragObject; out ADrop: TBookmarkDrop): Boolean;
begin
  ADrop := Default(TBookmarkDrop);
  if AData.Data.TypeInfo = TypeInfo(TBookmarkDrop) then
    AData.Data.TryAsType<TBookmarkDrop>(ADrop)
  else if AData.Data.IsEmpty or
    ((AData.Data.Kind = tkUString) and (AData.Data.AsString = DragMarker)) then
    ADrop := ActiveDrop;
  Result := (ADrop.Path <> '') or (ADrop.LinkId <> '');
end;

end.
