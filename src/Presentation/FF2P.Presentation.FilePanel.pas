unit FF2P.Presentation.FilePanel;

interface

uses
  System.SysUtils,
  System.Generics.Collections,
  FF2P.Presentation.FolderTabs,
  FF2P.Presentation.FileView,
  FF2P.Presentation.Cancellation,
  FF2P.Core.FilePorts,
  FF2P.Core.ArchiveFileSystem,
  FF2P.Core.FileCommands,
  FF2P.Core.FileSelection,
  FF2P.Core.FileSearch,
  FF2P.Presentation.Skin,
  FF2P.Presentation.Selection,
  FF2P.Core.Operations,
  FF2P.Presentation.Workspace,
  FF2P.Presentation.Language;

type
  IFilePanelView = interface
    procedure ShowDirectory(const APath: string; const ARows: TArray<string>);
    procedure ShowStatus(const AMessage: string);
  end;

  ISearchResultsView = interface
    procedure ShowSearchMode(AActive: Boolean);
  end;

  ILocationNavigator = interface
    function FromText(const AText: string): TFileLocation;
    function TryParent(const ALocation: TFileLocation; out AParent: TFileLocation): Boolean;
  end;

  TDirectoryCompletion = reference to procedure(const AOutcome: TOperationOutcome;
    const AContents: TDirectoryContents);

  IDirectoryJobs = interface
    procedure Read(const ALocation: TFileLocation; const ACancellation: IOperationCancellation;
      const ACompleted: TDirectoryCompletion);
  end;

  IBranchDirectoryJobs = interface
    procedure ReadBranch(const ALocation: TFileLocation; const ACancellation: IOperationCancellation;
      const ACompleted: TDirectoryCompletion);
  end;

  TFolderSizeCompletion = reference to procedure(const AOutcome: TOperationOutcome; ASize: Int64);

  IFolderSizeJobs = interface
    procedure Measure(const ALocation: TFileLocation; const ACancellation: IOperationCancellation;
      const ACompleted: TFolderSizeCompletion);
  end;

  IPanelNavigationStore = interface
    function LastDirectory(const AProfile, AVolume: string): string;
    procedure SaveDirectory(const AProfile, AVolume, APath: string);
  end;

  TFilePanelPresenter = class
  private
    FId: string;
    FView: IFilePanelView;
    FJobs: IDirectoryJobs;
    FBranchJobs: IBranchDirectoryJobs;
    FBranchActive: Boolean;
    FNavigator: ILocationNavigator;
    FOpener: IFileOpen;
    FActivity: IPanelActivity;
    FRequest: ICancellationSource;
    FRequestedPath: string;
    FRequestedRevealPath: string;
    FDirectory: TDirectoryContents;
    FSearchView: ISearchResultsView;
    FSearchActive: Boolean;
    FSearchEntries: TArray<TFileEntry>;
    FSearchText: string;
    FSearchOptions: TContentSearchOptions;
    FSearchMatchCase: Boolean;
    FDirectorySelection: TFileSelectionSnapshot;
    FSizeJobs: IFolderSizeJobs;
    FSizeRequest: ICancellationSource;
    FMeasurePending: Integer;
    FMeasureTotal: Int64;
    FHistory: TArray<TFileLocation>;
    FHistoryIndex, FPendingHistoryIndex: Integer;
    FFolderSizes: TDictionary<string, Int64>;
    FVisible: TArray<TFileEntry>;
    FRevealedPath: string;
    FDisplay: TFileViewSettings;
    FFormat: TFileFormatSettings;
    FDetails: IFileDetailsView;
    FSummary: IFileSummaryView;
    FViewStore: IFileViewStore;
    FFilterHistory: IFileMaskHistory;
    FViewProfile: string;
    FNavigationProfile: string;
    FNavigationStore: IPanelNavigationStore;
    FTabs: TFolderTabs;
    FRestoreDefault: string;
    FTabsView: IFolderTabsView;
    FLanguage: IUiLanguage;
    FSelection: TFileSelection;
    FSelectionPresenter: TSelectionPresenter;
    function MeasureFolder(AIndex: Integer): Boolean;
    procedure PushHistory(const ALocation: TFileLocation);
    function SameLocation(const ALeft, ARight: TFileLocation): Boolean;
    procedure MeasureSelection;
    procedure StartMeasureSelectionFolder(const ALocation: TFileLocation;
      const ARequest: ICancellationSource);
    procedure ResetFolderSizes;
    procedure UpdateSummary;
    procedure RenderDirectory(const AEntries: TArray<TFileEntry>; APreserve: Boolean);
    procedure RenderTabs;
    procedure ClearSearchMode;
    function DisplayEntries: TArray<TFileEntry>;
    procedure LoadActiveTab(const AFallbacks: TArray<string> = nil; const ARevealPath: string = '';
      ARestore: Boolean = False);
    procedure NavigateCandidate(const APath: string; const AFallbacks: TArray<string>;
      const ARevealPath: string = '');
    procedure TryFallback(const AFallbacks: TArray<string>; ARestore: Boolean = False);
    function LastDirectory(const AVolume: string): string;
    function TryResolve(const APath: string; out ALocation: TFileLocation): Boolean;
    procedure ReadDirectory(const APath: string; const AFallbacks: TArray<string> = nil;
      const ARevealPath: string = ''; ARestore: Boolean = False);
    procedure ReadLocation(const ALocation: TFileLocation; const AFallbacks: TArray<string>;
      const ARevealPath: string; ARestore: Boolean = False);
    procedure ReadBranchLocation(const ALocation: TFileLocation);
    procedure Accept(const AOutcome: TOperationOutcome; const AContents: TDirectoryContents);
    procedure FocusEntry(const APath: string);
  public
    constructor Create(const AId: string; const AView: IFilePanelView;
      const AJobs: IDirectoryJobs; const ANavigator: ILocationNavigator;
      const AOpener: IFileOpen; const AActivity: IPanelActivity;
      const ASizeJobs: IFolderSizeJobs = nil;
      const ABranchJobs: IBranchDirectoryJobs = nil;
      const ALanguage: IUiLanguage = nil);
    destructor Destroy; override;
    procedure SetLanguage(const ALanguage: IUiLanguage);
    procedure ConfigureDetails(const AView: IFileDetailsView);
    procedure ConfigureSearchResults(const AView: ISearchResultsView);
    procedure ShowSearchResults(const AEntries: TArray<TFileEntry>);
    procedure ShowSearchResultsWithContext(const AEntries: TArray<TFileEntry>;
      const AText: string; const AOptions: TContentSearchOptions; AMatchCase: Boolean);
    procedure GoToFile(const AFile: TFileLocation);
    procedure FocusNamePrefix(const APrefix: string; ADirectories: Boolean);
    procedure ReturnToFiles;
    property SearchActive: Boolean read FSearchActive;
    property SearchText: string read FSearchText;
    property SearchContentOptions: TContentSearchOptions read FSearchOptions;
    property SearchMatchCase: Boolean read FSearchMatchCase;
    procedure ConfigureSummary(const AView: IFileSummaryView);
    procedure ConfigureViewProfile(const AId: string; const AStore: IFileViewStore);
    procedure SortBy(AColumn: TFileSort; AAdditive: Boolean);
    procedure ChangeView(const ASettings: TFileViewSettings);
    procedure SetFormatSettings(const AFormat: TFileFormatSettings);
    procedure ToggleDetailColumn(AColumn: TDetailColumn);
    procedure ToggleFileIcons;
    procedure ToggleFolderIcons;
    procedure ToggleHiddenFiles;
    procedure ToggleSystemFiles;
    procedure ToggleHiddenSystemFiles;
    procedure ToggleIgnoreList;
    procedure SetIgnoreMasks(const AText: string);
    procedure ApplyFileVisibility(AShowHidden, AShowSystem, AIgnoreEnabled: Boolean;
      const AIgnoreText: string);
    function IgnoreListText: string;
    procedure SetFilter(const APattern: string);
    procedure ToggleBranchView;
    procedure ConfigureFilterHistory(const AHistory: IFileMaskHistory);
    function FilterHistory: TArray<string>;
    property ViewSettings: TFileViewSettings read FDisplay;
    property BranchActive: Boolean read FBranchActive;
    procedure ConfigureTabs(const AView: IFolderTabsView);
    procedure NewTab(AInBackground: Boolean);
    procedure OpenTabAt(const APath: string; AInBackground: Boolean);
    function TabSourcePath: string;
    function FolderPathAt(AIndex: Integer): string;
    function DragLocations(AIndex: Integer): TArray<TFileLocation>;
    function DragFolder(AIndex: Integer): string;
    procedure SwitchTab(AIndex: Integer);
    procedure CloseTab;
    procedure CycleTabLock;
    procedure ConfigureNavigation(const AProfile: string; const AStore: IPanelNavigationStore);
    procedure RestoreDirectory(const ADefault: string);
    function TabSnapshot: TFolderTabState;
    procedure RestoreTabs(const AState: TFolderTabState; const ADrive: string = '');
    procedure OpenDrive(const ARoot: string; const ANeighbourPaths: TArray<string>);
    procedure Navigate(const APath: string);
    function CanNavigateBack: Boolean;
    function CanNavigateForward: Boolean;
    function NavigationHistory: TArray<string>;
    procedure NavigateBack;
    procedure NavigateForward;
    procedure NavigateUp;
    procedure NavigateRoot;
    procedure Refresh;
    procedure RefreshIfCurrent(const ALocation: TFileLocation);
    procedure Activate;
    function IsActive: Boolean;
    procedure Select(AIndex: Integer);
    procedure TrackCursor(AIndex: Integer);
    function CursorIndex: Integer;
    procedure MarkLocations(const ALocations: TArray<TFileLocation>);
    procedure ConfigureSelection(const AView: ISelectionView);
    procedure ConfigureSelectionProfile(const ABindings: TArray<TSkinBinding>);
    procedure OpenSelected;
    function CurrentLocation: TFileLocation;
    function SelectedLocations: TArray<TFileLocation>;
    function SelectedEntries: TArray<TFileEntry>;
    function AllEntries: TArray<TFileEntry>;
    function ResolveDestination(const APath: string; out ALocation: TFileLocation): Boolean;
    function TryCursorEntry(out AEntry: TFileEntry): Boolean;
    property SelectionPresenter: TSelectionPresenter read FSelectionPresenter;
  end;

