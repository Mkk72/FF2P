unit FF2P.Presentation.KeyBindings;

interface

uses
  System.SysUtils,
  FF2P.Presentation.Skin,
  FF2P.Presentation.Language;

type
  TKeyBindingKind = (kbKey, kbMouse);

  TKeyBindingOverride = record
    Id: string;
    Trigger: string;
  end;

  TKeyBindingOverrides = TArray<TKeyBindingOverride>;

  TKeyBindingRow = record
    Id: string;
    Kind: TKeyBindingKind;
    CommandId: string;
    Title: string;
    Trigger: string;
    DefaultTrigger: string;
    Overridden: Boolean;
  end;

  TKeyBindingRows = TArray<TKeyBindingRow>;

  IKeyBindingStore = interface
    function Load: TKeyBindingOverrides;
    procedure Save(const AOverrides: TKeyBindingOverrides);
  end;

  TKeyBindingsModel = class
  private
    FDefaults: TArray<TSkinBinding>;
    FOverrides: TKeyBindingOverrides;
    function OverrideIndex(const AId: string): Integer;
    function FindDefault(const AId: string; out ABinding: TSkinBinding): Boolean;
    procedure RemoveOverride(const AId: string);
  public
    constructor Create(const ADefaults: TArray<TSkinBinding>;
      const AOverrides: TKeyBindingOverrides);
    function Rows(const ALanguage: IUiLanguage = nil): TKeyBindingRows;
    function Find(const AId: string; const ALanguage: IUiLanguage;
      out ARow: TKeyBindingRow): Boolean;
    function SetTrigger(const AId, ATrigger: string; const ALanguage: IUiLanguage;
      out AConflictTitle: string): Boolean;
    function ResetBinding(const AId: string): Boolean;
    function ResetAll: Boolean;
    function GetOverrides: TKeyBindingOverrides;
    function HasOverrides: Boolean;
    property Defaults: TArray<TSkinBinding> read FDefaults;
  end;

  IKeyBindingsView = interface
    procedure ShowKeyBindings(const ARows: TKeyBindingRows; const ASelectedId: string);
    procedure ShowKeyBindingSelection(const ARow: TKeyBindingRow;
      const AHasSelection: Boolean);
    procedure ShowKeyBindingStatus(const AMessage: string);
  end;

  TKeyBindingsPresenter = class
  private
    FView: IKeyBindingsView;
    FModel: TKeyBindingsModel;
    FLanguage: IUiLanguage;
    FQuery: string;
    FSelectedId: string;
    FOnChanged: TProc;
    function FilteredRows: TKeyBindingRows;
    procedure PublishSelection(const ARows: TKeyBindingRows);
  public
    constructor Create(const AView: IKeyBindingsView; const AModel: TKeyBindingsModel;
      const ALanguage: IUiLanguage; const AOnChanged: TProc = nil);
    procedure Load;
    procedure Refresh;
    procedure Search(const AQuery: string);
    procedure Select(const AId: string);
    function Assign(const AId, ATrigger: string): Boolean;
    function ClearBinding(const AId: string): Boolean;
    function ResetBinding(const AId: string): Boolean;
    procedure ResetAll;
    function HasOverrides: Boolean;
    property SelectedId: string read FSelectedId;
    property Model: TKeyBindingsModel read FModel;
  end;

function IsKeyBindingInput(const ABinding: TSkinBinding): Boolean;
function KeyBindingKindOf(const ABinding: TSkinBinding): TKeyBindingKind;
function KeyBindingSlotId(const ABinding: TSkinBinding): string;
function MergeKeyBindings(const ADefaults: TArray<TSkinBinding>;
  const AOverrides: TKeyBindingOverrides): TArray<TSkinBinding>;
function KeyBindingCommandTitle(const ACommandId: string;
  const ALanguage: IUiLanguage): string;

implementation

type
  TKeyCommandTitle = record
    Id: string;
    Title: string;
  end;

