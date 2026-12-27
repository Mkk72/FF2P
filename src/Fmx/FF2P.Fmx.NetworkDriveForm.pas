unit FF2P.Fmx.NetworkDriveForm;

interface

uses
  System.SysUtils,
  System.UITypes,
  FMX.Forms,
  FMX.Controls,
  FMX.Controls.Presentation,
  FMX.StdCtrls,
  FMX.Edit,
  FMX.ComboEdit,
  FF2P.Presentation.Language,
  FF2P.Presentation.NetworkConnections;

type
  TNewNetworkSaveEvent = reference to function(const ALocalName, ARemoteName,
    AUserName, APassword: string; out AError: string): Boolean;

  TNetworkDriveForm = class(TForm)
    DriveLabel: TLabel;
    PathLabel: TLabel;
    DriveCombo: TComboEdit;
    PathEdit: TEdit;
    UserLabel: TLabel;
    PasswordLabel: TLabel;
    UserEdit: TEdit;
    PasswordEdit: TEdit;
    StatusLabel: TLabel;
    CreateButton: TButton;
    CancelButton: TButton;
    procedure CreateClick(Sender: TObject);
  private
    FLanguage: IUiLanguage;
    FOnSave: TNewNetworkSaveEvent;
    FLocalName, FRemoteName, FUserName, FPassword: string;
  public
    procedure Attach(const ALanguage: IUiLanguage;
      const AFreeLetters: TArray<string>; const AOnSave: TNewNetworkSaveEvent);
    property LocalName: string read FLocalName;
    property RemoteName: string read FRemoteName;
    property UserName: string read FUserName;
    property Password: string read FPassword;
  end;

implementation

{$R *.fmx}

procedure TNetworkDriveForm.Attach(const ALanguage: IUiLanguage;
  const AFreeLetters: TArray<string>; const AOnSave: TNewNetworkSaveEvent);
var
  Letter: string;
begin
  FLanguage := ALanguage;
  FOnSave := AOnSave;
  Caption := UiText(ALanguage, 'network.new_drive_caption', 'New network drive');
  DriveLabel.Text := UiText(ALanguage, 'network.drive_label', 'Drive:');
  PathLabel.Text := UiText(ALanguage, 'network.path_label', 'Network path:');
  UserLabel.Text := UiText(ALanguage, 'network.user_optional', 'User (optional):');
  PasswordLabel.Text := UiText(ALanguage, 'network.password_label', 'Password:');
  PathEdit.TextPrompt := UiText(ALanguage, 'network.path_prompt', '\\server\share');
  CreateButton.Text := UiText(ALanguage, 'network.create_button', 'Create');
  CancelButton.Text := UiText(ALanguage, 'common.cancel', 'Cancel');
  DriveCombo.Items.Clear;
  for Letter in AFreeLetters do
    DriveCombo.Items.Add(Letter);
  if Length(AFreeLetters) > 0 then
    DriveCombo.Text := AFreeLetters[0]
  else
    DriveCombo.Text := '';
  PathEdit.Text := '';
  UserEdit.Text := '';
  PasswordEdit.Text := '';
  StatusLabel.Text := '';
  FLocalName := '';
  FRemoteName := '';
  FUserName := '';
  FPassword := '';
end;

procedure TNetworkDriveForm.CreateClick(Sender: TObject);
var
  ErrorText: string;
begin
  StatusLabel.Text := '';
  if Assigned(FOnSave) and not FOnSave(DriveCombo.Text, PathEdit.Text,
    UserEdit.Text, PasswordEdit.Text, ErrorText) then
  begin
    StatusLabel.Text := ErrorText;
    Exit;
  end;
  FLocalName := DriveCombo.Text;
  FRemoteName := PathEdit.Text;
  FUserName := UserEdit.Text;
  FPassword := PasswordEdit.Text;
  ModalResult := mrOk;
end;

end.
