unit FF2P.Fmx.NetworkConnectionsForm;

interface

uses
  System.Classes,
  System.SysUtils,
  System.UITypes,
  FMX.Forms,
  FMX.Grid,
  FMX.StdCtrls,
  FMX.Controls,
  FMX.Controls.Presentation,
  FF2P.Presentation.Language,
  FF2P.Core.Operations,
  FF2P.Presentation.NetworkConnections;

type
  TNetworkOpenPath = reference to procedure(const APath: string);
  TNetworkBeforePluginClose = reference to procedure(const APluginName: string);

  TNetworkConnectionsForm = class(TForm)
    ConnectionsGrid: TStringGrid;
    TypeColumn: TStringColumn;
    ConnectionColumn: TStringColumn;
    AddressColumn: TStringColumn;
    StateColumn: TStringColumn;
    StatusLabel: TLabel;
    CreateNetButton: TButton;
    CreateFtpButton: TButton;
    EditFtpButton: TButton;
    DiskManagementButton: TButton;
    ConnectButton: TButton;
    DisconnectButton: TButton;
    DeleteButton: TButton;
    CancelButton: TButton;
    procedure FormShow(Sender: TObject);
    procedure CreateNetClick(Sender: TObject);
    procedure CreateFtpClick(Sender: TObject);
    procedure EditFtpClick(Sender: TObject);
    procedure ConnectClick(Sender: TObject);
    procedure DisconnectClick(Sender: TObject);
    procedure DeleteClick(Sender: TObject);
    procedure DiskManagementClick(Sender: TObject);
  private
    FModel: TNetworkConnectionsModel;
    FOwnsModel: Boolean;
    FLanguage: IUiLanguage;
    FOpenPath: TNetworkOpenPath;
    FBeforePluginClose: TNetworkBeforePluginClose;
    FTest: IRemoteConnectionTester;
    FRows: TArray<TConnectionRow>;
    procedure Setup(const ALanguage: IUiLanguage; const AOpenPath: TNetworkOpenPath;
      const ABeforePluginClose: TNetworkBeforePluginClose);
    procedure ApplyLanguage;
    procedure RefreshRows(const ASelectId: string = '');
    procedure UpdateButtons;
    function SelectedRow: Integer;
    procedure GridMouseDown(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Single);
    procedure GridKeyDown(Sender: TObject; var Key: Word; var KeyChar: WideChar;
      Shift: TShiftState);
    function RunFtpTest(const ARecord: TConnectionRecord;
      out AMessage: string): Boolean;
    function RunPutty(const ARecord: TConnectionRecord;
      out AMessage: string): Boolean;
  public
    procedure Attach(const ALanguage: IUiLanguage; const AStorageFile: string;
      const AOpenPath: TNetworkOpenPath = nil;
      const ABeforePluginClose: TNetworkBeforePluginClose = nil);
    procedure AttachModel(const AModel: TNetworkConnectionsModel;
      const ALanguage: IUiLanguage; const AOpenPath: TNetworkOpenPath = nil;
      const ABeforePluginClose: TNetworkBeforePluginClose = nil;
      const ATester: IRemoteConnectionTester = nil);
    procedure SelectConnection(ARow: Integer);
    property Model: TNetworkConnectionsModel read FModel;
  end;

implementation

uses
  System.IOUtils,
  FF2P.Fmx.NetworkDriveForm,
  FF2P.Fmx.WinScpConnectionForm,
  FF2P.Presentation.Drives,
  FF2P.Storage.NetworkConnectionsIni,
  FF2P.Windows.NetworkConnections,
  FF2P.Windows.NetworkDrives,
  FF2P.Windows.WinScp,
  FF2P.Windows.PluginHost;

{$R *.fmx}

procedure TNetworkConnectionsForm.Setup(const ALanguage: IUiLanguage;
  const AOpenPath: TNetworkOpenPath;
  const ABeforePluginClose: TNetworkBeforePluginClose);
begin
  FLanguage := ALanguage;
  FOpenPath := AOpenPath;
  FBeforePluginClose := ABeforePluginClose;
  ConnectionsGrid.OnMouseDown := GridMouseDown;
  ConnectionsGrid.OnKeyDown := GridKeyDown;
  ApplyLanguage;