const
  CommandTitles: array[0..53] of TKeyCommandTitle = (
    (Id: 'files.clipboard-copy'; Title: 'Copy to clipboard'),
    (Id: 'files.clipboard-cut'; Title: 'Cut to clipboard'),
    (Id: 'files.clipboard-paste'; Title: 'Paste from clipboard'),
    (Id: 'files.copy'; Title: 'Copy'),
    (Id: 'files.copy-details'; Title: 'Copy details'),
    (Id: 'files.copy-details-no-header'; Title: 'Copy details without header'),
    (Id: 'files.copy-directory-path'; Title: 'Copy folder path'),
    (Id: 'files.copy-names'; Title: 'Copy names'),
    (Id: 'files.copy-paths'; Title: 'Copy full paths'),
    (Id: 'files.copy-same'; Title: 'Copy in the same panel'),
    (Id: 'files.copy-unc-paths'; Title: 'Copy UNC paths'),
    (Id: 'files.create-directory'; Title: 'Create folder'),
    (Id: 'files.create-shortcut'; Title: 'Create shortcut'),
    (Id: 'files.create-text'; Title: 'Create text file'),
    (Id: 'files.delete'; Title: 'Delete'),
    (Id: 'files.delete-permanent'; Title: 'Delete permanently'),
    (Id: 'files.edit'; Title: 'Edit'),
    (Id: 'files.edit-external'; Title: 'Edit in external program'),
    (Id: 'files.move'; Title: 'Move'),
    (Id: 'files.open-with'; Title: 'Open with'),
    (Id: 'files.properties'; Title: 'Properties'),
    (Id: 'files.rename'; Title: 'Rename'),
    (Id: 'files.run-as'; Title: 'Run as administrator'),
    (Id: 'files.run-as-user'; Title: 'Run as another user'),
    (Id: 'files.search'; Title: 'Find files'),
    (Id: 'files.set-attributes'; Title: 'Attributes'),
    (Id: 'files.view'; Title: 'View'),
    (Id: 'files.view-external'; Title: 'View in external program'),
    (Id: 'panel.next'; Title: 'Next panel'),
    (Id: 'panel.open-in-peer'; Title: 'Open in the other panel'),
    (Id: 'panel.open-in-tab'; Title: 'Open in a new tab'),
    (Id: 'panel.previous'; Title: 'Previous panel'),
    (Id: 'panel.swap'; Title: 'Swap panels'),
    (Id: 'selection.clear-all'; Title: 'Clear selection'),
    (Id: 'selection.clear-extension'; Title: 'Clear by extension'),
    (Id: 'selection.clear-mask'; Title: 'Clear by mask'),
    (Id: 'selection.cursor'; Title: 'Move cursor'),
    (Id: 'selection.down'; Title: 'Down'),
    (Id: 'selection.extend'; Title: 'Extend selection'),
    (Id: 'selection.extend-down'; Title: 'Extend selection down'),
    (Id: 'selection.extend-up'; Title: 'Extend selection up'),
    (Id: 'selection.invert-all'; Title: 'Invert selection'),
    (Id: 'selection.mark-all'; Title: 'Select all'),
    (Id: 'selection.mark-extension'; Title: 'Select by extension'),
    (Id: 'selection.mark-mask'; Title: 'Select by mask'),
    (Id: 'selection.measure-selection'; Title: 'Measure selection'),
    (Id: 'selection.restore'; Title: 'Restore selection'),
    (Id: 'selection.save'; Title: 'Save selection'),
    (Id: 'selection.size-or-toggle'; Title: 'Measure folder or toggle mark'),
    (Id: 'selection.toggle'; Title: 'Toggle mark'),
    (Id: 'selection.toggle-next'; Title: 'Toggle mark and move down'),
    (Id: 'selection.up'; Title: 'Up'),
    (Id: 'tabs.pin-current'; Title: 'Pin current folder'),
    (Id: 'bookmarks.add-current'; Title: 'Add current folder to bookmarks')
  );

function IsKeyBindingInput(const ABinding: TSkinBinding): Boolean;
begin
  Result := (ABinding.Key <> '') or (ABinding.Mouse <> '');
end;

function KeyBindingKindOf(const ABinding: TSkinBinding): TKeyBindingKind;
begin
  if (ABinding.Mouse <> '') and (ABinding.Key = '') then
    Result := kbMouse
  else
    Result := kbKey;
end;

function KeyBindingSlotId(const ABinding: TSkinBinding): string;
var
  Kind, Trigger: string;
