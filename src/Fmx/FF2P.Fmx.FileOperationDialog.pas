unit FF2P.Fmx.FileOperationDialog;

interface

uses
  System.Classes,
  System.SysUtils,
  System.IOUtils,
  System.UITypes,
  System.Types,
  FMX.ComboEdit,
  FMX.Forms,
  FMX.Types,
  FMX.Controls,
  FMX.Controls.Presentation,
  FMX.StdCtrls,
  FMX.Edit,
  FMX.ListBox,
  FMX.Menus,
  FMX.Objects,
  FMX.Dialogs,
  FF2P.Fmx.AppFonts,
  FF2P.Fmx.NameFocus,
  FF2P.Presentation.NameEdit,
  FF2P.Fmx.ToolbarIcons,
  FF2P.Core.FilePorts,
  FF2P.Core.FileCommands,
  FF2P.Core.Operations,
  FF2P.Presentation.Copy,
  FF2P.Presentation.Language;

type
  TAttributeEntrySource = reference to function(const ASource: string;
    out AEntry: TFileEntry): Boolean;

  TFileOperationForm = class(TForm)
    Description: TLabel;
    SummaryLabel: TLabel;
    ConflictLabel: TLabel;
    ConflictCombo: TComboBox;
    AskConflictCheck: TCheckBox;
    DeclineButton: TButton;
    NameEdit: TComboEdit;
    AddressEdit: TEdit;
    RunButton: TButton;
    QueueButton: TButton;
    CancelButton: TButton;
    NewFolderButton: TButton;
    FilterLabel: TLabel;
    FilterEdit: TComboEdit;
    FilterMenuButton: TButton;
    FileCountIcon: TImage;
    FileCountLabel: TLabel;
    FolderCountIcon: TImage;
    FolderCountLabel: TLabel;
    NtfsRightsCheck: TCheckBox;
    VerifyCrcCheck: TCheckBox;
    TreeButton: TButton;
    OptionsButton: TButton;
    ReadOnlyCheck: TCheckBox;
    HiddenCheck: TCheckBox;
    SystemCheck: TCheckBox;
    ArchiveCheck: TCheckBox;
    RecursiveCheck: TCheckBox;
    AttrHint: TLabel;
    DateChangeCheck: TCheckBox;
    DateEdit: TEdit;
    TimeEdit: TEdit;
    NowButton: TButton;
    LoadLabel: TLabel;
    LoadSourceButton: TButton;
    LoadTargetButton: TButton;
    NameTemplateMenu: TPopupMenu;
    procedure FocusNameOnShow(Sender: TObject);
    procedure DialogKeyDown(Sender: TObject; var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
    procedure ComboEditKeyDown(Sender: TObject; var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
    procedure AttributeCheckClick(Sender: TObject);
    procedure DateChangeClick(Sender: TObject);
    procedure NowButtonClick(Sender: TObject);
    procedure LoadSourceClick(Sender: TObject);
    procedure LoadTargetClick(Sender: TObject);
    procedure ConflictPolicyChanged(Sender: TObject);
    procedure OptionsButtonClick(Sender: TObject);
    procedure NewFolderButtonClick(Sender: TObject);
    procedure NameTemplateClick(Sender: TObject);
    procedure FilterMenuButtonClick(Sender: TObject);
    procedure TreeButtonClick(Sender: TObject);
  private
    FInitialFocusSet: Boolean;
    FNameKind: TNameEditKind;
    FCursorEntry: TAttributeEntrySource;
    FLoading: Boolean;
    FTransferLayout, FOptionsExpanded: Boolean;
    FNameTemplateMode: Boolean;
    FDestinationItemName: string;
    FLanguage: IUiLanguage;
    FOptionsMoreText, FOptionsLessText: string;
    function AttributeCheckFor(const AAttribute: TFileAttribute): TCheckBox;
    procedure ApplyTransferLayout;
    procedure ApplyNameLayout(AWithAddress, AWithTemplates: Boolean);
    procedure ApplyWarningLayout(const AText: string);
    procedure UpdateOptionsLayout;
    procedure ChooseDestinationFolder;
    procedure SetDestinationFolder(const ADirectory: string);
  public
    function AttributeState(const ACheck: TCheckBox): TAttributeChange;
    procedure SetAttributeState(const ACheck: TCheckBox; AState: TAttributeChange);
    procedure InsertNameToken(const AToken: string);
    procedure LoadFromPanel(const ASource: string);
  end;

  TFileDialogModal = reference to function(ADialog: TFileOperationForm): TModalResult;

  TFileCommandPrompt = class(TInterfacedObject, IFileCommandPrompt, IFileNamePrompt)
  private
    FOwner: TComponent;
    FLanguage: IUiLanguage;
    FShowDialog: TFileDialogModal;
    FCursorEntry: TAttributeEntrySource;
    procedure ApplyLanguage(ADialog: TFileOperationForm);
  public
    constructor Create(AOwner: TComponent; const ALanguage: IUiLanguage = nil;
      const AShowDialog: TFileDialogModal = nil;
      const ACursorEntry: TAttributeEntrySource = nil);
    function AskName(const ACaption, AInitial: string; out AName: string): Boolean;
    function AskText(const ACaption, AInitial: string; out AText: string;
      AAllowEmpty: Boolean): Boolean;
    function Confirm(const ARequest: TFileConfirmation): TFileDecision;
    function ConfirmWarning(const ACaptionKey, ACaptionDefault, AMessageKey,
      AMessageDefault: string): Boolean;
  end;

function EditBookmarkFields(AOwner: TComponent; var AAlias, AAddress: string;
  AFolder: Boolean; const ALanguage: IUiLanguage = nil): Boolean;

implementation

{$R *.fmx}

function ParseAttributeDateTime(const ADate, ATime: string; out AValue: TDateTime): Boolean;
var
  DateParts, TimeParts: TArray<string>;
  YearValue, MonthValue, DayValue, HourValue, MinuteValue, SecondValue: Integer;
  TimeValue: TDateTime;
begin
  Result := False;
  DateParts := ADate.Trim.Split(['.', '-', '/']);
  if Length(DateParts) <> 3 then
    Exit;
  if not TryStrToInt(DateParts[0], DayValue) or not TryStrToInt(DateParts[1], MonthValue) or
    not TryStrToInt(DateParts[2], YearValue) then
    Exit;
  TimeParts := ATime.Trim.Split([':']);
  HourValue := 0;
  MinuteValue := 0;
  SecondValue := 0;
  if Length(TimeParts) < 1 then
    Exit;
  if not TryStrToInt(TimeParts[0], HourValue) then
    Exit;
  if Length(TimeParts) >= 2 then
    if not TryStrToInt(TimeParts[1], MinuteValue) then
      Exit;
  if Length(TimeParts) >= 3 then
    if not TryStrToInt(TimeParts[2], SecondValue) then
      Exit;
  if not TryEncodeDate(YearValue, MonthValue, DayValue, AValue) then
    Exit;
  if not TryEncodeTime(HourValue, MinuteValue, SecondValue, 0, TimeValue) then
    Exit;
  AValue := AValue + TimeValue;
  Result := True;
end;

function TransferBytesText(ABytes: Int64; const ALanguage: IUiLanguage): string;
const
  Kilo = Int64(1024);
  Mega = Kilo * 1024;
  Giga = Mega * 1024;
var
  UnitText: string;
  Value: Double;
begin
  if ABytes < Kilo then
    Exit(Format('%d %s', [ABytes,
      UiText(ALanguage, 'operation.unit_bytes', 'bytes')]));
  if ABytes < Mega then
  begin
    Value := ABytes / Kilo;
    UnitText := UiText(ALanguage, 'operation.unit_kb', 'KB');
  end
  else if ABytes < Giga then
  begin
    Value := ABytes / Mega;
    UnitText := UiText(ALanguage, 'operation.unit_mb', 'MB');
  end
  else
  begin
    Value := ABytes / Giga;
    UnitText := UiText(ALanguage, 'operation.unit_gb', 'GB');
  end;
  Result := Format('%.1f %s', [Value, UnitText]);
end;

function EditBookmarkFields(AOwner: TComponent; var AAlias, AAddress: string;
  AFolder: Boolean; const ALanguage: IUiLanguage = nil): Boolean;
var
  Dialog: TFileOperationForm;
begin
  Dialog := TFileOperationForm.Create(AOwner);
  try
    Dialog.Caption := UiText(ALanguage, 'prompt.edit_bookmark', 'Edit bookmark');
    Dialog.Description.Text := UiText(ALanguage, 'prompt.alias_target',
      'Alias and target path');
    Dialog.NameEdit.Text := AAlias;
    Dialog.AddressEdit.Text := AAddress;
    Dialog.AddressEdit.Visible := not AFolder;
    if AFolder then
      Dialog.Description.Text := UiText(ALanguage, 'prompt.folder_name',
        'Folder name');
    Dialog.ApplyNameLayout(not AFolder, False);
    Dialog.QueueButton.Visible := False;
    Dialog.RunButton.Text := UiText(ALanguage, 'prompt.apply', 'Apply');
    Dialog.CancelButton.Text := UiText(ALanguage, 'common.cancel', 'Cancel');
    ApplyDialogFont(Dialog);
    Result := Dialog.ShowModal = mrOk;
    if Result then
    begin
      AAlias := Dialog.NameEdit.Text;
      AAddress := Dialog.AddressEdit.Text;
    end;
  finally
    Dialog.Free;
  end;
end;

constructor TFileCommandPrompt.Create(AOwner: TComponent; const ALanguage: IUiLanguage;
  const AShowDialog: TFileDialogModal; const ACursorEntry: TAttributeEntrySource);
begin
  inherited Create;
  FOwner := AOwner;
  FLanguage := ALanguage;
  FShowDialog := AShowDialog;
  FCursorEntry := ACursorEntry;
  if not Assigned(FShowDialog) then
    FShowDialog :=
      function(ADialog: TFileOperationForm): TModalResult
      begin
        Result := ADialog.ShowModal;
      end;
end;

procedure MoveDialogFocus(ADialog: TFileOperationForm; AForward: Boolean);
var
  Buttons: TArray<TButton>;
  Child: TFmxObject;
  Index, J, Current, NextIndex: Integer;
  Swap: TButton;
begin
  Buttons := nil;
  for Child in ADialog.Children do
    if (Child is TButton) and TButton(Child).Visible and TButton(Child).Enabled then
      Buttons := Buttons + [TButton(Child)];
  if Length(Buttons) = 0 then
    Exit;
  for Index := 1 to High(Buttons) do
  begin
    J := Index;
    while (J > 0) and (Buttons[J].Position.X < Buttons[J - 1].Position.X) do
    begin
      Swap := Buttons[J];
      Buttons[J] := Buttons[J - 1];
      Buttons[J - 1] := Swap;
      Dec(J);
    end;
  end;
  Current := -1;
  for Index := 0 to High(Buttons) do
    if Buttons[Index].IsFocused or (ADialog.ActiveControl = Buttons[Index]) then
      Current := Index;
  if Current < 0 then
    NextIndex := 0
  else if AForward then
    NextIndex := (Current + 1) mod Length(Buttons)
  else
    NextIndex := (Current - 1 + Length(Buttons)) mod Length(Buttons);
  Buttons[NextIndex].SetFocus;
end;

procedure TFileOperationForm.FocusNameOnShow(Sender: TObject);
begin
  if FInitialFocusSet then
    Exit;
  FInitialFocusSet := True;
  if NameEdit.Visible then
    FocusName(Self, NameEdit, FNameKind)
  else if Assigned(ActiveControl) and TControl(ActiveControl).Visible then
  begin
    TControl(ActiveControl).SetFocus;
  end
  else if Assigned(ActiveControl) then
    MoveDialogFocus(Self, True);
end;

procedure TFileOperationForm.DialogKeyDown(Sender: TObject; var Key: Word;
  var KeyChar: WideChar; Shift: TShiftState);
begin
  if (Shift = []) and (Key = vkEscape) then
  begin
    ModalResult := mrCancel;
    Key := 0;
    KeyChar := #0;
    Exit;
  end;
  if (Shift = []) and ((Key = vkReturn) or (KeyChar = #13)) then
  begin
    if (ActiveControl is TButton) and TButton(ActiveControl).Visible and
      TButton(ActiveControl).Enabled then
      ModalResult := TButton(ActiveControl).ModalResult
    else if RunButton.Default and RunButton.Visible and RunButton.Enabled then
      ModalResult := RunButton.ModalResult;
    Key := 0;
    KeyChar := #0;
    Exit;
  end;
  if (Shift = []) and ((Key = vkLeft) or (Key = vkRight)) and
    not (ActiveControl is TComboEdit) and not (ActiveControl is TEdit) then
  begin
    MoveDialogFocus(Self, Key = vkRight);
    Key := 0;
    KeyChar := #0;
    Exit;
  end;
  if (Key = vkF2) and (Shift = []) and QueueButton.Visible then
  begin
    ModalResult := mrRetry;
    Key := 0;
    KeyChar := #0;
    Exit;
  end;
  if (Key = vkF7) and (Shift = []) and NewFolderButton.Visible then
  begin
    NewFolderButtonClick(NewFolderButton);
    Key := 0;
    KeyChar := #0;
    Exit;
  end;
  if (Key = vkF8) and (Shift = []) and FilterMenuButton.Visible then
  begin
    FilterMenuButtonClick(FilterMenuButton);
    Key := 0;
    KeyChar := #0;
  end;
end;

{ A combo edit consumes Enter before the form sees it. With the list open the key
  still belongs to the list. }
procedure TFileOperationForm.ComboEditKeyDown(Sender: TObject; var Key: Word;
  var KeyChar: WideChar; Shift: TShiftState);
begin
  if ((Key = vkReturn) or (Key = vkEscape)) and not TComboEdit(Sender).DroppedDown then
    DialogKeyDown(Sender, Key, KeyChar, Shift);
end;

function TFileOperationForm.AttributeCheckFor(const AAttribute: TFileAttribute): TCheckBox;
begin
  case AAttribute of
    fatReadOnly: Result := ReadOnlyCheck;
    fatHidden: Result := HiddenCheck;
    fatSystem: Result := SystemCheck;
    fatArchive: Result := ArchiveCheck;
  else
    Result := nil;
  end;
end;

function TFileOperationForm.AttributeState(const ACheck: TCheckBox): TAttributeChange;
begin
  Result := TAttributeChange(ACheck.Tag);
end;

procedure TFileOperationForm.SetAttributeState(const ACheck: TCheckBox;
  AState: TAttributeChange);
begin
  ACheck.Tag := Ord(AState);
  ACheck.IsChecked := AState = acSet;
  if AState = acUnchanged then
    ACheck.Opacity := 0.5
  else
    ACheck.Opacity := 1;
end;

procedure TFileOperationForm.ConflictPolicyChanged(Sender: TObject);
begin
  if not FLoading then
    AskConflictCheck.IsChecked := False;
end;

procedure TFileOperationForm.AttributeCheckClick(Sender: TObject);
var
  Check: TCheckBox;
  State: TAttributeChange;
begin
  if FLoading then
    Exit;
  Check := TCheckBox(Sender);
  State := AttributeState(Check);
  case State of
    acUnchanged: State := acSet;
    acSet: State := acClear;
    acClear: State := acUnchanged;
  end;
  SetAttributeState(Check, State);
end;

procedure TFileOperationForm.DateChangeClick(Sender: TObject);
begin
  DateEdit.Enabled := DateChangeCheck.IsChecked;
  TimeEdit.Enabled := DateChangeCheck.IsChecked;
  NowButton.Enabled := DateChangeCheck.IsChecked;
end;

procedure TFileOperationForm.NowButtonClick(Sender: TObject);
begin
  DateEdit.Text := FormatDateTime('dd.mm.yyyy', Now);
  TimeEdit.Text := FormatDateTime('hh:nn:ss', Now);
end;

procedure TFileOperationForm.OptionsButtonClick(Sender: TObject);
begin
  if not FTransferLayout then
    Exit;
  FOptionsExpanded := not FOptionsExpanded;
  UpdateOptionsLayout;
end;

procedure TFileOperationForm.ApplyNameLayout(AWithAddress, AWithTemplates: Boolean);
var
  ButtonsY: Single;
begin
  ClientWidth := 450;
  Description.Position.X := 12;
  Description.Position.Y := 10;
  Description.Size.Width := 426;
  Description.Size.Height := 20;
  Description.WordWrap := False;
  NameEdit.Visible := True;
  NameEdit.Position.X := 12;
  NameEdit.Position.Y := 34;
  NameEdit.Size.Width := 426;
  if NameEdit.Size.Height < 24 then
    NameEdit.Size.Height := 24;
  FNameTemplateMode := AWithTemplates;
  NewFolderButton.Visible := AWithTemplates;
  if AWithTemplates then
  begin
    NameEdit.Size.Width := 390;
    NewFolderButton.Position.X := 406;
    NewFolderButton.Position.Y := 34;
    NewFolderButton.Size.Width := 32;
    NewFolderButton.Size.Height := 24;
    NewFolderButton.Text := '+';
    NewFolderButton.Hint := UiText(FLanguage, 'operation.name_templates',
      'Folder name templates (as in multi-rename)');
  end;
  AddressEdit.Visible := AWithAddress;
  if AWithAddress then
  begin
    AddressEdit.Position.X := 12;
    AddressEdit.Position.Y := 64;
    AddressEdit.Size.Width := 426;
    if AddressEdit.Size.Height < 24 then
      AddressEdit.Size.Height := 24;
    ButtonsY := 98;
  end
  else
    ButtonsY := 68;
  RunButton.Position.X := 262;
  RunButton.Position.Y := ButtonsY;
  RunButton.Size.Width := 84;
  RunButton.Size.Height := 26;
  CancelButton.Position.X := 354;
  CancelButton.Position.Y := ButtonsY;
  CancelButton.Size.Width := 84;
  CancelButton.Size.Height := 26;
  ClientHeight := Round(ButtonsY) + 26 + 12;
end;

procedure TFileOperationForm.ApplyWarningLayout(const AText: string);
var
  Line: string;
  Lines: Integer;
  TextHeight, ButtonsY: Single;
begin
  ClientWidth := 360;
  Lines := 0;
  for Line in AText.Split([#13#10, #10, #13]) do
    Inc(Lines, (Length(Line) + 39) div 40);
  if Lines < 1 then
    Lines := 1;
  TextHeight := Lines * 20;
  Description.Position.X := 12;
  Description.Position.Y := 12;
  Description.Size.Width := 336;
  Description.Size.Height := TextHeight;
  Description.WordWrap := True;
  ButtonsY := 12 + TextHeight + 10;
  DeclineButton.Position.X := ClientWidth - 12 - 86;
  RunButton.Position.X := DeclineButton.Position.X - 8 - 86;
  RunButton.Position.Y := ButtonsY;
  RunButton.Size.Width := 86;
  RunButton.Size.Height := 26;
  DeclineButton.Position.Y := ButtonsY;
  DeclineButton.Size.Width := 86;
  DeclineButton.Size.Height := 26;
  ClientHeight := Round(ButtonsY) + 26 + 12;
end;

procedure TFileOperationForm.ApplyTransferLayout;
begin
  FTransferLayout := True;
  FOptionsExpanded := False;
  FNameTemplateMode := False;
  ClientWidth := 540;
  ClientHeight := 185;
  Description.Position.X := 8;
  Description.Position.Y := 8;
  Description.Size.Width := 524;
  Description.Size.Height := 18;
  NameEdit.Position.X := 8;
  NameEdit.Position.Y := 28;
  NameEdit.Size.Width := 478;
  NewFolderButton.Position.X := 490;
  NewFolderButton.Position.Y := 28;
  NewFolderButton.Size.Width := 42;
  NewFolderButton.Size.Height := 24;
  FilterLabel.Position.X := 8;
  FilterLabel.Position.Y := 63;
  FilterLabel.Size.Width := 180;
  FilterLabel.Size.Height := 18;
  SummaryLabel.Position.X := 246;
  SummaryLabel.Position.Y := 62;
  SummaryLabel.Size.Width := 94;
  SummaryLabel.Size.Height := 18;
  SummaryLabel.TextSettings.HorzAlign := TTextAlign.Trailing;
  FileCountIcon.Position.X := 350;
  FileCountIcon.Position.Y := 64;
  FileCountIcon.Size.Width := 16;
  FileCountIcon.Size.Height := 16;
  FileCountLabel.Position.X := 370;
  FileCountLabel.Position.Y := 63;
  FileCountLabel.Size.Width := 32;
  FileCountLabel.Size.Height := 18;
  FolderCountIcon.Position.X := 428;
  FolderCountIcon.Position.Y := 64;
  FolderCountIcon.Size.Width := 16;
  FolderCountIcon.Size.Height := 16;
  FolderCountLabel.Position.X := 448;
  FolderCountLabel.Position.Y := 63;
  FolderCountLabel.Size.Width := 32;
  FolderCountLabel.Size.Height := 18;
  FilterEdit.Position.X := 8;
  FilterEdit.Position.Y := 84;
  FilterEdit.Size.Width := 478;
  FilterEdit.Size.Height := 24;
  FilterMenuButton.Position.X := 490;
  FilterMenuButton.Position.Y := 84;
  FilterMenuButton.Size.Width := 42;
  FilterMenuButton.Size.Height := 24;
  NtfsRightsCheck.Position.X := 8;
  NtfsRightsCheck.Position.Y := 114;
  NtfsRightsCheck.Size.Width := 360;
  NtfsRightsCheck.Size.Height := 20;
  VerifyCrcCheck.Position.X := 380;
  VerifyCrcCheck.Position.Y := 114;
  VerifyCrcCheck.Size.Width := 152;
  VerifyCrcCheck.Size.Height := 20;
  RunButton.Position.X := 8;
  RunButton.Position.Y := 148;
  RunButton.Size.Width := 80;
  RunButton.Size.Height := 26;
  QueueButton.Position.X := 96;
  QueueButton.Position.Y := 148;
  QueueButton.Size.Width := 104;
  QueueButton.Size.Height := 26;
  TreeButton.Position.X := 208;
  TreeButton.Position.Y := 148;
  TreeButton.Size.Width := 100;
  TreeButton.Size.Height := 26;
  CancelButton.Position.X := 316;
  CancelButton.Position.Y := 148;
  CancelButton.Size.Width := 100;
  CancelButton.Size.Height := 26;
  OptionsButton.Position.X := 424;
  OptionsButton.Position.Y := 148;
  OptionsButton.Size.Width := 108;
  OptionsButton.Size.Height := 26;
  UpdateOptionsLayout;
end;

procedure TFileOperationForm.UpdateOptionsLayout;
begin
  if not FTransferLayout then
    Exit;
  ConflictLabel.Visible := FOptionsExpanded;
  ConflictCombo.Visible := FOptionsExpanded;
  AskConflictCheck.Visible := FOptionsExpanded;
  if FOptionsExpanded then
  begin
    ClientHeight := 286;
    ConflictLabel.Position.X := 16;
    ConflictLabel.Position.Y := 196;
    ConflictCombo.Position.X := 180;
    ConflictCombo.Position.Y := 192;
    AskConflictCheck.Position.X := 16;
    AskConflictCheck.Position.Y := 226;
    OptionsButton.Text := FOptionsLessText;
  end
  else
  begin
    ClientHeight := 185;
    OptionsButton.Text := FOptionsMoreText;
  end;
end;

procedure TFileOperationForm.SetDestinationFolder(const ADirectory: string);
begin
  if ADirectory = '' then
    Exit;
  if FDestinationItemName <> '' then
    NameEdit.Text := IncludeTrailingPathDelimiter(
      ExcludeTrailingPathDelimiter(ADirectory)) + FDestinationItemName
  else
    NameEdit.Text := IncludeTrailingPathDelimiter(
      ExcludeTrailingPathDelimiter(ADirectory));
  NameEdit.SetFocus;
  SelectName(NameEdit, FNameKind);
end;

procedure TFileOperationForm.ChooseDestinationFolder;
var
  Directory: string;
begin
  Directory := '';
  if SelectDirectory(UiText(FLanguage, 'operation.select_folder',
    'Select folder'), '', Directory) and (Directory <> '') then
    SetDestinationFolder(Directory);
end;

procedure TFileOperationForm.NewFolderButtonClick(Sender: TObject);
var
  ScreenPoint: TPointF;
begin
  if FNameTemplateMode then
  begin
    if NameTemplateMenu <> nil then
    begin
      ScreenPoint := NewFolderButton.LocalToScreen(
        PointF(0, NewFolderButton.Height));
      NameTemplateMenu.Popup(Round(ScreenPoint.X), Round(ScreenPoint.Y));
    end;
  end
  else
    ChooseDestinationFolder;
end;

procedure TFileOperationForm.NameTemplateClick(Sender: TObject);
begin
  if Sender is TMenuItem then
    InsertNameToken(TMenuItem(Sender).Text);
end;

procedure TFileOperationForm.InsertNameToken(const AToken: string);
var
  StartPos, SelectionLength: Integer;
  CurrentText: string;
begin
  if AToken = '' then
    Exit;
  StartPos := NameEdit.SelStart;
  SelectionLength := NameEdit.SelLength;
  CurrentText := NameEdit.Text;
  if (StartPos < 0) or (StartPos > Length(CurrentText)) then
    StartPos := Length(CurrentText);
  NameEdit.Text := Copy(CurrentText, 1, StartPos) + AToken +
    Copy(CurrentText, StartPos + SelectionLength + 1, MaxInt);
  NameEdit.SetFocus;
  NameEdit.SelStart := StartPos + Length(AToken);
  NameEdit.SelLength := 0;
end;

procedure TFileOperationForm.FilterMenuButtonClick(Sender: TObject);
begin
  FilterEdit.SetFocus;
  FilterEdit.DropDown;
end;

procedure TFileOperationForm.TreeButtonClick(Sender: TObject);
begin
  ChooseDestinationFolder;
end;

procedure TFileOperationForm.LoadSourceClick(Sender: TObject);
begin
  LoadFromPanel('active');
end;

procedure TFileOperationForm.LoadTargetClick(Sender: TObject);
begin
  LoadFromPanel('peer');
end;

procedure TFileOperationForm.LoadFromPanel(const ASource: string);
var
  Entry: TFileEntry;
  Attribute: TFileAttribute;
  Check: TCheckBox;
begin
  if not Assigned(FCursorEntry) or not FCursorEntry(ASource, Entry) then
    Exit;
  for Attribute in [fatReadOnly, fatHidden, fatSystem, fatArchive] do
  begin
    Check := AttributeCheckFor(Attribute);
    if Assigned(Check) then
    begin
      if Attribute in Entry.Attributes then
        SetAttributeState(Check, acSet)
      else
        SetAttributeState(Check, acClear);
    end;
  end;
  if Entry.ModifiedAt > 0 then
  begin
    DateEdit.Text := FormatDateTime('dd.mm.yyyy', Entry.ModifiedAt);
    TimeEdit.Text := FormatDateTime('hh:nn:ss', Entry.ModifiedAt);
  end;
end;

procedure TFileCommandPrompt.ApplyLanguage(ADialog: TFileOperationForm);
begin
  ADialog.FLanguage := FLanguage;
  ADialog.FOptionsMoreText := UiText(FLanguage, 'operation.options_more', 'Options >>');
  ADialog.FOptionsLessText := UiText(FLanguage, 'operation.options_less', 'Options <<');
  ADialog.CancelButton.Text := UiText(FLanguage, 'common.cancel', 'Cancel');
  ADialog.AddressEdit.TextPrompt := UiText(FLanguage, 'operation.target_path',
    'Target path');
  ADialog.DateEdit.TextPrompt := UiText(FLanguage, 'attributes.date_prompt', 'Date');
  ADialog.TimeEdit.TextPrompt := UiText(FLanguage, 'attributes.time_prompt', 'Time');
  ADialog.QueueButton.Text := UiText(FLanguage, 'operation.add_to_queue', 'Add to queue');
  ADialog.RunButton.Text := UiText(FLanguage, 'operation.start', 'Start');
  ADialog.DeclineButton.Text := UiText(FLanguage, 'common.no', 'No');
  ADialog.ReadOnlyCheck.Text := UiText(FLanguage, 'attributes.readonly', 'Read-only');
  ADialog.HiddenCheck.Text := UiText(FLanguage, 'attributes.hidden', 'Hidden');
  ADialog.SystemCheck.Text := UiText(FLanguage, 'attributes.system', 'System');
  ADialog.ArchiveCheck.Text := UiText(FLanguage, 'attributes.archive', 'Archive');
  ADialog.RecursiveCheck.Text := UiText(FLanguage, 'attributes.recursive', 'Process directory contents');
  ADialog.AttrHint.Text := UiText(FLanguage, 'attributes.hint',
    '(dimmed = unchanged, checked = set attribute)');
  ADialog.DateChangeCheck.Text := UiText(FLanguage, 'attributes.change_date', 'Change date/time');
  ADialog.NowButton.Text := UiText(FLanguage, 'attributes.current', 'Current');
  ADialog.LoadLabel.Text := UiText(FLanguage, 'attributes.load_label', 'Load from file under cursor');
  ADialog.LoadSourceButton.Text := UiText(FLanguage, 'attributes.load_source',
    'in source (active) panel (1)');
  ADialog.LoadTargetButton.Text := UiText(FLanguage, 'attributes.load_target',
    'in target panel (2)');
  ADialog.ConflictLabel.Text := UiText(FLanguage, 'conflict.policy', 'On conflict:');
  ADialog.ConflictCombo.Items.Clear;
  ADialog.ConflictCombo.Items.Add(UiText(FLanguage, 'conflict.rename_new',
    'Rename new (auto)'));
  ADialog.ConflictCombo.Items.Add(UiText(FLanguage, 'conflict.replace', 'Replace'));
  ADialog.ConflictCombo.Items.Add(UiText(FLanguage, 'conflict.skip', 'Skip'));
  ADialog.ConflictCombo.Items.Add(UiText(FLanguage, 'conflict.replace_older', 'Replace older'));
  ADialog.AskConflictCheck.Text := UiText(FLanguage, 'conflict.ask', 'Ask for each file');
  ADialog.FilterLabel.Text := UiText(FLanguage, 'operation.only_type',
    'Only files of type:');
  ADialog.NtfsRightsCheck.Text := UiText(FLanguage, 'operation.ntfs_rights',
    'Copy NTFS permissions (admin rights required)');
  ADialog.VerifyCrcCheck.Text := UiText(FLanguage, 'operation.verify_crc',
    'Verify CRC');
  ADialog.TreeButton.Text := UiText(FLanguage, 'operation.tree', 'Tree');
  ADialog.OptionsButton.Text := ADialog.FOptionsMoreText;
  ADialog.FilterEdit.Items.Clear;
  ADialog.FilterEdit.Items.Add('*.*');
  ADialog.FilterEdit.Items.Add('*.txt');
  ADialog.FilterEdit.Items.Add('*.doc; *.docx');
  ADialog.FilterEdit.Items.Add('*.xls; *.xlsx');
  ADialog.FilterEdit.Items.Add('*.jpg; *.jpeg; *.png; *.gif');
  ADialog.FilterEdit.Items.Add('*.zip; *.rar; *.7z');
  ADialog.FilterEdit.TextPrompt := UiText(FLanguage, 'operation.files_of_type',
    'File mask');
  ApplyDialogFont(ADialog);
end;

function TFileCommandPrompt.AskName(const ACaption, AInitial: string; out AName: string): Boolean;
begin
  Result := AskText(ACaption, AInitial, AName, False);
end;

function TFileCommandPrompt.AskText(const ACaption, AInitial: string; out AText: string;
  AAllowEmpty: Boolean): Boolean;
var
  Dialog: TFileOperationForm;
begin
  AText := '';
  Dialog := TFileOperationForm.Create(FOwner);
  try
    ApplyLanguage(Dialog);
    Dialog.Caption := ACaption;
    Dialog.Description.Text := UiText(FLanguage, 'operation.name', 'Name');
    Dialog.NameEdit.Text := AInitial;
    Dialog.NameEdit.SelectAll;
    Dialog.RunButton.Text := UiText(FLanguage, 'common.ok', 'OK');
    Dialog.QueueButton.Visible := False;
    Dialog.ApplyNameLayout(False, False);
    Dialog.ActiveControl := Dialog.NameEdit;
    if FShowDialog(Dialog) <> mrOk then
      Exit(False);
    AText := Dialog.NameEdit.Text;
    Result := AAllowEmpty or (AText <> '');
  finally
    Dialog.Free;
  end;
end;

function DeleteQuestion(const ARequest: TFileConfirmation;
  const ALanguage: IUiLanguage): string;
var
  Count: Integer;
  Key, Fallback: string;
begin
  Count := ARequest.Files + ARequest.Folders;
  if Count = 1 then
  begin
    if ARequest.Folders = 1 then
    begin
      if ARequest.PermanentDelete then
      begin
        Key := 'operation.delete_permanent_folder_question';
        Fallback := 'Are you sure you want to delete the folder "%s" permanently?';
      end
      else
      begin
        Key := 'operation.delete_folder_question';
        Fallback := 'Are you sure you want to delete the folder "%s"?';
      end;
    end
    else if ARequest.PermanentDelete then
    begin
      Key := 'operation.delete_permanent_file_question';
      Fallback := 'Are you sure you want to delete the file "%s" permanently?';
    end
    else
    begin
      Key := 'operation.delete_file_question';
      Fallback := 'Are you sure you want to delete the file "%s"?';
    end;
    Result := Format(UiText(ALanguage, Key, Fallback), [ARequest.ItemName]);
  end
  else if ARequest.PermanentDelete then
    Result := Format(UiText(ALanguage, 'operation.delete_permanent_many_question',
      'Are you sure you want to delete the selected %d items permanently?'), [Count])
  else
    Result := Format(UiText(ALanguage, 'operation.delete_many_question',
      'Are you sure you want to delete the selected %d items?'), [Count]);
end;

function TFileCommandPrompt.Confirm(const ARequest: TFileConfirmation): TFileDecision;
var
  Dialog: TFileOperationForm;
  IsTransfer, IsDelete, IsMove: Boolean;
  Items, Edited, DestDirectory, DestName: string;
  function DestinationFolder(const APath: string): string;
  begin
    if (Length(APath) = 3) and (APath[2] = ':') and IsPathDelimiter(APath, 3) then
      Exit(APath);
    Result := ExcludeTrailingPathDelimiter(APath);
  end;

begin
  Result := Default(TFileDecision);
  IsTransfer := ARequest.Kind = fpTransfer;
  IsDelete := ARequest.Kind = fpDelete;
  Dialog := TFileOperationForm.Create(FOwner);
  try
    ApplyLanguage(Dialog);
    IsMove := SameText(ARequest.CommandId, MoveFilesCommandId);
    Dialog.Caption := UiText(FLanguage, ARequest.CommandId, ARequest.Caption);
    Items := ARequest.ItemName;
    if Items = '' then
      Items := Format(UiText(FLanguage, 'operation.selection', '%d files, %d folders'),
        [ARequest.Files, ARequest.Folders]);
    Dialog.Description.Text := Dialog.Caption + ' ' + Items;
    Dialog.NameEdit.Visible := (not IsDelete) and (ARequest.Kind <> fpAttributes);
    Dialog.NameEdit.Text := ARequest.InitialValue;
    if IsTransfer then
    begin
      Dialog.Caption := 'FF2P';
      Dialog.NameEdit.Items.Clear;
      if ARequest.InitialValue <> '' then
        Dialog.NameEdit.Items.Add(ExcludeTrailingPathDelimiter(ARequest.InitialValue));
      if (ARequest.SourceDirectory <> '') and
        (Dialog.NameEdit.Items.IndexOf(
          ExcludeTrailingPathDelimiter(ARequest.SourceDirectory)) < 0) then
        Dialog.NameEdit.Items.Add(ExcludeTrailingPathDelimiter(ARequest.SourceDirectory));
      DestDirectory := ExtractFileDir(ExcludeTrailingPathDelimiter(ARequest.InitialValue));
      if (DestDirectory <> '') and (Dialog.NameEdit.Items.IndexOf(DestDirectory) < 0) then
        Dialog.NameEdit.Items.Add(DestDirectory);
      if ARequest.ItemName <> '' then
      begin
        if IsMove then
          Dialog.Description.Text := Format(UiText(FLanguage, 'operation.move_to',
            'Move "%s" to:'), [ARequest.ItemName])
        else
          Dialog.Description.Text := Format(UiText(FLanguage, 'operation.copy_to',
            'Copy "%s" to:'), [ARequest.ItemName]);
        if ARequest.InitialValue <> '' then
          Dialog.NameEdit.Text := IncludeTrailingPathDelimiter(
            ExcludeTrailingPathDelimiter(ARequest.InitialValue)) + ARequest.ItemName;
      end
      else if IsMove then
        Dialog.Description.Text := Format(UiText(FLanguage, 'operation.move_many_to',
          'Move %d files, %d folders to:'), [ARequest.Files, ARequest.Folders])
      else
        Dialog.Description.Text := Format(UiText(FLanguage, 'operation.copy_many_to',
          'Copy %d files, %d folders to:'), [ARequest.Files, ARequest.Folders]);
      Dialog.FDestinationItemName := ARequest.ItemName;
      Dialog.FNameKind := OperationNameKind(ARequest.ItemName, ARequest.Folders);
      Dialog.NtfsRightsCheck.Visible := True;
      Dialog.NtfsRightsCheck.IsChecked := False;
      Dialog.VerifyCrcCheck.Visible := True;
      Dialog.VerifyCrcCheck.IsChecked := False;
      Dialog.NewFolderButton.Visible := True;
      Dialog.FilterLabel.Visible := True;
      Dialog.FilterEdit.Visible := True;
      Dialog.FilterEdit.Text := '';
      Dialog.FilterMenuButton.Visible := True;
      Dialog.FileCountIcon.Visible := True;
      Dialog.FileCountLabel.Visible := True;
      Dialog.FolderCountIcon.Visible := True;
      Dialog.FolderCountLabel.Visible := True;
      Dialog.TreeButton.Visible := True;
      Dialog.OptionsButton.Visible := True;
      Dialog.SummaryLabel.Text := TransferBytesText(ARequest.KnownBytes, FLanguage);
      Dialog.FileCountLabel.Text := IntToStr(ARequest.Files);
      Dialog.FolderCountLabel.Text := IntToStr(ARequest.Folders);
      LoadStockIcon(0, Dialog.FileCountIcon.Bitmap);
      LoadStockIcon(3, Dialog.FolderCountIcon.Bitmap);
      Dialog.QueueButton.Text := UiText(FLanguage, 'operation.queue_f2', 'F2 Queue');
      Dialog.ApplyTransferLayout;
    end;
    Dialog.NameEdit.SelectAll;
    Dialog.QueueButton.Visible := IsTransfer;
    Dialog.ConflictLabel.Visible := False;
    Dialog.ConflictCombo.Visible := False;
    Dialog.ConflictCombo.ItemIndex := 0;
    Dialog.AskConflictCheck.Visible := False;
    Dialog.AskConflictCheck.IsChecked := IsTransfer;
    Dialog.DeclineButton.Visible := IsDelete;
    Dialog.RunButton.Default := True;
    Dialog.DeclineButton.Default := False;
    Dialog.SummaryLabel.Visible := IsTransfer;
    Dialog.ReadOnlyCheck.Visible := ARequest.Kind = fpAttributes;
    Dialog.HiddenCheck.Visible := ARequest.Kind = fpAttributes;
    Dialog.SystemCheck.Visible := ARequest.Kind = fpAttributes;
    Dialog.ArchiveCheck.Visible := ARequest.Kind = fpAttributes;
    Dialog.RecursiveCheck.Visible := ARequest.Kind = fpAttributes;
    Dialog.AttrHint.Visible := ARequest.Kind = fpAttributes;
    Dialog.DateChangeCheck.Visible := ARequest.Kind = fpAttributes;
    Dialog.DateEdit.Visible := ARequest.Kind = fpAttributes;
    Dialog.TimeEdit.Visible := ARequest.Kind = fpAttributes;
    Dialog.NowButton.Visible := ARequest.Kind = fpAttributes;
    Dialog.LoadLabel.Visible := ARequest.Kind = fpAttributes;
    Dialog.LoadSourceButton.Visible := ARequest.Kind = fpAttributes;
    Dialog.LoadTargetButton.Visible := ARequest.Kind = fpAttributes;
    if ARequest.Kind = fpAttributes then
    begin
      Dialog.FCursorEntry := FCursorEntry;
      Dialog.FLoading := True;
      Dialog.ArchiveCheck.Position.Y := 66;
      Dialog.ReadOnlyCheck.Position.Y := 90;
      Dialog.HiddenCheck.Position.Y := 114;
      Dialog.SystemCheck.Position.Y := 138;
      Dialog.AttrHint.Position.Y := 162;
      Dialog.DateChangeCheck.Position.Y := 190;
      Dialog.DateEdit.Position.Y := 214;
      Dialog.TimeEdit.Position.Y := 214;
      Dialog.NowButton.Position.Y := 214;
      Dialog.LoadLabel.Position.Y := 246;
      Dialog.LoadSourceButton.Position.Y := 268;
      Dialog.LoadTargetButton.Position.Y := 296;
      Dialog.SetAttributeState(Dialog.ArchiveCheck, ARequest.AttributeChanges[fatArchive]);
      Dialog.SetAttributeState(Dialog.ReadOnlyCheck, ARequest.AttributeChanges[fatReadOnly]);
      Dialog.SetAttributeState(Dialog.HiddenCheck, ARequest.AttributeChanges[fatHidden]);
      Dialog.SetAttributeState(Dialog.SystemCheck, ARequest.AttributeChanges[fatSystem]);
      Dialog.FLoading := False;
      Dialog.DateChangeCheck.IsChecked := False;
      Dialog.DateEdit.Enabled := False;
      Dialog.TimeEdit.Enabled := False;
      Dialog.NowButton.Enabled := False;
      if ARequest.ModifiedAt > 0 then
      begin
        Dialog.DateEdit.Text := FormatDateTime('dd.mm.yyyy', ARequest.ModifiedAt);
        Dialog.TimeEdit.Text := FormatDateTime('hh:nn:ss', ARequest.ModifiedAt);
      end
      else
      begin
        Dialog.DateEdit.Text := FormatDateTime('dd.mm.yyyy', Now);
        Dialog.TimeEdit.Text := FormatDateTime('hh:nn:ss', Now);
      end;
      Dialog.ClientHeight := 380;
      Dialog.RunButton.Position.Y := 336;
      Dialog.QueueButton.Position.Y := 336;
      Dialog.CancelButton.Position.Y := 336;
      Dialog.DeclineButton.Position.Y := 336;
    end;
    Dialog.RunButton.Text := UiText(FLanguage, 'common.ok', 'OK');
    if IsDelete then
    begin
      Dialog.ClientWidth := 300;
      Dialog.ClientHeight := 108;
      Dialog.Description.Position.X := 12;
      Dialog.Description.Position.Y := 10;
      Dialog.Description.WordWrap := True;
      Dialog.Description.Size.Width := 276;
      Dialog.Description.Size.Height := 54;
      Dialog.Description.Text := DeleteQuestion(ARequest, FLanguage);
      Dialog.RunButton.Text := UiText(FLanguage, 'common.yes', 'Yes');
      Dialog.DeclineButton.Text := UiText(FLanguage, 'common.no', 'No');
      Dialog.CancelButton.Text := UiText(FLanguage, 'common.cancel', 'Cancel');
      Dialog.RunButton.Position.X := 12;
      Dialog.RunButton.Position.Y := 72;
      Dialog.RunButton.Size.Width := 84;
      Dialog.DeclineButton.Position.X := 104;
      Dialog.DeclineButton.Position.Y := 72;
      Dialog.DeclineButton.Size.Width := 84;
      Dialog.CancelButton.Position.X := 196;
      Dialog.CancelButton.Position.Y := 72;
      Dialog.CancelButton.Size.Width := 84;
      Dialog.ActiveControl := Dialog.RunButton;
    end
    else
    begin
      Dialog.ActiveControl := Dialog.NameEdit;
      Dialog.NameEdit.SelectAll;
      if ARequest.Kind = fpName then
      begin
        Dialog.FNameKind := OperationNameKind(ARequest.ItemName, ARequest.Folders);
        if ARequest.CommandId = CopySameCommandId then
          Dialog.Description.Text := Format(UiText(FLanguage, 'operation.copy_here',
            'Copy %s here'), [ARequest.ItemName])
        else if ARequest.CommandId = CreateTextFileCommandId then
          Dialog.Description.Text := Format(UiText(FLanguage, 'operation.create_file_in',
            'Create in %s'), [ARequest.SourceDirectory])
        else if ARequest.ItemName = '' then
          Dialog.Description.Text := Format(UiText(FLanguage, 'operation.create_in',
            'Create folder in %s'), [ARequest.SourceDirectory])
        else
          Dialog.Description.Text := Format(UiText(FLanguage, 'operation.rename_item',
            'Rename %s'), [ARequest.ItemName]);
        Dialog.ApplyNameLayout(False, ARequest.CommandId = CreateDirectoryCommandId);
      end;
    end;
    case FShowDialog(Dialog) of
      mrOk: Result.Mode := tmForeground;
      mrYes: Result.Mode := tmBackground;
      mrRetry: Result.Mode := tmQueue;
    end;
    if IsTransfer then
    begin
      Edited := Dialog.NameEdit.Text.Trim;
      if (Length(Edited) >= 2) and (Edited[1] = '"') and
        (Edited[Length(Edited)] = '"') then
        Edited := Copy(Edited, 2, Length(Edited) - 2);
      if (Length(Edited) > 1) and (Edited[Length(Edited)] in ['\', '/']) then
        Result.Value := DestinationFolder(Edited)
      else if ARequest.ItemName <> '' then
      begin
        DestDirectory := ExtractFileDir(Edited);
        DestName := ExtractFileName(Edited);
        if (DestDirectory <> '') and (DestName <> '') and
          not TDirectory.Exists(Edited) then
        begin
          Result.Value := DestinationFolder(DestDirectory);
          if not SameText(DestName, ARequest.ItemName) then
            Result.TargetName := DestName;
        end
        else
          Result.Value := DestinationFolder(Edited);
      end
      else
        Result.Value := DestinationFolder(Edited);
      Result.CopyNtfsPermissions := Dialog.NtfsRightsCheck.IsChecked;
      Result.VerifyCrc := Dialog.VerifyCrcCheck.IsChecked;
      Result.FileMask := Dialog.FilterEdit.Text;
    end
    else
      Result.Value := Dialog.NameEdit.Text;
    Result.AskOnConflict := IsTransfer and Dialog.AskConflictCheck.IsChecked;
    if IsTransfer and (Dialog.ConflictCombo.ItemIndex >= 0) and
      (Dialog.ConflictCombo.ItemIndex <= Ord(High(TConflictPolicy))) then
      Result.ConflictPolicy := TConflictPolicy(Dialog.ConflictCombo.ItemIndex)
    else
      Result.ConflictPolicy := cpKeepBoth;
    if ARequest.Kind = fpAttributes then
    begin
      Result.Attributes := [];
      if Dialog.ReadOnlyCheck.IsChecked then
        Include(Result.Attributes, fatReadOnly);
      if Dialog.HiddenCheck.IsChecked then
        Include(Result.Attributes, fatHidden);
      if Dialog.SystemCheck.IsChecked then
        Include(Result.Attributes, fatSystem);
      if Dialog.ArchiveCheck.IsChecked then
        Include(Result.Attributes, fatArchive);
      Result.AttributeChanges[fatReadOnly] := Dialog.AttributeState(Dialog.ReadOnlyCheck);
      Result.AttributeChanges[fatHidden] := Dialog.AttributeState(Dialog.HiddenCheck);
      Result.AttributeChanges[fatSystem] := Dialog.AttributeState(Dialog.SystemCheck);
      Result.AttributeChanges[fatArchive] := Dialog.AttributeState(Dialog.ArchiveCheck);
      Result.Recursive := Dialog.RecursiveCheck.IsChecked;
      Result.SetModified := Dialog.DateChangeCheck.IsChecked;
      if Result.SetModified and not ParseAttributeDateTime(Dialog.DateEdit.Text,
        Dialog.TimeEdit.Text, Result.ModifiedAt) then
        Result.SetModified := False;
    end;
  finally
    Dialog.Free;
  end;
end;

function TFileCommandPrompt.ConfirmWarning(const ACaptionKey, ACaptionDefault,
  AMessageKey, AMessageDefault: string): Boolean;
var
  Dialog: TFileOperationForm;
  MessageText: string;
begin
  Result := False;
  Dialog := TFileOperationForm.Create(FOwner);
  try
    ApplyLanguage(Dialog);
    Dialog.Caption := UiText(FLanguage, ACaptionKey, ACaptionDefault);
    MessageText := UiText(FLanguage, AMessageKey, AMessageDefault);
    Dialog.Description.Text := MessageText;
    Dialog.ApplyWarningLayout(MessageText);
    Dialog.NameEdit.Visible := False;
    Dialog.AddressEdit.Visible := False;
    Dialog.SummaryLabel.Visible := False;
    Dialog.ConflictLabel.Visible := False;
    Dialog.ConflictCombo.Visible := False;
    Dialog.QueueButton.Visible := False;
    Dialog.CancelButton.Visible := False;
    Dialog.RunButton.Text := UiText(FLanguage, 'common.yes', 'Yes');
    Dialog.DeclineButton.Visible := True;
    Dialog.DeclineButton.Text := UiText(FLanguage, 'common.no', 'No');
    Dialog.DeclineButton.Default := True;
    Dialog.RunButton.Default := False;
    Dialog.ActiveControl := Dialog.DeclineButton;
    Result := FShowDialog(Dialog) = mrOk;
  finally
    Dialog.Free;
  end;
end;

end.