var
  DriveChangeToRoot: Boolean = False;

implementation

function VolumeKey(const APath: string): string;
begin
  Result := ExtractFileDrive(APath).ToUpperInvariant;
end;

function FindEntryLocation(const AEntries: TArray<TFileEntry>;
  const ALocation: TFileLocation): Integer;
var
  Index: Integer;
begin
  for Index := 0 to High(AEntries) do
    if (AEntries[Index].Location.ProviderId = ALocation.ProviderId) and
      SameText(AEntries[Index].Location.Path, ALocation.Path) then
      Exit(Index);
  Result := -1;
end;

constructor TFilePanelPresenter.Create(const AId: string; const AView: IFilePanelView;
  const AJobs: IDirectoryJobs; const ANavigator: ILocationNavigator;
  const AOpener: IFileOpen; const AActivity: IPanelActivity;
  const ASizeJobs: IFolderSizeJobs; const ABranchJobs: IBranchDirectoryJobs;
  const ALanguage: IUiLanguage);
begin
  inherited Create;
  FId := AId;
  FDisplay := DefaultFileViewSettings;
  FFormat := DefaultFileFormatSettings;
  FView := AView;
  FJobs := AJobs;
  FBranchJobs := ABranchJobs;
  FSizeJobs := ASizeJobs;
  FFolderSizes := TDictionary<string, Int64>.Create;
  FNavigator := ANavigator;
  FOpener := AOpener;
  FActivity := AActivity;
  FLanguage := ALanguage;
  FSelection := TFileSelection.Create;
  FTabs := TFolderTabs.Create;
  FHistoryIndex := -1;
  FPendingHistoryIndex := -1;
end;

procedure TFilePanelPresenter.SetLanguage(const ALanguage: IUiLanguage);
begin
  FLanguage := ALanguage;
  UpdateSummary;
end;

destructor TFilePanelPresenter.Destroy;
begin
  if Assigned(FRequest) then
    FRequest.Cancel;
  if Assigned(FSizeRequest) then
    FSizeRequest.Cancel;
  FFolderSizes.Free;
  FSelectionPresenter.Free;
  FSelection.Free;
  FTabs.Free;
  inherited;
