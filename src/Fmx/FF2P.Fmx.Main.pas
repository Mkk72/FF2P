unit FF2P.Fmx.Main;

interface

uses
  System.Classes,
  System.SysUtils,
  FF2P.Fmx.Shortcuts,
  FMX.Types,
  FMX.Controls,
  FMX.Controls.Presentation,
  FMX.Forms,
  FMX.StdCtrls,
  FMX.Layouts,
  FF2P.Presentation.Workspace,
  FF2P.Presentation.Copy,
  FF2P.Presentation.Search,
  FF2P.Presentation.Actions,
  FF2P.Presentation.Language,
  FF2P.Presentation.Skin,
  FF2P.Fmx.FrameHost;

type
  TWorkspaceForm = class(TForm, IWorkspaceView, IWorkspaceCopyView, IFileOperationProgressView)
    WorkspaceArea: TLayout;
    BookmarkEditorArea: TLayout;
    StatusLabel: TLabel;
    ProgressRow: TLayout;
    FileProgressBar: TProgressBar;
    FileProgressLabel: TLabel;
    CancelOperationButton: TButton;
    FileProgressTimer: TTimer;
    procedure FileProgressTick(Sender: TObject);
    procedure CancelOperationClick(Sender: TObject);
    procedure WorkspaceKeyDown(Sender: TObject; var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
  private
    FHost: TFrameHost;
    FPresenter: TWorkspacePresenter;
    FCopy: TWorkspaceCopyPresenter;
    FResetBookmarks: TProc;
    FStartSearch: TBindingCallback;
    FActions: IActionDispatcher;
    function InvokeActionKey(const AShortcut: string): Boolean;
    function InvokeSearchKey(const AShortcut: string): Boolean;
  public
    destructor Destroy; override;
    procedure KeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState); override;
    procedure Configure(AHost: TFrameHost; const ASource: ISkinSource);
    function LoadSkin(const AFileName: string): Boolean;
    procedure ConfigureBookmarkEditor(AFrame: TFrame; const AReset: TProc);
    procedure ToggleBookmarkEditor;
    procedure MountSkin(ASkin: TSkinDefinition);
    procedure ShowSkinError(const AMessage: string);
    procedure ApplyLanguage(const ALanguage: IUiLanguage);
    procedure ConfigureSearch(const AStartSearch: TBindingCallback);
    procedure ConfigureActions(const AActions: IActionDispatcher);
    procedure ConfigureCopy(APresenter: TWorkspaceCopyPresenter);
    procedure ShowCopyStatus(const AText: string);
    procedure ShowFileProgress(const AProgress: TFileProgressDisplay);
  end;

var
  WorkspaceForm: TWorkspaceForm;

implementation

{$R *.fmx}

destructor TWorkspaceForm.Destroy;
begin
  FileProgressTimer.Enabled := False;
  FCopy.Free;
  FPresenter.Free;
  FHost.Free;
  inherited;
end;

procedure TWorkspaceForm.Configure(AHost: TFrameHost; const ASource: ISkinSource);
begin
  FHost := AHost;
  FPresenter := TWorkspacePresenter.Create(Self, ASource);
end;

procedure TWorkspaceForm.ConfigureBookmarkEditor(AFrame: TFrame; const AReset: TProc);
begin
  AFrame.Parent := BookmarkEditorArea;
  FResetBookmarks := AReset;
end;

procedure TWorkspaceForm.ToggleBookmarkEditor;
var
  Editing: Boolean;
begin
  Editing := not BookmarkEditorArea.Visible;
  StatusLabel.Visible := not Editing;
  ProgressRow.Visible := not Editing and (FileProgressTimer.Enabled or (FileProgressLabel.Text <> ''));
  WorkspaceArea.Visible := not Editing;
  BookmarkEditorArea.Visible := Editing;
  if Editing and Assigned(FResetBookmarks) then
    FResetBookmarks();
end;

