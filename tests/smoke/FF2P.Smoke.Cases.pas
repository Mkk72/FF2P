unit FF2P.Smoke.Cases;

interface

uses
  System.SysUtils,
  FF2P.Core.Operations,
  FF2P.Core.CommandSlot,
  FF2P.Core.FilePorts,
  FF2P.Presentation.Commands;

procedure RunSmoke;

implementation

type
  TDoubleOperation = class(TInterfacedObject, IOperation<Integer, Integer>)
    function Execute(const AInput: Integer; const AContext: TOperationContext;
      out AOutput: Integer): TOperationOutcome;
  end;

  TCounterOperation = class(TInterfacedObject, IOperation<Integer, TNoOutput>)
  public
    Value: Integer;
    function Execute(const AInput: Integer; const AContext: TOperationContext;
      out AOutput: TNoOutput): TOperationOutcome;
  end;

  TRecordingCopy = class(TInterfacedObject, IFileCopy)
  public
    SourcePath: string;
    DestinationPath: string;
    function Copy(const ARequest: TCopyRequest;
      const AContext: TOperationContext): TOperationOutcome;
  end;

  TRecordingTarget = class(TInterfacedObject, IResultTarget<Integer>)
  public
    Value: Integer;
    procedure ShowResult(const AOutput: Integer);
  end;

procedure Check(ACondition: Boolean; const AScenario: string);
begin
  if not ACondition then
    raise Exception.Create('FAIL: ' + AScenario);
  Writeln('PASS: ', AScenario);
end;

function TDoubleOperation.Execute(const AInput: Integer;
  const AContext: TOperationContext; out AOutput: Integer): TOperationOutcome;
begin
  AOutput := AInput * 2;
  Result := TOperationOutcome.Create(osSucceeded);
end;

function TCounterOperation.Execute(const AInput: Integer;
  const AContext: TOperationContext; out AOutput: TNoOutput): TOperationOutcome;
begin
  AOutput := Default(TNoOutput);
  Inc(Value, AInput);
  Result := TOperationOutcome.Create(osSucceeded);
end;

function TRecordingCopy.Copy(const ARequest: TCopyRequest;
  const AContext: TOperationContext): TOperationOutcome;
begin
  SourcePath := ARequest.Sources[0].Path;
  DestinationPath := ARequest.Destination.Path;
  Result := TOperationOutcome.Create(osSucceeded);
end;

procedure TRecordingTarget.ShowResult(const AOutput: Integer);
begin
  Value := AOutput;
end;

procedure RunSmoke;
var
  Slot: TCommandSlot<Integer, Integer>;
  Command: IOperation<Integer, Integer>;
  Presenter: TCommandPresenter<Integer, Integer>;
  TargetObject: TRecordingTarget;
  Target: IResultTarget<Integer>;
  CounterObject: TCounterOperation;
  Counter: IOperation<Integer, TNoOutput>;
  Context: TOperationContext;
  Outcome: TOperationOutcome;
  Output: Integer;
  EmptyOutput: TNoOutput;
  CopyObject: TRecordingCopy;
  FileCopy: IFileCopy;
  Request: TCopyRequest;
begin
  Context := Default(TOperationContext);
  Slot := TCommandSlot<Integer, Integer>.Create;
  Command := Slot;
  Outcome := Command.Execute(21, Context, Output);
  Check(Outcome.Status = osUnavailable, 'initially disconnected');

  Slot.Connect(TDoubleOperation.Create);
  Outcome := Command.Execute(21, Context, Output);
  Check((Outcome.Status = osSucceeded) and (Output = 42), 'headless invocation');

  TargetObject := TRecordingTarget.Create;
  Target := TargetObject;
  Presenter := TCommandPresenter<Integer, Integer>.Create(Command);
  try
    Outcome := Presenter.Invoke(21, Context, Target);
    Check((Outcome.Status = osSucceeded) and (TargetObject.Value = 42), 'explicit result target');

    Outcome := Presenter.Invoke(9, Context);
    Check((Outcome.Status = osSucceeded) and (TargetObject.Value = 42), 'optional result target');

    Slot.Disconnect;
    Outcome := Presenter.Invoke(9, Context, Target);
    Check((Outcome.Status = osUnavailable) and (TargetObject.Value = 42), 'disconnected target untouched');
  finally
    Presenter.Free;
  end;

  CounterObject := TCounterOperation.Create;
  Counter := CounterObject;
  Outcome := Counter.Execute(3, Context, EmptyOutput);
  Check((Outcome.Status = osSucceeded) and (CounterObject.Value = 3), 'internal change without output');
  CopyObject := TRecordingCopy.Create;
  FileCopy := CopyObject;
  SetLength(Request.Sources, 1);
  Request.Sources[0].ProviderId := 'local';
  Request.Sources[0].Path := 'C:\source\report.txt';
  Request.Destination.ProviderId := 'local';
  Request.Destination.Path := 'D:\destination';
  Outcome := FileCopy.Copy(Request, Context);
  Check((Outcome.Status = osSucceeded) and
    (CopyObject.SourcePath = 'C:\source\report.txt') and
    (CopyObject.DestinationPath = 'D:\destination'), 'file destination independent of UI');

  Writeln('Tests Found: 7; Passed: 7');
end;

end.
