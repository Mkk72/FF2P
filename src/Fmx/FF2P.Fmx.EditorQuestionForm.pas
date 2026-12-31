unit FF2P.Fmx.EditorQuestionForm;

interface

uses
  System.Classes,
  System.UITypes,
  FMX.Controls,
  FMX.Controls.Presentation,
  FMX.Forms,
  FMX.StdCtrls,
  FMX.Types,
  FF2P.Presentation.Language,
  FF2P.Presentation.TextEditor;

type
  TEditorQuestionForm = class(TForm)
    QuestionLabel: TLabel;
    YesButton: TButton;
    NoButton: TButton;
    CancelButton: TButton;
  public
    procedure Attach(const ALanguage: IUiLanguage; const AFileName: string;
      AQuestion: TEditorQuestion);
  end;

function AskEditorQuestion(AOwner: TComponent; const ALanguage: IUiLanguage;
  const AFileName: string; AQuestion: TEditorQuestion): TEditorAnswer;

implementation

{$R *.fmx}

type
  TQuestionText = record
    Key, Text: string;
    CanCancel: Boolean;
  end;

const
  Questions: array[TEditorQuestion] of TQuestionText = (
    (Key: 'editor.ask.save'; Text: 'Save changes to the file?'; CanCancel: True),
    (Key: 'editor.ask.newer';
      Text: 'The file was changed by another program. Overwrite it?'),
    (Key: 'editor.ask.utf8';
      Text: 'This encoding cannot store some of the characters. Save as UTF-8?'));

procedure TEditorQuestionForm.Attach(const ALanguage: IUiLanguage; const AFileName: string;
  AQuestion: TEditorQuestion);
begin
  Caption := AFileName;
  QuestionLabel.Text := UiText(ALanguage, Questions[AQuestion].Key, Questions[AQuestion].Text);
  YesButton.Text := UiText(ALanguage, 'common.yes', 'Yes');
  NoButton.Text := UiText(ALanguage, 'common.no', 'No');
  CancelButton.Text := UiText(ALanguage, 'viewer.search.cancel', 'Cancel');
  CancelButton.Visible := Questions[AQuestion].CanCancel;
end;

function AskEditorQuestion(AOwner: TComponent; const ALanguage: IUiLanguage;
  const AFileName: string; AQuestion: TEditorQuestion): TEditorAnswer;
var
  Dialog: TEditorQuestionForm;
begin
  Dialog := TEditorQuestionForm.Create(AOwner);
  try
    Dialog.Attach(ALanguage, AFileName, AQuestion);
    case Dialog.ShowModal of
      mrYes: Result := eaYes;
      mrNo: Result := eaNo;
    else
      Result := eaCancel;
    end;
  finally
    Dialog.Free;
  end;
end;

end.
