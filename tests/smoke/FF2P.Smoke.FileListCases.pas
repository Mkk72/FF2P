unit FF2P.Smoke.FileListCases;

interface

procedure RunFileListSmoke;

implementation

uses
  System.SysUtils,
  System.Types,
  FF2P.Core.FilePorts,
  FF2P.Core.Operations,
  FF2P.Core.FileCommands,
  FF2P.Presentation.FileView,
  FF2P.Presentation.FilePanel,
  FF2P.Presentation.Workspace,
  FF2P.Windows.Navigation,
  FF2P.Windows.Paths;

type
  TListJobs = class(TInterfacedObject, IDirectoryJobs)
  public
    Entries: TArray<TFileEntry>;
    Dir: TFileLocation;
    procedure SetEntries(const ANames: array of string);
    procedure Read(const ALocation: TFileLocation; const ACancellation: IOperationCancellation;
      const ACompleted: TDirectoryCompletion);
  end;

  TListView = class(TInterfacedObject, IFilePanelView)
  public
    Path, Status: string;
    Rows: TArray<string>;
    procedure ShowDirectory(const APath: string; const ARows: TArray<string>);
    procedure ShowStatus(const AMessage: string);
  end;

  TListOpener = class(TInterfacedObject, IFileOpen)
  public
    function Open(const ALocation: TFileLocation;
      const AContext: TOperationContext): TOperationOutcome;
  end;

var
  CheckCount: Integer = 0;

procedure Check(ACondition: Boolean; const AMessage: string);
begin
  Inc(CheckCount);
  if not ACondition then
    raise Exception.Create('FAIL: ' + AMessage);
  Writeln('PASS: ', AMessage);
end;

procedure TListJobs.SetEntries(const ANames: array of string);
var
  Index: Integer;
begin
  SetLength(Entries, Length(ANames));
  for Index := 0 to High(ANames) do
  begin
    Entries[Index] := Default(TFileEntry);
    Entries[Index].Name := ANames[Index];
    Entries[Index].Location := LocalLocation(IncludeTrailingPathDelimiter(Dir.Path) +
      ANames[Index]);
  end;
end;

procedure TListJobs.Read(const ALocation: TFileLocation;
  const ACancellation: IOperationCancellation; const ACompleted: TDirectoryCompletion);
var
  Contents: TDirectoryContents;
begin
  Contents := Default(TDirectoryContents);
  Contents.Location := ALocation;
  Contents.Entries := Copy(Entries);
  if Assigned(ACompleted) then
    ACompleted(TOperationOutcome.Create(osSucceeded), Contents);
end;

procedure TListView.ShowDirectory(const APath: string; const ARows: TArray<string>);
begin
  Path := APath;
  Rows := ARows;
end;

procedure TListView.ShowStatus(const AMessage: string);
begin
  Status := AMessage;
end;

function TListOpener.Open(const ALocation: TFileLocation;
  const AContext: TOperationContext): TOperationOutcome;
begin
  Result := TOperationOutcome.Create(osSucceeded);
end;

function CursorName(Panel: TFilePanelPresenter): string;
var
  All: TArray<TFileEntry>;
begin
  All := Panel.AllEntries;
  if (Panel.CursorIndex >= 0) and (Panel.CursorIndex < Length(All)) then
    Result := All[Panel.CursorIndex].Name
  else
    Result := '';
end;

procedure SelectName(Panel: TFilePanelPresenter; const AName: string);
var
  All: TArray<TFileEntry>;
  Index: Integer;
begin
  All := Panel.AllEntries;
  for Index := 0 to High(All) do
    if All[Index].Name = AName then
    begin
      Panel.Select(Index);
      Exit;
    end;
  raise Exception.Create('FAIL: entry not found for selection: ' + AName);
end;

function Entry(Name: string; AModified: TDateTime; AIsDirectory: Boolean = False): TFileEntry;
begin
  Result := Default(TFileEntry);
  Result.Name := Name;
  Result.ModifiedAt := AModified;
  Result.IsDirectory := AIsDirectory;
