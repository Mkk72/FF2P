unit FF2P.Windows.ShellProgress;

interface

uses
  System.SysUtils,
  System.Generics.Collections,
  Winapi.Windows,
  Winapi.ActiveX,
  Winapi.ShlObj,
  FF2P.Core.Operations,
  FF2P.Core.FilePorts,
  FF2P.Windows.Paths;

type
  TShellProgress = class(TInterfacedObject, IFileOperationProgressSink)
  private
    FContext: TOperationContext;
    FCompleted: Integer;
    FFailure: HRESULT;
    FCancelled: Boolean;
    FRequireRecycle: Boolean;
    FPermanentDelete: Boolean;
    FTracked: TDictionary<string, Byte>;
    FTrackedTotal, FTrackedProcessed, FTrackedSucceeded, FTrackedSkipped, FTrackedFailed: Integer;
    procedure ReportTrackedItem(const AItem: IShellItem; AResult: HRESULT);
    procedure TryReportTrackedItem(const AItem: IShellItem; AResult: HRESULT);
    function BeforeItem: HRESULT;
    function AfterItem(AResult: HRESULT): HRESULT;
    procedure RecordFailure(AResult: HRESULT);
  public
    constructor Create(const AContext: TOperationContext; ARequireRecycle: Boolean = False);
    destructor Destroy; override;
    procedure TrackItems(const AItems: TArray<TFileLocation>);
    function Outcome(APerform, AQuery: HRESULT; AAborted: Boolean): TOperationOutcome;

    function StartOperations: HRESULT; stdcall;
    function FinishOperations(hrResult: HRESULT): HRESULT; stdcall;
    function PreRenameItem(dwFlags: DWORD; const psiItem: IShellItem;
      pszNewName: LPCWSTR): HRESULT; stdcall;
    function PostRenameItem(dwFlags: DWORD; const psiItem: IShellItem;
      pszNewName: LPCWSTR; hrRename: HRESULT; const psiNewlyCreated: IShellItem): HRESULT; stdcall;
    function PreMoveItem(dwFlags: DWORD; const psiItem, psiDestinationFolder: IShellItem;
      pszNewName: LPCWSTR): HRESULT; stdcall;
    function PostMoveItem(dwFlags: DWORD; const psiItem, psiDestinationFolder: IShellItem;
      pszNewName: LPCWSTR; hrMove: HRESULT; const psiNewlyCreated: IShellItem): HRESULT; stdcall;
    function PreCopyItem(dwFlags: DWORD; const psiItem, psiDestinationFolder: IShellItem;
      pszNewName: LPCWSTR): HRESULT; stdcall;
    function PostCopyItem(dwFlags: DWORD; const psiItem, psiDestinationFolder: IShellItem;
      pszNewName: LPCWSTR; hrCopy: HRESULT; const psiNewlyCreated: IShellItem): HRESULT; stdcall;
    function PreDeleteItem(dwFlags: DWORD; const psiItem: IShellItem): HRESULT; stdcall;
    function PostDeleteItem(dwFlags: DWORD; const psiItem: IShellItem;
      hrDelete: HRESULT; const psiNewlyCreated: IShellItem): HRESULT; stdcall;
    function PreNewItem(dwFlags: DWORD; const psiDestinationFolder: IShellItem;
      pszNewName: LPCWSTR): HRESULT; stdcall;
    function PostNewItem(dwFlags: DWORD; const psiDestinationFolder: IShellItem;
      pszNewName, pszTemplateName: LPCWSTR; dwFileAttributes: DWORD;
      hrNew: HRESULT; const psiNewItem: IShellItem): HRESULT; stdcall;
    function UpdateProgress(iWorkTotal, iWorkSoFar: UINT): HRESULT; stdcall;
    function ResetTimer: HRESULT; stdcall;
    function PauseTimer: HRESULT; stdcall;
    function ResumeTimer: HRESULT; stdcall;
  end;

function ShellOutcome(AResult: HRESULT): TOperationOutcome;

implementation

const
  CancelledHRESULT = HRESULT($800704C7);
  CopyEngineUserCancelled = HRESULT($80270000);
  CopyEngineCancelled = HRESULT($80270001);
  CopyEngineUserSkipped = HRESULT($00270005);

