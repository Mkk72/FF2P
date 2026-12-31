unit FF2P.Fmx.DriveList;

interface

uses
  System.Classes,
  System.SysUtils,
  System.UITypes,
  FMX.Types,
  FMX.Controls,
  FMX.Controls.Presentation,
  FMX.Forms,
  FMX.ListBox,
  FMX.Objects,
  FF2P.Presentation.DriveList,
  FF2P.Fmx.DriveListRow;

type
  TDriveListPickEvent = reference to procedure(const AEntry: TDriveListEntry);

  TDriveListFrame = class(TFrame)
    Surface: TRectangle;
    DriveList: TListBox;
    procedure DriveListClick(const Sender: TCustomListBox; const Item: TListBoxItem);
    procedure DriveListKeyDown(Sender: TObject; var Key: Word; var KeyChar: WideChar;
      Shift: TShiftState);
    procedure DriveListChange(Sender: TObject);
  private
    FEntries: TDriveListEntries;
    FRows: TArray<TDriveListRowFrame>;
    FOnPick: TDriveListPickEvent;
    FOnCancel: TProc;
    FSelectedIndex: Integer;
    FUpdating: Boolean;
    procedure PickSelected;
    procedure UpdateSelection;
  public
    procedure Attach(const AEntries: TDriveListEntries; const AInitialIndex: Integer);
    procedure SelectIndex(const AIndex: Integer);
    procedure ActivateSelected;
    { True when the key belongs to the list. }
    function HandleKey(AKey: Word; AChar: Char): Boolean;
    procedure FocusList;
    function SelectedEntry: TDriveListEntry;
    property Entries: TDriveListEntries read FEntries;
    property SelectedIndex: Integer read FSelectedIndex;
    property OnPick: TDriveListPickEvent read FOnPick write FOnPick;
    property OnCancel: TProc read FOnCancel write FOnCancel;
  end;

const
  DriveListRowHeight = 19;
  DriveListPopupWidth = 236;

implementation

uses
  FF2P.Fmx.AppFonts;

{$R *.fmx}

procedure TDriveListFrame.Attach(const AEntries: TDriveListEntries;
  const AInitialIndex: Integer);
var
  Item: TListBoxItem;
  Row: TDriveListRowFrame;
  Index, Selected: Integer;
begin
  FEntries := AEntries;
  FRows := nil;
  FSelectedIndex := -1;
  FUpdating := True;
  try
    DriveList.Items.BeginUpdate;
    try
      DriveList.Items.Clear;
      DriveList.ItemHeight := DriveListRowHeight;
      for Index := 0 to High(AEntries) do
      begin
        Item := TListBoxItem.Create(DriveList);
        Item.Text := '';
        Item.StyledSettings := Item.StyledSettings - [TStyledSetting.FontColor];
        Item.TextSettings.FontColor := TAlphaColors.Null;
        Item.Size.PlatformDefault := False;
        Item.Height := DriveListRowHeight;
        DriveList.AddObject(Item);
        Row := TDriveListRowFrame.Create(Item);
        Row.Parent := Item;
        Row.Align := TAlignLayout.Client;
        Row.ShowEntry(AEntries[Index]);
        FRows := FRows + [Row];
      end;
    finally
      DriveList.Items.EndUpdate;
    end;
    ApplyFontToControlTree(Self, GetCurrentUiFonts.Drives);
    if Length(AEntries) = 0 then
      Selected := -1
    else if (AInitialIndex < 0) or (AInitialIndex >= Length(AEntries)) then
      Selected := 0
    else
      Selected := AInitialIndex;
    FSelectedIndex := Selected;
    DriveList.ItemIndex := Selected;
  finally
    FUpdating := False;
  end;
  UpdateSelection;
end;

procedure TDriveListFrame.UpdateSelection;
var
  Index: Integer;
begin
  for Index := 0 to High(FRows) do
    FRows[Index].SetSelected(Index = FSelectedIndex);
end;

procedure TDriveListFrame.PickSelected;
begin
  if (FSelectedIndex >= 0) and (FSelectedIndex < Length(FEntries)) and
    Assigned(FOnPick) then
    FOnPick(FEntries[FSelectedIndex]);
end;

procedure TDriveListFrame.SelectIndex(const AIndex: Integer);
begin
  if (AIndex < 0) or (AIndex >= Length(FEntries)) then
    Exit;
  DriveList.ItemIndex := AIndex;
  FSelectedIndex := AIndex;
  UpdateSelection;
  DriveList.ScrollToItem(DriveList.ItemByIndex(AIndex));
end;

procedure TDriveListFrame.ActivateSelected;
begin
  PickSelected;
end;

function TDriveListFrame.SelectedEntry: TDriveListEntry;
begin
  if (FSelectedIndex >= 0) and (FSelectedIndex < Length(FEntries)) then
    Result := FEntries[FSelectedIndex]
  else
    Result := Default(TDriveListEntry);
end;

procedure TDriveListFrame.FocusList;
begin
  DriveList.SetFocus;
end;

procedure TDriveListFrame.DriveListClick(const Sender: TCustomListBox;
  const Item: TListBoxItem);
begin
  if Assigned(Item) then
    DriveList.ItemIndex := Item.Index;
  PickSelected;
end;

procedure TDriveListFrame.DriveListKeyDown(Sender: TObject; var Key: Word;
  var KeyChar: WideChar; Shift: TShiftState);
begin
  if (Shift * [ssCtrl, ssAlt, ssCommand] = []) and HandleKey(Key, KeyChar) then
  begin
    Key := 0;
    KeyChar := #0;
  end;
end;

function TDriveListFrame.HandleKey(AKey: Word; AChar: Char): Boolean;
var
  Step: TDriveListStep;
begin
  Step := DriveListKeyStep(FEntries, FSelectedIndex,
    Trunc(DriveList.Height / DriveListRowHeight), AKey, AChar);
  Result := Step.Action <> dlaNone;
  if Step.Action in [dlaMove, dlaPick] then
    SelectIndex(Step.Index);
  if Step.Action = dlaPick then
    PickSelected
  else if (Step.Action = dlaCancel) and Assigned(FOnCancel) then
    FOnCancel;
end;

procedure TDriveListFrame.DriveListChange(Sender: TObject);
begin
  if FUpdating then
    Exit;
  FSelectedIndex := DriveList.ItemIndex;
  UpdateSelection;
end;

end.
