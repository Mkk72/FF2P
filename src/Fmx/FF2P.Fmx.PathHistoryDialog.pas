unit FF2P.Fmx.PathHistoryDialog;

interface

uses
  System.Classes,
  System.UITypes,
  FMX.Types,
  FMX.Controls,
  FMX.Controls.Presentation,
  FMX.Forms,
  FMX.Layouts,
  FMX.ListBox,
  FMX.StdCtrls,
  FF2P.Fmx.AppFonts,
  FF2P.Presentation.Language;

type
  TPathHistoryForm = class(TForm)
    HistoryList: TListBox;
    Footer: TLayout;
    OkButton: TButton;
    CancelButton: TButton;
    procedure FormShow(Sender: TObject);
    procedure HistoryListDblClick(Sender: TObject);
    procedure HistoryListKeyDown(Sender: TObject; var Key: Word; var KeyChar: WideChar;
      Shift: TShiftState);
  private
    function GetSelected: string;
  public
    procedure Attach(const ACaption: string; const AItems: TArray<string>;
      const AInitial: string; const ALanguage: IUiLanguage = nil);
    property Selected: string read GetSelected;
  end;

implementation

uses
  System.SysUtils;

{$R *.fmx}

procedure TPathHistoryForm.Attach(const ACaption: string; const AItems: TArray<string>;
  const AInitial: string; const ALanguage: IUiLanguage);
var
  Index: Integer;
begin
  Caption := ACaption;
  OkButton.Text := UiText(ALanguage, 'common.ok', 'OK');
  CancelButton.Text := UiText(ALanguage, 'common.cancel', 'Cancel');
  HistoryList.Items.BeginUpdate;
  try
    HistoryList.Items.Clear;
    for Index := 0 to High(AItems) do
      HistoryList.Items.Add(AItems[Index]);
  finally
    HistoryList.Items.EndUpdate;
  end;
  HistoryList.ItemIndex := -1;
  for Index := 0 to High(AItems) do
    if SameText(AItems[Index], AInitial) then
    begin
      HistoryList.ItemIndex := Index;
      Break;
    end;
  if (HistoryList.ItemIndex < 0) and (Length(AItems) > 0) then
    HistoryList.ItemIndex := 0;
  OkButton.Enabled := HistoryList.ItemIndex >= 0;
  ApplyDialogFont(Self);
end;

function TPathHistoryForm.GetSelected: string;
begin
  if (HistoryList.ItemIndex >= 0) and (HistoryList.ItemIndex < HistoryList.Items.Count) then
    Result := HistoryList.Items[HistoryList.ItemIndex]
  else
    Result := '';
end;

procedure TPathHistoryForm.FormShow(Sender: TObject);
begin
  HistoryList.SetFocus;
end;

procedure TPathHistoryForm.HistoryListDblClick(Sender: TObject);
begin
  if HistoryList.ItemIndex >= 0 then
    ModalResult := mrOk;
end;

procedure TPathHistoryForm.HistoryListKeyDown(Sender: TObject; var Key: Word;
  var KeyChar: WideChar; Shift: TShiftState);
begin
  if Key = vkReturn then
  begin
    if HistoryList.ItemIndex >= 0 then
      ModalResult := mrOk;
    Key := 0;
    KeyChar := #0;
  end;
end;

end.