begin
  Result := '';
  if not IsKeyBindingInput(ABinding) then
    Exit;
  if ABinding.Mouse <> '' then
  begin
    Kind := 'mouse';
    Trigger := ABinding.Mouse;
  end
  else
  begin
    Kind := 'key';
    Trigger := ABinding.Key;
  end;
  Result := Kind + '|' + ABinding.CommandId + '|' + ABinding.Source + '|' +
    ABinding.Destination + '|' + ABinding.ResultTarget + '|' + Trigger;
end;

function OverrideIndexOf(const AOverrides: TKeyBindingOverrides;
  const AId: string): Integer;
begin
  for Result := 0 to High(AOverrides) do
    if AOverrides[Result].Id = AId then
      Exit;
  Result := -1;
end;

function MergeKeyBindings(const ADefaults: TArray<TSkinBinding>;
  const AOverrides: TKeyBindingOverrides): TArray<TSkinBinding>;
var
  Index, OverrideIndex: Integer;
  Binding: TSkinBinding;
  Id: string;
begin
  SetLength(Result, Length(ADefaults));
  for Index := 0 to High(ADefaults) do
  begin
    Binding := ADefaults[Index];
    if IsKeyBindingInput(Binding) then
    begin
      Id := KeyBindingSlotId(Binding);
      OverrideIndex := OverrideIndexOf(AOverrides, Id);
      if OverrideIndex >= 0 then
      begin
        if Binding.Mouse <> '' then
          Binding.Mouse := AOverrides[OverrideIndex].Trigger
        else
          Binding.Key := AOverrides[OverrideIndex].Trigger;
      end;
    end;
    Result[Index] := Binding;
  end;
end;

function KeyBindingCommandTitle(const ACommandId: string;
  const ALanguage: IUiLanguage): string;
var
  Index: Integer;
begin
  for Index := 0 to High(CommandTitles) do
    if CommandTitles[Index].Id = ACommandId then
      Exit(UiText(ALanguage, 'keys.command.' + ACommandId, CommandTitles[Index].Title));
  Result := ACommandId;
end;

constructor TKeyBindingsModel.Create(const ADefaults: TArray<TSkinBinding>;
  const AOverrides: TKeyBindingOverrides);
begin
  inherited Create;
  FDefaults := System.Copy(ADefaults);
  FOverrides := System.Copy(AOverrides);
end;

function TKeyBindingsModel.OverrideIndex(const AId: string): Integer;
begin
  Result := OverrideIndexOf(FOverrides, AId);
end;

function TKeyBindingsModel.FindDefault(const AId: string;
  out ABinding: TSkinBinding): Boolean;
var
  Index: Integer;
begin
  for Index := 0 to High(FDefaults) do
    if IsKeyBindingInput(FDefaults[Index]) and
      (KeyBindingSlotId(FDefaults[Index]) = AId) then
    begin
      ABinding := FDefaults[Index];
      Exit(True);
    end;
  ABinding := Default(TSkinBinding);
  Result := False;
end;

procedure TKeyBindingsModel.RemoveOverride(const AId: string);
var
  Index, Tail: Integer;
begin
  Index := OverrideIndex(AId);
  if Index < 0 then
    Exit;
  for Tail := Index to High(FOverrides) - 1 do
    FOverrides[Tail] := FOverrides[Tail + 1];
  SetLength(FOverrides, Length(FOverrides) - 1);
end;

function TKeyBindingsModel.Rows(const ALanguage: IUiLanguage): TKeyBindingRows;
var
  Index, Count, OverrideIdx: Integer;
  Binding: TSkinBinding;
  Row: TKeyBindingRow;
  DefaultTrigger: string;
begin
  SetLength(Result, Length(FDefaults));
  Count := 0;
  for Index := 0 to High(FDefaults) do
  begin
    Binding := FDefaults[Index];
    if not IsKeyBindingInput(Binding) then
      Continue;
    if Binding.Mouse <> '' then
      DefaultTrigger := Binding.Mouse
    else
      DefaultTrigger := Binding.Key;
    Row := Default(TKeyBindingRow);
    Row.Id := KeyBindingSlotId(Binding);
    Row.Kind := KeyBindingKindOf(Binding);
    Row.CommandId := Binding.CommandId;
    Row.Title := KeyBindingCommandTitle(Binding.CommandId, ALanguage);
    Row.DefaultTrigger := DefaultTrigger;
    Row.Trigger := DefaultTrigger;
    OverrideIdx := OverrideIndex(Row.Id);
    Row.Overridden := OverrideIdx >= 0;
    if Row.Overridden then
      Row.Trigger := FOverrides[OverrideIdx].Trigger;
    Result[Count] := Row;
    Inc(Count);
  end;
  SetLength(Result, Count);
