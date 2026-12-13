unit FF2P.Fmx.CommandBar;

interface

uses
  System.Classes,
  System.SysUtils,
  FMX.Forms,
  FMX.Layouts,
  FMX.StdCtrls,
  FMX.Types,
  FF2P.Presentation.CommandBar,
  FF2P.Presentation.Language,
  FF2P.Presentation.Skin,
  FF2P.Fmx.StripScroll;

type
  TCommandBarInput = reference to procedure(AKey: Word; AShift: TShiftState);
  TCommandBarShift = reference to function: TShiftState;

  TCommandBarFrame = class(TFrame, ICommandBarView)
    ButtonScroll: THorzScrollBox;
    ButtonRow: TLayout;
    ViewButton: TButton;
    EditButton: TButton;
    CopyButton: TButton;
    MoveButton: TButton;
    DirectoryButton: TButton;
    DeleteButton: TButton;
    ExitButton: TButton;
    ModifierTimer: TTimer;
    procedure CommandClick(Sender: TObject);
    procedure ExitClick(Sender: TObject);
    procedure ModifierTick(Sender: TObject);
    procedure ScrollResized(Sender: TObject);
  private
    FButtons: array[TCommandBarSlot] of TButton;
    FPresenter: TCommandBarPresenter;
    FScroll: THorizontalStripScroll;
    FHeightChanged: TProc<Single>;
    FReadShift: TCommandBarShift;
    FInput: TCommandBarInput;
    FExit: TProc;
    FResizing: Boolean;
    procedure ScrollReserveChanged(AReserve: Single);
    procedure ShowCommands(const AItems: TCommandBarItems);
  public
    destructor Destroy; override;
    procedure Attach(const AReadShift: TCommandBarShift; const AInput: TCommandBarInput;
      const AExit: TProc);
    procedure BindHeight(const AChanged: TProc<Single>);
    procedure ApplySkin(const ABindings: TArray<TSkinBinding>);
    procedure ApplyLanguage(const ALanguage: IUiLanguage);
  end;

implementation

uses
  System.UITypes,
  FF2P.Fmx.Shortcuts;

{$R *.fmx}

const
  Keys: array[cbF3..cbF8] of Word = (vkF3, vkF4, vkF5, vkF6, vkF7, vkF8);

destructor TCommandBarFrame.Destroy;
begin
  if Assigned(ModifierTimer) then
    ModifierTimer.Enabled := False;
  FreeAndNil(FScroll);
  FPresenter.Free;
  inherited;
end;

procedure TCommandBarFrame.Attach(const AReadShift: TCommandBarShift; const AInput: TCommandBarInput;
  const AExit: TProc);
begin
  FReadShift := AReadShift;
  FInput := AInput;
  FExit := AExit;
  FButtons[cbF3] := ViewButton;
  FButtons[cbF4] := EditButton;
  FButtons[cbF5] := CopyButton;
  FButtons[cbF6] := MoveButton;
  FButtons[cbF7] := DirectoryButton;
  FButtons[cbF8] := DeleteButton;
  FButtons[cbExit] := ExitButton;
  FPresenter := TCommandBarPresenter.Create(Self);
  FScroll := THorizontalStripScroll.Create(ButtonScroll, ButtonRow);
  FScroll.BindHeight(ScrollReserveChanged);
  ModifierTimer.Enabled := True;
  ScrollResized(ButtonScroll);
end;

procedure TCommandBarFrame.BindHeight(const AChanged: TProc<Single>);
begin
  FHeightChanged := AChanged;
  FScroll.Refresh;
end;

procedure TCommandBarFrame.ScrollReserveChanged(AReserve: Single);
begin
  if Assigned(FHeightChanged) then
    FHeightChanged(AdjustStripHeight(ButtonRow.Height, 0, AReserve));
end;

procedure TCommandBarFrame.ScrollResized(Sender: TObject);
var
  Slot: TCommandBarSlot;
  ButtonWidth: Single;
begin
  if not Assigned(FScroll) or FResizing then
    Exit;
  FResizing := True;
  try
    ButtonWidth := CommandBarButtonWidth(ButtonScroll.Width);
    ButtonRow.BeginUpdate;
    try
      ButtonRow.Width := ButtonWidth * Length(FButtons);
      for Slot := Low(Slot) to High(Slot) do
        FButtons[Slot].Width := ButtonWidth;
    finally
      ButtonRow.EndUpdate;
    end;
    FScroll.Refresh;
  finally
    FResizing := False;
  end;
end;

procedure TCommandBarFrame.ApplySkin(const ABindings: TArray<TSkinBinding>);
begin
  FPresenter.ApplySkin(ABindings);
end;

procedure TCommandBarFrame.ApplyLanguage(const ALanguage: IUiLanguage);
begin
  FPresenter.ApplyLanguage(ALanguage);
end;

procedure TCommandBarFrame.ShowCommands(const AItems: TCommandBarItems);
var
  Slot: TCommandBarSlot;
begin
  for Slot := Low(Slot) to High(Slot) do
  begin
    FButtons[Slot].Text := AItems[Slot].Caption;
    FButtons[Slot].Enabled := AItems[Slot].Enabled;
  end;
end;

procedure TCommandBarFrame.ModifierTick(Sender: TObject);
begin
  FPresenter.SetModifierPrefix(ModifierPrefix(FReadShift()));
end;

procedure TCommandBarFrame.CommandClick(Sender: TObject);
var
  Shift: TShiftState;
  Slot: TCommandBarSlot;
begin
  Shift := FReadShift();
  FPresenter.SetModifierPrefix(ModifierPrefix(Shift));
  for Slot := cbF3 to cbF8 do
    if Sender = FButtons[Slot] then
    begin
      if FButtons[Slot].Enabled then
        FInput(Keys[Slot], Shift);
      Exit;
    end;
end;

procedure TCommandBarFrame.ExitClick(Sender: TObject);
begin
  FExit();
end;

end.