end;

procedure TNetworkConnectionsForm.ApplyLanguage;
begin
  Caption := UiText(FLanguage, 'network.connections', 'Network connections');
  TypeColumn.Header := UiText(FLanguage, 'network.col_type', 'Type');
  ConnectionColumn.Header := UiText(FLanguage, 'network.col_connection', 'Connection');
  AddressColumn.Header := UiText(FLanguage, 'network.col_address', 'Address');
  StateColumn.Header := UiText(FLanguage, 'network.col_state', 'State');
  CreateNetButton.Text := UiText(FLanguage, 'network.create_net',
    'Create network drive');
  CreateFtpButton.Text := UiText(FLanguage, 'network.create_ftp',
    'Create FTP connection');
  EditFtpButton.Text := UiText(FLanguage, 'network.edit_ftp', 'Edit FTP');
  DiskManagementButton.Text := UiText(FLanguage, 'network.disk_management',
    'Disk management');
  ConnectButton.Text := UiText(FLanguage, 'network.connect', 'Connect');
  DisconnectButton.Text := UiText(FLanguage, 'network.disconnect', 'Disconnect');
  DeleteButton.Text := UiText(FLanguage, 'network.delete', 'Delete');
  CancelButton.Text := UiText(FLanguage, 'common.close', 'Close');
end;

procedure TNetworkConnectionsForm.Attach(const ALanguage: IUiLanguage;
  const AStorageFile: string; const AOpenPath: TNetworkOpenPath;
  const ABeforePluginClose: TNetworkBeforePluginClose);
var
  StorageFile, LegacyFile: string;
begin
  StorageFile := AStorageFile;
  if StorageFile = '' then
    StorageFile := TPath.Combine(ExtractFilePath(ParamStr(0)), 'Res\connections.ini');
  LegacyFile := TPath.Combine(ExtractFileDir(StorageFile), 'ftp-sessions.ini');
  if FOwnsModel and Assigned(FModel) then
    FreeAndNil(FModel);
  FTest := TWinScpConnectionTester.Create;
  FModel := TNetworkConnectionsModel.Create(
    TNetworkConnectionsIni.Create(StorageFile, LegacyFile),
    TWindowsMappedDrivePort.Create,
    TWinScpRemotePort.Create(GlobalPluginHost), ALanguage);
  FOwnsModel := True;
  Setup(ALanguage, AOpenPath, ABeforePluginClose);
  FModel.Reload;
  RefreshRows;
  if Length(FRows) = 0 then
    StatusLabel.Text := UiText(FLanguage, 'network.no_connections',
      'No network connections')
  else
    StatusLabel.Text := '';
end;

procedure TNetworkConnectionsForm.AttachModel(const AModel: TNetworkConnectionsModel;
  const ALanguage: IUiLanguage; const AOpenPath: TNetworkOpenPath;
  const ABeforePluginClose: TNetworkBeforePluginClose;
  const ATester: IRemoteConnectionTester);
begin
  if FOwnsModel and Assigned(FModel) and (FModel <> AModel) then
    FreeAndNil(FModel);
  FModel := AModel;
  FOwnsModel := False;
  FTest := ATester;
  Setup(ALanguage, AOpenPath, ABeforePluginClose);
  if Assigned(FModel) then
  begin
    FModel.Reload;
    RefreshRows;
    if Length(FRows) = 0 then
      StatusLabel.Text := UiText(FLanguage, 'network.no_connections',
        'No network connections')
    else
      StatusLabel.Text := '';
  end;
end;

procedure TNetworkConnectionsForm.FormShow(Sender: TObject);
begin
  if not Assigned(FModel) then
    Exit;
  FModel.Reload;
  RefreshRows;
  if Length(FRows) = 0 then
    StatusLabel.Text := UiText(FLanguage, 'network.no_connections',
      'No network connections');
end;

procedure TNetworkConnectionsForm.RefreshRows(const ASelectId: string);
var
  OldRow, Index, RowIndex: Integer;
  SelectedId: string;
  OldRows: TArray<TConnectionRow>;
