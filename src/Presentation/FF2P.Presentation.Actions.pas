unit FF2P.Presentation.Actions;

interface

uses
  System.SysUtils,
  FF2P.Core.CommandRegistry,
  FF2P.Core.Operations,
  FF2P.Presentation.Skin,
  FF2P.Presentation.Toolbar;

type
  IActionDispatcher = ICommandDispatcher<TSkinBinding, TNoOutput>;
  TBindingSource = reference to function: TArray<TSkinBinding>;
  TBindingCallback = reference to procedure(const ABinding: TSkinBinding);

  IActionBarView = interface
    procedure ShowActions(const AButtons: TArray<TToolbarItem>; AOrientation: TActionOrientation;
      const AStyle: TToolbarAppearance);
    procedure ShowActionStatus(const AMessage: string);
  end;

  TBindingAction = class(TInterfacedObject, IOperation<TSkinBinding, TNoOutput>)
  private
    FRun: TBindingCallback;
  public
    constructor Create(const ARun: TBindingCallback);
    function Execute(const AInput: TSkinBinding; const AContext: TOperationContext;
      out AOutput: TNoOutput): TOperationOutcome;
  end;

  TActionBarPresenter = class
  private
    FView: IActionBarView;
    FDispatch: IActionDispatcher;
    FBindings: TBindingSource;
    FSpec: TFrameSpec;
    FStore: IToolbarStore;
    FRun: TToolbarRun;
    FItems: TArray<TToolbarItem>;
    FPage: TToolbarPage;
    FStyle: TToolbarAppearance;
    function StorageKey: string;
  public
    constructor Create(const AView: IActionBarView; const ADispatch: IActionDispatcher;
      const ABindings: TBindingSource; const ASpec: TFrameSpec;
      const AStore: IToolbarStore; const ARun: TToolbarRun; const ADefaults: TToolbarDefaults);
    procedure Refresh;
    procedure Activate(AIndex: Integer);
    procedure Replace(const AItems: TArray<TToolbarItem>; const AStyle: TToolbarAppearance);
    function SkinChoices: TArray<TToolbarChoice>;
    procedure SelectPage(APage: TToolbarPage);
    property Page: TToolbarPage read FPage;
    property Style: TToolbarAppearance read FStyle;
    property Items: TArray<TToolbarItem> read FItems;
  end;

function InvokeActionShortcut(const ADispatcher: IActionDispatcher; const ABindings: TArray<TSkinBinding>;
  const AKey: string; const AReport: TProc<string>): Boolean;
function ActionScrollReserve(AOrientation: TActionOrientation; AViewportWidth, AItemWidth,
  AScrollbarHeight: Single; ACount: Integer): Single;
function ToolbarHeightReserve(ACurrentHeight, APreviousReserve, AScrollbarReserve, AMinimumHeight: Single): Single;
function ToolbarSideWidth(AButtonWidth, AViewportWidth, AScrollbarWidth: Single): Single;

implementation

uses System.Math;

function ToolbarHeightReserve(ACurrentHeight, APreviousReserve, AScrollbarReserve, AMinimumHeight: Single): Single;
begin
  Result := AScrollbarReserve + Max(0, AMinimumHeight - (ACurrentHeight - APreviousReserve));
end;

function ToolbarSideWidth(AButtonWidth, AViewportWidth, AScrollbarWidth: Single): Single;
begin
  Result := Min(AButtonWidth, Max(0, AViewportWidth - AScrollbarWidth));
end;

function InvokeActionShortcut(const ADispatcher: IActionDispatcher; const ABindings: TArray<TSkinBinding>;
  const AKey: string; const AReport: TProc<string>): Boolean;
var
  Binding: TSkinBinding;
  Outcome: TOperationOutcome;
  Output: TNoOutput;
begin
  if (ADispatcher <> nil) and (AKey <> '') then
    for Binding in ABindings do
      if SameText(Binding.Key, AKey) then
      begin
        Outcome := ADispatcher.Invoke(Binding.CommandId, Binding, Default(TOperationContext), Output);
        if Outcome.Status <> osUnavailable then
        begin
          if (Outcome.MessageText <> '') and Assigned(AReport) then
            AReport(Outcome.MessageText);
          Exit(True);
        end;
      end;
  Result := False;
end;

function ActionScrollReserve(AOrientation: TActionOrientation; AViewportWidth, AItemWidth,
  AScrollbarHeight: Single; ACount: Integer): Single;
begin
  if AOrientation = aoVertical then
    Exit(0);
  Result := HorizontalScrollReserve(AViewportWidth, AItemWidth * ACount, AScrollbarHeight);
end;

