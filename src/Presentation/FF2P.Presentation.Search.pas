unit FF2P.Presentation.Search;

interface

uses
  FF2P.Core.FilePorts,
  FF2P.Core.FileSearch,
  FF2P.Core.Operations,
  System.SysUtils,
  System.Generics.Collections,
  FF2P.Presentation.TemplatePicker,
  FF2P.Presentation.Cancellation;

const
  SearchFilesCommandId = 'files.search';

type
  TSearchDateMode = (sdmBetween, sdmNewer, sdmOlder);
  TSearchDateUnit = (sduDays, sduWeeks, sduMonths, sduYears);
  TSearchSizeOperator = (ssoEqual, ssoLess, ssoGreater);
  TSearchSizeUnit = (ssuBytes, ssuKb, ssuMb, ssuGb);

  TSearchCriteriaInput = record
    Depth, MinBytes, MaxBytes, FirstDay, LastDay: string;
    RequiredAttributes: TFileAttributes;
    DateMode: TSearchDateMode;
    DateValue: string;
    DateUnit: TSearchDateUnit;
    SizeOperator: TSearchSizeOperator;
    SizeValue: string;
    SizeUnit: TSearchSizeUnit;
    IncludeDirectories: Boolean;
    DuplicateByName, DuplicateBySize, DuplicateByContent: Boolean;
  end;

  TSearchTemplate = record
    Name, Path, Mask, Content: string;
    Recursive, MatchCase: Boolean;
    NameRegex: Boolean;
    ContentOptions: TContentSearchOptions;
    Criteria: TSearchCriteriaInput;
  end;

  ISearchTemplateStore = interface
    function Names: TArray<string>;
    function TryLoad(const AName: string; out ATemplate: TSearchTemplate): Boolean;
    procedure Save(const ATemplate: TSearchTemplate);
    procedure Remove(const AName: string);
  end;

  IFileFilterPresetStore = interface
    function Names: TArray<string>;
    function TryLoad(const AName: string; out AMask: string): Boolean;
    procedure Save(const AName, AMask: string);
    procedure Remove(const AName: string);
  end;

  TSearchHistoryField = (shMask, shRoot, shText);
  TSearchHistoryValues = array[TSearchHistoryField] of string;

  ISearchHistoryStore = interface
    function Values(AField: TSearchHistoryField): TArray<string>;
    procedure Remember(const AValues: TSearchHistoryValues);
  end;

  TSearchCompletion = reference to procedure(const AOutcome: TOperationOutcome;
    const AEntries: TArray<TFileEntry>);
  TSearchPreviewHandler = reference to function(const AEntry: TFileEntry;
    const AText: string; const AOptions: TContentSearchOptions;
    AMatchCase: Boolean): TOperationOutcome;

  ISearchJobs = interface
    procedure Submit(const AQuery: TFileSearchRequest; const ACancellation: IOperationCancellation;
      const ACompleted: TSearchCompletion);
  end;

  ISearchView = interface
    procedure SearchStarted;
    procedure SearchVisiting(const APath: string);
    procedure SearchMatched(const AEntry: TFileEntry);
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
    FTemplates: ISearchTemplateStore;
    FHistory: ISearchHistoryStore;
    FLifetime, FPending: ICancellationSource;
    FResults: TArray<TFileEntry>;
    FShownMatches: TList<TFileEntry>;
  public
    constructor Create(const AView: ISearchView; const AJobs: ISearchJobs;
      const ATemplates: ISearchTemplateStore = nil; const AHistory: ISearchHistoryStore = nil);
    destructor Destroy; override;
    procedure Run(const AQuery: TFileSearchRequest);
    procedure Cancel;
    function History(AField: TSearchHistoryField): TArray<string>;
    procedure Remember(const AValues: TSearchHistoryValues);
    function Results: TArray<TFileEntry>;
    function TryResult(AIndex: Integer; out AEntry: TFileEntry): Boolean;
    function TemplatePicker(const ACapture: TFunc<TSearchTemplate>;
      const AApply: TProc<TSearchTemplate>): TTemplatePickerActions;
    function TemplateNames: TArray<string>;
    function LoadTemplate(const AName: string; out ATemplate: TSearchTemplate): Boolean;
    procedure SaveTemplate(const ATemplate: TSearchTemplate);
    procedure RemoveTemplate(const AName: string);
  end;

function TrySearchCriteria(const AInput: TSearchCriteriaInput; out ACriteria: TFileSearchCriteria): Boolean;

function RememberSearchValue(const AHistory: TArray<string>; const AValue: string;
  ALimit: Integer; ACaseSensitive: Boolean): TArray<string>;

function FileFilterTemplatePicker(const AStore: IFileFilterPresetStore; const AMask: string;
  const AApply: TProc<string>): TTemplatePickerActions;

