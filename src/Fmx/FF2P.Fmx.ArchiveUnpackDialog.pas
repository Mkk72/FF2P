unit FF2P.Fmx.ArchiveUnpackDialog;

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
  FMX.Edit,
  FF2P.Core.Archives;

type
  TArchiveUnpackForm = class(TForm)
    PromptLabel: TLabel;
    DestinationEdit: TEdit;
    MaskLabel: TLabel;
    MaskEdit: TEdit;
    OverwriteLabel: TLabel;
    OverwriteCombo: TComboBox;
    PasswordLabel: TLabel;
    PasswordEdit: TEdit;
    SeparateCheck: TCheckBox;
    Footer: TLayout;
    OkButton: TButton;
    CancelButton: TButton;
    function GetDestination: string;
    function GetOverwrite: TArchiveOverwrite;
    function GetSeparate: Boolean;
    function GetMask: string;
    function GetPassword: string;
  public
    procedure Attach(const AArchiveName, ADestination: string; AEachToOwnFolder: Boolean);
    property Destination: string read GetDestination;
    property Overwrite: TArchiveOverwrite read GetOverwrite;
    property EachToOwnFolder: Boolean read GetSeparate;
    property Mask: string read GetMask;
    property Password: string read GetPassword;
  end;

implementation

uses
  System.Math,
  System.SysUtils;

{$R *.fmx}

procedure TArchiveUnpackForm.Attach(const AArchiveName, ADestination: string;
  AEachToOwnFolder: Boolean);
begin
  PromptLabel.Text := 'Extract ' + AArchiveName + ' to:';
  DestinationEdit.Text := ADestination;
  MaskEdit.Text := '*.*';
  OverwriteCombo.Items.Clear;
  OverwriteCombo.Items.Add('Overwrite existing files');
  OverwriteCombo.Items.Add('Skip existing files');
  OverwriteCombo.Items.Add('Rename extracted files');
  OverwriteCombo.ItemIndex := 0;
  PasswordEdit.Text := '';
  SeparateCheck.IsChecked := AEachToOwnFolder;
end;

function TArchiveUnpackForm.GetDestination: string;
begin
  Result := DestinationEdit.Text;
end;

function TArchiveUnpackForm.GetOverwrite: TArchiveOverwrite;
begin
  Result := TArchiveOverwrite(Max(0, Min(Ord(High(TArchiveOverwrite)), OverwriteCombo.ItemIndex)));
end;

function TArchiveUnpackForm.GetSeparate: Boolean;
begin
  Result := SeparateCheck.IsChecked;
end;

function TArchiveUnpackForm.GetMask: string;
begin
  Result := Trim(MaskEdit.Text);
end;

function TArchiveUnpackForm.GetPassword: string;
begin
  Result := PasswordEdit.Text;
end;

end.
