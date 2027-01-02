unit FF2P.Fmx.Module.Toolbar;

interface

uses
  System.SysUtils,
  System.Classes,
  System.IOUtils,
  FMX.DialogService,
  FF2P.Fmx.ActionBar,
  FF2P.Fmx.Composition,
  FF2P.Fmx.FrameHost,
  FF2P.Fmx.Main,
  FF2P.Presentation.Skin,
  FF2P.Presentation.Toolbar,
  FF2P.Storage.ToolbarJson,
  FF2P.Storage.ToolbarTcImport,
  FF2P.Windows.Toolbar;

// The action bar and what its buttons run.
procedure ConfigureToolbar(AContext: TWorkspaceContext);

implementation

procedure ConfigureToolbar(AContext: TWorkspaceContext);
var
  Host: TFrameHost;
  ImportCommander: Boolean;
  ToolbarRuns: array[TToolbarKind] of TToolbarRun;
begin
  Host := AContext.Host;
  ImportCommander := AContext.Profile.Interactive;
  ToolbarRuns[tkProgram] := RunToolbarProgram;
  ToolbarRuns[tkWindows] := RunToolbarWindows;
  ToolbarRuns[tkFF2P] :=
    procedure(const AItem: TToolbarItem)
    var
      Command: TToolbarItem;
    begin
      Command := AItem;
      // A command may replace the skin or close the window that owns the toolbar.
      TThread.ForceQueue(nil,
        procedure
        begin
          if not Assigned(WorkspaceForm) then
            Exit;
          try
            WorkspaceForm.RunToolbarCommand(Command);
          except
            on Error: Exception do
              TDialogService.ShowMessage(Error.Message);
          end;
        end);
    end;
  Host.RegisterFrameType('actions.bar', TActionBarFactory.Create(AContext.Dispatcher,
    function: TArray<TSkinBinding>
    begin
      Result := Host.Bindings;
    end, TToolbarJson.Create(AContext.ProfileFile('toolbars')),
    function: TArray<TToolbarChoice>
    begin
      Result := WindowsToolbarChoices + WorkspaceForm.ToolbarChoices;
    end,
    procedure(const AItem: TToolbarItem)
    begin
      ToolbarRuns[AItem.Kind](AItem);
    end, AContext.Settings.Language,
    function: TArray<TToolbarItem>
    begin
      Result := nil;
      if ImportCommander then
        Result := ReadCommanderToolbars(TPath.Combine(
          GetEnvironmentVariable('ProgramFiles(x86)'), 'Total Commander'));
    end));
end;

end.
