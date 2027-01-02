unit FF2P.Fmx.Module.FileCommands;

interface

uses
  System.SysUtils,
  System.IOUtils,
  FMX.Forms,
  FF2P.Core.ArchiveFileSystem,
  FF2P.Core.CommandRegistry,
  FF2P.Core.FileClipboard,
  FF2P.Core.FileCommandContext,
  FF2P.Core.FileCommands,
  FF2P.Core.FilePorts,
  FF2P.Core.Operations,
  FF2P.Fmx.Composition,
  FF2P.Fmx.CopyPanels,
  FF2P.Fmx.FileConflictDialog,
  FF2P.Fmx.FileOperationDialog,
  FF2P.Fmx.FileWindows,
  FF2P.Fmx.Files,
  FF2P.Fmx.FrameHost,
  FF2P.Fmx.Main,
  FF2P.Fmx.QueuePanel,
  FF2P.Presentation.Actions,
  FF2P.Presentation.Copy,
  FF2P.Presentation.CopyJobs,
  FF2P.Presentation.FileClipboard,
  FF2P.Presentation.FileDrag,
  FF2P.Presentation.FilePanel,
  FF2P.Presentation.Language,
  FF2P.Presentation.MultiRename,
  FF2P.Presentation.Skin,
  FF2P.Presentation.Workspace,
  FF2P.Storage.MultiRenameTemplates,
  FF2P.Windows.ArchiveFileSystem,
  FF2P.Windows.ArchiveWrite,
  FF2P.Windows.Archives,
  FF2P.Windows.Conflicts,
  FF2P.Windows.FileClipboard,
  FF2P.Windows.FileCopy,
  FF2P.Windows.PluginFiles,
  FF2P.Windows.PluginHost,
  FF2P.Windows.ShellFiles,
  FF2P.Windows.ShellSession;

// Copy, move, delete, rename, the queue panel and the file clipboard.
procedure ConfigureFileCommands(AContext: TWorkspaceContext);

implementation

procedure Configure(AForm: TWorkspaceForm; AHost: TFrameHost; AActivity: TWorkspaceActivity;
  const AProfile: TStartupProfile; const AShellSettings: TShellSettings; const ALanguage: IUiLanguage;
  AActions: TCommandRegistry<TSkinBinding, TNoOutput>;
  const AArchiveCatalog: IArchiveCatalog; APluginHost: TPluginHost);
var
  Settings: TShellSettings;
  MultiSettings: TShellSettings;
  Registry: TCommandRegistry<TFileCommandContext, TNoOutput>;
  Dispatcher: ICommandDispatcher<TFileCommandContext, TNoOutput>;
  Copy: TWorkspaceCopyPresenter;
  QueuePanel: TQueuePanelFrame;
  Spec: TFileCommandSpec;
  Prompt: IFileCommandPrompt;
  Frame: TFilePanelFrame;
  Clipboard: IFileClipboard;
  MultiExecutor: IMultiRenameExecutor;
  Templates: TArray<TMultiRenameTemplate>;
  ArchiveWriter: TArchiveWriter;
  WFXCopy: TWFXFileCopy;
  WFXDelete: TWFXFileDelete;
