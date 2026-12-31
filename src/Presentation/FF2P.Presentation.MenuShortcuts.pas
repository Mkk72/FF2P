unit FF2P.Presentation.MenuShortcuts;

interface

uses
  System.SysUtils,
  FF2P.Presentation.Skin,
  FF2P.Presentation.Language;

type
  TMenuShortcutRole = (msAll, msActiveSource, msOtherSource,
    msActiveDestination, msOtherDestination);

  TMenuShortcutHint = record
    ItemName: string;
    Triggers: TArray<string>;
    Text: string;
  end;

  TMenuShortcutHints = TArray<TMenuShortcutHint>;

function BuildMenuShortcutHints(const ABindings: TArray<TSkinBinding>;
  const ALanguage: IUiLanguage = nil): TMenuShortcutHints;
function FindMenuShortcutHint(const AHints: TMenuShortcutHints;
  const AItemName: string): Integer;
function MenuShortcutHintText(const AHints: TMenuShortcutHints;
  const AItemName: string): string;
function MenuShortcutTriggers(const AHints: TMenuShortcutHints;
  const AItemName: string): TArray<string>;
function MenuShortcutCommandId(const AItemName: string): string;
function AuditMenuShortcutCoverage(const ABindings: TArray<TSkinBinding>;
  out AMissingCommands: TArray<string>): Boolean;

implementation

type
  TMenuShortcutRule = record
    ItemName: string;
    CommandId: string;
    Role: TMenuShortcutRole;
    FixedTriggers: string;
    HintKey: string;
    HintFallback: string;
  end;

const
  ShortcutSeparator = ' / ';
  ExemptCursorCommands: array[0..3] of string = (
    'selection.up', 'selection.down', 'selection.extend-up', 'selection.extend-down'
  );
  Rules: array[0..68] of TMenuShortcutRule = (
    (ItemName: 'MenuPack'; FixedTriggers: 'Alt+F5'),
    (ItemName: 'MenuUnpack'; FixedTriggers: 'Alt+F9'),
    (ItemName: 'MenuTestArchives'; FixedTriggers: 'Alt+Shift+F9'),
    (ItemName: 'MenuOpen'; FixedTriggers: 'Enter'),
    (ItemName: 'MenuViewFile'; CommandId: 'files.view'),
    (ItemName: 'MenuEditFile'; CommandId: 'files.edit'),
    (ItemName: 'MenuViewExternal'; CommandId: 'files.view-external'),
    (ItemName: 'MenuEditExternal'; CommandId: 'files.edit-external'),
    (ItemName: 'MenuOpenWith'; CommandId: 'files.open-with'),
    (ItemName: 'MenuRunAs'; CommandId: 'files.run-as'),
    (ItemName: 'MenuRunAsUser'; CommandId: 'files.run-as-user'),
    (ItemName: 'MenuDriveList'; FixedTriggers: 'Alt+F1'),
    (ItemName: 'MenuDriveListPeer'; FixedTriggers: 'Alt+F2'),
    (ItemName: 'MenuCopy'; CommandId: 'files.copy'),
    (ItemName: 'MenuMove'; CommandId: 'files.move'),
    (ItemName: 'MenuRename'; CommandId: 'files.rename'),
    (ItemName: 'MenuMultiRename'; FixedTriggers: 'Ctrl+M'),
    (ItemName: 'MenuDirectory'; CommandId: 'files.create-directory'),
    (ItemName: 'MenuRecycle'; CommandId: 'files.delete'),
    (ItemName: 'MenuDeletePermanent'; CommandId: 'files.delete-permanent'),
    (ItemName: 'MenuCopyNames'; CommandId: 'files.copy-names'),
    (ItemName: 'MenuCopyPaths'; CommandId: 'files.copy-paths'),
    (ItemName: 'MenuCopySource'; CommandId: 'files.copy-directory-path';
      Role: msActiveSource),
    (ItemName: 'MenuCopyDestination'; CommandId: 'files.copy-directory-path';
      Role: msOtherSource),
    (ItemName: 'MenuClipboardCopy'; CommandId: 'files.clipboard-copy'),
    (ItemName: 'MenuClipboardCut'; CommandId: 'files.clipboard-cut'),
    (ItemName: 'MenuClipboardPaste'; CommandId: 'files.clipboard-paste'),
    (ItemName: 'MenuCopyUncPaths'; CommandId: 'files.copy-unc-paths'),
    (ItemName: 'MenuCopyDetails'; CommandId: 'files.copy-details'),
    (ItemName: 'MenuCopyDetailsNoHeader'; CommandId: 'files.copy-details-no-header'),
    (ItemName: 'MenuCopyHere'; CommandId: 'files.copy-same'),
    (ItemName: 'MenuCreateText'; CommandId: 'files.create-text'),
    (ItemName: 'MenuCreateShortcut'; CommandId: 'files.create-shortcut'),
    (ItemName: 'MenuAttributes'; CommandId: 'files.set-attributes'),
    (ItemName: 'MenuProperties'; CommandId: 'files.properties'),
    (ItemName: 'MenuExit'; FixedTriggers: 'Alt+F4'),
    (ItemName: 'MenuMarkAll'; CommandId: 'selection.mark-all'),
    (ItemName: 'MenuClearAll'; CommandId: 'selection.clear-all'),
    (ItemName: 'MenuInvert'; CommandId: 'selection.invert-all'),
    (ItemName: 'MenuToggleMark'; CommandId: 'selection.toggle-next'),
    (ItemName: 'MenuMarkMask'; CommandId: 'selection.mark-mask'),
    (ItemName: 'MenuClearMask'; CommandId: 'selection.clear-mask'),
    (ItemName: 'MenuMarkExtension'; CommandId: 'selection.mark-extension'),
    (ItemName: 'MenuClearExtension'; CommandId: 'selection.clear-extension'),
    (ItemName: 'MenuCalculateSize'; CommandId: 'selection.measure-selection'),
    (ItemName: 'MenuSaveMarks'; CommandId: 'selection.save'),
    (ItemName: 'MenuRestoreMarks'; CommandId: 'selection.restore'),
    (ItemName: 'MenuParent'; FixedTriggers: 'Backspace'),
    (ItemName: 'MenuBack'; FixedTriggers: 'Alt+Left'),
    (ItemName: 'MenuForward'; FixedTriggers: 'Alt+Right'),
    (ItemName: 'MenuSwapPanels'; CommandId: 'panel.swap'),
    (ItemName: 'MenuOpenInPeer'; CommandId: 'panel.open-in-peer'),
    (ItemName: 'MenuAddressHistory'; FixedTriggers: 'Ctrl+Down'),
    (ItemName: 'MenuHistory'; FixedTriggers: 'Alt+Down'),
    (ItemName: 'MenuNextPane'; CommandId: 'panel.next'),
    (ItemName: 'MenuPrevPane'; CommandId: 'panel.previous'),
    (ItemName: 'MenuPin'; CommandId: 'tabs.pin-current'),
    (ItemName: 'MenuAddBookmark'; CommandId: 'bookmarks.add-current'),
    (ItemName: 'MenuCompareDirectories'; FixedTriggers: 'Shift+F2'),
    (ItemName: 'MenuBranchView'; FixedTriggers: 'Ctrl+B'),
    (ItemName: 'MenuSearch'; CommandId: 'files.search'),
    (ItemName: 'MenuQuickFile'; HintKey: 'menu.hint.quickfile';
      HintFallback: 'Alt+letters'),
    (ItemName: 'MenuQuickFolder'; HintKey: 'menu.hint.quickfolder';
      HintFallback: 'Alt+Shift+letters'),
    (ItemName: 'MenuMeasure'; CommandId: 'selection.size-or-toggle'),
    (ItemName: 'MenuCommandDirectory'; FixedTriggers: 'Ctrl+P'),
    (ItemName: 'MenuCommandName'; FixedTriggers: 'Ctrl+Enter'),
    (ItemName: 'MenuCommandRun'; FixedTriggers: 'Enter'),
    (ItemName: 'MenuOpenOtherTab'; CommandId: 'panel.open-in-tab';
      Role: msActiveDestination),
    (ItemName: 'MenuOpenOtherBackgroundTab'; CommandId: 'panel.open-in-tab';
      Role: msOtherDestination)
  );