begin
  if not Assigned(FModel) then
    Exit;
  OldRow := ConnectionsGrid.Row;
  OldRows := FRows;
  SelectedId := ASelectId;
  if (SelectedId = '') and (OldRow >= 0) and (OldRow < Length(OldRows)) then
    SelectedId := OldRows[OldRow].Rec.Id;
  FRows := FModel.Rows;
  ConnectionsGrid.BeginUpdate;
  try
    ConnectionsGrid.RowCount := Length(FRows);
    for Index := 0 to High(FRows) do
    begin
      ConnectionsGrid.Cells[0, Index] := ConnectionTypeText(FRows[Index].Rec);
      ConnectionsGrid.Cells[1, Index] := ConnectionTitle(FRows[Index].Rec);
      ConnectionsGrid.Cells[2, Index] := ConnectionAddressText(FRows[Index].Rec);
      ConnectionsGrid.Cells[3, Index] := ConnectionStateText(FRows[Index].Rec,
        FRows[Index].Connected, FLanguage);
    end;
  finally
    ConnectionsGrid.EndUpdate;
  end;
  RowIndex := -1;
  if SelectedId <> '' then
    for Index := 0 to High(FRows) do
      if SameText(FRows[Index].Rec.Id, SelectedId) then
      begin
        RowIndex := Index;
        Break;
      end;
  if RowIndex < 0 then
  begin
    if Length(FRows) = 0 then
      RowIndex := -1
    else if OldRow >= 0 then
      RowIndex := OldRow
    else
      RowIndex := 0;
    if RowIndex >= Length(FRows) then
      RowIndex := Length(FRows) - 1;
    if RowIndex < 0 then
      RowIndex := 0;
  end;
  if Length(FRows) = 0 then
    ConnectionsGrid.Row := -1
  else
    ConnectionsGrid.Row := RowIndex;
  UpdateButtons;
end;

function TNetworkConnectionsForm.SelectedRow: Integer;
begin
  Result := ConnectionsGrid.Row;
  if (Result < 0) or (Result >= Length(FRows)) then
    Result := -1;
end;

procedure TNetworkConnectionsForm.UpdateButtons;
var
  Row: Integer;
  Valid, Connected: Boolean;
begin
  Row := SelectedRow;
  Valid := Row >= 0;
  Connected := Valid and FRows[Row].Connected;
  ConnectButton.Enabled := Valid and not Connected;
  DisconnectButton.Enabled := Valid and Connected;
  DeleteButton.Enabled := Valid;
  EditFtpButton.Enabled := Valid and (FRows[Row].Rec.Kind = nckFtp);
end;

procedure TNetworkConnectionsForm.SelectConnection(ARow: Integer);
begin
  if (ARow >= 0) and (ARow < Length(FRows)) then
    ConnectionsGrid.Row := ARow;
  UpdateButtons;
end;

procedure TNetworkConnectionsForm.GridMouseDown(Sender: TObject;
  Button: TMouseButton; Shift: TShiftState; X, Y: Single);
var
  Row: Integer;
begin
  if Button <> TMouseButton.mbLeft then
    Exit;
  Row := ConnectionsGrid.RowByPoint(X, Y);
  if (Row >= 0) and (Row < Length(FRows)) then
    ConnectionsGrid.Row := Row;
  UpdateButtons;
end;

procedure TNetworkConnectionsForm.GridKeyDown(Sender: TObject; var Key: Word;
  var KeyChar: WideChar; Shift: TShiftState);
var
  Row: Integer;
begin
  case Key of
    vkUp:
      begin
        Row := ConnectionsGrid.Row;
        if Row > 0 then
          ConnectionsGrid.Row := Row - 1;
        Key := 0;
      end;
    vkDown:
      begin
        Row := ConnectionsGrid.Row;
        if (Row >= 0) and (Row < Length(FRows) - 1) then
          ConnectionsGrid.Row := Row + 1;
        Key := 0;
      end;
    vkHome:
      begin
        if Length(FRows) > 0 then
          ConnectionsGrid.Row := 0;
        Key := 0;
      end;
    vkEnd:
      begin
        if Length(FRows) > 0 then
          ConnectionsGrid.Row := Length(FRows) - 1;
        Key := 0;
      end;
    vkReturn:
      begin
        if ConnectButton.Enabled then
          ConnectClick(nil);
        Key := 0;
      end;
    vkDelete:
      begin
        if DeleteButton.Enabled then
          DeleteClick(nil);
        Key := 0;
      end;
  end;
  KeyChar := #0;
  UpdateButtons;
