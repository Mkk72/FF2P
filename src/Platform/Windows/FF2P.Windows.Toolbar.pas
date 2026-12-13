unit FF2P.Windows.Toolbar;

interface

uses
  FF2P.Presentation.Toolbar;

function WindowsToolbarChoices: TArray<TToolbarChoice>;
procedure RunToolbarProgram(const AItem: TToolbarItem);
procedure RunToolbarWindows(const AItem: TToolbarItem);

implementation

uses
  System.SysUtils, Winapi.Windows, Winapi.ShellAPI;

type
  TWindowsToolbarChoice = record
    GroupName, Caption, Id: string;
    Key: Word;
    Extra: Word;
  end;

const
  WindowsChoices: array[0..7] of TWindowsToolbarChoice = (
    (GroupName: 'System'; Caption: 'Explorer (Win+E)'; Id: 'explorer'; Key: 69),
    (GroupName: 'System'; Caption: 'Settings (Win+I)'; Id: 'settings'; Key: 73),
    (GroupName: 'System'; Caption: 'Run (Win+R)'; Id: 'run'; Key: 82),
    (GroupName: 'System'; Caption: 'Search (Win+S)'; Id: 'search'; Key: 83),
    (GroupName: 'Desktop'; Caption: 'Show desktop (Win+D)'; Id: 'desktop'; Key: 68),
    (GroupName: 'Desktop'; Caption: 'Task View (Win+Tab)'; Id: 'task-view'; Key: VK_TAB),
    (GroupName: 'Clipboard'; Caption: 'Clipboard history (Win+V)'; Id: 'clipboard'; Key: 86),
    (GroupName: 'Clipboard'; Caption: 'Screen capture (Win+Shift+S)'; Id: 'capture'; Key: 83; Extra: VK_SHIFT));

function WindowsToolbarChoices: TArray<TToolbarChoice>;
var
  Choice: TWindowsToolbarChoice;
begin
  Result := nil;
  for Choice in WindowsChoices do
    Result := Result + [TToolbarChoice.Make(tkWindows, Choice.GroupName, Choice.Caption, Choice.Id)];
end;

procedure RunToolbarProgram(const AItem: TToolbarItem);
const
  ShowModes: array[TToolbarWindow] of Integer = (SW_SHOWNORMAL, SW_SHOWMINIMIZED, SW_SHOWMAXIMIZED);
var
  Info: TShellExecuteInfo;
begin
  Info := Default(TShellExecuteInfo);
  Info.cbSize := SizeOf(Info);
  Info.fMask := SEE_MASK_FLAG_NO_UI;
  Info.lpFile := PChar(AItem.Target);
  Info.lpParameters := PChar(AItem.Arguments);
  Info.lpDirectory := PChar(AItem.Directory);
  Info.nShow := ShowModes[AItem.WindowMode];
  if not ShellExecuteEx(@Info) then
    RaiseLastOSError;
end;

procedure PressWindowsKeys(AKey, AExtra: Word);
var
  Inputs: array[0..5] of TInput;
  Count: Integer;
  procedure Push(AKey: Word; AFlags: DWORD);
  begin
    Inputs[Count] := Default(TInput);
    Inputs[Count].Itype := INPUT_KEYBOARD;
    Inputs[Count].ki.wVk := AKey;
    Inputs[Count].ki.dwFlags := AFlags;
    Inc(Count);
  end;
begin
  Count := 0;
  Push(VK_LWIN, KEYEVENTF_EXTENDEDKEY);
  if AExtra <> 0 then
    Push(AExtra, 0);
  Push(AKey, 0);
  Push(AKey, KEYEVENTF_KEYUP);
  if AExtra <> 0 then
    Push(AExtra, KEYEVENTF_KEYUP);
  Push(VK_LWIN, KEYEVENTF_EXTENDEDKEY or KEYEVENTF_KEYUP);
  if SendInput(Count, Inputs[0], SizeOf(TInput)) <> Cardinal(Count) then
    raise EOSError.Create('Windows did not accept the shortcut');
end;

procedure RunToolbarWindows(const AItem: TToolbarItem);
var
  Choice: TWindowsToolbarChoice;
begin
  for Choice in WindowsChoices do
    if Choice.Id = AItem.Target then
    begin
      PressWindowsKeys(Choice.Key, Choice.Extra);
      Exit;
    end;
  raise EArgumentException.Create('Unknown Windows shortcut');
end;

end.
