unit FF2P.Fmx.Module.Search;

interface

uses
  System.SysUtils,
  System.UITypes,
  System.IOUtils,
  FF2P.Core.ArchiveFileSystem,
  FF2P.Core.FilePorts,
  FF2P.Core.FileSearch,
  FF2P.Core.Operations,
  FF2P.Core.SearchText,
  FF2P.Fmx.Composition,
  FF2P.Fmx.FileDrag,
  FF2P.Fmx.FileWindows,
  FF2P.Fmx.FrameHost,
  FF2P.Fmx.Main,
  FF2P.Fmx.SearchDialog,
  FF2P.Presentation.ExternalPrograms,
  FF2P.Presentation.FilePanel,
  FF2P.Presentation.FileViewer,
  FF2P.Presentation.Language,
  FF2P.Presentation.Search,
  FF2P.Presentation.Skin,
  FF2P.Presentation.Workspace,
  FF2P.Storage.SearchTemplates,
  FF2P.Storage.SettingsIni,
  FF2P.Windows.ArchiveFileSystem,
  FF2P.Windows.ArchiveSearch,
  FF2P.Windows.Everything,
  FF2P.Windows.ExternalPrograms,
  FF2P.Windows.FileSources,
  FF2P.Windows.Navigation,
  FF2P.Windows.PluginHost;

// The file search dialog.
procedure ConfigureSearch(AContext: TWorkspaceContext);

implementation

procedure Configure(AForm: TWorkspaceForm; AHost: TFrameHost; AActivity: TWorkspaceActivity;
  const AAliases: IAliasTargets; const ALanguage: IUiLanguage; const AProfileDirectory,
  ASettingsName: string; const AArchiveCatalog: IArchiveCatalog;
  APluginHost: TPluginHost);
var
  Navigator: ILocationNavigator;
  Jobs: ISearchJobs;
  ProgramLauncher: IExternalProgramLauncher;
  NoFile: string;
  Templates: ISearchTemplateStore;
  History: ISearchHistoryStore;
  Language: IUiLanguage;
begin
  Navigator := TWindowsLocationNavigator.Create(AAliases);
  Jobs := TThreadSearchJobs.Create(TFileSearch.Create(
    TArchiveAwareDirectoryReader.Create(TWindowsDirectoryReader.Create, AArchiveCatalog),
    TArchiveAwareSearchText.Create(TWindowsSearchText.Create, AArchiveCatalog),
    TEverythingNameIndex.Create));
  Language := ALanguage;
  ProgramLauncher := TWindowsExternalProgramLauncher.Create(ExtractFileDir(ParamStr(0)));
  NoFile := UiText(Language, 'external.file_required', 'Place the cursor on a file');
  if AProfileDirectory <> '' then
  begin
    Templates := TBundledSearchTemplateStore.Create(
      TSearchTemplateIni.Create(TPath.Combine(AProfileDirectory, 'search-templates.ini')));
    History := TSearchHistoryIni.Create(TPath.Combine(AProfileDirectory, 'ff2p.ini'));
  end;
  AForm.ConfigureSearch(
    procedure(const ABinding: TSkinBinding)
    var
      Active, SourceId, TargetId: string;
      Panels: TArray<string>;
      Source, Target: TFilePanelPresenter;
      Dialog: TSearchForm;
      Cursor: TFileCursorSource;
      Selected: TFileEntry;
      Action: TModalResult;
      SelectedEntries: TArray<TFileEntry>;
      SelectedPaths: TArray<string>;
      Index: Integer;
      SearchText: string;
      SearchOptions: TContentSearchOptions;
      SearchMatchCase: Boolean;
    begin
      Active := AActivity.ActiveId;
      Panels := AHost.FilePanelIds;
      SourceId := ResolvePanelRole(ABinding.Source, Active, Panels);
      TargetId := ResolvePanelRole(ABinding.ResultTarget, Active, Panels);
      Source := AHost.FindFilePanel(SourceId);
      Target := AHost.FindFilePanel(TargetId);
      if not Assigned(Source) or not Assigned(Target) then
      begin
        AForm.ShowSkinError(UiText(Language, 'search.panels_required', 'Search requires a source and a result panel'));
        Exit;
      end;
      Dialog := TSearchForm.Create(AForm);
      try
        Dialog.Attach(Source.CurrentLocation.Path, Navigator, Jobs, Language, Templates,
          History, EverythingSearchAvailable, APluginHost);
        SelectedEntries := Source.SelectedEntries;
        if Length(SelectedEntries) > 0 then
        begin
          SetLength(SelectedPaths, Length(SelectedEntries));
          for Index := 0 to High(SelectedEntries) do
            SelectedPaths[Index] := SelectedEntries[Index].Location.Path;
          Dialog.SetSelectedPaths(SelectedPaths);
        end;
        Cursor :=
          function(const ASource: string; out AEntry: TFileEntry): Boolean
          begin
            Result := Dialog.TrySelectedResult(AEntry);
          end;
        Dialog.ConfigureResultActions(
          TExternalProgramAction.CreateDynamic(Cursor, ProgramLauncher,
            function: string
            var Viewer, Editor: string;
            begin
              LoadExternalProgramPaths(ASettingsName, Viewer, Editor);
              Result := Viewer;
            end, NoFile),
          TFileViewerAction.Create(Cursor, AArchiveCatalog,
            function(const ALocalPath, ADisplayPath: string; out AError: string): Boolean
            begin
              Result := OpenEditorFile(Language, ASettingsName, ALocalPath, ADisplayPath, AError);
            end, NoFile));
        Dialog.SetPreviewHandler(
          function(const AEntry: TFileEntry; const AText: string;
            const AOptions: TContentSearchOptions;
            AMatchCase: Boolean): TOperationOutcome
          var
            ErrorText: string;
          begin
            if OpenViewerFile(Language, ASettingsName, AEntry.Location.Path,
              AEntry.Location.Path, AText, AOptions, AMatchCase, APluginHost,
              ErrorText) then
              Result := TOperationOutcome.Create(osSucceeded)
            else
              Result := TOperationOutcome.Create(osFailed, ErrorText);
          end);
        Action := Dialog.ShowModal;
        if Action = mrOk then
        begin
          Dialog.GetSearchContext(SearchText, SearchOptions, SearchMatchCase);
          Target.ShowSearchResultsWithContext(Dialog.Results, SearchText,
            SearchOptions, SearchMatchCase);
          AHost.FocusFilePanel(TargetId);
        end
        else if (Action = mrRetry) and Dialog.TrySelectedResult(Selected) then
        begin
          Target.GoToFile(Selected.Location);
          AHost.FocusFilePanel(TargetId);
        end;
      finally
        Dialog.Free;
      end;
    end);
end;

procedure ConfigureSearch(AContext: TWorkspaceContext);
begin
  Configure(AContext.Form, AContext.Host, AContext.ActivityObject, AContext.Profile.Aliases,
    AContext.Settings.Language, AContext.Profile.ProfileDirectory, AContext.Profile.SettingsName,
    AContext.ArchiveCatalog, AContext.PluginHost);
end;

end.
