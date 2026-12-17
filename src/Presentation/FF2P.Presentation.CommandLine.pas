unit FF2P.Presentation.CommandLine;

interface

uses
  System.SysUtils,
  FF2P.Core.Operations;

type
  ICommandLineHistory = interface
    function Values: TArray<string>;
    procedure Remember(const ACommand: string);
  end;

  ICommandLineView = interface
    procedure ShowCommandDraft(const AText: string);
    procedure ShowCommandHistory(const AValues: TArray<string>);
    procedure ShowCommandStatus(const AText: string);
  end;

  TCommandLauncher = reference to function(const ACommand, ADirectory: string): TOperationOutcome;

  TCommandLinePresenter = class
  private
    FView: ICommandLineView;
    FHistory: ICommandLineHistory;
    FLaunch: TCommandLauncher;
    FDirectory, FBaseDraft, FDirectoryDraft: string;
    FInsertedPath: string;
  public
    constructor Create(const AView: ICommandLineView; const AHistory: ICommandLineHistory;
      const ALaunch: TCommandLauncher);
    procedure LoadHistory;
    procedure InsertDirectory(const ADraft, ADirectory: string);
    procedure InsertEntry(const ADraft, ADirectory, AName, APath: string);
    procedure Submit(const ADraft, ADirectory: string);
    property InsertedPath: string read FInsertedPath;
  end;

implementation

function ContainsWhitespace(const AText: string): Boolean;
var
  Index: Integer;
begin
  Result := False;
  for Index := 1 to Length(AText) do
    if AText[Index] <= ' ' then
      Exit(True);
end;

function AppendPath(const ADraft, APath: string): string;
begin
  Result := ADraft.TrimRight;
  if Result <> '' then
    Result := Result + ' ';
  Result := Result + APath;
end;

constructor TCommandLinePresenter.Create(const AView: ICommandLineView; const AHistory: ICommandLineHistory;
  const ALaunch: TCommandLauncher);
begin
  inherited Create;
  FView := AView;
  FHistory := AHistory;
  FLaunch := ALaunch;
end;

procedure TCommandLinePresenter.LoadHistory;
begin
  try
    FView.ShowCommandHistory(FHistory.Values);
  except
    on Error: Exception do
      FView.ShowCommandStatus(Error.Message);
  end;
end;

procedure TCommandLinePresenter.InsertDirectory(const ADraft, ADirectory: string);
begin
  if ADirectory = '' then
    Exit;
  if (FDirectory = '') or (ADraft <> FDirectoryDraft) then
    FBaseDraft := ADraft;
  FDirectory := ADirectory;
  FInsertedPath := IncludeTrailingPathDelimiter(ADirectory);
  FDirectoryDraft := AppendPath(FBaseDraft, FInsertedPath);
  FView.ShowCommandDraft(FDirectoryDraft);
end;

procedure TCommandLinePresenter.InsertEntry(const ADraft, ADirectory, AName, APath: string);
var
  Draft, Name: string;
begin
  Draft := ADraft;
  Name := AName;
  if (ADraft = FDirectoryDraft) and (FDirectory <> '') and (ADirectory = FDirectory) then
  begin
    Draft := FBaseDraft;
    Name := APath;
  end;
  FDirectory := '';
  FInsertedPath := Name;
  FView.ShowCommandDraft(AppendPath(Draft, Name));
end;

procedure TCommandLinePresenter.Submit(const ADraft, ADirectory: string);
var
  Outcome: TOperationOutcome;
  Command: string;
begin
  if ADraft.Trim = '' then
    Exit;
  Command := ADraft;
  if (FInsertedPath <> '') and ContainsWhitespace(FInsertedPath) and
    (Pos(FInsertedPath, Command) > 0) then
    Command := StringReplace(Command, FInsertedPath, QuotedStr(FInsertedPath),
      [rfReplaceAll]);
  Outcome := FLaunch(Command, ADirectory);
  FView.ShowCommandStatus(Outcome.MessageText);
  if Outcome.Status <> osSucceeded then
    Exit;
  FDirectory := '';
  FInsertedPath := '';
  FView.ShowCommandDraft('');
  try
    FHistory.Remember(Command);
    LoadHistory;
  except
    on Error: Exception do
      FView.ShowCommandStatus(Error.Message);
  end;
end;

end.
