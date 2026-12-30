unit FF2P.Fmx.PluginRequestForm;

interface

uses
  System.SysUtils,
  System.UITypes,
  FMX.Forms,
  FMX.StdCtrls,
  FMX.Edit,
  FF2P.Windows.PluginHost;

type
  TPluginRequestForm = class(TForm)
    RequestLabel: TLabel;
    RequestEdit: TEdit;
    OkButton: TButton;
    CancelButton: TButton;
  private
    FValue: string;
  public
    procedure Attach(const ATitle, AText: string; APassword: Boolean);
    property Value: string read FValue;
  end;

  TPluginRequestUI = class(TInterfacedObject, IPluginRequestUI)
  public
    function Request(APluginNr, ARequestType: Integer;
      const ATitle, AText: string; out AValue: string): Boolean;
  end;

implementation

uses
  FF2P.Fmx.NameFocus,
  FF2P.Presentation.NameEdit,
  FF2P.Presentation.Language;

{$R *.fmx}

procedure TPluginRequestForm.Attach(const ATitle, AText: string; APassword: Boolean);
begin
  Caption := ATitle;
  RequestLabel.Text := AText;
  RequestEdit.Password := APassword;
  RequestEdit.Text := '';
  FValue := '';
  FocusNameOnOpen(Self, RequestEdit, nekWhole);
end;

function TPluginRequestUI.Request(APluginNr, ARequestType: Integer;
  const ATitle, AText: string; out AValue: string): Boolean;
var
  Form: TPluginRequestForm;
begin
  AValue := '';
  Result := False;
  Form := TPluginRequestForm.Create(nil);
  try
    Form.Attach(ATitle, AText,
      (ARequestType = 2) or (ARequestType = 5));
    Form.OkButton.Text := CurrentUiText('common.ok', 'OK');
    Form.CancelButton.Text := CurrentUiText('common.cancel', 'Cancel');
    if Form.ShowModal = mrOk then
    begin
      AValue := Form.RequestEdit.Text;
      Result := True;
    end;
  finally
    Form.Free;
  end;
end;

end.
