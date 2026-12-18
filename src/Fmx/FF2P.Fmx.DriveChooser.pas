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
  FMX.StdCtrls,
  FF2P.Fmx.AppFonts,
  FF2P.Presentation.Language;

type
  TDriveChooserForm = class(TForm)
    DriveList: TListBox;
    Footer: TLayout;
    OkButton: TButton;
    CancelButton: TButton;
    procedure DriveListChange(Sender: TObject);
    procedure DriveListDblClick(Sender: TObject);
  private
    FValues: TArray<string>;
    function GetSelected: string;
  public
    procedure Attach(const ACaption: string; const AItems, AValues: TArray<string>;
      const AInitialValue: string; const ALanguage: IUiLanguage = nil);
    property Selected: string read GetSelected;
  end;

implementation

uses
  System.SysUtils;

{$R *.fmx}

procedure TDriveChooserForm.Attach(const ACaption: string; const AItems, AValues: TArray<string>;
  const AInitialValue: string; const ALanguage: IUiLanguage);
var
  Index: Integer;
begin
  Caption := ACaption;
  OkButton.Text := UiText(ALanguage, 'common.ok', 'OK');
  CancelButton.Text := UiText(ALanguage, 'common.cancel', 'Cancel');
  FValues := AValues;
  DriveList.Items.BeginUpdate;
  try
    DriveList.Items.Clear;
    for Index := 0 to High(AItems) do
      DriveList.Items.Add(AItems[Index]);
  finally
    DriveList.Items.EndUpdate;
  end;
  DriveList.ItemIndex := -1;
  for Index := 0 to High(AValues) do
    if SameText(AValues[Index], AInitialValue) then
    begin
      DriveList.ItemIndex := Index;
      Break;
    end;
  if (DriveList.ItemIndex < 0) and (Length(AItems) > 0) then
    DriveList.ItemIndex := 0;
  OkButton.Enabled := DriveList.ItemIndex >= 0;
  ApplyDialogFont(Self);
end;

function TDriveChooserForm.GetSelected: string;
begin
  if (DriveList.ItemIndex >= 0) and (DriveList.ItemIndex < Length(FValues)) then
    Result := FValues[DriveList.ItemIndex]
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