constructor TBindingAction.Create(const ARun: TBindingCallback);
begin
  inherited Create;
  FRun := ARun;
end;

function TBindingAction.Execute(const AInput: TSkinBinding; const AContext: TOperationContext;
  out AOutput: TNoOutput): TOperationOutcome;
begin
  AOutput := Default(TNoOutput);
  FRun(AInput);
  Result := TOperationOutcome.Create(osSucceeded);
end;

constructor TActionBarPresenter.Create(const AView: IActionBarView;
  const ADispatch: IActionDispatcher; const ABindings: TBindingSource; const ASpec: TFrameSpec;
      const AStore: IToolbarStore; const ARun: TToolbarRun; const ADefaults: TToolbarDefaults);
var
  DefaultButton: TActionButton;
  Item: TToolbarItem;
  Saved: TArray<TToolbarItem>;
  SavedStyle: TToolbarAppearance;
begin
  inherited Create;
  FView := AView;
  FDispatch := ADispatch;
  FBindings := ABindings;
  FSpec := ASpec;
  FStore := AStore;
  FRun := ARun;
  FStyle := TToolbarAppearance.Defaults;
  for DefaultButton in FSpec.ActionButtons do
  begin
    Item := Default(TToolbarItem);
    Item.Kind := tkFF2P;
    Item.Target := 'skin:' + DefaultButton.Id;
    Item.Caption := DefaultButton.Caption;
    Item.Icon := DefaultButton.Icon;
    FItems := FItems + [Item];
  end;
  try
    if FStore.TryLoad(StorageKey, Saved, SavedStyle) then
    begin
      FItems := Saved;
      FStyle := SavedStyle;
    end
    else if Assigned(ADefaults) then
    begin
      Saved := ADefaults();
      if Length(Saved) > 0 then
      begin
        FStore.Save(StorageKey, Saved, FStyle);
        FItems := Saved;
      end;
    end;
  except
    on Error: Exception do
      FView.ShowActionStatus(Error.Message);
  end;
end;

function TActionBarPresenter.StorageKey: string;
begin
  Result := FSpec.SkinId + '/' + FSpec.Id;
end;

function TActionBarPresenter.SkinChoices: TArray<TToolbarChoice>;
var
  Button: TActionButton;
begin
  Result := nil;
  for Button in FSpec.ActionButtons do
    Result := Result + [TToolbarChoice.Make(tkFF2P, 'Skin', Button.Caption, 'skin:' + Button.Id)];
end;

procedure TActionBarPresenter.Replace(const AItems: TArray<TToolbarItem>;
  const AStyle: TToolbarAppearance);
begin
  FStore.Save(StorageKey, AItems, AStyle);
  FItems := Copy(AItems);
  FStyle := AStyle;
  Refresh;
end;

procedure TActionBarPresenter.Refresh;
begin
  FView.ShowActions(ToolbarPageItems(FItems, FPage), FSpec.ActionOrientation, FStyle);
end;

procedure TActionBarPresenter.SelectPage(APage: TToolbarPage);
begin
  FPage := APage;
  Refresh;
end;

procedure TActionBarPresenter.Activate(AIndex: Integer);
var
  Binding: TSkinBinding;
  EventId: string;
  Outcome: TOperationOutcome;
  Output: TNoOutput;
  VisibleItems: TArray<TToolbarItem>;
  Item: TToolbarItem;
  PageIndex: Integer;
begin
  VisibleItems := ToolbarPageItems(FItems, FPage);
  if (AIndex < 0) or (AIndex >= Length(VisibleItems)) then
    Exit;
  Item := VisibleItems[AIndex];
  try
    if Item.Target.StartsWith('panel:') and TryStrToInt(Item.Target.Substring(6), PageIndex) and
      (PageIndex >= Ord(Low(TToolbarPage))) and (PageIndex <= Ord(High(TToolbarPage))) then
    begin
      SelectPage(TToolbarPage(PageIndex));
      Exit;
    end;
    if not Item.Target.StartsWith('skin:') then
    begin
      FRun(Item);
      FView.ShowActionStatus('');
      Exit;
    end;
    EventId := Item.Target.Substring(5);
    for Binding in FBindings() do
      if (Binding.FrameId = FSpec.Id) and (Binding.EventId = EventId) then
      begin
        Outcome := FDispatch.Invoke(Binding.CommandId, Binding, Default(TOperationContext), Output);
        FView.ShowActionStatus(Outcome.MessageText);
        Exit;
      end;
    FView.ShowActionStatus('Action has no skin binding');
  except
    on Error: Exception do
      FView.ShowActionStatus(Error.Message);
  end;
end;

end.
