unit FF2P.Fmx.FileConflictDialog;

interface

uses
  System.Classes,
  System.SysUtils,
  System.IOUtils,
  System.UITypes,
  FMX.Types,
  FMX.Forms,
  FMX.StdCtrls,
  FMX.Layouts,
  FMX.Controls,
  FMX.Edit,
  FF2P.Fmx.AppFonts,
  FF2P.Presentation.Language,
  FF2P.Presentation.TransferConflicts;

type
  TFileConflictForm = class(TForm)
    TitleLabel: TLabel;
    DetailLabel: TLabel;
    RenameLabel: TLabel;
    RenameEdit: TEdit;
    RenameButton: TButton;
    RenameErrorLabel: TLabel;
    Footer: TLayout;
    ApplyAllCheck: TCheckBox;
    ReplaceButton: TButton;
    ReplaceOlderButton: TButton;
    SkipButton: TButton;
    KeepBothButton: TButton;
    CancelButton: TButton;
  end;

  TFileConflictModal = reference to function(ADialog: TFileConflictForm): TModalResult;

  TFileConflictPrompt = class(TInterfacedObject, IFileConflictPrompt)
  private
    FOwner: TCommonCustomForm;
    FLanguage: IUiLanguage;
    FShowDialog: TFileConflictModal;
    FDialog: TFileConflictForm;
    FConflict: TTransferConflict;
    FRenameAccepted: Boolean;
    FRenameName: string;
    procedure RenameChanged(Sender: TObject);
    procedure RenameClick(Sender: TObject);
    procedure RenameKeyDown(Sender: TObject; var Key: Word; var KeyChar: WideChar;
      Shift: TShiftState);
    function RenameErrorText(AError: TConflictRenameError): string;
  public
    constructor Create(const AOwner: TCommonCustomForm; const ALanguage: IUiLanguage;
      const AShowDialog: TFileConflictModal = nil);
    function Resolve(const AConflict: TTransferConflict): TConflictDecision;
  end;

implementation

{$R *.fmx}

constructor TFileConflictPrompt.Create(const AOwner: TCommonCustomForm;
  const ALanguage: IUiLanguage; const AShowDialog: TFileConflictModal);
begin
  inherited Create;
  FOwner := AOwner;
  FLanguage := ALanguage;
  FShowDialog := AShowDialog;
  if not Assigned(FShowDialog) then
    FShowDialog :=
      function(ADialog: TFileConflictForm): TModalResult
      begin
        Result := ADialog.ShowModal;
      end;
end;

function FormatSize(const ABytes: Int64): string;
begin
  Result := Format('%d bytes', [ABytes]);
end;

procedure TFileConflictPrompt.RenameChanged(Sender: TObject);
begin
  if Assigned(FDialog) then
    FDialog.RenameErrorLabel.Text := '';
end;

function TFileConflictPrompt.RenameErrorText(AError: TConflictRenameError): string;
begin
  case AError of
    creEmpty: Result := UiText(FLanguage, 'conflict.rename.empty', 'Enter a new name');
    creInvalid: Result := UiText(FLanguage, 'conflict.rename.invalid',
      'The name contains characters that are not allowed in a file name');
    creExists: Result := UiText(FLanguage, 'conflict.rename.exists',
      'A file or folder with this name already exists');
  else
    Result := '';
  end;
end;

procedure TFileConflictPrompt.RenameClick(Sender: TObject);
var
  Candidate: string;
  ErrorKind: TConflictRenameError;
  NameExists: TPathExistsProbe;
begin
  if not Assigned(FDialog) then
    Exit;
  Candidate := FDialog.RenameEdit.Text.Trim;
  NameExists :=
    function(const APath: string): Boolean
    begin
      Result := TFile.Exists(APath) or TDirectory.Exists(APath);
    end;
  if ValidateConflictRename(FConflict, Candidate, NameExists, ErrorKind) then
  begin
    FRenameName := Candidate;
    FRenameAccepted := True;
    FDialog.ModalResult := mrOk;
  end
  else
    FDialog.RenameErrorLabel.Text := RenameErrorText(ErrorKind);
