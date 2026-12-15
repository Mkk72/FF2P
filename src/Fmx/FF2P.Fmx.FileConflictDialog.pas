unit FF2P.Fmx.FileConflictDialog;

interface

uses
  System.Classes,
  System.SysUtils,
  System.UITypes,
  FMX.Types,
  FMX.Forms,
  FMX.StdCtrls,
  FMX.Layouts,
  FMX.Controls,
  FF2P.Presentation.Language,
  FF2P.Presentation.TransferConflicts;

type
  TFileConflictForm = class(TForm)
    TitleLabel: TLabel;
    DetailLabel: TLabel;
    Footer: TLayout;
    ApplyAllCheck: TCheckBox;
    ReplaceButton: TButton;
    ReplaceOlderButton: TButton;
    SkipButton: TButton;
    KeepBothButton: TButton;
    CancelButton: TButton;
  end;

  TFileConflictPrompt = class(TInterfacedObject, IFileConflictPrompt)
  private
    FOwner: TCommonCustomForm;
    FLanguage: IUiLanguage;
  public
    constructor Create(const AOwner: TCommonCustomForm; const ALanguage: IUiLanguage);
    function Resolve(const AConflict: TTransferConflict): TConflictDecision;
  end;

implementation

{$R *.fmx}

constructor TFileConflictPrompt.Create(const AOwner: TCommonCustomForm;
  const ALanguage: IUiLanguage);
begin
  inherited Create;
  FOwner := AOwner;
  FLanguage := ALanguage;
end;

function FormatSize(const ABytes: Int64): string;
begin
  Result := Format('%d bytes', [ABytes]);
end;

function TFileConflictPrompt.Resolve(const AConflict: TTransferConflict): TConflictDecision;
var
  Dialog: TFileConflictForm;
  SourceName, DestinationName: string;
begin
  Result.Action := caCancel;
  Result.ApplyToAll := False;
  if not Assigned(FOwner) then
    Exit;

  SourceName := ExtractFileName(ExcludeTrailingPathDelimiter(AConflict.Source.Path));
  DestinationName := ExtractFileName(ExcludeTrailingPathDelimiter(AConflict.Destination.Path));
  Dialog := TFileConflictForm.Create(FOwner);
  try
    Dialog.Caption := UiText(FLanguage, 'conflict.caption', 'Name conflict');
    Dialog.TitleLabel.Text := UiText(FLanguage, ConflictKindKey(AConflict.Kind),
      ConflictKindText(AConflict));
    Dialog.ReplaceButton.Text := UiText(FLanguage, 'conflict.replace', 'Replace');
    Dialog.ReplaceOlderButton.Text := UiText(FLanguage, 'conflict.replace_older', 'Replace older');
    Dialog.SkipButton.Text := UiText(FLanguage, 'conflict.skip', 'Skip');
    Dialog.KeepBothButton.Text := UiText(FLanguage, 'conflict.keep_both', 'Keep both');
    Dialog.CancelButton.Text := UiText(FLanguage, 'common.cancel', 'Cancel');
    Dialog.ApplyAllCheck.Text := UiText(FLanguage, 'conflict.apply_all', 'Apply to all');
    Dialog.DetailLabel.Text :=
      SourceName + '  →  ' + DestinationName + sLineBreak +
      'Source: ' + FormatSize(AConflict.SourceSize) + ', ' +
        FormatDateTime('dd.mm.yyyy hh:nn', AConflict.SourceModified) + sLineBreak +
      'Destination: ' + FormatSize(AConflict.DestinationSize) + ', ' +
        FormatDateTime('dd.mm.yyyy hh:nn', AConflict.DestinationModified);
    case Dialog.ShowModal of
      mrOk: Result.Action := caReplace;
      mrNo: Result.Action := caSkip;
      mrYes: Result.Action := caReplaceOlder;
      mrIgnore: Result.Action := caRename;
    else
      Result.Action := caCancel;
    end;
    Result.ApplyToAll := Dialog.ApplyAllCheck.IsChecked;
  finally
    Dialog.Free;
  end;
end;

end.