end;

procedure TFilePanelPresenter.ConfigureTabs(const AView: IFolderTabsView);
begin
  FTabsView := AView;
  RenderTabs;
end;

procedure TFilePanelPresenter.RenderTabs;
begin
  if Assigned(FTabsView) then
    FTabsView.ShowTabs(FTabs.Titles, FTabs.Active);
end;

procedure TFilePanelPresenter.NewTab(AInBackground: Boolean);
begin
  OpenTabAt(FDirectory.Location.Path, AInBackground);
end;

function TFilePanelPresenter.TabSourcePath: string;
begin
  Result := FDirectory.Location.Path;
  if (FSelection.Cursor >= 0) and FVisible[FSelection.Cursor].IsDirectory and
    (FVisible[FSelection.Cursor].Name <> '..') then
    Result := FVisible[FSelection.Cursor].Location.Path;
end;

function TFilePanelPresenter.FolderPathAt(AIndex: Integer): string;
begin
  Result := '';
  if (AIndex >= 0) and (AIndex < Length(FVisible)) and FVisible[AIndex].IsDirectory and
    (FVisible[AIndex].Name <> '..') then
    Result := FVisible[AIndex].Location.Path;
end;

function TFilePanelPresenter.DragLocations(AIndex: Integer): TArray<TFileLocation>;
var
  Marks: TArray<Boolean>;
begin
  Result := nil;
  if (AIndex < 0) or (AIndex >= Length(FVisible)) or (FVisible[AIndex].Name = '..') then
    Exit;
  Marks := FSelection.Marks;
  if (AIndex < Length(Marks)) and Marks[AIndex] then
    Result := FSelection.Locations
  else
    Result := [FVisible[AIndex].Location];
end;

{ The listing knows which rows are folders, including those inside archives. }
function TFilePanelPresenter.DragFolder(AIndex: Integer): string;
var
  Dragged: TArray<TFileLocation>;
begin
  Result := '';
  Dragged := DragLocations(AIndex);
  if Length(Dragged) = 0 then
    Exit;
  for var Entry in FVisible do
    if Entry.IsDirectory and SameText(Entry.Location.Path, Dragged[0].Path) then
      Exit(Entry.Location.Path);
  Result := CurrentLocation.Path;
end;

procedure TFilePanelPresenter.OpenTabAt(const APath: string; AInBackground: Boolean);
var
  Location: TFileLocation;
begin
  if (APath = '') or not TryResolve(APath, Location) then
    Exit;
  FTabs.Add(Location.Path, AInBackground);
  if AInBackground then
    RenderTabs
  else
    LoadActiveTab;
end;

procedure TFilePanelPresenter.LoadActiveTab(const AFallbacks: TArray<string>;
  const ARevealPath: string; ARestore: Boolean);
begin
  ClearSearchMode;
  FRevealedPath := '';
  ResetFolderSizes;
  FDirectory := Default(TDirectoryContents);
  RenderDirectory(nil, False);
  FView.ShowDirectory(FTabs.Current.Path, nil);
  RenderTabs;
  ReadDirectory(FTabs.Current.Path, AFallbacks, ARevealPath, ARestore);
end;

procedure TFilePanelPresenter.SwitchTab(AIndex: Integer);
begin
  if FTabs.Activate(AIndex) then
    LoadActiveTab;
end;

procedure TFilePanelPresenter.CloseTab;
begin
  if FTabs.CloseActive then
    LoadActiveTab;
end;

procedure TFilePanelPresenter.CycleTabLock;
begin
  FTabs.CycleLock;
  RenderTabs;
end;

procedure TFilePanelPresenter.ConfigureNavigation(const AProfile: string; const AStore: IPanelNavigationStore);
begin
  FNavigationProfile := AProfile;
  FNavigationStore := AStore;
end;

function TFilePanelPresenter.LastDirectory(const AVolume: string): string;
begin
  Result := '';
  if Assigned(FNavigationStore) then
    try
      Result := FNavigationStore.LastDirectory(FNavigationProfile, AVolume);
    except
      on Error: Exception do
        FView.ShowStatus(Error.Message);
    end;
end;

procedure TFilePanelPresenter.RestoreDirectory(const ADefault: string);
var
  Saved: string;
begin
  FRestoreDefault := ADefault;
  Saved := LastDirectory('');
  if (Saved = '') or SameText(Saved, ADefault) then
    Navigate(ADefault)
  else
    NavigateCandidate(Saved, [ADefault]);
end;

function TFilePanelPresenter.TabSnapshot: TFolderTabState;
begin
  Result := FTabs.Snapshot;
end;

procedure TFilePanelPresenter.RestoreTabs(const AState: TFolderTabState;
  const ADrive: string);
var
  DriveRoot: string;
  Fallbacks: TArray<string>;
begin
  DriveRoot := '';
  if ADrive <> '' then
    DriveRoot := IncludeTrailingPathDelimiter(ExcludeTrailingPathDelimiter(ADrive));
  Fallbacks := nil;
  if DriveRoot <> '' then
    Fallbacks := Fallbacks + [DriveRoot];
  Fallbacks := Fallbacks + [FRestoreDefault];
  if (Length(AState.Items) = 0) or (AState.Active < 0) or
    (AState.Active >= Length(AState.Items)) or (AState.Items[AState.Active].Path = '') then
  begin
    if DriveRoot <> '' then
      NavigateCandidate(DriveRoot, [FRestoreDefault]);
    Exit;
  end;
  FTabs.Restore(AState);
  LoadActiveTab(Fallbacks, '', True);
end;

procedure TFilePanelPresenter.OpenDrive(const ARoot: string; const ANeighbourPaths: TArray<string>);
var
  Volume, Path, Remembered: string;
  Candidates: TList<string>;
begin
  if DriveChangeToRoot then
  begin
    TryFallback([ARoot]);
    Exit;
  end;
  Volume := VolumeKey(ARoot);
  Candidates := TList<string>.Create;
  try
    if Volume <> '' then
    begin
      for Path in ANeighbourPaths do
        if (VolumeKey(Path) = Volume) and not Candidates.Contains(Path) then
          Candidates.Add(Path);
      Remembered := LastDirectory(Volume);
      if (VolumeKey(Remembered) = Volume) and not SameText(Remembered, ARoot) and
        not Candidates.Contains(Remembered) then
        Candidates.Add(Remembered);
    end;
    if not Candidates.Contains(ARoot) then
      Candidates.Add(ARoot);
    TryFallback(Candidates.ToArray);
  finally
    Candidates.Free;
  end;
