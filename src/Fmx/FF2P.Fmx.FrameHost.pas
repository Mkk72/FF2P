unit FF2P.Fmx.FrameHost;

interface

uses
  System.SysUtils,
  System.Generics.Collections,
  FMX.Types,
  FMX.Controls,
  FMX.Forms,
  FF2P.Core.FilePorts,
  FF2P.Presentation.Skin,
  FF2P.Presentation.SplitRatio,
  FF2P.Presentation.Bookmarks,
  FF2P.Presentation.FilePanel,
  FF2P.Presentation.Workspace,
  FF2P.Fmx.Files;

type
  TVisibilityBinder = reference to procedure(const AChanged: TProc<Boolean>);
  TStripHeightBinder = reference to procedure(const AChanged: TProc<Single>);
  TBookmarkPin = reference to function(const APath: string): TBookmarkPinOutcome;

  TFrameLayoutBindings = record
    Visibility: TVisibilityBinder;
    StripHeight: TStripHeightBinder;
  end;

  TFrameInstance = record
    View: TFrame;
    FilePresenter: TFilePanelPresenter;
    FocusFileList: TProc;
    FileList: TControl;
    FileFrame: TFilePanelFrame;
    PinFolder: TProc<string>;
    PinBookmark: TBookmarkPin;
    BindVisibility: TVisibilityBinder;
    BindStripHeight: TStripHeightBinder;
  end;

  IFrameFactory = interface
    function MakeFrame(const ASpec: TFrameSpec): TFrameInstance;
  end;

  TSplitInstance = record
    View: TFrame;
    FirstSlot: TFmxObject;
    SecondSlot: TFmxObject;
    ShowFirst: TProc<Boolean>;
    SetFirstScrollReserve: TProc<Single>;
    ConfigureRatio: TProc<ISplitRatioStore, string, string>;
    SetRatio: TProc<Integer>;
  end;

  TSplitFactory = reference to function(AFirstSize: Integer): TSplitInstance;

  TFilePanelSlot = record
    Id: string;
    Focus: TProc;
    FileList: TControl;
    FileFrame: TFilePanelFrame;
  end;

  TQuickPinSlot = record
    Id: string;
    Pin: TProc<string>;
  end;

  TFrameVisibilitySlot = class
  private
    FSetVisible: TProc<Boolean>;
    FUserVisible, FContentVisible: Boolean;
    procedure Apply;
    procedure SetContentVisible(AVisible: Boolean);
  public
    Kind: string;
    constructor Create(const AKind: string; const ASetVisible: TProc<Boolean>);
    procedure SetUserVisible(AVisible: Boolean);
    procedure BindContent(const ABinder: TVisibilityBinder);
  end;

  TFrameHost = class
  private
    FViewport: TFmxObject;
    FActivity: IPanelActivity;
    FActiveId: TFunc<string>;
    FSplitRatios: ISplitRatioStore;
    FFileOrder: TArray<TFilePanelSlot>;
    FPanelFactories: TDictionary<string, IFrameFactory>;
    FSplitFactories: TDictionary<string, TSplitFactory>;
    FPanels: TDictionary<string, TFilePanelPresenter>;
    FRoot: TFrame;
    FBindings: TArray<TSkinBinding>;
    FBuildingSkinId: string;
    FBuildingPins, FPins: TArray<TQuickPinSlot>;
    FBuildingBookmarkPins, FBookmarkPins: TArray<TBookmarkPin>;
    FBuildingLayout: TDictionary<TFrame, TFrameLayoutBindings>;
    FSlots, FBuildingSlots: TObjectList<TFrameVisibilitySlot>;
    function PanelForSource(const ASource: string): TFilePanelPresenter;
    function BuildNode(ANode: TSkinNode; APanels: TDictionary<string, TFilePanelPresenter>;
      var AOrder: TArray<TFilePanelSlot>): TFrame;
    function BuildSplit(ANode: TSkinNode; AIndex: Integer;
      APanels: TDictionary<string, TFilePanelPresenter>; var AOrder: TArray<TFilePanelSlot>): TFrame;
  public
    constructor Create(AViewport: TFmxObject; const AActivity: IPanelActivity;
      const AActiveId: TFunc<string>; const ASplitRatios: ISplitRatioStore = nil);
    destructor Destroy; override;
    procedure RegisterFrameType(const AKind: string; const AFactory: IFrameFactory);
    procedure RegisterSplit(const AAxis: string; const AFactory: TSplitFactory);
    procedure Mount(ASkin: TSkinDefinition);
    procedure ReplaceBindings(const ABindings: TArray<TSkinBinding>);
    procedure SetKindVisible(const AKind: string; AVisible: Boolean);
    function FindFilePanel(const AId: string): TFilePanelPresenter;
    function TryCursorEntry(const ASource: string; out AEntry: TFileEntry): Boolean;
    function SelectedEntries(const ASource: string): TArray<TFileEntry>;
    function DirectoryPath(const ASource: string): string;
    function FilePanelCount: Integer;
    function FileFrames: TArray<TFilePanelFrame>;
    function CaptureSession(const ASkinPath: string): TWorkspaceState;
    procedure RestoreSession(const AState: TWorkspaceState);
    function FilePanelIds: TArray<string>;
    function FocusFilePanel(const AId: string): Boolean;
    function FilePanelForList(AControl: TControl): TFilePanelPresenter;
    function ActiveFileFrame: TFilePanelFrame;
    function FocusForKey(const AKey: string): Boolean;
    function OpenTabForKey(const AKey: string): Boolean;
    function PinForKey(const AKey: string): Boolean;
    function PinBookmarkFolder(const APath: string): TBookmarkPinOutcome;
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

