unit FF2P.Fmx.FrameHost;

interface

uses
  System.SysUtils,
  System.Generics.Collections,
  FMX.Types,
  FMX.Forms,
  FF2P.Presentation.Skin,
  FF2P.Presentation.FilePanel,
  FF2P.Presentation.Workspace;

type
  TVisibilityBinder = reference to procedure(const AChanged: TProc<Boolean>);

  TFrameInstance = record
    View: TFrame;
    FilePresenter: TFilePanelPresenter;
    FocusFileList: TProc;
    PinFolder: TProc<string>;
    BindVisibility: TVisibilityBinder;
  end;

  IFrameFactory = interface
    function MakeFrame(const ASpec: TFrameSpec): TFrameInstance;
  end;

  TSplitInstance = record
    View: TFrame;
    FirstSlot: TFmxObject;
    SecondSlot: TFmxObject;
    ShowFirst: TProc<Boolean>;
  end;

  TSplitFactory = reference to function(AFirstSize: Integer): TSplitInstance;

  TFilePanelSlot = record
    Id: string;
    Focus: TProc;
  end;

  TQuickPinSlot = record
    Id: string;
    Pin: TProc<string>;
  end;

  TFrameHost = class
  private
    FViewport: TFmxObject;
    FActivity: IPanelActivity;
    FActiveId: TFunc<string>;
    FFileOrder: TArray<TFilePanelSlot>;
    FPanelFactories: TDictionary<string, IFrameFactory>;
    FSplitFactories: TDictionary<string, TSplitFactory>;
    FPanels: TDictionary<string, TFilePanelPresenter>;
    FRoot: TFrame;
    FBindings: TArray<TSkinBinding>;
    FBuildingSkinId: string;
    FBuildingPins, FPins: TArray<TQuickPinSlot>;
    FBuildingVisibility: TDictionary<TFrame, TVisibilityBinder>;
    function BuildNode(ANode: TSkinNode; APanels: TDictionary<string, TFilePanelPresenter>;
      var AOrder: TArray<TFilePanelSlot>): TFrame;
    function BuildSplit(ANode: TSkinNode; AIndex: Integer;
      APanels: TDictionary<string, TFilePanelPresenter>; var AOrder: TArray<TFilePanelSlot>): TFrame;
  public
    constructor Create(AViewport: TFmxObject; const AActivity: IPanelActivity;
      const AActiveId: TFunc<string>);
    destructor Destroy; override;
    procedure RegisterFrameType(const AKind: string; const AFactory: IFrameFactory);
    procedure RegisterSplit(const AAxis: string; const AFactory: TSplitFactory);
    procedure Mount(ASkin: TSkinDefinition);
    function FindFilePanel(const AId: string): TFilePanelPresenter;
    function FilePanelCount: Integer;
    function FilePanelIds: TArray<string>;
    function FocusForKey(const AKey: string): Boolean;
    function OpenTabForKey(const AKey: string): Boolean;
    function PinForKey(const AKey: string): Boolean;
    property Bindings: TArray<TSkinBinding> read FBindings;
  end;

implementation

procedure Attach(AView: TFrame; ASlot: TFmxObject);
begin
  try
    AView.Parent := ASlot;
  except
    AView.Free;
    raise;
  end;
end;

constructor TFrameHost.Create(AViewport: TFmxObject; const AActivity: IPanelActivity;
  const AActiveId: TFunc<string>);
begin
  inherited Create;
  FViewport := AViewport;
  FActivity := AActivity;
  FActiveId := AActiveId;
  FPanelFactories := TDictionary<string, IFrameFactory>.Create;
  FSplitFactories := TDictionary<string, TSplitFactory>.Create;
  FPanels := TDictionary<string, TFilePanelPresenter>.Create;
end;

destructor TFrameHost.Destroy;
begin
  FPanels.Free;
  FRoot.Free;
  FSplitFactories.Free;
  FPanelFactories.Free;
  inherited;
end;

procedure TFrameHost.RegisterFrameType(const AKind: string; const AFactory: IFrameFactory);
begin
  FPanelFactories.Add(AKind, AFactory);
end;

procedure TFrameHost.RegisterSplit(const AAxis: string; const AFactory: TSplitFactory);
begin
  FSplitFactories.Add(AAxis, AFactory);
end;

function TFrameHost.BuildNode(ANode: TSkinNode;
  APanels: TDictionary<string, TFilePanelPresenter>; var AOrder: TArray<TFilePanelSlot>): TFrame;
var
  Factory: IFrameFactory;
  Instance: TFrameInstance;
  Spec: TFrameSpec;
  Slot: TFilePanelSlot;
  PinSlot: TQuickPinSlot;
begin
  if Assigned(ANode.Children) then
    Exit(BuildSplit(ANode, 0, APanels, AOrder));

  Spec := ANode.Frame;
  Spec.SkinId := FBuildingSkinId;
  if not FPanelFactories.TryGetValue(Spec.Kind, Factory) then
    raise EConvertError.CreateFmt('Unregistered frame type: %s', [Spec.Kind]);

  Instance := Factory.MakeFrame(Spec);
  try
    if Assigned(Instance.FilePresenter) then
    begin
      APanels.Add(Spec.Id, Instance.FilePresenter);
      Slot.Id := Spec.Id;
      Slot.Focus := Instance.FocusFileList;
      AOrder := AOrder + [Slot];
    end;
    if Assigned(Instance.PinFolder) then
    begin
      PinSlot.Id := Spec.Id;
      PinSlot.Pin := Instance.PinFolder;
      FBuildingPins := FBuildingPins + [PinSlot];
    end;
    if Assigned(Instance.BindVisibility) then
      FBuildingVisibility.Add(Instance.View, Instance.BindVisibility);
    Result := Instance.View;
  except
    Instance.View.Free;
    raise;
  end;
