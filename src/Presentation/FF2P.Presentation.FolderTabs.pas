unit FF2P.Presentation.FolderTabs;

interface

uses
  System.SysUtils,
  System.Generics.Collections;

type
  TFolderTabLock = (tlUnlocked, tlLocked, tlSubfolders);
  TFolderTab = record
    Path: string;
    LockRoot: string;
    Lock: TFolderTabLock;
  end;

  TFolderTabState = record
    Items: TArray<TFolderTab>;
    Active: Integer;
  end;

  IFolderTabsView = interface
    procedure ShowTabs(const ATitles: TArray<string>; AActive: Integer);
  end;

  TFolderTabs = class
  private
    FItems: TList<TFolderTab>;
    FActive: Integer;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Add(const APath: string; AInBackground: Boolean);
    function Activate(AIndex: Integer): Boolean;
    function CloseActive: Boolean;
    procedure SetLocation(const APath: string);
    procedure CycleLock;
    procedure Unlock;
    function Allows(const APath: string): Boolean;
    function Current: TFolderTab;
    function Titles: TArray<string>;
    function Snapshot: TFolderTabState;
    procedure Restore(const AState: TFolderTabState);
    property Active: Integer read FActive;
  end;

implementation

uses System.Math;

function TFolderTabs.Snapshot: TFolderTabState;
begin
  Result.Items := FItems.ToArray;
  Result.Active := FActive;
end;

procedure TFolderTabs.Restore(const AState: TFolderTabState);
begin
  if Length(AState.Items) = 0 then
    Exit;
  FItems.Clear;
  FItems.AddRange(AState.Items);
  FActive := EnsureRange(AState.Active, 0, FItems.Count - 1);
end;

constructor TFolderTabs.Create;
begin
  inherited;
  FItems := TList<TFolderTab>.Create;
  Add('', False);
end;

destructor TFolderTabs.Destroy;
begin
  FItems.Free;
  inherited;
end;

procedure TFolderTabs.Add(const APath: string; AInBackground: Boolean);
var
  Tab: TFolderTab;
  Index: Integer;
begin
  Tab := Default(TFolderTab);
  Tab.Path := APath;
  Index := FItems.Add(Tab);
  if not AInBackground then
    FActive := Index;
end;

function TFolderTabs.Activate(AIndex: Integer): Boolean;
begin
  Result := (AIndex >= 0) and (AIndex < FItems.Count) and (AIndex <> FActive);
  if Result then
    FActive := AIndex;
end;

function TFolderTabs.CloseActive: Boolean;
begin
  Result := FItems.Count > 1;
  if Result then
  begin
    FItems.Delete(FActive);
    if FActive = FItems.Count then
      Dec(FActive);
  end;
end;

procedure TFolderTabs.SetLocation(const APath: string);
var
  Tab: TFolderTab;
begin
  Tab := Current;
  Tab.Path := APath;
  FItems[FActive] := Tab;
end;

procedure TFolderTabs.CycleLock;
const
  Next: array[TFolderTabLock] of TFolderTabLock = (tlLocked, tlSubfolders, tlUnlocked);
var
  Tab: TFolderTab;
begin
  Tab := Current;
  if Tab.Path = '' then
    Exit;
  if Tab.Lock = tlUnlocked then
    Tab.LockRoot := Tab.Path;
  Tab.Lock := Next[Tab.Lock];
  FItems[FActive] := Tab;
end;

procedure TFolderTabs.Unlock;
var
  Tab: TFolderTab;
begin
  Tab := Current;
  Tab.Lock := tlUnlocked;
  Tab.LockRoot := '';
  FItems[FActive] := Tab;
end;

function TFolderTabs.Allows(const APath: string): Boolean;
var
  Tab: TFolderTab;
  Root, Path: string;
begin
  Tab := Current;
  if Tab.Lock = tlUnlocked then
    Exit(True);
  if APath = '' then
    Exit(False);
  Root := IncludeTrailingPathDelimiter(ExpandFileName(Tab.LockRoot));
  Path := IncludeTrailingPathDelimiter(ExpandFileName(APath));
  Result := SameText(Path, Root) or ((Tab.Lock = tlSubfolders) and Path.StartsWith(Root, True));
end;

function TFolderTabs.Current: TFolderTab;
begin
  Result := FItems[FActive];
end;

function TFolderTabs.Titles: TArray<string>;
const
  Prefix: array[TFolderTabLock] of string = ('', '[L] ', '[S] ');
var
  Index: Integer;
  Tab: TFolderTab;
  Title: string;
begin
  SetLength(Result, FItems.Count);
  for Index := 0 to High(Result) do
  begin
    Tab := FItems[Index];
    Title := ExtractFileName(ExcludeTrailingPathDelimiter(Tab.Path));
    if Title = '' then
      Title := Tab.Path;
    if Title = '' then
      Title := 'Folder';
    Result[Index] := Prefix[Tab.Lock] + Title;
  end;
end;

end.
