unit FF2P.Fmx.SearchDialog;

interface

uses
  System.Classes,
  System.UITypes,
  FMX.Controls,
  FMX.Controls.Presentation,
  FMX.Edit,
  FMX.Forms,
  FMX.Grid,
  FMX.StdCtrls,
  FMX.Types,
  FF2P.Core.FilePorts,
  FF2P.Core.FileSearch,
  FF2P.Core.Operations,
  FF2P.Presentation.FilePanel,
  FF2P.Presentation.Language,
  FF2P.Presentation.Search;

type
  TSearchForm = class(TForm, ISearchView)
    PathLabel: TLabel;
    PatternLabel: TLabel;
    ContentLabel: TLabel;
    PathEdit: TEdit;
    PatternEdit: TEdit;
    ContentEdit: TEdit;
    RecursiveBox: TCheckBox;
    CaseBox: TCheckBox;
    ResultsGrid: TStringGrid;
    PathColumn: TStringColumn;
    StatusText: TLabel;
    FindButton: TButton;
    StopButton: TButton;
    PublishButton: TButton;
    CloseButton: TButton;
    procedure FindClick(Sender: TObject);
    procedure StopClick(Sender: TObject);
  private
    FPresenter: TSearchPresenter;
    FNavigator: ILocationNavigator;
    FLanguage: IUiLanguage;
    procedure SearchStarted;
    procedure SearchFinished(const AOutcome: TOperationOutcome; const AEntries: TArray<TFileEntry>);
  public
    destructor Destroy; override;
    procedure Attach(const ARoot: string; const ANavigator: ILocationNavigator;
      const AJobs: ISearchJobs; const ALanguage: IUiLanguage);
    function Results: TArray<TFileEntry>;
  end;

implementation

uses
  System.SysUtils,
  FMX.Grid.Style;

{$R *.fmx}

destructor TSearchForm.Destroy;
begin
  FPresenter.Free;
  inherited;
end;

procedure TSearchForm.Attach(const ARoot: string; const ANavigator: ILocationNavigator;
  const AJobs: ISearchJobs; const ALanguage: IUiLanguage);
begin
  FNavigator := ANavigator;
  FLanguage := ALanguage;
  FPresenter := TSearchPresenter.Create(Self, AJobs);
  PathEdit.Text := ARoot;
  Caption := UiText(ALanguage, 'search.title', 'Find files');
  PathLabel.Text := UiText(ALanguage, 'search.root', 'Look in');
  PatternLabel.Text := UiText(ALanguage, 'search.mask', 'File mask');
  ContentLabel.Text := UiText(ALanguage, 'search.content', 'Find text');
  RecursiveBox.Text := UiText(ALanguage, 'search.recursive', 'Search subdirectories');
  CaseBox.Text := UiText(ALanguage, 'search.match_case', 'Match case');
  PathColumn.Header := UiText(ALanguage, 'search.path', 'Full path');
  FindButton.Text := UiText(ALanguage, 'search.start', 'Search');
  StopButton.Text := UiText(ALanguage, 'search.stop', 'Stop');
  PublishButton.Text := UiText(ALanguage, 'search.publish', 'Show in file panel');
  CloseButton.Text := UiText(ALanguage, 'common.cancel', 'Cancel');
end;

procedure TSearchForm.FindClick(Sender: TObject);
var
  Query: TFileSearchRequest;
begin
  Query := Default(TFileSearchRequest);
  if PathEdit.Text.Trim = '' then
  begin
    StatusText.Text := UiText(FLanguage, 'search.root_required', 'Enter a search directory');
    Exit;
  end;
  try
    Query.Root := FNavigator.FromText(PathEdit.Text);
  except
    on Error: Exception do
    begin
      StatusText.Text := Error.Message;
      Exit;
    end;
  end;
  Query.NameMask := PatternEdit.Text;
  Query.Content := ContentEdit.Text;
  Query.Recursive := RecursiveBox.IsChecked;
  Query.MatchCase := CaseBox.IsChecked;
  FPresenter.Run(Query);
end;

procedure TSearchForm.StopClick(Sender: TObject);
begin
  FPresenter.Cancel;
end;

procedure TSearchForm.SearchStarted;
begin
  ResultsGrid.RowCount := 0;
  FindButton.Enabled := False;
  StopButton.Enabled := True;
  PublishButton.Enabled := False;
  StatusText.Text := UiText(FLanguage, 'search.running', 'Searching...');
end;

procedure TSearchForm.SearchFinished(const AOutcome: TOperationOutcome;
  const AEntries: TArray<TFileEntry>);
var
  Index: Integer;
begin
  FindButton.Enabled := True;
  StopButton.Enabled := False;
  PublishButton.Enabled := Length(AEntries) > 0;
  ResultsGrid.BeginUpdate;
  try
    ResultsGrid.RowCount := Length(AEntries);
    for Index := 0 to High(AEntries) do
      ResultsGrid.Cells[0, Index] := AEntries[Index].Location.Path;
  finally
    ResultsGrid.EndUpdate;
  end;
  if AOutcome.Status = osCancelled then
    StatusText.Text := UiText(FLanguage, 'search.cancelled', 'Search cancelled')
  else if AOutcome.Status = osFailed then
    StatusText.Text := AOutcome.MessageText
  else
  begin
    StatusText.Text := Format(UiText(FLanguage, 'search.result_count', 'Matches: %d'), [Length(AEntries)]);
    if AOutcome.MessageText <> '' then
      StatusText.Text := StatusText.Text + '. ' + AOutcome.MessageText;
  end;
end;

function TSearchForm.Results: TArray<TFileEntry>;
begin
  Result := FPresenter.Results;
end;

end.
