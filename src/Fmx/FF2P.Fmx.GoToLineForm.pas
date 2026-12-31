unit FF2P.Fmx.GoToLineForm;

interface

uses
  System.Classes,
  System.UITypes,
  FMX.Controls,
  FMX.Controls.Presentation,
  FMX.Edit,
  FMX.Forms,
  FMX.StdCtrls,
  FMX.Types,
  FF2P.Presentation.Language;

type
  TGoToLineForm = class(TForm)
    PromptLabel: TLabel;
    LineEdit: TEdit;
    OkButton: TButton;
    CancelButton: TButton;
    procedure FormShow(Sender: TObject);
  public
    procedure Attach(const ALanguage: IUiLanguage; ACurrent, ACount: Integer);
  end;

{ Line numbers are zero-based. False when the user cancels or types no number. }
function AskLineIndex(AOwner: TComponent; const ALanguage: IUiLanguage;
  ACurrent, ACount: Integer; out AIndex: Integer): Boolean;

implementation

{$R *.fmx}

uses
  System.SysUtils,
  FF2P.Presentation.TextPosition;

procedure TGoToLineForm.Attach(const ALanguage: IUiLanguage; ACurrent, ACount: Integer);
begin
  Caption := UiText(ALanguage, 'editor.goto', 'Go to line');
  PromptLabel.Text := Format(UiText(ALanguage, 'editor.goto.prompt', 'Line number (1-%d):'),
    [ACount]);
  LineEdit.Text := IntToStr(ACurrent + 1);
  OkButton.Text := UiText(ALanguage, 'common.ok', 'OK');
  CancelButton.Text := UiText(ALanguage, 'common.cancel', 'Cancel');
end;

procedure TGoToLineForm.FormShow(Sender: TObject);
begin
  LineEdit.SetFocus;
  LineEdit.SelectAll;
end;

function AskLineIndex(AOwner: TComponent; const ALanguage: IUiLanguage;
  ACurrent, ACount: Integer; out AIndex: Integer): Boolean;
var
  Dialog: TGoToLineForm;
begin
  AIndex := 0;
  Dialog := TGoToLineForm.Create(AOwner);
  try
    Dialog.Attach(ALanguage, ACurrent, ACount);
    Result := (Dialog.ShowModal = mrOk) and TryLineIndex(Dialog.LineEdit.Text, ACount, AIndex);
  finally
    Dialog.Free;
  end;
end;

end.