begin
  Settings := AShellSettings;
  Registry := TCommandRegistry<TFileCommandContext, TNoOutput>.Create;
  Dispatcher := Registry;
  ArchiveWriter := TArchiveWriter.Create(
    TWindowsArchiveEngine.Create(ExtractFilePath(ParamStr(0))), AArchiveCatalog);
  WFXCopy := TWFXFileCopy.Create(TArchiveWriteFileCopy.Create(
    TArchiveAwareFileCopy.Create(
      TFileCopyRouter.Create(TShellFileOperations.Create(Settings),
        TCopyFileEx.Create(Settings)), AArchiveCatalog), ArchiveWriter), APluginHost);
  WFXDelete := TWFXFileDelete.Create(
    TArchiveWriteFileDelete.Create(TShellFileOperations.Create(Settings),
      ArchiveWriter), APluginHost);
  Registry.RegisterCommand(CopyFilesCommandId, TCopyFiles.Create(WFXCopy));
  Registry.RegisterCommand(MoveFilesCommandId, TMoveFiles.Create(
    TWFXFileMove.Create(TArchiveWriteFileMove.Create(
      TShellFileOperations.Create(Settings), ArchiveWriter), APluginHost,
      WFXCopy, WFXDelete)));
  Registry.RegisterCommand(DeleteFilesCommandId, TDeleteFiles.Create(WFXDelete));
  Registry.RegisterCommand(DeletePermanentCommandId, TDeleteFiles.Create(
    TWFXFileDelete.Create(TArchiveWriteFileDelete.Create(
      TShellFileOperations.Create(Settings), ArchiveWriter), APluginHost),
    ddPermanent));
  Registry.RegisterCommand(RenameFileCommandId, TRenameFile.Create(TShellFileOperations.Create(Settings)));
  Registry.RegisterCommand(CreateDirectoryCommandId, TCreateDirectory.Create(TShellFileOperations.Create(Settings)));
  Registry.RegisterCommand(CreateTextFileCommandId, TCreateTextFile.Create(TShellFileOperations.Create(Settings)));
  Registry.RegisterCommand(CreateShortcutCommandId, TCreateShortcut.Create(TShellFileOperations.Create(Settings)));
  Registry.RegisterCommand(ShowPropertiesCommandId, TShowProperties.Create(TShellFileOperations.Create(Settings)));
  Registry.RegisterCommand(SetAttributesCommandId, TSetAttributes.Create(TShellFileOperations.Create(Settings)));
  Prompt := TFileCommandPrompt.Create(AForm, ALanguage, AProfile.ShowFileDialog, AHost.TryCursorEntry);
  Copy := TWorkspaceCopyPresenter.Create(AForm, TWorkspaceCopyPanels.Create(AHost, AActivity),
    TCopyJobs.Create(Dispatcher), Prompt, nil,
    TFileConflictPrompt.Create(Application.MainForm, ALanguage),
    TWindowsConflictMetadata.Create, ALanguage,
    procedure(APath: string)
    var
      ErrorText: string;
    begin
      if not OpenEditorFile(ALanguage, AProfile.SettingsName, APath, APath, ErrorText) then
        AForm.ShowCopyStatus(ErrorText)
      else if Assigned(AProfile.EditorOpened) then
        AProfile.EditorOpened(APath);
    end);
  AForm.ConfigureCopy(Copy);
  MultiSettings := Settings;
  MultiSettings.UiMode := suHeadless;
  MultiExecutor := TMultiRenameExecutor.Create(TShellFileOperations.Create(MultiSettings));
  Templates := LoadMultiRenameTemplates(TPath.Combine(ExtractFilePath(ParamStr(0)),
    'presets\total-commander\rename-patterns'));
  AForm.ConfigureMultiRename(MultiExecutor, Templates);
  QueuePanel := TQueuePanelFrame.Create(AForm);
  AForm.ConfigureQueuePanel(QueuePanel);
  QueuePanel.Attach(CreateQueueControl(Copy), ALanguage);
  for Frame in AHost.FileFrames do
  begin
    Frame.OnDropFiles :=
      procedure(const ARequest: TFileDragRequest; const ATargetPanelId: string;
        const ADestination: TFileLocation)
      begin
        Copy.DropFiles(ARequest, ATargetPanelId, ADestination);
      end;
    Frame.ConfigureInlineRename(
      procedure(const APanelId, ANewName: string)
      begin
        Copy.InvokeInlineRename(APanelId, ANewName);
      end);
  end;
  for Spec in FileCommandSpecs do
    AActions.RegisterCommand(Spec.Id, TBindingAction.Create(
    procedure(const ABinding: TSkinBinding)
    begin
      Copy.Invoke(ABinding);
    end));
  Clipboard := TWindowsFileClipboard.Create;
  AActions.RegisterCommand(ClipboardCopyCommandId, TFileClipboardCopyAction.Create(
    AHost.SelectedEntries, Clipboard, False,
    UiText(ALanguage, 'clipboard.no_entries', 'Select a file or folder'),
    UiText(ALanguage, 'clipboard.copied', 'Copied to clipboard: %d')));
  AActions.RegisterCommand(ClipboardCutCommandId, TFileClipboardCopyAction.Create(
    AHost.SelectedEntries, Clipboard, True,
    UiText(ALanguage, 'clipboard.no_entries', 'Select a file or folder'),
    UiText(ALanguage, 'clipboard.cut', 'Cut to clipboard: %d')));
  AActions.RegisterCommand(ClipboardPasteCommandId, TFileClipboardPasteAction.Create(
    Clipboard,
    function: string
    begin
      Result := AActivity.ActiveId;
    end,
    function: TFileLocation
    var
      Panel: TFilePanelPresenter;
    begin
      Panel := AHost.FindFilePanel(AActivity.ActiveId);
      if Assigned(Panel) then
        Result := Panel.CurrentLocation
      else
        Result := Default(TFileLocation);
    end,
    procedure(const ARequest: TFileDragRequest; const APanelId: string;
      const ADestination: TFileLocation)
    begin
      Copy.DropFiles(ARequest, APanelId, ADestination);
    end,
    UiText(ALanguage, 'clipboard.paste_empty', 'The clipboard has no files'),
    UiText(ALanguage, 'clipboard.pasted', 'Pasted: %d')));
end;

procedure ConfigureFileCommands(AContext: TWorkspaceContext);
begin
  Configure(AContext.Form, AContext.Host, AContext.ActivityObject, AContext.Profile,
    AContext.ShellSettings, AContext.Settings.Language, AContext.Actions,
    AContext.ArchiveCatalog, AContext.PluginHost);
end;

end.
