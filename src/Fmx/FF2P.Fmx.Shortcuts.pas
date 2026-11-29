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

function ShortcutName(AKey: Word; AShift: TShiftState): string;
function MouseGesture(AButton: TMouseButton; AShift: TShiftState): string;

implementation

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
  if (ssCtrl in AShift) and not (ssAlt in AShift) then
  begin
    if AKey = $BB then
      Exit('Ctrl+Num+');
    if (AKey = $BD) and not (ssShift in AShift) then
      Exit('Ctrl+Num-');
  end;
  for NamedKey in NamedKeys do
    if AKey = NamedKey.Code then
      Exit(ModifierPrefix(AShift) + NamedKey.Name);
  if not TPlatformServices.Current.SupportsPlatformService(IFMXMenuService, Service) then
    Exit('');

  Code := TShortCut(AKey);
  Result := ModifierPrefix(AShift) + Service.ShortCutToText(Code);
end;

end.
