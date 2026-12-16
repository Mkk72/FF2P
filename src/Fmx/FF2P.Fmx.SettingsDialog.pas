unit FF2P.Fmx.SettingsDialog;

interface

uses
  System.Classes,
  System.SysUtils,
  System.UITypes,
  FMX.Types,
  FMX.Controls,
  FMX.Controls.Presentation,
  FMX.Forms,
  FMX.Layouts,
  FMX.ListBox,
  FMX.StdCtrls,
  FMX.Edit,
  FF2P.Presentation.Language,
  FF2P.Presentation.Settings,
  FF2P.Presentation.Workspace;

type
  TSettingsForm = class(TForm, ISettingsView, IBarsSettingsView)
    SearchEdit: TEdit;
    SectionsList: TListBox;
    HeaderLabel: TLabel;
    DescriptionLabel: TLabel;
    PlaceholderLabel: TLabel;
    PageHost: TLayout;
    ViewBarsPage: TLayout;
    BarsLabel: TLabel;
    ButtonsCheck: TCheckBox;
    DrivesCheck: TCheckBox;
    BookmarksCheck: TCheckBox;
    QuickFoldersCheck: TCheckBox;
    PathCheck: TCheckBox;
    StatusCheck: TCheckBox;
    CommandLineCheck: TCheckBox;
    FKeysCheck: TCheckBox;
    Footer: TLayout;
    HelpButton: TButton;
    ResetButton: TButton;
    CloseButton: TButton;
    procedure SearchChange(Sender: TObject);
    procedure SectionChange(Sender: TObject);
    procedure BarsChange(Sender: TObject);
    procedure ResetClick(Sender: TObject);
    procedure CloseClick(Sender: TObject);
    procedure HelpClick(Sender: TObject);
  private
    FLanguage: IUiLanguage;
    FPresenter: TSettingsPresenter;
    FPages: TArray<ISettingsPage>;
    FVisibleIds: TArray<string>;
    FUpdatingList, FUpdatingBars: Boolean;
  public
    destructor Destroy; override;
    procedure ApplyLanguage(const ALanguage: IUiLanguage);
    procedure Attach(const AInitialBars: TWorkspaceBars;
      const AOnBarsChanged: TProc<TWorkspaceBars>);
    procedure ShowSections(const AItems: TSettingsSectionItems; const AActiveId: string);
    procedure ShowSection(const ATitle, ADescription, APlaceholder: string; AAvailable: Boolean);
    procedure SetResetEnabled(AEnabled: Boolean);
    procedure ShowBars(const ABars: TWorkspaceBars);
    function SelectedBars: TWorkspaceBars;
  end;

implementation

uses
  FMX.DialogService;

{$R *.fmx}

destructor TSettingsForm.Destroy;
begin
  FreeAndNil(FPresenter);
  inherited;
end;

procedure TSettingsForm.ApplyLanguage(const ALanguage: IUiLanguage);
begin
  FLanguage := ALanguage;
  Caption := UiText(FLanguage, 'settings.caption', 'Settings');
  SearchEdit.TextPrompt := UiText(FLanguage, 'settings.search', 'Search settings');
  HelpButton.Text := UiText(FLanguage, 'settings.help', 'Help');
  ResetButton.Text := UiText(FLanguage, 'settings.reset', 'Reset section');
  CloseButton.Text := UiText(FLanguage, 'settings.close', 'Close');
  BarsLabel.Text := UiText(FLanguage, 'viewsettings.bars', 'Panel bars');
  ButtonsCheck.Text := UiText(FLanguage, 'viewsettings.bar_buttons', 'Action buttons');
  DrivesCheck.Text := UiText(FLanguage, 'viewsettings.bar_drives', 'Drives');
  BookmarksCheck.Text := UiText(FLanguage, 'viewsettings.bar_bookmarks', 'Bookmarks');
  QuickFoldersCheck.Text := UiText(FLanguage, 'viewsettings.bar_quickfolders', 'Quick folders');
  PathCheck.Text := UiText(FLanguage, 'viewsettings.bar_path', 'Path bar');
  StatusCheck.Text := UiText(FLanguage, 'viewsettings.bar_status', 'Status bar');
  CommandLineCheck.Text := UiText(FLanguage, 'viewsettings.bar_commandline', 'Command line');
  FKeysCheck.Text := UiText(FLanguage, 'viewsettings.bar_fkeys', 'Function keys');
  if Assigned(FPresenter) then
    FPresenter.ApplyLanguage(FLanguage);
end;

procedure TSettingsForm.Attach(const AInitialBars: TWorkspaceBars;
  const AOnBarsChanged: TProc<TWorkspaceBars>);
