unit FF2P.Fmx.FileDrag;

interface

uses
  System.Classes,
  System.SysUtils,
  System.Types,
  System.Rtti,
  System.TypInfo,
  System.UITypes,
  System.Math,
  FMX.Types,
  FMX.Controls,
  FMX.Forms,
  FF2P.Core.FilePorts,
  FF2P.Windows.Paths,
  FF2P.Presentation.FileDrag;

type
  TFileDragPayload = record
    Sources: TArray<TFileLocation>;
    Kind: TFileDragKind;
    SourcePanelId: string;
    Folder: string;
    RightButton: Boolean;
  end;

  TFileDragStarter = reference to procedure(const ASources: TArray<TFileLocation>; AKind: TFileDragKind;
    ASource: TControl; const ASourcePanelId: string; ARightButton: Boolean);

  TFileTransferDrag = class
  private
    FOnStart: TFileDragStarter;
    FOnBegin: TProc;
    FArmed: Boolean;
    FWindow: NativeUInt;
    FOrigin: TPointF;
    FScale: Single;
    FStart: TPointF;
    FSource: TControl;
    FSourcePanelId, FFolder: string;
    FRightButton: Boolean;
    FSources: TArray<TFileLocation>;
    FKind: TFileDragKind;
    procedure EndTracking;
    procedure TrackSource;
    procedure BeginPending;
    function ButtonMask: NativeUInt;
  public
    destructor Destroy; override;
    property OnStart: TFileDragStarter read FOnStart write FOnStart;
    // Runs right before a drag starts, whichever path has noticed the movement.
    property OnBegin: TProc read FOnBegin write FOnBegin;
    procedure Arm(const ASources: TArray<TFileLocation>; AKind: TFileDragKind;
      const ASourcePanelId: string; const ASource: TControl; X, Y: Single;
      ARightButton: Boolean = False; const AFolder: string = '');
    function IsArmed: Boolean;
    procedure Move(X, Y: Single);
    procedure Cancel;
  end;

procedure StartFileDrag(const ASources: TArray<TFileLocation>; AKind: TFileDragKind;
  ASource: TControl; const ASourcePanelId: string = '';
  ARightButton: Boolean = False; const AFolder: string = '');
procedure PrepareFileDrag(const ASources: TArray<TFileLocation>; AKind: TFileDragKind;
  ASource: TControl; const ASourcePanelId: string = '';
  ARightButton: Boolean = False; const AFolder: string = '');
{ True when Windows lets a drop target answer with this operation. }
function FileDragAllows(AKind: TFileDragKind; AOperation: TDragOperation): Boolean;
function FileDragData(const ASources: TArray<TFileLocation>; AKind: TFileDragKind;
  ASource: TObject; const ASourcePanelId: string = '';
  ARightButton: Boolean = False): TDragObject;
function TryFileDrag(const AData: TDragObject; out ADrag: TFileDragRequest): Boolean;
procedure FinishFileDrag;

implementation

uses
  FMX.Platform.Win,
  Winapi.Windows,
  Winapi.Messages,
  Winapi.CommCtrl,
  FF2P.Windows.FileDrag;

const
  FileDragMarker = 'FF2P file transfer';
  PreferredDragEffects: array[TFileDragKind] of TWindowsFileDragEffect =
    (wdeCopy, wdeMove, wdeLink);
  AllowedDragEffects: array[TFileDragKind] of TWindowsFileDragEffects =
    ([wdeCopy], [wdeMove, wdeCopy], [wdeLink, wdeCopy]);
  // With the right button the receiver asks what to do, so it may choose anything.
  RightDragEffects: TWindowsFileDragEffects = [wdeCopy, wdeMove, wdeLink];

var
  ActivePayload: TFileDragPayload;
  ActiveDragSource: TControl;

function FileDragAllows(AKind: TFileDragKind; AOperation: TDragOperation): Boolean;
const
  Effects: array[TDragOperation] of TWindowsFileDragEffect =
    (wdeNone, wdeMove, wdeCopy, wdeLink);
begin
  Result := Effects[AOperation] in AllowedDragEffects[AKind];
end;

procedure FinishFileDrag;
begin
  ActivePayload := Default(TFileDragPayload);
  ActiveDragSource := nil;
end;

procedure PrepareFileDrag(const ASources: TArray<TFileLocation>; AKind: TFileDragKind;
  ASource: TControl; const ASourcePanelId: string; ARightButton: Boolean;
  const AFolder: string);
begin
  ActivePayload.Folder := AFolder;
  ActivePayload.Sources := ASources;
  ActivePayload.Kind := AKind;
  ActivePayload.SourcePanelId := ASourcePanelId;
  ActivePayload.RightButton := ARightButton;
  ActiveDragSource := ASource;
