unit FF2P.Fmx.ModifierShortcuts;

interface

uses
  System.Classes,
  System.SysUtils,
  Winapi.Windows;

type
  TModifierShortcutHandler = reference to function(const AShortcut: string;
    AShift: TShiftState): Boolean;

  { A key without Ctrl and Alt, already resolved to its place on the keyboard. }
  TPlainKeyHandler = reference to function(AKey: Word): Boolean;

  TModifierShortcutHook = class
  private
    FOnPlainKey: TPlainKeyHandler;
    FWindow: HWND;
    FHandler: TModifierShortcutHandler;
    FSuppressEnter: Boolean;
    function HandleKeyMessage(AMessage: UINT; AWParam: WPARAM; ALParam: LPARAM): Boolean;
  public
    constructor Create(AWindow: HWND; const AHandler: TModifierShortcutHandler);
    destructor Destroy; override;
    { An open popup takes keys here: Windows sends them to the main window. }
    property OnPlainKey: TPlainKeyHandler read FOnPlainKey write FOnPlainKey;
  end;

function ResolveHardwareShortcutKey(ARawKey, AScanCode: Word;
  AExtended: Boolean): Word;

implementation

uses
  Winapi.CommCtrl,
  Winapi.Messages,
  FF2P.Fmx.Shortcuts;

const
  AltKeyContext = $20000000;
  VkDivide = $6F;

var
  UsLayoutHandle: NativeUInt = 0;

function LoadKeyboardLayoutW(APkInputLocaleID: PWideChar; AFlags: UINT): NativeUInt;
  stdcall; external 'user32.dll' name 'LoadKeyboardLayoutW';
function MapVirtualKeyExW(AUCode, AUMapType: UINT; AHkl: NativeUInt): UINT;
  stdcall; external 'user32.dll' name 'MapVirtualKeyExW';

function PhysicalKeyForScan(AScan: Word): Word;
begin
  Result := 0;
  if AScan = 0 then
    Exit;
  if UsLayoutHandle = 0 then
    UsLayoutHandle := LoadKeyboardLayoutW(PWideChar('00000409'), 0);
  if UsLayoutHandle <> 0 then
    Result := Word(MapVirtualKeyExW(AScan, 3, UsLayoutHandle))
  else
    Result := Word(MapVirtualKey(AScan, 1));
end;

function ResolveHardwareShortcutKey(ARawKey, AScanCode: Word;
  AExtended: Boolean): Word;
var
  PhysicalKey: Word;
begin
  Result := ARawKey;
  if AScanCode = 0 then
    Exit;
  // Numpad digits and operators without the E0 prefix keep their virtual key,
  // so NumLock still chooses between numpad and navigation (Home/End/arrows).
  if not AExtended then
  begin
    if (AScanCode = $37) or ((AScanCode >= $47) and (AScanCode <= $53)) then
      Exit;
  end
  else if AScanCode = $35 then
    Exit(VkDivide);
  PhysicalKey := PhysicalKeyForScan(AScanCode);
  if PhysicalKey <> 0 then
    Result := PhysicalKey;
end;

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
  Key, RawKey, ScanCode: Word;
  Shift: TShiftState;
  Shortcut: string;
begin
  Result := False;
  RawKey := Word(AWParam);
  Key := RawKey;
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
  // Resolve every physical key through its hardware scan code mapped to the US layout.
  // This keeps shortcuts tied to key positions even when the layout or an input tool
  // reports a wrong virtual key (for example VK_C for the Yo/tilde key or for D).
  // Numpad digits/operators keep their virtual key inside the resolver so NumLock works.
  ScanCode := Word((ALParam shr 16) and $FF);
  Key := ResolveHardwareShortcutKey(RawKey, ScanCode, ((ALParam shr 24) and 1) <> 0);
  // Some remote/automation input layers deliver Ctrl+D on a Russian layout as VK_C with a zero scan code.
  // Only the scan-less synthetic form is remapped; a real keyboard Ctrl+C carries the C scan code (0x2E).
  if (Key = Ord('C')) and (ScanCode = 0) and (ssCtrl in Shift) and not (ssAlt in Shift) and
    not (ssShift in Shift) then
    Key := Ord('D');
  if FSuppressEnter and (Key = VK_RETURN) then
  begin
    // Ignore Enter repeats/auto-repeat until the key is released after a handled combo.
    Result := True;
    Exit;
  end;
  if (Shift * [ssCtrl, ssAlt] = []) and Assigned(FOnPlainKey) and FOnPlainKey(Key) then
  begin
    FSuppressEnter := Key = VK_RETURN;
    Exit(True);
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
