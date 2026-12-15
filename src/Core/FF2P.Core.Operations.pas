unit FF2P.Core.Operations;

interface

type
  TOperationStatus = (osSucceeded, osCancelled, osPartial, osFailed, osUnavailable);

  TOperationOutcome = record
    Status: TOperationStatus;
    MessageText: string;
    class function Create(AStatus: TOperationStatus;
      const AMessage: string = ''): TOperationOutcome; static;
  end;

  TNoOutput = record end;

  IOperationCancellation = interface
    function IsCancellationRequested: Boolean;
  end;

  IOperationProgress = interface
    procedure Report(ACompleted, ATotal: Int64);
  end;

  IOperationItemProgress = interface
    procedure ReportItems(AProcessed, ATotal, ASucceeded, ASkipped, AFailed: Integer);
  end;

  TOperationContext = record
    Cancellation: IOperationCancellation;
    Progress: IOperationProgress;
    ItemProgress: IOperationItemProgress;
    SuppressProgressUi: Boolean;
    Unattended: Boolean;
    ReplaceConfirmed: Boolean;
    RenameConfirmed: Boolean;
    function IsCancelled: Boolean;
  end;

  IOperation<TInput, TOutput> = interface
    function Execute(const AInput: TInput; const AContext: TOperationContext;
      out AOutput: TOutput): TOperationOutcome;
  end;

implementation

function TOperationContext.IsCancelled: Boolean;
begin
  Result := Assigned(Cancellation) and Cancellation.IsCancellationRequested;
end;

class function TOperationOutcome.Create(AStatus: TOperationStatus;
  const AMessage: string): TOperationOutcome;
begin
  Result.Status := AStatus;
  Result.MessageText := AMessage;
end;

end.
