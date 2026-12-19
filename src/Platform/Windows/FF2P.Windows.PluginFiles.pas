unit FF2P.Windows.PluginFiles;

interface

uses
  FF2P.Core.FilePorts,
  FF2P.Core.Operations,
  FF2P.Windows.PluginHost;

type
  TWFXFileDelete = class;

  TWFXFileOpener = class(TInterfacedObject, IFileOpen)
  private
    FInner: IFileOpen;
    FHost: TPluginHost;
  public
    constructor Create(const AInner: IFileOpen; const AHost: TPluginHost);
    function Open(const ALocation: TFileLocation;
      const AContext: TOperationContext): TOperationOutcome;
  end;

  TWFXFileCopy = class(TInterfacedObject, IFileCopy)
  private
    FInner: IFileCopy;
    FHost: TPluginHost;
  public
    constructor Create(const AInner: IFileCopy; const AHost: TPluginHost);
    function Copy(const ARequest: TCopyRequest;
      const AContext: TOperationContext): TOperationOutcome;
  end;

  TWFXFileMove = class(TInterfacedObject, IFileMove)
  private
    FInner: IFileMove;
    FCopy: TWFXFileCopy;
    FDelete: TWFXFileDelete;
    FHost: TPluginHost;
  public
    constructor Create(const AInner: IFileMove; const AHost: TPluginHost;
      const ACopy: TWFXFileCopy; const ADelete: TWFXFileDelete);
    function Move(const ASources: TArray<TFileLocation>;
      const ADestination: TFileLocation;
      const AContext: TOperationContext): TOperationOutcome;
  end;

  TWFXFileDelete = class(TInterfacedObject, IFileDelete)
  private
    FInner: IFileDelete;
    FHost: TPluginHost;
  public
    constructor Create(const AInner: IFileDelete; const AHost: TPluginHost);
    function Delete(const ASources: TArray<TFileLocation>;
      ADisposition: TDeleteDisposition;
      const AContext: TOperationContext): TOperationOutcome;
  end;

implementation

uses
  System.IOUtils,
  System.SysUtils,

  FF2P.Windows.PluginApi,
  FF2P.Windows.Paths;

