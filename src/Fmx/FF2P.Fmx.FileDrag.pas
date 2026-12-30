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
    RightButton: Boolean;
  end;

  TFileTransferDrag = class
  private
    FArmed: Boolean;
    FStart: TPointF;
    FSource: TControl;
    FSourcePanelId: string;
    FRightButton: Boolean;
    FSources: TArray<TFileLocation>;
    FKind: TFileDragKind;
    procedure BeginPending;
  public
    procedure Arm(const ASources: TArray<TFileLocation>; AKind: TFileDragKind;
      const ASourcePanelId: string; const ASource: TControl; X, Y: Single;
      ARightButton: Boolean = False);
    function IsArmed: Boolean;
    procedure Move(X, Y: Single);
    procedure Cancel;
  end;

procedure StartFileDrag(const ASources: TArray<TFileLocation>; AKind: TFileDragKind;
  ASource: TControl; const ASourcePanelId: string = '';
  ARightButton: Boolean = False);
procedure PrepareFileDrag(const ASources: TArray<TFileLocation>; AKind: TFileDragKind;
  ASource: TControl; const ASourcePanelId: string = '';
  ARightButton: Boolean = False);
function FileDragData(const ASources: TArray<TFileLocation>; AKind: TFileDragKind;
  ASource: TObject; const ASourcePanelId: string = '';
  ARightButton: Boolean = False): TDragObject;
function TryFileDrag(const AData: TDragObject; out ADrag: TFileDragRequest): Boolean;
procedure FinishFileDrag;

implementation

uses
  FF2P.Windows.FileDrag;

const
  FileDragMarker = 'FF2P file transfer';
  DragThreshold = 4;
  PreferredDragEffects: array[TFileDragKind] of TWindowsFileDragEffect =
    (wdeCopy, wdeMove, wdeLink);
  AllowedDragEffects: array[TFileDragKind] of TWindowsFileDragEffects =
    ([wdeCopy, wdeLink], [wdeMove, wdeCopy], [wdeLink, wdeCopy]);

var
  ActivePayload: TFileDragPayload;
  ActiveDragSource: TControl;

procedure FinishFileDrag;
begin
  ActivePayload := Default(TFileDragPayload);
  ActiveDragSource := nil;
end;

procedure PrepareFileDrag(const ASources: TArray<TFileLocation>; AKind: TFileDragKind;
  ASource: TControl; const ASourcePanelId: string; ARightButton: Boolean);
begin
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
    (AData.Source = ActiveDragSource) and (Length(ActivePayload.Sources) > 0) then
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
  ASource: TControl; const ASourcePanelId: string; ARightButton: Boolean);
var
  SourceForm: TCommonCustomForm;
  Paths: TArray<string>;
  Index: Integer;
  Effect: TWindowsFileDragEffect;
begin
  if (Length(ASources) = 0) or not Assigned(ASource) or not Assigned(ASource.Root) or
    not (ASource.Root.GetObject is TCommonCustomForm) then
    Exit;
  SourceForm := TCommonCustomForm(ASource.Root.GetObject);
  SetLength(Paths, Length(ASources));
  for Index := 0 to High(ASources) do
    Paths[Index] := ASources[Index].Path;
  PrepareFileDrag(ASources, AKind, ASource, ASourcePanelId, ARightButton);
  try
    SourceForm.ReleaseCapture;
    ExecuteWindowsFileDrag(Paths, AllowedDragEffects[AKind],
      PreferredDragEffects[AKind], Effect);
  finally
    FinishFileDrag;
  end;
end;

procedure TFileTransferDrag.Arm(const ASources: TArray<TFileLocation>; AKind: TFileDragKind;
  const ASourcePanelId: string; const ASource: TControl; X, Y: Single;
  ARightButton: Boolean);
begin
  Cancel;
  if (Length(ASources) = 0) or not Assigned(ASource) then
    Exit;
  FSources := ASources;
  FKind := AKind;
  FSourcePanelId := ASourcePanelId;
  FRightButton := ARightButton;
  FSource := ASource;
  FStart := PointF(X, Y);
  FArmed := True;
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
  PanelId: string;
  RightButton: Boolean;
begin
  if not FArmed then
    Exit;
  Sources := FSources;
  Source := FSource;
  Kind := FKind;
  PanelId := FSourcePanelId;
  RightButton := FRightButton;
  Cancel;
  StartFileDrag(Sources, Kind, Source, PanelId, RightButton);
end;

procedure TFileTransferDrag.Move(X, Y: Single);
begin
  if not FArmed then
    Exit;
  if Sqrt(Sqr(X - FStart.X) + Sqr(Y - FStart.Y)) >= DragThreshold then
    BeginPending;
end;

procedure TFileTransferDrag.Cancel;
begin
  FArmed := False;
  FSource := nil;
  FSourcePanelId := '';
  FRightButton := False;
  FSources := nil;
end;

end.
