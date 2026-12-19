unit FF2P.Fmx.WinScpConnectionForm;

interface

uses
  System.SysUtils,
  System.UITypes,
  FMX.Forms,
  FMX.StdCtrls,
  FMX.Edit,
  FMX.ListBox,
  FF2P.Presentation.Language,
  FF2P.Windows.PluginHost;

type
  TWinScpConnectionForm = class(TForm)
    ProtocolCombo: TComboBox;
    HostEdit: TEdit;
    PortEdit: TEdit;
    UserNameEdit: TEdit;
    PasswordEdit: TEdit;
    RemotePathEdit: TEdit;
    StatusLabel: TLabel;
    ConnectButton: TButton;
    CancelButton: TButton;
    procedure ProtocolChanged(Sender: TObject);
    procedure ConnectClick(Sender: TObject);
  private
    FLanguage: IUiLanguage;
    FHost: TPluginHost;
    FResultPath: string;
  public
    procedure Attach(const ALanguage: IUiLanguage; const AHost: TPluginHost);
    property ResultPath: string read FResultPath;
  end;

implementation

uses
  FF2P.Windows.WinScp;

{$R *.fmx}

procedure TWinScpConnectionForm.Attach(const ALanguage: IUiLanguage;
  const AHost: TPluginHost);
begin
  FLanguage := ALanguage;
  FHost := AHost;
  Caption := UiText(ALanguage, 'network.ftp_connect', 'Connect FTP/FTPS/SFTP');
  ConnectButton.Text := UiText(ALanguage, 'network.connect', 'Connect');
  CancelButton.Text := UiText(ALanguage, 'common.cancel', 'Cancel');
  ProtocolCombo.Items.Clear;
  ProtocolCombo.Items.Add('SFTP');
  ProtocolCombo.Items.Add('FTP');
  ProtocolCombo.Items.Add('FTPS');
  ProtocolCombo.ItemIndex := 0;
  HostEdit.TextPrompt := UiText(ALanguage, 'network.host', 'Host name');
  PortEdit.TextPrompt := UiText(ALanguage, 'network.port', 'Port');
  UserNameEdit.TextPrompt := UiText(ALanguage, 'network.user', 'User name');
  PasswordEdit.TextPrompt := UiText(ALanguage, 'network.password', 'Password');
  RemotePathEdit.TextPrompt := UiText(ALanguage, 'network.remote_directory',
    'Remote directory');
  PortEdit.Text := '22';
  StatusLabel.Text := '';
end;

procedure TWinScpConnectionForm.ProtocolChanged(Sender: TObject);
begin
  if ProtocolCombo.ItemIndex = 0 then
    PortEdit.Text := '22'
  else
    PortEdit.Text := '21';
end;

procedure TWinScpConnectionForm.ConnectClick(Sender: TObject);
var
  Name, Protocol, Remote: string;
  Port, Suffix: Integer;
  Plugin: TWinScpPlugin;
begin
  if HostEdit.Text.Trim = '' then
  begin
    StatusLabel.Text := UiText(FLanguage, 'network.host_required',
      'Host name is required');
    Exit;
  end;
  if ProtocolCombo.ItemIndex < 0 then
    ProtocolCombo.ItemIndex := 0;
  case ProtocolCombo.ItemIndex of
    0: Protocol := 'SFTP';
    2: Protocol := 'FTPS';
  else
    Protocol := 'FTP';
  end;
  Port := StrToIntDef(PortEdit.Text, 0);
  if Port <= 0 then
    if Protocol = 'SFTP' then
      Port := 22
    else
      Port := 21;
  Name := 'WinSCP - ' + HostEdit.Text.Trim;
  Suffix := 2;
  while Assigned(FHost.WFXForName(Name)) do
  begin
    Name := 'WinSCP - ' + HostEdit.Text.Trim + ' (' + IntToStr(Suffix) + ')';
    Inc(Suffix);
  end;
  Plugin := TWinScpPlugin.Create(Name, Protocol, HostEdit.Text.Trim, Port,
    UserNameEdit.Text, PasswordEdit.Text);
  FHost.RegisterWFXPlugin(Plugin);
  Remote := RemotePathEdit.Text.Trim.Replace('/', '\');
  if (Remote = '') or (Remote[1] <> '\') then
    Remote := '\' + Remote;
  if Remote <> '\' then
    FResultPath := 'wfx:' + Name + Remote
  else
    FResultPath := 'wfx:' + Name + '\';
  ModalResult := mrOk;
end;

end.