function IsActiveRole(const AValue: string): Boolean;
begin
  Result := (AValue = '') or SameText(AValue, 'active');
end;

function RoleMatches(const ARole: TMenuShortcutRole;
  const ABinding: TSkinBinding): Boolean;
begin
  case ARole of
    msActiveSource: Result := IsActiveRole(ABinding.Source);
    msOtherSource: Result := not IsActiveRole(ABinding.Source);
    msActiveDestination: Result := IsActiveRole(ABinding.Destination);
    msOtherDestination: Result := not IsActiveRole(ABinding.Destination);
  else
    Result := True;
  end;
end;

procedure AddTrigger(var ATriggers: TArray<string>; const ATrigger: string);
var
  Index: Integer;
begin
  if ATrigger = '' then
    Exit;
  for Index := 0 to High(ATriggers) do
    if SameText(ATriggers[Index], ATrigger) then
      Exit;
  SetLength(ATriggers, Length(ATriggers) + 1);
  ATriggers[High(ATriggers)] := ATrigger;
end;

procedure SortTriggers(var ATriggers: TArray<string>);
var
  Index, Target: Integer;
  Value: string;
begin
  for Index := 1 to High(ATriggers) do
  begin
    Value := ATriggers[Index];
    Target := Index;
    while (Target > 0) and
      ((Length(ATriggers[Target - 1]) > Length(Value)) or
       ((Length(ATriggers[Target - 1]) = Length(Value)) and
        (CompareText(ATriggers[Target - 1], Value) > 0))) do
    begin
      ATriggers[Target] := ATriggers[Target - 1];
      Dec(Target);
    end;
    ATriggers[Target] := Value;
  end;
end;

