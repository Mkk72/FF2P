unit FF2P.Fmx.WinScpConnectionForm;

interface

uses
  System.SysUtils,
  System.UITypes,
  FMX.Forms,
  FMX.Controls,
  FMX.Controls.Presentation,
  FMX.StdCtrls,
  FMX.Edit,
  FMX.ListBox,
  FF2P.Presentation.Language,
  FF2P.Presentation.NetworkConnections;

type
  TConnectionSaveEvent = reference to function(const ARecord: TConnectionRecord;
    out AError: string): Boolean;
  TConnectionTestEvent = reference to function(const ARecord: TConnectionRecord;
    out AMessage: string): Boolean;
  TConnectionPuttyEvent = reference to function(const ARecord: TConnectionRecord;
    out AMessage: string): Boolean;

  TWinScpConnectionForm = class(TForm)
    NameLabel: TLabel;
    NameEdit: TEdit;
    ProtocolCombo: TComboBox;
    HostEdit: TEdit;
    PortEdit: TEdit;
    UserNameEdit: TEdit;
    PasswordEdit: TEdit;
    RemotePathEdit: TEdit;
    HostKeyEdit: TEdit;
    SkipKeyCheck: TCheckBox;
    StatusLabel: TLabel;
    TestButton: TButton;
    PuTTYButton: TButton;
    SaveButton: TButton;
    CancelButton: TButton;
    procedure ProtocolChanged(Sender: TObject);
    procedure TestClick(Sender: TObject);
    procedure PuttyClick(Sender: TObject);
    procedure SaveClick(Sender: TObject);
  private
    FLanguage: IUiLanguage;
    FOnSave: TConnectionSaveEvent;
    FOnTest: TConnectionTestEvent;
    FOnPutty: TConnectionPuttyEvent;
    FRecord: TConnectionRecord;
    FEditId: string;
    FLoading: Boolean;
    function SelectedProtocol: string;
    function BuildRecord(out ARecord: TConnectionRecord; out AError: string): Boolean;
    procedure UpdateProtocolState;
  public
    procedure Attach(const ALanguage: IUiLanguage; const AOnSave: TConnectionSaveEvent;
      const AOnTest: TConnectionTestEvent; const AOnPutty: TConnectionPuttyEvent;
      const ADefaultProtocol: string = ''; ADefaultPort: Integer = 0);
    procedure AttachExisting(const ALanguage: IUiLanguage;
      const AExisting: TConnectionRecord; const AOnSave: TConnectionSaveEvent;
      const AOnTest: TConnectionTestEvent; const AOnPutty: TConnectionPuttyEvent);
    property RecordResult: TConnectionRecord read FRecord;
  end;

implementation

{$R *.fmx}

procedure TWinScpConnectionForm.Attach(const ALanguage: IUiLanguage;
  const AOnSave: TConnectionSaveEvent; const AOnTest: TConnectionTestEvent;
  const AOnPutty: TConnectionPuttyEvent; const ADefaultProtocol: string;
  ADefaultPort: Integer);
var
  Protocol: string;
