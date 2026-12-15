unit FF2P.Fmx.FileOperationDialog;

interface

uses
  System.Classes,
  System.SysUtils,
  System.UITypes,
  System.Types,
  FMX.Forms,
  FMX.Types,
  FMX.Controls,
  FMX.Controls.Presentation,
  FMX.StdCtrls,
  FMX.Edit,
  FF2P.Core.FilePorts,
  FF2P.Core.FileCommands,
  FF2P.Presentation.Copy,
  FF2P.Presentation.Language;

type
  TFileOperationForm = class(TForm)
    Description: TLabel;
    SummaryLabel: TLabel;
    DeclineButton: TButton;
    NameEdit: TEdit;
    AddressEdit: TEdit;
    RunButton: TButton;
    BackgroundButton: TButton;
    QueueButton: TButton;
    CancelButton: TButton;
    ReadOnlyCheck: TCheckBox;
    HiddenCheck: TCheckBox;
    SystemCheck: TCheckBox;
    ArchiveCheck: TCheckBox;
    procedure FocusNameOnActivate(Sender: TObject);
    procedure DialogKeyDown(Sender: TObject; var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
  private
    FInitialFocusSet: Boolean;
  end;

  TFileDialogModal = reference to function(ADialog: TFileOperationForm): TModalResult;

  TFileCommandPrompt = class(TInterfacedObject, IFileCommandPrompt, IFileNamePrompt)
  private
    FOwner: TComponent;
    FLanguage: IUiLanguage;
    FShowDialog: TFileDialogModal;
    procedure ApplyLanguage(ADialog: TFileOperationForm);
  public
    constructor Create(AOwner: TComponent; const ALanguage: IUiLanguage = nil;
      const AShowDialog: TFileDialogModal = nil);
    function AskName(const ACaption, AInitial: string; out AName: string): Boolean;
    function Confirm(const ARequest: TFileConfirmation): TFileDecision;
  end;

function EditBookmarkFields(AOwner: TComponent; var AAlias, AAddress: string; AFolder: Boolean): Boolean;

implementation

{$R *.fmx}

function EditBookmarkFields(AOwner: TComponent; var AAlias, AAddress: string; AFolder: Boolean): Boolean;
var
  Dialog: TFileOperationForm;
begin
  Dialog := TFileOperationForm.Create(AOwner);
  try
    Dialog.Caption := 'Edit bookmark';
    Dialog.Description.Text := 'Alias and target path';
    Dialog.NameEdit.Text := AAlias;
    Dialog.AddressEdit.Text := AAddress;
    Dialog.AddressEdit.Visible := not AFolder;
    if AFolder then
      Dialog.Description.Text := 'Folder name';
    Dialog.BackgroundButton.Visible := False;
    Dialog.QueueButton.Visible := False;
    Dialog.RunButton.Text := 'Apply';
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
  const AShowDialog: TFileDialogModal);
begin
  inherited Create;
  FOwner := AOwner;
  FLanguage := ALanguage;
  FShowDialog := AShowDialog;
  if not Assigned(FShowDialog) then
    FShowDialog :=
      function(ADialog: TFileOperationForm): TModalResult
      begin
        Result := ADialog.ShowModal;
      end;
end;

procedure TFileOperationForm.FocusNameOnActivate(Sender: TObject);
begin
  if FInitialFocusSet or not NameEdit.Visible then
    Exit;
  FInitialFocusSet := True;
  ActiveControl := NameEdit;
  NameEdit.SetFocus;
  NameEdit.SelectAll;
end;

procedure TFileOperationForm.DialogKeyDown(Sender: TObject; var Key: Word;
  var KeyChar: WideChar; Shift: TShiftState);
begin
  if (Key = vkF2) and (Shift = []) and QueueButton.Visible then
  begin
    ModalResult := mrRetry;
    Key := 0;
    KeyChar := #0;
  end;
end;

procedure TFileCommandPrompt.ApplyLanguage(ADialog: TFileOperationForm);
begin
  ADialog.CancelButton.Text := UiText(FLanguage, 'common.cancel', 'Cancel');
  ADialog.BackgroundButton.Text := UiText(FLanguage, 'operation.background', 'Background');
  ADialog.QueueButton.Text := UiText(FLanguage, 'operation.add_to_queue', 'Add to queue');
  ADialog.RunButton.Text := UiText(FLanguage, 'operation.start', 'Start');
  ADialog.DeclineButton.Text := UiText(FLanguage, 'common.no', 'No');
  ADialog.ReadOnlyCheck.Text := UiText(FLanguage, 'attributes.readonly', 'Read-only');
  ADialog.HiddenCheck.Text := UiText(FLanguage, 'attributes.hidden', 'Hidden');
  ADialog.SystemCheck.Text := UiText(FLanguage, 'attributes.system', 'System');
  ADialog.ArchiveCheck.Text := UiText(FLanguage, 'attributes.archive', 'Archive');
end;

function TFileCommandPrompt.AskName(const ACaption, AInitial: string; out AName: string): Boolean;
var
  Dialog: TFileOperationForm;