end;

function FileDragData(const ASources: TArray<TFileLocation>; AKind: TFileDragKind;
  ASource: TObject; const ASourcePanelId: string;
  ARightButton: Boolean): TDragObject;
var
  Payload: TFileDragPayload;
  Index: Integer;
begin
  Payload := Default(TFileDragPayload);
  Payload.Sources := ASources;
  Payload.Kind := AKind;
  Payload.SourcePanelId := ASourcePanelId;
  Payload.RightButton := ARightButton;
  Result := Default(TDragObject);
  Result.Source := ASource;
  SetLength(Result.Files, Length(ASources));
  for Index := 0 to High(ASources) do
    Result.Files[Index] := ASources[Index].Path;
  Result.Data := TValue.From<TFileDragPayload>(Payload);
end;

function SameFileList(const AFiles: TArray<string>;
  const ASources: TArray<TFileLocation>): Boolean;
var
  Index: Integer;
begin
  Result := Length(AFiles) = Length(ASources);
  if not Result then
    Exit;
  for Index := 0 to High(AFiles) do
    if not SameText(AFiles[Index], ASources[Index].Path) then
      Exit(False);
end;

function TryFileDrag(const AData: TDragObject; out ADrag: TFileDragRequest): Boolean;
var
  Payload: TFileDragPayload;
  Path: string;
begin
  ADrag := Default(TFileDragRequest);
  Payload := Default(TFileDragPayload);
  if AData.Data.TypeInfo = TypeInfo(TFileDragPayload) then
    AData.Data.TryAsType<TFileDragPayload>(Payload)
  else if (not AData.Data.IsEmpty) and (AData.Data.Kind = tkUString) and
    (AData.Data.AsString = FileDragMarker) then
    Payload := ActivePayload;
  if (Length(Payload.Sources) = 0) and Assigned(ActiveDragSource) and
    ((AData.Source = ActiveDragSource) or ((AData.Source = nil) and (Length(AData.Files) = 0))) then
    Payload := ActivePayload;
  // A drag started by ExecuteWindowsFileDrag arrives at our own panels through
  // their external CF_HDROP path: the platform layer fills Files and loses the
  // source panel, drag kind and right-button flag. While the drag is still on
  // the stack, the active payload restores them.
  if (Length(Payload.Sources) = 0) and Assigned(ActiveDragSource) and
    (Length(ActivePayload.Sources) > 0) and (Length(AData.Files) > 0) and
    SameFileList(AData.Files, ActivePayload.Sources) then
    Payload := ActivePayload;
  if Length(Payload.Sources) > 0 then
  begin
    ADrag.Sources := Payload.Sources;
    ADrag.Kind := Payload.Kind;
    ADrag.SourcePanelId := Payload.SourcePanelId;
    ADrag.RightButton := Payload.RightButton;
    ADrag.Folder := Payload.Folder;
  end
  else if Length(AData.Files) > 0 then
  begin
    for Path in AData.Files do
      ADrag.Sources := ADrag.Sources + [LocalLocation(Path)];
    ADrag.Kind := fdkCopy;
  end;
  Result := Length(ADrag.Sources) > 0;
end;

procedure StartFileDrag(const ASources: TArray<TFileLocation>; AKind: TFileDragKind;
  ASource: TControl; const ASourcePanelId: string; ARightButton: Boolean;
  const AFolder: string);
var
  SourceForm: TCommonCustomForm;
  Paths: TArray<string>;
  Index: Integer;
  Effect: TWindowsFileDragEffect;
  Allowed: TWindowsFileDragEffects;
begin
  if (Length(ASources) = 0) or not Assigned(ASource) or not Assigned(ASource.Root) or
    not (ASource.Root.GetObject is TCommonCustomForm) then
    Exit;
  SourceForm := TCommonCustomForm(ASource.Root.GetObject);
  SetLength(Paths, Length(ASources));
  for Index := 0 to High(ASources) do
    Paths[Index] := ASources[Index].Path;
  Allowed := AllowedDragEffects[AKind];
  if ARightButton then
    Allowed := RightDragEffects;
  PrepareFileDrag(ASources, AKind, ASource, ASourcePanelId, ARightButton, AFolder);
  try
    SourceForm.ReleaseCapture;
    ExecuteWindowsFileDrag(WindowHandleToPlatform(SourceForm.Handle).Wnd,
      Paths, Allowed,
      PreferredDragEffects[AKind], Effect);
  finally
    FinishFileDrag;
  end;