function IsCancelled(AResult: HRESULT): Boolean;
begin
  Result := (AResult = CancelledHRESULT) or (AResult = E_ABORT) or
    (AResult = CopyEngineUserCancelled) or (AResult = CopyEngineCancelled);
end;

function ShellOutcome(AResult: HRESULT): TOperationOutcome;
var
  Code: DWORD;
begin
  if IsCancelled(AResult) then
    Exit(TOperationOutcome.Create(osCancelled));
  if Succeeded(AResult) then
    Exit(TOperationOutcome.Create(osSucceeded));

  Code := DWORD(AResult);
  if (Code and $FFFF0000) = $80070000 then
    Exit(WindowsFailure('Windows Shell', Code and $FFFF));

  Result := TOperationOutcome.Create(osFailed,
    Format('Windows Shell HRESULT 0x%.8x', [Code]));
end;

constructor TShellProgress.Create(const AContext: TOperationContext; ARequireRecycle: Boolean);
begin
  inherited Create;
  FContext := AContext;
  FRequireRecycle := ARequireRecycle;
end;

destructor TShellProgress.Destroy;
begin
  FTracked.Free;
  inherited;
end;

procedure TShellProgress.TrackItems(const AItems: TArray<TFileLocation>);
var
  Item: TFileLocation;
  Path: string;
begin
  if not Assigned(FContext.ItemProgress) or (Length(AItems) = 0) then
    Exit;
  FTracked := TDictionary<string, Byte>.Create;
  for Item in AItems do
  begin
    Path := ExcludeTrailingPathDelimiter(RequireLocalPath(Item)).ToUpperInvariant;
    FTracked.AddOrSetValue(Path, 0);
  end;
  FTrackedTotal := FTracked.Count;
  FContext.ItemProgress.ReportItems(0, FTrackedTotal, 0, 0, 0);
end;

procedure TShellProgress.ReportTrackedItem(const AItem: IShellItem; AResult: HRESULT);
var
  RawPath: PWideChar;
  Path: string;
begin
  if not Assigned(FTracked) or not Assigned(AItem) or IsCancelled(AResult) then
    Exit;
  RawPath := nil;
  try
    if Failed(AItem.GetDisplayName(SIGDN_FILESYSPATH, RawPath)) then
      Exit;
    Path := ExcludeTrailingPathDelimiter(string(RawPath)).ToUpperInvariant;
    if not FTracked.ContainsKey(Path) then
      Exit;
    FTracked.Remove(Path);
    Inc(FTrackedProcessed);
    if AResult = CopyEngineUserSkipped then
      Inc(FTrackedSkipped)
    else if Succeeded(AResult) then
      Inc(FTrackedSucceeded)
    else
      Inc(FTrackedFailed);
    FContext.ItemProgress.ReportItems(FTrackedProcessed, FTrackedTotal, FTrackedSucceeded,
      FTrackedSkipped, FTrackedFailed);
  finally
    CoTaskMemFree(RawPath);
  end;
end;

procedure TShellProgress.TryReportTrackedItem(const AItem: IShellItem; AResult: HRESULT);
begin
  try
    ReportTrackedItem(AItem, AResult);
  except
    on Exception do
    begin
      // Progress reporting must not interrupt an IFileOperation callback.
      FTracked.Free;
      FTracked := nil;
    end;
  end;
end;

procedure TShellProgress.RecordFailure(AResult: HRESULT);
begin
  if IsCancelled(AResult) then
    FCancelled := True
  else if Failed(AResult) and Succeeded(FFailure) then
    FFailure := AResult;
end;

function TShellProgress.BeforeItem: HRESULT;
begin
  try
    if CancellationRequested(FContext) then
    begin
      FCancelled := True;
      Exit(CancelledHRESULT);
    end;
    Result := S_OK;
  except
    FFailure := E_FAIL;
    Result := E_FAIL;
  end;
end;

function TShellProgress.AfterItem(AResult: HRESULT): HRESULT;
begin
  if AResult = CopyEngineUserSkipped then
    FCancelled := True
  else if Succeeded(AResult) then
    Inc(FCompleted)
  else
    RecordFailure(AResult);
  Result := S_OK;
end;

function TShellProgress.Outcome(APerform, AQuery: HRESULT;
  AAborted: Boolean): TOperationOutcome;
