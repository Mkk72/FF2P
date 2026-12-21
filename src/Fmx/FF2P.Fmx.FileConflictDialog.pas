unit FF2P.Fmx.FileConflictDialog;

interface

uses
  System.Classes, System.SysUtils, System.IOUtils, System.Types, System.UITypes,
  FMX.Types, FMX.Forms, FMX.StdCtrls, FMX.Layouts, FMX.Controls, FMX.Controls.Presentation,
  FMX.Edit, FMX.Graphics, FMX.Objects,
  FF2P.Fmx.AppFonts,
  FF2P.Presentation.Language,
  FF2P.Presentation.TransferConflicts;

type
  TFileConflictForm = class(TForm)
    ReplaceGroup: TRectangle;
    ReplaceTitle: TLabel;
    DestPathLabel: TLabel;
    DestInfoLabel: TLabel;
    DestMark: TPaintBox;
    ArrowLabel: TLabel;
    SourceGroup: TRectangle;
    SourceTitle: TLabel;
    SourcePathLabel: TLabel;
    SourceInfoLabel: TLabel;
    SourceMark: TPaintBox;
    ThumbsCheck: TCheckBox;
    ExtraFieldsCheck: TCheckBox;
    PlusButton: TButton;
    ReplaceButton: TButton;
    ReplaceAllButton: TButton;
    SkipButton: TButton;
    CancelButton: TButton;
    ReplaceOlderButton: TButton;
    SkipAllButton: TButton;
    RenamePromptButton: TButton;
    AppendButton: TButton;
    MoreButton: TButton;
    SuffixButton: TButton;
    MoreLabel: TLabel;
    RenameRow: TLayout;
    RenameLabel: TLabel;
    RenameEdit: TEdit;
    RenameButton: TButton;
    RenameErrorLabel: TLabel;
    procedure MarkPaint(Sender: TObject; Canvas: TCanvas);
    procedure FormShown(Sender: TObject);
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
    FApplyAll: Boolean;
    FMoreExpanded: Boolean;
    FNormalHeight, FExpandedHeight: Integer;
    procedure RenameChanged(Sender: TObject);
    procedure RenameClick(Sender: TObject);
    procedure RenameKeyDown(Sender: TObject; var Key: Word; var KeyChar: WideChar;
      Shift: TShiftState);
    procedure RenamePromptClick(Sender: TObject);
    procedure SuffixClick(Sender: TObject);
    procedure ReplaceAllClick(Sender: TObject);
    procedure SkipAllClick(Sender: TObject);
    procedure MoreClick(Sender: TObject);
    function RenameErrorText(AError: TConflictRenameError): string;
  public
    constructor Create(const AOwner: TCommonCustomForm; const ALanguage: IUiLanguage;
      const AShowDialog: TFileConflictModal = nil);
    function Resolve(const AConflict: TTransferConflict): TConflictDecision;
  end;

implementation

{$R *.fmx}

function FormatConflictSize(ABytes: Int64; const ALanguage: IUiLanguage): string;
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

procedure TFileConflictForm.MarkPaint(Sender: TObject; Canvas: TCanvas);
var
  Box: TPaintBox;
begin
  Box := TPaintBox(Sender);
  Canvas.Stroke.Kind := TBrushKind.Solid;
  Canvas.Stroke.Thickness := 2.2;
  if Box.Tag = 0 then
  begin
    Canvas.Stroke.Color := $FFE04343;
    Canvas.DrawLine(TPointF.Create(4, 4), TPointF.Create(16, 16), 1);
    Canvas.DrawLine(TPointF.Create(16, 4), TPointF.Create(4, 16), 1);
  end
  else
  begin
    Canvas.Stroke.Color := $FF2FA84F;
    Canvas.DrawLine(TPointF.Create(3, 10), TPointF.Create(8, 15), 1);
    Canvas.DrawLine(TPointF.Create(8, 15), TPointF.Create(17, 5), 1);
  end;