end;

function TKeyBindingsModel.Find(const AId: string; const ALanguage: IUiLanguage;
  out ARow: TKeyBindingRow): Boolean;
var
  Rows: TKeyBindingRows;
  Row: TKeyBindingRow;
begin
  Rows := Self.Rows(ALanguage);
  for Row in Rows do
    if Row.Id = AId then
    begin
      ARow := Row;
      Exit(True);
    end;
  ARow := Default(TKeyBindingRow);
  Result := False;
end;

function TKeyBindingsModel.SetTrigger(const AId, ATrigger: string;
  const ALanguage: IUiLanguage; out AConflictTitle: string): Boolean;
var
  Target, Other: TSkinBinding;
  TargetKind: TKeyBindingKind;
  Trigger, OtherId, OtherTrigger, DefaultTrigger: string;
  Index, OverrideIdx: Integer;
  NewOverride: TKeyBindingOverride;
begin
  Result := False;
  AConflictTitle := '';
  if not FindDefault(AId, Target) then
    Exit;
  Trigger := ATrigger.Trim;
  TargetKind := KeyBindingKindOf(Target);
  if Trigger <> '' then
    for Index := 0 to High(FDefaults) do
    begin
      Other := FDefaults[Index];
      if not IsKeyBindingInput(Other) then
        Continue;
      OtherId := KeyBindingSlotId(Other);
      if (OtherId = AId) or (KeyBindingKindOf(Other) <> TargetKind) then
        Continue;
      if Other.Mouse <> '' then
        OtherTrigger := Other.Mouse
      else
        OtherTrigger := Other.Key;
      OverrideIdx := OverrideIndex(OtherId);
      if OverrideIdx >= 0 then
        OtherTrigger := FOverrides[OverrideIdx].Trigger;
      if (OtherTrigger <> '') and SameText(OtherTrigger, Trigger) then
      begin
        AConflictTitle := KeyBindingCommandTitle(Other.CommandId, ALanguage);
        Exit;
      end;
    end;
  if Target.Mouse <> '' then
    DefaultTrigger := Target.Mouse
  else
    DefaultTrigger := Target.Key;
  if SameText(Trigger, DefaultTrigger) then
    RemoveOverride(AId)
  else if OverrideIndex(AId) >= 0 then
  begin
    OverrideIdx := OverrideIndex(AId);
    FOverrides[OverrideIdx].Trigger := Trigger;
  end
  else
  begin
    NewOverride.Id := AId;
    NewOverride.Trigger := Trigger;
    FOverrides := FOverrides + [NewOverride];
  end;
  Result := True;
end;

function TKeyBindingsModel.ResetBinding(const AId: string): Boolean;
begin
  Result := OverrideIndex(AId) >= 0;
  if Result then
    RemoveOverride(AId);
end;

function TKeyBindingsModel.ResetAll: Boolean;
begin
  Result := Length(FOverrides) > 0;
  if Result then
    SetLength(FOverrides, 0);
end;

function TKeyBindingsModel.GetOverrides: TKeyBindingOverrides;
begin
  Result := System.Copy(FOverrides);
end;

function TKeyBindingsModel.HasOverrides: Boolean;
begin
  Result := Length(FOverrides) > 0;
end;

constructor TKeyBindingsPresenter.Create(const AView: IKeyBindingsView;
  const AModel: TKeyBindingsModel; const ALanguage: IUiLanguage;
  const AOnChanged: TProc);
begin
  inherited Create;
  FView := AView;
  FModel := AModel;
  FLanguage := ALanguage;
  FOnChanged := AOnChanged;
end;

function TKeyBindingsPresenter.FilteredRows: TKeyBindingRows;
var
  Rows: TKeyBindingRows;
  Row: TKeyBindingRow;
  Query: string;
