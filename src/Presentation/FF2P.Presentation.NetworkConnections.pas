unit FF2P.Presentation.NetworkConnections;

interface

uses
  System.SysUtils,
  FF2P.Core.Operations,
  FF2P.Presentation.Language;

type
  TConnectionKind = (nckNet, nckFtp);

  TConnectionRecord = record
    Id: string;
    Kind: TConnectionKind;
    Name: string;
    LocalName: string;
    RemoteName: string;
    Protocol: string;
    Port: Integer;
    UserName: string;
    Password: string;
    HostKey: string;
    SkipHostKeyCheck: Boolean;
    RemotePath: string;
  end;

  TConnectionRow = record
    Rec: TConnectionRecord;
    Connected: Boolean;
  end;

  IMappedDrivePort = interface
    function List: TArray<TConnectionRecord>;
    function UsedDriveLetters: string;
    function Connect(const ARecord: TConnectionRecord): TOperationOutcome;
    function Disconnect(const ARecord: TConnectionRecord): TOperationOutcome;
  end;

  IRemoteConnectionPort = interface
    function IsConnected(const APluginName: string): Boolean;
    function Connect(const ARecord: TConnectionRecord;
      out APluginName: string): TOperationOutcome;
    procedure Disconnect(const APluginName: string);
  end;

  IConnectionStorage = interface
    function Load: TArray<TConnectionRecord>;
    procedure Save(const ARecords: TArray<TConnectionRecord>);
  end;

  IRemoteConnectionTester = interface
    function Test(const ARecord: TConnectionRecord; out AMessage: string): Boolean;
  end;

  TNetworkConnectionsModel = class
  private
    FLanguage: IUiLanguage;
    FStorage: IConnectionStorage;
    FDrives: IMappedDrivePort;
    FRemote: IRemoteConnectionPort;
    FRecords: TArray<TConnectionRecord>;
    procedure SaveRecords;
    function FindIndex(const AId: string): Integer;
    function IsRecordConnected(const ARecord: TConnectionRecord): Boolean;
    function NormalizeLocalName(const AValue: string; out ALocalName: string): Boolean;
    function PrepareFtp(const ARecord: TConnectionRecord; AExcludeIndex: Integer;
      out ARec: TConnectionRecord; out AError: string): Boolean;
  public
    constructor Create(const AStorage: IConnectionStorage;
      const AMapped: IMappedDrivePort; const ARemote: IRemoteConnectionPort;
      const ALanguage: IUiLanguage = nil);
    procedure Reload;
    function Rows: TArray<TConnectionRow>;
    function RowCount: Integer;
    function FreeDriveLetters: TArray<string>;
    function AddNetwork(const ALocalName, ARemoteName, AUserName, APassword: string;
      out AError: string): Boolean;
    function AddFtp(const ARecord: TConnectionRecord; out AError: string): Boolean;
    function ValidateFtp(const ARecord: TConnectionRecord; out AError: string): Boolean;
    function UpdateFtp(const ARecord: TConnectionRecord; out AError: string): Boolean;
    function Connect(ARow: Integer; out AMessage: string): Boolean;
    function Disconnect(ARow: Integer; out AMessage: string): Boolean;
    function Delete(ARow: Integer; out AMessage: string): Boolean;
    function OpenPath(ARow: Integer): string;
  end;

function ValidSftpTrust(const ARecord: TConnectionRecord): Boolean;
function ConnectionTypeText(const ARecord: TConnectionRecord): string;
function ConnectionTitle(const ARecord: TConnectionRecord): string;
function ConnectionAddressText(const ARecord: TConnectionRecord): string;
function ConnectionStateText(const ARecord: TConnectionRecord; AConnected: Boolean;
  const ALanguage: IUiLanguage): string;

implementation

function ValidSftpTrust(const ARecord: TConnectionRecord): Boolean;
var
  Fingerprint: string;
