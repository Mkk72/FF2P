unit FF2P.Core.CommandRegistry;

interface

uses
  System.SysUtils,
  System.Generics.Collections,
  System.SyncObjs,
  FF2P.Core.Operations;

type
  ICommandDispatcher<TInput, TOutput> = interface
    function Invoke(const AId: string; const AInput: TInput;
      const AContext: TOperationContext; out AOutput: TOutput): TOperationOutcome;
  end;

  TCommandRegistry<TInput, TOutput> = class(TInterfacedObject, ICommandDispatcher<TInput, TOutput>)
  private
    FLock: TCriticalSection;
    FHandlers: TDictionary<string, IOperation<TInput, TOutput>>;
  public
    constructor Create;
    destructor Destroy; override;
    function RegisterCommand(const AId: string;
      const AHandler: IOperation<TInput, TOutput>): Boolean;
    function UnregisterCommand(const AId: string): Boolean;
    function RegisteredIds: TArray<string>;
    function Invoke(const AId: string; const AInput: TInput;
      const AContext: TOperationContext; out AOutput: TOutput): TOperationOutcome;
  end;

implementation

constructor TCommandRegistry<TInput, TOutput>.Create;
begin
  inherited Create;
  FLock := TCriticalSection.Create;
  FHandlers := TDictionary<string, IOperation<TInput, TOutput>>.Create;
end;

destructor TCommandRegistry<TInput, TOutput>.Destroy;
begin
  FHandlers.Free;
  FLock.Free;
  inherited;
end;

function TCommandRegistry<TInput, TOutput>.RegisterCommand(const AId: string;
  const AHandler: IOperation<TInput, TOutput>): Boolean;
begin
  if AId.Trim.IsEmpty then
    raise EArgumentException.Create('A command requires an identifier');
  if AHandler = nil then
    raise EArgumentNilException.Create('AHandler');

  FLock.Acquire;
  try
    Result := FHandlers.TryAdd(AId, AHandler);
  finally
    FLock.Release;
  end;
end;

function TCommandRegistry<TInput, TOutput>.UnregisterCommand(const AId: string): Boolean;
var
  Handler: IOperation<TInput, TOutput>;
begin
  FLock.Acquire;
  try
    Result := FHandlers.TryGetValue(AId, Handler);
    if Result then
      FHandlers.Remove(AId);
  finally
    FLock.Release;
  end;
  // Release the retained reference outside the lock.
  Handler := nil;
end;

function TCommandRegistry<TInput, TOutput>.RegisteredIds: TArray<string>;
begin
  FLock.Acquire;
  try
    Result := FHandlers.Keys.ToArray;
  finally
    FLock.Release;
  end;
end;

function TCommandRegistry<TInput, TOutput>.Invoke(const AId: string;
  const AInput: TInput; const AContext: TOperationContext; out AOutput: TOutput): TOperationOutcome;
var
  Handler: IOperation<TInput, TOutput>;
  Found: Boolean;
begin
  AOutput := Default(TOutput);
  FLock.Acquire;
  try
    Found := FHandlers.TryGetValue(AId, Handler);
  finally
    FLock.Release;
  end;

  if not Found then
    Exit(TOperationOutcome.Create(osUnavailable, AId));
  if Assigned(AContext.Cancellation) and AContext.Cancellation.IsCancellationRequested then
    Exit(TOperationOutcome.Create(osCancelled));

  Result := Handler.Execute(AInput, AContext, AOutput);
end;

end.