constructor TFrameVisibilitySlot.Create(const AKind: string;
  const ASetVisible: TProc<Boolean>);
begin
  inherited Create;
  Kind := AKind;
  FSetVisible := ASetVisible;
  FUserVisible := True;
  FContentVisible := True;
end;

procedure TFrameVisibilitySlot.Apply;
begin
  if Assigned(FSetVisible) then
    FSetVisible(FUserVisible and FContentVisible);
end;

procedure TFrameVisibilitySlot.SetUserVisible(AVisible: Boolean);
begin
  if FUserVisible = AVisible then
    Exit;
  FUserVisible := AVisible;
  Apply;
end;

procedure TFrameVisibilitySlot.SetContentVisible(AVisible: Boolean);
begin
  FContentVisible := AVisible;
  Apply;
end;

procedure TFrameVisibilitySlot.BindContent(const ABinder: TVisibilityBinder);
begin
  if Assigned(ABinder) then
    ABinder(
      procedure(AVisible: Boolean)
      begin
        SetContentVisible(AVisible);
      end);
end;

constructor TFrameHost.Create(AViewport: TFmxObject; const AActivity: IPanelActivity;
  const AActiveId: TFunc<string>; const ASplitRatios: ISplitRatioStore);
begin
  inherited Create;
  FViewport := AViewport;
  FActivity := AActivity;
  FActiveId := AActiveId;
  FSplitRatios := ASplitRatios;
  FPanelFactories := TDictionary<string, IFrameFactory>.Create;
  FSplitFactories := TDictionary<string, TSplitFactory>.Create;
  FPanels := TDictionary<string, TFilePanelPresenter>.Create;
  FSlots := TObjectList<TFrameVisibilitySlot>.Create(True);
end;

destructor TFrameHost.Destroy;
begin
  FSlots.Free;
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
  Layout: TFrameLayoutBindings;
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
      Slot.FileList := Instance.FileList;
      Slot.FileFrame := Instance.FileFrame;
      AOrder := AOrder + [Slot];
    end;
    if Assigned(Instance.PinFolder) then
    begin
      PinSlot.Id := Spec.Id;
      PinSlot.Pin := Instance.PinFolder;
      FBuildingPins := FBuildingPins + [PinSlot];
    end;
    if Assigned(Instance.PinBookmark) then
      FBuildingBookmarkPins := FBuildingBookmarkPins + [Instance.PinBookmark];
    if Assigned(Instance.BindVisibility) or Assigned(Instance.BindStripHeight) then
    begin
      Layout.Visibility := Instance.BindVisibility;
      Layout.StripHeight := Instance.BindStripHeight;
      FBuildingLayout.Add(Instance.View, Layout);
    end;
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
  Layout: TFrameLayoutBindings;
  Slot: TFrameVisibilitySlot;
