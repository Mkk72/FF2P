unit FF2P.Presentation.Workspace;

interface

uses
  System.SysUtils,
  FF2P.Presentation.Skin,
  FF2P.Presentation.FolderTabs;

type
  TWorkspaceBar = (wbButtons, wbDrives, wbBookmarks, wbQuickFolders, wbPath,
    wbStatus, wbCommandLine, wbFKeys);
  TWorkspaceBars = set of TWorkspaceBar;

const
  WorkspaceBarKeys: array[TWorkspaceBar] of string = (
    'buttons', 'drives', 'bookmarks', 'quickfolders', 'path', 'status',
    'commandline', 'fkeys'
  );

type
  TWorkspacePanelState = record
    Id: string;
    Drive: string;
    Tabs: TFolderTabState;
  end;

  TWorkspaceState = record
    SkinPath, ActivePanel: string;
    Panels: TArray<TWorkspacePanelState>;
  end;

  IWorkspaceSessionStore = interface
    function Load: TWorkspaceState;
    procedure Save(const AState: TWorkspaceState);
  end;

  IWorkspaceView = interface
    procedure MountSkin(ASkin: TSkinDefinition);
    procedure ShowSkinError(const AMessage: string);
  end;

  TWorkspacePresenter = class
  private
    FView: IWorkspaceView;
    FSource: ISkinSource;
  public
    constructor Create(const AView: IWorkspaceView; const ASource: ISkinSource);
    function LoadSkin(const AFileName: string): Boolean;
  end;

  IPanelActivity = interface
    procedure Activate(const AFrameId: string);
    function ActiveFrameId: string;
  end;

  TWorkspaceActivity = class(TInterfacedObject, IPanelActivity)
  private
    FActiveId: string;
    FOnChange: TProc;
  public
    procedure Activate(const AFrameId: string);
    function ActiveFrameId: string;
    property ActiveId: string read FActiveId;
    property OnChange: TProc read FOnChange write FOnChange;
  end;

function PanelSwitchDestination(const ABindings: TArray<TSkinBinding>;
  const AKey, AActiveId: string; const APanelIds: TArray<string>): string;
function PanelDriveRoot(const APath: string): string;

function ResolvePanelRole(const AId, AActiveId: string; const APanelIds: TArray<string>): string;

function DefaultWorkspaceBars: TWorkspaceBars;
function WorkspaceBarVisible(const ABars: TWorkspaceBars; ABar: TWorkspaceBar): Boolean;
function ToggleWorkspaceBar(const ABars: TWorkspaceBars; ABar: TWorkspaceBar): TWorkspaceBars;

implementation

function PanelDriveRoot(const APath: string): string;
var
  Drive: string;
begin
  Drive := ExtractFileDrive(APath.Trim);
  if Drive = '' then
    Exit('');
  if Drive.EndsWith('\') then
    Result := Drive
  else
    Result := Drive + '\';
end;

function DefaultWorkspaceBars: TWorkspaceBars;
begin
  Result := [Low(TWorkspaceBar)..High(TWorkspaceBar)];
end;

function WorkspaceBarVisible(const ABars: TWorkspaceBars; ABar: TWorkspaceBar): Boolean;
begin
  Result := ABar in ABars;
end;

function ToggleWorkspaceBar(const ABars: TWorkspaceBars; ABar: TWorkspaceBar): TWorkspaceBars;
begin
  Result := ABars;
  if ABar in Result then
    Exclude(Result, ABar)
  else
    Include(Result, ABar);
end;

function ResolvePanelRole(const AId, AActiveId: string; const APanelIds: TArray<string>): string;
begin
  if AId = 'active' then
    Exit(AActiveId);
  if AId <> 'peer' then
    Exit(AId);
  Result := '';
  if Length(APanelIds) <> 2 then
    Exit;
  if APanelIds[0] = AActiveId then
    Result := APanelIds[1]
  else if APanelIds[1] = AActiveId then
    Result := APanelIds[0];
end;

function PanelSwitchDestination(const ABindings: TArray<TSkinBinding>;
  const AKey, AActiveId: string; const APanelIds: TArray<string>): string;
const
  CommandIds: array[0..1] of string = ('panel.next', 'panel.previous');
  Steps: array[0..1] of Integer = (1, -1);
var
  Binding: TSkinBinding;
  CommandIndex, PanelIndex: Integer;
begin
  Result := '';
  if (AKey = '') or (Length(APanelIds) < 2) then
    Exit;
  for Binding in ABindings do
    if SameText(Binding.Key, AKey) then
      for CommandIndex := Low(CommandIds) to High(CommandIds) do
        if Binding.CommandId = CommandIds[CommandIndex] then
        begin
          for PanelIndex := 0 to High(APanelIds) do
            if APanelIds[PanelIndex] = AActiveId then
              Exit(APanelIds[(PanelIndex + Steps[CommandIndex] + Length(APanelIds)) mod Length(APanelIds)]);
          Exit(APanelIds[0]);
        end;
end;

constructor TWorkspacePresenter.Create(const AView: IWorkspaceView; const ASource: ISkinSource);
begin
  inherited Create;
  FView := AView;
  FSource := ASource;
end;

function TWorkspacePresenter.LoadSkin(const AFileName: string): Boolean;
var
  Skin: TSkinDefinition;
begin
  Result := False;
  try
    Skin := FSource.Load(AFileName);
    try
      FView.MountSkin(Skin);
      Result := True;
    finally
      Skin.Free;
    end;
  except
    on Error: Exception do
      FView.ShowSkinError(Error.Message);
  end;
end;

procedure TWorkspaceActivity.Activate(const AFrameId: string);
begin
  if SameText(FActiveId, AFrameId) then
    Exit;
  FActiveId := AFrameId;
  if Assigned(FOnChange) then
    FOnChange;
end;

function TWorkspaceActivity.ActiveFrameId: string;
begin
  Result := FActiveId;
end;

end.