begin
  FLanguage := ALanguage;
  FOnSave := AOnSave;
  FOnTest := AOnTest;
  FOnPutty := AOnPutty;
  FRecord := Default(TConnectionRecord);
  FEditId := '';
  Caption := UiText(ALanguage, 'network.ftp_caption', 'FTP/SFTP connection');
  NameLabel.Text := UiText(ALanguage, 'network.connection_name', 'Connection name:');
  NameEdit.TextPrompt := UiText(ALanguage, 'network.connection_name_prompt',
    'Connection name');
  HostEdit.TextPrompt := UiText(ALanguage, 'network.host', 'Host name');
  PortEdit.TextPrompt := UiText(ALanguage, 'network.port', 'Port');
  UserNameEdit.TextPrompt := UiText(ALanguage, 'network.user', 'User name');
  PasswordEdit.TextPrompt := UiText(ALanguage, 'network.password', 'Password');
  RemotePathEdit.TextPrompt := UiText(ALanguage, 'network.remote_directory',
    'Remote directory');
  HostKeyEdit.TextPrompt := UiText(ALanguage, 'network.sftp_fingerprint', 'SFTP host key fingerprint (SHA-256)');
  SkipKeyCheck.Text := UiText(ALanguage, 'network.sftp_skip_key', 'Connect without checking the server key');
  HostKeyEdit.Text := '';
  SkipKeyCheck.IsChecked := False;
  TestButton.Text := UiText(ALanguage, 'network.test', 'Test');
  TestButton.Hint := UiText(ALanguage, 'network.test_hint', 'Check the connection');
  PuTTYButton.Text := 'PuTTY';
  PuTTYButton.Hint := UiText(ALanguage, 'network.putty_hint',
    'Open this SFTP connection in PuTTY');
  SaveButton.Text := UiText(ALanguage, 'network.save', 'Save');
  CancelButton.Text := UiText(ALanguage, 'common.cancel', 'Cancel');
  FLoading := True;
  try
    ProtocolCombo.Items.Clear;
    ProtocolCombo.Items.Add('SFTP');
    ProtocolCombo.Items.Add('FTP');
    ProtocolCombo.Items.Add('FTPS');
    Protocol := UpperCase(ADefaultProtocol.Trim);
    if Protocol = 'FTP' then
      ProtocolCombo.ItemIndex := 1
    else if Protocol = 'FTPS' then
      ProtocolCombo.ItemIndex := 2
    else
      ProtocolCombo.ItemIndex := 0;
    NameEdit.Text := '';
    HostEdit.Text := '';
    UserNameEdit.Text := '';
    PasswordEdit.Text := '';
    RemotePathEdit.Text := '';
    StatusLabel.Text := '';
    if ADefaultPort > 0 then
      PortEdit.Text := IntToStr(ADefaultPort)
    else if ProtocolCombo.ItemIndex = 0 then
      PortEdit.Text := '22'
    else
      PortEdit.Text := '21';
  finally
    FLoading := False;
  end;
  UpdateProtocolState;
end;

procedure TWinScpConnectionForm.AttachExisting(const ALanguage: IUiLanguage;
  const AExisting: TConnectionRecord; const AOnSave: TConnectionSaveEvent;
  const AOnTest: TConnectionTestEvent; const AOnPutty: TConnectionPuttyEvent);
var
  Index: Integer;
begin
  Attach(ALanguage, AOnSave, AOnTest, AOnPutty, AExisting.Protocol, AExisting.Port);
  FEditId := AExisting.Id;
  Caption := UiText(ALanguage, 'network.ftp_edit_caption', 'FTP/SFTP connection settings');
  NameEdit.Text := AExisting.Name;
  Index := ProtocolCombo.Items.IndexOf(AExisting.Protocol);
  if Index >= 0 then
    ProtocolCombo.ItemIndex := Index;
  HostEdit.Text := AExisting.RemoteName;
  if AExisting.Port > 0 then
    PortEdit.Text := IntToStr(AExisting.Port);
  UserNameEdit.Text := AExisting.UserName;
  PasswordEdit.Text := AExisting.Password;
  RemotePathEdit.Text := AExisting.RemotePath;
  HostKeyEdit.Text := AExisting.HostKey;
  SkipKeyCheck.IsChecked := AExisting.SkipHostKeyCheck;
  StatusLabel.Text := '';
  UpdateProtocolState;
end;

function TWinScpConnectionForm.SelectedProtocol: string;
begin
  case ProtocolCombo.ItemIndex of
    1: Result := 'FTP';
    2: Result := 'FTPS';
  else
    Result := 'SFTP';
  end;
end;

procedure TWinScpConnectionForm.UpdateProtocolState;
begin
  PuTTYButton.Enabled := ProtocolCombo.ItemIndex = 0;
  SkipKeyCheck.Enabled := PuTTYButton.Enabled;
  HostKeyEdit.Enabled := SkipKeyCheck.Enabled and not SkipKeyCheck.IsChecked;
end;

procedure TWinScpConnectionForm.ProtocolChanged(Sender: TObject);
var
  Protocol: string;
