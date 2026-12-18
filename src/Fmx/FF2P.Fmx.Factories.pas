unit FF2P.Fmx.Factories;

interface

uses
  FF2P.Core.CommandRegistry,
  FF2P.Core.FileCommands,
  FF2P.Core.FilePorts,
  FF2P.Core.Operations,
  FF2P.Presentation.FileDrag,
  FF2P.Presentation.FilePanel,
  FF2P.Presentation.Actions,
  FF2P.Presentation.FileView,
  FF2P.Presentation.Language,
  FF2P.Presentation.Skin,
  FF2P.Presentation.Search,
  FF2P.Presentation.Workspace,
  FF2P.Fmx.FrameHost,
  FF2P.Fmx.Files,
  FF2P.Fmx.AppFonts,
  FF2P.Fmx.SplitHorizontal,
  FF2P.Fmx.SplitVertical;

type
  TFilePanelFactory = class(TInterfacedObject, IFrameFactory)
  private
    FJobs: IDirectoryJobs;
    FBranchJobs: IBranchDirectoryJobs;
    FSizeJobs: IFolderSizeJobs;
    FAppearance: TFilePanelAppearance;
    FLanguage: IUiLanguage;
    FNavigator: ILocationNavigator;
    FOpener: IFileOpen;
    FActivity: IPanelActivity;
    FDefaultDirectory: string;
    FViewStore: IFileViewStore;
    FNavigationStore: IPanelNavigationStore;
    FColumnWidthStore: IFileColumnWidthStore;
    FMaskHistory: IFileMaskHistory;
    FFilterPresets: IFileFilterPresetStore;
    FActions: IActionDispatcher;
    FSystemContextMenu: ISystemContextMenu;
  public
    constructor Create(const AJobs: IDirectoryJobs; const ANavigator: ILocationNavigator;
      const AOpener: IFileOpen; const AActivity: IPanelActivity; const ADefaultDirectory: string;
      const AViewStore: IFileViewStore; const ASizeJobs: IFolderSizeJobs; const AAppearance: TFilePanelAppearance;
      const ALanguage: IUiLanguage; const ANavigationStore: IPanelNavigationStore;
      const AColumnWidthStore: IFileColumnWidthStore; const AMaskHistory: IFileMaskHistory;
      const AFilterPresets: IFileFilterPresetStore; const AActions: IActionDispatcher;
      const ASystemContextMenu: ISystemContextMenu;
      const ABranchJobs: IBranchDirectoryJobs = nil);
    function MakeFrame(const ASpec: TFrameSpec): TFrameInstance;
  end;

function MakeHorizontalSplit(AFirstSize: Integer): TSplitInstance;
function MakeVerticalSplit(AFirstSize: Integer): TSplitInstance;

implementation

constructor TFilePanelFactory.Create(const AJobs: IDirectoryJobs; const ANavigator: ILocationNavigator;
  const AOpener: IFileOpen; const AActivity: IPanelActivity; const ADefaultDirectory: string;
      const AViewStore: IFileViewStore; const ASizeJobs: IFolderSizeJobs; const AAppearance: TFilePanelAppearance;
      const ALanguage: IUiLanguage; const ANavigationStore: IPanelNavigationStore;
      const AColumnWidthStore: IFileColumnWidthStore; const AMaskHistory: IFileMaskHistory;
      const AFilterPresets: IFileFilterPresetStore; const AActions: IActionDispatcher;
      const ASystemContextMenu: ISystemContextMenu;
      const ABranchJobs: IBranchDirectoryJobs);
begin
  inherited Create;
  FJobs := AJobs;
  FBranchJobs := ABranchJobs;
  FSizeJobs := ASizeJobs;
  FAppearance := AAppearance;
  FLanguage := ALanguage;
  FNavigationStore := ANavigationStore;
  FColumnWidthStore := AColumnWidthStore;
  FMaskHistory := AMaskHistory;
  FFilterPresets := AFilterPresets;
  FActions := AActions;
  FSystemContextMenu := ASystemContextMenu;
  FNavigator := ANavigator;
  FOpener := AOpener;
  FActivity := AActivity;
  FDefaultDirectory := ADefaultDirectory;
  FViewStore := AViewStore;
end;

function TFilePanelFactory.MakeFrame(const ASpec: TFrameSpec): TFrameInstance;
var
  Frame: TFilePanelFrame;
  Directory: string;