end;

procedure TFilePanelPresenter.TryFallback(const AFallbacks: TArray<string>; ARestore: Boolean);
begin
  if Length(AFallbacks) = 0 then
    Exit;
  if ARestore then
    FTabs.Unlock;
  NavigateCandidate(AFallbacks[0], Copy(AFallbacks, 1, Length(AFallbacks) - 1));
end;

procedure TFilePanelPresenter.Navigate(const APath: string);
begin
  NavigateCandidate(APath, nil);
end;

function TFilePanelPresenter.SameLocation(const ALeft, ARight: TFileLocation): Boolean;
begin
  Result := (ALeft.ProviderId = ARight.ProviderId) and SameText(ALeft.Path, ARight.Path);
end;

procedure TFilePanelPresenter.PushHistory(const ALocation: TFileLocation);
begin
  if (FHistoryIndex >= 0) and (FHistoryIndex < Length(FHistory)) and
    SameLocation(FHistory[FHistoryIndex], ALocation) then
    Exit;
  if FHistoryIndex < High(FHistory) then
    SetLength(FHistory, FHistoryIndex + 1);
  FHistory := FHistory + [ALocation];
  FHistoryIndex := High(FHistory);
  if Length(FHistory) > 100 then
  begin
    FHistory := Copy(FHistory, 1, MaxInt);
    Dec(FHistoryIndex);
  end;
end;

function TFilePanelPresenter.CanNavigateBack: Boolean;
begin
  Result := FHistoryIndex > 0;
end;

function TFilePanelPresenter.NavigationHistory: TArray<string>;
var
  Index: Integer;
begin
  SetLength(Result, Length(FHistory));
  for Index := 0 to High(FHistory) do
    Result[Index] := FHistory[Index].Path;
end;

function TFilePanelPresenter.CanNavigateForward: Boolean;
begin
  Result := (FHistoryIndex >= 0) and (FHistoryIndex < High(FHistory));
end;

procedure TFilePanelPresenter.NavigateBack;
begin
  if not CanNavigateBack then
    Exit;
  FPendingHistoryIndex := FHistoryIndex - 1;
  ReadLocation(FHistory[FPendingHistoryIndex], nil, '');
end;

procedure TFilePanelPresenter.NavigateForward;
begin
  if not CanNavigateForward then
    Exit;
  FPendingHistoryIndex := FHistoryIndex + 1;
  ReadLocation(FHistory[FPendingHistoryIndex], nil, '');
end;

procedure TFilePanelPresenter.FocusNamePrefix(const APrefix: string; ADirectories: Boolean);
var
  Index: Integer;
begin
  if APrefix = '' then
    Exit;
  for Index := 0 to High(FVisible) do
    if (FVisible[Index].IsDirectory = ADirectories) and (FVisible[Index].Name <> '..') and
      FVisible[Index].Name.StartsWith(APrefix, True) then
    begin
      FSelection.SetCursor(Index);
      if Assigned(FSelectionPresenter) then
        FSelectionPresenter.Refresh;
      Exit;
    end;
end;

procedure TFilePanelPresenter.GoToFile(const AFile: TFileLocation);
var
  Parent: TFileLocation;
begin
  if FNavigator.TryParent(AFile, Parent) then
    NavigateCandidate(Parent.Path, nil, AFile.Path)
  else
  FView.ShowStatus(Format(UiText(FLanguage, 'panel.cannot_locate',
    'Cannot locate the folder for %s'), [AFile.Path]));
end;

procedure TFilePanelPresenter.NavigateCandidate(const APath: string;
  const AFallbacks: TArray<string>; const ARevealPath: string);
var
  Location: TFileLocation;
begin
  if not TryResolve(APath, Location) then
  begin
    if Assigned(FRequest) then
      FRequest.Cancel;
    FRequestedPath := '';
    FRequestedRevealPath := '';
    TryFallback(AFallbacks);
    Exit;
  end;
  ReturnToFiles;
  if not FTabs.Allows(Location.Path) then
  begin
    FTabs.Add(Location.Path, False);
    LoadActiveTab(AFallbacks, ARevealPath);
    Exit;
  end;
  ReadLocation(Location, AFallbacks, ARevealPath);
end;

function TFilePanelPresenter.TryResolve(const APath: string; out ALocation: TFileLocation): Boolean;
begin
  try
    ALocation := FNavigator.FromText(APath);
    Result := True;
  except
    on Error: Exception do
    begin
      ALocation := Default(TFileLocation);
      FView.ShowStatus(Error.Message);
      Result := False;
    end;
  end;
end;

procedure TFilePanelPresenter.ReadDirectory(const APath: string;
  const AFallbacks: TArray<string>; const ARevealPath: string; ARestore: Boolean);
var
  Location: TFileLocation;
begin
  if TryResolve(APath, Location) then
    ReadLocation(Location, AFallbacks, ARevealPath, ARestore)
  else
    TryFallback(AFallbacks, ARestore);
end;

procedure TFilePanelPresenter.ReadLocation(const ALocation: TFileLocation;
  const AFallbacks: TArray<string>; const ARevealPath: string; ARestore: Boolean);
var
  Request: ICancellationSource;
begin
  FBranchActive := False;
  if Assigned(FRequest) then
    FRequest.Cancel;
  Request := TCancellationSource.Create;
  FRequest := Request;
  FRequestedPath := ALocation.Path;
  FRequestedRevealPath := ARevealPath;
  FView.ShowStatus(UiText(FLanguage, 'panel.loading', 'Loading...'));
  FJobs.Read(ALocation, Request,
    procedure(const Outcome: TOperationOutcome; const Contents: TDirectoryContents)
    begin
      if Request.IsCancellationRequested then
        Exit;
      if (Outcome.Status <> osSucceeded) and (Length(AFallbacks) > 0) then
        TryFallback(AFallbacks, ARestore)
      else
        Accept(Outcome, Contents);
    end);
end;