begin
  if FLoading then
    Exit;
  if Sender = SkipKeyCheck then
  begin
    UpdateProtocolState;
    Exit;
  end;
  Protocol := SelectedProtocol;
  if Protocol = 'SFTP' then
  begin
    if (PortEdit.Text.Trim = '') or (PortEdit.Text.Trim = '21') then
      PortEdit.Text := '22';
  end
  else
  begin
    if (PortEdit.Text.Trim = '') or (PortEdit.Text.Trim = '22') then
      PortEdit.Text := '21';
  end;
  UpdateProtocolState;
end;

function TWinScpConnectionForm.BuildRecord(out ARecord: TConnectionRecord;
  out AError: string): Boolean;
var
  Protocol, Name, Host: string;
  Port: Integer;
begin
  Result := False;
  AError := '';
  ARecord := Default(TConnectionRecord);
  Host := HostEdit.Text.Trim;
  if Host = '' then
  begin
    AError := UiText(FLanguage, 'network.host_required', 'Host name is required');
    Exit;
  end;
  Protocol := SelectedProtocol;
  Port := StrToIntDef(PortEdit.Text.Trim, 0);
  if Port <= 0 then
  begin
    if Protocol = 'SFTP' then
      Port := 22
    else
      Port := 21;
  end;
  Name := NameEdit.Text.Trim;
  if Name = '' then
    Name := Protocol + ' ' + Host;
  ARecord.Kind := nckFtp;
  ARecord.Id := FEditId;
  ARecord.Name := Name;
  ARecord.RemoteName := Host;
  ARecord.Protocol := Protocol;
  ARecord.Port := Port;
  ARecord.UserName := UserNameEdit.Text;
  ARecord.Password := PasswordEdit.Text;
  ARecord.RemotePath := RemotePathEdit.Text.Trim;
  if Protocol = 'SFTP' then
  begin
    ARecord.HostKey := HostKeyEdit.Text.Trim;
    ARecord.SkipHostKeyCheck := SkipKeyCheck.IsChecked;
    if not ValidSftpTrust(ARecord) then
    begin
      AError := UiText(FLanguage, 'network.sftp_key_required',
        'Enter the SFTP host key fingerprint or explicitly disable verification.');
      Exit;
    end;
  end;
  Result := True;
end;

procedure TWinScpConnectionForm.SaveClick(Sender: TObject);
var
  Rec: TConnectionRecord;
  ErrorText: string;
begin
  StatusLabel.Text := '';
  if not BuildRecord(Rec, ErrorText) then
  begin
    StatusLabel.Text := ErrorText;
    Exit;
  end;
  if Assigned(FOnSave) and not FOnSave(Rec, ErrorText) then
  begin
    StatusLabel.Text := ErrorText;
    Exit;
  end;
  FRecord := Rec;
  ModalResult := mrOk;
end;

procedure TWinScpConnectionForm.TestClick(Sender: TObject);
var
  Rec: TConnectionRecord;
  MessageText: string;
begin
  StatusLabel.Text := '';
  if not BuildRecord(Rec, MessageText) then
  begin
    StatusLabel.Text := MessageText;
    Exit;
  end;
  if not Assigned(FOnTest) then
  begin
    StatusLabel.Text := UiText(FLanguage, 'network.test_unavailable',
      'Connection test is unavailable');
    Exit;
  end;
  StatusLabel.Text := UiText(FLanguage, 'network.testing', 'Checking the connection...');
  FOnTest(Rec, MessageText);
  StatusLabel.Text := MessageText;
end;

procedure TWinScpConnectionForm.PuttyClick(Sender: TObject);
var
  Rec: TConnectionRecord;
  MessageText: string;
begin
  StatusLabel.Text := '';
  if not BuildRecord(Rec, MessageText) then
  begin
    StatusLabel.Text := MessageText;
    Exit;
  end;
  if not Assigned(FOnPutty) then
  begin
    StatusLabel.Text := UiText(FLanguage, 'network.putty_unavailable',
      'PuTTY is unavailable');
    Exit;
  end;
  if not FOnPutty(Rec, MessageText) then
  begin
    StatusLabel.Text := MessageText;
    Exit;
  end;
  if MessageText <> '' then
    StatusLabel.Text := MessageText;
end;

end.
