unit FF2P.Fmx.Module.Programs;

interface

uses
  System.SysUtils,
  FF2P.Core.ArchiveFileSystem,
  FF2P.Core.CommandRegistry,
  FF2P.Core.FilePorts,
  FF2P.Core.FileSearch,
  FF2P.Core.Operations,
  FF2P.Fmx.Composition,
  FF2P.Fmx.FileWindows,
  FF2P.Fmx.Files,
  FF2P.Fmx.FrameHost,
  FF2P.Fmx.Main,
  FF2P.Fmx.ViewerForm,
  FF2P.Presentation.ExternalPrograms,
  FF2P.Presentation.FilePanel,
  FF2P.Presentation.FileVerbs,
  FF2P.Presentation.FileViewer,
  FF2P.Presentation.Language,
  FF2P.Presentation.Skin,
  FF2P.Storage.SettingsIni,
  FF2P.Windows.ArchiveFileSystem,
  FF2P.Windows.ExternalPrograms,
  FF2P.Windows.Paths,
  FF2P.Windows.PluginHost,
  FF2P.Windows.ShellFiles,
  FF2P.Windows.ShellSession;

// Viewing, editing and running files.
procedure ConfigurePrograms(AContext: TWorkspaceContext);

implementation

procedure RegisterVerbs(AHost: TFrameHost; AActions: TCommandRegistry<TSkinBinding, TNoOutput>;
  const AShellSettings: TShellSettings; const ALanguage: IUiLanguage;
  const AArchiveCatalog: IArchiveCatalog);
var
  VerbLauncher: IFileVerbLauncher;
begin
  VerbLauncher := TArchiveAwareFileVerbLauncher.Create(
    TShellFileVerbLauncher.Create(AShellSettings), AArchiveCatalog);
  AActions.RegisterCommand(OpenWithCommandId, TFileVerbAction.Create(
    AHost.TryCursorEntry, VerbLauncher, 'openas',
    UiText(ALanguage, 'external.file_required', 'Place the cursor on a file')));
  AActions.RegisterCommand(RunAsCommandId, TFileVerbAction.Create(
    AHost.TryCursorEntry, VerbLauncher, 'runas',
    UiText(ALanguage, 'external.file_required', 'Place the cursor on a file')));
  AActions.RegisterCommand(RunAsUserCommandId, TFileVerbAction.Create(
    AHost.TryCursorEntry, VerbLauncher, 'runasuser',
    UiText(ALanguage, 'external.file_required', 'Place the cursor on a file')));
end;

procedure Configure(AForm: TWorkspaceForm; AHost: TFrameHost;
  AActions: TCommandRegistry<TSkinBinding, TNoOutput>; const ASettingsName: string;
  const ALanguage: IUiLanguage; const AArchiveCatalog: IArchiveCatalog;
  APluginHost: TPluginHost);
var
  Launcher: IExternalProgramLauncher;
  MessageText: string;
begin
  Launcher := TWindowsExternalProgramLauncher.Create(ExtractFileDir(ParamStr(0)));
  MessageText := UiText(ALanguage, 'external.file_required', 'Place the cursor on a file');
  AActions.RegisterCommand(ViewFileCommandId,
    TFileViewerAction.Create(AHost.TryCursorEntry, AArchiveCatalog,
      function(const ALocalPath, ADisplayPath: string;
        out AError: string): Boolean
      var
        Frame: TFilePanelFrame;
        Panel: TFilePanelPresenter;
        SearchText: string;
        SearchOptions: TContentSearchOptions;
        SearchMatchCase: Boolean;
      begin
        SearchText := '';
        SearchOptions := Default(TContentSearchOptions);
        SearchMatchCase := False;
        Frame := AHost.ActiveFileFrame;
        if Assigned(Frame) then
        begin
          Panel := AHost.FilePanelForList(Frame.DetailGrid);
          if Assigned(Panel) and Panel.SearchActive then
          begin
            SearchText := Panel.SearchText;
            SearchOptions := Panel.SearchContentOptions;
            SearchMatchCase := Panel.SearchMatchCase;
          end;
        end;
        Result := OpenViewerFile(ALanguage, ASettingsName, ALocalPath,
          ADisplayPath, SearchText, SearchOptions, SearchMatchCase, APluginHost, AError);
      end, MessageText));
  AActions.RegisterCommand(EditFileCommandId,
    TFileViewerAction.Create(AHost.TryCursorEntry, AArchiveCatalog,
      function(const ALocalPath, ADisplayPath: string; out AError: string): Boolean
      begin
        Result := OpenEditorFile(ALanguage, ASettingsName, ALocalPath, ADisplayPath, AError);
      end, MessageText));
  AActions.RegisterCommand(ViewExternalCommandId,
    TFileViewerAction.Create(AHost.TryCursorEntry, AArchiveCatalog,
      function(const ALocalPath, ADisplayPath: string; out AError: string): Boolean
      var
        Outcome: TOperationOutcome;
      begin
        Outcome := Launcher.Launch(LoadExternalProgramSettings(ASettingsName).Viewer,
          LocalLocation(ALocalPath));
        AError := Outcome.MessageText;
        Result := Outcome.Status = osSucceeded;
      end, MessageText));
  AActions.RegisterCommand(EditExternalCommandId,
    TExternalProgramAction.CreateDynamic(AHost.TryCursorEntry, Launcher,
      function: string
      var Viewer, Editor: string;
      begin
        LoadExternalProgramPaths(ASettingsName, Viewer, Editor);
        Result := Editor;
      end, MessageText));
  AForm.ConfigureActions(AActions);
  AForm.ConfirmClose := ConfirmOpenEditors;
end;

procedure ConfigurePrograms(AContext: TWorkspaceContext);
begin
  RegisterVerbs(AContext.Host, AContext.Actions, AContext.ShellSettings,
    AContext.Settings.Language, AContext.ArchiveCatalog);
  Configure(AContext.Form, AContext.Host, AContext.Actions, AContext.Profile.SettingsName,
    AContext.Settings.Language, AContext.ArchiveCatalog, AContext.PluginHost);
end;

end.