end;

function TFrameHost.BuildSplit(ANode: TSkinNode; AIndex: Integer;
  APanels: TDictionary<string, TFilePanelPresenter>; var AOrder: TArray<TFilePanelSlot>): TFrame;
var
  Factory: TSplitFactory;
  Split: TSplitInstance;
  Child: TFrame;
  Binder: TVisibilityBinder;
begin
  if not FSplitFactories.TryGetValue(ANode.Axis, Factory) then
    raise EConvertError.CreateFmt('Unregistered split: %s', [ANode.Axis]);

  Split := Factory(ANode.FirstSize * Ord(AIndex = 0));
  try
    Child := BuildNode(ANode.Children[AIndex], APanels, AOrder);
    Attach(Child, Split.FirstSlot);
    if FBuildingVisibility.TryGetValue(Child, Binder) and Assigned(Split.ShowFirst) then
      Binder(Split.ShowFirst);
    if AIndex = ANode.Children.Count - 2 then
      Child := BuildNode(ANode.Children[AIndex + 1], APanels, AOrder)
    else
      Child := BuildSplit(ANode, AIndex + 1, APanels, AOrder);
    Attach(Child, Split.SecondSlot);
    Result := Split.View;
  except
    Split.View.Free;
    raise;
  end;
end;

procedure TFrameHost.Mount(ASkin: TSkinDefinition);
var
  Panels: TDictionary<string, TFilePanelPresenter>;
  NewRoot, OldRoot: TFrame;
  Order: TArray<TFilePanelSlot>;
  Panel: TFilePanelPresenter;
begin
  Panels := TDictionary<string, TFilePanelPresenter>.Create;
  try
    FBuildingSkinId := ASkin.Id;
    FBuildingPins := nil;
    FBuildingVisibility := TDictionary<TFrame, TVisibilityBinder>.Create;
    NewRoot := BuildNode(ASkin.Root, Panels, Order);
    Attach(NewRoot, FViewport);
    OldRoot := FRoot;
    FRoot := NewRoot;
    FPanels.Free;
    FPanels := Panels;
    Panels := nil;
    FBindings := System.Copy(ASkin.Bindings);
    for Panel in FPanels.Values do
      Panel.ConfigureSelectionProfile(FBindings);
    OldRoot.Free;
    FFileOrder := Order;
    FPins := FBuildingPins;
    if Length(Order) > 0 then
      FActivity.Activate(Order[0].Id)
    else
      FActivity.Activate('');
  finally
    FreeAndNil(FBuildingVisibility);
    FBuildingPins := nil;
    Panels.Free;
  end;
end;

function TFrameHost.FindFilePanel(const AId: string): TFilePanelPresenter;
begin
  if not FPanels.TryGetValue(AId, Result) then
    Result := nil;
end;

function TFrameHost.FilePanelCount: Integer;
begin
  Result := FPanels.Count;
end;

function TFrameHost.FilePanelIds: TArray<string>;
var
  Index: Integer;
begin
  SetLength(Result, Length(FFileOrder));
  for Index := 0 to High(FFileOrder) do
    Result[Index] := FFileOrder[Index].Id;
end;

function TFrameHost.FocusForKey(const AKey: string): Boolean;
var
  Destination: string;
  Slot: TFilePanelSlot;
begin
  Result := False;
  Destination := PanelSwitchDestination(FBindings, AKey, FActiveId(), FilePanelIds);
  if Destination = '' then
    Exit;
  for Slot in FFileOrder do
    if (Slot.Id = Destination) and Assigned(Slot.Focus) then
    begin
      Slot.Focus();
      Exit(True);
    end;
end;

function TFrameHost.PinForKey(const AKey: string): Boolean;
var
  Slot: TQuickPinSlot;
  Active: string;
  Panel: TFilePanelPresenter;
begin
  Result := False;
  if not IsQuickPinKey(FBindings, AKey) then
    Exit;
  Active := FActiveId();
  Panel := FindFilePanel(Active);
  if not Assigned(Panel) then
    Exit;
  for Slot in FPins do
    if OpenLocationDestination(FBindings, Slot.Id, Active) = Active then
    begin
      Slot.Pin(Panel.CurrentLocation.Path);
      Exit(True);
    end;
end;

function TFrameHost.OpenTabForKey(const AKey: string): Boolean;
var
  Active, SourceId, TargetId: string;
  Ids: TArray<string>;
  Binding: TSkinBinding;
  Source, Target: TFilePanelPresenter;
begin
  Result := False;
  if AKey = '' then
    Exit;
  for Binding in FBindings do
    if SameText(Binding.Key, AKey) and (Binding.CommandId = 'panel.open-in-tab') then
    begin
      Active := FActiveId();
      Ids := FilePanelIds;
      SourceId := ResolvePanelRole(Binding.Source, Active, Ids);
      TargetId := ResolvePanelRole(Binding.Destination, Active, Ids);
      Source := FindFilePanel(SourceId);
      Target := FindFilePanel(TargetId);
      if Assigned(Source) and Assigned(Target) then
        Target.OpenTabAt(Source.TabSourcePath, False);
      Exit(True);
    end;
end;

end.