end;

procedure TFileConflictPrompt.RenameKeyDown(Sender: TObject; var Key: Word;
  var KeyChar: WideChar; Shift: TShiftState);
begin
  if Key = vkReturn then
  begin
    Key := 0;
    KeyChar := #0;
    RenameClick(Sender);
  end;
end;

function TFileConflictPrompt.Resolve(const AConflict: TTransferConflict): TConflictDecision;
var
  Dialog: TFileConflictForm;
  SourceName, DestinationName: string;
begin
  Result.Action := caCancel;
  Result.ApplyToAll := False;
  Result.NewName := '';
  if not Assigned(FOwner) then
    Exit;

  SourceName := ExtractFileName(ExcludeTrailingPathDelimiter(AConflict.Source.Path));
  DestinationName := ExtractFileName(ExcludeTrailingPathDelimiter(AConflict.Destination.Path));
  FRenameAccepted := False;
  FRenameName := '';
  FConflict := AConflict;
  Dialog := TFileConflictForm.Create(FOwner);
  try
    FDialog := Dialog;
    Dialog.Caption := UiText(FLanguage, 'conflict.caption', 'Name conflict');
    Dialog.TitleLabel.Text := UiText(FLanguage, ConflictKindKey(AConflict.Kind),
      ConflictKindText(AConflict));
    Dialog.ReplaceButton.Text := UiText(FLanguage, 'conflict.replace', 'Replace');
    Dialog.ReplaceOlderButton.Text := UiText(FLanguage, 'conflict.replace_older', 'Replace older');
    Dialog.SkipButton.Text := UiText(FLanguage, 'conflict.skip', 'Skip');
    Dialog.KeepBothButton.Text := UiText(FLanguage, 'conflict.rename_new',
      'Rename new (auto)');
    Dialog.CancelButton.Text := UiText(FLanguage, 'common.cancel', 'Cancel');
    Dialog.ApplyAllCheck.Text := UiText(FLanguage, 'conflict.apply_all', 'Apply to all');
    Dialog.DetailLabel.Text :=
      SourceName + '  →  ' + DestinationName + sLineBreak +
      UiText(FLanguage, 'conflict.source', 'Source: ') +
        FormatSize(AConflict.SourceSize) + ', ' +
        FormatDateTime('dd.mm.yyyy hh:nn', AConflict.SourceModified) + sLineBreak +
      UiText(FLanguage, 'conflict.destination', 'Destination: ') +
        FormatSize(AConflict.DestinationSize) + ', ' +
        FormatDateTime('dd.mm.yyyy hh:nn', AConflict.DestinationModified);
    Dialog.RenameLabel.Text := UiText(FLanguage, 'conflict.rename.label', 'New name:');
    Dialog.RenameEdit.Text := SourceName;
    Dialog.RenameButton.Text := UiText(FLanguage, 'conflict.rename.button', 'Rename');
    Dialog.RenameErrorLabel.Text := '';
    ApplyDialogFont(Dialog);
    Dialog.RenameEdit.OnChange := RenameChanged;
    Dialog.RenameButton.OnClick := RenameClick;
    Dialog.RenameEdit.OnKeyDown := RenameKeyDown;
    case FShowDialog(Dialog) of
      mrOk:
        if FRenameAccepted then
        begin
          Result.Action := caRename;
          Result.NewName := FRenameName;
        end
        else
          Result.Action := caReplace;
      mrNo: Result.Action := caSkip;
      mrYes: Result.Action := caReplaceOlder;
      mrIgnore: Result.Action := caRename;
    else
      Result.Action := caCancel;
    end;
    Result.ApplyToAll := Dialog.ApplyAllCheck.IsChecked and (Result.NewName = '');
  finally
    FDialog := nil;
    Dialog.Free;
  end;
end;

end.
