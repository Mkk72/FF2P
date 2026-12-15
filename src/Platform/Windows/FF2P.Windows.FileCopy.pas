unit FF2P.Windows.FileCopy;

interface

uses
  System.SysUtils,
  Winapi.Windows,
  FF2P.Core.FilePorts,
  FF2P.Core.Operations,
  FF2P.Windows.Paths,
  FF2P.Windows.ShellSession;

type
  TCopyFileEx = class(TInterfacedObject, IFileCopy)
  private
    FSettings: TShellSettings;
  public
    constructor Create(const ASettings: TShellSettings);
    function Copy(const ARequest: TCopyRequest;
      const AContext: TOperationContext): TOperationOutcome;
  end;

implementation

type
  PCopyFileContext = ^TCopyFileContext;
  TCopyFileContext = record
    Context: TOperationContext;
  end;

function ProgressRoutine(TotalFileSize, TotalBytesTransferred, StreamSize,
  StreamBytesTransferred: LARGE_INTEGER; StreamNumber, CallbackReason: DWORD;
  SourceFile, DestinationFile: THandle; Data: Pointer): DWORD; stdcall;
var
  Progress: PCopyFileContext;
begin
  Result := PROGRESS_CONTINUE;
  if Data = nil then
    Exit;
  Progress := PCopyFileContext(Data);
  if Progress.Context.IsCancelled then
    Exit(PROGRESS_CANCEL);
  if Assigned(Progress.Context.Progress) then
    Progress.Context.Progress.Report(TotalBytesTransferred.QuadPart,
      TotalFileSize.QuadPart);
end;

constructor TCopyFileEx.Create(const ASettings: TShellSettings);
begin
  inherited Create;
  FSettings := ASettings;
end;

function TCopyFileEx.Copy(const ARequest: TCopyRequest;
  const AContext: TOperationContext): TOperationOutcome;
var
  Source: TFileLocation;
  SourcePath, DestinationDirectory, DestinationPath: string;
  Progress: TCopyFileContext;
  Cancel: BOOL;
begin
  if Length(ARequest.Sources) = 0 then
    Exit(TOperationOutcome.Create(osFailed, 'No files were selected'));
  DestinationDirectory := RequireLocalPath(ARequest.Destination);
  Progress.Context := AContext;
  for Source in ARequest.Sources do
  begin
    SourcePath := RequireLocalPath(Source);
    DestinationPath := IncludeTrailingPathDelimiter(DestinationDirectory) +
      ExtractFileName(ExcludeTrailingPathDelimiter(SourcePath));
    if ARequest.Name <> '' then
      DestinationPath := IncludeTrailingPathDelimiter(DestinationDirectory) +
        ApplyNameMask(ExtractFileName(ExcludeTrailingPathDelimiter(SourcePath)),
          ARequest.Name);
    if FSettings.MutationRoot <> '' then
      RequireContainedPath(FSettings.MutationRoot, DestinationPath);
    Cancel := False;
    if not CopyFileExW(PWideChar(SourcePath), PWideChar(DestinationPath),
      @ProgressRoutine, @Progress, @Cancel, 0) then
    begin
      if GetLastError = ERROR_REQUEST_ABORTED then
        Exit(TOperationOutcome.Create(osCancelled));
      Exit(TOperationOutcome.Create(osFailed, Format('Cannot copy %s',
        [SourcePath])));
    end;
  end;
  Result := TOperationOutcome.Create(osSucceeded);
end;

end.
