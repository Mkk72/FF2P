unit FF2P.Windows.DirectoryWatch;

interface

uses
  System.SysUtils,
  System.Classes,
  Winapi.Windows;

type
  TDirectoryWatchCallback = reference to procedure;

  TWindowsDirectoryWatcher = class
  private
    FThread: TThread;
    FStopEvent: THandle;
  public
    destructor Destroy; override;
    procedure Watch(const APath: string; const ACallback: TDirectoryWatchCallback);
    procedure Stop;
  end;

implementation

procedure WatchLoop(const APath: string; const AStopEvent: THandle;
  const ACallback: TDirectoryWatchCallback);
var
  Flags: DWORD;
  ChangeEvent: THandle;
  Handles: array[0..1] of THandle;
  Wait: DWORD;
begin
  Flags := FILE_NOTIFY_CHANGE_FILE_NAME or FILE_NOTIFY_CHANGE_DIR_NAME or
    FILE_NOTIFY_CHANGE_ATTRIBUTES or FILE_NOTIFY_CHANGE_SIZE or
    FILE_NOTIFY_CHANGE_LAST_WRITE;
  ChangeEvent := FindFirstChangeNotificationW(PWideChar(APath), False, Flags);
  if ChangeEvent = INVALID_HANDLE_VALUE then
    Exit;
  Handles[0] := AStopEvent;
  Handles[1] := ChangeEvent;
  try
    while True do
    begin
      Wait := WaitForMultipleObjects(2, @Handles[0], False, INFINITE);
      if Wait = WAIT_OBJECT_0 then
        Break;
      if Wait = WAIT_OBJECT_0 + 1 then
      begin
        Sleep(200);
        if Assigned(ACallback) then
          ACallback();
        if not FindNextChangeNotification(ChangeEvent) then
          Break;
      end;
    end;
  finally
    FindCloseChangeNotification(ChangeEvent);
  end;
end;

destructor TWindowsDirectoryWatcher.Destroy;
begin
  Stop;
  inherited;
end;

procedure TWindowsDirectoryWatcher.Watch(const APath: string;
  const ACallback: TDirectoryWatchCallback);
var
  WatchPath: string;
  WatchCallback: TDirectoryWatchCallback;
  StopEvent: THandle;
begin
  Stop;
  if (APath = '') or not Assigned(ACallback) then
    Exit;
  WatchPath := APath;
  WatchCallback := ACallback;
  StopEvent := CreateEvent(nil, True, False, nil);
  if StopEvent = 0 then
    Exit;
  FStopEvent := StopEvent;
  FThread := TThread.CreateAnonymousThread(
    procedure
    begin
      WatchLoop(WatchPath, StopEvent, WatchCallback);
    end);
  FThread.FreeOnTerminate := False;
  FThread.Start;
end;

procedure TWindowsDirectoryWatcher.Stop;
begin
  if FStopEvent <> 0 then
    SetEvent(FStopEvent);
  if Assigned(FThread) then
  begin
    FThread.WaitFor;
    FreeAndNil(FThread);
  end;
  if FStopEvent <> 0 then
  begin
    CloseHandle(FStopEvent);
    FStopEvent := 0;
  end;
end;

end.