begin
  RecordFailure(APerform);
  RecordFailure(AQuery);
  if FPermanentDelete then
    Exit(TOperationOutcome.Create(osPartial, 'Windows deleted an item without recycling it'));
  if Failed(FFailure) then
    Result := ShellOutcome(FFailure)
  else if FCancelled or AAborted then
    Result := TOperationOutcome.Create(osCancelled)
  else
    Result := TOperationOutcome.Create(osSucceeded);

  if (FCompleted > 0) and (Result.Status <> osSucceeded) then
    Result.Status := osPartial;
end;

function TShellProgress.StartOperations: HRESULT;
begin
  Result := BeforeItem;
end;

function TShellProgress.FinishOperations(hrResult: HRESULT): HRESULT;
begin
  RecordFailure(hrResult);
  Result := S_OK;
end;

function TShellProgress.PreRenameItem(dwFlags: DWORD; const psiItem: IShellItem;
  pszNewName: LPCWSTR): HRESULT;
begin
  Result := BeforeItem;
end;

function TShellProgress.PostRenameItem(dwFlags: DWORD; const psiItem: IShellItem;
  pszNewName: LPCWSTR; hrRename: HRESULT; const psiNewlyCreated: IShellItem): HRESULT;
begin
  Result := AfterItem(hrRename);
end;

function TShellProgress.PreMoveItem(dwFlags: DWORD; const psiItem, psiDestinationFolder: IShellItem;
  pszNewName: LPCWSTR): HRESULT;
begin
  Result := BeforeItem;
end;

function TShellProgress.PostMoveItem(dwFlags: DWORD; const psiItem, psiDestinationFolder: IShellItem;
  pszNewName: LPCWSTR; hrMove: HRESULT; const psiNewlyCreated: IShellItem): HRESULT;
begin
  TryReportTrackedItem(psiItem, hrMove);
  Result := AfterItem(hrMove);
end;

function TShellProgress.PreCopyItem(dwFlags: DWORD; const psiItem, psiDestinationFolder: IShellItem;
  pszNewName: LPCWSTR): HRESULT;
begin
  Result := BeforeItem;
end;

function TShellProgress.PostCopyItem(dwFlags: DWORD; const psiItem, psiDestinationFolder: IShellItem;
  pszNewName: LPCWSTR; hrCopy: HRESULT; const psiNewlyCreated: IShellItem): HRESULT;
begin
  TryReportTrackedItem(psiItem, hrCopy);
  Result := AfterItem(hrCopy);
end;

function TShellProgress.PreDeleteItem(dwFlags: DWORD; const psiItem: IShellItem): HRESULT;
begin
  Result := BeforeItem;
end;

function TShellProgress.PostDeleteItem(dwFlags: DWORD; const psiItem: IShellItem;
  hrDelete: HRESULT; const psiNewlyCreated: IShellItem): HRESULT;
begin
  if FRequireRecycle and (hrDelete = S_OK) and not Assigned(psiNewlyCreated) then
  begin
    FPermanentDelete := True;
    Exit(E_FAIL);
  end;
  TryReportTrackedItem(psiItem, hrDelete);
  Result := AfterItem(hrDelete);
end;

function TShellProgress.PreNewItem(dwFlags: DWORD; const psiDestinationFolder: IShellItem;
  pszNewName: LPCWSTR): HRESULT;
begin
  Result := BeforeItem;
end;

function TShellProgress.PostNewItem(dwFlags: DWORD; const psiDestinationFolder: IShellItem;
  pszNewName, pszTemplateName: LPCWSTR; dwFileAttributes: DWORD;
  hrNew: HRESULT; const psiNewItem: IShellItem): HRESULT;
begin
  Result := AfterItem(hrNew);
end;

function TShellProgress.UpdateProgress(iWorkTotal, iWorkSoFar: UINT): HRESULT;
begin
  Result := BeforeItem;
  if Failed(Result) then
    Exit;

  if Assigned(FContext.Progress) then
    try
      FContext.Progress.Report(iWorkSoFar, iWorkTotal);
    except
      FFailure := E_FAIL;
      Result := E_FAIL;
    end;
end;

function TShellProgress.ResetTimer: HRESULT;
begin
  Result := S_OK;
end;

function TShellProgress.PauseTimer: HRESULT;
begin
  Result := S_OK;
end;

function TShellProgress.ResumeTimer: HRESULT;
begin
  Result := S_OK;
end;

end.
