unit FF2P.Fmx.ActionBar;

interface

uses
  System.Classes,
  System.SysUtils,
  FMX.Types,
  FMX.Controls,
  FMX.Forms,
  FMX.StdCtrls,
  FMX.Layouts,
  FMX.ListBox,
  FF2P.Presentation.Actions,
  FF2P.Presentation.Language,
  FF2P.Presentation.Toolbar,
  FF2P.Presentation.Skin,
  FF2P.Fmx.FrameHost,
  FF2P.Fmx.AppFonts,
  FF2P.Fmx.ToolbarTile;

type
  TActionBarFrame = class(TFrame, IActionBarView)
    ActionsList: TListBox;
    ToolbarSettings: TButton;
    SettingsSlot: TLayout;
    procedure SettingsClick(Sender: TObject);
    procedure ActionsResized(Sender: TObject);
    procedure ActionClick(const Sender: TCustomListBox; const Item: TListBoxItem);
  private
    FPresenter: TActionBarPresenter;
    FOrientation: TActionOrientation;
    FContentWidth, FBaseHeight, FAppliedReserve, FButtonHeight: Single;
    FSideTiles: TArray<TToolbarTile>;
    FRendering: Boolean;
    FHeightChanged: TProc<Single>;
    FGetChoices: TFunc<TArray<TToolbarChoice>>;
    FLanguage: IUiLanguage;
  public
    destructor Destroy; override;
    procedure Attach(APresenter: TActionBarPresenter; const AGetChoices: TFunc<TArray<TToolbarChoice>>;
      const ALanguage: IUiLanguage);
    procedure BindStripHeight(const AChanged: TProc<Single>);
    procedure ShowActions(const AButtons: TArray<TToolbarItem>; AOrientation: TActionOrientation;
      const AStyle: TToolbarAppearance);
    procedure ShowActionStatus(const AMessage: string);
  end;

  TActionBarFactory = class(TInterfacedObject, IFrameFactory)
  private
    FDispatch: IActionDispatcher;
    FBindings: TBindingSource;
    FStore: IToolbarStore;
    FDefaults: TToolbarDefaults;
    FGetChoices: TFunc<TArray<TToolbarChoice>>;
    FRun: TToolbarRun;
    FLanguage: IUiLanguage;
  public
    constructor Create(const ADispatch: IActionDispatcher; const ABindings: TBindingSource; const AStore: IToolbarStore;
      const AGetChoices: TFunc<TArray<TToolbarChoice>>; const ARun: TToolbarRun;
      const ALanguage: IUiLanguage; const ADefaults: TToolbarDefaults);
    function MakeFrame(const ASpec: TFrameSpec): TFrameInstance;
  end;

implementation

uses
  System.UITypes, FMX.Graphics, FMX.DialogService, FF2P.Fmx.ToolbarEditor,
  FF2P.Fmx.ToolbarIcons;

{$R *.fmx}

destructor TActionBarFrame.Destroy;
begin
  FPresenter.Free;
  inherited;
end;

procedure TActionBarFrame.Attach(APresenter: TActionBarPresenter;
  const AGetChoices: TFunc<TArray<TToolbarChoice>>; const ALanguage: IUiLanguage);
begin
  FPresenter := APresenter;
  FGetChoices := AGetChoices;
  FLanguage := ALanguage;
  ToolbarSettings.Hint := UiText(ALanguage, 'toolbar.title', 'Configure action bar');
  FPresenter.Refresh;
end;

procedure TActionBarFrame.ShowActions(const AButtons: TArray<TToolbarItem>;
  AOrientation: TActionOrientation; const AStyle: TToolbarAppearance);
const
  Layouts: array[TActionOrientation] of TListStyle = (TListStyle.Horizontal, TListStyle.Vertical);
var
  Button: TToolbarItem;
  Action: TToolbarItem;
  Item: TListBoxItem;
  Tile: TToolbarTile;
  Choice: TToolbarChoice;
  Choices: TArray<TToolbarChoice>;
