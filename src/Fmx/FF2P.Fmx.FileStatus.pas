unit FF2P.Fmx.FileStatus;

interface

uses
  System.Classes,
  System.UITypes,
  FMX.Types,
  FMX.Forms,
  FMX.StdCtrls,
  FF2P.Presentation.FileView;

type
  TFileStatusFrame = class(TFrame, IFileSummaryView)
    SummaryText: TLabel;
    MessageText: TLabel;
  public
    procedure ShowSummary(const AText: string);
    procedure ShowMessage(const AText: string);
    procedure SetTextColor(const AColor: TAlphaColor);
  end;

implementation

{$R *.fmx}

procedure TFileStatusFrame.ShowSummary(const AText: string);
begin
  SummaryText.Text := AText;
end;

procedure TFileStatusFrame.ShowMessage(const AText: string);
begin
  MessageText.Text := AText;
  MessageText.Visible := AText <> '';
  SummaryText.Visible := AText = '';
end;

procedure TFileStatusFrame.SetTextColor(const AColor: TAlphaColor);
begin
  SummaryText.TextSettings.FontColor := AColor;
  MessageText.TextSettings.FontColor := AColor;
end;

end.
