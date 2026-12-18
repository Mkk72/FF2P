unit FF2P.Fmx.BookmarkSourcePane;

interface

uses
  System.Classes,
  System.SysUtils,
  System.IOUtils,
  System.Math,
  System.Types,
  System.UITypes,
  FMX.Types,
  FMX.Controls,
  FMX.Forms,
  FMX.Layouts,
  FMX.StdCtrls,
  FMX.ListBox,
  FMX.ComboEdit,
  FMX.Grid,
  FMX.Graphics,
  FMX.Objects,
  FF2P.Core.FilePorts,
  FF2P.Presentation.FileView,
  FF2P.Presentation.Language,
  FF2P.Fmx.FileDrag,
  FF2P.Presentation.FileDrag,
  FF2P.Fmx.BookmarkDrag,
  FF2P.Presentation.Bookmarks,
  FF2P.Windows.Paths;

type
  TBookmarkSourceItem = record
    Name, Path, Kind: string;
    IsFolder: Boolean;
  end;

  TBookmarkSourcePane = class(TFrame)
    TopBar: TLayout;
    DriveCombo: TComboBox;
    UpButton: TButton;
    PathLabel: TLabel;
    StatusLabel: TLabel;
    Grid: TStringGrid;
    NameColumn: TStringColumn;
    TypeColumn: TStringColumn;
    procedure DriveComboChange(Sender: TObject);
    procedure UpClick(Sender: TObject);
    procedure GridDblClick(Sender: TObject);
    procedure GridMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState;
      X, Y: Single);
    procedure GridMouseMove(Sender: TObject; Shift: TShiftState; X, Y: Single);
    procedure GridMouseUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState;
      X, Y: Single);
  private
    FPath: string;
    FItems: TArray<TBookmarkSourceItem>;
    FDrag: TFileTransferDrag;
    FLanguage: IUiLanguage;
    FUpdating: Boolean;
    procedure LoadDrives;
    procedure LoadDirectory(const APath: string);
    procedure SelectDrive(const APath: string);
    procedure SetItems(const AItems: TArray<TBookmarkSourceItem>);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Attach(const ALanguage: IUiLanguage; const AInitialPath: string = '');
    procedure ApplyLanguage(const ALanguage: IUiLanguage);
    procedure Reset;
    function CurrentPath: string;
  end;

implementation

uses
  Winapi.Windows;

{$R *.fmx}

constructor TBookmarkSourcePane.Create(AOwner: TComponent);
begin
  inherited;
  FDrag := TFileTransferDrag.Create;
end;

destructor TBookmarkSourcePane.Destroy;
begin
  FDrag.Free;
  inherited;
end;

procedure TBookmarkSourcePane.Attach(const ALanguage: IUiLanguage;
  const AInitialPath: string);
begin
  FLanguage := ALanguage;
  Grid.OnDblClick := GridDblClick;
  Grid.OnMouseDown := GridMouseDown;
  Grid.OnMouseMove := GridMouseMove;
  Grid.OnMouseUp := GridMouseUp;
  LoadDrives;
  if (AInitialPath <> '') and TDirectory.Exists(AInitialPath) then
    LoadDirectory(AInitialPath);
end;

procedure TBookmarkSourcePane.ApplyLanguage(const ALanguage: IUiLanguage);
begin
  FLanguage := ALanguage;
  NameColumn.Header := UiText(ALanguage, 'bookmark.source.name', 'Name');
  TypeColumn.Header := UiText(ALanguage, 'bookmark.source.type', 'Type');
  UpButton.Text := UiText(ALanguage, 'bookmark.source.up', 'Up');
end;

function TBookmarkSourcePane.CurrentPath: string;
begin
  Result := FPath;
end;

procedure TBookmarkSourcePane.Reset;
begin
  if FPath <> '' then
    LoadDirectory(FPath)
  else
    LoadDrives;
end;

procedure TBookmarkSourcePane.LoadDrives;
var
  Buffer: array[0..1023] of Char;
  P: PChar;
  Drive: string;
  Initial: string;
begin
  FUpdating := True;
  try
    DriveCombo.Items.BeginUpdate;
    try
      DriveCombo.Items.Clear;
      if GetLogicalDriveStringsW(High(Buffer), Buffer) > 0 then
      begin
        P := Buffer;
        while P^ <> #0 do
        begin
          Drive := P;
          DriveCombo.Items.Add(Drive);
          Inc(P, Length(Drive) + 1);
        end;
      end;
    finally
      DriveCombo.Items.EndUpdate;
    end;
  finally
    FUpdating := False;
  end;
  Initial := GetEnvironmentVariable('USERPROFILE');
  if Initial = '' then
    Initial := GetCurrentDir;
  if (Initial = '') and (DriveCombo.Items.Count > 0) then
    Initial := DriveCombo.Items[0];
  if (Initial <> '') and TDirectory.Exists(Initial) then
    LoadDirectory(Initial)
  else if DriveCombo.Items.Count > 0 then
    LoadDirectory(DriveCombo.Items[0]);
