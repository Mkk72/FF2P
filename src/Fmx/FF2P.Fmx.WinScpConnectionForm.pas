unit FF2P.Fmx.WinScpConnectionForm;

interface

uses
  System.SysUtils,
  System.Classes,
  System.IniFiles,
  System.IOUtils,
  System.UITypes,
  FMX.Forms,
  FMX.StdCtrls,
  FMX.Edit,
  FMX.ListBox,
  FF2P.Presentation.Language,
  FF2P.Windows.PluginHost;

type
  TWinScpConnectionForm = class(TForm)
    SavedCombo: TComboBox;
    RememberCheck: TCheckBox;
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
    procedure SavedChanged(Sender: TObject);
    procedure ConnectClick(Sender: TObject);
  private
    FLanguage: IUiLanguage;
    FHost: TPluginHost;
    FResultPath: string;
    FSessionNames: TArray<string>;
    FLoading: Boolean;
    function SessionFile: string;
    procedure LoadSessions;
    procedure SaveSession(const AProtocol, AHost: string; APort: Integer;
      const AUser, ARemote: string);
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
  RememberCheck.Text := UiText(ALanguage, 'network.remember_session',
    'Remember this session');
  ConnectButton.Text := UiText(ALanguage, 'network.connect', 'Connect');
  CancelButton.Text := UiText(ALanguage, 'common.cancel', 'Cancel');
  ProtocolCombo.Items.Clear;
  ProtocolCombo.Items.Add('SFTP');
  ProtocolCombo.Items.Add('FTP');
  ProtocolCombo.Items.Add('FTPS');
  if SameText(WinScpDefaultProtocol, 'FTP') then
    ProtocolCombo.ItemIndex := 1
  else if SameText(WinScpDefaultProtocol, 'FTPS') then
    ProtocolCombo.ItemIndex := 2
  else
    ProtocolCombo.ItemIndex := 0;
  HostEdit.TextPrompt := UiText(ALanguage, 'network.host', 'Host name');
  PortEdit.TextPrompt := UiText(ALanguage, 'network.port', 'Port');
  UserNameEdit.TextPrompt := UiText(ALanguage, 'network.user', 'User name');
  PasswordEdit.TextPrompt := UiText(ALanguage, 'network.password', 'Password');
  RemotePathEdit.TextPrompt := UiText(ALanguage, 'network.remote_directory',
    'Remote directory');
  if WinScpDefaultPort > 0 then
    PortEdit.Text := IntToStr(WinScpDefaultPort)
  else if ProtocolCombo.ItemIndex = 0 then
    PortEdit.Text := '22'
  else
    PortEdit.Text := '21';
  StatusLabel.Text := '';
  LoadSessions;
end;

function TWinScpConnectionForm.SessionFile: string;
var
  Directory: string;
begin
  Directory := TPath.Combine(ExtractFilePath(ParamStr(0)), 'Res');
  TDirectory.CreateDirectory(Directory);
  Result := TPath.Combine(Directory, 'ftp-sessions.ini');
end;

procedure TWinScpConnectionForm.LoadSessions;
var
  Ini: TMemIniFile;
  Sections: TStringList;
  Section, Protocol, Host: string;
begin
  FLoading := True;
  try
    SavedCombo.Items.Clear;
    FSessionNames := nil;
    if not TFile.Exists(SessionFile) then
      Exit;
    Ini := TMemIniFile.Create(SessionFile);
    Sections := TStringList.Create;
    try
      Ini.ReadSections(Sections);
      for Section in Sections do
      begin
        Protocol := Ini.ReadString(Section, 'Protocol', '');
        Host := Ini.ReadString(Section, 'Host', '');
        if (Protocol = '') or (Host = '') then
          Continue;
        SavedCombo.Items.Add(Protocol + '://' + Host);
        FSessionNames := FSessionNames + [Section];
      end;
      if SavedCombo.Items.Count > 0 then
        SavedCombo.ItemIndex := 0;
    finally
      Sections.Free;
      Ini.Free;
    end;
  finally
    FLoading := False;
  end;
  if SavedCombo.ItemIndex >= 0 then
    SavedChanged(SavedCombo);
end;

procedure TWinScpConnectionForm.SavedChanged(Sender: TObject);
var
  Ini: TMemIniFile;
  Section, Protocol: string;
  Index: Integer;
begin
  if FLoading or (SavedCombo.ItemIndex < 0) or
    (SavedCombo.ItemIndex >= Length(FSessionNames)) then
    Exit;
  Section := FSessionNames[SavedCombo.ItemIndex];
  Ini := TMemIniFile.Create(SessionFile);
  try
    Protocol := Ini.ReadString(Section, 'Protocol', 'SFTP');
    Index := ProtocolCombo.Items.IndexOf(Protocol);
    if Index >= 0 then
      ProtocolCombo.ItemIndex := Index;
    HostEdit.Text := Ini.ReadString(Section, 'Host', '');
    PortEdit.Text := Ini.ReadString(Section, 'Port', '');
    UserNameEdit.Text := Ini.ReadString(Section, 'User', '');
    RemotePathEdit.Text := Ini.ReadString(Section, 'Remote', '');
  finally
    Ini.Free;
  end;
end;

procedure TWinScpConnectionForm.SaveSession(const AProtocol, AHost: string;
  APort: Integer; const AUser, ARemote: string);
var
  Ini: TMemIniFile;
  Section: string;
begin
  Section := AProtocol + '://' + AHost + ':' + IntToStr(APort);
  Ini := TMemIniFile.Create(SessionFile);
  try
    Ini.WriteString(Section, 'Protocol', AProtocol);
    Ini.WriteString(Section, 'Host', AHost);
    Ini.WriteString(Section, 'Port', IntToStr(APort));
    Ini.WriteString(Section, 'User', AUser);
    Ini.WriteString(Section, 'Remote', ARemote);
    Ini.UpdateFile;
  finally
    Ini.Free;
  end;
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
  if RememberCheck.IsChecked then
    SaveSession(Protocol, HostEdit.Text.Trim, Port, UserNameEdit.Text,
      RemotePathEdit.Text.Trim);
  ModalResult := mrOk;
end;

end.
