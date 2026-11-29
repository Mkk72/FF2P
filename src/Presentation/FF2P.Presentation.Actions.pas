unit FF2P.Presentation.Actions;

interface

uses
  System.SysUtils,
  FF2P.Core.CommandRegistry,
  FF2P.Core.Operations,
  FF2P.Presentation.Skin;

type
  IActionDispatcher = ICommandDispatcher<TSkinBinding, TNoOutput>;
  TBindingSource = reference to function: TArray<TSkinBinding>;
  TBindingCallback = reference to procedure(const ABinding: TSkinBinding);

  IActionBarView = interface
    procedure ShowActions(const AButtons: TArray<TActionButton>; AOrientation: TActionOrientation);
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
  public
    constructor Create(const AView: IActionBarView; const ADispatch: IActionDispatcher;
      const ABindings: TBindingSource; const ASpec: TFrameSpec);
    procedure Refresh;
    procedure Activate(AIndex: Integer);
  end;

implementation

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
  const ADispatch: IActionDispatcher; const ABindings: TBindingSource; const ASpec: TFrameSpec);
begin
  inherited Create;
  FView := AView;
  FDispatch := ADispatch;
  FBindings := ABindings;
  FSpec := ASpec;
end;

procedure TActionBarPresenter.Refresh;
begin
  FView.ShowActions(FSpec.ActionButtons, FSpec.ActionOrientation);
end;

procedure TActionBarPresenter.Activate(AIndex: Integer);
var
  Binding: TSkinBinding;
  EventId: string;
  Outcome: TOperationOutcome;
  Output: TNoOutput;
begin
  if (AIndex < 0) or (AIndex >= Length(FSpec.ActionButtons)) then
    Exit;
  EventId := FSpec.ActionButtons[AIndex].Id;
  for Binding in FBindings() do
    if (Binding.FrameId = FSpec.Id) and (Binding.EventId = EventId) then
    begin
      Outcome := FDispatch.Invoke(Binding.CommandId, Binding, Default(TOperationContext), Output);
      FView.ShowActionStatus(Outcome.MessageText);
      Exit;
    end;
  FView.ShowActionStatus('Action has no skin binding');
end;

end.