implementation

uses
  System.Classes, System.DateUtils,
  FF2P.Presentation.FileView;

type
  TSearchProgressEvents = class(TInterfacedObject, ISearchProgress)
  private
    FVisit: TProc<string>;
    FMatch: TProc<TFileEntry>;
  public
    constructor Create(const AVisit: TProc<string>; const AMatch: TProc<TFileEntry>);
    procedure Visit(const APath: string);
    procedure Match(const AEntry: TFileEntry);
  end;

  TMainThreadSearchProgress = class(TInterfacedObject, ISearchProgress)
  private
    FProgress: ISearchProgress;
  public
    constructor Create(const AProgress: ISearchProgress);
    procedure Visit(const APath: string);
    procedure Match(const AEntry: TFileEntry);
  end;

constructor TSearchProgressEvents.Create(const AVisit: TProc<string>; const AMatch: TProc<TFileEntry>);
begin
  inherited Create;
  FVisit := AVisit;
  FMatch := AMatch;
end;

procedure TSearchProgressEvents.Visit(const APath: string);
begin
  FVisit(APath);
end;

procedure TSearchProgressEvents.Match(const AEntry: TFileEntry);
begin
  FMatch(AEntry);
end;

constructor TMainThreadSearchProgress.Create(const AProgress: ISearchProgress);
begin
  inherited Create;
  FProgress := AProgress;
end;

procedure TMainThreadSearchProgress.Visit(const APath: string);
begin
  TThread.Synchronize(nil,
    procedure
    begin
      FProgress.Visit(APath);
    end);
end;

procedure TMainThreadSearchProgress.Match(const AEntry: TFileEntry);
begin
  TThread.Synchronize(nil,
    procedure
    begin
      FProgress.Match(AEntry);
    end);
end;

function ParseOptionalSize(const AText: string; out AValue: Int64; out APresent: Boolean): Boolean;
begin
  APresent := AText.Trim <> '';
  Result := not APresent or (TryStrToInt64(AText.Trim, AValue) and (AValue >= 0));
end;

function ParseOptionalDay(const AText: string; out AValue: TDateTime): Boolean;
var
  Value: string;
  Year, Month, Day: Integer;
begin
  AValue := 0;
  Value := AText.Trim;
  if Value = '' then
    Exit(True);
  Result := (Length(Value) = 10) and (Value[5] = '-') and (Value[8] = '-') and
    TryStrToInt(Copy(Value, 1, 4), Year) and TryStrToInt(Copy(Value, 6, 2), Month) and
    TryStrToInt(Copy(Value, 9, 2), Day) and (Year >= 1900) and
    (Year < 9999) and (Month >= 1) and (Month <= 12) and (Day >= 1) and (Day <= 31) and
    TryEncodeDate(Year, Month, Day, AValue);
end;

function ParseRelativeDate(const AText: string; AUnit: TSearchDateUnit;
  out AValue: TDateTime): Boolean;
var
  Count: Integer;
begin
  AValue := 0;
  Result := TryStrToInt(AText.Trim, Count) and (Count >= 0);
  if not Result then
    Exit;
  AValue := Now;
  case AUnit of
    sduDays: AValue := IncDay(AValue, -Count);
    sduWeeks: AValue := IncWeek(AValue, -Count);
    sduMonths: AValue := IncMonth(AValue, -Count);
    sduYears: AValue := IncYear(AValue, -Count);
  end;
end;

function SizeUnitMultiplier(AUnit: TSearchSizeUnit): Int64;
begin
  case AUnit of
    ssuBytes: Result := 1;
    ssuKb: Result := 1024;
    ssuMb: Result := 1024 * 1024;
    ssuGb: Result := 1024 * 1024 * 1024;
  else
    Result := 1;
  end;
end;

function TrySearchCriteria(const AInput: TSearchCriteriaInput; out ACriteria: TFileSearchCriteria): Boolean;
var
  FirstDay, LastDay, RelativeDate: TDateTime;
  SizeValue: Int64;
  Multiplier: Int64;