end;

procedure WrapButtonCaption(ABox: TButton);
var
  I, MaxChars, BreakAt: Integer;
  S: string;
begin
  if not Assigned(ABox) then
    Exit;
  S := ABox.Text;
  if (S = '') or (Pos(sLineBreak, S) > 0) or (Pos(' ', S) = 0) then
    Exit;
  MaxChars := (Round(ABox.Width) - 12) div 9;
  if (MaxChars <= 0) or (Length(S) <= MaxChars) then
    Exit;
  BreakAt := 0;
  if MaxChars > Length(S) then
    MaxChars := Length(S);
  for I := 1 to MaxChars do
    if S[I] = ' ' then
      BreakAt := I;
  if BreakAt > 1 then
    ABox.Text := Copy(S, 1, BreakAt - 1) + sLineBreak +
      Copy(S, BreakAt + 1, Length(S) - BreakAt);
end;

procedure TFileConflictForm.FormShown(Sender: TObject);
var
  I: Integer;
  Buttons: array[0..9] of TButton;
  TextObj: TText;
begin
  Buttons[0] := ReplaceButton;
  Buttons[1] := ReplaceAllButton;
  Buttons[2] := SkipButton;
  Buttons[3] := CancelButton;
  Buttons[4] := ReplaceOlderButton;
  Buttons[5] := SkipAllButton;
  Buttons[6] := RenamePromptButton;
  Buttons[7] := AppendButton;
  Buttons[8] := MoreButton;
  Buttons[9] := SuffixButton;
  for I := Low(Buttons) to High(Buttons) do
  begin
    Buttons[I].ApplyStyleLookup;
    if Buttons[I].FindStyleResource<TText>('text', TextObj) then
      TextObj.TextSettings.WordWrap := True;
    WrapButtonCaption(Buttons[I]);
  end;
  Invalidate;
end;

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

procedure TFileConflictPrompt.RenamePromptClick(Sender: TObject);
begin
  if not Assigned(FDialog) then
    Exit;
  FMoreExpanded := False;
  FDialog.MoreLabel.Visible := False;
  FDialog.RenameRow.Visible := True;
  FDialog.RenameErrorLabel.Visible := True;
  FDialog.RenameErrorLabel.Text := '';
  FDialog.ClientHeight := FExpandedHeight;
  FDialog.MoreButton.Text := UiText(FLanguage, 'conflict.more', 'More >>');
  FDialog.RenameEdit.SetFocus;
  FDialog.RenameEdit.SelectAll;
end;

procedure TFileConflictPrompt.SuffixClick(Sender: TObject);
var
  Candidate, UniquePath: string;
  ErrorKind: TConflictRenameError;
  NameExists: TPathExistsProbe;
begin
  if not Assigned(FDialog) then
    Exit;
  NameExists :=
    function(const APath: string): Boolean
    begin
      Result := TFile.Exists(APath) or TDirectory.Exists(APath);
    end;
  UniquePath := UniqueConflictPath(FConflict.Destination.Path,
    FConflict.SourceIsDirectory, NameExists);
  Candidate := ExtractFileName(ExcludeTrailingPathDelimiter(UniquePath));
  if not ValidateConflictRename(FConflict, Candidate, NameExists, ErrorKind) then
  begin
    FDialog.RenameRow.Visible := True;
    FDialog.RenameErrorLabel.Visible := True;
    FDialog.RenameErrorLabel.Text := RenameErrorText(ErrorKind);
    FDialog.ClientHeight := FExpandedHeight;
    Exit;
  end;
  FRenameName := Candidate;
  FRenameAccepted := True;
  FDialog.ModalResult := mrOk;
end;

procedure TFileConflictPrompt.ReplaceAllClick(Sender: TObject);
begin
  if not Assigned(FDialog) then
    Exit;
  FApplyAll := True;
  FDialog.ModalResult := mrOk;