begin
  FreeAndNil(FPresenter);
  SetLength(FPages, 1);
  FPages[0] := TViewWindowSettingsPage.Create(Self, AInitialBars, AOnBarsChanged);
  FPresenter := TSettingsPresenter.Create(Self, FLanguage, FPages);
  FPresenter.Initialize;
end;

procedure TSettingsForm.SearchChange(Sender: TObject);
begin
  if Assigned(FPresenter) then
    FPresenter.Search(SearchEdit.Text);
end;

procedure TSettingsForm.SectionChange(Sender: TObject);
begin
  if FUpdatingList or not Assigned(FPresenter) then
    Exit;
  if (SectionsList.ItemIndex >= 0) and (SectionsList.ItemIndex < Length(FVisibleIds)) then
    FPresenter.SelectSection(FVisibleIds[SectionsList.ItemIndex]);
end;

procedure TSettingsForm.ShowSections(const AItems: TSettingsSectionItems;
  const AActiveId: string);
var
  Index, ActiveIndex: Integer;
  Item: TSettingsSectionItem;
begin
  FUpdatingList := True;
  try
    SetLength(FVisibleIds, Length(AItems));
    SectionsList.Items.BeginUpdate;
    try
      SectionsList.Items.Clear;
      for Index := 0 to High(AItems) do
      begin
        Item := AItems[Index];
        FVisibleIds[Index] := Item.Id;
        SectionsList.Items.Add(Item.Title);
      end;
    finally
      SectionsList.Items.EndUpdate;
    end;
    ActiveIndex := -1;
    for Index := 0 to High(FVisibleIds) do
      if FVisibleIds[Index] = AActiveId then
      begin
        ActiveIndex := Index;
        Break;
      end;
    SectionsList.ItemIndex := ActiveIndex;
  finally
    FUpdatingList := False;
  end;
end;

procedure TSettingsForm.ShowSection(const ATitle, ADescription, APlaceholder: string;
  AAvailable: Boolean);
begin
  HeaderLabel.Text := ATitle;
  DescriptionLabel.Text := ADescription;
  PlaceholderLabel.Text := APlaceholder;
  ViewBarsPage.Visible := AAvailable;
  PlaceholderLabel.Visible := not AAvailable;
end;

procedure TSettingsForm.SetResetEnabled(AEnabled: Boolean);
begin
  ResetButton.Enabled := AEnabled;
end;

procedure TSettingsForm.ShowBars(const ABars: TWorkspaceBars);
begin
  FUpdatingBars := True;
  try
    ButtonsCheck.IsChecked := WorkspaceBarVisible(ABars, wbButtons);
    DrivesCheck.IsChecked := WorkspaceBarVisible(ABars, wbDrives);
    BookmarksCheck.IsChecked := WorkspaceBarVisible(ABars, wbBookmarks);
    QuickFoldersCheck.IsChecked := WorkspaceBarVisible(ABars, wbQuickFolders);
    PathCheck.IsChecked := WorkspaceBarVisible(ABars, wbPath);
    StatusCheck.IsChecked := WorkspaceBarVisible(ABars, wbStatus);
    CommandLineCheck.IsChecked := WorkspaceBarVisible(ABars, wbCommandLine);
    FKeysCheck.IsChecked := WorkspaceBarVisible(ABars, wbFKeys);
  finally
    FUpdatingBars := False;
  end;
end;

function TSettingsForm.SelectedBars: TWorkspaceBars;
begin
  Result := [];
  if ButtonsCheck.IsChecked then
    Include(Result, wbButtons);
  if DrivesCheck.IsChecked then
    Include(Result, wbDrives);
  if BookmarksCheck.IsChecked then
    Include(Result, wbBookmarks);
  if QuickFoldersCheck.IsChecked then
    Include(Result, wbQuickFolders);
  if PathCheck.IsChecked then
    Include(Result, wbPath);
  if StatusCheck.IsChecked then
    Include(Result, wbStatus);
  if CommandLineCheck.IsChecked then
    Include(Result, wbCommandLine);
  if FKeysCheck.IsChecked then
    Include(Result, wbFKeys);
end;

procedure TSettingsForm.BarsChange(Sender: TObject);
begin
  if FUpdatingBars or not Assigned(FPresenter) then
    Exit;
  FPresenter.ChangeActivePage;
end;

procedure TSettingsForm.ResetClick(Sender: TObject);
begin
  if Assigned(FPresenter) then
    FPresenter.ResetActivePage;
end;

procedure TSettingsForm.CloseClick(Sender: TObject);
begin
  Close;
end;

procedure TSettingsForm.HelpClick(Sender: TObject);
begin
  TDialogService.ShowMessage(HeaderLabel.Text + #13#10#13#10 + DescriptionLabel.Text);
end;

end.
