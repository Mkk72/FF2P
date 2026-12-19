unit FF2P.Fmx.PathHistoryList;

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
  FF2P.Fmx.ToolbarIcons,
  FF2P.Presentation.PathHistory;

type
  TPathHistoryPickEvent = reference to procedure(const APath: string);

  TPathHistoryListFrame = class(TFrame)
    Surface: TRectangle;
    HistoryList: TListBox;
    procedure HistoryListClick(const Sender: TCustomListBox; const Item: TListBoxItem);
    procedure HistoryListKeyDown(Sender: TObject; var Key: Word; var KeyChar: WideChar;
      Shift: TShiftState);
  private
    FOnPick: TPathHistoryPickEvent;
    FOnCancel: TProc;
    procedure PickSelected;
  public
    procedure Attach(const AItems: TArray<string>; const AInitial: string;
      AShowIcons: Boolean = True);
    property OnPick: TPathHistoryPickEvent read FOnPick write FOnPick;
    property OnCancel: TProc read FOnCancel write FOnCancel;
  end;

implementation

{$R *.fmx}

procedure TPathHistoryListFrame.Attach(const AItems: TArray<string>;
  const AInitial: string; AShowIcons: Boolean);
var
  Index: Integer;
  Item: TListBoxItem;
begin
  HistoryList.Items.BeginUpdate;
  try
    HistoryList.Items.Clear;
    for Index := 0 to High(AItems) do
    begin
      Item := TListBoxItem.Create(HistoryList);
      Item.Text := AItems[Index];
      if AShowIcons then
      begin
        Item.StyleLookup := 'listboxitemleftdetail';
        LoadDriveIcon(AItems[Index], Item.ItemData.Bitmap);
      end;
      HistoryList.AddObject(Item);
    end;
  finally
    HistoryList.Items.EndUpdate;
  end;
  HistoryList.ItemIndex := PathHistoryInitialIndex(AItems, AInitial);
end;

procedure TPathHistoryListFrame.PickSelected;
var
  Selected: string;
begin
  Selected := '';
  if (HistoryList.ItemIndex >= 0) and (HistoryList.ItemIndex < HistoryList.Items.Count) then
    Selected := HistoryList.Items[HistoryList.ItemIndex];
  if (Selected <> '') and Assigned(FOnPick) then
    FOnPick(Selected);
end;

procedure TPathHistoryListFrame.HistoryListClick(const Sender: TCustomListBox;
  const Item: TListBoxItem);
begin
  if Assigned(Item) then
    HistoryList.ItemIndex := Item.Index;
  PickSelected;
end;

procedure TPathHistoryListFrame.HistoryListKeyDown(Sender: TObject; var Key: Word;
  var KeyChar: WideChar; Shift: TShiftState);
begin
  if Key = vkEscape then
  begin
    if Assigned(FOnCancel) then
      FOnCancel;
    Key := 0;
    KeyChar := #0;
  end
  else if Key = vkReturn then
  begin
    PickSelected;
    Key := 0;
    KeyChar := #0;
  end;
end;

end.
