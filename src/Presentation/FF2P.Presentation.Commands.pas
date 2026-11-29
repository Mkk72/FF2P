unit FF2P.Presentation.Commands;

interface

uses
  FF2P.Core.Operations;

type
  IResultTarget<TOutput> = interface
    procedure ShowResult(const AOutput: TOutput);
  end;

  TCommandPresenter<TInput, TOutput> = class
  private
    FOperation: IOperation<TInput, TOutput>;
  public
    constructor Create(const AOperation: IOperation<TInput, TOutput>);
    function Invoke(const AInput: TInput; const AContext: TOperationContext;
      const ATarget: IResultTarget<TOutput> = nil): TOperationOutcome;
  end;

implementation

constructor TCommandPresenter<TInput, TOutput>.Create(
  const AOperation: IOperation<TInput, TOutput>);
begin
  inherited Create;
  FOperation := AOperation;
end;

function TCommandPresenter<TInput, TOutput>.Invoke(const AInput: TInput;
  const AContext: TOperationContext; const ATarget: IResultTarget<TOutput>): TOperationOutcome;
var
  Output: TOutput;
begin
  Result := FOperation.Execute(AInput, AContext, Output);
  if (Result.Status = osSucceeded) and (ATarget <> nil) then
    ATarget.ShowResult(Output);
end;

end.