begin
  if not SameText(ARecord.Protocol.Trim, 'SFTP') or ARecord.SkipHostKeyCheck then
    Exit(True);
  Fingerprint := ARecord.HostKey.Trim;
  Result := (Fingerprint <> '') and not Fingerprint.Contains('*') and
    not Fingerprint.Contains(';') and not Fingerprint.Contains('"') and
    not Fingerprint.Contains(#10) and not Fingerprint.Contains(#13) and
    not SameText(Fingerprint, 'acceptnew');
end;

function ConnectionTypeText(const ARecord: TConnectionRecord): string;
begin
  if ARecord.Kind = nckNet then
    Result := 'Net'
  else
    Result := 'FTP';
end;

function ConnectionTitle(const ARecord: TConnectionRecord): string;
begin
  if ARecord.Kind = nckNet then
    Result := ARecord.LocalName
  else
    Result := ARecord.Name;
end;

function ConnectionAddressText(const ARecord: TConnectionRecord): string;
var
  Protocol: string;
begin
  if ARecord.Kind = nckNet then
    Exit(ARecord.RemoteName);
  Protocol := ARecord.Protocol;
  if Protocol = '' then
    Protocol := 'SFTP';
  Result := Protocol + '://';
  if ARecord.UserName <> '' then
    Result := Result + ARecord.UserName + '@';
  Result := Result + ARecord.RemoteName;
  if ARecord.Port > 0 then
    Result := Result + ':' + IntToStr(ARecord.Port);
  if ARecord.RemotePath.Trim <> '' then
    Result := Result + ' ' + ARecord.RemotePath.Trim;
end;

function ConnectionStateText(const ARecord: TConnectionRecord; AConnected: Boolean;
  const ALanguage: IUiLanguage): string;
begin
  if AConnected then
    Result := UiText(ALanguage, 'network.state_connected', 'Connected')
  else
    Result := UiText(ALanguage, 'network.state_disconnected', 'Disconnected');
end;

function TNetworkConnectionsModel.NormalizeLocalName(const AValue: string;
  out ALocalName: string): Boolean;
var
  Text: string;
begin
  ALocalName := '';
  Text := UpperCase(AValue.Trim);
  if (Length(Text) = 1) and (Text[1] >= 'A') and (Text[1] <= 'Z') then
    Text := Text + ':';
  if (Length(Text) <> 2) or (Text[1] < 'A') or (Text[1] > 'Z') or
    (Text[2] <> ':') then
    Exit(False);
  ALocalName := Text;
  Result := True;
end;

constructor TNetworkConnectionsModel.Create(const AStorage: IConnectionStorage;
  const AMapped: IMappedDrivePort; const ARemote: IRemoteConnectionPort;
  const ALanguage: IUiLanguage);
begin
  inherited Create;
  FStorage := AStorage;
  FDrives := AMapped;
  FRemote := ARemote;
  FLanguage := ALanguage;
end;

procedure TNetworkConnectionsModel.SaveRecords;
begin
  if Assigned(FStorage) then
    FStorage.Save(FRecords);
end;

function TNetworkConnectionsModel.FindIndex(const AId: string): Integer;
var
  Index: Integer;
begin
  for Index := 0 to High(FRecords) do
    if SameText(FRecords[Index].Id, AId) then
      Exit(Index);
  Result := -1;
end;

procedure TNetworkConnectionsModel.Reload;
var
  Mapped: TArray<TConnectionRecord>;
  Loaded: TArray<TConnectionRecord>;
  Index, RecordIndex: Integer;
  Found, Changed: Boolean;
begin
  Loaded := nil;
  if Assigned(FStorage) then
    Loaded := FStorage.Load;
  FRecords := nil;
  for Index := 0 to High(Loaded) do
    if Loaded[Index].Kind = nckNet then
    begin
      if Loaded[Index].Id = '' then
        Loaded[Index].Id := 'net:' + UpperCase(Loaded[Index].LocalName);
      if Loaded[Index].LocalName <> '' then
        FRecords := FRecords + [Loaded[Index]];
    end
    else
    begin
      if Loaded[Index].Id = '' then
        Loaded[Index].Id := 'ftp:' + LowerCase(Loaded[Index].Name);
      FRecords := FRecords + [Loaded[Index]];
    end;
  if not Assigned(FDrives) then
    Exit;
  Mapped := FDrives.List;
  Changed := False;
  for Index := 0 to High(Mapped) do
  begin
    if Mapped[Index].LocalName = '' then
      Continue;
    Found := False;
    for RecordIndex := 0 to High(FRecords) do
      if (FRecords[RecordIndex].Kind = nckNet) and
        SameText(FRecords[RecordIndex].LocalName, Mapped[Index].LocalName) then
      begin
        Found := True;
        if (not SameText(FRecords[RecordIndex].RemoteName, Mapped[Index].RemoteName)) and
          (Mapped[Index].RemoteName <> '') then
        begin
          FRecords[RecordIndex].RemoteName := Mapped[Index].RemoteName;
          Changed := True;
        end;
        Break;
      end;
    if not Found then
    begin
      FRecords := FRecords + [Mapped[Index]];
      Changed := True;
    end;
  end;
  if Changed then
    SaveRecords;
end;

function TNetworkConnectionsModel.IsRecordConnected(const ARecord: TConnectionRecord): Boolean;
var
  Mapped: TArray<TConnectionRecord>;
  Index: Integer;
begin
  if ARecord.Kind = nckNet then
  begin
    Result := False;
    if not Assigned(FDrives) then
      Exit;
    Mapped := FDrives.List;
    for Index := 0 to High(Mapped) do
      if SameText(Mapped[Index].LocalName, ARecord.LocalName) then
        Exit(True);
  end
  else
    Result := Assigned(FRemote) and (ARecord.LocalName <> '') and
      FRemote.IsConnected(ARecord.LocalName);
end;

function TNetworkConnectionsModel.Rows: TArray<TConnectionRow>;
var
  Index: Integer;
begin
  SetLength(Result, Length(FRecords));
  for Index := 0 to High(FRecords) do
  begin
    Result[Index].Rec := FRecords[Index];
    Result[Index].Connected := IsRecordConnected(FRecords[Index]);
  end;
end;

function TNetworkConnectionsModel.RowCount: Integer;
begin
  Result := Length(FRecords);
end;

function TNetworkConnectionsModel.FreeDriveLetters: TArray<string>;
var
  Used: string;
  Index, RecordIndex: Integer;
  Letter: Char;
begin
  Result := nil;
  Used := 'AB';
  if Assigned(FDrives) then
    Used := Used + UpperCase(FDrives.UsedDriveLetters);
  for Letter := 'Z' downto 'D' do
  begin
    if Pos(Letter, Used) > 0 then
      Continue;
    for RecordIndex := 0 to High(FRecords) do
      if (FRecords[RecordIndex].Kind = nckNet) and
        (Length(FRecords[RecordIndex].LocalName) >= 1) and
        (FRecords[RecordIndex].LocalName[1] = Letter) then
      begin
        Used := Used + Letter;
        Break;
      end;
    if Pos(Letter, Used) = 0 then
      Result := Result + [Letter + ':'];
  end;
  if Length(Result) = 0 then
    for Index := 0 to 25 do
      Result := Result + [Char(Ord('A') + Index) + ':'];
end;

function TNetworkConnectionsModel.AddNetwork(const ALocalName, ARemoteName,
  AUserName, APassword: string; out AError: string): Boolean;
var
  LocalName, RemoteName: string;
  Rec: TConnectionRecord;
  Existing: TConnectionRecord;
begin
  Result := False;
  AError := '';
  if not NormalizeLocalName(ALocalName, LocalName) then
  begin
    AError := UiText(FLanguage, 'network.drive_letter_invalid',
      'Enter a drive letter from A to Z, for example H:');
    Exit;
  end;
  RemoteName := ARemoteName.Trim;
  if RemoteName = '' then
  begin
    AError := UiText(FLanguage, 'network.remote_required',
      'Enter a network path, for example \\server\share');
    Exit;
  end;
  for Existing in FRecords do
    if (Existing.Kind = nckNet) and SameText(Existing.LocalName, LocalName) then
    begin
      AError := Format(UiText(FLanguage, 'network.drive_exists',
        'Drive %s is already in the connection list'), [LocalName]);
      Exit;
    end;
  Rec := Default(TConnectionRecord);
  Rec.Id := 'net:' + UpperCase(LocalName);
  Rec.Kind := nckNet;
  Rec.Name := LocalName;
  Rec.LocalName := LocalName;
  Rec.RemoteName := RemoteName;
  Rec.UserName := AUserName;
  Rec.Password := APassword;
  FRecords := FRecords + [Rec];
  SaveRecords;
  Result := True;
end;

function TNetworkConnectionsModel.PrepareFtp(const ARecord: TConnectionRecord;
  AExcludeIndex: Integer; out ARec: TConnectionRecord;
  out AError: string): Boolean;
var
  Index: Integer;
  Protocol: string;
begin
  Result := False;
  AError := '';
  ARec := ARecord;
  ARec.Kind := nckFtp;
  ARec.Name := ARec.Name.Trim;
  ARec.RemoteName := ARec.RemoteName.Trim;
  ARec.UserName := ARec.UserName.Trim;
  ARec.RemotePath := ARec.RemotePath.Trim;
  Protocol := UpperCase(ARec.Protocol.Trim);
  if Protocol = '' then
    Protocol := 'SFTP';
  if (Protocol <> 'SFTP') and (Protocol <> 'FTP') and (Protocol <> 'FTPS') then
  begin
    AError := Format(UiText(FLanguage, 'network.protocol_invalid',
      'Unknown protocol: %s'), [ARec.Protocol]);
    Exit;
  end;
  ARec.Protocol := Protocol;
  ARec.HostKey := ARec.HostKey.Trim;
  if Protocol <> 'SFTP' then
  begin
    ARec.HostKey := '';
    ARec.SkipHostKeyCheck := False;
  end;
  if ARec.RemoteName = '' then
  begin
    AError := UiText(FLanguage, 'network.host_required', 'Host name is required');
    Exit;
  end;
  if ARec.Name = '' then
    ARec.Name := Protocol + ' ' + ARec.RemoteName;
  if ARec.Port <= 0 then
    if Protocol = 'SFTP' then
      ARec.Port := 22
    else
      ARec.Port := 21;
  for Index := 0 to High(FRecords) do
    if (Index <> AExcludeIndex) and (FRecords[Index].Kind = nckFtp) and
      SameText(FRecords[Index].Name, ARec.Name) then
    begin
      AError := Format(UiText(FLanguage, 'network.name_exists',
        'A connection named "%s" already exists'), [ARec.Name]);
      Exit;
    end;
  Result := True;
end;

function TNetworkConnectionsModel.AddFtp(const ARecord: TConnectionRecord;
  out AError: string): Boolean;
var
  Rec: TConnectionRecord;
begin
  Result := False;
  AError := '';
  if not PrepareFtp(ARecord, -1, Rec, AError) then
    Exit;
  Rec.Id := 'ftp:' + LowerCase(Rec.Name);
  Rec.LocalName := '';
  FRecords := FRecords + [Rec];
  SaveRecords;
  Result := True;
end;

function TNetworkConnectionsModel.ValidateFtp(const ARecord: TConnectionRecord;
  out AError: string): Boolean;
var
  Index: Integer;
  Rec: TConnectionRecord;
begin
  Result := False;
  AError := '';
  Index := FindIndex(ARecord.Id);
  if (Index < 0) or (FRecords[Index].Kind <> nckFtp) then
  begin
    AError := UiText(FLanguage, 'network.select_connection', 'Select a connection');
    Exit;
  end;
  Result := PrepareFtp(ARecord, Index, Rec, AError);
end;

function TNetworkConnectionsModel.UpdateFtp(const ARecord: TConnectionRecord;
  out AError: string): Boolean;
var
  Index: Integer;
  Rec: TConnectionRecord;
  OldLocalName: string;
begin
  Result := False;
  AError := '';
  Index := FindIndex(ARecord.Id);
  if (Index < 0) or (FRecords[Index].Kind <> nckFtp) then
  begin
    AError := UiText(FLanguage, 'network.select_connection', 'Select a connection');
    Exit;
  end;
  if not PrepareFtp(ARecord, Index, Rec, AError) then
    Exit;
  OldLocalName := FRecords[Index].LocalName;
  if OldLocalName <> '' then
  begin
    if Assigned(FRemote) and FRemote.IsConnected(OldLocalName) then
      FRemote.Disconnect(OldLocalName);
    Rec.LocalName := '';
  end;
  Rec.Id := FRecords[Index].Id;
  FRecords[Index] := Rec;
  SaveRecords;
  Result := True;
end;

function TNetworkConnectionsModel.Connect(ARow: Integer;
  out AMessage: string): Boolean;
var
  Rec: TConnectionRecord;
  PluginName: string;
  Outcome: TOperationOutcome;
begin
  Result := False;
  AMessage := '';
  if (ARow < 0) or (ARow >= Length(FRecords)) then
  begin
    AMessage := UiText(FLanguage, 'network.select_connection', 'Select a connection');
    Exit;
  end;
  Rec := FRecords[ARow];
  if IsRecordConnected(Rec) then
  begin
    AMessage := Format(UiText(FLanguage, 'network.already_connected',
      'Already connected: %s'), [ConnectionTitle(Rec)]);
    Exit(True);
  end;
  if Rec.Kind = nckNet then
    Outcome := FDrives.Connect(Rec)
  else
  begin
    if not ValidSftpTrust(Rec) then
    begin
      AMessage := UiText(FLanguage, 'network.sftp_key_required',
        'Enter the SFTP host key fingerprint or explicitly disable verification.');
      Exit;
    end;
    PluginName := '';
    Outcome := FRemote.Connect(Rec, PluginName);
  end;
  if Outcome.Status <> osSucceeded then
  begin
    AMessage := Outcome.MessageText;
    if AMessage = '' then
      AMessage := UiText(FLanguage, 'network.connect_failed', 'Connection failed');
    Exit;
  end;
  if Rec.Kind = nckFtp then
  begin
    FRecords[ARow].LocalName := PluginName;
    SaveRecords;
  end;
  Reload;
  AMessage := Format(UiText(FLanguage, 'network.connected_status', 'Connected: %s'),
    [ConnectionTitle(FRecords[ARow])]);
  Result := True;
end;

function TNetworkConnectionsModel.Disconnect(ARow: Integer;
  out AMessage: string): Boolean;
var
  Rec: TConnectionRecord;
  Outcome: TOperationOutcome;
begin
  Result := False;
  AMessage := '';
  if (ARow < 0) or (ARow >= Length(FRecords)) then
  begin
    AMessage := UiText(FLanguage, 'network.select_connection', 'Select a connection');
    Exit;
  end;
  Rec := FRecords[ARow];
  if Rec.Kind = nckNet then
  begin
    if IsRecordConnected(Rec) then
    begin
      Outcome := FDrives.Disconnect(Rec);
      if Outcome.Status <> osSucceeded then
      begin
        AMessage := Outcome.MessageText;
        Exit;
      end;
    end;
    Reload;
  end
  else
  begin
    if Rec.LocalName <> '' then
    begin
      FRemote.Disconnect(Rec.LocalName);
      FRecords[ARow].LocalName := '';
      SaveRecords;
    end;
  end;
  AMessage := Format(UiText(FLanguage, 'network.disconnected_status',
    'Disconnected: %s'), [ConnectionTitle(Rec)]);
  Result := True;
end;

function TNetworkConnectionsModel.Delete(ARow: Integer;
  out AMessage: string): Boolean;
var
  Rec: TConnectionRecord;
  Index: Integer;
begin
  Result := False;
  AMessage := '';
  if (ARow < 0) or (ARow >= Length(FRecords)) then
  begin
    AMessage := UiText(FLanguage, 'network.select_connection', 'Select a connection');
    Exit;
  end;
  Rec := FRecords[ARow];
  if IsRecordConnected(Rec) then
  begin
    if not Disconnect(ARow, AMessage) then
      Exit;
  end;
  for Index := ARow to High(FRecords) - 1 do
    FRecords[Index] := FRecords[Index + 1];
  SetLength(FRecords, Length(FRecords) - 1);
  SaveRecords;
  AMessage := Format(UiText(FLanguage, 'network.deleted_status', 'Deleted: %s'),
    [ConnectionTitle(Rec)]);
  Result := True;
end;

function TNetworkConnectionsModel.OpenPath(ARow: Integer): string;
var
  Rec: TConnectionRecord;
  Remote: string;
begin
  Result := '';
  if (ARow < 0) or (ARow >= Length(FRecords)) then
    Exit;
  Rec := FRecords[ARow];
  if not IsRecordConnected(Rec) then
    Exit;
  if Rec.Kind = nckNet then
  begin
    if Rec.LocalName <> '' then
      Result := IncludeTrailingPathDelimiter(Rec.LocalName);
  end
  else
  begin
    Remote := Rec.RemotePath.Trim.Replace('/', '\');
    if (Remote = '') or (Remote[1] <> '\') then
      Remote := '\' + Remote;
    Result := 'wfx:' + Rec.LocalName + Remote;
  end;
end;

end.
