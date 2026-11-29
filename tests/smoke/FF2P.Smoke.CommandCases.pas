unit FF2P.Smoke.CommandCases;

interface

uses
  System.SysUtils,
  FF2P.Core.Operations,
  FF2P.Core.FilePorts,
  FF2P.Core.FileCommandContext,
  FF2P.Core.FileCommands,
  FF2P.Core.CommandRegistry;

procedure RunCommandSmoke;

implementation

type
  TDirectoryReader = class(TInterfacedObject, IDirectoryReader)
  public
    Outcome: TOperationStatus;
    function List(const ADirectory: TFileLocation; const AContext: TOperationContext;
      out AEntries: TArray<TFileEntry>): TOperationOutcome;
  end;

  TCopyRecorder = class(TInterfacedObject, IFileCopy)
  public
    LastRequest: TCopyRequest;
    CallCount: Integer;
    function Copy(const ARequest: TCopyRequest;
      const AContext: TOperationContext): TOperationOutcome;
  end;

  TControl = class(TInterfacedObject, IOperationCancellation, IOperationProgress)
  public
    Cancelled: Boolean;
    Completed: Int64;
    Total: Int64;
    function IsCancellationRequested: Boolean;
    procedure Report(ACompleted, ATotal: Int64);
  end;

function LocalPath(const APath: string): TFileLocation;
begin
  Result.ProviderId := 'local';
  Result.Path := APath;
end;

procedure Check(ACondition: Boolean; const AScenario: string);
begin
  if not ACondition then
    raise Exception.Create('FAIL: ' + AScenario);
  Writeln('PASS: ', AScenario);
end;

function TDirectoryReader.List(const ADirectory: TFileLocation;
  const AContext: TOperationContext; out AEntries: TArray<TFileEntry>): TOperationOutcome;
begin
  SetLength(AEntries, 1);
  AEntries[0].Name := 'example.txt';
  Result := TOperationOutcome.Create(Outcome);
end;

function TCopyRecorder.Copy(const ARequest: TCopyRequest;
  const AContext: TOperationContext): TOperationOutcome;
begin
  Inc(CallCount);
  LastRequest := ARequest;
  if Assigned(AContext.Progress) then
    AContext.Progress.Report(1, 1);
  Result := TOperationOutcome.Create(osSucceeded);
end;

function TControl.IsCancellationRequested: Boolean;
begin
  Result := Cancelled;
end;

procedure TControl.Report(ACompleted, ATotal: Int64);
begin
  Completed := ACompleted;
  Total := ATotal;
end;

procedure CheckNavigation;
var
  Registry: TCommandRegistry<TFileLocation, TDirectoryContents>;
  Reader: TDirectoryReader;
  Directory: TFileLocation;
  Context: TOperationContext;
  Data: TDirectoryContents;
  Outcome: TOperationOutcome;
  Ids: TArray<string>;
begin
  Registry := TCommandRegistry<TFileLocation, TDirectoryContents>.Create;
  try
    Reader := TDirectoryReader.Create;
    Reader.Outcome := osSucceeded;
    Check(Registry.RegisterCommand(OpenLocationCommandId, TOpenLocation.Create(Reader)),
      'navigation command registered');
    Check(not Registry.RegisterCommand(OpenLocationCommandId,
      TOpenLocation.Create(TDirectoryReader.Create)), 'duplicate command rejected');

    Ids := Registry.RegisteredIds;
    Check((Length(Ids) = 1) and (Ids[0] = OpenLocationCommandId),
      'registered command discoverable by ID');

    Directory := LocalPath('C:\source');
    Context := Default(TOperationContext);
    Outcome := Registry.Invoke(OpenLocationCommandId, Directory, Context, Data);
    Check((Outcome.Status = osSucceeded) and (Data.Location.Path = Directory.Path) and
      (Length(Data.Entries) = 1) and (Data.Entries[0].Name = 'example.txt'),
      'navigation reads directory without a panel');

    Reader.Outcome := osFailed;
    Outcome := Registry.Invoke(OpenLocationCommandId, Directory, Context, Data);
    Check((Outcome.Status = osFailed) and (Length(Data.Entries) = 0) and
      (Data.Location.Path = ''), 'failed navigation has no replacement contents');

    Check(Registry.UnregisterCommand(OpenLocationCommandId), 'command disconnected by ID');
    Outcome := Registry.Invoke(OpenLocationCommandId, Directory, Context, Data);
    Check((Outcome.Status = osUnavailable) and (Length(Registry.RegisteredIds) = 0),
      'disconnected command is unavailable and removed from discovery');
  finally
    Registry.Free;
  end;
end;

procedure CheckCopyContext;
var
  Registry: TCommandRegistry<TFileCommandContext, TNoOutput>;
  Copier: TCopyRecorder;
  Control: TControl;
  Context: TOperationContext;
  SourceDirectory, TargetDirectory: TFileLocation;
  Selected: TArray<TFileLocation>;
  Snapshot: TFileCommandContext;
  Request: TCopyRequest;
  Outcome: TOperationOutcome;
  Data: TNoOutput;
begin
  Registry := TCommandRegistry<TFileCommandContext, TNoOutput>.Create;
  try
    Copier := TCopyRecorder.Create;
    Check(Registry.RegisterCommand(CopyFilesCommandId, TCopyFiles.Create(Copier)),
      'copy command registered');

    SourceDirectory := LocalPath('C:\source');
    TargetDirectory := LocalPath('D:\target');
    Selected := [LocalPath('C:\source\selected.txt')];
    Snapshot := TFileCommandContext.Capture(SourceDirectory, TargetDirectory, Selected);

    SourceDirectory := LocalPath('D:\target');
    TargetDirectory := LocalPath('C:\source');
    Selected[0] := LocalPath('D:\target\new-selection.txt');
    Request := Snapshot.CopyRequest;
    Request.Sources[0] := LocalPath('D:\target\changed-request.txt');

    Control := TControl.Create;
    Context.Cancellation := Control;
    Context.Progress := Control;
    Control.Cancelled := True;
    Outcome := Registry.Invoke(CopyFilesCommandId, Snapshot, Context, Data);
    Check((Outcome.Status = osCancelled) and (Copier.CallCount = 0),
      'pre-cancelled copy never reaches provider');

    Control.Cancelled := False;
    Outcome := Registry.Invoke(CopyFilesCommandId, Snapshot, Context, Data);
    Check((Outcome.Status = osSucceeded) and (Snapshot.SourceDirectory.Path = 'C:\source') and
      (Copier.LastRequest.Destination.Path = 'D:\target') and
      (Copier.LastRequest.Sources[0].Path = 'C:\source\selected.txt'),
      'captured selection and destination survive panel switch');
    Check((Control.Completed = 1) and (Control.Total = 1), 'provider reports progress');

    Snapshot := TFileCommandContext.Capture(SourceDirectory, TargetDirectory, nil);
    Outcome := Registry.Invoke(CopyFilesCommandId, Snapshot, Context, Data);
    Check((Outcome.Status = osFailed) and (Copier.CallCount = 1),
      'empty selection never reaches provider');
  finally
    Registry.Free;
  end;
end;

procedure RunCommandSmoke;
begin
  CheckNavigation;
  CheckCopyContext;
  Writeln('A1 Tests Found: 12; Passed: 12');
end;

end.
