unit FF2P.Fmx.NtfsPermissionsForm;

interface

uses
  System.SysUtils,
  System.UITypes,
  FMX.Forms,
  FMX.ListBox,
  FMX.StdCtrls,
  FMX.Edit,
  FF2P.Presentation.Language,
  FF2P.Core.Operations,
  FF2P.Windows.NtfsPermissions;

type
  TNtfsPermissionsForm = class(TForm)
    PermissionsList: TListBox;
    TrusteeEdit: TEdit;
    RightsCombo: TComboBox;
    AccessCombo: TComboBox;
    InheritCheck: TCheckBox;
    GrantButton: TButton;
    RemoveButton: TButton;
    CloseButton: TButton;
    StatusLabel: TLabel;
    procedure FormShow(Sender: TObject);
    procedure GrantClick(Sender: TObject);
    procedure RemoveClick(Sender: TObject);
  private
    FPath: string;
    FLanguage: IUiLanguage;
    FPermissions: TArray<TFilePermission>;
    procedure RefreshPermissions;
  public
    procedure Attach(const APath: string; const ALanguage: IUiLanguage);
  end;

implementation

{$R *.fmx}

procedure TNtfsPermissionsForm.Attach(const APath: string;
  const ALanguage: IUiLanguage);
begin
  FPath := APath;
  FLanguage := ALanguage;
  Caption := UiText(ALanguage, 'ntfs.permissions', 'NTFS permissions');
  GrantButton.Text := UiText(ALanguage, 'ntfs.grant', 'Grant');
  RemoveButton.Text := UiText(ALanguage, 'ntfs.remove', 'Remove');
  CloseButton.Text := UiText(ALanguage, 'common.close', 'Close');
  InheritCheck.Text := UiText(ALanguage, 'ntfs.inherit',
    'Apply to subfolders and files');
  TrusteeEdit.TextPrompt := UiText(ALanguage, 'ntfs.trustee', 'User or group');
  RightsCombo.Items.Clear;
  RightsCombo.Items.Add(UiText(ALanguage, 'ntfs.full', 'Full control'));
  RightsCombo.Items.Add(UiText(ALanguage, 'ntfs.modify', 'Modify'));
  RightsCombo.Items.Add(UiText(ALanguage, 'ntfs.read_execute', 'Read and execute'));
  RightsCombo.Items.Add(UiText(ALanguage, 'ntfs.read', 'Read'));
  RightsCombo.Items.Add(UiText(ALanguage, 'ntfs.write', 'Write'));
  RightsCombo.ItemIndex := 2;
  AccessCombo.Items.Clear;
  AccessCombo.Items.Add(UiText(ALanguage, 'ntfs.allow', 'Allow'));
  AccessCombo.Items.Add(UiText(ALanguage, 'ntfs.deny', 'Deny'));
  AccessCombo.ItemIndex := 0;
  StatusLabel.Text := APath;
end;

procedure TNtfsPermissionsForm.FormShow(Sender: TObject);
begin
  RefreshPermissions;
end;

procedure TNtfsPermissionsForm.RefreshPermissions;
var
  Outcome: TOperationOutcome;
  Index: Integer;
  Text: string;
begin
  Outcome := GetNtfsPermissions(FPath, FPermissions);
  PermissionsList.Items.BeginUpdate;
  try
    PermissionsList.Items.Clear;
    for Index := 0 to High(FPermissions) do
    begin
      Text := FPermissions[Index].Trustee + ': ' + FPermissions[Index].Access;
      if FPermissions[Index].IsInherited then
        Text := Text + ' (inherited)';
      PermissionsList.Items.Add(Text);
    end;
    if PermissionsList.Items.Count > 0 then
      PermissionsList.ItemIndex := 0;
  finally
    PermissionsList.Items.EndUpdate;
  end;
  if Outcome.Status <> osSucceeded then
    StatusLabel.Text := Outcome.MessageText;
end;

procedure TNtfsPermissionsForm.GrantClick(Sender: TObject);
const
  Rights: array[0..4] of string = ('F', 'M', 'RX', 'R', 'W');
var
  Outcome: TOperationOutcome;
begin
  if TrusteeEdit.Text.Trim = '' then
  begin
    StatusLabel.Text := UiText(FLanguage, 'ntfs.trustee_required',
      'Enter a user or group');
    Exit;
  end;
  if (RightsCombo.ItemIndex < 0) or (RightsCombo.ItemIndex > High(Rights)) then
    RightsCombo.ItemIndex := 2;
  Outcome := GrantNtfsPermission(FPath, TrusteeEdit.Text,
    Rights[RightsCombo.ItemIndex], InheritCheck.IsChecked,
    AccessCombo.ItemIndex = 1);
  if Outcome.Status = osSucceeded then
    RefreshPermissions
  else
    StatusLabel.Text := Outcome.MessageText;
end;

procedure TNtfsPermissionsForm.RemoveClick(Sender: TObject);
var
  Index: Integer;
  Outcome: TOperationOutcome;
begin
  Index := PermissionsList.ItemIndex;
  if (Index < 0) or (Index >= Length(FPermissions)) then
  begin
    StatusLabel.Text := UiText(FLanguage, 'ntfs.select_trustee',
      'Select a permission entry');
    Exit;
  end;
  Outcome := RemoveNtfsPermission(FPath, FPermissions[Index].Trustee);
  if Outcome.Status = osSucceeded then
    RefreshPermissions
  else
    StatusLabel.Text := Outcome.MessageText;
end;

end.