end;

procedure TFileConflictPrompt.SkipAllClick(Sender: TObject);
begin
  if not Assigned(FDialog) then
    Exit;
  FApplyAll := True;
  FDialog.ModalResult := mrNo;
end;

procedure TFileConflictPrompt.MoreClick(Sender: TObject);
begin
  if not Assigned(FDialog) then
    Exit;
  FMoreExpanded := not FMoreExpanded;
  if FMoreExpanded then
  begin
    FDialog.RenameRow.Visible := False;
    FDialog.RenameErrorLabel.Visible := False;
  end;
  FDialog.MoreLabel.Visible := FMoreExpanded;
  if FMoreExpanded then
  begin
    FDialog.MoreButton.Text := UiText(FLanguage, 'conflict.more_less', 'More <<');
    FDialog.ClientHeight := FExpandedHeight;
  end
  else
  begin
    FDialog.MoreButton.Text := UiText(FLanguage, 'conflict.more', 'More >>');
    FDialog.ClientHeight := FNormalHeight;
  end;
end;

function TFileConflictPrompt.Resolve(const AConflict: TTransferConflict): TConflictDecision;
var
  Dialog: TFileConflictForm;
  SourceName: string;
begin
  Result.Action := caCancel;
  Result.ApplyToAll := False;
  Result.NewName := '';
  if not Assigned(FOwner) then
    Exit;

  SourceName := ExtractFileName(ExcludeTrailingPathDelimiter(AConflict.Source.Path));
  FRenameAccepted := False;
  FRenameName := '';
  FApplyAll := False;
  FMoreExpanded := False;
  FNormalHeight := 350;
  FExpandedHeight := 398;
  FConflict := AConflict;
  Dialog := TFileConflictForm.Create(FOwner);
  try
    FDialog := Dialog;
    Dialog.Caption := 'FF2P';
    Dialog.ReplaceTitle.Text := UiText(FLanguage, 'conflict.replace_with', 'Replace:');
    Dialog.SourceTitle.Text := UiText(FLanguage, 'conflict.with_file', 'with file:');
    if AConflict.Kind <> ckSameFile then
      Dialog.ReplaceTitle.Text := UiText(FLanguage,
        ConflictKindKey(AConflict.Kind), ConflictKindText(AConflict));
    Dialog.DestPathLabel.Text := AConflict.Destination.Path;
    Dialog.SourcePathLabel.Text := AConflict.Source.Path;
    Dialog.DestInfoLabel.Text := FormatConflictSize(AConflict.DestinationSize, FLanguage) +
      ', ' + FormatDateTime('dd.mm.yyyy hh:nn:ss', AConflict.DestinationModified);
    Dialog.SourceInfoLabel.Text := FormatConflictSize(AConflict.SourceSize, FLanguage) +
      ', ' + FormatDateTime('dd.mm.yyyy hh:nn:ss', AConflict.SourceModified);
    Dialog.ReplaceButton.Text := UiText(FLanguage, 'conflict.replace', 'Replace');
    Dialog.ReplaceAllButton.Text := UiText(FLanguage, 'conflict.replace_all', 'Replace all');
    Dialog.SkipButton.Text := UiText(FLanguage, 'conflict.skip', 'Skip');
    Dialog.SkipAllButton.Text := UiText(FLanguage, 'conflict.skip_all', 'Skip all');
    Dialog.CancelButton.Text := UiText(FLanguage, 'common.cancel', 'Cancel');
    Dialog.ReplaceOlderButton.Text := UiText(FLanguage, 'conflict.replace_older',
      'Replace older');
    Dialog.RenamePromptButton.Text := UiText(FLanguage, 'conflict.rename', 'Rename');
    Dialog.AppendButton.Text := UiText(FLanguage, 'conflict.append', 'Append');
    Dialog.MoreButton.Text := UiText(FLanguage, 'conflict.more', 'More >>');
    Dialog.SuffixButton.Text := UiText(FLanguage, 'conflict.numeric_suffix',
      'Numeric suffix');
    Dialog.ThumbsCheck.Text := UiText(FLanguage, 'conflict.thumbs', 'Thumbnails');
    Dialog.ExtraFieldsCheck.Text := UiText(FLanguage, 'conflict.extra_fields',
      'Additional fields');
    Dialog.ThumbsCheck.IsChecked := False;
    Dialog.ExtraFieldsCheck.IsChecked := True;
    Dialog.RenameLabel.Text := UiText(FLanguage, 'conflict.rename.label', 'New name:');
    Dialog.RenameEdit.Text := SourceName;
    Dialog.RenameButton.Text := UiText(FLanguage, 'common.ok', 'OK');
    Dialog.RenameErrorLabel.Text := '';
    Dialog.MoreLabel.Text :=
      UiText(FLanguage, 'conflict.source', 'Source: ') + AConflict.Source.Path + sLineBreak +
      UiText(FLanguage, 'conflict.destination', 'Destination: ') + AConflict.Destination.Path;
    Dialog.ReplaceButton.Enabled := TConflictResolver.CanReplace(AConflict);
    Dialog.ReplaceAllButton.Enabled := Dialog.ReplaceButton.Enabled;
    Dialog.ReplaceOlderButton.Enabled := Dialog.ReplaceButton.Enabled;
    Dialog.AppendButton.Enabled := False;
    ApplyDialogFont(Dialog);
    Dialog.ClientWidth := 454;
    Dialog.ClientHeight := 350;
    FNormalHeight := 350;
    FExpandedHeight := 398;
    Dialog.ReplaceButton.TextSettings.WordWrap := True;
    Dialog.ReplaceAllButton.TextSettings.WordWrap := True;
    Dialog.SkipButton.TextSettings.WordWrap := True;
    Dialog.CancelButton.TextSettings.WordWrap := True;
    Dialog.ReplaceOlderButton.TextSettings.WordWrap := True;
    Dialog.SkipAllButton.TextSettings.WordWrap := True;
    Dialog.RenamePromptButton.TextSettings.WordWrap := True;
    Dialog.AppendButton.TextSettings.WordWrap := True;
    Dialog.MoreButton.TextSettings.WordWrap := True;
    Dialog.SuffixButton.TextSettings.WordWrap := True;
    Dialog.ReplaceTitle.TextSettings.Font.Style := [TFontStyle.fsBold];
    Dialog.SourceTitle.TextSettings.Font.Style := [TFontStyle.fsBold];
    Dialog.ArrowLabel.Text := #$25B2;
    Dialog.ArrowLabel.TextSettings.FontColor := $FFF57C00;
    Dialog.ArrowLabel.TextSettings.Font.Size := 14;
    Dialog.ArrowLabel.TextSettings.HorzAlign := TTextAlign.Center;
    Dialog.RenameRow.Visible := False;
    Dialog.RenameErrorLabel.Visible := False;
    Dialog.MoreLabel.Visible := False;
    Dialog.RenameEdit.OnChange := RenameChanged;
    Dialog.RenameButton.OnClick := RenameClick;
    Dialog.RenameEdit.OnKeyDown := RenameKeyDown;
    Dialog.RenamePromptButton.OnClick := RenamePromptClick;
    Dialog.SuffixButton.OnClick := SuffixClick;
    Dialog.ReplaceAllButton.OnClick := ReplaceAllClick;
    Dialog.SkipAllButton.OnClick := SkipAllClick;
    Dialog.MoreButton.OnClick := MoreClick;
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
    else
      Result.Action := caCancel;
    end;
    Result.ApplyToAll := FApplyAll and (Result.NewName = '');
  finally
    FDialog := nil;
    Dialog.Free;
  end;
end;

end.
