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

  IShellConsole = interface
    function Send(const ACommand, ADirectory: string): TOperationOutcome;
    procedure SyncDirectory(const ADirectory: string);
    function ShowWindow: Boolean;
  end;

  IPanelCommandTarget = interface
    function NavigateActive(const APath: string): Boolean;
    procedure RefreshActive;
  end;

  TPanelCommandExecutor = class
  private
    FTarget: IPanelCommandTarget;
    FShell: IShellConsole;
    function ExecuteChangeDirectory(const AArguments: TArray<string>;
      const ADirectory: string): TOperationOutcome;
    function ExecuteMakeDirectory(const AArguments: TArray<string>;
      const ADirectory: string): TOperationOutcome;
    function ExecuteShell(const ACommand, ADirectory: string): TOperationOutcome;
  public
    constructor Create(const ATarget: IPanelCommandTarget; const AShell: IShellConsole);
    function Execute(const ACommand, ADirectory: string): TOperationOutcome;
    function ShowShellWindow: Boolean;
  end;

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

uses
  System.IOUtils;

function SplitArguments(const AText: string): TArray<string>;
var
  Index: Integer;
  Quote: Char;
  Token: string;
  InToken: Boolean;

  procedure AddChar(const AChar: Char);
  begin
    Token := Token + AChar;
    InToken := True;
  end;

  procedure Flush;
  begin
    if InToken then
    begin
      Result := Result + [Token];
      Token := '';
      InToken := False;
    end;
  end;