begin
  AName := '';
  Dialog := TFileOperationForm.Create(FOwner);
  try
    ApplyLanguage(Dialog);
    Dialog.Caption := ACaption;
    Dialog.Description.Text := UiText(FLanguage, 'operation.name', 'Name');
    Dialog.NameEdit.Text := AInitial;
    Dialog.NameEdit.SelectAll;
    Dialog.RunButton.Text := UiText(FLanguage, 'common.ok', 'OK');
    Dialog.BackgroundButton.Visible := False;
    Dialog.QueueButton.Visible := False;
    if FShowDialog(Dialog) <> mrOk then
      Exit(False);
    AName := Dialog.NameEdit.Text;
    Result := AName <> '';
  finally
    Dialog.Free;
  end;
end;

function TFileCommandPrompt.Confirm(const ARequest: TFileConfirmation): TFileDecision;
var
  Dialog: TFileOperationForm;
  IsTransfer, IsDelete: Boolean;
  Items: string;
begin
  Result := Default(TFileDecision);
  IsTransfer := ARequest.Kind = fpTransfer;
  IsDelete := ARequest.Kind = fpDelete;
  Dialog := TFileOperationForm.Create(FOwner);
  try
    ApplyLanguage(Dialog);
    Dialog.Caption := UiText(FLanguage, ARequest.CommandId, ARequest.Caption);
    Items := ARequest.ItemName;
    if Items = '' then
      Items := Format(UiText(FLanguage, 'operation.selection', '%d files, %d folders'),
        [ARequest.Files, ARequest.Folders]);
    Dialog.Description.Text := Dialog.Caption + ' ' + Items;
    Dialog.NameEdit.Visible := (not IsDelete) and (ARequest.Kind <> fpAttributes);
    Dialog.NameEdit.Text := ARequest.InitialValue;
    Dialog.NameEdit.SelectAll;
    Dialog.BackgroundButton.Visible := IsTransfer;
    Dialog.QueueButton.Visible := IsTransfer;
    Dialog.DeclineButton.Visible := IsDelete;
    Dialog.RunButton.Default := not IsDelete;
    Dialog.DeclineButton.Default := IsDelete;
    Dialog.SummaryLabel.Visible := IsTransfer;
    Dialog.ReadOnlyCheck.Visible := ARequest.Kind = fpAttributes;
    Dialog.HiddenCheck.Visible := ARequest.Kind = fpAttributes;
    Dialog.SystemCheck.Visible := ARequest.Kind = fpAttributes;
    Dialog.ArchiveCheck.Visible := ARequest.Kind = fpAttributes;
    if ARequest.Kind = fpAttributes then
    begin
      Dialog.ReadOnlyCheck.IsChecked := fatReadOnly in ARequest.Attributes;
      Dialog.HiddenCheck.IsChecked := fatHidden in ARequest.Attributes;
      Dialog.SystemCheck.IsChecked := fatSystem in ARequest.Attributes;
      Dialog.ArchiveCheck.IsChecked := fatArchive in ARequest.Attributes;
      Dialog.ClientHeight := 220;
      Dialog.RunButton.Position.Y := 176;
      Dialog.BackgroundButton.Position.Y := 176;
      Dialog.QueueButton.Position.Y := 176;
      Dialog.CancelButton.Position.Y := 176;
      Dialog.DeclineButton.Position.Y := 176;
    end;
    Dialog.RunButton.Text := UiText(FLanguage, 'common.ok', 'OK');
    if IsTransfer then
      Dialog.SummaryLabel.Text := Format(UiText(FLanguage, 'operation.transfer_summary',
        '%d files, %d folders, %d known bytes'), [ARequest.Files, ARequest.Folders, ARequest.KnownBytes]);
    if IsDelete then
    begin
      Dialog.Description.Text := Format(UiText(FLanguage, 'operation.recycle_question',
        'Move to Recycle Bin: %s?'), [Items]);
      Dialog.RunButton.Text := UiText(FLanguage, 'common.yes', 'Yes');
      Dialog.ActiveControl := Dialog.DeclineButton;
    end
    else
    begin
      Dialog.ActiveControl := Dialog.NameEdit;
      if ARequest.Kind = fpName then
        if ARequest.CommandId = CopySameCommandId then
          Dialog.Description.Text := Format(UiText(FLanguage, 'operation.copy_here',
            'Copy %s here'), [ARequest.ItemName])
        else if ARequest.ItemName = '' then
          Dialog.Description.Text := Format(UiText(FLanguage, 'operation.create_in',
            'Create folder in %s'), [ARequest.SourceDirectory])
        else
          Dialog.Description.Text := Format(UiText(FLanguage, 'operation.rename_item',
            'Rename %s'), [ARequest.ItemName]);
    end;
    case FShowDialog(Dialog) of
      mrOk: Result.Mode := tmForeground;
      mrYes: Result.Mode := tmBackground;
      mrRetry: Result.Mode := tmQueue;
    end;
    Result.Value := Dialog.NameEdit.Text;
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
    end;
  finally
    Dialog.Free;
  end;
end;

end.