end;

procedure TBookmarkSourcePane.SelectDrive(const APath: string);
var
  Index: Integer;
  Root: string;
begin
  Root := LowerCase(Copy(APath, 1, 3));
  for Index := 0 to DriveCombo.Items.Count - 1 do
    if LowerCase(Copy(DriveCombo.Items[Index], 1, 3)) = Root then
    begin
      FUpdating := True;
      try
        DriveCombo.ItemIndex := Index;
      finally
        FUpdating := False;
      end;
      Exit;
    end;
end;

procedure TBookmarkSourcePane.SetItems(
  const AItems: TArray<TBookmarkSourceItem>);
var
  Index: Integer;
  Prefix: string;
begin
  FItems := AItems;
  Grid.BeginUpdate;
  try
    Grid.RowCount := Length(FItems);
    for Index := 0 to High(FItems) do
    begin
      if FItems[Index].IsFolder then
        Prefix := #$D83D#$DCC1' '
      else
        Prefix := #$D83D#$DCC4' ';
      Grid.Cells[0, Index] := Prefix + FItems[Index].Name;
      Grid.Cells[1, Index] := FItems[Index].Kind;
    end;
  finally
    Grid.EndUpdate;
  end;
  if Length(FItems) > 0 then
    Grid.Row := 0;
end;

procedure TBookmarkSourcePane.LoadDirectory(const APath: string);
var
  Items: TArray<TBookmarkSourceItem>;
  Dir, FileName, Parent: string;
begin
  if (APath = '') or not TDirectory.Exists(APath) then
    Exit;
  FPath := ExpandFileName(APath);
  PathLabel.Text := FPath;
  SelectDrive(FPath);
  SetLength(Items, 0);
  Parent := ExtractFileDir(ExcludeTrailingPathDelimiter(FPath));
  if (Parent <> '') and not SameText(Parent, FPath) then
  begin
    SetLength(Items, Length(Items) + 1);
    Items[High(Items)].Name := '..';
    Items[High(Items)].Path := Parent;
    Items[High(Items)].Kind := #$00A0;
    Items[High(Items)].IsFolder := True;
  end;
  try
    for Dir in TDirectory.GetDirectories(FPath) do
    begin
      SetLength(Items, Length(Items) + 1);
      Items[High(Items)].Name := ExtractFileName(Dir);
      Items[High(Items)].Path := Dir;
      Items[High(Items)].Kind := UiText(FLanguage, 'bookmark.source.folder', 'Folder');
      Items[High(Items)].IsFolder := True;
    end;
    for FileName in TDirectory.GetFiles(FPath) do
    begin
      SetLength(Items, Length(Items) + 1);
      Items[High(Items)].Name := ExtractFileName(FileName);
      Items[High(Items)].Path := FileName;
      Items[High(Items)].Kind := ExtractFileExt(FileName);
      if Items[High(Items)].Kind = '' then
        Items[High(Items)].Kind := #$00A0;
      Items[High(Items)].IsFolder := False;
    end;
    StatusLabel.Text := '';
  except
    on Error: Exception do
      StatusLabel.Text := Error.Message;
  end;
  SetItems(Items);
end;

procedure TBookmarkSourcePane.DriveComboChange(Sender: TObject);
begin
  if FUpdating or (DriveCombo.ItemIndex < 0) then
    Exit;
  LoadDirectory(DriveCombo.Items[DriveCombo.ItemIndex]);
end;

procedure TBookmarkSourcePane.UpClick(Sender: TObject);
var
  Parent: string;
begin
  Parent := ExtractFileDir(ExcludeTrailingPathDelimiter(FPath));
  if (Parent <> '') and not SameText(Parent, FPath) then
    LoadDirectory(Parent);
end;

procedure TBookmarkSourcePane.GridDblClick(Sender: TObject);
var
  Row: Integer;
begin
  Row := Grid.Row;
  if (Row < 0) or (Row >= Length(FItems)) then
    Exit;
  if FItems[Row].IsFolder then
    LoadDirectory(FItems[Row].Path);
end;

procedure TBookmarkSourcePane.GridMouseDown(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Single);
var
  Row: Integer;
begin
  FDrag.Cancel;
  if Button <> TMouseButton.mbLeft then
    Exit;
  Row := Grid.RowByPoint(X, Y);
  if (Row < 0) or (Row >= Length(FItems)) or (FItems[Row].Name = '..') then
    Exit;
  Grid.Row := Row;
  FDrag.Arm([LocalLocation(FItems[Row].Path)], fdkCopy, '', Grid, X, Y);
end;

procedure TBookmarkSourcePane.GridMouseMove(Sender: TObject; Shift: TShiftState;
  X, Y: Single);
begin
  if ssLeft in Shift then
    FDrag.Move(X, Y);
end;

procedure TBookmarkSourcePane.GridMouseUp(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Single);
begin
  FDrag.Cancel;
end;

end.
