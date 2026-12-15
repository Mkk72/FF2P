unit FF2P.Presentation.Selection;

interface

uses
  System.SysUtils,
  System.Generics.Collections,
  FF2P.Core.FileSelection,
  FF2P.Presentation.Skin;

type
  ISelectionView = interface
    procedure ShowMarks(const AMarks: TArray<Boolean>; ACursor: Integer);
    procedure ShowMaskPrompt(AVisible: Boolean);
    procedure ShowSelectionError(const AMessage: string);
  end;

  TSelectionAction = reference to procedure(S: TFileSelection; Index: Integer;
    const Mask: string; Scope: TSelectionScope);

  TSelectionCommand = record
    NeedsMask: Boolean;
    Action: TSelectionAction;
  end;

  TSelectionCommands = class
  private
    FCommands: TDictionary<string, TSelectionCommand>;
  public
    constructor Create;
    destructor Destroy; override;
    procedure RegisterCommand(const AId: string; ANeedsMask: Boolean; const AAction: TSelectionAction);
    function TryFind(const AId: string; out ACommand: TSelectionCommand): Boolean;
  end;

  TSelectionPresenter = class
  private
    FView: ISelectionView;
    FModel: TFileSelection;
    FBindings: TArray<TSkinBinding>;
    FCommands: TSelectionCommands;
    FPending: TSelectionAction;
    FMaskClearing: Boolean;
    FOnMarksChanged: TProc;
    function Handle(const AGesture: string; AIndex: Integer; AMouse: Boolean): Boolean;
  public
    constructor Create(const AView: ISelectionView; AModel: TFileSelection;
      const AFolderSize: TFunc<Integer, Boolean> = nil; const AOnMarksChanged: TProc = nil;
      const AMeasureSelection: TProc = nil);
    destructor Destroy; override;
    procedure Configure(const ABindings: TArray<TSkinBinding>);
    procedure Refresh;
    function HandleKey(const AKey: string): Boolean;
    function HandleCommand(const ACommandId: string): Boolean;
    procedure HandleMouse(const AGesture: string; AIndex: Integer);
    procedure ApplyMask(const AMask: string; AScope: TSelectionScope);
    procedure CancelMask;
    property MaskClearing: Boolean read FMaskClearing;
  end;

implementation

