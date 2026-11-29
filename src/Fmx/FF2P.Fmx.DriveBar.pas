unit FF2P.Fmx.DriveBar;

interface

uses
  System.Classes,
  System.Generics.Collections,
  FMX.Types,
  FMX.Controls,
  FMX.Forms,
  FMX.StdCtrls,
  FMX.Layouts,
  FF2P.Core.FilePorts,
  FF2P.Presentation.Drives,
  FF2P.Presentation.Skin,
  FF2P.Fmx.FrameHost,
  FF2P.Fmx.DriveButton;

type
  TDriveBarFrame = class(TFrame, IDriveBarView)
    DriveScroll: THorzScrollBox;
    DriveButtons: TFlowLayout;
    RefreshButton: TButton;
    StatusText: TLabel;
    procedure DriveClick(Sender: TObject);
    procedure RefreshClick(Sender: TObject);
  private
    FPresenter: TDriveBarPresenter;
    FButtons: TObjectList<TDriveButtonFrame>;
    FPaddingTop, FPaddingBottom: Integer;
  public
    destructor Destroy; override;
    procedure Attach(APresenter: TDriveBarPresenter; APaddingTop, APaddingBottom: Integer);
    procedure ShowDrives(const ATitles: TArray<string>);
    procedure ShowDriveStatus(const AMessage: string);
  end;

  TDriveBarFactory = class(TInterfacedObject, IFrameFactory)
  private
    FReader: IVolumeReader;
    FPaddingTop, FPaddingBottom: Integer;
    FOpenLocation: TSkinOpenLocation;
  public
    constructor Create(const AReader: IVolumeReader; const AOpenLocation: TSkinOpenLocation;
      APaddingTop, APaddingBottom: Integer);
    function MakeFrame(const ASpec: TFrameSpec): TFrameInstance;
  end;

implementation

{$R *.fmx}

destructor TDriveBarFrame.Destroy;
begin
  FButtons.Free;
  FPresenter.Free;
  inherited;
end;

procedure TDriveBarFrame.Attach(APresenter: TDriveBarPresenter; APaddingTop, APaddingBottom: Integer);
begin
  FPresenter := APresenter;
  FPaddingTop := APaddingTop;
  FPaddingBottom := APaddingBottom;
  FButtons := TObjectList<TDriveButtonFrame>.Create;
  FPresenter.Refresh;
end;

procedure TDriveBarFrame.ShowDrives(const ATitles: TArray<string>);
var
  Index: Integer;
  Button: TDriveButtonFrame;
  ButtonWidth: Single;
begin
  DriveButtons.BeginUpdate;
  try
    FButtons.Clear;
    ButtonWidth := 0;
    for Index := 0 to High(ATitles) do
    begin
      Button := TDriveButtonFrame.Create(nil);
      FButtons.Add(Button);
      Button.ChooseDrive.Margins.Top := FPaddingTop;
      Button.ChooseDrive.Margins.Bottom := FPaddingBottom;
      Button.ChooseDrive.Text := ATitles[Index];
      Button.ChooseDrive.Tag := Index;
      Button.ChooseDrive.OnClick := DriveClick;
      Button.Parent := DriveButtons;
      ButtonWidth := Button.Width;
    end;
    DriveButtons.Width := DriveButtonsWidth(ButtonWidth, FButtons.Count);
  finally
    DriveButtons.EndUpdate;
  end;
end;

procedure TDriveBarFrame.ShowDriveStatus(const AMessage: string);
begin
  StatusText.Text := AMessage;
  StatusText.Visible := AMessage <> '';
end;

procedure TDriveBarFrame.DriveClick(Sender: TObject);
begin
  FPresenter.OpenDrive(TButton(Sender).Tag);
end;

procedure TDriveBarFrame.RefreshClick(Sender: TObject);
begin
  FPresenter.Refresh;
end;

constructor TDriveBarFactory.Create(const AReader: IVolumeReader; const AOpenLocation: TSkinOpenLocation;
      APaddingTop, APaddingBottom: Integer);
begin
  inherited Create;
  FReader := AReader;
  FPaddingTop := APaddingTop;
  FPaddingBottom := APaddingBottom;
  FOpenLocation := AOpenLocation;
end;

function TDriveBarFactory.MakeFrame(const ASpec: TFrameSpec): TFrameInstance;
var
  View: TDriveBarFrame;
begin
  Result := Default(TFrameInstance);
  View := TDriveBarFrame.Create(nil);
  try
    View.TagString := ASpec.Id;
    View.Attach(TDriveBarPresenter.Create(ASpec.Id, View, FReader, FOpenLocation),
      FPaddingTop, FPaddingBottom);
    Result.View := View;
  except
    View.Free;
    raise;
  end;
end;

end.
