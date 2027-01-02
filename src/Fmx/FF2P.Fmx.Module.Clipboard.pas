unit FF2P.Fmx.Module.Clipboard;

interface

uses
  System.SysUtils,
  FF2P.Core.CommandRegistry,
  FF2P.Core.Operations,
  FF2P.Fmx.Composition,
  FF2P.Fmx.FileDrag,
  FF2P.Fmx.FrameHost,
  FF2P.Presentation.ClipboardSave,
  FF2P.Presentation.FileTextCopy,
  FF2P.Presentation.FileView,
  FF2P.Presentation.Language,
  FF2P.Presentation.Skin,
  FF2P.Windows.ClipboardFiles,
  FF2P.Windows.NetworkPaths;

// Copying names and paths as text and saving the clipboard to a file.
procedure ConfigureClipboard(AContext: TWorkspaceContext);

implementation

procedure ConfigureFileTextCopy(AHost: TFrameHost; AActions: TCommandRegistry<TSkinBinding, TNoOutput>;
  const ALanguage: IUiLanguage; const AWrite: TProc<string>);
var
  EmptyMessage, SuccessMessage: string;
begin
  EmptyMessage := UiText(ALanguage, 'clipboard.no_entries', 'Select a file or folder');
  SuccessMessage := UiText(ALanguage, 'clipboard.copied', 'Copied to clipboard: %d');
  AActions.RegisterCommand(CopyNamesCommandId,
    TFileTextAction.Create(FileTextLines(AHost.SelectedEntries, False), AWrite, EmptyMessage, SuccessMessage));
  AActions.RegisterCommand(CopyPathsCommandId,
    TFileTextAction.Create(FileTextLines(AHost.SelectedEntries, True), AWrite, EmptyMessage, SuccessMessage));
  AActions.RegisterCommand(CopyDirectoryPathCommandId,
    TFileTextAction.Create(DirectoryTextLines(AHost.DirectoryPath), AWrite,
      UiText(ALanguage, 'clipboard.no_directory', 'No folder is open in the requested panel'), SuccessMessage));
  AActions.RegisterCommand(CopyUncPathsCommandId,
    TFileTextAction.Create(FileUncLines(AHost.SelectedEntries, ToUncPath), AWrite,
      EmptyMessage, SuccessMessage));
  AActions.RegisterCommand(CopyDetailsCommandId,
    TFileTextAction.Create(
      function(const ASource: string): TArray<string>
      begin
        Result := FileDetailLines(AHost.SelectedEntries(ASource),
          [UiText(ALanguage, 'details.header.name', 'Name'),
           UiText(ALanguage, 'details.header.type', 'Type'),
           UiText(ALanguage, 'details.header.size', 'Size'),
           UiText(ALanguage, 'details.header.date', 'Date')], ALanguage);
      end, AWrite, EmptyMessage, SuccessMessage));
  AActions.RegisterCommand(CopyDetailsNoHeaderCommandId,
    TFileTextAction.Create(
      function(const ASource: string): TArray<string>
      begin
        Result := FileDetailLines(AHost.SelectedEntries(ASource), [], ALanguage);
      end, AWrite, EmptyMessage, SuccessMessage));
end;

procedure ConfigureClipboard(AContext: TWorkspaceContext);
var
  Language: IUiLanguage;
begin
  Language := AContext.Settings.Language;
  ConfigureFileTextCopy(AContext.Host, AContext.Actions, Language, AContext.Profile.ClipboardWriter);
  AContext.Actions.RegisterCommand(SaveClipboardCommandId, TSaveClipboardAction.Create(
    AContext.Host.DirectoryPath, AContext.Profile.ClipboardReader,
    TWindowsClipboardFileWriter.Create, AContext.Profile.Clock,
    UiText(Language, 'clipboard.no_directory', 'No folder is open in the requested panel'),
    UiText(Language, 'clipboard.save_empty', 'The clipboard has no text or image to save'),
    UiText(Language, 'clipboard.saved_file', 'Saved: %s')));
end;

end.