begin
  if not FSplitFactories.TryGetValue(ANode.Axis, Factory) then
    raise EConvertError.CreateFmt('Unregistered split: %s', [ANode.Axis]);

  Split := Factory(ANode.FirstSize * Ord(AIndex = 0));
  try
    Child := BuildNode(ANode.Children[AIndex], APanels, AOrder);
    Attach(Child, Split.FirstSlot);
    if not Assigned(ANode.Children[AIndex].Children) and Assigned(Split.ShowFirst) and
      Assigned(FBuildingSlots) then
    begin
      Slot := TFrameVisibilitySlot.Create(ANode.Children[AIndex].Frame.Kind, Split.ShowFirst);
      FBuildingSlots.Add(Slot);
      if FBuildingLayout.TryGetValue(Child, Layout) and Assigned(Layout.Visibility) then
        Slot.BindContent(Layout.Visibility);
    end;
    if FBuildingLayout.TryGetValue(Child, Layout) then
    begin
      if Assigned(Layout.StripHeight) and Assigned(Split.SetFirstScrollReserve) then
        Layout.StripHeight(Split.SetFirstScrollReserve);
    end;
    if AIndex = ANode.Children.Count - 2 then
      Child := BuildNode(ANode.Children[AIndex + 1], APanels, AOrder)
    else
      Child := BuildSplit(ANode, AIndex + 1, APanels, AOrder);
    Attach(Child, Split.SecondSlot);
    if (ANode.RatioId <> '') and Assigned(Split.ConfigureRatio) then
      Split.ConfigureRatio(FSplitRatios, FBuildingSkinId, ANode.RatioId);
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
  OldSlots: TObjectList<TFrameVisibilitySlot>;
begin
  Panels := TDictionary<string, TFilePanelPresenter>.Create;
  FBuildingSlots := TObjectList<TFrameVisibilitySlot>.Create(True);
  try
    FBuildingSkinId := ASkin.Id;
    FBuildingPins := nil;
    FBuildingBookmarkPins := nil;
    FBuildingLayout := TDictionary<TFrame, TFrameLayoutBindings>.Create;
    NewRoot := BuildNode(ASkin.Root, Panels, Order);
    Attach(NewRoot, FViewport);
    OldRoot := FRoot;
    OldSlots := FSlots;
    FRoot := NewRoot;
    FSlots := FBuildingSlots;
    FBuildingSlots := nil;
    FPanels.Free;
    FPanels := Panels;
    Panels := nil;
    FBindings := System.Copy(ASkin.Bindings);
    for Panel in FPanels.Values do
      Panel.ConfigureSelectionProfile(FBindings);
    OldRoot.Free;
    OldSlots.Free;
    FFileOrder := Order;
    FPins := FBuildingPins;
    FBookmarkPins := FBuildingBookmarkPins;
    if Length(Order) > 0 then
      FActivity.Activate(Order[0].Id)
    else
      FActivity.Activate('');
  finally
    FreeAndNil(FBuildingLayout);
    FBuildingSlots.Free;
    FBuildingPins := nil;
    FBuildingBookmarkPins := nil;
    Panels.Free;
  end;
end;

procedure TFrameHost.ReplaceBindings(const ABindings: TArray<TSkinBinding>);
var
  Panel: TFilePanelPresenter;
begin
  FBindings := System.Copy(ABindings);
  for Panel in FPanels.Values do
    Panel.ConfigureSelectionProfile(FBindings);
end;

procedure TFrameHost.SetKindVisible(const AKind: string; AVisible: Boolean);
var
  Slot: TFrameVisibilitySlot;
begin
  for Slot in FSlots do
    if SameText(Slot.Kind, AKind) then
      Slot.SetUserVisible(AVisible);
end;

function TFrameHost.PanelForSource(const ASource: string): TFilePanelPresenter;
begin
  if ASource = '' then
    Result := FindFilePanel(FActiveId())
  else
    Result := FindFilePanel(ResolvePanelRole(ASource, FActiveId(), FilePanelIds));
end;