function RemoteChild(const ADirectory, AName: string): string;
begin
  if (ADirectory = '') or (ADirectory = '\') then
    Result := '\' + AName
  else
    Result := ExcludeTrailingPathDelimiter(ADirectory) + '\' + AName;
end;

function EnsureRemoteDirectory(const APlugin: TWFXPlugin;
  const ARemoteRoot, ARelativeDirectory: string): Boolean;
var
  Part, Current: string;
begin
  Result := True;
  Current := ARemoteRoot;
  for Part in ARelativeDirectory.Split(['\']) do
    if Part <> '' then
    begin
      Current := RemoteChild(Current, Part);
      if not APlugin.MkDir(Current) then
        Result := False;
    end;
end;

function CopyRemoteEntry(const ASourcePlugin: TWFXPlugin;
  const ASourcePath: string; const ADestinationPlugin: TWFXPlugin;
  const ADestinationPath: string): Boolean;
var
  Entries: TArray<TFileEntry>;
  Index: Integer;
  TempPath, ChildSource, ChildTarget: string;
begin
  Result := ASourcePlugin.List(ASourcePath, Entries).Status = osSucceeded;
  if Result then
  begin
    ADestinationPlugin.MkDir(ADestinationPath);
    for Index := 0 to High(Entries) do
    begin
      ChildSource := RemoteChild(ASourcePath, Entries[Index].Name);
      ChildTarget := RemoteChild(ADestinationPath, Entries[Index].Name);
      if not CopyRemoteEntry(ASourcePlugin, ChildSource,
        ADestinationPlugin, ChildTarget) then
        Exit(False);
    end;
    Exit;
  end;
  TempPath := TPath.Combine(TPath.GetTempPath, 'FF2P\WFX',
    'copy-' + IntToHex(Random(MaxInt), 8) + '.tmp');
  TDirectory.CreateDirectory(ExtractFileDir(TempPath));
  try
    if ASourcePlugin.GetFile(ASourcePath, TempPath) <> FS_FILE_OK then
      Exit(False);
    Result := ADestinationPlugin.PutFile(TempPath, ADestinationPath) = FS_FILE_OK;
  finally
    if TFile.Exists(TempPath) then
      TFile.Delete(TempPath);
  end;
end;

function PutTree(const APlugin: TWFXPlugin; const ALocalDirectory,
  ARemoteDirectory: string): Boolean;
var
  Entry, Relative, Remote: string;
  Base: string;
begin
  Result := True;
  Base := ExcludeTrailingPathDelimiter(ALocalDirectory);
  for Entry in TDirectory.GetFiles(ALocalDirectory, '*',
    TSearchOption.soAllDirectories) do
  begin
    Relative := Entry.Substring(Length(Base) + 1);
    Remote := RemoteChild(ARemoteDirectory, Relative);
    if ExtractFileDir(Relative) <> '' then
      EnsureRemoteDirectory(APlugin, ARemoteDirectory, ExtractFileDir(Relative));
    if APlugin.PutFile(Entry, Remote) <> 0 then
      Exit(False);
  end;
end;

constructor TWFXFileOpener.Create(const AInner: IFileOpen;
  const AHost: TPluginHost);
begin
  inherited Create;
  FInner := AInner;
  FHost := AHost;
end;

function TWFXFileOpener.Open(const ALocation: TFileLocation;
  const AContext: TOperationContext): TOperationOutcome;
var
  PluginName, RemotePath, LocalPath: string;
  Plugin: TWFXPlugin;
  Code: Integer;
begin
  if not IsWFXPath(ALocation.Path) then
    Exit(FInner.Open(ALocation, AContext));
  if not ParseWFXPath(ALocation.Path, PluginName, RemotePath) or
    not Assigned(FHost) then
    Exit(TOperationOutcome.Create(osFailed, 'Invalid WFX location'));
  Plugin := FHost.WFXForName(PluginName);
  if not Assigned(Plugin) then
    Exit(TOperationOutcome.Create(osFailed, 'WFX plugin is not loaded: ' + PluginName));
  LocalPath := TPath.Combine(TPath.GetTempPath, 'FF2P\WFX',
    ExtractFileName(RemotePath));
  TDirectory.CreateDirectory(ExtractFileDir(LocalPath));
  Code := Plugin.GetFile(RemotePath, LocalPath);
  if Code <> FS_FILE_OK then
    Exit(TOperationOutcome.Create(osFailed,
      Format('WFX GetFile failed (%d)', [Code])));
  Result := FInner.Open(LocalLocation(LocalPath), AContext);
end;

constructor TWFXFileCopy.Create(const AInner: IFileCopy; const AHost: TPluginHost);
begin
  inherited Create;
  FInner := AInner;
  FHost := AHost;
end;

function TWFXFileCopy.Copy(const ARequest: TCopyRequest;
  const AContext: TOperationContext): TOperationOutcome;
var
  DestinationName, DestinationRemote, SourceName, SourcePluginName, Remote,
  LocalTarget: string;
  DestinationPlugin: TWFXPlugin;
  SourcePlugin: TWFXPlugin;
  Index: Integer;
  LocalSources: TArray<TFileLocation>;
  LocalRequest: TCopyRequest;
  Code: Integer;
begin
  if IsWFXPath(ARequest.Destination.Path) then
  begin
    if not ParseWFXPath(ARequest.Destination.Path, DestinationName,
      DestinationRemote) or not Assigned(FHost) then
      Exit(TOperationOutcome.Create(osFailed, 'Invalid WFX destination'));
    DestinationPlugin := FHost.WFXForName(DestinationName);
    if not Assigned(DestinationPlugin) then
      Exit(TOperationOutcome.Create(osFailed,
        'WFX plugin is not loaded: ' + DestinationName));
    for Index := 0 to High(ARequest.Sources) do
    begin
      SourceName := ExtractFileName(ExcludeTrailingPathDelimiter(
        ARequest.Sources[Index].Path));
      if (ARequest.Name <> '') and (Length(ARequest.Sources) = 1) then
        SourceName := ARequest.Name;
      Remote := RemoteChild(DestinationRemote, SourceName);
      if IsWFXPath(ARequest.Sources[Index].Path) then
      begin
        if not ParseWFXPath(ARequest.Sources[Index].Path, SourceName,
          SourcePluginName) then
          Exit(TOperationOutcome.Create(osFailed, 'Invalid WFX source'));
        SourcePlugin := FHost.WFXForName(SourceName);
        if not Assigned(SourcePlugin) then
          Exit(TOperationOutcome.Create(osFailed,
            'WFX plugin is not loaded: ' + SourceName));
        SourceName := ExtractFileName(SourcePluginName);
        Remote := RemoteChild(DestinationRemote, SourceName);
        if not CopyRemoteEntry(SourcePlugin, SourcePluginName,
          DestinationPlugin, Remote) then
          Exit(TOperationOutcome.Create(osFailed, 'WFX copy failed'));
        Continue;
      end;
      if TDirectory.Exists(ARequest.Sources[Index].Path) then
      begin
        DestinationPlugin.MkDir(Remote);
        if not PutTree(DestinationPlugin, ARequest.Sources[Index].Path, Remote) then
          Exit(TOperationOutcome.Create(osFailed, 'WFX PutFile failed'));
      end
      else
      begin
        Code := DestinationPlugin.PutFile(ARequest.Sources[Index].Path, Remote);
        if Code <> FS_FILE_OK then
          Exit(TOperationOutcome.Create(osFailed,
            Format('WFX PutFile failed (%d)', [Code])));
      end;
    end;
    Exit(TOperationOutcome.Create(osSucceeded));
  end;
  LocalSources := nil;
  for Index := 0 to High(ARequest.Sources) do
    if IsWFXPath(ARequest.Sources[Index].Path) then
    begin
      if not ParseWFXPath(ARequest.Sources[Index].Path, DestinationName,
        DestinationRemote) or not Assigned(FHost) then
        Exit(TOperationOutcome.Create(osFailed, 'Invalid WFX source'));
      SourcePlugin := FHost.WFXForName(DestinationName);
      if not Assigned(SourcePlugin) then
        Exit(TOperationOutcome.Create(osFailed,
          'WFX plugin is not loaded: ' + DestinationName));
      LocalTarget := TPath.Combine(ARequest.Destination.Path,
        ExtractFileName(DestinationRemote));
      if (ARequest.Name <> '') and (Length(ARequest.Sources) = 1) then
        LocalTarget := TPath.Combine(ARequest.Destination.Path, ARequest.Name);
      TDirectory.CreateDirectory(ExtractFileDir(LocalTarget));
      Code := SourcePlugin.GetFile(DestinationRemote, LocalTarget);
      if Code <> FS_FILE_OK then
        Exit(TOperationOutcome.Create(osFailed,
          Format('WFX GetFile failed (%d)', [Code])));
    end
    else
      LocalSources := LocalSources + [ARequest.Sources[Index]];
  if Length(LocalSources) = 0 then
    Exit(TOperationOutcome.Create(osSucceeded));
  LocalRequest := ARequest;
  LocalRequest.Sources := LocalSources;
  Result := FInner.Copy(LocalRequest, AContext);
end;

constructor TWFXFileMove.Create(const AInner: IFileMove; const AHost: TPluginHost;
  const ACopy: TWFXFileCopy; const ADelete: TWFXFileDelete);
begin
  inherited Create;
  FInner := AInner;
  FHost := AHost;
  FCopy := ACopy;
  FDelete := ADelete;
end;

function TWFXFileMove.Move(const ASources: TArray<TFileLocation>;
  const ADestination: TFileLocation;
  const AContext: TOperationContext): TOperationOutcome;
var
  Index: Integer;
  CopyRequest: TCopyRequest;
begin
  if IsWFXPath(ADestination.Path) or
    ((Length(ASources) > 0) and IsWFXPath(ASources[0].Path)) then
  begin
    CopyRequest := Default(TCopyRequest);
    CopyRequest.Sources := ASources;
    CopyRequest.Destination := ADestination;
    Result := FCopy.Copy(CopyRequest, AContext);
    if Result.Status <> osSucceeded then
      Exit;
    Exit(FDelete.Delete(ASources, ddPermanent, AContext));
  end;
  Result := FInner.Move(ASources, ADestination, AContext);
end;

constructor TWFXFileDelete.Create(const AInner: IFileDelete; const AHost: TPluginHost);
begin
  inherited Create;
  FInner := AInner;
  FHost := AHost;
end;

function TWFXFileDelete.Delete(const ASources: TArray<TFileLocation>;
  ADisposition: TDeleteDisposition; const AContext: TOperationContext): TOperationOutcome;
var
  PluginName, RemotePath: string;
  Plugin: TWFXPlugin;
  LocalSources: TArray<TFileLocation>;
  Index: Integer;
begin
  LocalSources := nil;
  for Index := 0 to High(ASources) do
  begin
    if not IsWFXPath(ASources[Index].Path) then
    begin
      LocalSources := LocalSources + [ASources[Index]];
      Continue;
    end;
    if not ParseWFXPath(ASources[Index].Path, PluginName, RemotePath) or
      not Assigned(FHost) then
      Exit(TOperationOutcome.Create(osFailed, 'Invalid WFX location'));
    Plugin := FHost.WFXForName(PluginName);
    if not Assigned(Plugin) then
      Exit(TOperationOutcome.Create(osFailed,
        'WFX plugin is not loaded: ' + PluginName));
    if not Plugin.DeleteFile(RemotePath) then
      if not Plugin.RemoveDir(RemotePath) then
        Exit(TOperationOutcome.Create(osFailed, 'WFX delete failed'));
  end;
  if Length(LocalSources) > 0 then
    Result := FInner.Delete(LocalSources, ADisposition, AContext)
  else
    Result := TOperationOutcome.Create(osSucceeded);
end;

end.
