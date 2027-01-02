unit FF2P.Fmx.FileWindows;

interface

uses
  System.SysUtils,
  FMX.Forms,
  FF2P.Core.FileSearch,
  FF2P.Core.Lister,
  FF2P.Core.Operations,
  FF2P.Core.SearchText,
  FF2P.Fmx.PluginViewerForm,
  FF2P.Fmx.ViewerForm,
  FF2P.Presentation.ExternalPrograms,
  FF2P.Presentation.Language,
  FF2P.Presentation.TextEditor,
  FF2P.Presentation.WindowPlacement,
  FF2P.Storage.SettingsIni,
  FF2P.Storage.TextFile,
  FF2P.Storage.WindowPlacement,
  FF2P.Windows.ExternalPrograms,
  FF2P.Windows.Fonts,
  FF2P.Windows.Paths,
  FF2P.Windows.PluginHost;

// Opens a file in the built-in editor.
function OpenEditorFile(const ALanguage: IUiLanguage; const ASettingsName,
  ALocalPath, ADisplayPath: string; out AError: string): Boolean;
// Opens a file in a lister plugin, the built-in viewer or the external viewer.
function OpenViewerFile(const ALanguage: IUiLanguage; const ASettingsName,
  ALocalPath, ADisplayPath, ASearchText: string;
  const ASearchOptions: TContentSearchOptions; AMatchCase: Boolean;
  APluginHost: TPluginHost;
  out AError: string): Boolean;

implementation

procedure ConfigureViewerEditor(AViewer: TViewerForm; const ALanguage: IUiLanguage;
  const ASettingsName, ALocalPath, ADisplayPath: string);
var
  Setup: TViewerEditorSetup;
begin
  Setup := Default(TViewerEditorSetup);
  Setup.Store := TTextFileStore.Create;
  Setup.Display := LoadEditorDisplay(ASettingsName);
  Setup.Fonts := InstalledFontNames;
  // The local file is a temporary copy then: saving it would change nothing.
  if not SameText(ALocalPath, ADisplayPath) then
    Setup.LockedReason := UiText(ALanguage, 'editor.archive',
      'Files inside an archive open for viewing only');
  Setup.OnDisplayChanged :=
    procedure(ADisplay: TEditorDisplay)
    begin
      SaveEditorDisplay(ASettingsName, ADisplay);
    end;
  AViewer.ConfigureEditor(Setup);
end;

procedure ConfigureViewerWindow(AViewer: TViewerForm; const ASettingsName: string);
const
  Section = 'ViewerWindow';
var
  Setup: TViewerWindowSetup;
begin
  Setup.Placement := LoadWindowPlacement(ASettingsName, Section);
  Setup.OnChanged :=
    procedure(APlacement: TFormPlacement)
    begin
      SaveWindowPlacement(ASettingsName, Section, APlacement);
    end;
  AViewer.ConfigureWindow(Setup);
end;

function OpenEditorFile(const ALanguage: IUiLanguage; const ASettingsName,
  ALocalPath, ADisplayPath: string; out AError: string): Boolean;
var
  Viewer: TViewerForm;
begin
  AError := '';
  if ViewerFileKind(ALocalPath) <> vfkText then
  begin
    AError := UiText(ALanguage, 'editor.text_only', 'The built-in editor opens text files only');
    Exit(False);
  end;
  Viewer := TViewerForm.Create(Application);
  try
    Result := Viewer.Attach(ALanguage, ALocalPath, ADisplayPath);
    if Result then
    begin
      ConfigureViewerEditor(Viewer, ALanguage, ASettingsName, ALocalPath, ADisplayPath);
      ConfigureViewerWindow(Viewer, ASettingsName);
      Viewer.StartEditing;
      Viewer.Show;
      Viewer.ContentMemo.SetFocus;
      Viewer := nil;
    end
    else
      AError := Viewer.ErrorText;
  finally
    Viewer.Free;
  end;
end;

function OpenViewerFile(const ALanguage: IUiLanguage; const ASettingsName,
  ALocalPath, ADisplayPath, ASearchText: string;
  const ASearchOptions: TContentSearchOptions; AMatchCase: Boolean;
  APluginHost: TPluginHost;
  out AError: string): Boolean;
var
  Viewer: TViewerForm;
  PluginViewer: TPluginViewerForm;
  Plugin: TWLXPlugin;
  ViewerSettings: TExternalProgramSettings;
  Launcher: IExternalProgramLauncher;
  LaunchOutcome: TOperationOutcome;
  InternalError: string;
begin
  AError := '';
  Viewer := nil;
  InternalError := '';
  ViewerSettings := LoadExternalProgramSettings(ASettingsName);
  if Assigned(APluginHost) then
  begin
    Plugin := APluginHost.WLXForFile(ALocalPath);
    if Assigned(Plugin) then
    begin
      try
        PluginViewer := TPluginViewerForm.Create(Application);
        if PluginViewer.Attach(Plugin, ALocalPath, ExtractFileName(ALocalPath)) then
        begin
          PluginViewer.Show;
          Exit(True);
        end;
        PluginViewer.Free;
      except
        on Error: Exception do
          InternalError := Error.Message;
      end;
    end;
  end;
  if ViewerSettings.InternalViewer and IsInternalViewerSupported(ALocalPath) then
  begin
    try
      Viewer := TViewerForm.Create(Application);
      if Viewer.Attach(ALanguage, ALocalPath, ADisplayPath) then
      begin
        ConfigureViewerEditor(Viewer, ALanguage, ASettingsName, ALocalPath, ADisplayPath);
        ConfigureViewerWindow(Viewer, ASettingsName);
        if ASearchText <> '' then
          Viewer.SearchInitial(ASearchText, ASearchOptions, AMatchCase);
        Viewer.Show;
        Exit(True);
      end;
      InternalError := Viewer.ErrorText;
      Viewer.Free;
      Viewer := nil;
    except
      on Error: Exception do
      begin
        Viewer.Free;
        Viewer := nil;
        InternalError := Error.Message;
      end;
    end;
  end;
  Launcher := TWindowsExternalProgramLauncher.Create(ExtractFileDir(ParamStr(0)));
  LaunchOutcome := Launcher.Launch(ViewerSettings.Viewer, LocalLocation(ALocalPath));
  if LaunchOutcome.Status = osSucceeded then
    Exit(True);
  AError := LaunchOutcome.MessageText;
  if InternalError <> '' then
  begin
    if AError <> '' then
      AError := InternalError + '; ' + AError
    else
      AError := InternalError;
  end;
  Result := False;
end;

end.
