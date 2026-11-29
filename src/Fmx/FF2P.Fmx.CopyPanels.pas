unit FF2P.Fmx.CopyPanels;

interface

uses
  FF2P.Core.FilePorts,
  FF2P.Presentation.Copy,
  FF2P.Presentation.FilePanel,
  FF2P.Presentation.Skin,
  FF2P.Presentation.Workspace,
  FF2P.Fmx.FrameHost;

type
  TWorkspaceCopyPanels = class(TInterfacedObject, IWorkspaceCopyPanels)
  private
    FHost: TFrameHost;
    FActivity: TWorkspaceActivity;
  public
    constructor Create(AHost: TFrameHost; AActivity: TWorkspaceActivity);
    function Bindings: TArray<TSkinBinding>;
    function ActivePanelId: string;
    function FilePanelIds: TArray<string>;
    function TrySnapshot(const APanelId: string; out APanel: TCopyPanelSnapshot): Boolean;
    function TryResolveDestination(const APanelId, APath: string; out ALocation: TFileLocation): Boolean;
    procedure RefreshDestination(const APanelId: string; const ADestination: TFileLocation);
  end;

implementation

uses
  System.SysUtils, FF2P.Windows.Paths;

constructor TWorkspaceCopyPanels.Create(AHost: TFrameHost; AActivity: TWorkspaceActivity);
begin
  inherited Create;
  FHost := AHost;
  FActivity := AActivity;
end;

function TWorkspaceCopyPanels.Bindings: TArray<TSkinBinding>;
begin
  Result := FHost.Bindings;
end;

function TWorkspaceCopyPanels.ActivePanelId: string;
begin
  Result := FActivity.ActiveId;
end;

function TWorkspaceCopyPanels.FilePanelIds: TArray<string>;
begin
  Result := FHost.FilePanelIds;
end;

function TWorkspaceCopyPanels.TrySnapshot(const APanelId: string; out APanel: TCopyPanelSnapshot): Boolean;
var
  Panel: TFilePanelPresenter;
begin
  APanel := Default(TCopyPanelSnapshot);
  Panel := FHost.FindFilePanel(APanelId);
  Result := Assigned(Panel) and not Panel.SearchActive;
  if Result then
  begin
    APanel.Directory := Panel.CurrentLocation;
    APanel.Selected := Panel.SelectedLocations;
    APanel.SelectedEntries := Panel.SelectedEntries;
    Panel.TryCursorEntry(APanel.CursorEntry);
  end;
end;

function TWorkspaceCopyPanels.TryResolveDestination(const APanelId, APath: string;
  out ALocation: TFileLocation): Boolean;
var
  Panel: TFilePanelPresenter;
begin
  ALocation := Default(TFileLocation);
  Panel := FHost.FindFilePanel(APanelId);
  Result := Assigned(Panel) and Panel.ResolveDestination(APath, ALocation);
  if Result then
    try
      RequireLocalPath(ALocation);
    except
      on EArgumentException do
        Result := False;
    end;
end;

procedure TWorkspaceCopyPanels.RefreshDestination(const APanelId: string; const ADestination: TFileLocation);
var
  Panel: TFilePanelPresenter;
begin
  Panel := FHost.FindFilePanel(APanelId);
  if Assigned(Panel) then
    Panel.RefreshIfCurrent(ADestination);
end;

end.
