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

  IOperationFileProgress = interface
    procedure ReportFile(const AName: string; ACompleted, ATotal: Int64);
  end;

  TConflictPolicy = (cpKeepBoth, cpReplace, cpSkip, cpReplaceOlder);

  IOperationPause = interface
    ['{6C3B2A95-4F5E-4A36-9E5B-3B0A4B2E6C71}']
    procedure Pause;
    procedure Resume;
    function IsPaused: Boolean;
  end;

  TTransferOptions = record
    FileMask: string;
    VerifyCrc, CopyNtfsPermissions: Boolean;
    function Enabled: Boolean;
  end;

  TOperationContext = record
    Transfer: TTransferOptions;
    Cancellation: IOperationCancellation;
    Progress: IOperationProgress;
    ItemProgress: IOperationItemProgress;
    FileProgress: IOperationFileProgress;
    PauseControl: IOperationPause;
    SuppressProgressUi: Boolean;
    Unattended: Boolean;
    ReplaceConfirmed: Boolean;
    RenameConfirmed: Boolean;
    ConflictPolicy: TConflictPolicy;
    ItemPolicies: TArray<TConflictPolicy>;
    ItemNames: TArray<string>;
    function IsCancelled: Boolean;
  end;

  IOperation<TInput, TOutput> = interface
    function Execute(const AInput: TInput; const AContext: TOperationContext;
      out AOutput: TOutput): TOperationOutcome;
  end;

function EffectiveConflictPolicy(const AContext: TOperationContext; AIndex: Integer): TConflictPolicy;
function EffectiveItemName(const AContext: TOperationContext; AIndex: Integer): string;

implementation

function TTransferOptions.Enabled: Boolean;
begin
  Result := (FileMask <> '') or VerifyCrc or CopyNtfsPermissions;
end;

function TOperationContext.IsCancelled: Boolean;
begin
  Result := Assigned(Cancellation) and Cancellation.IsCancellationRequested;
end;

function EffectiveConflictPolicy(const AContext: TOperationContext; AIndex: Integer): TConflictPolicy;
begin
  if (AIndex >= 0) and (AIndex < Length(AContext.ItemPolicies)) then
    Result := AContext.ItemPolicies[AIndex]
  else
    Result := AContext.ConflictPolicy;
end;

function EffectiveItemName(const AContext: TOperationContext; AIndex: Integer): string;
begin
  if (AIndex >= 0) and (AIndex < Length(AContext.ItemNames)) then
    Result := AContext.ItemNames[AIndex]
  else
    Result := '';
end;

class function TOperationOutcome.Create(AStatus: TOperationStatus;
  const AMessage: string): TOperationOutcome;
begin
  Result.Status := AStatus;
  Result.MessageText := AMessage;
end;

end.