function IsBoundKey(const ABindings: TArray<TSkinBinding>; const AKey: string): Boolean;
var
  Binding: TSkinBinding;
begin
  for Binding in ABindings do
    if SameText(Binding.Key, AKey) then
      Exit(True);
  Result := False;
end;

function BuildMenuShortcutHints(const ABindings: TArray<TSkinBinding>;
  const ALanguage: IUiLanguage): TMenuShortcutHints;
var
  RuleIndex, BindingIndex, Count: Integer;
  Rule: TMenuShortcutRule;
  Hint: TMenuShortcutHint;
  Triggers: TArray<string>;
  FixedPart: string;
begin
  SetLength(Result, Length(Rules));
  Count := 0;
  for RuleIndex := 0 to High(Rules) do
  begin
    Rule := Rules[RuleIndex];
    Hint := Default(TMenuShortcutHint);
    Hint.ItemName := Rule.ItemName;
    if Rule.HintKey <> '' then
    begin
      Hint.Text := UiText(ALanguage, Rule.HintKey, Rule.HintFallback);
      if Hint.Text <> '' then
        Hint.Triggers := [Hint.Text];
      Result[Count] := Hint;
      Inc(Count);
      Continue;
    end;
    // A window key such as Alt+F4 is not a hint any more once the skin takes it.
    if (Rule.CommandId = '') and IsBoundKey(ABindings, Rule.FixedTriggers) then
      Continue;
    Triggers := nil;
    if Rule.CommandId <> '' then
      for BindingIndex := 0 to High(ABindings) do
        if (ABindings[BindingIndex].Key <> '') and
          SameText(ABindings[BindingIndex].CommandId, Rule.CommandId) and
          RoleMatches(Rule.Role, ABindings[BindingIndex]) then
          AddTrigger(Triggers, ABindings[BindingIndex].Key);
    for FixedPart in Rule.FixedTriggers.Split(['|']) do
      AddTrigger(Triggers, FixedPart.Trim);
    SortTriggers(Triggers);
    Hint.Triggers := Triggers;
    for FixedPart in Triggers do
    begin
      if Hint.Text <> '' then
        Hint.Text := Hint.Text + ShortcutSeparator;
      Hint.Text := Hint.Text + FixedPart;
    end;
    Result[Count] := Hint;
    Inc(Count);
  end;
  SetLength(Result, Count);
end;

function FindMenuShortcutHint(const AHints: TMenuShortcutHints;
  const AItemName: string): Integer;
begin
  for Result := 0 to High(AHints) do
    if SameText(AHints[Result].ItemName, AItemName) then
      Exit;
  Result := -1;
end;

function MenuShortcutHintText(const AHints: TMenuShortcutHints;
  const AItemName: string): string;
var
  Index: Integer;
begin
  Index := FindMenuShortcutHint(AHints, AItemName);
  if Index >= 0 then
    Result := AHints[Index].Text
  else
    Result := '';
end;

function MenuShortcutTriggers(const AHints: TMenuShortcutHints;
  const AItemName: string): TArray<string>;
var
  Index: Integer;
begin
  Index := FindMenuShortcutHint(AHints, AItemName);
  if Index >= 0 then
    Result := Copy(AHints[Index].Triggers)
  else
    Result := nil;
end;

function MenuShortcutCommandId(const AItemName: string): string;
var
  Rule: TMenuShortcutRule;
begin
  for Rule in Rules do
    if SameText(Rule.ItemName, AItemName) then
      Exit(Rule.CommandId);
  Result := '';
end;

function IsExemptCursorCommand(const ACommandId: string): Boolean;
var
  Exempt: string;
begin
  for Exempt in ExemptCursorCommands do
    if SameText(Exempt, ACommandId) then
      Exit(True);
  Result := False;
end;

function CommandCoversBinding(const ACommandId: string;
  const ABinding: TSkinBinding): Boolean;
var
  Rule: TMenuShortcutRule;
begin
  for Rule in Rules do
    if SameText(Rule.CommandId, ACommandId) and RoleMatches(Rule.Role, ABinding) then
      Exit(True);
  Result := False;
end;

function AuditMenuShortcutCoverage(const ABindings: TArray<TSkinBinding>;
  out AMissingCommands: TArray<string>): Boolean;
var
  Binding: TSkinBinding;
  Index: Integer;
  AlreadyListed: Boolean;
begin
  AMissingCommands := nil;
  for Binding in ABindings do
  begin
    if (Binding.Key = '') or IsExemptCursorCommand(Binding.CommandId) or
      CommandCoversBinding(Binding.CommandId, Binding) then
      Continue;
    AlreadyListed := False;
    for Index := 0 to High(AMissingCommands) do
      if SameText(AMissingCommands[Index], Binding.CommandId) then
      begin
        AlreadyListed := True;
        Break;
      end;
    if not AlreadyListed then
    begin
      SetLength(AMissingCommands, Length(AMissingCommands) + 1);
      AMissingCommands[High(AMissingCommands)] := Binding.CommandId;
    end;
  end;
  Result := Length(AMissingCommands) = 0;
end;

end.
