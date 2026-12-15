unit FF2P.Fmx.DriveChooser;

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
  FMX.StdCtrls;

type
  TDriveChooserForm = class(TForm)
    DriveList: TListBox;
    Footer: TLayout;
    OkButton: TButton;
    CancelButton: TButton;
    procedure DriveListChange(Sender: TObject);
    procedure DriveListDblClick(Sender: TObject);
  private
    function GetSelected: string;
  public
    procedure Attach(const ACaption: string; const AItems: TArray<string>;
      const AInitial: string);
    property Selected: string read GetSelected;
  end;

implementation

uses
  System.SysUtils;

{$R *.fmx}

procedure TDriveChooserForm.Attach(const ACaption: string; const AItems: TArray<string>;
  const AInitial: string);
var
  Index: Integer;
begin
  Caption := ACaption;
  DriveList.Items.BeginUpdate;
  try
    DriveList.Items.Clear;
    for Index := 0 to High(AItems) do
      DriveList.Items.Add(AItems[Index]);
  finally
    DriveList.Items.EndUpdate;
  end;
  DriveList.ItemIndex := -1;
  for Index := 0 to High(AItems) do
    if SameText(AItems[Index], AInitial) then
    begin
      DriveList.ItemIndex := Index;
      Break;
    end;
  if (DriveList.ItemIndex < 0) and (Length(AItems) > 0) then
    DriveList.ItemIndex := 0;
  OkButton.Enabled := DriveList.ItemIndex >= 0;
end;

function TDriveChooserForm.GetSelected: string;
begin
  if (DriveList.ItemIndex >= 0) and (DriveList.ItemIndex < DriveList.Items.Count) then
    Result := DriveList.Items[DriveList.ItemIndex]
  else
    Result := '';
end;

procedure TDriveChooserForm.DriveListChange(Sender: TObject);
begin
  OkButton.Enabled := DriveList.ItemIndex >= 0;
end;

procedure TDriveChooserForm.DriveListDblClick(Sender: TObject);
begin
  if DriveList.ItemIndex >= 0 then
    ModalResult := mrOk;
end;

end.