begin
  ACriteria := Default(TFileSearchCriteria);
  Result := ((AInput.Depth.Trim = '') or
    (TryStrToInt(AInput.Depth, ACriteria.MaxDepth) and (ACriteria.MaxDepth >= 0))) and
    ParseOptionalSize(AInput.MinBytes, ACriteria.MinBytes, ACriteria.HasMinBytes) and
    ParseOptionalSize(AInput.MaxBytes, ACriteria.MaxBytes, ACriteria.HasMaxBytes) and
    (not (ACriteria.HasMinBytes and ACriteria.HasMaxBytes) or (ACriteria.MinBytes <= ACriteria.MaxBytes)) and
    ParseOptionalDay(AInput.FirstDay, FirstDay) and ParseOptionalDay(AInput.LastDay, LastDay) and
    ((FirstDay = 0) or (LastDay = 0) or (FirstDay <= LastDay));
  if not Result then
    Exit;
  if AInput.SizeValue.Trim <> '' then
  begin
    Result := TryStrToInt64(AInput.SizeValue.Trim, SizeValue) and (SizeValue >= 0);
    if not Result then
      Exit;
    Multiplier := SizeUnitMultiplier(AInput.SizeUnit);
    if (SizeValue > High(Int64) div Multiplier) then
      Exit(False);
    SizeValue := SizeValue * Multiplier;
    case AInput.SizeOperator of
      ssoEqual:
        begin
          ACriteria.MinBytes := SizeValue;
          ACriteria.MaxBytes := SizeValue;
          ACriteria.HasMinBytes := True;
          ACriteria.HasMaxBytes := True;
        end;
      ssoLess:
        begin
          ACriteria.MinBytes := 0;
          ACriteria.MaxBytes := SizeValue - 1;
          ACriteria.HasMinBytes := False;
          ACriteria.HasMaxBytes := True;
        end;
      ssoGreater:
        begin
          ACriteria.MinBytes := SizeValue + 1;
          ACriteria.MaxBytes := 0;
          ACriteria.HasMinBytes := True;
          ACriteria.HasMaxBytes := False;
        end;
    end;
  end;
  case AInput.DateMode of
    sdmBetween:
      begin
        if FirstDay <> 0 then
          ACriteria.ModifiedFrom := TTimeZone.Local.ToUniversalTime(FirstDay);
        if LastDay <> 0 then
          ACriteria.ModifiedBefore := TTimeZone.Local.ToUniversalTime(IncDay(LastDay));
      end;
    sdmNewer:
      begin
        if not ParseRelativeDate(AInput.DateValue, AInput.DateUnit, RelativeDate) then
          Exit(False);
        ACriteria.ModifiedFrom := TTimeZone.Local.ToUniversalTime(RelativeDate);
      end;
    sdmOlder:
      begin
        if not ParseRelativeDate(AInput.DateValue, AInput.DateUnit, RelativeDate) then
          Exit(False);
        ACriteria.ModifiedBefore := TTimeZone.Local.ToUniversalTime(RelativeDate);
      end;
  end;
  ACriteria.IncludeDirectories := AInput.IncludeDirectories;
  ACriteria.RequiredAttributes := AInput.RequiredAttributes;
end;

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
  if Assigned(Query.Progress) then
    Query.Progress := TMainThreadSearchProgress.Create(Query.Progress);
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

constructor TSearchPresenter.Create(const AView: ISearchView; const AJobs: ISearchJobs;
  const ATemplates: ISearchTemplateStore; const AHistory: ISearchHistoryStore);
begin
  inherited Create;
  FView := AView;
  FJobs := AJobs;
  FTemplates := ATemplates;
  FHistory := AHistory;
  FLifetime := TCancellationSource.Create;
  FShownMatches := TList<TFileEntry>.Create;
end;

destructor TSearchPresenter.Destroy;
begin
  FLifetime.Cancel;
  Cancel;
  FShownMatches.Free;
  inherited;
end;

procedure TSearchPresenter.Run(const AQuery: TFileSearchRequest);
var
  Token, Lifetime: ICancellationSource;
  Query: TFileSearchRequest;
begin
  Cancel;
  Token := TCancellationSource.Create;
  Lifetime := FLifetime;
  FPending := Token;
  FResults := nil;
  FShownMatches.Clear;
  Query := AQuery;
  Query.Progress := TSearchProgressEvents.Create(
    procedure(APath: string)
    begin
      if Lifetime.IsCancellationRequested or Token.IsCancellationRequested then
        Exit;
      if FPending = Token then
        FView.SearchVisiting(APath);
    end,
    procedure(AEntry: TFileEntry)
    begin
      if Lifetime.IsCancellationRequested or Token.IsCancellationRequested then
        Exit;
      if FPending = Token then
      begin
        FShownMatches.Add(AEntry);
        FView.SearchMatched(AEntry);
      end;
    end);
  FView.SearchStarted;
  FJobs.Submit(Query, Token,
    procedure(const Outcome: TOperationOutcome; const Entries: TArray<TFileEntry>)
    var
      FinalOutcome: TOperationOutcome;
    begin
      if Lifetime.IsCancellationRequested or (FPending <> Token) then
        Exit;
      FPending := nil;
      FinalOutcome := Outcome;
      if Token.IsCancellationRequested then
        FinalOutcome := TOperationOutcome.Create(osCancelled);
      if FinalOutcome.Status = osCancelled then
        FResults := FShownMatches.ToArray
      else if FinalOutcome.Status in [osSucceeded, osPartial] then
        FResults := Entries;
      FShownMatches.Clear;
      FView.SearchFinished(FinalOutcome, FResults);
    end);
