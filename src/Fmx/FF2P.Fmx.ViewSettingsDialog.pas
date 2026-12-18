unit FF2P.Fmx.ViewSettingsDialog;

interface

uses
  System.Classes,
  System.UITypes,
  FMX.Types,
  FMX.Controls,
  FMX.Controls.Presentation,
  FMX.Forms,
  FMX.Layouts,
  FMX.StdCtrls,
  FMX.Edit,
  FF2P.Fmx.AppFonts,
  FF2P.Presentation.FileView,
  FF2P.Presentation.Language,
  FF2P.Presentation.Workspace;

type
  TViewSettingsForm = class(TForm)
    HintLabel: TLabel;
    HiddenCheck: TCheckBox;
    SystemCheck: TCheckBox;
    IgnoreEnabledCheck: TCheckBox;
    IgnoreLabel: TLabel;
    IgnoreMasksEdit: TEdit;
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
    OkButton: TButton;
    CancelButton: TButton;
  public
    procedure ApplyLanguage(const ALanguage: IUiLanguage);
    procedure Attach(const ASettings: TFileViewSettings; const ABars: TWorkspaceBars);
    function ApplyTo(const ASettings: TFileViewSettings): TFileViewSettings;
    function SelectedBars: TWorkspaceBars;
  end;

implementation

uses
  System.SysUtils;

{$R *.fmx}

procedure TViewSettingsForm.ApplyLanguage(const ALanguage: IUiLanguage);
begin
  Caption := UiText(ALanguage, 'viewsettings.caption', 'View settings');
  HintLabel.Text := UiText(ALanguage, 'viewsettings.hint',
    'Visibility options apply to all file panels.');
  HiddenCheck.Text := UiText(ALanguage, 'viewsettings.hidden', 'Show hidden files');
  SystemCheck.Text := UiText(ALanguage, 'viewsettings.system', 'Show system files');
  IgnoreEnabledCheck.Text := UiText(ALanguage, 'viewsettings.ignore_enabled', 'Enable ignore list');
  IgnoreLabel.Text := UiText(ALanguage, 'viewsettings.ignore_masks',
    'Ignore masks (separated by semicolon):');
  BarsLabel.Text := UiText(ALanguage, 'viewsettings.bars', 'Panel bars');
  ButtonsCheck.Text := UiText(ALanguage, 'viewsettings.bar_buttons', 'Action buttons');
  DrivesCheck.Text := UiText(ALanguage, 'viewsettings.bar_drives', 'Drives');
  BookmarksCheck.Text := UiText(ALanguage, 'viewsettings.bar_bookmarks', 'Bookmarks');
  QuickFoldersCheck.Text := UiText(ALanguage, 'viewsettings.bar_quickfolders', 'Quick folders');
  PathCheck.Text := UiText(ALanguage, 'viewsettings.bar_path', 'Path bar');
  StatusCheck.Text := UiText(ALanguage, 'viewsettings.bar_status', 'Status bar');
  CommandLineCheck.Text := UiText(ALanguage, 'viewsettings.bar_commandline', 'Command line');
  FKeysCheck.Text := UiText(ALanguage, 'viewsettings.bar_fkeys', 'Function keys');
  OkButton.Text := UiText(ALanguage, 'common.ok', 'OK');
  CancelButton.Text := UiText(ALanguage, 'common.cancel', 'Cancel');
  ApplyDialogFont(Self);
end;

procedure TViewSettingsForm.Attach(const ASettings: TFileViewSettings;
  const ABars: TWorkspaceBars);
begin
  HiddenCheck.IsChecked := ASettings.ShowHidden;
  SystemCheck.IsChecked := ASettings.ShowSystem;
  IgnoreEnabledCheck.IsChecked := ASettings.IgnoreEnabled;
  IgnoreMasksEdit.Text := IgnoreMasksText(ASettings);
  ButtonsCheck.IsChecked := WorkspaceBarVisible(ABars, wbButtons);
  DrivesCheck.IsChecked := WorkspaceBarVisible(ABars, wbDrives);
  BookmarksCheck.IsChecked := WorkspaceBarVisible(ABars, wbBookmarks);
  QuickFoldersCheck.IsChecked := WorkspaceBarVisible(ABars, wbQuickFolders);
  PathCheck.IsChecked := WorkspaceBarVisible(ABars, wbPath);
  StatusCheck.IsChecked := WorkspaceBarVisible(ABars, wbStatus);
  CommandLineCheck.IsChecked := WorkspaceBarVisible(ABars, wbCommandLine);
  FKeysCheck.IsChecked := WorkspaceBarVisible(ABars, wbFKeys);
end;

function TViewSettingsForm.ApplyTo(const ASettings: TFileViewSettings): TFileViewSettings;
begin
  Result := SetFileVisibility(ASettings, HiddenCheck.IsChecked, SystemCheck.IsChecked,
    IgnoreEnabledCheck.IsChecked, IgnoreMasksEdit.Text);
end;

function TViewSettingsForm.SelectedBars: TWorkspaceBars;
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

end.
