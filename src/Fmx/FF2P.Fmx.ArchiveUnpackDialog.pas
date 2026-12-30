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
  FF2P.Fmx.AppFonts,
  FF2P.Fmx.NameFocus,
  FF2P.Presentation.NameEdit,
  FF2P.Core.Archives,
  FF2P.Presentation.Language;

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
    procedure Attach(const AArchiveName, ADestination: string; AEachToOwnFolder: Boolean;
      const ALanguage: IUiLanguage = nil);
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
  AEachToOwnFolder: Boolean; const ALanguage: IUiLanguage);
begin
  Caption := UiText(ALanguage, 'archive.unpack_caption', 'Unpack files');
  PromptLabel.Text := Format(UiText(ALanguage, 'archive.unpack_prompt',
    'Extract %s to:'), [AArchiveName]);
  MaskLabel.Text := UiText(ALanguage, 'archive.mask', 'Extract files by mask:');
  OverwriteLabel.Text := UiText(ALanguage, 'archive.existing', 'Existing files:');
  PasswordLabel.Text := UiText(ALanguage, 'archive.password',
    'Password (empty = none):');
  SeparateCheck.Text := UiText(ALanguage, 'archive.each_folder',
    'Extract each archive to a separate folder (named after the archive)');
  OkButton.Text := UiText(ALanguage, 'common.ok', 'OK');
  CancelButton.Text := UiText(ALanguage, 'common.cancel', 'Cancel');
  DestinationEdit.Text := ADestination;
  MaskEdit.Text := '*.*';
  OverwriteCombo.Items.Clear;
  OverwriteCombo.Items.Add(UiText(ALanguage, 'archive.overwrite',
    'Overwrite existing files'));
  OverwriteCombo.Items.Add(UiText(ALanguage, 'archive.skip', 'Skip existing files'));
  OverwriteCombo.Items.Add(UiText(ALanguage, 'archive.rename',
    'Rename extracted files'));
  OverwriteCombo.ItemIndex := 0;
  PasswordEdit.Text := '';
  SeparateCheck.IsChecked := AEachToOwnFolder;
  ApplyDialogFont(Self);
  FocusNameOnOpen(Self, DestinationEdit, nekWhole);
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
