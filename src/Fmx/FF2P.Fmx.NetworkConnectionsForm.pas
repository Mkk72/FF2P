unit FF2P.Fmx.NetworkConnectionsForm;

interface

uses
  System.SysUtils,
  System.UITypes,
  FMX.Forms,
  FMX.ListBox,
  FMX.StdCtrls,
  FF2P.Presentation.Language,
  FF2P.Core.Operations,
  FF2P.Windows.NetworkDrives;

type
  TNetworkOpenPath = reference to procedure(const APath: string);

  TNetworkConnectionsForm = class(TForm)
    ConnectionsList: TListBox;
    ConnectButton: TButton;
    FtpButton: TButton;
    DisconnectButton: TButton;
    DiskManagementButton: TButton;
    CancelButton: TButton;
    StatusLabel: TLabel;
    procedure FormShow(Sender: TObject);
    procedure ConnectClick(Sender: TObject);
    procedure FtpConnectClick(Sender: TObject);
    procedure DisconnectClick(Sender: TObject);
    procedure DiskManagementClick(Sender: TObject);
  private
    FConnections: TArray<TNetworkConnection>;
    FLanguage: IUiLanguage;
    FOpenPath: TNetworkOpenPath;
    procedure RefreshConnections;
  public
    procedure Attach(const ALanguage: IUiLanguage;
      const AOpenPath: TNetworkOpenPath = nil);
  end;

implementation

uses
  FF2P.Fmx.NetworkDriveForm,
  FF2P.Fmx.WinScpConnectionForm,
  FF2P.Windows.PluginHost,
  FF2P.Presentation.Drives;

{$R *.fmx}

procedure TNetworkConnectionsForm.Attach(const ALanguage: IUiLanguage;
  const AOpenPath: TNetworkOpenPath);
begin
  FLanguage := ALanguage;
  FOpenPath := AOpenPath;
  Caption := UiText(ALanguage, 'network.connections', 'Network connections');
  ConnectButton.Text := UiText(ALanguage, 'network.connect_drive', 'Connect...');
  FtpButton.Text := UiText(ALanguage, 'network.ftp_connect', 'FTP/SFTP...');
  DisconnectButton.Text := UiText(ALanguage, 'network.disconnect', 'Disconnect');
  DiskManagementButton.Text := UiText(ALanguage, 'network.disk_management',
    'Disk management');
  CancelButton.Text := UiText(ALanguage, 'common.close', 'Close');
end;

procedure TNetworkConnectionsForm.FormShow(Sender: TObject);
begin
  RefreshConnections;
end;

procedure TNetworkConnectionsForm.RefreshConnections;
var
  Index: Integer;
  Text: string;
begin
  ListNetworkConnections(FConnections);
  ConnectionsList.Items.BeginUpdate;
  try
    ConnectionsList.Items.Clear;
    for Index := 0 to High(FConnections) do
    begin
      Text := FConnections[Index].RemoteName;
      if FConnections[Index].LocalName <> '' then
        Text := FConnections[Index].LocalName + ' -> ' + Text;
      ConnectionsList.Items.Add(Text);
      if (FConnections[Index].Provider <> '') then
        ConnectionsList.Items[Index] := ConnectionsList.Items[Index] + ' [' +
          FConnections[Index].Provider + ']';
    end;
    if ConnectionsList.Items.Count > 0 then
      ConnectionsList.ItemIndex := 0;
  finally
    ConnectionsList.Items.EndUpdate;
  end;
  if ConnectionsList.Items.Count = 0 then
    StatusLabel.Text := UiText(FLanguage, 'network.no_connections',
      'No network connections')
  else
    StatusLabel.Text := '';
end;

procedure TNetworkConnectionsForm.ConnectClick(Sender: TObject);
var
  Dialog: TNetworkDriveForm;
begin
  Dialog := TNetworkDriveForm.Create(Self);
  try
    Dialog.Attach(FLanguage);
    if Dialog.ShowModal = mrOk then
    begin
      RefreshConnections;
      RefreshDriveBars;
    end;
  finally
    Dialog.Free;
  end;
end;

procedure TNetworkConnectionsForm.FtpConnectClick(Sender: TObject);
var
  Dialog: TWinScpConnectionForm;
begin
  Dialog := TWinScpConnectionForm.Create(Self);
  try
    Dialog.Attach(FLanguage, GlobalPluginHost);
    if Dialog.ShowModal = mrOk then
    begin
      if Assigned(FOpenPath) then
        FOpenPath(Dialog.ResultPath);
      ModalResult := mrOk;
    end;
  finally
    Dialog.Free;
  end;
end;

procedure TNetworkConnectionsForm.DisconnectClick(Sender: TObject);
var
  Index: Integer;
  Name: string;
  Outcome: TOperationOutcome;
begin
  Index := ConnectionsList.ItemIndex;
  if (Index < 0) or (Index >= Length(FConnections)) then
  begin
    StatusLabel.Text := UiText(FLanguage, 'network.select_connection',
      'Select a connection');
    Exit;
  end;
  Name := FConnections[Index].LocalName;
  if Name = '' then
    Name := FConnections[Index].RemoteName;
  Outcome := DisconnectNetworkDrive(Name, True);
  if Outcome.Status = osSucceeded then
  begin
    RefreshConnections;
    RefreshDriveBars;
  end
  else
    StatusLabel.Text := Outcome.MessageText;
end;

procedure TNetworkConnectionsForm.DiskManagementClick(Sender: TObject);
var
  Outcome: TOperationOutcome;
begin
  Outcome := OpenDiskManagement;
  if Outcome.Status <> osSucceeded then
    StatusLabel.Text := Outcome.MessageText;
end;

end.
