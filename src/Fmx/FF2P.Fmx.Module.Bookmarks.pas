unit FF2P.Fmx.Module.Bookmarks;

interface

uses
  System.SysUtils,
  System.IOUtils,
  FF2P.Core.Bookmarks,
  FF2P.Fmx.BookmarkEditor,
  FF2P.Fmx.BookmarkFactory,
  FF2P.Fmx.Composition,
  FF2P.Fmx.Main,
  FF2P.Fmx.QuickFolders,
  FF2P.Presentation.Actions,
  FF2P.Presentation.Bookmarks,
  FF2P.Presentation.Language,
  FF2P.Presentation.Skin,
  FF2P.Windows.Navigation;

// Loads the bookmarks and adds the Windows document folders on the first run.
function CreateBookmarks(const AProfile: TStartupProfile; out AError: string): IBookmarks;
// Bookmark tree, bar, editor and quick folders.
procedure ConfigureBookmarks(AContext: TWorkspaceContext);

implementation

function InitializeWindowsBookmarks(const ABookmarks: IBookmarks;
  const AProfileDirectory: string): string;
var
  Marker, Account, Documents, PublicDocuments: string;
begin
  Result := '';
  Marker := TPath.Combine(AProfileDirectory, '.windows-bookmarks-v1');
  if TFile.Exists(Marker) or (ABookmarks.LoadError <> '') then
    Exit;
  try
    WindowsDocumentPaths(Documents, PublicDocuments);
    Account := GetEnvironmentVariable('USERNAME');
    if Account = '' then
      Account := ExtractFileName(ExcludeTrailingPathDelimiter(GetEnvironmentVariable('USERPROFILE')));
    if Account = '' then
      raise EInOutError.Create('Cannot read the Windows account name');
    EnsureWindowsDocumentBookmarks(ABookmarks, Account, Documents, PublicDocuments);
    TFile.WriteAllBytes(Marker, nil);
  except
    on Error: Exception do
      Result := Error.Message;
  end;
end;

function CreateBookmarks(const AProfile: TStartupProfile; out AError: string): IBookmarks;
begin
  AError := '';
  Result := TBookmarkManager.Create(AProfile.BookmarkStore);
  if AProfile.ProfileDirectory <> '' then
    AError := InitializeWindowsBookmarks(Result, AProfile.ProfileDirectory);
end;

procedure AttachEditor(AContext: TWorkspaceContext; const AToggle: TProc);
var
  Editor: TBookmarkEditorFrame;
begin
  Editor := TBookmarkEditorFrame.Create(AContext.Form);
  Editor.Attach(AContext.Bookmarks, AToggle, AContext.Settings.BookmarkMenu,
    AContext.Settings.Appearance, AContext.Settings.Language, AContext.SplitRatios, 'bookmark-editor');
  AContext.Form.ConfigureBookmarkEditor(Editor,
    procedure
    begin
      Editor.Reset;
    end);
end;

procedure ConfigureBookmarks(AContext: TWorkspaceContext);
var
  Form: TWorkspaceForm;
  Toggle: TProc;
  Language: IUiLanguage;
begin
  Form := AContext.Form;
  Language := AContext.Settings.Language;
  Toggle :=
    procedure
    begin
      Form.ToggleBookmarkEditor;
    end;
  AttachEditor(AContext, Toggle);
  AContext.Host.RegisterFrameType('bookmarks.tree',
    TBookmarkTreeFactory.Create(AContext.Bookmarks, AContext.Navigate, Language));
  AContext.Host.RegisterFrameType('bookmarks.bar', TBookmarkBarFactory.Create(AContext.Bookmarks,
    AContext.Navigate, Toggle, AContext.Settings.BookmarkMenu, Language));
  AContext.Host.RegisterFrameType('quickfolders.bar',
    TQuickFoldersFactory.Create(AContext.Profile.QuickStore, AContext.Navigate, Language));
  AContext.Actions.RegisterCommand(BookmarksAddCurrentCommandId, TBindingAction.Create(
    procedure(const ABinding: TSkinBinding)
    begin
      Form.AddActiveFolderToBookmarks;
    end));
end;

end.