begin
  FRendering := True;
  FOrientation := AOrientation;
  FButtonHeight := AStyle.ButtonHeight;
  if AOrientation = aoVertical then
  begin
    SettingsSlot.Align := TAlignLayout.Top;
    ToolbarSettings.Height := SettingsSlot.Height;
  end
  else
  begin
    SettingsSlot.Align := TAlignLayout.Left;
    ToolbarSettings.Height := FButtonHeight;
  end;
  ActionsList.ListStyle := Layouts[AOrientation];
  ActionsList.ItemWidth := 0;
  ActionsList.ItemHeight := FButtonHeight;
  FContentWidth := 0;
  FSideTiles := nil;
  ActionsList.Items.BeginUpdate;
  try
    ActionsList.Items.Clear;
    if Assigned(FGetChoices) then
      Choices := FGetChoices()
    else
      Choices := nil;
    for Button in AButtons do
    begin
      Action := Button;
      if (Action.Caption = '') or SameText(Action.Caption, Action.Target) then
        for Choice in Choices do
          if (Action.Kind = tkFF2P) and SameText(Choice.Target, Action.Target) then
          begin
            Action.Caption := Choice.Caption;
            Break;
          end;
      Item := TListBoxItem.Create(ActionsList);
      Item.Text := Action.Caption;
      Item.Hint := Action.Hint;
      Item.ShowHint := Action.Hint <> '';
      if IsToolbarGlyph(Action.Icon) then
        Item.Text := Action.Icon + ' ' + Action.Caption;
      Item.StyledSettings := Item.StyledSettings - [TStyledSetting.FontColor];
      Item.TextSettings.FontColor := TAlphaColors.Null;
      Item.Size.PlatformDefault := False;
      Item.Width := Action.DisplayWidth;
      Item.Height := FButtonHeight;
      FContentWidth := FContentWidth + Item.Width + Item.Margins.Left + Item.Margins.Right;
      ActionsList.AddObject(Item);
      Tile := TToolbarTile.Create(Item);
      Tile.Parent := Item;
      if AOrientation = aoVertical then
      begin
        Tile.Align := TAlignLayout.Left;
        Tile.Tag := Action.DisplayWidth;
        FSideTiles := FSideTiles + [Tile];
      end;
      Tile.ShowItem(Action, AStyle);
    end;
  finally
    ActionsList.Items.EndUpdate;
    FRendering := False;
  end;
  ActionsResized(ActionsList);
end;

procedure TActionBarFrame.ActionsResized(Sender: TObject);
var
  Reserve: Single;
  ShowBars: Boolean;
  Tile: TToolbarTile;
begin
  if FRendering then
    Exit;
  if FOrientation = aoVertical then
  begin
    ActionsList.ShowScrollBars := True;
    for Tile in FSideTiles do
      Tile.Width := ToolbarSideWidth(Tile.Tag, ActionsList.Width, ActionsList.Tag);
    Exit;
  end;

  Reserve := HorizontalScrollReserve(ActionsList.Width, FContentWidth, ActionsList.Tag);
  ShowBars := Reserve > 0;
  if ActionsList.ShowScrollBars <> ShowBars then
    ActionsList.ShowScrollBars := ShowBars;
  if Assigned(FHeightChanged) then
  begin
    Reserve := ToolbarHeightReserve(FBaseHeight, 0, Reserve,
      FButtonHeight + ToolbarStripHeight - ToolbarButtonHeight);
    if Reserve <> FAppliedReserve then
    begin
      FAppliedReserve := Reserve;
      FHeightChanged(Reserve);
    end;
  end;
end;

procedure TActionBarFrame.BindStripHeight(const AChanged: TProc<Single>);
begin
  FHeightChanged := AChanged;
  if Parent is TControl then
    FBaseHeight := TControl(Parent).Height - FAppliedReserve;
  ActionsResized(ActionsList);
end;

procedure TActionBarFrame.ShowActionStatus(const AMessage: string);
begin
  Hint := AMessage;
  ShowHint := AMessage <> '';
end;

procedure TActionBarFrame.SettingsClick(Sender: TObject);
var
  Form: TToolbarEditorForm;
  Dialog: IToolbarEditorDialog;
  Items: TArray<TToolbarItem>;
  Page: TToolbarPage;
  Appearance: TToolbarAppearance;
begin
  Form := TToolbarEditorForm.Create(Self);
  Dialog := Form;
  try
    try
      if Dialog.Edit(FPresenter.Items, FGetChoices() + FPresenter.SkinChoices, FLanguage,
        FPresenter.Page, FPresenter.Style, Items, Appearance, Page) then
      begin
        FPresenter.Replace(Items, Appearance);
        FPresenter.SelectPage(Page);
      end;
    except
      on Error: Exception do
        TDialogService.ShowMessage(Error.Message);
    end;
  finally
    Dialog := nil;
    Form.Free;
  end;
end;

procedure TActionBarFrame.ActionClick(const Sender: TCustomListBox; const Item: TListBoxItem);
begin
  FPresenter.Activate(Item.Index);
end;

constructor TActionBarFactory.Create(const ADispatch: IActionDispatcher;
  const ABindings: TBindingSource; const AStore: IToolbarStore;
      const AGetChoices: TFunc<TArray<TToolbarChoice>>; const ARun: TToolbarRun;
      const ALanguage: IUiLanguage; const ADefaults: TToolbarDefaults);
begin
  inherited Create;
  FDispatch := ADispatch;
  FBindings := ABindings;
  FStore := AStore;
  FGetChoices := AGetChoices;
  FRun := ARun;
  FLanguage := ALanguage;
  FDefaults := ADefaults;
end;

function TActionBarFactory.MakeFrame(const ASpec: TFrameSpec): TFrameInstance;
var
  View: TActionBarFrame;
begin
  Result := Default(TFrameInstance);
  View := TActionBarFrame.Create(nil);
  try
    View.Attach(TActionBarPresenter.Create(View, FDispatch, FBindings, ASpec, FStore, FRun, FDefaults),
      FGetChoices, FLanguage);
    ApplyFontToControlTree(View, GetCurrentUiFonts.ActionBar);
    Result.View := View;
    Result.BindStripHeight := View.BindStripHeight;
  except
    View.Free;
    raise;
  end;
end;

end.
