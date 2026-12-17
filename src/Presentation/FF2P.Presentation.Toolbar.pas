unit FF2P.Presentation.Toolbar;

interface

uses
  System.SysUtils, System.Generics.Collections, FF2P.Presentation.Language;

const
  ToolbarDefaultButtonWidth = 70;
  ToolbarMinButtonWidth = 48;
  ToolbarMaxButtonWidth = 320;
  ToolbarButtonHeight = 60;
  ToolbarStripHeight = 62;

type
  TToolbarKind = (tkProgram, tkWindows, tkFF2P);
  TToolbarPage = (tpMain, tpSystem, tpUser);
  TToolbarWindow = (twNormal, twMinimized, twMaximized);

  TToolbarItem = record
    Caption, Icon, Hint, Target, Arguments, Directory: string;
    Kind: TToolbarKind;
    Page: TToolbarPage;
    WindowMode: TToolbarWindow;
    ButtonWidth: Integer;
    function DisplayWidth: Integer;
  end;

  TToolbarChoice = record
    Kind: TToolbarKind;
    GroupName, Caption, Target: string;
    class function Make(AKind: TToolbarKind; const AGroup, ACaption, ATarget: string): TToolbarChoice; static;
  end;

  TToolbarAppearance = record
    IconSize, SmallIconSize: Integer;
    SystemStyle, Flat, Small: Boolean;
    class function Defaults: TToolbarAppearance; static;
    function DisplaySize: Integer;
    function ButtonHeight: Integer;
  end;

  IToolbarEditorDialog = interface
    ['{EDEC2889-FF11-4FE7-9A8A-C48C6C659159}']
    function Edit(const AItems: TArray<TToolbarItem>; const AChoices: TArray<TToolbarChoice>;
      const ALanguage: IUiLanguage; APage: TToolbarPage; const AStyle: TToolbarAppearance;
      out AResult: TArray<TToolbarItem>; out AResultStyle: TToolbarAppearance;
      out ASelectedPage: TToolbarPage): Boolean;
  end;

  IToolbarStore = interface
    function TryLoad(const AKey: string; out AItems: TArray<TToolbarItem>;
      out AStyle: TToolbarAppearance): Boolean;
    procedure Save(const AKey: string; const AItems: TArray<TToolbarItem>;
      const AStyle: TToolbarAppearance);
  end;

  TToolbarRun = reference to procedure(const AItem: TToolbarItem);
  TToolbarDefaults = reference to function: TArray<TToolbarItem>;

  TToolbarEditor = class
  private
    FItems: TList<TToolbarItem>;
    FChoices: TArray<TToolbarChoice>;
    FLanguage: IUiLanguage;
  public
    constructor Create(const AItems: TArray<TToolbarItem>;
      const AChoices: TArray<TToolbarChoice>;
      const ALanguage: IUiLanguage = nil);
    destructor Destroy; override;
    function Items: TArray<TToolbarItem>;
    function Choices(AKind: TToolbarKind; const AGroup: string = ''): TArray<TToolbarChoice>;
    function Update(AIndex: Integer; const AItem: TToolbarItem): Integer;
    procedure Remove(AIndex: Integer);
    function Move(AIndex, AStep: Integer): Integer;
  end;

function ToolbarPageItems(const AItems: TArray<TToolbarItem>; APage: TToolbarPage): TArray<TToolbarItem>;
function ToolbarOtherItems(const AItems: TArray<TToolbarItem>; APage: TToolbarPage): TArray<TToolbarItem>;

implementation

uses System.Math;

function TToolbarItem.DisplayWidth: Integer;
begin
  if ButtonWidth = 0 then
    Exit(ToolbarDefaultButtonWidth);
  Result := EnsureRange(ButtonWidth, ToolbarMinButtonWidth, ToolbarMaxButtonWidth);
end;

class function TToolbarAppearance.Defaults: TToolbarAppearance;
begin
  Result := Default(TToolbarAppearance);
  Result.IconSize := 24;
  Result.SmallIconSize := 16;
  Result.Flat := True;
  Result.SystemStyle := True;
end;

function TToolbarAppearance.ButtonHeight: Integer;
begin
  Result := Max(ToolbarButtonHeight, DisplaySize + 36);
end;

function TToolbarAppearance.DisplaySize: Integer;
begin
  if Small then
    Result := EnsureRange(SmallIconSize, 12, 28)
  else
    Result := EnsureRange(IconSize, 12, 28);
end;

function ToolbarPageItems(const AItems: TArray<TToolbarItem>; APage: TToolbarPage): TArray<TToolbarItem>;
var
  Item: TToolbarItem;
begin
  Result := nil;
  for Item in AItems do
    if Item.Page = APage then
      Result := Result + [Item];
end;

function ToolbarOtherItems(const AItems: TArray<TToolbarItem>; APage: TToolbarPage): TArray<TToolbarItem>;
var
  Item: TToolbarItem;
begin
  Result := nil;
  for Item in AItems do
    if Item.Page <> APage then
      Result := Result + [Item];
end;

class function TToolbarChoice.Make(AKind: TToolbarKind;
  const AGroup, ACaption, ATarget: string): TToolbarChoice;
begin
  Result.Kind := AKind;
  Result.GroupName := AGroup;
  Result.Caption := ACaption;
  Result.Target := ATarget;
end;

constructor TToolbarEditor.Create(const AItems: TArray<TToolbarItem>;
  const AChoices: TArray<TToolbarChoice>; const ALanguage: IUiLanguage);
begin
  inherited Create;
  FItems := TList<TToolbarItem>.Create;
  FItems.AddRange(AItems);
  FChoices := AChoices;
  FLanguage := ALanguage;
end;

destructor TToolbarEditor.Destroy;
begin
  FItems.Free;
  inherited;
end;

function TToolbarEditor.Items: TArray<TToolbarItem>;
begin
  Result := FItems.ToArray;
end;

function TToolbarEditor.Choices(AKind: TToolbarKind; const AGroup: string): TArray<TToolbarChoice>;
var
  Choice: TToolbarChoice;
begin
  Result := nil;
  for Choice in FChoices do
    if (Choice.Kind = AKind) and ((AGroup = '') or (Choice.GroupName = AGroup)) then
      Result := Result + [Choice];
end;

function TToolbarEditor.Update(AIndex: Integer; const AItem: TToolbarItem): Integer;
begin
  if AItem.Caption.Trim.IsEmpty or AItem.Target.Trim.IsEmpty then
    raise EArgumentException.Create(UiText(FLanguage, 'toolbar.name_required',
      'Specify a button name and a command'));
  Result := AIndex;
  if AIndex < 0 then
    Result := FItems.Add(AItem)
  else
    FItems[AIndex] := AItem;
end;

procedure TToolbarEditor.Remove(AIndex: Integer);
begin
  if (AIndex >= 0) and (AIndex < FItems.Count) then
    FItems.Delete(AIndex);
end;

function TToolbarEditor.Move(AIndex, AStep: Integer): Integer;
begin
  Result := AIndex;
  if (AIndex < 0) or (AIndex >= FItems.Count) or
    (AIndex + AStep < 0) or (AIndex + AStep >= FItems.Count) then
    Exit;
  Result := AIndex + AStep;
  FItems.Exchange(AIndex, Result);
end;

end.
