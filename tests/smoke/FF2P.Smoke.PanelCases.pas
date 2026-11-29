unit FF2P.Smoke.PanelCases;

interface

uses
  System.SysUtils,
  FF2P.Smoke.Temp,
  System.IOUtils,
  FF2P.Storage.FileViewJson,
  FF2P.Storage.AliasesJson,
  FF2P.Storage.SettingsIni,
  FF2P.Presentation.FolderTabs,
  FF2P.Presentation.FileView,
  System.Generics.Collections,
  FF2P.Core.FilePorts,
  FF2P.Core.FileCommands,
  FF2P.Core.Operations,
  FF2P.Presentation.Workspace,
  FF2P.Presentation.FilePanel,
  FF2P.Windows.Navigation;

procedure RunPanelSmoke;
procedure RunViewSmoke;

implementation

type
  TPendingRead = record
    Location: TFileLocation;
    Cancellation: IOperationCancellation;
    Callback: TDirectoryCompletion;
  end;

  TTestJobs = class(TInterfacedObject, IDirectoryJobs)
  private
    FPending: TList<TPendingRead>;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Read(const ALocation: TFileLocation; const ACancellation: IOperationCancellation;
      const ACompleted: TDirectoryCompletion);
    function Cancelled(AIndex: Integer): Boolean;
    procedure Complete(AIndex: Integer; AStatus: TOperationStatus);
  end;

  TTestView = class(TInterfacedObject, IFilePanelView)
  public
    Path, Status: string;
    Rows: TArray<string>;
    procedure ShowDirectory(const APath: string; const ARows: TArray<string>);
    procedure ShowStatus(const AMessage: string);
  end;

  TTestOpener = class(TInterfacedObject, IFileOpen)
  public
    OpenedPath: string;
    function Open(const ALocation: TFileLocation; const AContext: TOperationContext): TOperationOutcome;
  end;

constructor TTestJobs.Create;
begin
  inherited;
  FPending := TList<TPendingRead>.Create;
end;

destructor TTestJobs.Destroy;
begin
  FPending.Free;
  inherited;
end;

procedure TTestJobs.Read(const ALocation: TFileLocation;
  const ACancellation: IOperationCancellation; const ACompleted: TDirectoryCompletion);
var
  Job: TPendingRead;
begin
  Job.Location := ALocation;
  Job.Cancellation := ACancellation;
  Job.Callback := ACompleted;
  FPending.Add(Job);
end;

function TTestJobs.Cancelled(AIndex: Integer): Boolean;
begin
  Result := FPending[AIndex].Cancellation.IsCancellationRequested;
end;

procedure TTestJobs.Complete(AIndex: Integer; AStatus: TOperationStatus);
var
  Data: TDirectoryContents;
  Job: TPendingRead;
begin
  Job := FPending[AIndex];
  Data.Location := Job.Location;
  SetLength(Data.Entries, 2);
  Data.Entries[0].Name := 'child';
  Data.Entries[0].IsDirectory := True;
  Data.Entries[1].Name := 'report.txt';
  Data.Entries[1].Location.ProviderId := Job.Location.ProviderId;
  Data.Entries[1].Location.Path := Job.Location.Path + '\report.txt';
  Job.Callback(TOperationOutcome.Create(AStatus, 'Read failed'), Data);
end;

procedure TTestView.ShowDirectory(const APath: string; const ARows: TArray<string>);
begin
  Path := APath;
  Rows := ARows;
end;

procedure TTestView.ShowStatus(const AMessage: string);
begin
  Status := AMessage;
end;

function TTestOpener.Open(const ALocation: TFileLocation;
  const AContext: TOperationContext): TOperationOutcome;
begin
  OpenedPath := ALocation.Path;
  Result := TOperationOutcome.Create(osSucceeded);
end;

procedure Check(AValue: Boolean; const AScenario: string);
begin
  if not AValue then
    raise Exception.Create('FAIL: ' + AScenario);
  Writeln('PASS: ', AScenario);
end;

procedure RunPanelSmoke;
var
  JobsObject: TTestJobs;
  Jobs: IDirectoryJobs;
  ViewObject: TTestView;
  View: IFilePanelView;
  OpenerObject: TTestOpener;
  ActivityObject: TWorkspaceActivity;
  Activity: IPanelActivity;
  Presenter: TFilePanelPresenter;
