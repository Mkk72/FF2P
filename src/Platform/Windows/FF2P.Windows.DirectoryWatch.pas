unit FF2P.Windows.DirectoryWatch;

interface

uses
  System.SysUtils,
  System.Classes,
  Winapi.Windows;

type
  TDirectoryWatchCallback = reference to procedure;

  TDirectoryWatchThread = class(TThread)
  private
    FPath: string;
    FCallback: TDirectoryWatchCallback;
    FStopEvent: THandle;
    FChangeEvent: THandle;
    procedure StopWatching;
  protected
    procedure Execute; override;
  public
    constructor Create(const APath: string; const ACallback: TDirectoryWatchCallback);
    destructor Destroy; override;
  end;

  TWindowsDirectoryWatcher = class
  private
    FThread: TDirectoryWatchThread;
  public
    destructor Destroy; override;
    procedure Watch(const APath: string; const ACallback: TDirectoryWatchCallback);
    procedure Stop;
  end;

implementation

constructor TDirectoryWatchThread.Create(const APath: string;
  const ACallback: TDirectoryWatchCallback);
begin
  inherited Create(True);
  FPath := APath;
  FCallback := ACallback;
  FStopEvent := CreateEvent(nil, True, False, nil);
  Start;
end;

procedure TDirectoryWatchThread.StopWatching;
begin
  Terminate;
  if FStopEvent <> 0 then
    SetEvent(FStopEvent);
end;

destructor TDirectoryWatchThread.Destroy;
begin
  StopWatching;
  WaitFor;
  if FStopEvent <> 0 then
    CloseHandle(FStopEvent);
  inherited;
end;

procedure TDirectoryWatchThread.Execute;
var
  Handles: array[0..1] of THandle;
  Wait: DWORD;
  Flags: DWORD;
begin
  Flags := FILE_NOTIFY_CHANGE_FILE_NAME or FILE_NOTIFY_CHANGE_DIR_NAME or
    FILE_NOTIFY_CHANGE_ATTRIBUTES or FILE_NOTIFY_CHANGE_SIZE or
    FILE_NOTIFY_CHANGE_LAST_WRITE;
  FChangeEvent := FindFirstChangeNotificationW(PWideChar(FPath), False, Flags);
  if FChangeEvent = INVALID_HANDLE_VALUE then
    Exit;
  Handles[0] := FStopEvent;
  Handles[1] := FChangeEvent;
  try
    while not Terminated do
    begin
      Wait := WaitForMultipleObjects(2, @Handles[0], False, INFINITE);
      if Wait = WAIT_OBJECT_0 then
        Break;
      if Wait = WAIT_OBJECT_0 + 1 then
      begin
        Sleep(200);
        if Assigned(FCallback) then
          FCallback();
        if not FindNextChangeNotification(FChangeEvent) then
          Break;
      end;
    end;
  finally
    FindCloseChangeNotification(FChangeEvent);
  end;
end;

destructor TWindowsDirectoryWatcher.Destroy;
begin
  FreeAndNil(FThread);
  inherited;
end;

procedure TWindowsDirectoryWatcher.Watch(const APath: string;
  const ACallback: TDirectoryWatchCallback);
begin
  Stop;
  if (APath <> '') and Assigned(ACallback) then
    FThread := TDirectoryWatchThread.Create(APath, ACallback);
end;

procedure TWindowsDirectoryWatcher.Stop;
begin
  FreeAndNil(FThread);
end;

end.