constructor TSelectionCommands.Create;
begin
  inherited Create;
  FCommands := TDictionary<string, TSelectionCommand>.Create;
  RegisterCommand('cursor', False,
    procedure(S: TFileSelection; Index: Integer; const Mask: string; Scope: TSelectionScope)
    begin S.SetCursor(Index); end);
  RegisterCommand('up', False,
    procedure(S: TFileSelection; Index: Integer; const Mask: string; Scope: TSelectionScope)
    begin S.Step(-1, False); end);
  RegisterCommand('down', False,
    procedure(S: TFileSelection; Index: Integer; const Mask: string; Scope: TSelectionScope)
    begin S.Step(1, False); end);
  RegisterCommand('extend-up', False,
    procedure(S: TFileSelection; Index: Integer; const Mask: string; Scope: TSelectionScope)
    begin S.Step(-1, True); end);
  RegisterCommand('extend-down', False,
    procedure(S: TFileSelection; Index: Integer; const Mask: string; Scope: TSelectionScope)
    begin S.Step(1, True); end);
  RegisterCommand('extend', False,
    procedure(S: TFileSelection; Index: Integer; const Mask: string; Scope: TSelectionScope)
    begin S.ExtendTo(Index); end);
  RegisterCommand('toggle', False,
    procedure(S: TFileSelection; Index: Integer; const Mask: string; Scope: TSelectionScope)
    begin S.Toggle(Index, False); end);
  RegisterCommand('toggle-next', False,
    procedure(S: TFileSelection; Index: Integer; const Mask: string; Scope: TSelectionScope)
    begin S.Toggle(Index, True); end);
  RegisterCommand('save', False,
    procedure(S: TFileSelection; Index: Integer; const Mask: string; Scope: TSelectionScope)
    begin S.Save; end);
  RegisterCommand('restore', False,
    procedure(S: TFileSelection; Index: Integer; const Mask: string; Scope: TSelectionScope)
    begin S.Restore; end);
  RegisterCommand('mark-all', False,
    procedure(S: TFileSelection; Index: Integer; const Mask: string; Scope: TSelectionScope)
    begin S.MarkAll(True, ssAllItems); end);
  RegisterCommand('clear-all', False,
    procedure(S: TFileSelection; Index: Integer; const Mask: string; Scope: TSelectionScope)
    begin S.MarkAll(False, ssAllItems); end);
  RegisterCommand('invert-all', False,
    procedure(S: TFileSelection; Index: Integer; const Mask: string; Scope: TSelectionScope)
    begin S.Invert(ssAllItems); end);
  RegisterCommand('mark-files', False,
    procedure(S: TFileSelection; Index: Integer; const Mask: string; Scope: TSelectionScope)
    begin S.MarkAll(True, ssFiles); end);
  RegisterCommand('clear-files', False,
    procedure(S: TFileSelection; Index: Integer; const Mask: string; Scope: TSelectionScope)
    begin S.MarkAll(False, ssFiles); end);
  RegisterCommand('invert-files', False,
    procedure(S: TFileSelection; Index: Integer; const Mask: string; Scope: TSelectionScope)
    begin S.Invert(ssFiles); end);
  RegisterCommand('mark-folders', False,
    procedure(S: TFileSelection; Index: Integer; const Mask: string; Scope: TSelectionScope)
    begin S.MarkAll(True, ssFolders); end);
  RegisterCommand('clear-folders', False,
    procedure(S: TFileSelection; Index: Integer; const Mask: string; Scope: TSelectionScope)
    begin S.MarkAll(False, ssFolders); end);
  RegisterCommand('invert-folders', False,
    procedure(S: TFileSelection; Index: Integer; const Mask: string; Scope: TSelectionScope)
    begin S.Invert(ssFolders); end);
  RegisterCommand('mark-mask', True,
    procedure(S: TFileSelection; Index: Integer; const Mask: string; Scope: TSelectionScope)
    begin S.MarkMask(Mask, True, Scope); end);
  RegisterCommand('clear-mask', True,
    procedure(S: TFileSelection; Index: Integer; const Mask: string; Scope: TSelectionScope)
    begin S.MarkMask(Mask, False, Scope); end);
  RegisterCommand('mark-name', False,
    procedure(S: TFileSelection; Index: Integer; const Mask: string; Scope: TSelectionScope)
    begin S.MarkMatching(ecBaseName, True, ssAllItems); end);
  RegisterCommand('clear-name', False,
    procedure(S: TFileSelection; Index: Integer; const Mask: string; Scope: TSelectionScope)
    begin S.MarkMatching(ecBaseName, False, ssAllItems); end);
  RegisterCommand('mark-extension', False,
    procedure(S: TFileSelection; Index: Integer; const Mask: string; Scope: TSelectionScope)
    begin S.MarkMatching(ecExtension, True, ssAllItems); end);
  RegisterCommand('clear-extension', False,
    procedure(S: TFileSelection; Index: Integer; const Mask: string; Scope: TSelectionScope)
    begin S.MarkMatching(ecExtension, False, ssAllItems); end);
  RegisterCommand('mark-full-name', False,
    procedure(S: TFileSelection; Index: Integer; const Mask: string; Scope: TSelectionScope)
    begin S.MarkMatching(ecFullName, True, ssAllItems); end);
  RegisterCommand('clear-full-name', False,
    procedure(S: TFileSelection; Index: Integer; const Mask: string; Scope: TSelectionScope)
    begin S.MarkMatching(ecFullName, False, ssAllItems); end);
  RegisterCommand('mark-path', False,
    procedure(S: TFileSelection; Index: Integer; const Mask: string; Scope: TSelectionScope)
    begin S.MarkMatching(ecFolder, True, ssAllItems); end);
  RegisterCommand('clear-path', False,
    procedure(S: TFileSelection; Index: Integer; const Mask: string; Scope: TSelectionScope)
    begin S.MarkMatching(ecFolder, False, ssAllItems); end);
end;

destructor TSelectionCommands.Destroy;
begin
  FCommands.Free;
  inherited;
end;

procedure TSelectionCommands.RegisterCommand(const AId: string; ANeedsMask: Boolean;
  const AAction: TSelectionAction);
