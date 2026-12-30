unit FF2P.Presentation.CopyJobs;

interface

uses
  System.Classes,
  System.SysUtils,
  FF2P.Core.CommandRegistry,
  FF2P.Core.FileCommandContext,
  FF2P.Core.Operations,
  FF2P.Presentation.Copy;

type
  TCopyJobs = class(TInterfacedObject, ICopyJobs)
  private
    FDispatcher: ICommandDispatcher<TFileCommandContext, TNoOutput>;
  public
    constructor Create(const ADispatcher: ICommandDispatcher<TFileCommandContext, TNoOutput>);
    procedure Submit(const ACommandId: string; const ARequest: TFileCommandContext;
      const ACancellation: IOperationCancellation; const ACompleted: TCopyCompletion;
    const AProgress: IFileJobProgress);
  end;

implementation

constructor TCopyJobs.Create(const ADispatcher: ICommandDispatcher<TFileCommandContext, TNoOutput>);
begin
  inherited Create;
  FDispatcher := ADispatcher;
end;

procedure TCopyJobs.Submit(const ACommandId: string; const ARequest: TFileCommandContext;
  const ACancellation: IOperationCancellation; const ACompleted: TCopyCompletion;
    const AProgress: IFileJobProgress);
var
  Dispatcher: ICommandDispatcher<TFileCommandContext, TNoOutput>;
  CommandId: string;
  Request: TFileCommandContext;
  Context: TOperationContext;
  PauseControl: IOperationPause;
  Completed: TCopyCompletion;
  Outcome: TOperationOutcome;
begin
  Dispatcher := FDispatcher;
  CommandId := ACommandId;
  Request := ARequest;
  Context := Default(TOperationContext);
  Context.Cancellation := ACancellation;
  if Supports(ACancellation, IOperationPause, PauseControl) then
    Context.PauseControl := PauseControl;
  Context.SuppressProgressUi := ARequest.Background;
  Context.Unattended := ARequest.Background;
  Context.ReplaceConfirmed := ARequest.ReplaceConfirmed;
  Context.RenameConfirmed := ARequest.RenameConfirmed;
  Context.ConflictPolicy := ARequest.ConflictPolicy;
  Context.ItemPolicies := ARequest.ItemPolicies;
  Context.ItemNames := ARequest.ItemNames;
  Context.Transfer := ARequest.Transfer;
  if Assigned(AProgress) then
  begin
    Context.Progress := AProgress.WorkSink;
    Context.ItemProgress := AProgress.ItemSink;
    Context.FileProgress := AProgress.FileSink;
  end;
  Completed := ACompleted;
  TThread.CreateAnonymousThread(
    procedure
    var
      Output: TNoOutput;
    begin
      try
        Outcome := Dispatcher.Invoke(CommandId, Request, Context, Output);
      except
        on Error: Exception do
          Outcome := TOperationOutcome.Create(osFailed, Error.Message);
      end;
      TThread.ForceQueue(nil,
        procedure
        begin
          Completed(Outcome);
        end);
    end).Start;
end;

end.
