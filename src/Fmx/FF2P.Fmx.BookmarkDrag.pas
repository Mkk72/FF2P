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
  System.SysUtils,
  FF2P.Presentation.FileDrag,
  FF2P.Fmx.FileDrag;

type
  TBookmarkDrop = record
    Path: string;
    LinkId: string;
    Alias, Caption: string;
    Group: Boolean;
    FromFiles: Boolean;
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

procedure StartLinkDrag(const ALinkId: string; ASource: TControl);
function TryBookmarkDrag(const AData: TDragObject; out ADrop: TBookmarkDrop): Boolean;
function BookmarkDragData(const APath: string; ASource: TObject;
  const ALinkId: string = ''): TDragObject;
function BookmarkDropOperation(const ADrop: TBookmarkDrop): TDragOperation;

implementation

const
  DragMarker = 'FF2P bookmark folder';

var
  ActiveDrop: TBookmarkDrop;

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
    Preview.Free;
  end;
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

function BookmarkDropOperation(const ADrop: TBookmarkDrop): TDragOperation;
begin
  if ADrop.LinkId <> '' then
    Result := TDragOperation.Move
  else if ADrop.FromFiles then
    // OLE discards an answer the file drag does not offer; copy is always offered.
    Result := TDragOperation.Copy
  else
    Result := TDragOperation.Link;
end;

function TryBookmarkDrag(const AData: TDragObject; out ADrop: TBookmarkDrop): Boolean;
var
  Request: TFileDragRequest;
begin
  ADrop := Default(TBookmarkDrop);
  if AData.Data.TypeInfo = TypeInfo(TBookmarkDrop) then
    AData.Data.TryAsType<TBookmarkDrop>(ADrop)
  else if AData.Data.IsEmpty or
    ((AData.Data.Kind = tkUString) and (AData.Data.AsString = DragMarker)) then
    ADrop := ActiveDrop;
  if (ADrop.Path = '') and (ADrop.LinkId = '') and TryFileDrag(AData, Request) and
    (Request.SourcePanelId <> '') and not Request.RightButton then
  begin
    ADrop.FromFiles := True;
    ADrop.Group := Length(Request.Sources) > 1;
    ADrop.Path := Request.Folder;
    if ADrop.Path <> '' then
    begin
      ADrop.Path := IncludeTrailingPathDelimiter(ADrop.Path);
      ADrop.Alias := BookmarkDragAlias(ADrop.Path);
    end;
  end;
  Result := (ADrop.Path <> '') or (ADrop.LinkId <> '');
end;

end.
