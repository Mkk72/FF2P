unit FF2P.Fmx.UserApplication;

interface

uses
  System.SysUtils,
  System.IOUtils,
  Winapi.Windows,
  System.Rtti,
  FMX.Forms,
  FMX.Platform,
  FF2P.Core.Bookmarks,
  FF2P.Core.Operations,
  FF2P.Fmx.ClipboardReader,
  FF2P.Fmx.Composition,
  FF2P.Fmx.Files,
  FF2P.Fmx.FrameHost,
  FF2P.Fmx.StartActivation,
  FF2P.Fmx.Startup,
  FF2P.Presentation.CommandLine,
  FF2P.Presentation.ErrorReporter,
  FF2P.Presentation.FilePanel,
  FF2P.Storage.AliasesJson,
  FF2P.Storage.BookmarkJson,
  FF2P.Storage.ErrorLogFile,
  FF2P.Storage.FileViewJson,
  FF2P.Storage.Profile,
  FF2P.Storage.SettingsIni,
  FF2P.Storage.SettingsSchema,
  FF2P.Windows.ExternalPrograms,
  FF2P.Windows.StackTrace;

// The program as the user starts it: profile in Res, one instance, error log.
procedure RunApplication;

implementation

type
  TFmxPanelCommandTarget = class(TInterfacedObject, IPanelCommandTarget)
  private
    FHost: TFrameHost;
  public
    constructor Create(AHost: TFrameHost);
    function NavigateActive(const APath: string): Boolean;
    procedure RefreshActive;
  end;

constructor TFmxPanelCommandTarget.Create(AHost: TFrameHost);
begin
  inherited Create;
  FHost := AHost;
end;

function TFmxPanelCommandTarget.NavigateActive(const APath: string): Boolean;
var
  Frame: TFilePanelFrame;
  Panel: TFilePanelPresenter;
begin
  Result := False;
  if not Assigned(FHost) then
    Exit;
  Frame := FHost.ActiveFileFrame;
  if not Assigned(Frame) then
    Exit;
  Panel := FHost.FilePanelForList(Frame.DetailGrid);
  if not Assigned(Panel) then
    Exit;
  Panel.Navigate(APath);
  Result := True;
end;

procedure TFmxPanelCommandTarget.RefreshActive;
var
  Frame: TFilePanelFrame;
  Panel: TFilePanelPresenter;
begin
  if not Assigned(FHost) then
    Exit;
  Frame := FHost.ActiveFileFrame;
  if not Assigned(Frame) then
    Exit;
  Panel := FHost.FilePanelForList(Frame.DetailGrid);
  if Assigned(Panel) then
    Panel.Refresh;
end;

function BookmarkFileName: string;
begin
  Result := TPath.Combine(ApplicationProfileDirectory, 'bookmarks.json');
end;

procedure WriteClipboardText(const AText: string);
var
  Clipboard: IFMXClipboardService;
begin
  if not TPlatformServices.Current.SupportsPlatformService(IFMXClipboardService, Clipboard) then
    raise Exception.Create('Clipboard is unavailable');
  Clipboard.SetClipboard(TValue.From<string>(AText));
end;

// True when the settings allow one instance only and it is already on screen.
function ActivateRunningInstance: Boolean;
var
  Existing: HWND;
begin
  Result := False;
  if not LoadGeneralSettings(TPath.Combine(ApplicationProfileDirectory, 'ff2p.ini')).SingleInstance then
    Exit;
  if (CreateMutex(nil, False, 'Local\FF2P-SingleInstance') = 0) or
    (GetLastError <> ERROR_ALREADY_EXISTS) then
    Exit;
  Result := True;
  Existing := Winapi.Windows.FindWindow(nil, 'FF2P');
  if Existing <> 0 then
  begin
    ShowWindow(Existing, SW_RESTORE);
    SetForegroundWindow(Existing);
  end;
end;

function UserStartupProfile: TStartupProfile;
var
  ProfileDirectory: string;