procedure TFilePanelPresenter.ReadBranchLocation(const ALocation: TFileLocation);
var
  Request: ICancellationSource;
begin
  if Assigned(FRequest) then
    FRequest.Cancel;
  Request := TCancellationSource.Create;
  FRequest := Request;
  FRequestedPath := ALocation.Path;
  FRequestedRevealPath := '';
  FView.ShowStatus(UiText(FLanguage, 'panel.loading', 'Loading...'));
  FBranchJobs.ReadBranch(ALocation, Request,
    procedure(const Outcome: TOperationOutcome; const Contents: TDirectoryContents)
    begin
      if Request.IsCancellationRequested then
        Exit;
      Accept(Outcome, Contents);
    end);
end;

procedure TFilePanelPresenter.Accept(const AOutcome: TOperationOutcome;
  const AContents: TDirectoryContents);
var
  Preserve: Boolean;
  RevealPath: string;
begin
  FRequestedPath := '';
  RevealPath := FRequestedRevealPath;
  FRequestedRevealPath := '';
  if AOutcome.Status <> osSucceeded then
  begin
    FPendingHistoryIndex := -1;
    FView.ShowStatus(AOutcome.MessageText);
    Exit;
  end;
  Preserve := (FDirectory.Location.ProviderId = AContents.Location.ProviderId)
    and (FDirectory.Location.Path = AContents.Location.Path);
  if not Preserve then
    ResetFolderSizes;
  if not Preserve or (RevealPath <> '') then
    FRevealedPath := RevealPath;
  FDirectory := AContents;
  if FPendingHistoryIndex >= 0 then
  begin
    FHistoryIndex := FPendingHistoryIndex;
    FPendingHistoryIndex := -1;
  end
  else
    PushHistory(AContents.Location);
  FTabs.SetLocation(AContents.Location.Path);  RenderTabs;
  if not FSearchActive then
    RenderDirectory(VisibleEntries(FDirectory.Entries, FDisplay, FRevealedPath), Preserve);
  if Assigned(FNavigationStore) and (AContents.Location.Path <> '') then
    try
      FNavigationStore.SaveDirectory(FNavigationProfile, VolumeKey(AContents.Location.Path),
        AContents.Location.Path);
    except
      on Error: Exception do
        FView.ShowStatus(Error.Message);
    end;
  if (RevealPath <> '') and not FSearchActive then
    FocusEntry(RevealPath);
end;

procedure TFilePanelPresenter.ConfigureSearchResults(const AView: ISearchResultsView);
begin
  FSearchView := AView;
end;

function TFilePanelPresenter.DisplayEntries: TArray<TFileEntry>;
begin
  if FSearchActive then
    Exit(FSearchEntries);
  Result := FDirectory.Entries;
end;

procedure TFilePanelPresenter.ShowSearchResults(const AEntries: TArray<TFileEntry>);
begin
  ShowSearchResultsWithContext(AEntries, '', Default(TContentSearchOptions), False);
end;

procedure TFilePanelPresenter.ShowSearchResultsWithContext(
  const AEntries: TArray<TFileEntry>; const AText: string;
  const AOptions: TContentSearchOptions; AMatchCase: Boolean);
var
  View: TFileViewSettings;
begin
  if not FSearchActive then
    FDirectorySelection := FSelection.CaptureSnapshot;
  FSearchEntries := Copy(AEntries);
  FSearchText := AText;
  FSearchOptions := AOptions;
  FSearchMatchCase := AMatchCase;
  FSearchActive := True;
  if Assigned(FSearchView) then
    FSearchView.ShowSearchMode(True);
  View := FDisplay;
  View.Pattern := '';
  RenderDirectory(VisibleEntries(FSearchEntries, View), False);
end;

procedure TFilePanelPresenter.ClearSearchMode;
begin
  if not FSearchActive then
    Exit;
  FSearchActive := False;
  FSearchEntries := nil;
  FSearchText := '';
  FSearchOptions := Default(TContentSearchOptions);
  FSearchMatchCase := False;
  if Assigned(FSearchView) then
    FSearchView.ShowSearchMode(False);
end;

procedure TFilePanelPresenter.FocusEntry(const APath: string);
var
  Index: Integer;
begin
  for Index := 0 to High(FVisible) do
    if (FVisible[Index].Name <> '..') and (FVisible[Index].Location.Path = APath) then
    begin
      FSelection.SetCursor(Index);
      if Assigned(FSelectionPresenter) then
        FSelectionPresenter.Refresh;
      Exit;
    end;
  FSelection.SetCursor(-1);
  if Assigned(FSelectionPresenter) then
    FSelectionPresenter.Refresh;
  FView.ShowStatus(Format(UiText(FLanguage, 'panel.entry_missing',
    'Entry is no longer in the folder: %s'), [APath]));
end;

procedure TFilePanelPresenter.ReturnToFiles;
begin
  if not FSearchActive then
    Exit;
  ClearSearchMode;
  RenderDirectory(VisibleEntries(FDirectory.Entries, FDisplay, FRevealedPath), False);
  FSelection.RestoreSnapshot(FDirectorySelection);
  FDirectorySelection := Default(TFileSelectionSnapshot);
  if Assigned(FSelectionPresenter) then
    FSelectionPresenter.Refresh;
end;

procedure TFilePanelPresenter.ConfigureSummary(const AView: IFileSummaryView);
begin
  FSummary := AView;
  UpdateSummary;
end;

procedure TFilePanelPresenter.UpdateSummary;
begin
  if Assigned(FSummary) then
  FSummary.ShowSummary(FileSummaryText(FVisible, FSelection.Marks, FFormat,
    FLanguage));
end;

procedure TFilePanelPresenter.ConfigureDetails(const AView: IFileDetailsView);
begin
  FDetails := AView;
end;

procedure TFilePanelPresenter.ConfigureViewProfile(const AId: string; const AStore: IFileViewStore);
var
  Settings: TFileViewSettings;
begin
  FViewProfile := AId;
  FViewStore := AStore;
  if Assigned(FViewStore) then
    try
      Settings := FViewStore.Load(AId);
      VisibleEntries(nil, Settings);
      ValidateRowColors(Settings.RowColors);
      FDisplay := Settings;
    except
      on Error: Exception do
        FView.ShowStatus(Error.Message);
    end;
  if Assigned(FDetails) then
    FDetails.ShowViewSettings(FDisplay);
