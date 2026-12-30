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
    function CopyPlanned(const ARequest: TCopyRequest;
      const AContext: TOperationContext): TOperationOutcome;
    function Transfer(const ASources: TArray<TFileLocation>; const ADestination: TFileLocation;
      const AContext: TOperationContext; const ADelete: TWFXFileDelete): TOperationOutcome;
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
  Winapi.Windows,

  FF2P.Presentation.TransferConflicts,
  FF2P.Windows.PluginApi,
  FF2P.Windows.Paths;

function RemoteChild(const ADirectory, AName: string): string;
begin
  if (ADirectory = '') or (ADirectory = '\') then
    Result := '\' + AName
  else
    Result := ExcludeTrailingPathDelimiter(ADirectory) + '\' + AName;
end;

function EnsureRemoteDirectory(const APlugin: TWFXPlugin; const APath: string): Boolean;
var
  Entries: TArray<TFileEntry>;
  Entry: TFileEntry;
  Parent, Name: string;
begin
  if APlugin.MkDir(APath) then
    Exit(True);
  // A failed mkdir can also mean an existing directory. Verify it at its parent.
  Parent := ExtractFileDir(APath);
  Name := ExtractFileName(APath);
  Result := False;
  if APlugin.List(Parent, Entries).Status <> osSucceeded then
    Exit;
  for Entry in Entries do
    if Entry.IsDirectory and (Entry.Name = Name) then
      Exit(True);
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
    if not EnsureRemoteDirectory(ADestinationPlugin, ADestinationPath) then
      Exit(False);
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
  Entry, Remote: string;
begin
  if not EnsureRemoteDirectory(APlugin, ARemoteDirectory) then
    Exit(False);
  for Entry in TDirectory.GetFileSystemEntries(ALocalDirectory) do
  begin
    if (FileGetAttr(Entry) and FILE_ATTRIBUTE_REPARSE_POINT) <> 0 then
      Exit(False);
    Remote := RemoteChild(ARemoteDirectory, ExtractFileName(Entry));
    if TDirectory.Exists(Entry) then
    begin
      if not PutTree(APlugin, Entry, Remote) then
        Exit(False);
    end
    else if APlugin.PutFile(Entry, Remote) <> FS_FILE_OK then
      Exit(False);
  end;
  Result := True;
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
  Source: TFileLocation;
  Context: TOperationContext;
  Remote: Boolean;
begin
  Remote := IsWFXPath(ARequest.Destination.Path);
  for Source in ARequest.Sources do
    Remote := Remote or IsWFXPath(Source.Path);
  if not Remote then
    Exit(FInner.Copy(ARequest, AContext));
  Context := AContext;
  if (Length(ARequest.Sources) = 1) and (ARequest.Name <> '') and
    (EffectiveItemName(AContext, 0) = '') then
    Context.ItemNames := [ARequest.Name];
  Result := Transfer(ARequest.Sources, ARequest.Destination, Context, nil);
end;

function TWFXFileCopy.CopyPlanned(const ARequest: TCopyRequest;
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
      if EffectiveItemName(AContext, Index) <> '' then
        SourceName := EffectiveItemName(AContext, Index);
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
        if not CopyRemoteEntry(SourcePlugin, SourcePluginName,
          DestinationPlugin, Remote) then
          Exit(TOperationOutcome.Create(osFailed, 'WFX copy failed'));
        Continue;
      end;
      if TDirectory.Exists(ARequest.Sources[Index].Path) then
      begin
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
      if EffectiveItemName(AContext, Index) <> '' then
        LocalTarget := TPath.Combine(ARequest.Destination.Path, EffectiveItemName(AContext, Index));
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
begin
  if not IsWFXPath(ADestination.Path) then
  begin
    for var Source in ASources do
      if IsWFXPath(Source.Path) then
        Exit(FCopy.Transfer(ASources, ADestination, AContext, FDelete));
    Exit(FInner.Move(ASources, ADestination, AContext));
  end;
  Result := FCopy.Transfer(ASources, ADestination, AContext, FDelete);
end;

function TWFXFileCopy.Transfer(const ASources: TArray<TFileLocation>;
  const ADestination: TFileLocation; const AContext: TOperationContext;
  const ADelete: TWFXFileDelete): TOperationOutcome;
var
  Index: Integer;
  CopyRequest: TCopyRequest;
  Context: TOperationContext;
  Entries: TArray<TFileEntry>;
  Names: TArray<string>;
  Accepted: TArray<TFileLocation>;
  Selected: TFileLocation;
  PluginName, Directory, Target: string;
  Plugin: TWFXPlugin;
  RemoteTarget: Boolean;

  TargetExists: TPathExistsProbe;
begin
  if AContext.Transfer.Enabled then
    Exit(TOperationOutcome.Create(osFailed, 'WFX cannot apply local file masks, CRC or NTFS permissions'));
  Accepted := nil;
  TargetExists :=
    function(const AName: string): Boolean
    var
      Entry: TFileEntry;
      Path: string;
    begin
      if not RemoteTarget then
      begin
        Path := TPath.Combine(ADestination.Path, AName);
        Exit(FileExists(Path) or DirectoryExists(Path));
      end;
      for Entry in Entries do
        if SameText(Entry.Name, AName) then
          Exit(True);
      Result := False;
    end;
  RemoteTarget := IsWFXPath(ADestination.Path);
  if AContext.IsCancelled then
    Exit(TOperationOutcome.Create(osCancelled));
  if RemoteTarget then
  begin
    if not Assigned(FHost) or not ParseWFXPath(ADestination.Path, PluginName, Directory) then
      Exit(TOperationOutcome.Create(osFailed, 'Invalid WFX destination'));
    Plugin := FHost.WFXForName(PluginName);
    if not Assigned(Plugin) then
      Exit(TOperationOutcome.Create(osFailed, 'WFX plugin is not loaded: ' + PluginName));
    Result := Plugin.List(Directory, Entries);
    if Result.Status <> osSucceeded then
      Exit;
  end;
  Result := PlanMoveNames(ASources, AContext, TargetExists, Names);
  if Result.Status <> osSucceeded then
    Exit;
  CopyRequest := Default(TCopyRequest);
  CopyRequest.Destination := ADestination;
  Context := AContext;
  Context.ItemNames := nil;
  Context.ItemPolicies := nil;
  for Index := 0 to High(ASources) do
  begin
    if Names[Index] = '' then
      Continue;
    Target := IncludeTrailingPathDelimiter(ADestination.Path) + Names[Index];
    for Selected in ASources do
      if SameText(Target, ExcludeTrailingPathDelimiter(Selected.Path)) or
        Target.StartsWith(IncludeTrailingPathDelimiter(Selected.Path), True) then
        Exit(TOperationOutcome.Create(osFailed, 'Move onto a selected source: ' + Target));
    // WFX can omit timestamps. Never turn a conditional replace into an overwrite.
    if (EffectiveConflictPolicy(AContext, Index) = cpReplaceOlder) and TargetExists(Names[Index]) then
      Exit(TOperationOutcome.Create(osFailed, 'Cannot compare WFX timestamps: ' + Target));
    Accepted := Accepted + [ASources[Index]];
  end;
  if Length(Accepted) = 0 then
    Exit(TOperationOutcome.Create(osPartial, 'Skipped sources were kept'));
  for Index := 0 to High(ASources) do
  begin
    if AContext.IsCancelled then
      Exit(TOperationOutcome.Create(osCancelled));
    if Names[Index] = '' then
      Continue;
    CopyRequest.Sources := [ASources[Index]];
    CopyRequest.Name := Names[Index];
    Context.ConflictPolicy := EffectiveConflictPolicy(AContext, Index);
    Result := CopyPlanned(CopyRequest, Context);
    if Result.Status <> osSucceeded then
      Exit;
  end;
  if AContext.IsCancelled then
    Exit(TOperationOutcome.Create(osCancelled));
  if Assigned(ADelete) then
    Result := ADelete.Delete(Accepted, ddPermanent, Context);
  if (Result.Status = osSucceeded) and (Length(Accepted) < Length(ASources)) then
    Result := TOperationOutcome.Create(osPartial, 'Skipped sources were kept');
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