end;

function TNetworkConnectionsForm.RunFtpTest(const ARecord: TConnectionRecord;
  out AMessage: string): Boolean;
var
  Raw: string;
begin
  Result := False;
  AMessage := '';
  if not Assigned(FTest) then
  begin
    AMessage := UiText(FLanguage, 'network.test_unavailable',
      'Connection test is unavailable');
    Exit;
  end;
  Result := FTest.Test(ARecord, Raw);
  if Result then
    AMessage := UiText(FLanguage, 'network.test_ok', 'Connection established') +
      ': ' + Raw
  else
    AMessage := UiText(FLanguage, 'network.test_failed', 'Connection failed') +
      ': ' + Raw;
end;

function TNetworkConnectionsForm.RunPutty(const ARecord: TConnectionRecord;
  out AMessage: string): Boolean;
var
  ErrorText: string;
begin
  Result := LaunchPuttyConnection(ARecord, ErrorText);
  if Result then
    AMessage := UiText(FLanguage, 'network.putty_started', 'PuTTY started')
  else
    AMessage := ErrorText;
end;

procedure TNetworkConnectionsForm.CreateNetClick(Sender: TObject);
var
  Dialog: TNetworkDriveForm;
begin
  if not Assigned(FModel) then
    Exit;
  Dialog := TNetworkDriveForm.Create(Self);
  try
    Dialog.Attach(FLanguage, FModel.FreeDriveLetters,
      function(const ALocalName, ARemoteName, AUserName, APassword: string;
        out AError: string): Boolean
      begin
        Result := FModel.AddNetwork(ALocalName, ARemoteName, AUserName, APassword, AError);
      end);
    if Dialog.ShowModal = mrOk then
    begin
      RefreshRows;
      if Length(FRows) > 0 then
      begin
        ConnectionsGrid.Row := High(FRows);
        StatusLabel.Text := Format(UiText(FLanguage, 'network.drive_created',
          'Network drive %s added'), [ConnectionTitle(FRows[High(FRows)].Rec)]);
      end;
      UpdateButtons;
    end;
  finally
    Dialog.Free;
  end;
end;

procedure TNetworkConnectionsForm.CreateFtpClick(Sender: TObject);
var
  Dialog: TWinScpConnectionForm;
begin
  if not Assigned(FModel) then
    Exit;
  Dialog := TWinScpConnectionForm.Create(Self);
  try
    Dialog.Attach(FLanguage,
      function(const ARecord: TConnectionRecord; out AError: string): Boolean
      begin
        Result := FModel.AddFtp(ARecord, AError);
      end,
      function(const ARecord: TConnectionRecord; out AMessage: string): Boolean
      begin
        Result := RunFtpTest(ARecord, AMessage);
      end,
      function(const ARecord: TConnectionRecord; out AMessage: string): Boolean
      begin
        Result := RunPutty(ARecord, AMessage);
      end,
      WinScpDefaultProtocol, WinScpDefaultPort);
    if Dialog.ShowModal = mrOk then
    begin
      RefreshRows;
      if Length(FRows) > 0 then
      begin
        ConnectionsGrid.Row := High(FRows);
        StatusLabel.Text := Format(UiText(FLanguage, 'network.ftp_created',
          'FTP connection "%s" saved'),
          [Dialog.RecordResult.Name]);
      end;
      UpdateButtons;
    end;
  finally
    Dialog.Free;
  end;
end;

procedure TNetworkConnectionsForm.EditFtpClick(Sender: TObject);
var
  Row: Integer;
  Rec: TConnectionRecord;
  Dialog: TWinScpConnectionForm;
