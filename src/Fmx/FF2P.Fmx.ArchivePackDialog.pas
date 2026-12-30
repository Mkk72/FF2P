unit FF2P.Fmx.ArchivePackDialog;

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
  TArchivePackForm = class(TForm)
    PromptLabel: TLabel;
    ArchiveEdit: TEdit;
    FormatLabel: TLabel;
    FormatCombo: TComboBox;
    LevelLabel: TLabel;
    LevelCombo: TComboBox;
    PathsCheck: TCheckBox;
    RecursiveCheck: TCheckBox;
    DeleteCheck: TCheckBox;
    PasswordLabel: TLabel;
    PasswordEdit: TEdit;
    VolumeLabel: TLabel;
    VolumeEdit: TEdit;
    SfxCheck: TCheckBox;
    Footer: TLayout;
    OkButton: TButton;
    CancelButton: TButton;
    procedure FormatComboChange(Sender: TObject);
    procedure ArchiveEditChange(Sender: TObject);
  private
    FZipDefault, FSevenZipDefault: Integer;
    function GetArchiveFormat: TArchiveFormat;
    function GetCompression: Integer;
    function GetArchivePath: string;
    function GetRecursive: Boolean;
    function GetKeepPaths: Boolean;
    function GetDeleteSources: Boolean;
    function GetPassword: string;
    function GetVolumeSize: Integer;
    function GetSfx: Boolean;
  public
    procedure Attach(const ACount: Integer; const AArchivePath: string;
      AFormat: TArchiveFormat; ACompression: Integer;
      ADefaultZipCompression: Integer = 9; ADefaultSevenZipCompression: Integer = 9;
      const ALanguage: IUiLanguage = nil);
    property ArchivePath: string read GetArchivePath;
    property ArchiveFormat: TArchiveFormat read GetArchiveFormat;
    property Compression: Integer read GetCompression;
    property Recursive: Boolean read GetRecursive;
    property KeepPaths: Boolean read GetKeepPaths;
    property DeleteSources: Boolean read GetDeleteSources;
    property Password: string read GetPassword;
    property VolumeSize: Integer read GetVolumeSize;
    property Sfx: Boolean read GetSfx;
  end;

implementation

uses
  System.Math,
  System.SysUtils;

{$R *.fmx}

procedure TArchivePackForm.Attach(const ACount: Integer; const AArchivePath: string;
  AFormat: TArchiveFormat; ACompression: Integer;
  ADefaultZipCompression: Integer; ADefaultSevenZipCompression: Integer;
  const ALanguage: IUiLanguage);
var
  Names: TArray<string>;
  Index: Integer;
begin
  FZipDefault := Max(0, Min(9, ADefaultZipCompression));
  FSevenZipDefault := Max(0, Min(9, ADefaultSevenZipCompression));
  Caption := UiText(ALanguage, 'archive.pack_caption', 'Pack files');
  PromptLabel.Text := Format(UiText(ALanguage, 'archive.pack_prompt',
    'Pack %d item(s) to archive:'), [ACount]);
  FormatLabel.Text := UiText(ALanguage, 'archive.format', 'Archive format:');
  LevelLabel.Text := UiText(ALanguage, 'archive.compression',
    'Compression level (0 - 9):');
  PathsCheck.Text := UiText(ALanguage, 'archive.save_paths', 'Save paths');
  RecursiveCheck.Text := UiText(ALanguage, 'archive.include_subfolders',
    'Include subfolders');
  DeleteCheck.Text := UiText(ALanguage, 'archive.delete_sources',
    'Delete source files after packing');
  PasswordLabel.Text := UiText(ALanguage, 'archive.password',
    'Password (empty = none):');
  VolumeLabel.Text := UiText(ALanguage, 'archive.volume',
    'Split into volumes of this size, MB (0 = off):');
  SfxCheck.Text := UiText(ALanguage, 'archive.sfx',
    'Self-extracting archive (7ZIP only)');
  OkButton.Text := UiText(ALanguage, 'common.ok', 'OK');
  CancelButton.Text := UiText(ALanguage, 'common.cancel', 'Cancel');
  FormatCombo.Items.Clear;
  Names := ArchiveFormatNames;
  for Index := 0 to High(Names) do
    FormatCombo.Items.Add(Names[Index]);
  FormatCombo.ItemIndex := Ord(AFormat);
  LevelCombo.Items.Clear;
  for Index := 0 to 9 do
    LevelCombo.Items.Add(IntToStr(Index));
  LevelCombo.ItemIndex := Max(0, Min(9, ACompression));
  ArchiveEdit.Text := AArchivePath;
  PathsCheck.IsChecked := True;
  RecursiveCheck.IsChecked := True;
  DeleteCheck.IsChecked := False;
  PasswordEdit.Text := '';
  VolumeEdit.Text := '0';
  SfxCheck.IsChecked := False;
  ApplyDialogFont(Self);
  FocusNameOnOpen(Self, ArchiveEdit, nekFile);
