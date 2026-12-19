unit FF2P.Fmx.NetworkDriveForm;

interface

uses
  System.SysUtils,
  System.UITypes,
  FMX.Forms,
  FMX.StdCtrls,
  FMX.Edit,
  FF2P.Presentation.Language,
  FF2P.Core.Operations;

type
  TNetworkDriveForm = class(TForm)
    LocalDriveEdit: TEdit;
    RemotePathEdit: TEdit;
    UserNameEdit: TEdit;
    PasswordEdit: TEdit;
    PersistentCheck: TCheckBox;
    StatusLabel: TLabel;
    ConnectButton: TButton;
    CancelButton: TButton;
    procedure ConnectClick(Sender: TObject);
  private
    FLanguage: IUiLanguage;
  public
    procedure Attach(const ALanguage: IUiLanguage);
  end;

implementation

uses
  FF2P.Windows.NetworkDrives,
  FF2P.Windows.Paths;

{$R *.fmx}

procedure TNetworkDriveForm.Attach(const ALanguage: IUiLanguage);
begin
  FLanguage := ALanguage;
  Caption := UiText(ALanguage, 'network.connect_drive', 'Connect network drive');
  ConnectButton.Text := UiText(ALanguage, 'network.connect', 'Connect');
  CancelButton.Text := UiText(ALanguage, 'common.cancel', 'Cancel');
  PersistentCheck.Text := UiText(ALanguage, 'network.remember',
    'Remember connection after restart');
  StatusLabel.Text := '';
  LocalDriveEdit.TextPrompt := UiText(ALanguage, 'network.local_drive', 'Drive (Z:)');
  RemotePathEdit.TextPrompt := UiText(ALanguage, 'network.remote_path',
    'Share (\\server\share)');
  UserNameEdit.TextPrompt := UiText(ALanguage, 'network.user', 'User name');
  PasswordEdit.TextPrompt := UiText(ALanguage, 'network.password', 'Password');
end;

procedure TNetworkDriveForm.ConnectClick(Sender: TObject);
var
  Outcome: TOperationOutcome;
begin
  Outcome := ConnectNetworkDrive(LocalDriveEdit.Text, RemotePathEdit.Text,
    UserNameEdit.Text, PasswordEdit.Text, PersistentCheck.IsChecked);
  if Outcome.Status = osSucceeded then
  begin
    ModalResult := mrOk;
    Exit;
  end;
  StatusLabel.Text := Outcome.MessageText;
end;

end.