begin
  Row := SelectedRow;
  if (Row < 0) or not Assigned(FModel) then
  begin
    StatusLabel.Text := UiText(FLanguage, 'network.select_connection',
      'Select a connection');
    Exit;
  end;
  Rec := FRows[Row].Rec;
  if Rec.Kind <> nckFtp then
  begin
    StatusLabel.Text := UiText(FLanguage, 'network.edit_ftp_select',
      'Select an FTP connection to edit');
    Exit;
  end;
  Dialog := TWinScpConnectionForm.Create(Self);
  try
    Dialog.AttachExisting(FLanguage, Rec,
      function(const ARecord: TConnectionRecord; out AError: string): Boolean
      var
        Current: TConnectionRecord;
      begin
        Result := False;
        if not FModel.ValidateFtp(ARecord, AError) then
          Exit;
        if (Row >= 0) and (Row < Length(FRows)) then
        begin
          Current := FRows[Row].Rec;
          if FRows[Row].Connected and (Current.LocalName <> '') and
            Assigned(FBeforePluginClose) then
            FBeforePluginClose(Current.LocalName);
        end;
        Result := FModel.UpdateFtp(ARecord, AError);
      end,
      function(const ARecord: TConnectionRecord; out AMessage: string): Boolean
      begin
        Result := RunFtpTest(ARecord, AMessage);
      end,
      function(const ARecord: TConnectionRecord; out AMessage: string): Boolean
      begin
        Result := RunPutty(ARecord, AMessage);
      end);
    if Dialog.ShowModal = mrOk then
    begin
      RefreshRows(Rec.Id);
      RefreshDriveBars;
      UpdateButtons;
      StatusLabel.Text := Format(UiText(FLanguage, 'network.ftp_updated',
        'FTP connection "%s" updated'), [Dialog.RecordResult.Name]);
    end;
  finally
    Dialog.Free;
  end;
end;

procedure TNetworkConnectionsForm.ConnectClick(Sender: TObject);
var
  Row: Integer;
  Id, MessageText: string;
begin
  Row := SelectedRow;
  if (Row < 0) or not Assigned(FModel) then
  begin
    StatusLabel.Text := UiText(FLanguage, 'network.select_connection',
      'Select a connection');
    Exit;
  end;
  Id := FRows[Row].Rec.Id;
  if FModel.Connect(Row, MessageText) then
  begin
    RefreshRows(Id);
    RefreshDriveBars;
  end;
  StatusLabel.Text := MessageText;
  UpdateButtons;
end;

procedure TNetworkConnectionsForm.DisconnectClick(Sender: TObject);
var
  Row: Integer;
  Rec: TConnectionRecord;
  Id, MessageText: string;
begin
  Row := SelectedRow;
  if (Row < 0) or not Assigned(FModel) then
  begin
    StatusLabel.Text := UiText(FLanguage, 'network.select_connection',
      'Select a connection');
    Exit;
  end;
  Rec := FRows[Row].Rec;
  Id := Rec.Id;
  if (Rec.Kind = nckFtp) and FRows[Row].Connected and
    Assigned(FBeforePluginClose) and (Rec.LocalName <> '') then
    FBeforePluginClose(Rec.LocalName);
  if FModel.Disconnect(Row, MessageText) then
  begin
    RefreshRows(Id);
    RefreshDriveBars;
  end;
  StatusLabel.Text := MessageText;
  UpdateButtons;
end;

procedure TNetworkConnectionsForm.DeleteClick(Sender: TObject);
var
  Row: Integer;
  Rec: TConnectionRecord;
  MessageText: string;
begin
  Row := SelectedRow;
  if (Row < 0) or not Assigned(FModel) then
  begin
    StatusLabel.Text := UiText(FLanguage, 'network.select_connection',
      'Select a connection');
    Exit;
  end;
  Rec := FRows[Row].Rec;
  if (Rec.Kind = nckFtp) and FRows[Row].Connected and
    Assigned(FBeforePluginClose) and (Rec.LocalName <> '') then
    FBeforePluginClose(Rec.LocalName);
  if FModel.Delete(Row, MessageText) then
  begin
    RefreshRows('');
    RefreshDriveBars;
  end;
  StatusLabel.Text := MessageText;
  if Length(FRows) = 0 then
    StatusLabel.Text := UiText(FLanguage, 'network.no_connections',
      'No network connections');
  UpdateButtons;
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