begin
  JobsObject := TTestJobs.Create;
  Jobs := JobsObject;
  ViewObject := TTestView.Create;
  View := ViewObject;
  OpenerObject := TTestOpener.Create;
  ActivityObject := TWorkspaceActivity.Create;
  Activity := ActivityObject;
  Presenter := TFilePanelPresenter.Create('files.test', View, Jobs,
    TWindowsLocationNavigator.Create, OpenerObject, Activity);
  try
    Presenter.Navigate('C:\older');
    Presenter.Navigate('C:\newer');
    Check(JobsObject.Cancelled(0), 'second directory request cancels first');
    JobsObject.Complete(1, osSucceeded);
    JobsObject.Complete(0, osSucceeded);
    Check((ViewObject.Path = 'C:\newer') and (Length(ViewObject.Rows) = 3) and
      (ViewObject.Rows[0] = '..') and (ViewObject.Rows[1] = 'child/'), 'late completion cannot replace newer view');

    Presenter.Navigate('C:\failed');
    JobsObject.Complete(2, osFailed);
    Check((ViewObject.Path = 'C:\newer') and (ViewObject.Status = 'Read failed'),
      'failed navigation preserves previous contents');
    Presenter.Activate;
    Presenter.Select(2);
    Presenter.OpenSelected;
    Check((ActivityObject.ActiveId = 'files.test') and
      (OpenerObject.OpenedPath = 'C:\newer\report.txt'), 'focus and file opening use injected ports');

    Presenter.Navigate('C:\discarded');
    Presenter.Navigate('@missing');
    Check(JobsObject.Cancelled(3) and (ViewObject.Path = 'C:\newer') and
      (ViewObject.Status = 'Unknown path alias: @missing'),
      'unknown alias leaves current contents and cancels stale navigation');

    Presenter.Navigate('C:\next');
    Presenter.RefreshIfCurrent(Presenter.CurrentLocation);
    Check(not JobsObject.Cancelled(4), 'copy refresh does not interrupt navigation to another folder');
  finally
    Presenter.Free;
  end;
  Check(JobsObject.Cancelled(4), 'closing panel cancels pending directory request');
  JobsObject.Complete(4, osSucceeded);
  Check(ViewObject.Status = 'Loading...', 'completion after destruction does not touch the view');
  Writeln('A3 Headless Tests Found: 7; Passed: 7');
  Writeln('B3 Alias Navigation Tests Found: 1; Passed: 1');
end;

procedure CheckPanelNavigation;
const
  LeftProfile = 'commander--files.left';
  RightProfile = 'commander--files.right';
var
  Root, FileName: string;
  Store: IPanelNavigationStore;
  LeftJobs, RightJobs: TTestJobs;
  LeftJobsPort, RightJobsPort: IDirectoryJobs;
  LeftPanel, RightPanel: TFilePanelPresenter;

  function Panel(const AId, AProfile: string; const AJobs: IDirectoryJobs): TFilePanelPresenter;
  begin
    Result := TFilePanelPresenter.Create(AId, TTestView.Create, AJobs,
      TWindowsLocationNavigator.Create, TTestOpener.Create, TWorkspaceActivity.Create);
    Result.ConfigureNavigation(AProfile, Store);
  end;

