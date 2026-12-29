unit FF2P.Smoke.DriveCases;

interface

procedure RunDriveSmoke;

implementation

uses
  System.SysUtils,
  System.IOUtils,
  FF2P.Core.FilePorts,
  FF2P.Core.Operations,
  FF2P.Presentation.Drives,
  FF2P.Presentation.DriveList,
  FF2P.Presentation.MenuShortcuts,
  FF2P.Presentation.NetworkConnections,
  FF2P.Presentation.Skin,
  FF2P.Storage.NetworkConnectionsIni,
  FF2P.Smoke.Temp;

procedure Check(const ACondition: Boolean; const AMessage: string);
begin
  if not ACondition then
    raise Exception.Create('FAIL: ' + AMessage);
end;

procedure CheckDriveLabels;
begin
  Check(DriveTitle('C:\', False) = 'C:', 'drive root keeps only the letter and colon');
  Check(DriveTitle('D:\', True) = 'D: (net)', 'network drive adds the network marker');
  Check(DriveTitle('\\server\share\', False) = '\\server\share',
    'UNC root drops the trailing backslash');
  Check(DriveTitle('E:', False) = 'E:', 'a caption without a trailing backslash is unchanged');
  Check((DriveButtonWidth(40, 4, 2) = 52) and (DriveButtonWidth(0, 4, 2) = 12),
    'button width adds the label padding and control margin on both sides');
  Check(DriveButtonsSpan([52, 12, 40]) = 104, 'span sums individual dynamic widths');
  Check(DrivePathMatches('C:\', 'C:\Users\Ann') and
    DrivePathMatches('D:\', 'd:\work\file.txt') and
    DrivePathMatches('\\server\share\', '\\server\share\docs\a.html') and
    DrivePathMatches('C:\', 'C:\archive.zip\readme.txt') and
    not DrivePathMatches('C:\', 'D:\work') and
    not DrivePathMatches('C:\', '') and
    not DrivePathMatches('\\', '\\server\share\docs'),
    'the panel drive matches only its own root, including UNC shares and archive paths');
  Writeln('Drive Label Tests Found: 7; Passed: 7');
end;

type
  TMappedDriveFixture = class(TInterfacedObject, IMappedDrivePort)
  public
    Mapped: TArray<TConnectionRecord>;
    UsedLetters: string;
    ConnectCalls, DisconnectCalls: Integer;
    FailConnect, FailDisconnect: Boolean;
    function List: TArray<TConnectionRecord>;
    function UsedDriveLetters: string;
    function Connect(const ARecord: TConnectionRecord): TOperationOutcome;
    function Disconnect(const ARecord: TConnectionRecord): TOperationOutcome;
  end;

  TRemoteConnectionFixture = class(TInterfacedObject, IRemoteConnectionPort)
  public
    Plugins: TArray<string>;
    ConnectCalls, DisconnectCalls: Integer;
    FailConnect: Boolean;
    function IsConnected(const APluginName: string): Boolean;
    function Connect(const ARecord: TConnectionRecord;
      out APluginName: string): TOperationOutcome;
    procedure Disconnect(const APluginName: string);
  end;

  TDriveVolumeFixture = class(TInterfacedObject, IVolumeReader)
  public
    Volumes: TArray<TVolumeInfo>;
    function ListVolumes(out AVolumes: TArray<TVolumeInfo>): TOperationOutcome;
  end;

  TDriveBarViewFixture = class(TInterfacedObject, IDriveBarView)
  public
    Items: TArray<TDriveItem>;
    Shown: Integer;
    SelectedPath, Status: string;
    procedure ShowDrives(const AItems: TArray<TDriveItem>);
    procedure ShowSelectedDrive(const APath: string);
    procedure ShowDriveStatus(const AMessage: string);
  end;

function TDriveVolumeFixture.ListVolumes(
  out AVolumes: TArray<TVolumeInfo>): TOperationOutcome;
begin
  AVolumes := Volumes;
  Result := TOperationOutcome.Create(osSucceeded);
end;

procedure TDriveBarViewFixture.ShowDrives(const AItems: TArray<TDriveItem>);
begin
  Items := AItems;
  Inc(Shown);
end;

procedure TDriveBarViewFixture.ShowSelectedDrive(const APath: string);
begin
  SelectedPath := APath;
end;

procedure TDriveBarViewFixture.ShowDriveStatus(const AMessage: string);
begin
  Status := AMessage;
end;

function TMappedDriveFixture.List: TArray<TConnectionRecord>;
begin
  Result := Mapped;
end;

function TMappedDriveFixture.UsedDriveLetters: string;
begin
  Result := UsedLetters;
end;

function TMappedDriveFixture.Connect(
  const ARecord: TConnectionRecord): TOperationOutcome;
begin
  Inc(ConnectCalls);
  if FailConnect then
    Exit(TOperationOutcome.Create(osFailed, 'Network path not found'));
  Mapped := Mapped + [ARecord];
  Result := TOperationOutcome.Create(osSucceeded);
end;

function TMappedDriveFixture.Disconnect(
  const ARecord: TConnectionRecord): TOperationOutcome;
var
  Index, Target: Integer;
begin
  Inc(DisconnectCalls);
  if FailDisconnect then
    Exit(TOperationOutcome.Create(osFailed, 'Disconnect failed'));
  Target := -1;
  for Index := 0 to High(Mapped) do
    if SameText(Mapped[Index].LocalName, ARecord.LocalName) then
    begin
      Target := Index;
      Break;
    end;
  if Target >= 0 then
  begin
    for Index := Target to High(Mapped) - 1 do
      Mapped[Index] := Mapped[Index + 1];
    SetLength(Mapped, Length(Mapped) - 1);
  end;
  Result := TOperationOutcome.Create(osSucceeded);
end;

function TRemoteConnectionFixture.IsConnected(const APluginName: string): Boolean;
var
  Index: Integer;
begin
  for Index := 0 to High(Plugins) do
    if SameText(Plugins[Index], APluginName) then
      Exit(True);
  Result := False;
end;

function TRemoteConnectionFixture.Connect(const ARecord: TConnectionRecord;
  out APluginName: string): TOperationOutcome;
begin
  Inc(ConnectCalls);
  APluginName := '';
  if FailConnect then
    Exit(TOperationOutcome.Create(osFailed, 'FTP connection refused'));
  APluginName := ARecord.Name;
  Plugins := Plugins + [APluginName];
  Result := TOperationOutcome.Create(osSucceeded);
end;

procedure TRemoteConnectionFixture.Disconnect(const APluginName: string);
var
  Index, Target: Integer;
begin
  Inc(DisconnectCalls);
  Target := -1;
  for Index := 0 to High(Plugins) do
    if SameText(Plugins[Index], APluginName) then
    begin
      Target := Index;
      Break;
    end;
  if Target >= 0 then
  begin
    for Index := Target to High(Plugins) - 1 do
      Plugins[Index] := Plugins[Index + 1];
    SetLength(Plugins, Length(Plugins) - 1);
  end;
end;

procedure CheckNetworkConnections;
var
  Root, FileName: string;
  Storage: TNetworkConnectionsIni;
  Mapped: TMappedDriveFixture;
  Remote: TRemoteConnectionFixture;
  Model: TNetworkConnectionsModel;
  Rows: TArray<TConnectionRow>;
  Rec: TConnectionRecord;
  ErrorText: string;
  Index: Integer;
  Text: string;
  HasG, HasH: Boolean;
begin
  Root := CreateSmokeRoot('NetworkConnections');
  try
    FileName := TPath.Combine(Root, 'connections.ini');
    Mapped := TMappedDriveFixture.Create;
    Mapped.UsedLetters := 'CDEFH';
    Rec := Default(TConnectionRecord);
    Rec.Id := 'net:H:';
    Rec.Kind := nckNet;
    Rec.Name := 'H:';
    Rec.LocalName := 'H:';
    Rec.RemoteName := '\\192.168.50.117\HGST';
    Mapped.Mapped := [Rec];
    Remote := TRemoteConnectionFixture.Create;
    Storage := TNetworkConnectionsIni.Create(FileName);
    Model := TNetworkConnectionsModel.Create(Storage, Mapped, Remote);
    try
      Model.Reload;
      Rows := Model.Rows;
      Check((Length(Rows) = 1) and (Rows[0].Rec.Kind = nckNet) and
        Rows[0].Connected and (ConnectionTypeText(Rows[0].Rec) = 'Net') and
        (ConnectionTitle(Rows[0].Rec) = 'H:') and
        (ConnectionAddressText(Rows[0].Rec) = '\\192.168.50.117\HGST') and
        (ConnectionStateText(Rows[0].Rec, True, nil) = 'Connected'),
        'an existing mapped drive is imported into the Net row and reported as connected');
      Check(not Model.AddNetwork('1:', '\\srv\share', '', '', ErrorText) and
        (ErrorText <> '') and not Model.AddNetwork('G:', '', '', '', ErrorText) and
        (ErrorText <> ''),
        'a network drive requires a valid letter and a remote path');
      Check(Model.AddNetwork('g', '\\srv\share', 'user', 'pw', ErrorText) and
        (ErrorText = '') and (Model.RowCount = 2) and
        not Model.AddNetwork('G:', '\\other\share', '', '', ErrorText) and
        (Pos('G:', ErrorText) > 0),
        'a network drive record is added with a normalized letter and duplicates are rejected');
      Rows := Model.Rows;
      Check((Rows[1].Rec.LocalName = 'G:') and
        (Rows[1].Rec.RemoteName = '\\srv\share') and not Rows[1].Connected,
        'a newly created network drive stays disconnected until Connect is pressed');
      HasG := False;
      HasH := False;
      for Index := 0 to High(Model.FreeDriveLetters) do
      begin
        if Model.FreeDriveLetters[Index] = 'G:' then
          HasG := True;
        if Model.FreeDriveLetters[Index] = 'H:' then
          HasH := True;
      end;
      Check(not HasG and not HasH and (Length(Model.FreeDriveLetters) > 0),
        'free drive letters exclude used letters and both mapped and saved network drives');
      Rec := Default(TConnectionRecord);
      Rec.Kind := nckFtp;
      Rec.Name := 'No host';
      Check(not Model.AddFtp(Rec, ErrorText) and (ErrorText <> ''),
        'an FTP record requires a host');
      Rec := Default(TConnectionRecord);
      Rec.Kind := nckFtp;
      Rec.Name := 'Office SFTP';
      Rec.RemoteName := 'files.local';
      Rec.Protocol := 'sftp';
      Check(not ValidSftpTrust(Rec), 'SFTP verification starts enabled');
      Rec.HostKey := '*';
      Check(not ValidSftpTrust(Rec), 'a wildcard cannot bypass the explicit skip option');
      Rec.HostKey := 'ssh-ed25519 255 SHA256:example';
      Rec.UserName := 'anna';
      Rec.Password := 's3cret';
      Rec.RemotePath := '/pub';
      Check(Model.AddFtp(Rec, ErrorText) and (Model.RowCount = 3) and
        not Model.AddFtp(Rec, ErrorText) and (Pos('Office SFTP', ErrorText) > 0),
        'an FTP record is added and duplicate connection names are rejected');
      Rows := Model.Rows;
      Check((Rows[2].Rec.Kind = nckFtp) and (Rows[2].Rec.Port = 22) and
        (ConnectionTypeText(Rows[2].Rec) = 'FTP') and
        (ConnectionTitle(Rows[2].Rec) = 'Office SFTP') and
        (ConnectionAddressText(Rows[2].Rec) = 'SFTP://anna@files.local:22 /pub') and
        not Rows[2].Connected,
        'an FTP row shows its name, protocol address and disconnected state');
      Text := TFile.ReadAllText(FileName, TEncoding.UTF8);
      Check((Pos('Office SFTP', Text) > 0) and (Pos('s3cret', Text) = 0),
        'the saved connections file keeps the FTP record but does not expose the password');
      Rec := Default(TConnectionRecord);
      Rec.Kind := nckFtp;
      Rec.RemoteName := 'ftp.local';
      Rec.Protocol := 'FTP';
      Check(Model.AddFtp(Rec, ErrorText) and (Model.RowCount = 4) and
        (Model.Rows[3].Rec.Name = 'FTP ftp.local') and
        (Model.Rows[3].Rec.Port = 21),
        'a blank FTP name falls back to protocol and host and FTP defaults to port 21');
      Rec := Model.Rows[3].Rec;
      Rec.Name := 'Office SFTP';
      Check(not Model.ValidateFtp(Rec, ErrorText) and (Pos('Office SFTP', ErrorText) > 0) and
        not Model.UpdateFtp(Rec, ErrorText) and (Model.Rows[3].Rec.Name = 'FTP ftp.local'),
        'editing an FTP record rejects a duplicate name without changing the record');
      Rec := Model.Rows[3].Rec;
      Rec.Name := 'Home FTP';
      Rec.RemoteName := 'home.local';
      Rec.Protocol := 'FTPS';
      Rec.Port := 990;
      Rec.UserName := 'bob';
      Rec.Password := 'newpw';
      Rec.RemotePath := '/home';
      Check(Model.ValidateFtp(Rec, ErrorText) and Model.UpdateFtp(Rec, ErrorText) and
        (Model.RowCount = 4) and (Model.Rows[3].Rec.Name = 'Home FTP') and
        (Model.Rows[3].Rec.Protocol = 'FTPS') and (Model.Rows[3].Rec.Port = 990) and
        (Model.Rows[3].Rec.Password = 'newpw') and
        (Model.Rows[3].Rec.RemoteName = 'home.local') and not Model.Rows[3].Connected,
        'editing an FTP record updates its name, host, protocol, port and credentials in place');
      Check(Model.Connect(1, ErrorText) and (Mapped.ConnectCalls = 1) and
        (Pos('G:', ErrorText) > 0),
        'Connect maps the selected network drive from its saved information');
      Rows := Model.Rows;
      Check(Rows[1].Connected and Model.Connect(1, ErrorText) and
        (Mapped.ConnectCalls = 1) and (Pos('Already connected', ErrorText) > 0),
        'connecting an already connected network drive does not map it twice');
      Check(Model.Disconnect(1, ErrorText) and (Mapped.DisconnectCalls = 1) and
        (Model.RowCount = 4) and not Model.Rows[1].Connected,
        'Disconnect unmaps the drive but keeps its record in the table');
      Check(Model.Connect(2, ErrorText) and Remote.IsConnected('Office SFTP') and
        (Model.Rows[2].Connected) and
        (Model.OpenPath(2) = 'wfx:Office SFTP\pub'),
        'Connect registers the FTP connection from its row and exposes its drive path');
      Model.Reload;
      Rows := Model.Rows;
      Check(Rows[2].Connected and (Rows[2].Rec.Password = 's3cret') and
        (Rows[2].Rec.LocalName = 'Office SFTP'),
        'reloading keeps FTP connected state, plugin name and protected password');
      Check(Model.Disconnect(2, ErrorText) and (Remote.DisconnectCalls = 1) and
        (Model.RowCount = 4) and not Model.Rows[2].Connected and
        not Remote.IsConnected('Office SFTP'),
        'Disconnect removes the FTP plugin from the drive list but keeps its record');
      Check(Model.Connect(2, ErrorText) and Remote.IsConnected('Office SFTP') and
        (Remote.ConnectCalls = 2),
        'an FTP record can be reconnected after Disconnect');
      Rec := Model.Rows[2].Rec;
      Rec.Name := 'Office SFTP New';
      Rec.RemoteName := 'new.files.local';
      Rec.UserName := 'olga';
      Rec.Password := 'newsecret';
      Rec.SkipHostKeyCheck := True;
      Check(Model.ValidateFtp(Rec, ErrorText) and Model.UpdateFtp(Rec, ErrorText) and
        (Remote.DisconnectCalls = 2) and not Remote.IsConnected('Office SFTP') and
        not Remote.IsConnected('Office SFTP New') and (Model.RowCount = 4) and
        not Model.Rows[2].Connected and (Model.Rows[2].Rec.Name = 'Office SFTP New') and
        (Model.Rows[2].Rec.Password = 'newsecret'),
        'updating a connected FTP record disconnects its old plugin and saves the new settings');
      Check(Storage.Load[2].SkipHostKeyCheck and
        (Storage.Load[2].HostKey = 'ssh-ed25519 255 SHA256:example'),
        'SFTP fingerprint and explicit exception survive profile reload');
      Check(Model.Connect(2, ErrorText) and Remote.IsConnected('Office SFTP New') and
        (Model.Rows[2].Connected),
        'the edited FTP record connects with its new settings');
      Check(Model.Delete(2, ErrorText) and (Remote.DisconnectCalls = 3) and
        (Model.RowCount = 3) and not Remote.IsConnected('Office SFTP New'),
        'Delete unmounts the edited connected FTP record and removes it from the table');
      Remote.FailConnect := True;
      Check(not Model.Connect(2, ErrorText) and
        (ErrorText = 'FTP connection refused') and (Model.RowCount = 3) and
        not Model.Rows[2].Connected,
        'a failed FTP connect reports the error and keeps the record disconnected');
      Remote.FailConnect := False;
      Model.Connect(1, ErrorText);
      Mapped.FailDisconnect := True;
      Check(not Model.Delete(1, ErrorText) and
        (ErrorText = 'Disconnect failed') and (Model.RowCount = 3),
        'Delete keeps a network drive record when unmounting fails');
      Mapped.FailDisconnect := False;
      Check(Model.Delete(1, ErrorText) and (Model.RowCount = 2),
        'Delete unmounts and removes a connected network drive record');
    finally
      Model.Free;
    end;
    Storage := TNetworkConnectionsIni.Create(FileName);
    Model := TNetworkConnectionsModel.Create(Storage, TMappedDriveFixture.Create,
      TRemoteConnectionFixture.Create);
    try
      Model.Reload;
      Rows := Model.Rows;
      Check((Length(Rows) = 2) and (Rows[0].Rec.Kind = nckNet) and
        (Rows[0].Rec.RemoteName = '\\192.168.50.117\HGST') and
        not Rows[0].Connected and (Rows[1].Rec.Kind = nckFtp) and
        (Rows[1].Rec.Name = 'Home FTP') and (Rows[1].Rec.RemoteName = 'home.local') and
        (Rows[1].Rec.Protocol = 'FTPS') and (Rows[1].Rec.Password = 'newpw'),
        'records survive a fresh model instance and disconnected drives stay in the table');
    finally
      Model.Free;
    end;
    Writeln('Network Connections Tests Found: 29; Passed: 29');
  finally
    RemoveSmokeRoot(Root);
  end;
end;

procedure CheckDriveBarAdditionalItems;
var
  Reader: TDriveVolumeFixture;
  View: TDriveBarViewFixture;
  Presenter: TDriveBarPresenter;
  Extra: TArray<TDriveItem>;
  Item: TDriveItem;
  OpenedAddress: string;
  Volume: TVolumeInfo;
begin
  Reader := TDriveVolumeFixture.Create;
  Volume := Default(TVolumeInfo);
  Volume.Root := Default(TFileLocation);
  Volume.Root.Path := 'C:\';
  Volume.Kind := vkFixed;
  Reader.Volumes := [Volume];
  View := TDriveBarViewFixture.Create;
  Extra := nil;
  Item := Default(TDriveItem);
  Item.Path := 'wfx:Office SFTP\';
  Item.Title := 'Office SFTP';
  Item.IsNetwork := True;
  Item.IconKind := dikFtp;
  Item.IconStock := 9;
  Extra := [Item];
  Presenter := TDriveBarPresenter.Create('drives.test', View, Reader,
    function(const AFrameId, AAddress: string): Boolean
    begin
      OpenedAddress := AAddress;
      Result := True;
    end, nil,
    function: TArray<TDriveItem>
    begin
      Result := Extra;
    end);
  try
    Presenter.Refresh;
    Check((Length(View.Items) = 3) and (View.Items[0].Path = 'C:\') and
      (View.Items[1].Path = 'wfx:Office SFTP\') and
      (View.Items[1].Title = 'Office SFTP') and View.Items[1].IsNetwork and
      (View.Items[1].IconKind = dikFtp) and
      (View.Items[2].Path = '\\') and View.Items[2].IsNetworkRoot and
      (View.Items[2].IconKind = dikNetwork) and (View.Shown = 1),
      'the drive bar shows connected FTP/WFX items between local drives and the network root');
  Presenter.OpenDrive(1);
  Check(OpenedAddress = 'wfx:Office SFTP\',
    'clicking the FTP drive opens its WFX root in the bound panel');
  OpenedAddress := '';
  Presenter.OpenDrive(2);
  Check((OpenedAddress = '') and (View.Status <> ''),
    'the network root reports unavailable network browsing instead of navigating to a backslash path');
  Extra := nil;
  Presenter.RefreshIfChanged;
  Check((Length(View.Items) = 2) and (View.Items[0].Path = 'C:\') and
    (View.Items[0].IconKind = dikHdd) and
    (View.Items[1].Path = '\\') and View.Items[1].IsNetworkRoot and
    (View.Shown = 2),
    'disconnecting an FTP connection removes its button from the drive bar');
  Presenter.RefreshIfChanged;
  Check(View.Shown = 2,
    'an unchanged drive list does not repaint the drive bar');
  Writeln('Drive Bar WFX Items Tests Found: 4; Passed: 4');
  finally
    Presenter.Free;
  end;
end;

procedure CheckDriveIconKinds;
var
  Reader: TDriveVolumeFixture;
  View: TDriveBarViewFixture;
  Presenter: TDriveBarPresenter;
  Volumes: TArray<TVolumeInfo>;
  Extra: TArray<TDriveItem>;
  Item: TDriveItem;
  OpenedAddress: string;
  NetworkCalls, OpenCalls: Integer;
  NetworkOutcome: TOperationOutcome;
begin
  Check((DriveIconKindForVolume(vkFixed) = dikHdd) and
    (DriveIconKindForVolume(vkFloppy) = dikFloppy) and
    (DriveIconKindForVolume(vkOptical) = dikOptical) and
    (DriveIconKindForVolume(vkFlash) = dikFlash) and
    (DriveIconKindForVolume(vkNetwork) = dikNetwork) and
    (DriveIconKindForVolume(vkUnknown) = dikNone),
    'every volume kind maps to its drive icon');
  Check((DriveIconAssetName(dikHdd) = 'hdd.png') and
    (DriveIconAssetName(dikFloppy) = 'fdd.png') and
    (DriveIconAssetName(dikOptical) = 'cd.png') and
    (DriveIconAssetName(dikFlash) = 'flash.png') and
    (DriveIconAssetName(dikNetwork) = 'net.png') and
    (DriveIconAssetName(dikFtp) = 'ftp.png') and
    (DriveIconAssetName(dikNone) = ''),
    'drive icon kinds resolve to the bundled asset names');

  SetLength(Volumes, 5);
  Volumes[0].Root.Path := 'C:\';
  Volumes[0].Kind := vkFixed;
  Volumes[1].Root.Path := 'A:\';
  Volumes[1].Kind := vkFloppy;
  Volumes[2].Root.Path := 'F:\';
  Volumes[2].Kind := vkOptical;
  Volumes[3].Root.Path := 'E:\';
  Volumes[3].Kind := vkFlash;
  Volumes[3].LabelText := 'Data';
  Volumes[4].Root.Path := 'H:\';
  Volumes[4].Kind := vkNetwork;
  Volumes[4].LabelText := 'HGST';
  Volumes[4].RemoteName := '\\192.168.50.117\HGST';
  Reader := TDriveVolumeFixture.Create;
  Reader.Volumes := Volumes;
  View := TDriveBarViewFixture.Create;
  Item := Default(TDriveItem);
  Item.Path := 'wfx:Office SFTP\';
  Item.Title := 'Office SFTP';
  Item.IsNetwork := True;
  Item.IconKind := dikFtp;
  Extra := [Item];
  OpenedAddress := '';
  NetworkCalls := 0;
  OpenCalls := 0;
  NetworkOutcome := TOperationOutcome.Create(osSucceeded);
  Presenter := TDriveBarPresenter.Create('drives.icons', View, Reader,
    function(const AFrameId, AAddress: string): Boolean
    begin
      Inc(OpenCalls);
      OpenedAddress := AAddress;
      Result := True;
    end, nil,
    function: TArray<TDriveItem>
    begin
      Result := Extra;
    end,
    function: TOperationOutcome
    begin
      Inc(NetworkCalls);
      Result := NetworkOutcome;
    end);
  try
    Presenter.Refresh;
    Check((Length(View.Items) = 7) and
      (View.Items[0].IconKind = dikHdd) and
      (View.Items[1].IconKind = dikFloppy) and
      (View.Items[2].IconKind = dikOptical) and
      (View.Items[3].IconKind = dikFlash) and
      (View.Items[4].IconKind = dikNetwork) and
      (View.Items[5].IconKind = dikFtp) and
      (View.Items[6].IconKind = dikNetwork) and View.Items[6].IsNetworkRoot,
      'fixed, floppy, optical, flash, network, FTP and network-root entries receive distinct icon kinds');
    Check(not View.Items[0].IsNetwork and View.Items[4].IsNetwork and
      (View.Items[4].Title = 'H: (net)') and (View.Items[0].IconStock = 8) and
      (View.Items[1].IconStock = 6) and (View.Items[2].IconStock = 11) and
      (View.Items[3].IconStock = 7) and (View.Items[4].IconStock = 9) and
      (View.Items[3].LabelText = 'Data') and
      (View.Items[4].RemoteName = '\\192.168.50.117\HGST') and
      (View.Items[4].LabelText = 'HGST'),
      'network markers and shell fallback stocks follow the icon kind');
    Presenter.OpenDrive(6);
    Check((NetworkCalls = 1) and (OpenCalls = 0) and (OpenedAddress = '') and
      (View.Status = ''),
      'clicking the network root opens network places without navigating to a backslash path');
    Presenter.OpenDrive(5);
    Check((OpenCalls = 1) and (OpenedAddress = 'wfx:Office SFTP\'),
      'the FTP drive keeps opening its WFX path through the panel navigator');
    NetworkOutcome := TOperationOutcome.Create(osFailed, 'Explorer launch failed');
    Presenter.OpenDrive(6);
    Check((NetworkCalls = 2) and (OpenCalls = 1) and
      (View.Status = 'Explorer launch failed'),
      'a network browse failure is shown in the drive status');
    Reader.Volumes[2].Kind := vkFlash;
    Presenter.RefreshIfChanged;
    Check((View.Shown = 2) and (View.Items[2].IconKind = dikFlash),
      'a changed drive icon kind repaints the drive bar');
    Writeln('Drive Icon Tests Found: 8; Passed: 8');
  finally
    Presenter.Free;
  end;
end;

procedure CheckDriveListModel;
var
  Items: TArray<TDriveItem>;
  Item: TDriveItem;
  Entries, Empty: TDriveListEntries;
begin
  Item := Default(TDriveItem);
  Item.Path := 'C:\';
  Item.Title := 'C:';
  Item.IconKind := dikHdd;
  Item.IconStock := 8;
  Items := Items + [Item];
  Item := Default(TDriveItem);
  Item.Path := 'D:\';
  Item.Title := 'D:';
  Item.LabelText := 'Media';
  Item.IconKind := dikHdd;
  Item.IconStock := 8;
  Items := Items + [Item];
  Item := Default(TDriveItem);
  Item.Path := 'H:\';
  Item.Title := 'H: (net)';
  Item.LabelText := 'HGST';
  Item.RemoteName := '\\192.168.50.117\HGST';
  Item.IsNetwork := True;
  Item.IconKind := dikNetwork;
  Item.IconStock := 9;
  Items := Items + [Item];
  Item := Default(TDriveItem);
  Item.Path := 'wfx:Office SFTP\';
  Item.Title := 'Office SFTP';
  Item.IsNetwork := True;
  Item.IconKind := dikFtp;
  Item.IconStock := 9;
  Items := Items + [Item];
  Item := Default(TDriveItem);
  Item.Path := '\\';
  Item.Title := '\';
  Item.IsNetwork := True;
  Item.IsNetworkRoot := True;
  Item.IconKind := dikNetwork;
  Item.IconStock := 9;
  Items := Items + [Item];

  Entries := BuildDriveList(Items, nil);
  Check((Length(Entries) = 7) and (Entries[0].Kind = dlkDrive) and
    (Entries[0].Key = 'c') and (Entries[0].Title = '') and
    (Entries[1].Key = 'd') and (Entries[1].Title = 'Media') and
    (Entries[2].Key = 'h') and (Entries[2].Title = '\\192.168.50.117\HGST') and
    (Entries[3].Key = '>') and (Entries[3].Title = 'Office SFTP'),
    'the compact drive list shows drive letters, labels, network UNC paths and FTP roots');
  Check((Entries[0].IconAsset = 'hdd.png') and (Entries[1].IconAsset = 'hdd.png') and
    (Entries[2].IconAsset = 'net.png') and (Entries[3].IconAsset = 'ftp.png') and
    (Entries[2].RemoteName = '\\192.168.50.117\HGST') and
    (Entries[2].IsNetwork = True) and (Entries[3].IsNetwork = True),
    'drive list rows keep the matching icon assets and network markers');
  Check((Entries[4].Kind = dlkComputer) and (Entries[4].Key = '+') and
    (Entries[4].Title = 'My Computer') and (Entries[4].IconAsset = 'computer.png') and
    (Entries[5].Kind = dlkDocuments) and (Entries[5].Key = '-') and
    (Entries[5].Title = 'My Documents') and (Entries[5].IconAsset = 'documents.png') and
    (Entries[6].Kind = dlkNetwork) and (Entries[6].Key = '\') and
    (Entries[6].Title = 'Network / FS plugins') and
    (Entries[6].IconAsset = 'net.png') and Entries[6].IsNetwork,
    'the drive list ends with My Computer, My Documents and Network / FS plugins');
  Check(DriveListInitialIndex(Entries, 'C:\', 'D:\folder') = 1,
    'the initial drive list cursor is on the opposite panel drive');
  Check(DriveListInitialIndex(Entries, 'D:\folder', '') = 1,
    'without an opposite drive the target panel drive is selected');
  Check(DriveListInitialIndex(Entries, 'C:\', 'H:\folder') = 2,
    'a mapped network letter selects its network drive row');
  Check(DriveListInitialIndex(Entries, 'C:\', '\\192.168.50.117\HGST\docs') = 2,
    'a UNC path selects the mapped drive row with the same remote name');
  Check((DriveListInitialIndex(Entries, 'C:\', 'wfx:Office SFTP\sub') = 3) and
    (DriveListInitialIndex(Entries, 'C:\', 'wfx:Office SFTP') = 3),
    'an FTP path selects the matching WFX row');
  Check(not DriveListEntryMatchesPath(Entries[4], 'C:\') and
    (DriveListInitialIndex(Entries, 'D:\', 'Z:\missing') = 1),
    'special rows are skipped and an unknown opposite path falls back to the target drive');
  Check((DriveListTargetPath(Entries[1], 'D:\folder\sub', False) = 'D:\folder\sub') and
    (DriveListTargetPath(Entries[1], 'D:\folder\sub', True) = 'D:\') and
    (DriveListTargetPath(Entries[2], 'D:\folder', False) = 'H:\') and
    (DriveListTargetPath(Entries[4], 'D:\folder', False) = ''),
    'choosing the drive already open on the opposite panel opens its current folder, not the root');
  Check((DriveListTargetPath(Entries[2], '\\192.168.50.117\HGST\docs', False) =
      '\\192.168.50.117\HGST\docs') and
    (DriveListTargetPath(Entries[3], 'wfx:Office SFTP\sub', False) = 'wfx:Office SFTP\sub') and
    (DriveListTargetPath(Entries[1], '', False) = 'D:\'),
    'the opposite folder is reused for mapped UNC and FTP paths, and without a match the drive root is used');
  Empty := nil;
  Check(DriveListInitialIndex(Empty, 'C:\', 'D:\') = -1,
    'an empty drive list has no initial cursor');
  Writeln('Drive List Model Tests Found: 12; Passed: 12');
end;

function MenuBinding(const ACommandId, AKey, ASource, ADestination: string): TSkinBinding;
begin
  Result := Default(TSkinBinding);
  Result.CommandId := ACommandId;
  Result.Key := AKey;
  Result.Source := ASource;
  Result.Destination := ADestination;
end;

procedure CheckMenuShortcuts;
var
  Bindings, WithUnknown: TArray<TSkinBinding>;
  Hints: TMenuShortcutHints;
  Missing: TArray<string>;
begin
  Bindings := [
    MenuBinding('files.copy', 'F5', 'active', 'peer'),
    MenuBinding('files.delete', 'F8', 'active', ''),
    MenuBinding('files.delete', 'Delete', 'active', ''),
    MenuBinding('panel.open-in-peer', 'Ctrl+Left', 'active', ''),
    MenuBinding('panel.open-in-peer', 'Ctrl+Right', 'active', ''),
    MenuBinding('files.copy-directory-path', 'Ctrl+Shift+P', 'active', ''),
    MenuBinding('files.copy-directory-path', 'Ctrl+Shift+D', 'peer', ''),
    MenuBinding('panel.open-in-tab', 'Ctrl+Up', 'active', 'active'),
    MenuBinding('panel.open-in-tab', 'Ctrl+Shift+Up', 'active', 'peer'),
    MenuBinding('selection.measure-selection', 'Alt+Shift+Enter', 'active', ''),
    MenuBinding('selection.measure-selection', 'Shift+Enter', 'active', ''),
    MenuBinding('selection.mark-all', 'Ctrl+Num+', '', ''),
    MenuBinding('selection.mark-all', 'Ctrl+A', '', ''),
    MenuBinding('files.delete-permanent', 'Shift+Delete', 'active', ''),
    MenuBinding('files.open-with', 'Ctrl+Shift+O', 'active', ''),
    MenuBinding('files.run-as', 'Ctrl+Shift+R', 'active', ''),
    MenuBinding('bookmarks.add-current', 'Ctrl+D', 'active', ''),
    MenuBinding('selection.up', 'Up', '', '')
  ];
  Hints := BuildMenuShortcutHints(Bindings);
  Check((MenuShortcutHintText(Hints, 'MenuCopy') = 'F5') and
    (MenuShortcutHintText(Hints, 'MenuRecycle') = 'F8 / Delete'),
    'menu hints show one hotkey or several alternatives through a separator');
  Check(MenuShortcutHintText(Hints, 'MenuOpenInPeer') = 'Ctrl+Left / Ctrl+Right',
    'both open-in-peer keys are shown together');
  Check((MenuShortcutHintText(Hints, 'MenuCopySource') = 'Ctrl+Shift+P') and
    (MenuShortcutHintText(Hints, 'MenuCopyDestination') = 'Ctrl+Shift+D'),
    'current and destination folder-path shortcuts use their own source role');
  Check((MenuShortcutHintText(Hints, 'MenuOpenOtherTab') = 'Ctrl+Up') and
    (MenuShortcutHintText(Hints, 'MenuOpenOtherBackgroundTab') = 'Ctrl+Shift+Up'),
    'new-tab menu items show their active and other-panel keys separately');
  Check((MenuShortcutHintText(Hints, 'MenuCalculateSize') = 'Shift+Enter / Alt+Shift+Enter') and
    (MenuShortcutHintText(Hints, 'MenuMarkAll') = 'Ctrl+A / Ctrl+Num+'),
    'alternatives are deduplicated and ordered with the shorter primary key first');
  Check((MenuShortcutHintText(Hints, 'MenuExit') = 'Alt+F4') and
    (MenuShortcutHintText(Hints, 'MenuTestArchives') = 'Alt+Shift+F9') and
    (MenuShortcutHintText(Hints, 'MenuAddressHistory') = 'Ctrl+Down') and
    (MenuShortcutHintText(Hints, 'MenuHistory') = 'Alt+Down') and
    (MenuShortcutHintText(Hints, 'MenuParent') = 'Backspace') and
    (MenuShortcutHintText(Hints, 'MenuOpen') = 'Enter') and
    (MenuShortcutHintText(Hints, 'MenuMultiRename') = 'Ctrl+M') and
    (MenuShortcutHintText(Hints, 'MenuQuickFile') = 'Alt+letters') and
    (MenuShortcutHintText(Hints, 'MenuQuickFolder') = 'Alt+Shift+letters'),
    'fixed and pattern hotkeys are shown on their menu items');
  Check(MenuShortcutHintText(Hints, 'MenuAddBookmark') = 'Ctrl+D',
    'the active-folder bookmark action is shown on its menu item with Ctrl+D');
  Check((MenuShortcutCommandId('MenuCopy') = 'files.copy') and
    (MenuShortcutCommandId('MenuDeletePermanent') = 'files.delete-permanent') and
    (MenuShortcutCommandId('MenuOpenWith') = 'files.open-with') and
    (MenuShortcutCommandId('MenuRunAs') = 'files.run-as') and
    (MenuShortcutCommandId('MenuOpenOtherBackgroundTab') = 'panel.open-in-tab') and
    (MenuShortcutCommandId('MenuAddBookmark') = 'bookmarks.add-current') and
    (MenuShortcutCommandId('MenuExit') = '') and
    (Length(MenuShortcutTriggers(Hints, 'MenuRecycle')) = 2) and
    (MenuShortcutHintText(Hints, 'MenuFiles') = ''),
    'menu shortcuts resolve by item name and expose their command ids and trigger lists');
  Check(AuditMenuShortcutCoverage(Bindings, Missing) and (Length(Missing) = 0),
    'every global key binding has a menu item (cursor movement keys are exempt)');
  WithUnknown := Bindings + [MenuBinding('files.unknown', 'Ctrl+Alt+Q', 'active', '')];
  Check(not AuditMenuShortcutCoverage(WithUnknown, Missing) and
    (Length(Missing) = 1) and (Missing[0] = 'files.unknown'),
    'the menu audit reports a key-bound command that has no menu item');
  Writeln('Menu Shortcut Tests Found: 10; Passed: 10');
end;

procedure RunDriveSmoke;
begin
  CheckDriveLabels;
  CheckDriveBarAdditionalItems;
  CheckDriveIconKinds;
  CheckDriveListModel;
  CheckNetworkConnections;
  CheckMenuShortcuts;
end;

end.
