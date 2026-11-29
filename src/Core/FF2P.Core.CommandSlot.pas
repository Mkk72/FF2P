unit FF2P.Core.CommandSlot;

interface

uses
  System.SyncObjs,
  FF2P.Core.Operations;

type
  TCommandSlot<TInput, TOutput> = class(TInterfacedObject, IOperation<TInput, TOutput>)
  private
    FLock: TCriticalSection;
    FHandler: IOperation<TInput, TOutput>;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Connect(const AHandler: IOperation<TInput, TOutput>);
    procedure Disconnect;
    function Execute(const AInput: TInput; const AContext: TOperationContext;
      out AOutput: TOutput): TOperationOutcome;
  end;

implementation

constructor TCommandSlot<TInput, TOutput>.Create;
begin
  inherited Create;
  FLock := TCriticalSection.Create;
end;

destructor TCommandSlot<TInput, TOutput>.Destroy;
begin
  FLock.Free;
  inherited;
end;

procedure TCommandSlot<TInput, TOutput>.Connect(
  const AHandler: IOperation<TInput, TOutput>);
var
  PreviousHandler: IOperation<TInput, TOutput>;
begin
  FLock.Acquire;
  try
    PreviousHandler := FHandler;
    FHandler := AHandler;
  finally
    FLock.Release;
  end;
  PreviousHandler := nil;
end;

procedure TCommandSlot<TInput, TOutput>.Disconnect;
begin
  Connect(nil);
end;

function TCommandSlot<TInput, TOutput>.Execute(const AInput: TInput;
  const AContext: TOperationContext; out AOutput: TOutput): TOperationOutcome;
var
  Handler: IOperation<TInput, TOutput>;
begin
  FLock.Acquire;
  try
    Handler := FHandler;
  finally
    FLock.Release;
  end;

  AOutput := Default(TOutput);
  if Handler = nil then
    Exit(TOperationOutcome.Create(osUnavailable));

  Result := Handler.Execute(AInput, AContext, AOutput);
end;

end.