end;

function TArchivePackForm.GetArchiveFormat: TArchiveFormat;
begin
  if (FormatCombo.ItemIndex < 0) or (FormatCombo.ItemIndex > Ord(High(TArchiveFormat))) then
    Result := afZip
  else
    Result := TArchiveFormat(FormatCombo.ItemIndex);
end;

function TArchivePackForm.GetCompression: Integer;
begin
  Result := Max(0, Min(9, LevelCombo.ItemIndex));
end;

function TArchivePackForm.GetArchivePath: string;
begin
  Result := ArchiveEdit.Text;
end;

function TArchivePackForm.GetRecursive: Boolean;
begin
  Result := RecursiveCheck.IsChecked;
end;

function TArchivePackForm.GetKeepPaths: Boolean;
begin
  Result := PathsCheck.IsChecked;
end;

function TArchivePackForm.GetDeleteSources: Boolean;
begin
  Result := DeleteCheck.IsChecked;
end;

function TArchivePackForm.GetPassword: string;
begin
  Result := PasswordEdit.Text;
end;

function TArchivePackForm.GetVolumeSize: Integer;
begin
  Result := StrToIntDef(Trim(VolumeEdit.Text), 0);
  if Result < 0 then
    Result := 0;
end;

function TArchivePackForm.GetSfx: Boolean;
begin
  Result := SfxCheck.IsChecked;
end;

procedure TArchivePackForm.FormatComboChange(Sender: TObject);
var
  Extension: string;
begin
  var OptionsEnabled := GetArchiveFormat <> afIso;
  LevelCombo.Enabled := OptionsEnabled;
  RecursiveCheck.Enabled := OptionsEnabled;
  PathsCheck.Enabled := OptionsEnabled;
  PasswordEdit.Enabled := OptionsEnabled;
  VolumeEdit.Enabled := OptionsEnabled;
  SfxCheck.Enabled := OptionsEnabled;
  if not OptionsEnabled then
  begin
    RecursiveCheck.IsChecked := True;
    PathsCheck.IsChecked := True;
    PasswordEdit.Text := '';
    VolumeEdit.Text := '0';
    SfxCheck.IsChecked := False;
  end;
  if LevelCombo.Items.Count > 0 then
    case GetArchiveFormat of
      afZip: LevelCombo.ItemIndex := FZipDefault;
      af7z: LevelCombo.ItemIndex := FSevenZipDefault;
    end;
  if ArchiveEdit.Text = '' then
    Exit;
  Extension := LowerCase(ExtractFileExt(ArchiveEdit.Text));
  if (Extension = '.zip') or (Extension = '.rar') or (Extension = '.7z') or
    (Extension = '.tar') or (Extension = '.tgz') or (Extension = '.iso') or (Extension = '') or
    (Extension = '.exe') then
    ArchiveEdit.Text := ChangeFileExt(ArchiveEdit.Text, '.' +
      ArchiveFormatExtension(GetArchiveFormat));
end;

procedure TArchivePackForm.ArchiveEditChange(Sender: TObject);
var
  Extension: string;
  Format: TArchiveFormat;
begin
  Extension := LowerCase(ExtractFileExt(ArchiveEdit.Text));
  if Extension = '' then
    Exit;
  for Format := Low(TArchiveFormat) to High(TArchiveFormat) do
    if Extension = '.' + ArchiveFormatExtension(Format) then
    begin
      if FormatCombo.ItemIndex <> Ord(Format) then
        FormatCombo.ItemIndex := Ord(Format);
      Break;
    end;
end;

end.