end;

procedure TFilePanelPresenter.SortBy(AColumn: TFileSort; AAdditive: Boolean);
begin
  ChangeView(ChangeFileSort(FDisplay, AColumn, AAdditive));
end;

procedure TFilePanelPresenter.ToggleDetailColumn(AColumn: TDetailColumn);
var
  Settings: TFileViewSettings;
begin
  Settings := FDisplay;
  if AColumn in Settings.Hidden then
    Exclude(Settings.Hidden, AColumn)
  else
    Include(Settings.Hidden, AColumn);
  Settings.Detailed := True;
  ChangeView(Settings);
end;

procedure TFilePanelPresenter.ToggleFileIcons;
var
  Settings: TFileViewSettings;
begin
  Settings := FDisplay;
  Settings.HideFileIcons := not Settings.HideFileIcons;
  ChangeView(Settings);
end;

procedure TFilePanelPresenter.ToggleFolderIcons;
var
  Settings: TFileViewSettings;
begin
  Settings := FDisplay;
  Settings.HideFolderIcons := not Settings.HideFolderIcons;
  ChangeView(Settings);
end;

procedure TFilePanelPresenter.ToggleHiddenFiles;
begin
  ChangeView(ChangeShowHiddenFiles(FDisplay));
end;

procedure TFilePanelPresenter.ToggleSystemFiles;
begin
  ChangeView(ChangeShowSystemFiles(FDisplay));
end;

procedure TFilePanelPresenter.ToggleHiddenSystemFiles;
begin
  ChangeView(ChangeShowHiddenSystemFiles(FDisplay));
end;

procedure TFilePanelPresenter.ToggleIgnoreList;
begin
  ChangeView(ChangeIgnoreListEnabled(FDisplay));
end;

procedure TFilePanelPresenter.SetIgnoreMasks(const AText: string);
begin
  ChangeView(ChangeIgnoreMasks(FDisplay, AText));
end;

procedure TFilePanelPresenter.ApplyFileVisibility(AShowHidden, AShowSystem,
  AIgnoreEnabled: Boolean; const AIgnoreText: string);
begin
  ChangeView(SetFileVisibility(FDisplay, AShowHidden, AShowSystem,
    AIgnoreEnabled, AIgnoreText));
end;

function TFilePanelPresenter.IgnoreListText: string;
begin
  Result := IgnoreMasksText(FDisplay);
end;

procedure TFilePanelPresenter.ToggleBranchView;
begin
  if FSearchActive then
    Exit;
  if not Assigned(FBranchJobs) then
  begin
  FView.ShowStatus(UiText(FLanguage, 'panel.flat_unavailable',
    'Flat list is unavailable'));
    Exit;
  end;
  if FBranchActive then
  begin
    FBranchActive := False;
    if FDirectory.Location.Path <> '' then
      ReadDirectory(FDirectory.Location.Path, nil, '', False);
    Exit;
  end;
  if FDirectory.Location.Path = '' then
    Exit;
  FBranchActive := True;
  ReadBranchLocation(FDirectory.Location);
end;

procedure TFilePanelPresenter.SetFilter(const APattern: string);
var
  Settings: TFileViewSettings;
begin
  if FSearchActive then
    Exit;
  if APattern <> FDisplay.Pattern then
  begin
    Settings := FDisplay;
    Settings.Pattern := APattern;
    ChangeView(Settings);
  end;
  if Assigned(FFilterHistory) and (APattern = FDisplay.Pattern) then
    try
      FFilterHistory.Remember(APattern);
    except
      on Error: Exception do
        FView.ShowStatus(Error.Message);
    end;
end;

procedure TFilePanelPresenter.ConfigureFilterHistory(const AHistory: IFileMaskHistory);
begin
  FFilterHistory := AHistory;
end;

function TFilePanelPresenter.FilterHistory: TArray<string>;
begin
  Result := nil;
  if Assigned(FFilterHistory) then
    try
      Result := FFilterHistory.Masks;
    except
      on Error: Exception do
        FView.ShowStatus(Error.Message);
    end;
end;

procedure TFilePanelPresenter.ChangeView(const ASettings: TFileViewSettings);
var
  Items: TArray<TFileEntry>;
  DisplaySettings: TFileViewSettings;
  RevealPath: string;
begin
  try
    if ASettings.Pattern = FDisplay.Pattern then
      RevealPath := FRevealedPath;
    DisplaySettings := ASettings;
    if FSearchActive then
      DisplaySettings.Pattern := '';
    Items := VisibleEntries(DisplayEntries, DisplaySettings, RevealPath);
    ValidateRowColors(ASettings.RowColors);
    if Assigned(FViewStore) then
      try
        FViewStore.Save(FViewProfile, ASettings);
      except
        // A read-only profile directory must not block the sort.
      end;
    FDisplay := ASettings;
    FRevealedPath := RevealPath;
    RenderDirectory(Items, True);
  except
    on Error: Exception do
      FView.ShowStatus(Error.Message);
  end;
  if Assigned(FDetails) then
    FDetails.ShowViewSettings(FDisplay);
end;

procedure TFilePanelPresenter.SetFormatSettings(const AFormat: TFileFormatSettings);
begin
  if SameFileFormatSettings(FFormat, AFormat) then
    Exit;
  FFormat := AFormat;
  RenderDirectory(VisibleEntries(DisplayEntries, FDisplay, FRevealedPath), True);
  UpdateSummary;
end;

procedure TFilePanelPresenter.ResetFolderSizes;
begin
  if Assigned(FSizeRequest) then
    FSizeRequest.Cancel;
  FSizeRequest := nil;
  FMeasurePending := 0;
  FMeasureTotal := 0;
  FFolderSizes.Clear;
end;

function TFilePanelPresenter.MeasureFolder(AIndex: Integer): Boolean;
var
  Location: TFileLocation;
  Request: ICancellationSource;