end;

function TrackPanelMouse(Wnd: HWND; Msg: UINT; Key: WPARAM; Data: LPARAM;
  Id: UINT_PTR; Ref: DWORD_PTR): LRESULT; stdcall;
var
  Drag: TFileTransferDrag;
begin
  Drag := TFileTransferDrag(Ref);
  try
    case Msg of
      WM_MOUSEMOVE:
        if (Key and Drag.ButtonMask) <> 0 then
        begin
          if ReachedDragThreshold(SmallInt(LoWord(Data)) / Drag.FScale - Drag.FOrigin.X,
            SmallInt(HiWord(Data)) / Drag.FScale - Drag.FOrigin.Y) then
          begin
            // BeginPending unregisters this callback before entering the nested OLE loop.
            Drag.BeginPending;
            Exit(0);
          end;
        end;
      WM_LBUTTONUP, WM_RBUTTONUP:
        Drag.EndTracking; // GridMouseUp still needs IsArmed for single-click opening.
      WM_CANCELMODE, WM_KILLFOCUS, WM_NCDESTROY:
        Drag.Cancel;
    end;
  except
    Application.HandleException(nil);
    Exit(0);
  end;
  Result := DefSubclassProc(Wnd, Msg, Key, Data);
end;

procedure TFileTransferDrag.TrackSource;
var
  Form: TCommonCustomForm;
begin
  // The grid can consume subsequent moves after the first small selection movement.
  // The grid also releases capture while selecting, so WM_CAPTURECHANGED alone
  // cannot end a gesture. Follow the source window until release or cancellation.
  if not Assigned(FSource.Root) or
    not (FSource.Root.GetObject is TCommonCustomForm) then
    Exit;
  Form := TCommonCustomForm(FSource.Root.GetObject);
  FOrigin := FSource.LocalToAbsolute(FStart);
  FWindow := WindowHandleToPlatform(Form.Handle).Wnd;
  FScale := Max(1, GetDpiForWindow(FWindow) / 96);
  if not SetWindowSubclass(FWindow, TrackPanelMouse, UINT_PTR(Self), DWORD_PTR(Self)) then
    FWindow := 0;
end;

function TFileTransferDrag.ButtonMask: NativeUInt;
begin
  if FRightButton then
    Result := MK_RBUTTON
  else
    Result := MK_LBUTTON;
end;

procedure TFileTransferDrag.EndTracking;
begin
  if FWindow = 0 then
    Exit;
  RemoveWindowSubclass(FWindow, TrackPanelMouse, UINT_PTR(Self));
  FWindow := 0;
end;

destructor TFileTransferDrag.Destroy;
begin
  EndTracking;
  inherited;
end;

procedure TFileTransferDrag.Arm(const ASources: TArray<TFileLocation>; AKind: TFileDragKind;
  const ASourcePanelId: string; const ASource: TControl; X, Y: Single;
  ARightButton: Boolean; const AFolder: string);
begin
  Cancel;
  if (Length(ASources) = 0) or not Assigned(ASource) then
    Exit;
  FSources := ASources;
  FKind := AKind;
  FSourcePanelId := ASourcePanelId;
  FRightButton := ARightButton;
  FFolder := AFolder;
  FSource := ASource;
  FStart := PointF(X, Y);
  FArmed := True;
  TrackSource;
end;

function TFileTransferDrag.IsArmed: Boolean;
begin
  Result := FArmed;
end;

procedure TFileTransferDrag.BeginPending;
var
  Sources: TArray<TFileLocation>;
  Source: TControl;
  Kind: TFileDragKind;
  PanelId, Folder: string;
  RightButton: Boolean;
begin
  if not FArmed then
    Exit;
  Sources := FSources;
  Source := FSource;
  Kind := FKind;
  PanelId := FSourcePanelId;
  RightButton := FRightButton;
  Folder := FFolder;
  Cancel;
  if Assigned(FOnBegin) then
    FOnBegin();
  if Assigned(FOnStart) then
    FOnStart(Sources, Kind, Source, PanelId, RightButton)
  else
    StartFileDrag(Sources, Kind, Source, PanelId, RightButton, Folder);
end;

procedure TFileTransferDrag.Move(X, Y: Single);
begin
  if not FArmed then
    Exit;
  if ReachedDragThreshold(X - FStart.X, Y - FStart.Y) then
    BeginPending;
end;

procedure TFileTransferDrag.Cancel;
begin
  EndTracking;
  FArmed := False;
  FSource := nil;
  FSourcePanelId := '';
  FFolder := '';
  FRightButton := False;
  FSources := nil;
end;

end.
