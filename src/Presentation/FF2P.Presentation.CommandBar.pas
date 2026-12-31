unit FF2P.Presentation.CommandBar;

interface

uses
  FF2P.Presentation.Language,
  FF2P.Presentation.Skin;

type
  TCommandBarSlot = (cbF3, cbF4, cbF5, cbF6, cbF7, cbF8, cbExit);
  TCommandBarItem = record
    Caption: string;
    Enabled: Boolean;
  end;
  TCommandBarItems = array[TCommandBarSlot] of TCommandBarItem;

  ICommandBarView = interface
    procedure ShowCommands(const AItems: TCommandBarItems);
  end;

  TCommandBarPresenter = class
  private
    FView: ICommandBarView;
    FBindings: TArray<TSkinBinding>;
    FLanguage: IUiLanguage;
    FModifierPrefix: string;
    function TryBinding(const AKey: string; out ABinding: TSkinBinding): Boolean;
    procedure Refresh;
  public
    constructor Create(const AView: ICommandBarView);
    procedure ApplySkin(const ABindings: TArray<TSkinBinding>);
    procedure ApplyLanguage(const ALanguage: IUiLanguage);
    procedure SetModifierPrefix(const APrefix: string);
  end;

function CommandBarButtonWidth(AViewportWidth: Single): Single;

implementation

uses
  System.Math,
  System.SysUtils;

function CommandBarButtonWidth(AViewportWidth: Single): Single;
const
  MinimumButtonWidth = 70;
begin
  Result := Max(MinimumButtonWidth, AViewportWidth / (Ord(High(TCommandBarSlot)) + 1));
end;

type
  TCommandCaption = record
    Id, LanguageKey, Fallback: string;
  end;

const
  ExitShortcut = 'Alt+F4';
  FunctionKeys: array[cbF3..cbF8] of string = ('F3', 'F4', 'F5', 'F6', 'F7', 'F8');
  Captions: array[0..9] of TCommandCaption = (
    (Id: 'files.view'; LanguageKey: 'files.view'; Fallback: 'View'),
    (Id: 'files.edit'; LanguageKey: 'files.edit'; Fallback: 'Edit'),
    (Id: 'files.view-external'; LanguageKey: 'files.view-external'; Fallback: 'View (ext.)'),
    (Id: 'files.edit-external'; LanguageKey: 'files.edit-external'; Fallback: 'Edit (ext.)'),
    (Id: 'files.copy'; LanguageKey: 'files.copy'; Fallback: 'Copy'),
    (Id: 'files.move'; LanguageKey: 'files.move'; Fallback: 'Move'),
    (Id: 'files.create-directory'; LanguageKey: 'command_bar.directory'; Fallback: 'Directory'),
    (Id: 'files.delete'; LanguageKey: 'files.delete'; Fallback: 'Delete'),
    (Id: 'files.search'; LanguageKey: 'search.title'; Fallback: 'Find files'),
    (Id: 'files.rename'; LanguageKey: 'files.rename'; Fallback: 'Rename'));

constructor TCommandBarPresenter.Create(const AView: ICommandBarView);
begin
  inherited Create;
  FView := AView;
end;

function CaptionFor(const ACommand: string; const ALanguage: IUiLanguage): string;
var
  Entry: TCommandCaption;
begin
  for Entry in Captions do
    if SameText(Entry.Id, ACommand) then
      Exit(UiText(ALanguage, Entry.LanguageKey, Entry.Fallback));
  Result := ACommand;
end;

function TCommandBarPresenter.TryBinding(const AKey: string; out ABinding: TSkinBinding): Boolean;
var
  Binding: TSkinBinding;
begin
  for Binding in FBindings do
    if SameText(Binding.Key, AKey) then
    begin
      ABinding := Binding;
      Exit(True);
    end;
  ABinding := Default(TSkinBinding);
  Result := False;
end;

procedure TCommandBarPresenter.Refresh;
var
  Items: TCommandBarItems;
  Slot: TCommandBarSlot;
  Binding: TSkinBinding;
  Key: string;
begin
  Items := Default(TCommandBarItems);

  for Slot := cbF3 to cbF8 do
  begin
    Key := FModifierPrefix + FunctionKeys[Slot];
    Items[Slot].Caption := Key;
    if TryBinding(Key, Binding) then
    begin
      Items[Slot].Caption := Key + ' ' + CaptionFor(Binding.CommandId, FLanguage);
      Items[Slot].Enabled := True;
    end;
  end;

  Items[cbExit].Caption := UiText(FLanguage, 'command_bar.exit', 'Exit');
  if not TryBinding(ExitShortcut, Binding) then
    Items[cbExit].Caption := ExitShortcut + ' ' + Items[cbExit].Caption;
  Items[cbExit].Enabled := True;
  FView.ShowCommands(Items);
end;

procedure TCommandBarPresenter.ApplySkin(const ABindings: TArray<TSkinBinding>);
begin
  FBindings := System.Copy(ABindings);
  Refresh;
end;

procedure TCommandBarPresenter.ApplyLanguage(const ALanguage: IUiLanguage);
begin
  FLanguage := ALanguage;
  Refresh;
end;

procedure TCommandBarPresenter.SetModifierPrefix(const APrefix: string);
begin
  if FModifierPrefix = APrefix then
    Exit;
  FModifierPrefix := APrefix;
  Refresh;
end;

end.
