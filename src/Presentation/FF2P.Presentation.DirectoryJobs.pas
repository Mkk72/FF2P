unit FF2P.Presentation.DirectoryJobs;

interface

uses
  System.Classes,
  System.SysUtils,
  System.Threading,
  FF2P.Core.FileCommands,
  FF2P.Core.FilePorts,
  FF2P.Core.Operations,
  FF2P.Presentation.FilePanel;

type
  TDirectoryJobs = class(TInterfacedObject, IDirectoryJobs)
  private
    FOperation: IOperation<TFileLocation, TDirectoryContents>;
  public
    constructor Create(const AOperation: IOperation<TFileLocation, TDirectoryContents>);
    procedure Read(const ALocation: TFileLocation; const ACancellation: IOperationCancellation;
      const ACompleted: TDirectoryCompletion);
  end;

  TFolderSizeJobs = class(TInterfacedObject, IFolderSizeJobs)
  private
    FOperation: IOperation<TFileLocation, Int64>;
  public
    constructor Create(const AOperation: IOperation<TFileLocation, Int64>);
    procedure Measure(const ALocation: TFileLocation; const ACancellation: IOperationCancellation;
      const ACompleted: TFolderSizeCompletion);
  end;

  TBranchDirectoryJobs = class(TInterfacedObject, IBranchDirectoryJobs)
  private
    FOperation: IOperation<TFileLocation, TDirectoryContents>;
  public
    constructor Create(const AOperation: IOperation<TFileLocation, TDirectoryContents>);
    procedure ReadBranch(const ALocation: TFileLocation; const ACancellation: IOperationCancellation;
      const ACompleted: TDirectoryCompletion);
  end;

implementation

constructor TFolderSizeJobs.Create(const AOperation: IOperation<TFileLocation, Int64>);
begin
  inherited Create;
  FOperation := AOperation;
end;

procedure TFolderSizeJobs.Measure(const ALocation: TFileLocation;
  const ACancellation: IOperationCancellation; const ACompleted: TFolderSizeCompletion);
var
  Operation: IOperation<TFileLocation, Int64>;
  Location: TFileLocation;
  Context: TOperationContext;
  Completed: TFolderSizeCompletion;
  Outcome: TOperationOutcome;
  Size: Int64;
begin
  Operation := FOperation;
  Location := ALocation;
  Context.Cancellation := ACancellation;
  Completed := ACompleted;
  TTask.Run(
    procedure
    begin
      Size := 0;
      try
        Outcome := Operation.Execute(Location, Context, Size);
      except
        on Error: Exception do
          Outcome := TOperationOutcome.Create(osFailed, Error.Message);
      end;
      TThread.ForceQueue(nil,
        procedure
        begin
          Completed(Outcome, Size);
        end);
    end);
end;

constructor TDirectoryJobs.Create(const AOperation: IOperation<TFileLocation, TDirectoryContents>);
begin
  inherited Create;
  FOperation := AOperation;
end;

procedure TDirectoryJobs.Read(const ALocation: TFileLocation;
  const ACancellation: IOperationCancellation; const ACompleted: TDirectoryCompletion);
var
  Operation: IOperation<TFileLocation, TDirectoryContents>;
  Location: TFileLocation;
  Context: TOperationContext;
  Completed: TDirectoryCompletion;
  Outcome: TOperationOutcome;
  Contents: TDirectoryContents;
begin
  Operation := FOperation;
  Location := ALocation;
  Context.Cancellation := ACancellation;
  Completed := ACompleted;
  TTask.Run(
    procedure
    begin
      try
        Outcome := Operation.Execute(Location, Context, Contents);
      except
        on Error: Exception do
          Outcome := TOperationOutcome.Create(osFailed, Error.Message);
      end;
      TThread.ForceQueue(nil,
        procedure
        begin
          Completed(Outcome, Contents);
        end);
    end);
end;

constructor TBranchDirectoryJobs.Create(const AOperation: IOperation<TFileLocation, TDirectoryContents>);
begin
  inherited Create;
  FOperation := AOperation;
end;

procedure TBranchDirectoryJobs.ReadBranch(const ALocation: TFileLocation;
  const ACancellation: IOperationCancellation; const ACompleted: TDirectoryCompletion);
var
  Operation: IOperation<TFileLocation, TDirectoryContents>;
  Location: TFileLocation;
  Context: TOperationContext;
  Completed: TDirectoryCompletion;
  Outcome: TOperationOutcome;
  Contents: TDirectoryContents;
begin
  Operation := FOperation;
  Location := ALocation;
  Context.Cancellation := ACancellation;
  Completed := ACompleted;
  TTask.Run(
    procedure
    begin
      try
        Outcome := Operation.Execute(Location, Context, Contents);
      except
        on Error: Exception do
          Outcome := TOperationOutcome.Create(osFailed, Error.Message);
      end;
      TThread.ForceQueue(nil,
        procedure
        begin
          Completed(Outcome, Contents);
        end);
    end);
end;

end.
