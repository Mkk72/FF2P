unit FF2P.Presentation.Search;

interface

uses
  FF2P.Core.FilePorts,
  FF2P.Core.FileSearch,
  FF2P.Core.Operations,
  FF2P.Presentation.Cancellation;

const
  SearchFilesCommandId = 'files.search';

type
  TSearchCompletion = reference to procedure(const AOutcome: TOperationOutcome;
    const AEntries: TArray<TFileEntry>);

  ISearchJobs = interface
    procedure Submit(const AQuery: TFileSearchRequest; const ACancellation: IOperationCancellation;
      const ACompleted: TSearchCompletion);
  end;

  ISearchView = interface
    procedure SearchStarted;
    procedure SearchFinished(const AOutcome: TOperationOutcome; const AEntries: TArray<TFileEntry>);
  end;

  TThreadSearchJobs = class(TInterfacedObject, ISearchJobs)
  private
    FOperation: IOperation<TFileSearchRequest, TArray<TFileEntry>>;
  public
    constructor Create(const AOperation: IOperation<TFileSearchRequest, TArray<TFileEntry>>);
    procedure Submit(const AQuery: TFileSearchRequest; const ACancellation: IOperationCancellation;
      const ACompleted: TSearchCompletion);
  end;

  TSearchPresenter = class
  private
    FView: ISearchView;
    FJobs: ISearchJobs;
    FLifetime, FPending: ICancellationSource;
    FResults: TArray<TFileEntry>;
  public
    constructor Create(const AView: ISearchView; const AJobs: ISearchJobs);
    destructor Destroy; override;
    procedure Run(const AQuery: TFileSearchRequest);
    procedure Cancel;
    function Results: TArray<TFileEntry>;
  end;

implementation

uses
  System.Classes,
  System.SysUtils;

constructor TThreadSearchJobs.Create(const AOperation: IOperation<TFileSearchRequest, TArray<TFileEntry>>);
begin
  inherited Create;
  FOperation := AOperation;
end;

procedure TThreadSearchJobs.Submit(const AQuery: TFileSearchRequest;
  const ACancellation: IOperationCancellation; const ACompleted: TSearchCompletion);
var
  Context: TOperationContext;
  Query: TFileSearchRequest;
  Completed: TSearchCompletion;
  Operation: IOperation<TFileSearchRequest, TArray<TFileEntry>>;
  Outcome: TOperationOutcome;
  Entries: TArray<TFileEntry>;
begin
  Context := Default(TOperationContext);
  Context.Cancellation := ACancellation;
  Query := AQuery;
  Completed := ACompleted;
  Operation := FOperation;
  TThread.CreateAnonymousThread(
    procedure
    begin
      try
        Outcome := Operation.Execute(Query, Context, Entries);
      except
        on Error: Exception do
          Outcome := TOperationOutcome.Create(osFailed, Error.Message);
      end;
      TThread.ForceQueue(nil,
        procedure
        begin
          Completed(Outcome, Entries);
        end);
    end).Start;
end;

constructor TSearchPresenter.Create(const AView: ISearchView; const AJobs: ISearchJobs);
begin
  inherited Create;
  FView := AView;
  FJobs := AJobs;
  FLifetime := TCancellationSource.Create;
end;

destructor TSearchPresenter.Destroy;
begin
  FLifetime.Cancel;
  Cancel;
  inherited;
end;

procedure TSearchPresenter.Run(const AQuery: TFileSearchRequest);
var
  Token, Lifetime: ICancellationSource;
begin
  Cancel;
  Token := TCancellationSource.Create;
  Lifetime := FLifetime;
  FPending := Token;
  FResults := nil;
  FView.SearchStarted;
  FJobs.Submit(AQuery, Token,
    procedure(const Outcome: TOperationOutcome; const Entries: TArray<TFileEntry>)
    begin
      if Lifetime.IsCancellationRequested or (FPending <> Token) then
        Exit;
      FPending := nil;
      if not Token.IsCancellationRequested and (Outcome.Status in [osSucceeded, osPartial]) then
      begin
        FResults := Entries;
        FView.SearchFinished(Outcome, Entries);
      end
      else if Token.IsCancellationRequested then
        FView.SearchFinished(TOperationOutcome.Create(osCancelled), nil)
      else
        FView.SearchFinished(Outcome, nil);
    end);
end;

procedure TSearchPresenter.Cancel;
begin
  if Assigned(FPending) then
    FPending.Cancel;
end;

function TSearchPresenter.Results: TArray<TFileEntry>;
begin
  Result := Copy(FResults);
end;

end.