begin
  ProfileDirectory := ExtractFileDir(BookmarkFileName);
  MigrateLegacyProfile(LegacyProfileDirectory, ProfileDirectory);
  Result := Default(TStartupProfile);
  Result.SettingsName := TPath.Combine(ProfileDirectory, 'ff2p.ini');
  Result.ProfileDirectory := ProfileDirectory;
  Result.Interactive := True;
  Result.LoadSettings := True;
  Result.StartupError := EnsureSettingsSchema(ProfileDirectory).Error;
  Result.BookmarkStore := TBookmarkJsonStore.Create(BookmarkFileName);
  Result.QuickStore :=
    function(const AId: string): IBookmarkStore
    begin
      Result := TBookmarkJsonStore.Create(TPath.Combine(
        TPath.Combine(ProfileDirectory, 'quickfolders'), AId + '.json'));
    end;
  Result.Aliases := TAliasJsonSource.Create(TPath.Combine(ProfileDirectory, 'aliases.json'));
  Result.ViewStore := TFileViewJsonStore.Create(TPath.Combine(ProfileDirectory, 'views'));
  Result.ClipboardWriter :=
    procedure(AText: string)
    begin
      WriteClipboardText(AText);
    end;
  Result.ClipboardReader := TFmxClipboardReader.Create;
  Result.Clock :=
    function: TDateTime
    begin
      Result := Now;
    end;
end;

procedure RunUserWorkspace(const AWorkspace: TStartedWorkspace);
var
  InitialSkin: string;
begin
  if not FindCmdLineSwitch('skin', InitialSkin, True) then
    InitialSkin := '';
  if AWorkspace.Form.RestoreWorkspace(TPath.Combine(AWorkspace.SkinDirectory, 'commander.json'),
    InitialSkin) and (AWorkspace.StartupError <> '') then
    AWorkspace.Form.ShowSkinError(AWorkspace.StartupError);
  AWorkspace.Form.SetUiFontSettingsThemes(AWorkspace.UiFontsLight, AWorkspace.UiFontsDark,
    AWorkspace.DarkTheme);
  ActivateWhenRunning(AWorkspace.Form);
  Application.Run;
end;

procedure StartUserApplication;
var
  Profile: TStartupProfile;
  CommandExecutor: TPanelCommandExecutor;
begin
  if ActivateRunningInstance then
    Exit;
  CommandExecutor := nil;
  Profile := UserStartupProfile;
  Profile.Commands :=
    function(AHost: TFrameHost; out AShowConsole: TProc): TCommandLauncher
    begin
      CommandExecutor := TPanelCommandExecutor.Create(TFmxPanelCommandTarget.Create(AHost),
        TPowerShellConsole.Create(ResolvePowerShellExecutable(LoadCommandShell(Profile.SettingsName))));
      AShowConsole :=
        procedure
        begin
          CommandExecutor.ShowShellWindow;
        end;
      Result :=
        function(const ACommand, ADirectory: string): TOperationOutcome
        begin
          Result := CommandExecutor.Execute(ACommand, ADirectory);
        end;
    end;
  StartWorkspace(Profile, RunUserWorkspace);
  FreeAndNil(CommandExecutor);
end;

function BuildDescription: string;
var
  Built: TDateTime;
begin
  Result := ExtractFileName(ParamStr(0));
  if FileAge(ParamStr(0), Built) then
    Result := Result + FormatDateTime(' yyyy-mm-dd hh:nn:ss', Built, TFormatSettings.Invariant);
{$IFDEF WIN64}
  Result := Result + ' Win64';
{$ELSE}
  Result := Result + ' Win32';
{$ENDIF}
end;

procedure RunApplication;
var
  Reporter: TErrorReporter;
begin
  EnableStackTraces;
  Reporter := TErrorReporter.Create(
    TErrorLogFile.Create(TPath.Combine(ApplicationProfileDirectory, 'logs'), BuildDescription),
    procedure(AError: Exception)
    begin
      Application.ShowException(AError);
    end);
  try
    Application.OnException := Reporter.Handle;
    try
      StartUserApplication;
    except
      on Error: Exception do
      begin
        Reporter.Log('startup', Error);
        raise;
      end;
    end;
  finally
    Application.OnException := nil;
    Reporter.Free;
  end;
end;

end.
