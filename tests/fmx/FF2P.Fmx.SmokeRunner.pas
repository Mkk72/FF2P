unit FF2P.Fmx.SmokeRunner;

interface

// Composes the program with isolated stores in a new Windows TEMP folder and runs the window checks.
procedure RunFmxSmokeApplication;

implementation

uses
  System.SysUtils,
  System.IOUtils,
  System.UITypes,
  FF2P.Core.Bookmarks,
  FF2P.Core.Operations,
  FF2P.Presentation.CommandLine,
  FF2P.Fmx.FileOperationDialog,
  FF2P.Fmx.FrameHost,
  FF2P.Fmx.Main,
  FF2P.Fmx.Composition,
  FF2P.Fmx.Startup,
  FF2P.Fmx.Smoke,
  FF2P.Fmx.SystemCaretSmoke,
  FF2P.Smoke.Temp;

procedure RunChecks(const ARoot: string);
var
  Profile: TStartupProfile;
  Driver: TFileOperationModalDriver;
  Clipboard: TClipboardSmokeReader;
  CopiedText, Command, CommandDirectory: string;
begin
  Driver := TFileOperationModalDriver.Create(nil);
  try
    Clipboard := TClipboardSmokeReader.Create;
    Profile := Default(TStartupProfile);
    Profile.SettingsName := TPath.Combine(ARoot, 'ff2p.ini');
    Profile.MutationRoot := ARoot;
    Profile.BookmarkStore := CreateSmokeBookmarkStore;
    Profile.QuickStore :=
      function(const AId: string): IBookmarkStore
      begin
        Result := CreateSmokeBookmarkStore;
      end;
    Profile.Aliases := CreateSmokeAliasTargets;
    Profile.ShowFileDialog :=
      function(ADialog: TFileOperationForm): TModalResult
      begin
        Result := Driver.ShowDialog(ADialog);
      end;
    Profile.EditorOpened :=
      procedure(APath: string)
      begin
        Driver.OpenedEditorPath := APath;
      end;
    Profile.ClipboardWriter :=
      procedure(AText: string)
      begin
        CopiedText := AText;
      end;
    Profile.ClipboardReader := Clipboard;
    Profile.Clock :=
      function: TDateTime
      begin
        Result := EncodeDate(2026, 12, 13) + EncodeTime(14, 25, 37, 0);
      end;
    Profile.Commands :=
      function(AHost: TFrameHost; out AShowConsole: TProc): TCommandLauncher
      begin
        AShowConsole := nil;
        Result :=
          function(const ACommand, ADirectory: string): TOperationOutcome
          begin
            Command := ACommand;
            CommandDirectory := ADirectory;
            Result := TOperationOutcome.Create(osSucceeded);
          end;
      end;
    StartWorkspace(Profile,
      procedure(const AWorkspace: TStartedWorkspace)
      begin
        try
          RunFmxSmoke(AWorkspace.Form, AWorkspace.Host, AWorkspace.Activity, AWorkspace.SkinDirectory);
          RunBookmarkEditorSmoke(AWorkspace.Form, AWorkspace.Host, AWorkspace.Bookmarks);
          RunBookmarkFmxSmoke(AWorkspace.Form, AWorkspace.Host, AWorkspace.Activity,
            AWorkspace.Bookmarks, AWorkspace.Navigate);
          RunCopyFmxSmoke(AWorkspace.Form, AWorkspace.Host, AWorkspace.SkinDirectory, ARoot,
            AWorkspace.Bookmarks, AWorkspace.Navigate, Driver);
          RunSelectionFmxSmoke(AWorkspace.Form, AWorkspace.Host, AWorkspace.Activity,
            AWorkspace.SkinDirectory, ARoot);
          RunFileTextCopySmoke(AWorkspace.Form, AWorkspace.Host, AWorkspace.SkinDirectory, ARoot,
            function: string
            begin
              Result := CopiedText;
            end);
          RunClipboardSaveSmoke(AWorkspace.Form, AWorkspace.Host, ARoot, Clipboard);
          RunContextMenuSmoke(AWorkspace.Form, AWorkspace.Host, ARoot);
          RunArchiveBrowseSmoke(AWorkspace.Form, AWorkspace.Host, ARoot);
          RunViewerFormSmoke(AWorkspace.Form, ARoot);
          RunToolbarSmoke(AWorkspace.Form, AWorkspace.SkinDirectory, ARoot);
          RunWorkspaceSessionSmoke(AWorkspace.Form, AWorkspace.Host, AWorkspace.SkinDirectory, ARoot);
          RunCommandLineSmoke(AWorkspace.Form, AWorkspace.Host, AWorkspace.SkinDirectory, ARoot,
            function: string
            begin
              Result := Command;
            end,
            function: string
            begin
              Result := CommandDirectory;
            end);
          RunDriveListSmoke(AWorkspace.Form, AWorkspace.Host, AWorkspace.Activity, ARoot);
          RunSystemCaretFmxSmoke(AWorkspace.Form, AWorkspace.Host, ARoot);
        finally
          FreeAndNil(WorkspaceForm);
        end;
      end);
  finally
    Driver.Free;
  end;
end;

procedure RunFmxSmokeApplication;
var
  Root: string;
begin
  try
    Root := CreateSmokeRoot('FMX');
    try
      RunChecks(Root);
    finally
      RemoveSmokeRoot(Root);
    end;
  except
    on Error: Exception do
    begin
      WriteSmokeLine(Error.ClassName + ': ' + Error.Message);
      ExitCode := 1;
    end;
  end;
end;

end.