function TWorkspaceForm.LoadSkin(const AFileName: string): Boolean;
begin
  Result := FPresenter.LoadSkin(AFileName);
end;

procedure TWorkspaceForm.MountSkin(ASkin: TSkinDefinition);
begin
  FHost.Mount(ASkin);
  StatusLabel.Text := 'Skin: ' + ASkin.Id;
end;

procedure TWorkspaceForm.ShowSkinError(const AMessage: string);
begin
  StatusLabel.Text := AMessage;
end;

procedure TWorkspaceForm.KeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
begin
  if not BookmarkEditorArea.Visible and Assigned(FHost) and (Key <> 0) and
    (FHost.FocusForKey(ShortcutName(Key, Shift)) or FHost.OpenTabForKey(ShortcutName(Key, Shift)) or
      FHost.PinForKey(ShortcutName(Key, Shift))) then
  begin
    Key := 0;
    KeyChar := #0;
    Exit;
  end;
  inherited;
end;

procedure TWorkspaceForm.ApplyLanguage(const ALanguage: IUiLanguage);
begin
  CancelOperationButton.Text := UiText(ALanguage, 'common.cancel', 'Cancel');
end;

procedure TWorkspaceForm.ConfigureActions(const AActions: IActionDispatcher);
begin
  FActions := AActions;
end;

function TWorkspaceForm.InvokeActionKey(const AShortcut: string): Boolean;
begin
  Result := Assigned(FActions) and InvokeActionShortcut(FActions, FHost.Bindings,
    AShortcut,
    procedure(AMessage: string)
    begin
      ShowSkinError(AMessage);
    end);
end;

procedure TWorkspaceForm.ConfigureSearch(const AStartSearch: TBindingCallback);
begin
  FStartSearch := AStartSearch;
end;

function TWorkspaceForm.InvokeSearchKey(const AShortcut: string): Boolean;
var
  Binding: TSkinBinding;
begin
  if Assigned(FStartSearch) then
    for Binding in FHost.Bindings do
      if (Binding.CommandId = SearchFilesCommandId) and SameText(Binding.Key, AShortcut) then
      begin
        FStartSearch(Binding);
        Exit(True);
      end;
  Result := False;
end;

procedure TWorkspaceForm.ConfigureCopy(APresenter: TWorkspaceCopyPresenter);
begin
  FCopy := APresenter;
end;

procedure TWorkspaceForm.ShowCopyStatus(const AText: string);
begin
  StatusLabel.Text := AText;
end;

procedure TWorkspaceForm.ShowFileProgress(const AProgress: TFileProgressDisplay);
begin
  FileProgressTimer.Enabled := AProgress.Running;
  CancelOperationButton.Visible := AProgress.Running;
  FileProgressBar.Visible := AProgress.HasPercent;
  FileProgressBar.Value := AProgress.Percent;
  FileProgressLabel.Text := AProgress.Text;
  ProgressRow.Visible := not BookmarkEditorArea.Visible and
    (AProgress.Running or (AProgress.Text <> ''));
end;

procedure TWorkspaceForm.FileProgressTick(Sender: TObject);
begin
  if Assigned(FCopy) then
    FCopy.PollProgress;
end;

procedure TWorkspaceForm.CancelOperationClick(Sender: TObject);
begin
  if Assigned(FCopy) then
    FCopy.CancelCurrent;
end;

procedure TWorkspaceForm.WorkspaceKeyDown(Sender: TObject; var Key: Word; var KeyChar: WideChar;
  Shift: TShiftState);
begin
  if not BookmarkEditorArea.Visible and Assigned(FCopy) and (Key <> 0) and
    (FCopy.InvokeKey(ShortcutName(Key, Shift)) or InvokeSearchKey(ShortcutName(Key, Shift)) or
      InvokeActionKey(ShortcutName(Key, Shift))) then
  begin
    Key := 0;
    KeyChar := #0;
  end;
end;

end.
