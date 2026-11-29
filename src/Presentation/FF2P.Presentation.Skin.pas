unit FF2P.Presentation.Skin;

interface

uses
  System.Generics.Collections;

type
  TSkinOpenLocation = reference to function(const AFrameId, AAddress: string): Boolean;

  TActionButton = record
    Id, Caption, Icon: string;
  end;

  TActionOrientation = (aoHorizontal, aoVertical);

  TFrameSpec = record
    Id: string;
    Kind: string;
    InitialDirectory: string;
    SkinId: string;
    ActionOrientation: TActionOrientation;
    ActionButtons: TArray<TActionButton>;
  end;

  TSkinNode = class
  private
    FFrame: TFrameSpec;
    FAxis: string;
    FFirstSize: Integer;
    FRatioId: string;
    FChildren: TObjectList<TSkinNode>;
  public
    constructor CreateFrame(const AFrame: TFrameSpec);
    constructor CreateSplit(const AAxis: string; AFirstSize: Integer = 0; const ARatioId: string = '');
    destructor Destroy; override;
    property Frame: TFrameSpec read FFrame;
    property Axis: string read FAxis;
    property FirstSize: Integer read FFirstSize;
    property RatioId: string read FRatioId;
    property Children: TObjectList<TSkinNode> read FChildren;
  end;

  TSkinBinding = record
    Key: string;
    Mouse: string;
    FrameId: string;
    EventId: string;
    CommandId: string;
    Source: string;
    Destination: string;
    ResultTarget: string;
  end;

  TSkinDefinition = class
  private
    FId: string;
    FRoot: TSkinNode;
    FBindings: TArray<TSkinBinding>;
  public
    constructor Create(const AId: string; ARoot: TSkinNode; const ABindings: TArray<TSkinBinding>);
    destructor Destroy; override;
    property Id: string read FId;
    property Root: TSkinNode read FRoot;
    property Bindings: TArray<TSkinBinding> read FBindings;
  end;

  ISkinSource = interface
    function Load(const AFileName: string): TSkinDefinition;
  end;

function IsQuickPinKey(const ABindings: TArray<TSkinBinding>; const AKey: string): Boolean;
function OpenLocationDestination(const ABindings: TArray<TSkinBinding>;
  const AFrameId, AActiveId: string): string;

function HorizontalScrollReserve(AViewportWidth, AContentWidth, AScrollbarHeight: Single): Single;
function HorizontalRowWidth(AViewportWidth, AMinimumFieldWidth: Single;
  const AFixedWidths: TArray<Single>): Single;
function AdjustStripHeight(AHeight, APreviousReserve, ANewReserve: Single): Single;

implementation

uses
  System.SysUtils,
  FF2P.Core.FileCommands;

function HorizontalScrollReserve(AViewportWidth, AContentWidth, AScrollbarHeight: Single): Single;
begin
  if AContentWidth > AViewportWidth then
    Exit(AScrollbarHeight);
  Result := 0;
end;

function HorizontalRowWidth(AViewportWidth, AMinimumFieldWidth: Single;
  const AFixedWidths: TArray<Single>): Single;
var
  Width: Single;
begin
  Result := AMinimumFieldWidth;
  for Width in AFixedWidths do
    Result := Result + Width;
  if Result < AViewportWidth then
    Result := AViewportWidth;
end;

function AdjustStripHeight(AHeight, APreviousReserve, ANewReserve: Single): Single;
begin
  Result := AHeight - APreviousReserve + ANewReserve;
end;

function IsQuickPinKey(const ABindings: TArray<TSkinBinding>; const AKey: string): Boolean;
var
  Binding: TSkinBinding;
begin
  if AKey <> '' then
    for Binding in ABindings do
      if SameText(Binding.Key, AKey) and (Binding.CommandId = 'tabs.pin-current') then
        Exit(True);
  Result := False;
end;

function OpenLocationDestination(const ABindings: TArray<TSkinBinding>;
  const AFrameId, AActiveId: string): string;
var
  Binding: TSkinBinding;
begin
  Result := '';
  for Binding in ABindings do
    if (Binding.FrameId = AFrameId) and (Binding.EventId = 'open') and
      (Binding.CommandId = OpenLocationCommandId) then
    begin
      if (Binding.Destination = '') or (Binding.Destination = 'active') then
        Exit(AActiveId);
      Exit(Binding.Destination);
    end;
end;

constructor TSkinNode.CreateFrame(const AFrame: TFrameSpec);
begin
  inherited Create;
  FFrame := AFrame;
end;

constructor TSkinNode.CreateSplit(const AAxis: string; AFirstSize: Integer; const ARatioId: string);
begin
  inherited Create;
  FAxis := AAxis;
  FFirstSize := AFirstSize;
  FRatioId := ARatioId;
  FChildren := TObjectList<TSkinNode>.Create;
end;

destructor TSkinNode.Destroy;
begin
  FChildren.Free;
  inherited;
end;

constructor TSkinDefinition.Create(const AId: string; ARoot: TSkinNode;
  const ABindings: TArray<TSkinBinding>);
begin
  inherited Create;
  FId := AId;
  FRoot := ARoot;
  FBindings := ABindings;
end;

destructor TSkinDefinition.Destroy;
begin
  FRoot.Free;
  inherited;
end;

end.
