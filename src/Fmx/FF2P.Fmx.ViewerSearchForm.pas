unit FF2P.Fmx.ViewerSearchForm;

interface

uses
  System.Classes,
  System.UITypes,
  FMX.Controls,
  FMX.Controls.Presentation,
  FMX.Edit,
  FMX.Forms,
  FMX.Layouts,
  FMX.StdCtrls,
  FMX.Types,
  FF2P.Presentation.Language;

type
  TViewerSearchForm = class(TForm)
    Layout: TLayout;
    Options: TFlowLayout;
    Buttons: TFlowLayout;
    SearchPrompt: TLabel;
    SearchEdit: TEdit;
    WholeWordsBox: TCheckBox;
    CaseBox: TCheckBox;
    ReverseBox: TCheckBox;
    HexBox: TCheckBox;
    RegexBox: TCheckBox;
    OkButton: TButton;
    CancelButton: TButton;
    HelpButton: TButton;
  private
    FLanguage: IUiLanguage;
    function GetSearchText: string;
    function GetWholeWords: Boolean;
    function GetMatchCase: Boolean;
    function GetReverse: Boolean;
    function GetHex: Boolean;
    function GetUseRegex: Boolean;
  public
    procedure Attach(const ALanguage: IUiLanguage; const AText: string;
      AWholeWords, AMatchCase, AReverse, AHex, ARegex: Boolean);
    property SearchText: string read GetSearchText;
    property WholeWords: Boolean read GetWholeWords;
    property MatchCase: Boolean read GetMatchCase;
    property Reverse: Boolean read GetReverse;
    property Hex: Boolean read GetHex;
    property UseRegex: Boolean read GetUseRegex;
  end;

implementation

{$R *.fmx}

function TViewerSearchForm.GetSearchText: string;
begin
  Result := SearchEdit.Text;
end;

function TViewerSearchForm.GetWholeWords: Boolean;
begin
  Result := WholeWordsBox.IsChecked;
end;

function TViewerSearchForm.GetMatchCase: Boolean;
begin
  Result := CaseBox.IsChecked;
end;

function TViewerSearchForm.GetReverse: Boolean;
begin
  Result := ReverseBox.IsChecked;
end;

function TViewerSearchForm.GetHex: Boolean;
begin
  Result := HexBox.IsChecked;
end;

function TViewerSearchForm.GetUseRegex: Boolean;
begin
  Result := RegexBox.IsChecked;
end;

procedure TViewerSearchForm.Attach(const ALanguage: IUiLanguage; const AText: string;
  AWholeWords, AMatchCase, AReverse, AHex, ARegex: Boolean);
begin
  FLanguage := ALanguage;
  Caption := UiText(FLanguage, 'viewer.search.title', 'Search');
  SearchPrompt.Text := UiText(FLanguage, 'viewer.search.prompt', 'Enter search string');
  SearchEdit.Text := AText;
  WholeWordsBox.Text := UiText(FLanguage, 'viewer.search.whole_words', 'Whole words only');
  CaseBox.Text := UiText(FLanguage, 'viewer.search.match_case', 'Match case');
  ReverseBox.Text := UiText(FLanguage, 'viewer.search.reverse', 'Reverse direction');
  HexBox.Text := UiText(FLanguage, 'viewer.search.hex', 'HEX code');
  RegexBox.Text := UiText(FLanguage, 'viewer.search.regex', 'Regular expressions');
  OkButton.Text := UiText(FLanguage, 'viewer.search.ok', 'OK');
  CancelButton.Text := UiText(FLanguage, 'viewer.search.cancel', 'Cancel');
  HelpButton.Text := UiText(FLanguage, 'viewer.search.help', 'Help');
  WholeWordsBox.IsChecked := AWholeWords;
  CaseBox.IsChecked := AMatchCase;
  ReverseBox.IsChecked := AReverse;
  HexBox.IsChecked := AHex;
  RegexBox.IsChecked := ARegex;
end;

end.
