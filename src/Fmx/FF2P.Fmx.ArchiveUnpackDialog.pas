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
  FMX.StdCtrls,
  FMX.Edit;

type
  TArchiveUnpackForm = class(TForm)
    PromptLabel: TLabel;
    DestinationEdit: TEdit;
    OverwriteCheck: TCheckBox;
    SeparateCheck: TCheckBox;
    Footer: TLayout;
    OkButton: TButton;
    CancelButton: TButton;
    function GetDestination: string;
    function GetOverwrite: Boolean;
    function GetSeparate: Boolean;
  public
    procedure Attach(const AArchiveName, ADestination: string; AEachToOwnFolder: Boolean);
    property Destination: string read GetDestination;
    property Overwrite: Boolean read GetOverwrite;
    property EachToOwnFolder: Boolean read GetSeparate;
  end;

implementation

uses
  System.SysUtils;

{$R *.fmx}

procedure TArchiveUnpackForm.Attach(const AArchiveName, ADestination: string;
  AEachToOwnFolder: Boolean);
begin
  PromptLabel.Text := 'Extract ' + AArchiveName + ' to:';
  DestinationEdit.Text := ADestination;
  OverwriteCheck.IsChecked := True;
  SeparateCheck.IsChecked := AEachToOwnFolder;
end;

function TArchiveUnpackForm.GetDestination: string;
begin
  Result := DestinationEdit.Text;
end;

function TArchiveUnpackForm.GetOverwrite: Boolean;
begin
  Result := OverwriteCheck.IsChecked;
end;

function TArchiveUnpackForm.GetSeparate: Boolean;
begin
  Result := SeparateCheck.IsChecked;
end;

end.