begin
  Root := CreateSmokeRoot('PanelNavigation');
  try
    FileName := TPath.Combine(Root, 'panel-navigation.ini');
    Store := TPanelNavigationIni.Create(FileName);
    LeftJobs := TTestJobs.Create;
    LeftJobsPort := LeftJobs;
    RightJobs := TTestJobs.Create;
    RightJobsPort := RightJobs;
    LeftPanel := Panel('files.left', LeftProfile, LeftJobsPort);
    RightPanel := Panel('files.right', RightProfile, RightJobsPort);
    try
      LeftPanel.Navigate('D:\left-history');
      LeftJobs.Complete(0, osSucceeded);
      LeftPanel.Navigate('C:\left');
      LeftJobs.Complete(1, osSucceeded);
      RightPanel.Navigate('D:\right');
      RightJobs.Complete(0, osSucceeded);
    finally
      LeftPanel.Free;
      RightPanel.Free;
    end;

    Store := TPanelNavigationIni.Create(FileName);
    Check((Store.LastDirectory(LeftProfile, '') = 'C:\left') and
      (Store.LastDirectory(LeftProfile, 'D:') = 'D:\left-history') and
      (Store.LastDirectory(RightProfile, 'D:') = 'D:\right'),
      'INI keeps current directory and independent drive histories after reopening');
    LeftPanel := Panel('files.left', LeftProfile, LeftJobsPort);
    RightPanel := Panel('files.right', RightProfile, RightJobsPort);
    try
      LeftPanel.RestoreDirectory('C:\fallback');
      RightPanel.RestoreDirectory('C:\fallback');
      LeftJobs.Complete(2, osSucceeded);
      RightJobs.Complete(1, osSucceeded);
      Check((LeftPanel.CurrentLocation.Path = 'C:\left') and (RightPanel.CurrentLocation.Path = 'D:\right'),
        'both panel directories are restored on startup');
      LeftPanel.OpenDrive('D:\', [RightPanel.CurrentLocation.Path]);
      LeftJobs.Complete(3, osSucceeded);
      Check(LeftPanel.CurrentLocation.Path = 'D:\right', 'drive button prefers the adjacent panel directory');
      LeftPanel.OpenDrive('C:\', ['D:\right']);
      LeftJobs.Complete(4, osSucceeded);
      Check(LeftPanel.CurrentLocation.Path = 'C:\left', 'switching drives restores the last folder on this panel');
      LeftPanel.OpenDrive('D:\', ['D:\unavailable']);
      LeftJobs.Complete(5, osFailed);
      LeftJobs.Complete(6, osSucceeded);
      Check(LeftPanel.CurrentLocation.Path = 'D:\right',
        'an unavailable adjacent folder falls back to the panel drive history');
      LeftPanel.OpenDrive('Z:\', ['D:\right']);
      LeftJobs.Complete(7, osSucceeded);
      Check(LeftPanel.CurrentLocation.Path = 'Z:\', 'a drive with no history opens its root');
      Store.SaveDirectory(LeftProfile, 'Z:', 'Z:\gone');
      LeftPanel.RestoreDirectory('C:\fallback');
      LeftJobs.Complete(8, osFailed);
      LeftJobs.Complete(9, osSucceeded);
      Check(LeftPanel.CurrentLocation.Path = 'C:\fallback', 'an unavailable saved startup folder uses the default');
    finally
      LeftPanel.Free;
      RightPanel.Free;
    end;
  finally
    RemoveSmokeRoot(Root);
  end;
end;

procedure CheckAliasResolution(const AFileName: string);
var
  Navigator: ILocationNavigator;
  Rejected: Boolean;
begin
  Navigator := TWindowsLocationNavigator.Create(TAliasJsonSource.Create(AFileName));
  TFile.WriteAllBytes(AFileName, TEncoding.UTF8.GetBytes('{"team":"\\\\server\\share\\work"}'));
  Check(Navigator.FromText('@TEAM/reports/2026').Path = '\\server\share\work\reports\2026',
    'UNC alias expands a nested path with case-insensitive lookup');
  TFile.WriteAllBytes(AFileName, TEncoding.UTF8.GetBytes('{"team":"\\\\other\\data"}'));
  Check(Navigator.FromText('@team').Path = '\\other\data',
    'changing alias configuration updates existing references');
  Check(Navigator.FromText('\\server\share\file').Path = '\\server\share\file',
    'direct UNC paths keep their spelling');
  Rejected := False;
  try
    Navigator.FromText('@team\..\outside');
  except
    on EArgumentException do
      Rejected := True;
  end;
  Check(Rejected, 'alias suffix cannot escape the configured root');
  Writeln('B3 Alias Resolution Tests Found: 4; Passed: 4');
end;

procedure CheckViewStore;
var
  Root: string;
  Store: IFileViewStore;
  Settings, ResultSettings: TFileViewSettings;
begin
  Root := CreateSmokeRoot('Views');
  try
    CheckAliasResolution(TPath.Combine(Root, 'aliases.json'));
    Settings := Default(TFileViewSettings);
    Settings.Sort := fsModified;
    Settings.Reverse := True;
    Settings := ChangeFileSort(Settings, fsExtension, True);
    Settings := ChangeFileSort(Settings, fsSize, True);
    Settings := ChangeFileSort(Settings, fsSize, True);
    Settings.Detailed := True;
    Settings.HideFileIcons := True;
    Settings.Hidden := [dcExtension, dcModified];
    Settings.Pattern := '*' + #$0444 + '*.txt';
    SetLength(Settings.RowColors, 1);
    Settings.RowColors[0].Scope := rcFiles;
    Settings.RowColors[0].NameMask := '*.txt';
    Settings.RowColors[0].Path := 'D:\work\notes.txt';
    Settings.RowColors[0].Background := $FFCEF6CE;
    Store := TFileViewJsonStore.Create(Root);
    Store.Save('commander--files.left', Settings);
    Store := nil;
    Store := TFileViewJsonStore.Create(Root);
    ResultSettings := Store.Load('commander--files.left');
    if (ResultSettings.Sort <> Settings.Sort) or (ResultSettings.Pattern <> Settings.Pattern) or
      (ResultSettings.Hidden <> Settings.Hidden) or not ResultSettings.Detailed or not ResultSettings.Reverse then
      raise Exception.Create('FAIL: profile lost settings after reopening storage');
    Check((Length(ResultSettings.SecondarySort) = 2) and
      (ResultSettings.SecondarySort[0].Column = fsExtension) and
      not ResultSettings.SecondarySort[0].Reverse and
      (ResultSettings.SecondarySort[1].Column = fsSize) and
      ResultSettings.SecondarySort[1].Reverse, 'profile preserves sort order and directions');
    if (Length(ResultSettings.RowColors) <> 1) or
      (ResultSettings.RowColors[0].Scope <> rcFiles) or
      (ResultSettings.RowColors[0].NameMask <> '*.txt') or
      (ResultSettings.RowColors[0].Path <> 'D:\work\notes.txt') or
      (ResultSettings.RowColors[0].Background <> $FFCEF6CE) then
      raise Exception.Create('FAIL: profile lost row color rules');
    if not ResultSettings.HideFileIcons or ResultSettings.HideFolderIcons then
      raise Exception.Create('FAIL: profile lost independent icon switches');
    ResultSettings := Store.Load('commander--files.right');
    if ResultSettings.HideFileIcons or ResultSettings.HideFolderIcons then
      raise Exception.Create('FAIL: icon switches leaked into a neighboring profile');
    if not ResultSettings.Detailed or (ResultSettings.Pattern <> '') or
      (Length(ResultSettings.RowColors) <> 0) then
      raise Exception.Create('FAIL: profile leaked into another file frame');
  finally
    RemoveSmokeRoot(Root);
  end;
end;

procedure CheckRowColors;
var
  Entry: TFileEntry;
  Rules: TArray<TRowColorRule>;
begin
  Entry := Default(TFileEntry);
  Entry.Name := 'readme.txt';
  Entry.Location.Path := 'D:\work\readme.txt';
  SetLength(Rules, 3);
  Rules[0].Path := 'd:\work\readme.txt';
  Rules[0].Background := $FF112233;
  Rules[1].Scope := rcFiles;
  Rules[1].NameMask := '*.txt';
  Rules[1].Background := $FF223344;
  Rules[2].Scope := rcFolders;
  Rules[2].Background := $FF334455;
  ValidateRowColors(Rules);
  if FileDetail(Entry, Rules).Background <> $FF112233 then
    raise Exception.Create('FAIL: exact row color must win over a later mask');
  Entry.Location.Path := 'D:\other\readme.txt';
  if FileDetail(Entry, Rules).Background <> $FF223344 then
    raise Exception.Create('FAIL: row color mask does not match a file');
  Entry.IsDirectory := True;
  if FileDetail(Entry, Rules).Background <> $FF334455 then
    raise Exception.Create('FAIL: file color rules should skip directories');
  Entry.IsDirectory := False;
  Entry.Name := 'other.zip';
  if FileDetail(Entry, Rules).Background <> 0 then
    raise Exception.Create('FAIL: rows without a matching rule use the theme color');
end;

procedure CheckFileIcons;
var
  Entry: TFileEntry;
  Settings: TFileViewSettings;
begin
  Entry := Default(TFileEntry);
  Settings := Default(TFileViewSettings);
  if FileRowIcon(Entry, Settings) <> riFile then
    raise Exception.Create('FAIL: files show icons by default');
  Settings.HideFileIcons := True;
  if FileRowIcon(Entry, Settings) <> riNone then
    raise Exception.Create('FAIL: file icon switch leaves an icon on a file');
  Entry.IsDirectory := True;
  if FileRowIcon(Entry, Settings) <> riFolder then
    raise Exception.Create('FAIL: file icon switch affects folders');
  Settings.HideFolderIcons := True;
  Settings.HideFileIcons := False;
  if FileRowIcon(Entry, Settings) <> riNone then
    raise Exception.Create('FAIL: folder icon switch leaves an icon on a folder');
  Entry.IsDirectory := False;
  if FileRowIcon(Entry, Settings) <> riFile then
    raise Exception.Create('FAIL: folder icon switch affects files');
end;

procedure CheckSummary;
var
  Entries: TArray<TFileEntry>;
  Summary: string;
begin
  SetLength(Entries, 4);
  Entries[0].Name := '..';
  Entries[0].IsDirectory := True;
  Entries[1].Name := 'folder';
  Entries[1].IsDirectory := True;
  Entries[2].Name := 'fileA';
  Entries[2].SizeBytes := 1024;
  Entries[3].Name := 'fileB';
  Entries[3].SizeBytes := 4096;
  Summary := FileSummaryText(Entries, [True, False, True, False]);
  Check(Summary.StartsWith('1 '#$041A#$0431' '#$0438#$0437' 5 '#$041A#$0431) and
    Summary.Contains(': 1 '#$0438#$0437' 2,') and Summary.EndsWith(': 0 '#$0438#$0437' 1'),
    'selection summary counts bytes, files and folders without the parent row');
end;

procedure RunViewSmoke;
var
  Tabs: TFolderTabs;
  Items, Rows: TArray<TFileEntry>;
  View: TFileViewSettings;
begin
  Tabs := TFolderTabs.Create;
  try
    Tabs.SetLocation('C:\work');
    Tabs.Add('D:\other', True);
    if (Tabs.Active <> 0) or not Tabs.Activate(1) or (Tabs.Current.Path <> 'D:\other') then
      raise Exception.Create('FAIL: background tab changes active location');
    Tabs.CycleLock;
    if Tabs.Allows('D:\other\child') then
      raise Exception.Create('FAIL: full lock admits another path');
    Tabs.CycleLock;
    if not Tabs.Allows('D:\other\child') or Tabs.Allows('D:\other-extra') or
      Tabs.Allows('D:\other\..\outside') then
      raise Exception.Create('FAIL: partial lock does not respect path boundaries');
    if not Tabs.CloseActive or Tabs.CloseActive or (Tabs.Current.Path <> 'C:\work') then
      raise Exception.Create('FAIL: close tab or keep final tab');
  finally
    Tabs.Free;
  end;

  SetLength(Items, 3);
  Items[0].Name := 'a.txt';
  Items[0].SizeBytes := 9;
  Items[1].Name := 'b.txt';
  Items[1].SizeBytes := 3;
  Items[2].Name := 'src';
  Items[2].IsDirectory := True;
  View := Default(TFileViewSettings);
  View.Sort := fsSize;
  Rows := VisibleEntries(Items, View);
  if (Length(Rows) <> 3) or (Rows[0].Name <> 'src') or (Rows[1].Name <> 'b.txt') then
    raise Exception.Create('FAIL: sorting by size and folder precedence');
  View.Pattern := '*.txt';
  View.Reverse := True;
  Rows := VisibleEntries(Items, View);
  if (Length(Rows) <> 2) or (Rows[0].Name <> 'a.txt') or (FileDetail(Rows[0]).SizeText <> '9') then
    raise Exception.Create('FAIL: mask, reverse order or formatted details');
  View := ChangeFileSort(DefaultFileViewSettings, fsExtension, False);
  View := ChangeFileSort(View, fsSize, True);
  Rows := VisibleEntries(Items, View);
  Check((Rows[0].Name = 'src') and (Rows[1].Name = 'b.txt'),
    'secondary size orders files with equal extension');
  View := ChangeFileSort(View, fsSize, True);
  Rows := VisibleEntries(Items, View);
  Check((Rows[0].Name = 'src') and (Rows[1].Name = 'a.txt'),
    'reversing secondary size preserves the primary sort and directory precedence');
  View := ChangeFileSort(View, fsSize, False);
  Check((View.Sort = fsSize) and not View.Reverse and (Length(View.SecondarySort) = 0),
    'plain header click replaces the ordered sort keys');
  CheckViewStore;
  CheckPanelNavigation;
  Writeln('Panel Navigation Tests Found: 7; Passed: 7');
  CheckRowColors;
  CheckFileIcons;
  CheckSummary;
  Writeln('B2 Headless Tests Found: 17; Passed: 17');
end;

end.
