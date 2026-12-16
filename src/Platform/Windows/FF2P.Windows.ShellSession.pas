unit FF2P.Windows.ShellSession;

interface

uses
  System.SysUtils,
  System.Win.ComObj,
  Winapi.Windows,
  Winapi.ActiveX,
  Winapi.ShlObj,
  Winapi.ShellAPI,
  FF2P.Core.FilePorts,
  FF2P.Core.Operations,
  FF2P.Windows.Paths,
  FF2P.Windows.ShellProgress;

type
  TShellUiMode = (suHeadless, suInteractive);

  TShellSettings = record
    UiMode: TShellUiMode;
    OwnerWindow: HWND;
    MutationRoot: string;
  end;

  TShellQueue = reference to procedure(const AOperation: IFileOperation);

const
  ShellRecycleOnDelete = $00080000;

function ShellItem(const ALocation: TFileLocation): IShellItem;
function RunShellBatch(const ASettings: TShellSettings; AFlags: DWORD;
  const AContext: TOperationContext; const AQueue: TShellQueue;
  const ATrackedItems: TArray<TFileLocation> = nil): TOperationOutcome;

implementation

const
  ShellEarlyFailure = $00100000;

function ShellItem(const ALocation: TFileLocation): IShellItem;
var
  Path: string;
begin
  Path := RequireLocalPath(ALocation);
  OleCheck(SHCreateItemFromParsingName(PWideChar(Path), nil, IID_IShellItem, Result));
end;

function RunShellBatch(const ASettings: TShellSettings; AFlags: DWORD;
  const AContext: TOperationContext; const AQueue: TShellQueue;
  const ATrackedItems: TArray<TFileLocation>): TOperationOutcome;
var
  Operation: IFileOperation;
  Sink: IFileOperationProgressSink;
  Progress: TShellProgress;
  Cookie: DWORD;
  InitResult, PerformResult, QueryResult: HRESULT;
  Aborted: BOOL;
begin
  if CancellationRequested(AContext) then
    Exit(TOperationOutcome.Create(osCancelled));

  InitResult := CoInitializeEx(nil, COINIT_APARTMENTTHREADED);
  if Failed(InitResult) then
    Exit(ShellOutcome(InitResult));

  try
    try
      OleCheck(CoCreateInstance(CLSID_FileOperation, nil, CLSCTX_INPROC_SERVER,
        IID_IFileOperation, Operation));
      if ASettings.UiMode = suHeadless then
        AFlags := AFlags or FOF_SILENT or FOF_NOERRORUI or ShellEarlyFailure
      else if AContext.SuppressProgressUi or AContext.Unattended then
        AFlags := AFlags or FOF_SILENT;
      OleCheck(Operation.SetOperationFlags(AFlags));
      if (ASettings.UiMode = suInteractive) and (ASettings.OwnerWindow <> 0) then
        OleCheck(Operation.SetOwnerWindow(ASettings.OwnerWindow));

      Progress := TShellProgress.Create(AContext, (AFlags and ShellRecycleOnDelete) <> 0);
      Sink := Progress;
      Progress.TrackItems(ATrackedItems);
      OleCheck(Operation.Advise(Sink, Cookie));
      try
        AQueue(Operation);
        PerformResult := Operation.PerformOperations;
        Aborted := False;
        QueryResult := Operation.GetAnyOperationsAborted(Aborted);
        Result := Progress.Outcome(PerformResult, QueryResult, Aborted);
      finally
        Operation.Unadvise(Cookie);
      end;
    except
      on Error: EOleSysError do
        Result := ShellOutcome(Error.ErrorCode);
      on Error: EArgumentException do
        Result := TOperationOutcome.Create(osFailed, Error.Message);
    end;
  finally
    Operation := nil;
    CoUninitialize;
  end;
end;

end.