begin
  Frame := TFilePanelFrame.Create(nil);
  try
    Result.View := Frame;
    Frame.ApplyAppearance(FAppearance);
    Frame.ReturnToFilesButton.Text := UiText(FLanguage, 'search.return_to_files', 'Return to files');
    Frame.RefreshButton.Text := UiText(FLanguage, 'panel.refresh', 'Refresh');
    Frame.RefreshButton.Hint := UiText(FLanguage, 'panel.refresh.hint', 'Reread the file list in the current folder');
    Frame.ClearFilterButton.Hint := UiText(FLanguage, 'panel.filter.clear.hint', 'Clear the file filter');
    Frame.FilterPresetButton.Text := UiText(FLanguage, 'panel.filter.preset', 'Preset');
    Frame.FilterToggleButton.Hint := UiText(FLanguage, 'panel.filter.toggle', 'Filter');
    Frame.ColumnsToggleButton.Hint := UiText(FLanguage, 'panel.columns.toggle', 'Column settings');
    Frame.PathToggleButton.Hint := UiText(FLanguage, 'panel.path.toggle', 'Path breadcrumbs');
    Result.FilePresenter := TFilePanelPresenter.Create(ASpec.Id, Frame,
      FJobs, FNavigator, FOpener, FActivity, FSizeJobs, FBranchJobs, FLanguage);
    Frame.Attach(Result.FilePresenter);
    Frame.ApplyLanguage(FLanguage);
    ApplyMainWindowFont(Frame);
    ApplyGridFont(Frame.DetailGrid, GetCurrentUiFonts.Files);
    Frame.ConfigureFileActions(FActions, ASpec.Id,
      UiText(FLanguage, 'menu.saveclipboard', 'Save clipboard to current folder'));
    Frame.ConfigureSystemContextMenu(FSystemContextMenu);
    Frame.OnDropFiles :=
      procedure(const ARequest: TFileDragRequest; const ATargetPanelId: string;
        const ADestination: TFileLocation)
      var
        Binding: TSkinBinding;
        Context: TOperationContext;
        Output: TNoOutput;
      begin
        if Length(ARequest.Sources) = 0 then
          Exit;
        Binding := Default(TSkinBinding);
        if ARequest.Kind = fdkMove then
          Binding.CommandId := MoveFilesCommandId
        else
          Binding.CommandId := CopyFilesCommandId;
        Binding.Key := 'drop';
        Binding.Source := ARequest.SourcePanelId;
        Binding.Destination := ATargetPanelId;
        Context := Default(TOperationContext);
        FActions.Invoke(Binding.CommandId, Binding, Context, Output);
      end;
    Result.FocusFileList := Frame.FocusFileList;
    Result.FileList := Frame.DetailGrid;
    Result.FileFrame := Frame;
    Result.FilePresenter.ConfigureSelection(Frame);
    Result.FilePresenter.ConfigureDetails(Frame);
    Result.FilePresenter.ConfigureSearchResults(Frame);
    Result.FilePresenter.ConfigureViewProfile(ASpec.SkinId + '--' + ASpec.Id, FViewStore);
    Frame.ConfigureColumnWidths(FColumnWidthStore, ASpec.SkinId, ASpec.Id);
    Frame.ConfigureFilter(FMaskHistory, FFilterPresets, FLanguage);
    Result.FilePresenter.ConfigureNavigation(ASpec.SkinId + '--' + ASpec.Id, FNavigationStore);
    Directory := ASpec.InitialDirectory;
    if Directory = '' then
      Directory := FDefaultDirectory;
    Result.FilePresenter.RestoreDirectory(Directory);
  except
    Frame.Free;
    raise;
  end;
end;

function MakeHorizontalSplit(AFirstSize: Integer): TSplitInstance;
var
  Frame: TSplitHorizontalFrame;
begin
  Frame := TSplitHorizontalFrame.Create(nil);
  Result.ConfigureRatio := Frame.ConfigureRatio;
  Result.SetRatio := Frame.SetRatio;
  if AFirstSize > 0 then
  begin
    if Frame.Divider.MinSize > AFirstSize then
      Frame.Divider.MinSize := AFirstSize;
    Frame.FirstSlot.Width := AFirstSize;
  end;
  Result.View := Frame;
  Result.FirstSlot := Frame.FirstSlot;
  Result.SecondSlot := Frame.SecondSlot;
  Result.ShowFirst :=
    procedure(AVisible: Boolean)
    begin
      Frame.FirstSlot.Visible := AVisible;
      Frame.Divider.Visible := AVisible;
    end;
end;

function MakeVerticalSplit(AFirstSize: Integer): TSplitInstance;
var
  Frame: TSplitVerticalFrame;
begin
  Frame := TSplitVerticalFrame.Create(nil);
  Result.SetFirstScrollReserve := Frame.SetScrollReserve;
  if AFirstSize > 0 then
  begin
    if Frame.Divider.MinSize > AFirstSize then
      Frame.Divider.MinSize := AFirstSize;
    Frame.FirstSlot.Height := AFirstSize;
  end;
  Result.View := Frame;
  Result.FirstSlot := Frame.FirstSlot;
  Result.SecondSlot := Frame.SecondSlot;
  Result.ShowFirst :=
    procedure(AVisible: Boolean)
    begin
      Frame.FirstSlot.Visible := AVisible;
      Frame.Divider.Visible := AVisible;
    end;
end;

end.