var
  Command: TSelectionCommand;
begin
  Command.NeedsMask := ANeedsMask;
  Command.Action := AAction;
  FCommands.Add('selection.' + AId, Command);
end;

function TSelectionCommands.TryFind(const AId: string; out ACommand: TSelectionCommand): Boolean;
begin
  Result := FCommands.TryGetValue(AId, ACommand);
end;

constructor TSelectionPresenter.Create(const AView: ISelectionView; AModel: TFileSelection;
  const AFolderSize: TFunc<Integer, Boolean>; const AOnMarksChanged: TProc;
  const AMeasureSelection: TProc);
begin
  inherited Create;
  FView := AView;
  FModel := AModel;
  FOnMarksChanged := AOnMarksChanged;
  FCommands := TSelectionCommands.Create;
  FCommands.RegisterCommand('size-or-toggle', False,
    procedure(S: TFileSelection; Index: Integer; const Mask: string; Scope: TSelectionScope)
    begin
      if not Assigned(AFolderSize) or not AFolderSize(Index) then
        S.Toggle(Index, False);
    end);
  FCommands.RegisterCommand('measure-selection', False,
    procedure(S: TFileSelection; Index: Integer; const Mask: string; Scope: TSelectionScope)
    begin
      if Assigned(AMeasureSelection) then
        AMeasureSelection();
    end);
end;

destructor TSelectionPresenter.Destroy;
begin
  FCommands.Free;
  inherited;
end;

procedure TSelectionPresenter.Configure(const ABindings: TArray<TSkinBinding>);
begin
  FBindings := System.Copy(ABindings);
end;

procedure TSelectionPresenter.Refresh;
begin
  FView.ShowMarks(FModel.Marks, FModel.Cursor);
  if Assigned(FOnMarksChanged) then
    FOnMarksChanged();
end;

function TSelectionPresenter.Handle(const AGesture: string; AIndex: Integer; AMouse: Boolean): Boolean;
var
  Binding: TSkinBinding;
  Gesture: string;
  Command: TSelectionCommand;
begin
  Result := False;
  if AGesture = '' then
    Exit;
  for Binding in FBindings do
  begin
    if AMouse then
      Gesture := Binding.Mouse
    else
      Gesture := Binding.Key;
    if SameText(Gesture, AGesture) and FCommands.TryFind(Binding.CommandId, Command) then
    begin
      if Command.NeedsMask then
      begin
        FPending := Command.Action;
        FMaskClearing := SameText(Binding.CommandId, 'selection.clear-mask');
        FView.ShowMaskPrompt(True);
      end
      else
      begin
        Command.Action(FModel, AIndex, '', ssAllItems);
        Refresh;
      end;
      Exit(True);
    end;
  end;
end;

function TSelectionPresenter.HandleKey(const AKey: string): Boolean;
begin
  Result := Handle(AKey, FModel.Cursor, False);
end;

function TSelectionPresenter.HandleCommand(const ACommandId: string): Boolean;
var
  Command: TSelectionCommand;
begin
  Result := False;
  if not FCommands.TryFind(ACommandId, Command) then
    Exit;
  if Command.NeedsMask then
  begin
    FPending := Command.Action;
    FMaskClearing := SameText(ACommandId, 'selection.clear-mask');
    FView.ShowMaskPrompt(True);
  end
  else
  begin
    Command.Action(FModel, FModel.Cursor, '', ssAllItems);
    Refresh;
  end;
  Result := True;
end;

procedure TSelectionPresenter.HandleMouse(const AGesture: string; AIndex: Integer);
begin
  Handle(AGesture, AIndex, True);
end;

procedure TSelectionPresenter.ApplyMask(const AMask: string; AScope: TSelectionScope);
begin
  if not Assigned(FPending) then
    Exit;
  try
    FPending(FModel, FModel.Cursor, AMask, AScope);
    CancelMask;
    FView.ShowSelectionError('');
    Refresh;
  except
    on Error: Exception do
      FView.ShowSelectionError(Error.Message);
  end;
end;

procedure TSelectionPresenter.CancelMask;
begin
  FPending := nil;
  FView.ShowMaskPrompt(False);
end;

end.
