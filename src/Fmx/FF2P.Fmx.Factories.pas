unit FF2P.Fmx.Factories;

interface

uses
  FF2P.Core.FilePorts,
  FF2P.Presentation.FilePanel,
  FF2P.Presentation.FileView,
  FF2P.Presentation.Language,
  FF2P.Presentation.Skin,
  FF2P.Presentation.Workspace,
  FF2P.Fmx.FrameHost,
  FF2P.Fmx.Files,
  FF2P.Fmx.SplitHorizontal,
  FF2P.Fmx.SplitVertical;

type
  TFilePanelFactory = class(TInterfacedObject, IFrameFactory)
  private
    FJobs: IDirectoryJobs;
    FSizeJobs: IFolderSizeJobs;
    FAppearance: TFilePanelAppearance;
    FLanguage: IUiLanguage;
    FNavigator: ILocationNavigator;
    FOpener: IFileOpen;
    FActivity: IPanelActivity;
    FDefaultDirectory: string;
    FViewStore: IFileViewStore;
    FNavigationStore: IPanelNavigationStore;
  public
    constructor Create(const AJobs: IDirectoryJobs; const ANavigator: ILocationNavigator;
      const AOpener: IFileOpen; const AActivity: IPanelActivity; const ADefaultDirectory: string;
      const AViewStore: IFileViewStore; const ASizeJobs: IFolderSizeJobs; const AAppearance: TFilePanelAppearance;
      const ALanguage: IUiLanguage; const ANavigationStore: IPanelNavigationStore);
    function MakeFrame(const ASpec: TFrameSpec): TFrameInstance;
  end;

function MakeHorizontalSplit(AFirstSize: Integer): TSplitInstance;
function MakeVerticalSplit(AFirstSize: Integer): TSplitInstance;

implementation

constructor TFilePanelFactory.Create(const AJobs: IDirectoryJobs; const ANavigator: ILocationNavigator;
  const AOpener: IFileOpen; const AActivity: IPanelActivity; const ADefaultDirectory: string;
      const AViewStore: IFileViewStore; const ASizeJobs: IFolderSizeJobs; const AAppearance: TFilePanelAppearance;
      const ALanguage: IUiLanguage; const ANavigationStore: IPanelNavigationStore);
begin
  inherited Create;
  FJobs := AJobs;
  FSizeJobs := ASizeJobs;
  FAppearance := AAppearance;
  FLanguage := ALanguage;
  FNavigationStore := ANavigationStore;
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
    Result.FilePresenter := TFilePanelPresenter.Create(ASpec.Id, Frame,
      FJobs, FNavigator, FOpener, FActivity, FSizeJobs);
    Frame.Attach(Result.FilePresenter);
    Result.FocusFileList := Frame.FocusFileList;
    Result.FilePresenter.ConfigureSelection(Frame);
    Result.FilePresenter.ConfigureDetails(Frame);
    Result.FilePresenter.ConfigureSearchResults(Frame);
    Result.FilePresenter.ConfigureViewProfile(ASpec.SkinId + '--' + ASpec.Id, FViewStore);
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