begin
  Result := Assigned(FSizeJobs) and (AIndex >= 0) and (AIndex < Length(FVisible)) and
    FVisible[AIndex].IsDirectory and (FVisible[AIndex].Name <> '..');
  if not Result then
    Exit;
  if FVisible[AIndex].IsReparsePoint then
  begin
  FView.ShowStatus(UiText(FLanguage, 'panel.folder_links_excluded',
    'Folder links are excluded from folder sizes'));
    Exit;
  end;
  if Assigned(FSizeRequest) then
    FSizeRequest.Cancel;
  Request := TCancellationSource.Create;
  FSizeRequest := Request;
  Location := FVisible[AIndex].Location;
  FView.ShowStatus(UiText(FLanguage, 'panel.calculating_folder',
    'Calculating folder size...'));
  FSizeJobs.Measure(Location, Request,
    procedure(const AOutcome: TOperationOutcome; ASize: Int64)
    begin
      if Request.IsCancellationRequested then
        Exit;
      FSizeRequest := nil;
      if AOutcome.Status = osSucceeded then
      begin
        FFolderSizes.AddOrSetValue(Location.Path, ASize);
        RenderDirectory(VisibleEntries(FDirectory.Entries, FDisplay, FRevealedPath), True);
      end
      else
        FView.ShowStatus(AOutcome.MessageText);
    end);
end;

procedure TFilePanelPresenter.MeasureSelection;
var
  Request: ICancellationSource;
  Marks: TArray<Boolean>;
  Index: Integer;
  HasMarks: Boolean;
begin
  if not Assigned(FSizeJobs) then
    Exit;
  if Assigned(FSizeRequest) then
    FSizeRequest.Cancel;
  Request := TCancellationSource.Create;
  FSizeRequest := Request;
  FMeasurePending := 0;
  FMeasureTotal := 0;
  Marks := FSelection.Marks;
  HasMarks := False;
  for Index := 0 to High(Marks) do
    if Marks[Index] then
    begin
      HasMarks := True;
      Break;
    end;
  if not HasMarks and (FSelection.Cursor >= 0) then
  begin
    SetLength(Marks, Length(FVisible));
    if FSelection.Cursor < Length(Marks) then
      Marks[FSelection.Cursor] := True;
  end;
  for Index := 0 to High(FVisible) do
    if (Index < Length(Marks)) and Marks[Index] and (FVisible[Index].Name <> '..') then
    begin
      if not FVisible[Index].IsDirectory then
        Inc(FMeasureTotal, FVisible[Index].SizeBytes)
      else if not FVisible[Index].IsReparsePoint then
        Inc(FMeasurePending);
    end;
  if FMeasurePending = 0 then
  begin
  FView.ShowStatus(Format(UiText(FLanguage, 'panel.selected_size',
    'Selected size: %s'), [FileSizeText(FMeasureTotal, FFormat)]));
    Exit;
  end;
  FView.ShowStatus(UiText(FLanguage, 'panel.calculating_selected',
    'Calculating selected size...'));
  for Index := 0 to High(FVisible) do
    if (Index < Length(Marks)) and Marks[Index] and (FVisible[Index].Name <> '..') and
      FVisible[Index].IsDirectory and not FVisible[Index].IsReparsePoint then
      StartMeasureSelectionFolder(FVisible[Index].Location, Request);
end;

procedure TFilePanelPresenter.StartMeasureSelectionFolder(const ALocation: TFileLocation;
  const ARequest: ICancellationSource);
begin
  FSizeJobs.Measure(ALocation, ARequest,
    procedure(const AOutcome: TOperationOutcome; ASize: Int64)
    begin
      if ARequest.IsCancellationRequested then
        Exit;
      if AOutcome.Status = osSucceeded then
      begin
        FFolderSizes.AddOrSetValue(ALocation.Path, ASize);
        Inc(FMeasureTotal, ASize);
      end
      else
        FView.ShowStatus(AOutcome.MessageText);
      Dec(FMeasurePending);
      if FMeasurePending = 0 then
      begin
        FSizeRequest := nil;
        RenderDirectory(VisibleEntries(FDirectory.Entries, FDisplay, FRevealedPath), True);
      FView.ShowStatus(Format(UiText(FLanguage, 'panel.selected_size',
        'Selected size: %s'), [FileSizeText(FMeasureTotal, FFormat)]));
      end;
    end);
end;

procedure TFilePanelPresenter.RenderDirectory(const AEntries: TArray<TFileEntry>; APreserve: Boolean);
var
  Rows: TArray<string>;
  Details: TArray<TFileDetailRow>;
  Index, J, Fallback, FoundIndex: Integer;
  FolderSize: Int64;
  Parent: TFileEntry;
  OldVisible: TArray<TFileEntry>;
  OldCursor: Integer;
  HasOldCursor: Boolean;
begin
  HasOldCursor := APreserve and (FSelection.Cursor >= 0) and
    (FSelection.Cursor < Length(FVisible));
  if HasOldCursor then
  begin
    OldVisible := FVisible;
    OldCursor := FSelection.Cursor;
  end;
  FVisible := AEntries;
  Parent := Default(TFileEntry);
  if not FSearchActive and FNavigator.TryParent(FDirectory.Location, Parent.Location) then
  begin
    Parent.Name := '..';
    Parent.IsDirectory := True;
    FVisible := [Parent] + FVisible;
  end;
  FSelection.Replace(FVisible, APreserve);
  if HasOldCursor and (FSelection.Cursor < 0) then
  begin
    Fallback := -1;
    for J := OldCursor + 1 to High(OldVisible) do
    begin
      FoundIndex := FindEntryLocation(FVisible, OldVisible[J].Location);
      if FoundIndex >= 0 then
      begin
        Fallback := FoundIndex;
        Break;
      end;
    end;
    if Fallback < 0 then
      for J := OldCursor - 1 downto 0 do
      begin
        FoundIndex := FindEntryLocation(FVisible, OldVisible[J].Location);
        if FoundIndex >= 0 then
        begin
          Fallback := FoundIndex;
          Break;
        end;
      end;
    if Fallback < 0 then
      Fallback := 0;
    if Length(FVisible) > 0 then
      FSelection.SetCursor(Fallback);
  end;
  if (FSelection.Cursor < 0) and (Length(FVisible) > 0) then
    FSelection.SetCursor(0);
  SetLength(Rows, Length(FVisible));
  SetLength(Details, Length(FVisible));
  for Index := 0 to High(FVisible) do
  begin
    Details[Index] := FileDetail(FVisible[Index], FDisplay.RowColors, FFormat,
      FLanguage);
    Details[Index].Warning := Details[Index].Warning and FDisplay.ShowIconOverlays;
    Details[Index].Icon := FileRowIcon(FVisible[Index], FDisplay);
    if FVisible[Index].IsDirectory and FFolderSizes.TryGetValue(FVisible[Index].Location.Path, FolderSize) then
      Details[Index].SizeText := FileSizeText(FolderSize, FFormat);
    Rows[Index] := FileDisplayName(FVisible[Index]);
    if FSearchActive then
    begin
      Rows[Index] := FVisible[Index].Location.Path;
      Details[Index].Name := Rows[Index];
    end;
  end;
  FView.ShowDirectory(FDirectory.Location.Path, Rows);
  if Assigned(FDetails) then
    FDetails.ShowDetails(Details);
  if Assigned(FSelectionPresenter) then
    FSelectionPresenter.Refresh;
  FView.ShowStatus('');
