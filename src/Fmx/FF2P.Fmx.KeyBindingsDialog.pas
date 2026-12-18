unit FF2P.Fmx.KeyBindingsDialog;

interface

uses
  System.Classes,
  System.SysUtils,
  System.UITypes,
  FMX.Types,
  FMX.Controls,
  FMX.Forms,
  FMX.Layouts,
  FMX.ListBox,
  FMX.Objects,
  FMX.StdCtrls,
  FMX.Edit,
  FF2P.Fmx.AppFonts,
  FF2P.Presentation.Language,
  FF2P.Presentation.KeyBindings;

type
  TKeyBindingsForm = class(TForm, IKeyBindingsView)
    Background: TRectangle;
    Content: TLayout;
    HeaderLabel: TLabel;
    HintLabel: TLabel;
    FilterEdit: TEdit;
    Footer: TLayout;
    CloseButton: TButton;
    StatusLabel: TLabel;
    Body: TLayout;
    SidePanel: TLayout;
    SelectedCommandLabel: TLabel;
    ShortcutLabel: TLabel;
    AssignButton: TButton;
    ClearButton: TButton;
    ResetButton: TButton;
    ResetAllButton: TButton;
    CaptureArea: TRectangle;
    CaptureHint: TLabel;
    BindingsList: TListBox;
    procedure FilterChange(Sender: TObject);
    procedure SelectionChanged(Sender: TObject);
    procedure AssignClick(Sender: TObject);
    procedure ClearClick(Sender: TObject);
    procedure ResetClick(Sender: TObject);
    procedure ResetAllClick(Sender: TObject);
    procedure CloseClick(Sender: TObject);
    procedure CaptureKeyDown(Sender: TObject; var Key: Word; var KeyChar: WideChar;
      Shift: TShiftState);
    procedure CaptureMouseDown(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Single);
  private
    FPresenter: TKeyBindingsPresenter;
    FLanguage: IUiLanguage;
    FVisibleIds: TArray<string>;
    FUpdating: Boolean;
    FCapturing: Boolean;
    FSelectedRow: TKeyBindingRow;
    FHasSelection: Boolean;
    procedure ApplyLanguage(const ALanguage: IUiLanguage);
    procedure EndCapture;
    function TriggerDisplay(const ARow: TKeyBindingRow): string;
    function IdleCaptureText: string;
  public
    destructor Destroy; override;
    procedure Attach(AModel: TKeyBindingsModel; const ALanguage: IUiLanguage;
      const AOnChanged: TProc = nil);
    procedure ShowKeyBindings(const ARows: TKeyBindingRows; const ASelectedId: string);
    procedure ShowKeyBindingSelection(const ARow: TKeyBindingRow;
      const AHasSelection: Boolean);
    procedure ShowKeyBindingStatus(const AMessage: string);
  end;

implementation

uses
  Winapi.Windows,
  FF2P.Fmx.Shortcuts;

{$R *.fmx}

destructor TKeyBindingsForm.Destroy;
begin
  FreeAndNil(FPresenter);
  inherited;
end;

function TKeyBindingsForm.IdleCaptureText: string;
begin
  Result := UiText(FLanguage, 'keys.capture_idle',
    'Click here and press a key or mouse button');
end;

function TKeyBindingsForm.TriggerDisplay(const ARow: TKeyBindingRow): string;
begin
  if ARow.Trigger = '' then
    Exit(UiText(FLanguage, 'keys.none', '(none)'));
  if ARow.Kind = kbMouse then
    Result := UiText(FLanguage, 'keys.mouse_prefix', 'Mouse') + ': ' + ARow.Trigger
  else
    Result := ARow.Trigger;
end;

procedure TKeyBindingsForm.ApplyLanguage(const ALanguage: IUiLanguage);
begin
  FLanguage := ALanguage;
  Caption := UiText(FLanguage, 'keys.caption', 'Keys and mouse');
  HeaderLabel.Text := Caption;
  HintLabel.Text := UiText(FLanguage, 'keys.hint',
    'Select a command and assign a shortcut. Changes apply immediately.');
  FilterEdit.TextPrompt := UiText(FLanguage, 'keys.search', 'Search commands');
  AssignButton.Text := UiText(FLanguage, 'keys.assign', 'Assign shortcut');
  ClearButton.Text := UiText(FLanguage, 'keys.clear', 'Remove shortcut');
  ResetButton.Text := UiText(FLanguage, 'keys.reset', 'Reset to default');
  ResetAllButton.Text := UiText(FLanguage, 'keys.reset_all', 'Reset all');
  CloseButton.Text := UiText(FLanguage, 'keys.close', 'Close');
  if FCapturing then
    CaptureHint.Text := UiText(FLanguage, 'keys.capture',
      'Press a key combination or mouse button (Esc cancels)')
  else
    CaptureHint.Text := IdleCaptureText;
end;

procedure TKeyBindingsForm.Attach(AModel: TKeyBindingsModel;
  const ALanguage: IUiLanguage; const AOnChanged: TProc);
begin
  FreeAndNil(FPresenter);
  CaptureArea.CanFocus := True;
  CaptureArea.TabStop := True;
  CaptureArea.OnKeyDown := CaptureKeyDown;
  CaptureArea.OnMouseDown := CaptureMouseDown;
  FPresenter := TKeyBindingsPresenter.Create(Self, AModel, ALanguage, AOnChanged);
  ApplyLanguage(ALanguage);
  FPresenter.Load;
  ApplyDialogFont(Self);
end;

procedure TKeyBindingsForm.EndCapture;
begin
  FCapturing := False;
  CaptureHint.Text := IdleCaptureText;
end;