begin
  Rows := FModel.Rows(FLanguage);
  Query := FQuery.Trim.ToLower;
  Result := nil;
  for Row in Rows do
    if (Query = '') or (Pos(Query, Row.Title.ToLower) > 0) or
      (Pos(Query, Row.CommandId.ToLower) > 0) or
      (Pos(Query, Row.Trigger.ToLower) > 0) then
      Result := Result + [Row];
end;

procedure TKeyBindingsPresenter.PublishSelection(const ARows: TKeyBindingRows);
var
  Row: TKeyBindingRow;
begin
  for Row in ARows do
    if Row.Id = FSelectedId then
    begin
      FView.ShowKeyBindingSelection(Row, True);
      Exit;
    end;
  FView.ShowKeyBindingSelection(Default(TKeyBindingRow), False);
end;

procedure TKeyBindingsPresenter.Refresh;
var
  Rows: TKeyBindingRows;
  Found: Boolean;
  Row: TKeyBindingRow;
begin
  Rows := FilteredRows;
  Found := False;
  for Row in Rows do
    if Row.Id = FSelectedId then
    begin
      Found := True;
      Break;
    end;
  if not Found then
  begin
    if Length(Rows) > 0 then
      FSelectedId := Rows[0].Id
    else
      FSelectedId := '';
  end;
  FView.ShowKeyBindings(Rows, FSelectedId);
  PublishSelection(Rows);
end;

procedure TKeyBindingsPresenter.Load;
begin
  Refresh;
end;

procedure TKeyBindingsPresenter.Search(const AQuery: string);
begin
  FQuery := AQuery;
  Refresh;
end;

procedure TKeyBindingsPresenter.Select(const AId: string);
begin
  if FSelectedId = AId then
    Exit;
  FSelectedId := AId;
  PublishSelection(FilteredRows);
end;

function TKeyBindingsPresenter.Assign(const AId, ATrigger: string): Boolean;
var
  Conflict: string;
  MessageKey, MessageDefault: string;
begin
  Result := False;
  if not FModel.SetTrigger(AId, ATrigger, FLanguage, Conflict) then
  begin
    FView.ShowKeyBindingStatus(Format(
      UiText(FLanguage, 'keys.conflict', 'Shortcut is already used by %s'), [Conflict]));
    Exit;
  end;
  FSelectedId := AId;
  if Assigned(FOnChanged) then
    FOnChanged();
  Refresh;
  if ATrigger.Trim = '' then
  begin
    MessageKey := 'keys.status.cleared';
    MessageDefault := 'Shortcut cleared';
  end
  else
  begin
    MessageKey := 'keys.status.updated';
    MessageDefault := 'Shortcut updated';
  end;
  FView.ShowKeyBindingStatus(UiText(FLanguage, MessageKey, MessageDefault));
  Result := True;
end;

function TKeyBindingsPresenter.ClearBinding(const AId: string): Boolean;
begin
  Result := Assign(AId, '');
end;

function TKeyBindingsPresenter.ResetBinding(const AId: string): Boolean;
begin
  Result := FModel.ResetBinding(AId);
  if Result then
    if Assigned(FOnChanged) then
      FOnChanged();
  FSelectedId := AId;
  Refresh;
  if Result then
    FView.ShowKeyBindingStatus(UiText(FLanguage, 'keys.status.reset',
      'Shortcut reset to its default'))
  else
    FView.ShowKeyBindingStatus(UiText(FLanguage, 'keys.status.no_change',
      'The shortcut already uses its default'));
end;

procedure TKeyBindingsPresenter.ResetAll;
var
  Changed: Boolean;
begin
  Changed := FModel.ResetAll;
  if Changed and Assigned(FOnChanged) then
    FOnChanged();
  Refresh;
  if Changed then
    FView.ShowKeyBindingStatus(UiText(FLanguage, 'keys.status.reset_all',
      'All shortcuts reset to defaults'))
  else
    FView.ShowKeyBindingStatus(UiText(FLanguage, 'keys.status.no_change',
      'The shortcut already uses its default'));
end;

function TKeyBindingsPresenter.HasOverrides: Boolean;
begin
  Result := FModel.HasOverrides;
end;

end.
