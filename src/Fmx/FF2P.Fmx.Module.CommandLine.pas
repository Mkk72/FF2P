unit FF2P.Fmx.Module.CommandLine;

interface

uses
  System.SysUtils,
  FF2P.Fmx.Composition,
  FF2P.Presentation.CommandLine,
  FF2P.Storage.SettingsIni;

// The command line under the panels.
procedure ConfigureCommandLine(AContext: TWorkspaceContext);

implementation

procedure ConfigureCommandLine(AContext: TWorkspaceContext);
var
  Launcher: TCommandLauncher;
  ShowConsole: TProc;
begin
  Launcher := AContext.Profile.Commands(AContext.Host, ShowConsole);
  AContext.Form.ConfigureCommandLine(TCommandLineHistoryIni.Create(AContext.Profile.SettingsName),
    Launcher, ShowConsole);
end;

end.
