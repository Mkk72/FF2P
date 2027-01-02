unit FF2P.Fmx.Modules;

interface

uses
  FF2P.Fmx.Composition,
  FF2P.Fmx.Module.Bookmarks,
  FF2P.Fmx.Module.Clipboard,
  FF2P.Fmx.Module.CommandLine,
  FF2P.Fmx.Module.FileCommands,
  FF2P.Fmx.Module.Panels,
  FF2P.Fmx.Module.Programs,
  FF2P.Fmx.Module.Search,
  FF2P.Fmx.Module.SystemCaret,
  FF2P.Fmx.Module.Toolbar;

const
  // A new function of the program is a new unit and a line here; the startup code stays as it is.
  // The registry keeps the first handler of a command, so the order matters for equal identifiers.
  WorkspaceModules: array[0..8] of TWorkspaceModule = (
    ConfigureFileCommands,
    ConfigureBookmarks,
    ConfigurePanels,
    ConfigureToolbar,
    ConfigureSearch,
    ConfigurePrograms,
    ConfigureClipboard,
    ConfigureCommandLine,
    ConfigureSystemCaret);

implementation

end.