end;

procedure TSearchPresenter.Cancel;
begin
  if Assigned(FPending) then
    FPending.Cancel;
end;

function TSearchPresenter.History(AField: TSearchHistoryField): TArray<string>;
begin
  Result := nil;
  if Assigned(FHistory) then
    Result := FHistory.Values(AField);
end;

procedure TSearchPresenter.Remember(const AValues: TSearchHistoryValues);
begin
  if Assigned(FHistory) then
    FHistory.Remember(AValues);
end;

function TSearchPresenter.Results: TArray<TFileEntry>;
begin
  Result := Copy(FResults);
end;

function TSearchPresenter.TryResult(AIndex: Integer; out AEntry: TFileEntry): Boolean;
begin
  Result := (AIndex >= 0) and (AIndex < Length(FResults));
  if Result then
    AEntry := FResults[AIndex];
end;

function TSearchPresenter.TemplatePicker(const ACapture: TFunc<TSearchTemplate>;
  const AApply: TProc<TSearchTemplate>): TTemplatePickerActions;
begin
  Result.Names := TemplateNames;
  Result.Preview :=
    function(AName: string): string
    var
      Template: TSearchTemplate;
    begin
      if LoadTemplate(AName, Template) then
        Exit(Template.Mask);
      Result := '';
    end;
  Result.Load :=
    procedure(AName: string)
    var
      Template: TSearchTemplate;
    begin
      if LoadTemplate(AName, Template) then
        AApply(Template);
    end;
  Result.Save :=
    procedure(AName: string)
    var
      Template: TSearchTemplate;
    begin
      Template := ACapture();
      Template.Name := AName;
      SaveTemplate(Template);
    end;
  Result.Remove :=
    procedure(AName: string)
    begin
      RemoveTemplate(AName);
    end;
end;

function RememberSearchValue(const AHistory: TArray<string>; const AValue: string;
  ALimit: Integer; ACaseSensitive: Boolean): TArray<string>;
var
  Value, Previous: string;
begin
  Result := nil;
  if ALimit <= 0 then
    Exit;
  Value := AValue;
  if not ACaseSensitive then
    Value := Value.Trim;
  if Value <> '' then
    Result := [Value];
  for Previous in AHistory do
  begin
    if Length(Result) >= ALimit then
      Break;
    if (ACaseSensitive and (Previous <> Value)) or
      (not ACaseSensitive and not SameText(Previous, Value)) then
      Result := Result + [Previous];
  end;
end;

function FileFilterTemplatePicker(const AStore: IFileFilterPresetStore; const AMask: string;
  const AApply: TProc<string>): TTemplatePickerActions;
begin
  Result.Names :=
    function: TArray<string>
    begin
      Result := AStore.Names;
    end;
  Result.Preview :=
    function(AName: string): string
    var
      Mask: string;
    begin
      if (AName <> '') and AStore.TryLoad(AName, Mask) then
        Exit(Mask);
      Result := '';
    end;
  Result.Load :=
    procedure(AName: string)
    var
      Mask: string;
    begin
      if AStore.TryLoad(AName, Mask) then
        AApply(Mask);
    end;
  Result.Save :=
    procedure(AName: string)
    var
      Settings: TFileViewSettings;
    begin
      Settings := DefaultFileViewSettings;
      Settings.Pattern := AMask;
      VisibleEntries(nil, Settings);
      AStore.Save(AName, AMask);
    end;
  Result.Remove :=
    procedure(AName: string)
    begin
      AStore.Remove(AName);
    end;
end;

function TSearchPresenter.TemplateNames: TArray<string>;
begin
  if not Assigned(FTemplates) then
    Exit(nil);
  Result := FTemplates.Names;
end;

function TSearchPresenter.LoadTemplate(const AName: string; out ATemplate: TSearchTemplate): Boolean;
begin
  Result := Assigned(FTemplates) and (AName <> '') and FTemplates.TryLoad(AName, ATemplate);
end;

procedure TSearchPresenter.SaveTemplate(const ATemplate: TSearchTemplate);
var
  Criteria: TFileSearchCriteria;
begin
  if not TrySearchCriteria(ATemplate.Criteria, Criteria) then
    raise EArgumentException.Create('Invalid search criteria');
  if Assigned(FTemplates) then
    FTemplates.Save(ATemplate);
end;

procedure TSearchPresenter.RemoveTemplate(const AName: string);
begin
  if Assigned(FTemplates) and (AName <> '') then
    FTemplates.Remove(AName);
end;

end.