procedure TKeyBindingsForm.ShowKeyBindings(const ARows: TKeyBindingRows;
  const ASelectedId: string);
var
  Index, SelectedIndex: Integer;
begin
  FUpdating := True;
  BindingsList.Items.BeginUpdate;
  try
    BindingsList.Items.Clear;
    SetLength(FVisibleIds, Length(ARows));
    SelectedIndex := -1;
    for Index := 0 to High(ARows) do
    begin
      FVisibleIds[Index] := ARows[Index].Id;
      BindingsList.Items.Add(ARows[Index].Title + '  -  ' +
        TriggerDisplay(ARows[Index]));
      if ARows[Index].Id = ASelectedId then
        SelectedIndex := Index;
    end;
    BindingsList.ItemIndex := SelectedIndex;
  finally
    BindingsList.Items.EndUpdate;
    FUpdating := False;
  end;
end;

procedure TKeyBindingsForm.ShowKeyBindingSelection(const ARow: TKeyBindingRow;
  const AHasSelection: Boolean);
begin
  FSelectedRow := ARow;
  FHasSelection := AHasSelection;
  if AHasSelection then
  begin
    SelectedCommandLabel.Text := ARow.Title;
    ShortcutLabel.Text := TriggerDisplay(ARow);
  end
  else
  begin
    SelectedCommandLabel.Text := UiText(FLanguage, 'keys.select',
      'Select a command');
    ShortcutLabel.Text := '';
  end;
  AssignButton.Enabled := AHasSelection;
  ClearButton.Enabled := AHasSelection and (ARow.Trigger <> '');
  ResetButton.Enabled := AHasSelection and ARow.Overridden;
  ResetAllButton.Enabled := Assigned(FPresenter) and FPresenter.HasOverrides;
end;

procedure TKeyBindingsForm.ShowKeyBindingStatus(const AMessage: string);
begin
  StatusLabel.Text := AMessage;
end;

procedure TKeyBindingsForm.FilterChange(Sender: TObject);
begin
  if FUpdating then
    Exit;
  if FCapturing then
    EndCapture;
  if Assigned(FPresenter) then
    FPresenter.Search(FilterEdit.Text);
end;

procedure TKeyBindingsForm.SelectionChanged(Sender: TObject);
begin
  if FUpdating or not Assigned(FPresenter) then
    Exit;
  if (BindingsList.ItemIndex < 0) or
    (BindingsList.ItemIndex >= Length(FVisibleIds)) then
    Exit;
  if FCapturing then
    EndCapture;
  FPresenter.Select(FVisibleIds[BindingsList.ItemIndex]);
end;

procedure TKeyBindingsForm.AssignClick(Sender: TObject);
begin
  if not FHasSelection or not Assigned(FPresenter) then
    Exit;
  if FCapturing then
  begin
    EndCapture;
    Exit;
  end;
  FCapturing := True;
  CaptureHint.Text := UiText(FLanguage, 'keys.capture',
    'Press a key combination or mouse button (Esc cancels)');
  StatusLabel.Text := '';
  if Visible then
    CaptureArea.SetFocus;
end;

procedure TKeyBindingsForm.ClearClick(Sender: TObject);
begin
  if FHasSelection and Assigned(FPresenter) then
  begin
    EndCapture;
    FPresenter.ClearBinding(FSelectedRow.Id);
  end;
end;

procedure TKeyBindingsForm.ResetClick(Sender: TObject);
begin
  if FHasSelection and Assigned(FPresenter) then
  begin
    EndCapture;
    FPresenter.ResetBinding(FSelectedRow.Id);
  end;
end;

procedure TKeyBindingsForm.ResetAllClick(Sender: TObject);
begin
  if Assigned(FPresenter) then
  begin
    EndCapture;
    FPresenter.ResetAll;
  end;
end;

procedure TKeyBindingsForm.CloseClick(Sender: TObject);
begin
  Close;
end;

procedure TKeyBindingsForm.CaptureKeyDown(Sender: TObject; var Key: Word;
  var KeyChar: WideChar; Shift: TShiftState);
const
  ModifierKeys: array[0..6] of Word = (VK_SHIFT, VK_CONTROL, VK_MENU, VK_LWIN,
    VK_RWIN, VK_LSHIFT, VK_RSHIFT);
var
  Index: Integer;
  Trigger: string;
begin
  if not FCapturing or not FHasSelection or not Assigned(FPresenter) then
    Exit;
  for Index := 0 to High(ModifierKeys) do
    if Key = ModifierKeys[Index] then
    begin
      Key := 0;
      KeyChar := #0;
      Exit;
    end;
  if Key = VK_ESCAPE then
  begin
    Key := 0;
    KeyChar := #0;
    EndCapture;
    Exit;
  end;
  if FSelectedRow.Kind = kbMouse then
    Exit;
  Trigger := ShortcutName(Key, Shift);
  if Trigger = '' then
    Exit;
  Key := 0;
  KeyChar := #0;
  FCapturing := False;
  CaptureHint.Text := IdleCaptureText;
  FPresenter.Assign(FSelectedRow.Id, Trigger);
end;

procedure TKeyBindingsForm.CaptureMouseDown(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Single);
var
  Trigger: string;
begin
  if Visible then
    CaptureArea.SetFocus;
  if not FCapturing or not FHasSelection or not Assigned(FPresenter) then
    Exit;
  if FSelectedRow.Kind = kbKey then
    Exit;
  Trigger := MouseGesture(Button, Shift);
  if Trigger = '' then
    Exit;
  FCapturing := False;
  CaptureHint.Text := IdleCaptureText;
  FPresenter.Assign(FSelectedRow.Id, Trigger);
end;

end.
