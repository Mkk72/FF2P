program FF2PHeadlessSmoke;

{$APPTYPE CONSOLE}

uses
  System.SysUtils,
  FF2P.Core.Operations in '..\..\src\Core\FF2P.Core.Operations.pas',
  FF2P.Core.CommandSlot in '..\..\src\Core\FF2P.Core.CommandSlot.pas',
  FF2P.Core.FilePorts in '..\..\src\Core\FF2P.Core.FilePorts.pas',
  FF2P.Core.FileSearch in '..\..\src\Core\FF2P.Core.FileSearch.pas',
  FF2P.Core.SearchText in '..\..\src\Core\FF2P.Core.SearchText.pas',
  FF2P.Smoke.Temp in 'FF2P.Smoke.Temp.pas',
  FF2P.Presentation.Commands in '..\..\src\Presentation\FF2P.Presentation.Commands.pas',
  FF2P.Core.CommandRegistry in '..\..\src\Core\FF2P.Core.CommandRegistry.pas',
  FF2P.Core.FileCommandContext in '..\..\src\Core\FF2P.Core.FileCommandContext.pas',
  FF2P.Core.FileCommands in '..\..\src\Core\FF2P.Core.FileCommands.pas',
  FF2P.Core.FileCompare in '..\..\src\Core\FF2P.Core.FileCompare.pas',
  FF2P.Core.Archives in '..\..\src\Core\FF2P.Core.Archives.pas',
  FF2P.Core.Signatures in '..\..\src\Core\FF2P.Core.Signatures.pas',
  FF2P.Presentation.FileViewer in '..\..\src\Presentation\FF2P.Presentation.FileViewer.pas',
  FF2P.Core.ArchiveFileSystem in '..\..\src\Core\FF2P.Core.ArchiveFileSystem.pas',
  FF2P.Core.Lister in '..\..\src\Core\FF2P.Core.Lister.pas',
  FF2P.Core.Markdown in '..\..\src\Core\FF2P.Core.Markdown.pas',
  FF2P.Core.SyntaxHighlight in '..\..\src\Core\FF2P.Core.SyntaxHighlight.pas',
  FF2P.Core.Html in '..\..\src\Core\FF2P.Core.Html.pas',
  FF2P.Core.StructuredFormat in '..\..\src\Core\FF2P.Core.StructuredFormat.pas',
  FF2P.Core.ViewerZoom in '..\..\src\Core\FF2P.Core.ViewerZoom.pas',
  FF2P.Windows.Paths in '..\..\src\Platform\Windows\FF2P.Windows.Paths.pas',
  FF2P.Windows.FileSources in '..\..\src\Platform\Windows\FF2P.Windows.FileSources.pas',
  FF2P.Windows.NetworkDrives in '..\..\src\Platform\Windows\FF2P.Windows.NetworkDrives.pas',
  FF2P.Windows.ArchiveSearch in '..\..\src\Platform\Windows\FF2P.Windows.ArchiveSearch.pas',
  FF2P.Windows.ArchiveWrite in '..\..\src\Platform\Windows\FF2P.Windows.ArchiveWrite.pas',
  FF2P.Windows.ArchiveFileSystem in '..\..\src\Platform\Windows\FF2P.Windows.ArchiveFileSystem.pas',
  FF2P.Windows.VerifiedSources in '..\..\src\Platform\Windows\FF2P.Windows.VerifiedSources.pas',
  FF2P.Windows.FileDrag in '..\..\src\Platform\Windows\FF2P.Windows.FileDrag.pas',
  FF2P.Windows.IsoImage in '..\..\src\Platform\Windows\FF2P.Windows.IsoImage.pas',
  FF2P.Windows.Archives in '..\..\src\Platform\Windows\FF2P.Windows.Archives.pas',
  FF2P.Windows.Everything in '..\..\src\Platform\Windows\FF2P.Windows.Everything.pas',
  FF2P.Windows.PluginApi in '..\..\src\Platform\Windows\FF2P.Windows.PluginApi.pas',
  FF2P.Windows.PluginHost in '..\..\src\Platform\Windows\FF2P.Windows.PluginHost.pas',
  FF2P.Windows.PluginFiles in '..\..\src\Platform\Windows\FF2P.Windows.PluginFiles.pas',
  FF2P.Windows.NtfsPermissions in '..\..\src\Platform\Windows\FF2P.Windows.NtfsPermissions.pas',
  FF2P.Windows.Djvu in '..\..\src\Platform\Windows\FF2P.Windows.Djvu.pas',
  FF2P.Windows.ShellProgress in '..\..\src\Platform\Windows\FF2P.Windows.ShellProgress.pas',
  FF2P.Windows.ShellSession in '..\..\src\Platform\Windows\FF2P.Windows.ShellSession.pas',
  FF2P.Windows.ShellFiles in '..\..\src\Platform\Windows\FF2P.Windows.ShellFiles.pas',
  FF2P.Smoke.Cases in 'FF2P.Smoke.Cases.pas',
  FF2P.Smoke.CommandCases in 'FF2P.Smoke.CommandCases.pas',
  FF2P.Presentation.Skin in '..\..\src\Presentation\FF2P.Presentation.Skin.pas',
  FF2P.Presentation.Toolbar in '..\..\src\Presentation\FF2P.Presentation.Toolbar.pas',
  FF2P.Presentation.Actions in '..\..\src\Presentation\FF2P.Presentation.Actions.pas',
  FF2P.Presentation.ExternalPrograms in '..\..\src\Presentation\FF2P.Presentation.ExternalPrograms.pas',
  FF2P.Presentation.CommandLine in '..\..\src\Presentation\FF2P.Presentation.CommandLine.pas',
  FF2P.Presentation.SplitRatio in '..\..\src\Presentation\FF2P.Presentation.SplitRatio.pas',
  FF2P.Presentation.Workspace in '..\..\src\Presentation\FF2P.Presentation.Workspace.pas',
  FF2P.Presentation.Cancellation in '..\..\src\Presentation\FF2P.Presentation.Cancellation.pas',
  FF2P.Presentation.Drives in '..\..\src\Presentation\FF2P.Presentation.Drives.pas',
  FF2P.Presentation.DriveList in '..\..\src\Presentation\FF2P.Presentation.DriveList.pas',
  FF2P.Core.TextDocument in '..\..\src\Core\FF2P.Core.TextDocument.pas',
  FF2P.Core.TextEdits in '..\..\src\Core\FF2P.Core.TextEdits.pas',
  FF2P.Core.TextReplace in '..\..\src\Core\FF2P.Core.TextReplace.pas',
  FF2P.Presentation.TextPosition in '..\..\src\Presentation\FF2P.Presentation.TextPosition.pas',
  FF2P.Presentation.TextEncoding in '..\..\src\Presentation\FF2P.Presentation.TextEncoding.pas',
  FF2P.Presentation.WindowPlacement in '..\..\src\Presentation\FF2P.Presentation.WindowPlacement.pas',
  FF2P.Presentation.DocumentPalette in '..\..\src\Presentation\FF2P.Presentation.DocumentPalette.pas',
  FF2P.Storage.WindowPlacement in '..\..\src\Storage\FF2P.Storage.WindowPlacement.pas',
  FF2P.Presentation.TextEditor in '..\..\src\Presentation\FF2P.Presentation.TextEditor.pas',
  FF2P.Storage.TextFile in '..\..\src\Storage\FF2P.Storage.TextFile.pas',
  FF2P.Smoke.TextEditorCases in 'FF2P.Smoke.TextEditorCases.pas',
  FF2P.Presentation.NetworkConnections in '..\..\src\Presentation\FF2P.Presentation.NetworkConnections.pas',
  FF2P.Storage.NetworkConnectionsIni in '..\..\src\Storage\FF2P.Storage.NetworkConnectionsIni.pas',
  FF2P.Presentation.TransferConflicts in '..\..\src\Presentation\FF2P.Presentation.TransferConflicts.pas',
  FF2P.Presentation.JobManager in '..\..\src\Presentation\FF2P.Presentation.JobManager.pas',
  FF2P.Presentation.NameEdit in '..\..\src\Presentation\FF2P.Presentation.NameEdit.pas',
  FF2P.Presentation.FileDrag in '..\..\src\Presentation\FF2P.Presentation.FileDrag.pas',
  FF2P.Core.FileSelection in '..\..\src\Core\FF2P.Core.FileSelection.pas',
  FF2P.Presentation.Selection in '..\..\src\Presentation\FF2P.Presentation.Selection.pas',
  FF2P.Presentation.FileView in '..\..\src\Presentation\FF2P.Presentation.FileView.pas',
  FF2P.Storage.FileViewJson in '..\..\src\Storage\FF2P.Storage.FileViewJson.pas',
  FF2P.Presentation.FolderTabs in '..\..\src\Presentation\FF2P.Presentation.FolderTabs.pas',
  FF2P.Presentation.FilePanel in '..\..\src\Presentation\FF2P.Presentation.FilePanel.pas',
  FF2P.Windows.Aliases in '..\..\src\Platform\Windows\FF2P.Windows.Aliases.pas',
  FF2P.Storage.AliasesJson in '..\..\src\Storage\FF2P.Storage.AliasesJson.pas',
  FF2P.Windows.Navigation in '..\..\src\Platform\Windows\FF2P.Windows.Navigation.pas',
  FF2P.Windows.ExternalPrograms in '..\..\src\Platform\Windows\FF2P.Windows.ExternalPrograms.pas',
  FF2P.Smoke.WindowsCases in 'FF2P.Smoke.WindowsCases.pas',
  FF2P.Core.Bookmarks in '..\..\src\Core\FF2P.Core.Bookmarks.pas',
  FF2P.Core.SystemInfo in '..\..\src\Core\FF2P.Core.SystemInfo.pas',
  FF2P.Core.ErrorLog in '..\..\src\Core\FF2P.Core.ErrorLog.pas',
  FF2P.Storage.ErrorLogFile in '..\..\src\Storage\FF2P.Storage.ErrorLogFile.pas',
  FF2P.Presentation.ErrorReporter in '..\..\src\Presentation\FF2P.Presentation.ErrorReporter.pas',
  FF2P.Windows.StackTrace in '..\..\src\Platform\Windows\FF2P.Windows.StackTrace.pas',
  FF2P.Presentation.SystemInfo in '..\..\src\Presentation\FF2P.Presentation.SystemInfo.pas',
  FF2P.Windows.SystemInfo in '..\..\src\Platform\Windows\FF2P.Windows.SystemInfo.pas',
  FF2P.Storage.SettingsIni in '..\..\src\Storage\FF2P.Storage.SettingsIni.pas',
  FF2P.Storage.Profile in '..\..\src\Storage\FF2P.Storage.Profile.pas',
  FF2P.Presentation.Language in '..\..\src\Presentation\FF2P.Presentation.Language.pas',
  FF2P.Presentation.Settings in '..\..\src\Presentation\FF2P.Presentation.Settings.pas',
  FF2P.Presentation.Fonts in '..\..\src\Presentation\FF2P.Presentation.Fonts.pas',
  FF2P.Presentation.KeyBindings in '..\..\src\Presentation\FF2P.Presentation.KeyBindings.pas',
  FF2P.Presentation.MenuShortcuts in '..\..\src\Presentation\FF2P.Presentation.MenuShortcuts.pas',
  FF2P.Storage.KeyBindingsJson in '..\..\src\Storage\FF2P.Storage.KeyBindingsJson.pas',
  FF2P.Storage.SettingsSchema in '..\..\src\Storage\FF2P.Storage.SettingsSchema.pas',
  FF2P.Presentation.Theme in '..\..\src\Presentation\FF2P.Presentation.Theme.pas',
  FF2P.Presentation.PanelChrome in '..\..\src\Presentation\FF2P.Presentation.PanelChrome.pas',
  FF2P.Presentation.PathHistory in '..\..\src\Presentation\FF2P.Presentation.PathHistory.pas',
  SystemCaret.Core in '..\..\src\SystemCaret\SystemCaret.Core.pas',
  FF2P.Storage.LanguageIni in '..\..\src\Storage\FF2P.Storage.LanguageIni.pas',
  FF2P.Storage.WorkspaceSettings in '..\..\src\Storage\FF2P.Storage.WorkspaceSettings.pas',
  FF2P.Storage.BookmarkJson in '..\..\src\Storage\FF2P.Storage.BookmarkJson.pas',
  FF2P.Presentation.Bookmarks in '..\..\src\Presentation\FF2P.Presentation.Bookmarks.pas',
  FF2P.Smoke.PanelCases in 'FF2P.Smoke.PanelCases.pas',
  FF2P.Presentation.Copy in '..\..\src\Presentation\FF2P.Presentation.Copy.pas',
  FF2P.Presentation.MultiRename in '..\..\src\Presentation\FF2P.Presentation.MultiRename.pas',
  FF2P.Presentation.Regex in '..\..\src\Presentation\FF2P.Presentation.Regex.pas',
  FF2P.Presentation.TemplatePicker in '..\..\src\Presentation\FF2P.Presentation.TemplatePicker.pas',
  FF2P.Presentation.Search in '..\..\src\Presentation\FF2P.Presentation.Search.pas',
  FF2P.Storage.SearchTemplates in '..\..\src\Storage\FF2P.Storage.SearchTemplates.pas',
  FF2P.Storage.FilterPresetsJson in '..\..\src\Storage\FF2P.Storage.FilterPresetsJson.pas',
  FF2P.Smoke.BookmarkCases in 'FF2P.Smoke.BookmarkCases.pas',
  FF2P.Smoke.SignatureCases in 'FF2P.Smoke.SignatureCases.pas',
  FF2P.Smoke.SystemInfoCases in 'FF2P.Smoke.SystemInfoCases.pas',
  FF2P.Smoke.SystemCaretCases in 'FF2P.Smoke.SystemCaretCases.pas',
  FF2P.Smoke.ErrorLogCases in 'FF2P.Smoke.ErrorLogCases.pas',
  FF2P.Smoke.CopyCases in 'FF2P.Smoke.CopyCases.pas',
  FF2P.Smoke.SelectionCases in 'FF2P.Smoke.SelectionCases.pas',
  FF2P.Smoke.DriveCases in 'FF2P.Smoke.DriveCases.pas',
  FF2P.Smoke.ConflictCases in 'FF2P.Smoke.ConflictCases.pas',
  FF2P.Smoke.JobManagerCases in 'FF2P.Smoke.JobManagerCases.pas',
  FF2P.Smoke.FileDragCases in 'FF2P.Smoke.FileDragCases.pas',
  FF2P.Windows.Conflicts in '..\..\src\Platform\Windows\FF2P.Windows.Conflicts.pas',
  FF2P.Windows.FileCopy in '..\..\src\Platform\Windows\FF2P.Windows.FileCopy.pas',
  FF2P.Core.FileClipboard in '..\..\src\Core\FF2P.Core.FileClipboard.pas',
  FF2P.Presentation.FileClipboard in '..\..\src\Presentation\FF2P.Presentation.FileClipboard.pas',
  FF2P.Smoke.FileClipboardCases in 'FF2P.Smoke.FileClipboardCases.pas',
  FF2P.Presentation.ContextMenu in '..\..\src\Presentation\FF2P.Presentation.ContextMenu.pas',
  FF2P.Windows.ShellContextMenu in '..\..\src\Platform\Windows\FF2P.Windows.ShellContextMenu.pas',
  FF2P.Smoke.ContextMenuCases in 'FF2P.Smoke.ContextMenuCases.pas',
  FF2P.Smoke.MarkdownCases in 'FF2P.Smoke.MarkdownCases.pas',
  FF2P.Smoke.HighlightCases in 'FF2P.Smoke.HighlightCases.pas',
  FF2P.Smoke.HtmlCases in 'FF2P.Smoke.HtmlCases.pas',
  FF2P.Smoke.StructuredCases in 'FF2P.Smoke.StructuredCases.pas',
  FF2P.Smoke.ViewerZoomCases in 'FF2P.Smoke.ViewerZoomCases.pas',
  FF2P.Smoke.ArchiveCases in 'FF2P.Smoke.ArchiveCases.pas',
  FF2P.Smoke.ArchiveIntegrationCases in 'FF2P.Smoke.ArchiveIntegrationCases.pas',
  FF2P.Smoke.FileListCases in 'FF2P.Smoke.FileListCases.pas';

begin
  try
    if ParamCount > 0 then
    begin
      RunExternalLaunchProbe;
      Exit;
    end;
    RunSmoke;
    RunCommandSmoke;
    RunWindowsSmoke;
    RunPanelSmoke;
    RunDriveSmoke;
    RunConflictSmoke;
    RunJobManagerSmoke;
    RunFileDragSmoke;
    RunFileClipboardSmoke;
    RunContextMenuSmoke;
    RunViewSmoke;
    RunBookmarkSmoke;
    RunSystemInfoSmoke;
    RunErrorLogSmoke;
    RunSystemCaretSmoke;
    RunCopySmoke;
    RunSelectionSmoke;
    RunMarkdownSmoke;
    RunHighlightSmoke;
    RunHtmlSmoke;
    RunStructuredSmoke;
    RunViewerZoomSmoke;
    RunTextEditorSmoke;
    RunArchiveSmoke;
    RunSignatureSmoke;
    RunArchiveIntegrationSmoke;
    RunFileListSmoke;
  except
    on Error: Exception do
    begin
      Writeln(ErrOutput, Error.Message);
      Halt(1);
    end;
  end;
end.
