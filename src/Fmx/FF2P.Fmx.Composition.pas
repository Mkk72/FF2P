unit FF2P.Fmx.Composition;

interface

uses
  System.SysUtils,
  System.IOUtils,
  FMX.Platform.Win,
  FF2P.Core.ArchiveFileSystem,
  FF2P.Core.Bookmarks,
  FF2P.Core.CommandRegistry,
  FF2P.Core.FilePorts,
  FF2P.Core.Operations,
  FF2P.Fmx.FileOperationDialog,
  FF2P.Fmx.FrameHost,
  FF2P.Fmx.Main,
  FF2P.Fmx.QuickFolders,
  FF2P.Presentation.Actions,
  FF2P.Presentation.Bookmarks,
  FF2P.Presentation.ClipboardSave,
  FF2P.Presentation.CommandLine,
  FF2P.Presentation.FileView,
  FF2P.Presentation.Skin,
  FF2P.Presentation.SplitRatio,
  FF2P.Presentation.Workspace,
  FF2P.Storage.WorkspaceSettings,
  FF2P.Windows.PluginHost,
  FF2P.Windows.ShellSession;

type
  TCommandLauncherFactory = reference to function(AHost: TFrameHost;
    out AShowConsole: TProc): TCommandLauncher;

  // Everything that differs between the user's program and an isolated run.
  // The composition root receives it and never asks which of them is running.
  TStartupProfile = record
    SettingsName: string;
    // Empty: no per-user stores and no first-run bookmarks.
    ProfileDirectory: string;
    // Not empty: file operations may change only this directory.
    MutationRoot: string;
    // Shell dialogs, system menus and folder watching of the user's desktop.
    Interactive: Boolean;
    LoadSettings: Boolean;
    StartupError: string;
    BookmarkStore: IBookmarkStore;
    QuickStore: TQuickBookmarkStoreFactory;
    Aliases: IAliasTargets;
    ViewStore: IFileViewStore;
    // Optional: nil shows the real modal dialog.
    ShowFileDialog: TFileDialogModal;
    // Optional: called after a created text file was opened in the editor.
    EditorOpened: TProc<string>;
    ClipboardWriter: TProc<string>;
    ClipboardReader: IClipboardSaveReader;
    Clock: TFunc<TDateTime>;
    Commands: TCommandLauncherFactory;
  end;

  // Services shared by the workspace modules while the program is being composed.
  TWorkspaceContext = class
  public
    Profile: TStartupProfile;
    Settings: TWorkspaceSettings;
    Form: TWorkspaceForm;
    Host: TFrameHost;
    ActivityObject: TWorkspaceActivity;
    Activity: IPanelActivity;
    Actions: TCommandRegistry<TSkinBinding, TNoOutput>;
    Dispatcher: IActionDispatcher;
    SplitRatios: ISplitRatioStore;
    Bookmarks: IBookmarks;
    Navigate: TBookmarkNavigation;
    ArchiveCatalog: IArchiveCatalog;
    PluginHost: TPluginHost;
    // A file next to the settings file.
    function ProfileFile(const AName: string): string;
    function ShellSettings: TShellSettings;
  end;

  // Registers the commands and frames of one function of the program.
  TWorkspaceModule = procedure(AContext: TWorkspaceContext);

// A file or folder next to the program.
function ProgramFile(const AName: string): string;

implementation

function ProgramFile(const AName: string): string;
begin
  Result := TPath.Combine(ExtractFilePath(ParamStr(0)), AName);
end;

function TWorkspaceContext.ProfileFile(const AName: string): string;
begin
  Result := TPath.Combine(ExtractFileDir(Profile.SettingsName), AName);
end;

function TWorkspaceContext.ShellSettings: TShellSettings;
begin
  Result := Default(TShellSettings);
  Result.MutationRoot := Profile.MutationRoot;
  if Profile.Interactive then
  begin
    Result.UiMode := suInteractive;
    Result.OwnerWindow := WindowHandleToPlatform(Form.Handle).Wnd;
  end;
end;

end.
