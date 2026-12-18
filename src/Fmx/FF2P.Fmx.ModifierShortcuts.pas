unit FF2P.Fmx.ModifierShortcuts;

interface

uses
  System.Classes,
  System.SysUtils,
  Winapi.Windows;

type
  TModifierShortcutHandler = reference to function(const AShortcut: string;
    AShift: TShiftState): Boolean;

  TModifierShortcutHook = class
  private
    FWindow: HWND;
    FHandler: TModifierShortcutHandler;
    FSuppressEnter: Boolean;
    function HandleKeyMessage(AMessage: UINT; AWParam: WPARAM; ALParam: LPARAM): Boolean;
  public
    constructor Create(AWindow: HWND; const AHandler: TModifierShortcutHandler);
    destructor Destroy; override;
  end;

implementation

uses
  Winapi.CommCtrl,
  Winapi.Messages,
  FF2P.Fmx.Shortcuts;

const
  AltKeyContext = $20000000;

function ModifierSubclassProc(AWindow: HWND; AMessage: UINT; AWParam: WPARAM;
  ALParam: LPARAM; AId: UINT_PTR; AReference: DWORD_PTR): LRESULT; stdcall;
var
  Hook: TModifierShortcutHook;
begin
  Hook := TModifierShortcutHook(AReference);
  if ((AMessage = WM_KEYUP) or (AMessage = WM_SYSKEYUP)) and (Word(AWParam) = VK_RETURN) then
    Hook.FSuppressEnter := False;
  if ((AMessage = WM_SYSCHAR) or (AMessage = WM_CHAR)) and (Word(AWParam) = VK_RETURN) and
    Hook.FSuppressEnter then
    Exit(0);
  if (AMessage = WM_KEYDOWN) or (AMessage = WM_SYSKEYDOWN) then
  begin
    if Hook.HandleKeyMessage(AMessage, AWParam, ALParam) then
      Exit(0);
  end
  else if AMessage = WM_NCDESTROY then
  begin
    RemoveWindowSubclass(AWindow, ModifierSubclassProc, AId);
    Hook.FWindow := 0;
  end;
  Result := DefSubclassProc(AWindow, AMessage, AWParam, ALParam);
end;

constructor TModifierShortcutHook.Create(AWindow: HWND;
  const AHandler: TModifierShortcutHandler);
begin
  inherited Create;
  FHandler := AHandler;
  if (AWindow <> 0) and SetWindowSubclass(AWindow, ModifierSubclassProc,
    UINT_PTR(Self), DWORD_PTR(Self)) then
    FWindow := AWindow;
end;

destructor TModifierShortcutHook.Destroy;
begin
  if FWindow <> 0 then
    RemoveWindowSubclass(FWindow, ModifierSubclassProc, UINT_PTR(Self));
  inherited;
end;

function TModifierShortcutHook.HandleKeyMessage(AMessage: UINT; AWParam: WPARAM;
  ALParam: LPARAM): Boolean;
var
  Key: Word;
  Shift: TShiftState;
  Shortcut: string;
begin
  Result := False;
  Key := Word(AWParam);
  if Key = 0 then
    Exit;
  if Key in [VK_CONTROL, VK_LCONTROL, VK_RCONTROL, VK_MENU, VK_LMENU, VK_RMENU,
    VK_SHIFT, VK_LSHIFT, VK_RSHIFT, VK_LWIN, VK_RWIN] then
    Exit;
  Shift := [];
  if GetKeyState(VK_SHIFT) < 0 then
    Include(Shift, ssShift);
  if GetKeyState(VK_CONTROL) < 0 then
    Include(Shift, ssCtrl);
  if GetKeyState(VK_MENU) < 0 then
    Include(Shift, ssAlt);
  if (AMessage = WM_SYSKEYDOWN) and ((ALParam and AltKeyContext) <> 0) then
    Include(Shift, ssAlt);
  if FSuppressEnter and (Key = VK_RETURN) then
  begin
    // Ignore Enter repeats/auto-repeat until the key is released after a handled combo.
    Result := True;
    Exit;
  end;
  if not ((ssCtrl in Shift) or (ssAlt in Shift) or
    ((Key = VK_RETURN) and (ssShift in Shift)) or
    ((Key = VK_F2) and (ssShift in Shift))) then
    Exit;
  Shortcut := ShortcutName(Key, Shift);
  if Shortcut = '' then
    Exit;
  if Assigned(FHandler) then
    Result := FHandler(Shortcut, Shift);
  if Result and (Key = VK_RETURN) then
    FSuppressEnter := True;
end;

end.