end;

procedure TFilePanelPresenter.NavigateUp;
var
  Parent: TFileLocation;
begin
  if FSearchActive then
  begin
    ReturnToFiles;
    Exit;
  end;
  if FNavigator.TryParent(FDirectory.Location, Parent) then
    NavigateCandidate(Parent.Path, nil, ExcludeTrailingPathDelimiter(FDirectory.Location.Path));
end;

procedure TFilePanelPresenter.NavigateRoot;
var
  Root: string;
begin
  if FSearchActive then
  begin
    ReturnToFiles;
    Exit;
  end;
  Root := ExtractFileDrive(FDirectory.Location.Path);
  if Root = '' then
    Exit;
  Root := IncludeTrailingPathDelimiter(Root);
  if SameText(Root, FDirectory.Location.Path) then
    Exit;
  Navigate(Root);
end;

procedure TFilePanelPresenter.Refresh;
begin
  if (FDirectory.Location.Path <> '') and
    ((FRequestedPath = '') or (FRequestedPath = FDirectory.Location.Path)) then
  begin
    if FBranchActive and Assigned(FBranchJobs) then
      ReadBranchLocation(FDirectory.Location)
    else
      ReadDirectory(FDirectory.Location.Path, nil, FRequestedRevealPath);
  end;
end;

procedure TFilePanelPresenter.RefreshIfCurrent(const ALocation: TFileLocation);
begin
  if (FDirectory.Location.ProviderId = ALocation.ProviderId) and
    (FDirectory.Location.Path = ALocation.Path) then
    Refresh;
end;

procedure TFilePanelPresenter.Activate;
begin
  FActivity.Activate(FId);
end;

function TFilePanelPresenter.IsActive: Boolean;
begin
  Result := Assigned(FActivity) and SameText(FActivity.ActiveFrameId, FId);
end;

procedure TFilePanelPresenter.Select(AIndex: Integer);
begin
  FSelection.SetCursor(AIndex);
end;

procedure TFilePanelPresenter.TrackCursor(AIndex: Integer);
begin
  FSelection.TrackCursor(AIndex);
end;

function TFilePanelPresenter.CursorIndex: Integer;
begin
  Result := FSelection.Cursor;
end;

procedure TFilePanelPresenter.MarkLocations(const ALocations: TArray<TFileLocation>);
begin
  FSelection.MarkLocations(ALocations);
  if Assigned(FSelectionPresenter) then
    FSelectionPresenter.Refresh;
end;

procedure TFilePanelPresenter.ConfigureSelection(const AView: ISelectionView);
begin
  FSelectionPresenter := TSelectionPresenter.Create(AView, FSelection,
    function(AIndex: Integer): Boolean
    begin
      Result := MeasureFolder(AIndex);
    end,
    procedure
    begin
      UpdateSummary;
    end,
    procedure
    begin
      MeasureSelection;
    end);
end;

procedure TFilePanelPresenter.ConfigureSelectionProfile(const ABindings: TArray<TSkinBinding>);
begin
  if Assigned(FSelectionPresenter) then
    FSelectionPresenter.Configure(ABindings);
end;

procedure TFilePanelPresenter.OpenSelected;
var
  Entry: TFileEntry;
  Outcome: TOperationOutcome;
begin
  if FSelection.Cursor < 0 then
    Exit;

  Entry := FVisible[FSelection.Cursor];
  if Entry.Name = '..' then
    NavigateUp
  else if Entry.IsDirectory then
    Navigate(Entry.Location.Path)
  else if IsArchiveDirectoryTarget(Entry.Name, Entry.Location.Path) then
    Navigate(Entry.Location.Path)
  else
  begin
    Outcome := FOpener.Open(Entry.Location, Default(TOperationContext));
    if Outcome.Status <> osSucceeded then
      FView.ShowStatus(Outcome.MessageText);
  end;
end;

function TFilePanelPresenter.CurrentLocation: TFileLocation;
begin
  Result := FDirectory.Location;
end;

function TFilePanelPresenter.TryCursorEntry(out AEntry: TFileEntry): Boolean;
begin
  AEntry := Default(TFileEntry);
  Result := (FSelection.Cursor >= 0) and (FVisible[FSelection.Cursor].Name <> '..');
  if Result then
    AEntry := FVisible[FSelection.Cursor];
end;

function TFilePanelPresenter.ResolveDestination(const APath: string;
  out ALocation: TFileLocation): Boolean;
begin
  Result := TryResolve(APath, ALocation);
end;

function TFilePanelPresenter.SelectedEntries: TArray<TFileEntry>;
var
  Entries: TList<TFileEntry>;
  Index: Integer;
  Marks: TArray<Boolean>;
  Cursor: TFileEntry;
begin
  Entries := TList<TFileEntry>.Create;
  try
    Marks := FSelection.Marks;
    for Index := 0 to High(Marks) do
      if Marks[Index] then
        Entries.Add(FVisible[Index]);
    if (Entries.Count = 0) and TryCursorEntry(Cursor) then
      Entries.Add(Cursor);
    Result := Entries.ToArray;
  finally
    Entries.Free;
  end;
end;

function TFilePanelPresenter.AllEntries: TArray<TFileEntry>;
begin
  Result := FVisible;
end;

function TFilePanelPresenter.SelectedLocations: TArray<TFileLocation>;
begin
  Result := FSelection.Locations;
end;

end.
