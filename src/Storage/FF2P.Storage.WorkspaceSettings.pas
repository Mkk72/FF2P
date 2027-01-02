unit FF2P.Storage.WorkspaceSettings;

interface

uses
  System.SysUtils,
  FF2P.Core.Archives,
  FF2P.Presentation.Bookmarks,
  FF2P.Presentation.FileView,
  FF2P.Presentation.Fonts,
  FF2P.Presentation.Language,
  FF2P.Presentation.PathHistory,
  FF2P.Presentation.Settings,
  FF2P.Storage.LanguageIni,
  FF2P.Storage.SettingsIni;

type
  TWorkspaceSettings = record
    BookmarkMenu: TBookmarkMenuSettings;
    Appearance, AppearanceLight, AppearanceDark: TFilePanelAppearance;
    Formats: TFileFormatSettings;
    General: TGeneralSettings;
    Ftp: TFtpSettings;
    DirectoryHistory: TDirectoryHistorySettings;
    DirectoryWatch: TDirectoryWatchSettings;
    Archives: TArchiveSettings;
    UiFontsLight, UiFontsDark: TUiFontSettings;
    DriveTop, DriveBottom: Integer;
    Language: IUiLanguage;
  end;

function DefaultWorkspaceSettings: TWorkspaceSettings;
// Returns the error text or an empty string. Settings read before the error stay loaded.
function LoadWorkspaceSettings(const AFileName, ALanguageDirectory: string;
  var ASettings: TWorkspaceSettings): string;

implementation

function DefaultWorkspaceSettings: TWorkspaceSettings;
begin
  Result.BookmarkMenu := DefaultBookmarkMenuSettings;
  Result.Appearance := DefaultFilePanelAppearance;
  Result.AppearanceLight := DefaultFilePanelAppearance;
  Result.AppearanceDark := DarkFilePanelAppearance;
  Result.Formats := DefaultFileFormatSettings;
  Result.General := DefaultGeneralSettings;
  Result.Ftp := DefaultFtpSettings;
  Result.DirectoryHistory := DefaultDirectoryHistorySettings;
  Result.DirectoryWatch := DefaultDirectoryWatchSettings;
  Result.Archives := DefaultArchiveSettings;
  Result.UiFontsLight := DefaultUiFontSettings;
  Result.UiFontsDark := DefaultUiFontSettings;
  Result.DriveTop := 1;
  Result.DriveBottom := 1;
  Result.Language := nil;
end;

function LoadWorkspaceSettings(const AFileName, ALanguageDirectory: string;
  var ASettings: TWorkspaceSettings): string;
begin
  Result := '';
  try
    ASettings.BookmarkMenu := LoadBookmarkMenuSettings(AFileName);
    ASettings.Appearance := LoadFilePanelAppearance(AFileName);
    ASettings.AppearanceLight := LoadFilePanelAppearanceFor(AFileName, False);
    ASettings.AppearanceDark := LoadFilePanelAppearanceFor(AFileName, True);
    ASettings.Formats := LoadFileFormats(AFileName);
    ASettings.General := LoadGeneralSettings(AFileName);
    ASettings.Ftp := LoadFtpSettings(AFileName);
    ASettings.DirectoryHistory := LoadDirectoryHistorySettings(AFileName);
    ASettings.DirectoryWatch := LoadDirectoryWatchSettings(AFileName);
    ASettings.Archives := LoadArchiveSettings(AFileName);
    ASettings.UiFontsLight := LoadUiFontSettingsFor(AFileName, False);
    ASettings.UiFontsDark := LoadUiFontSettingsFor(AFileName, True);
    LoadDrivePadding(AFileName, ASettings.DriveTop, ASettings.DriveBottom);
    ASettings.Language := LoadUiLanguage(ALanguageDirectory, LoadUiLanguageCode(AFileName));
  except
    on Error: Exception do
      Result := Error.Message;
  end;
end;

end.
