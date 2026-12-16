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
  FF2P.Presentation.FileView,
  FF2P.Presentation.Language;

type
  TViewSettingsForm = class(TForm)
    HintLabel: TLabel;
    HiddenCheck: TCheckBox;
    SystemCheck: TCheckBox;
    IgnoreEnabledCheck: TCheckBox;
    IgnoreLabel: TLabel;
    IgnoreMasksEdit: TEdit;
    Footer: TLayout;
    OkButton: TButton;
    CancelButton: TButton;
  public
    procedure ApplyLanguage(const ALanguage: IUiLanguage);
    procedure Attach(const ASettings: TFileViewSettings);
    function ApplyTo(const ASettings: TFileViewSettings): TFileViewSettings;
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
  OkButton.Text := UiText(ALanguage, 'common.ok', 'OK');
  CancelButton.Text := UiText(ALanguage, 'common.cancel', 'Cancel');
end;

procedure TViewSettingsForm.Attach(const ASettings: TFileViewSettings);
begin
  HiddenCheck.IsChecked := ASettings.ShowHidden;
  SystemCheck.IsChecked := ASettings.ShowSystem;
  IgnoreEnabledCheck.IsChecked := ASettings.IgnoreEnabled;
  IgnoreMasksEdit.Text := IgnoreMasksText(ASettings);
end;

function TViewSettingsForm.ApplyTo(const ASettings: TFileViewSettings): TFileViewSettings;
begin
  Result := SetFileVisibility(ASettings, HiddenCheck.IsChecked, SystemCheck.IsChecked,
    IgnoreEnabledCheck.IsChecked, IgnoreMasksEdit.Text);
end;

end.
