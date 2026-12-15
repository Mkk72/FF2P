unit FF2P.Fmx.Shortcuts;

interface

uses
  System.Classes,
  System.SysUtils,
  System.TypInfo,
  System.UITypes,
  FMX.Types,
  FMX.Menus,
  FMX.Platform;

function ModifierPrefix(AShift: TShiftState): string;
function ShortcutName(AKey: Word; AShift: TShiftState): string;
function MouseGesture(AButton: TMouseButton; AShift: TShiftState): string;
function AltSearchCharacter(AKey: Word; AScanCode: Cardinal): WideChar;

implementation

uses
  System.Character,
  Winapi.Windows;

type
  TNamedKey = record
    Code: Word;
    Name: string;
  end;

const
  NamedKeys: array[0..5] of TNamedKey = (
    (Code: vkAdd; Name: 'Num+'), (Code: vkSubtract; Name: 'Num-'),
    (Code: vkMultiply; Name: 'Num*'), (Code: vkDivide; Name: 'Num/'),
    (Code: vkInsert; Name: 'Insert'), (Code: vkDelete; Name: 'Delete'));

function ModifierPrefix(AShift: TShiftState): string;
begin
  Result := '';
  if ssCtrl in AShift then
    Result := Result + 'Ctrl+';
  if ssAlt in AShift then
    Result := Result + 'Alt+';
  if ssShift in AShift then
    Result := Result + 'Shift+';
end;

function MouseGesture(AButton: TMouseButton; AShift: TShiftState): string;
var
  Name: string;
begin
  Name := GetEnumName(TypeInfo(TMouseButton), Ord(AButton));
  Result := ModifierPrefix(AShift) + Name.Substring(2);
end;

function ShortcutName(AKey: Word; AShift: TShiftState): string;
var
  Service: IFMXMenuService;
  Code: TShortCut;
  NamedKey: TNamedKey;
begin
  // The standard Windows +/- keys share the selection bindings with numpad +/-.
  if AKey = $BB then
  begin
    if (ssCtrl in AShift) and not (ssAlt in AShift) then
      Exit('Ctrl+Num+');
    if not (ssCtrl in AShift) and not (ssAlt in AShift) then
      Exit('Num+');
  end;
  if AKey = $BD then
  begin
    if (ssCtrl in AShift) and not (ssAlt in AShift) then
      Exit('Ctrl+Num-');
    if not (ssCtrl in AShift) and not (ssAlt in AShift) and not (ssShift in AShift) then
      Exit('Num-');
  end;
  if (AKey = $38) and (ssShift in AShift) and not (ssCtrl in AShift) and
    not (ssAlt in AShift) then
    Exit('Num*');
  for NamedKey in NamedKeys do
    if AKey = NamedKey.Code then
    begin
      if (AKey = vkMultiply) and (AShift = [ssShift]) then
        Exit('Num*');
      Exit(ModifierPrefix(AShift) + NamedKey.Name);
    end;
  if not TPlatformServices.Current.SupportsPlatformService(IFMXMenuService, Service) then
    Exit('');

  Code := TShortCut(AKey);
  Result := ModifierPrefix(AShift) + Service.ShortCutToText(Code);
end;

function AltSearchCharacter(AKey: Word; AScanCode: Cardinal): WideChar;
const
  PreserveDeadKeyState = 4;
var
  State: TKeyboardState;
  Characters: array[0..3] of WideChar;
begin
  Result := #0;
  if (AKey in [VK_NUMPAD0..VK_NUMPAD9]) or not GetKeyboardState(State) or
    ((State[VK_CONTROL] and $80) <> 0) then
    Exit;
  State[VK_MENU] := 0;
  State[VK_LMENU] := 0;
  State[VK_RMENU] := 0;
  if (ToUnicodeEx(AKey, AScanCode, State, @Characters[0], Length(Characters),
    PreserveDeadKeyState, GetKeyboardLayout(0)) = 1) and TCharacter.IsLetterOrDigit(Characters[0]) then
    Result := Characters[0];
end;

end.