function TFrameHost.DirectoryPath(const ASource: string): string;
var
  Panel: TFilePanelPresenter;
begin
  Panel := PanelForSource(ASource);
  if Assigned(Panel) then
    Result := Panel.CurrentLocation.Path
  else
    Result := '';
end;

function TFrameHost.SelectedEntries(const ASource: string): TArray<TFileEntry>;
var
  Panel: TFilePanelPresenter;
begin
  Panel := PanelForSource(ASource);
  if Assigned(Panel) then
    Result := Panel.SelectedEntries
  else
    Result := nil;
end;

function TFrameHost.TryCursorEntry(const ASource: string; out AEntry: TFileEntry): Boolean;
var
  Panel: TFilePanelPresenter;
begin
  Panel := PanelForSource(ASource);
  AEntry := Default(TFileEntry);
  Result := Assigned(Panel) and Panel.TryCursorEntry(AEntry);
end;

function TFrameHost.FindFilePanel(const AId: string): TFilePanelPresenter;
begin
  if not FPanels.TryGetValue(AId, Result) then
    Result := nil;
end;

function TFrameHost.CaptureSession(const ASkinPath: string): TWorkspaceState;
var
  Index: Integer;
  Panel: TFilePanelPresenter;
begin
  Result.SkinPath := ASkinPath;
  Result.ActivePanel := FActiveId();
  SetLength(Result.Panels, Length(FFileOrder));
  for Index := 0 to High(FFileOrder) do
  begin
    Result.Panels[Index].Id := FFileOrder[Index].Id;
    Panel := FindFilePanel(FFileOrder[Index].Id);
    if Assigned(Panel) then
    begin
      Result.Panels[Index].Tabs := Panel.TabSnapshot;
      Result.Panels[Index].Drive := PanelDriveRoot(Panel.CurrentLocation.Path);
    end;
  end;
end;

procedure TFrameHost.RestoreSession(const AState: TWorkspaceState);
var
  Saved: TWorkspacePanelState;
  Panel: TFilePanelPresenter;
begin
  for Saved in AState.Panels do
  begin
    Panel := FindFilePanel(Saved.Id);
    if Assigned(Panel) then
      Panel.RestoreTabs(Saved.Tabs, Saved.Drive);
  end;
  Panel := FindFilePanel(AState.ActivePanel);
  if Assigned(Panel) then
  begin
    Panel.Activate;
    FocusFilePanel(AState.ActivePanel);
  end;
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

function TFrameHost.FileFrames: TArray<TFilePanelFrame>;
var
  Index: Integer;
begin
  SetLength(Result, Length(FFileOrder));
  for Index := 0 to High(FFileOrder) do
    Result[Index] := FFileOrder[Index].FileFrame;
end;

function TFrameHost.ActiveFileFrame: TFilePanelFrame;
var
  Slot: TFilePanelSlot;
  Active: string;
begin
  Active := FActiveId();
  for Slot in FFileOrder do
    if Slot.Id = Active then
      Exit(Slot.FileFrame);
  Result := nil;
end;

function TFrameHost.FilePanelForList(AControl: TControl): TFilePanelPresenter;
var
  Slot: TFilePanelSlot;
begin
  if Assigned(AControl) then
    for Slot in FFileOrder do
      if Slot.FileList = AControl then
        Exit(FindFilePanel(Slot.Id));
  Result := nil;
end;

function TFrameHost.FocusForKey(const AKey: string): Boolean;
begin
  Result := FocusFilePanel(PanelSwitchDestination(FBindings, AKey, FActiveId(), FilePanelIds));
end;

function TFrameHost.FocusFilePanel(const AId: string): Boolean;
var
  Slot: TFilePanelSlot;
begin
  Result := False;
  if AId = '' then
    Exit;
  for Slot in FFileOrder do
    if (Slot.Id = AId) and Assigned(Slot.Focus) then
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

function TFrameHost.PinBookmarkFolder(const APath: string): TBookmarkPinOutcome;
var
  Pin: TBookmarkPin;
begin
  if APath = '' then
    Exit(bpoEmpty);
  for Pin in FBookmarkPins do
    if Assigned(Pin) then
      Exit(Pin(APath));
  Result := bpoFailed;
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