begin
  Result := nil;
  Quote := #0;
  Token := '';
  InToken := False;
  Index := 1;
  while Index <= Length(AText) do
  begin
    if Quote <> #0 then
    begin
      if AText[Index] = Quote then
      begin
        if (Index < Length(AText)) and (AText[Index + 1] = Quote) then
        begin
          AddChar(Quote);
          Inc(Index);
        end
        else
          Quote := #0;
      end
      else
        AddChar(AText[Index]);
    end
    else if (AText[Index] = '''') or (AText[Index] = '"') then
    begin
      Quote := AText[Index];
      InToken := True;
    end
    else if AText[Index] <= ' ' then
      Flush
    else
      AddChar(AText[Index]);
    Inc(Index);
  end;
  Flush;
end;

function ResolvePanelPath(const ADirectory, ARaw: string): string;
var
  Raw: string;
begin
  Raw := ARaw.Trim;
  if Raw = '' then
    Exit('');
  if Raw = '~' then
    Exit(TPath.GetHomePath);
  if TPath.IsPathRooted(Raw) then
    Result := TPath.GetFullPath(Raw)
  else if ADirectory <> '' then
    Result := TPath.GetFullPath(TPath.Combine(ADirectory, Raw))
  else
    Result := '';
end;

constructor TPanelCommandExecutor.Create(const ATarget: IPanelCommandTarget;
  const AShell: IShellConsole);
begin
  inherited Create;
  FTarget := ATarget;
  FShell := AShell;
end;

function TPanelCommandExecutor.ExecuteChangeDirectory(const AArguments: TArray<string>;
  const ADirectory: string): TOperationOutcome;
var
  Index: Integer;
  Raw, Target: string;
begin
  Raw := '';
  for Index := 1 to High(AArguments) do
  begin
    if SameText(AArguments[Index], '/d') or
      SameText(AArguments[Index], '-path') or
      SameText(AArguments[Index], '-literalpath') then
      Continue;
    if Raw <> '' then
      Raw := Raw + ' ';
    Raw := Raw + AArguments[Index];
  end;
  if Raw = '' then
    Raw := '~';
  Target := ResolvePanelPath(ADirectory, Raw);
  if (Target = '') or not TDirectory.Exists(Target) then
    Exit(TOperationOutcome.Create(osFailed, 'Folder not found: ' + Raw));
  if not FTarget.NavigateActive(Target) then
    Exit(TOperationOutcome.Create(osFailed, 'Cannot open folder: ' + Target));
  if Assigned(FShell) then
    FShell.SyncDirectory(Target);
  FTarget.RefreshActive;
  Result := TOperationOutcome.Create(osSucceeded, Target);
end;

function TPanelCommandExecutor.ExecuteMakeDirectory(const AArguments: TArray<string>;
  const ADirectory: string): TOperationOutcome;
var
  Index: Integer;
  Created: TArray<string>;
  Raw, Target, Message: string;
begin
  Created := nil;
  for Index := 1 to High(AArguments) do
  begin
    Raw := AArguments[Index];
    if (Raw = '') or ((Raw[1] = '-') and (Length(Raw) > 1)) or (Raw = '/p') then
      Continue;
    Target := ResolvePanelPath(ADirectory, Raw);
    if Target = '' then
      Continue;
    try
      TDirectory.CreateDirectory(Target);
    except
      on Error: Exception do
        Exit(TOperationOutcome.Create(osFailed, Error.Message));
    end;
    if not TDirectory.Exists(Target) then
      Exit(TOperationOutcome.Create(osFailed, 'Cannot create folder: ' + Target));
    Created := Created + [Target];
  end;
  if Length(Created) = 0 then
    Exit(TOperationOutcome.Create(osFailed, 'Folder name is required'));
  FTarget.RefreshActive;
  Message := 'Created: ';
  for Index := 0 to High(Created) do
  begin
    if Index > 0 then
      Message := Message + '; ';
    Message := Message + Created[Index];
  end;
  Result := TOperationOutcome.Create(osSucceeded, Message);
end;

function TPanelCommandExecutor.ExecuteShell(const ACommand, ADirectory: string): TOperationOutcome;
begin
  if not Assigned(FShell) then
    Exit(TOperationOutcome.Create(osFailed, 'PowerShell is not available'));
  Result := FShell.Send(ACommand, ADirectory);
  if Result.Status = osSucceeded then
    FTarget.RefreshActive;
end;

function EnsureTransferForce(const ACommand: string): string;
var
  First: string;
  Space: Integer;
begin
  Space := 1;
  while (Space <= Length(ACommand)) and (ACommand[Space] > ' ') do
    Inc(Space);
  First := LowerCase(Copy(ACommand, 1, Space - 1));
  if ((First = 'copy') or (First = 'cp') or (First = 'copy-item') or
    (First = 'move') or (First = 'mv') or (First = 'move-item')) and
    (Pos(' -force', LowerCase(ACommand)) = 0) then
    Result := Copy(ACommand, 1, Space - 1) + ' -Force' + Copy(ACommand, Space, MaxInt)
  else
    Result := ACommand;
end;

function TPanelCommandExecutor.Execute(const ACommand, ADirectory: string): TOperationOutcome;
var
  Arguments: TArray<string>;
  Verb: string;
begin
  if Trim(ACommand) = '' then
    Exit(TOperationOutcome.Create(osFailed, 'Command is empty'));
  Arguments := SplitArguments(ACommand);
  if Length(Arguments) = 0 then
    Exit(TOperationOutcome.Create(osFailed, 'Command is empty'));
  Verb := LowerCase(Arguments[0]);
  if (Verb = 'cd') or (Verb = 'chdir') or (Verb = 'sl') or (Verb = 'set-location') then
    Exit(ExecuteChangeDirectory(Arguments, ADirectory));
  if (Verb = 'mkdir') or (Verb = 'md') then
    Exit(ExecuteMakeDirectory(Arguments, ADirectory));
  Result := ExecuteShell(EnsureTransferForce(ACommand), ADirectory);
  if Result.Status = osSucceeded then
    Result := TOperationOutcome.Create(osSucceeded, 'PowerShell: ' + ACommand);
end;

function TPanelCommandExecutor.ShowShellWindow: Boolean;
begin
  Result := Assigned(FShell) and FShell.ShowWindow;
end;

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