end;

procedure RunFileListSmoke;
const
  CyrName = #$0438#$043C#$044F;
  CyrFile = #$0444#$0430#$0439#$043B;
var
  View: IFilePanelView;
  Jobs: IDirectoryJobs;
  JobsObject: TListJobs;
  ViewObject: TListView;
  OpenerObject: TListOpener;
  ActivityObject: TWorkspaceActivity;
  Activity: IPanelActivity;
  Panel: TFilePanelPresenter;
  Settings, Sorted: TFileViewSettings;
  Items, Rows: TArray<TFileEntry>;
  Names: string;
  Index: Integer;
begin
  CheckCount := 0;

  Check((CompareFileNames('123.txt', 'Alpha') < 0) and
    (CompareFileNames('_name', 'Alpha') < 0) and
    (CompareFileNames('_name', 'Zeta') < 0) and
    (CompareFileNames('2.txt', '10.txt') < 0) and
    (CompareFileNames('file2', 'file10') < 0) and
    (CompareFileNames('A2', 'A10') < 0) and
    (CompareFileNames('a', 'a') = 0),
    'name comparison puts digits and symbols first, then letters, and compares numbers naturally');
  Check((CompareFileNames('_' + CyrName, CyrName) < 0) and
    (CompareFileNames(CyrFile + '2', CyrFile + '10') < 0) and
    (CompareFileNames('-dash', '_name') < 0),
    'name comparison is case-insensitive for Cyrillic letters and keeps numeric order');

  SetLength(Items, 11);
  Items[0] := Entry('Zeta', 0);
  Items[1] := Entry('alpha', 0);
  Items[2] := Entry('_name', 0);
  Items[3] := Entry('file10.txt', 0);
  Items[4] := Entry('file2.txt', 0);
  Items[5] := Entry('file1.txt', 0);
  Items[6] := Entry('10.txt', 0);
  Items[7] := Entry('2.txt', 0);
  Items[8] := Entry('-dash', 0);
  Items[9] := Entry('A10', 0);
  Items[10] := Entry('A2', 0);
  Settings := DefaultFileViewSettings;
  Rows := VisibleEntries(Items, Settings);
  Names := '';
  for Index := 0 to High(Rows) do
  begin
    if Names <> '' then
      Names := Names + '|';
    Names := Names + Rows[Index].Name;
  end;
  Check(Names = '-dash|2.txt|10.txt|_name|A2|A10|alpha|file1.txt|file2.txt|file10.txt|Zeta',
    'the visible file list orders symbols/digits first, then letters, with natural numbers');

  SetLength(Items, 4);
  Items[0] := Entry('old.txt', EncodeDate(2026, 1, 1));
  Items[1] := Entry('newest.txt', EncodeDate(2026, 1, 3));
  Items[2] := Entry('middle.txt', EncodeDate(2026, 1, 2));
  Items[3] := Entry('folder', EncodeDate(2025, 1, 1), True);
  Settings := ChangeFileSort(DefaultFileViewSettings, fsModified, False);
  Check((Settings.Sort = fsModified) and Settings.Reverse,
    'the first click on the Date column chooses newest-first order');
  Rows := VisibleEntries(Items, Settings);
  Check((Length(Rows) = 4) and (Rows[0].Name = 'folder') and
    (Rows[1].Name = 'newest.txt') and (Rows[2].Name = 'middle.txt') and
    (Rows[3].Name = 'old.txt'),
    'Date sorting shows folders first and newer files before older files');
  Sorted := ChangeFileSort(Settings, fsModified, False);
  Check((Sorted.Sort = fsModified) and not Sorted.Reverse,
    'the second click on the Date column switches to oldest-first order');
  Settings := ChangeFileSort(DefaultFileViewSettings, fsSize, False);
  Check((Settings.Sort = fsSize) and not Settings.Reverse,
    'the first click on the Size column remains ascending');
  Settings := ChangeFileSort(Settings, fsModified, False);
  Check((Settings.Sort = fsModified) and Settings.Reverse,
    'switching from another column to Date starts with newest-first order');
  Settings := ChangeFileSort(DefaultFileViewSettings, fsModified, True);
  Check((Length(Settings.SecondarySort) = 1) and
    (Settings.SecondarySort[0].Column = fsModified) and
    Settings.SecondarySort[0].Reverse,
    'Shift+click on Date adds newest-first as a secondary sort key');

  Check((SameText(PanelDriveRoot('D:\0\file.txt'), 'D:\')) and
    (SameText(PanelDriveRoot('c:\'), 'C:\')) and
    (SameText(PanelDriveRoot('\\server\share\dir\file'), '\\server\share\')) and
    (PanelDriveRoot('relative\path') = ''),
    'panel drive roots are derived for local, drive-root and UNC paths');

  JobsObject := TListJobs.Create;
  Jobs := JobsObject;
  ViewObject := TListView.Create;
  View := ViewObject;
  OpenerObject := TListOpener.Create;
  ActivityObject := TWorkspaceActivity.Create;
  Activity := ActivityObject;
  Panel := TFilePanelPresenter.Create('files.test', View, Jobs,
    TWindowsLocationNavigator.Create, OpenerObject, Activity);
  try
    JobsObject.Dir := LocalLocation('C:\work');
    JobsObject.SetEntries(['a.txt', 'b.txt', 'c.txt', 'd.txt']);
    Panel.Navigate('C:\work');
    Check(CursorName(Panel) = '..', 'a freshly opened folder points the cursor at the parent row');

    SelectName(Panel, 'b.txt');
    JobsObject.SetEntries(['a.txt', 'c.txt', 'd.txt']);
    Panel.Refresh;
    Check(CursorName(Panel) = 'c.txt',
      'after deleting the cursor file the cursor moves to the file below it');

    SelectName(Panel, 'd.txt');
    JobsObject.SetEntries(['a.txt', 'c.txt']);
    Panel.Refresh;
    Check(CursorName(Panel) = 'c.txt',
      'after deleting the last file the cursor moves to the previous surviving file');

    SelectName(Panel, 'a.txt');
    JobsObject.SetEntries(['a.txt', 'b.txt', 'c.txt', 'd.txt', 'e.txt']);
    Panel.Refresh;
    SelectName(Panel, 'b.txt');
    JobsObject.SetEntries(['a.txt', 'e.txt']);
    Panel.Refresh;
    Check(CursorName(Panel) = 'e.txt',
      'deleting a block below the cursor lands on the first surviving file after the block');

    SelectName(Panel, 'e.txt');
    JobsObject.SetEntries([]);
    Panel.Refresh;
    Check((CursorName(Panel) = '..') and (Length(Panel.AllEntries) = 1),
      'deleting all files leaves the cursor on the parent row');

    JobsObject.SetEntries(['only.txt']);
    Panel.Refresh;
    SelectName(Panel, 'only.txt');
    JobsObject.SetEntries([]);
    Panel.Refresh;
    Check((CursorName(Panel) = '..') and (Panel.CursorIndex = 0),
      'deleting the single file in a folder falls back to the parent row');

    JobsObject.SetEntries(['a.txt', 'b.txt', 'c.txt']);
    Panel.Refresh;
    SelectName(Panel, 'b.txt');
    JobsObject.SetEntries(['a.txt', 'b.txt', 'new.txt', 'c.txt']);
    Panel.Refresh;
    Check(CursorName(Panel) = 'b.txt',
      'refreshing the destination after copying a file keeps the cursor on the same entry');

    JobsObject.Dir := LocalLocation('C:\other');
    JobsObject.SetEntries(['x.txt']);
    Panel.Navigate('C:\other');
    Check(CursorName(Panel) = '..',
      'navigating to another folder starts with the cursor on the parent row');
  finally
    Panel.Free;
    View := nil;
    Jobs := nil;
    Activity := nil;
  end;

  Writeln(Format('File List Core Tests Found: %d; Passed: %d', [CheckCount, CheckCount]));
end;

end.
