unit FF2P.Fmx.SystemInfoForm;

interface

uses
  System.Classes,
  System.SysUtils,
  System.UITypes,
  FMX.Types,
  FMX.Controls,
  FMX.Controls.Presentation,
  FMX.Forms,
  FMX.Layouts,
  FMX.Memo,
  FMX.StdCtrls,
  FMX.Dialogs,
  FF2P.Fmx.AppFonts,
  FF2P.Presentation.Language,
  FF2P.Presentation.SystemInfo;

type
  TSystemInfoForm = class(TForm, ISystemInfoView)
    HeaderLabel: TLabel;
    HintLabel: TLabel;
    Footer: TLayout;
    CloseButton: TButton;
    SaveButton: TButton;
    StatusLabel: TLabel;
    ReportMemo: TMemo;
    SaveDialog: TSaveDialog;
    procedure FormShow(Sender: TObject);
    procedure SaveClick(Sender: TObject);
  private
    FPresenter: TSystemInfoPresenter;
    FLanguage: IUiLanguage;
    FLoadRequested: Boolean;
    function Ui(const AKey, AFallback: string): string;
  public
    procedure Attach(const APresenter: TSystemInfoPresenter; const ALanguage: IUiLanguage);
    procedure ShowReport(const ATitle, AReportText: string; const ACanSave: Boolean);
    procedure ShowStatus(const AMessage: string);
    function AskSaveFileName(const ASuggestedName: string; out AFileName: string): Boolean;
    function SaveTextFile(const AFileName, AText: string; out AError: string): Boolean;
  end;

implementation

uses
  System.IOUtils;

{$R *.fmx}

function TSystemInfoForm.Ui(const AKey, AFallback: string): string;
begin
  Result := UiText(FLanguage, AKey, AFallback);
  if Result = '' then
    Result := AFallback;
end;

procedure TSystemInfoForm.Attach(const APresenter: TSystemInfoPresenter;
  const ALanguage: IUiLanguage);
begin
  FPresenter := APresenter;
  FLanguage := ALanguage;
  FLoadRequested := False;
  Caption := Ui('sysinfo.title', 'System information');
  HeaderLabel.Text := Caption;
  HintLabel.Text := Ui('sysinfo.hint', 'Compact hardware and operating system summary');
  SaveButton.Text := Ui('sysinfo.save_button', 'Save MD');
  CloseButton.Text := Ui('sysinfo.close_button', 'Close');
  StatusLabel.Text := '';
  ReportMemo.Text := Ui('sysinfo.loading', 'Collecting system information...');
  SaveButton.Enabled := False;
  SaveDialog.Filter := 'Markdown (*.md)|*.md';
  SaveDialog.DefaultExt := 'md';
  ApplyDialogFont(Self);
end;

procedure TSystemInfoForm.FormShow(Sender: TObject);
begin
  if Assigned(FPresenter) and not FLoadRequested then
  begin
    FLoadRequested := True;
    Application.ProcessMessages;
    FPresenter.Load;
  end;
end;

procedure TSystemInfoForm.SaveClick(Sender: TObject);
begin
  if Assigned(FPresenter) then
    FPresenter.SaveMarkdown;
end;

procedure TSystemInfoForm.ShowReport(const ATitle, AReportText: string;
  const ACanSave: Boolean);
begin
  Caption := ATitle;
  HeaderLabel.Text := ATitle;
  ReportMemo.Text := AReportText;
  SaveButton.Enabled := ACanSave;
end;

procedure TSystemInfoForm.ShowStatus(const AMessage: string);
begin
  StatusLabel.Text := AMessage;
end;

function TSystemInfoForm.AskSaveFileName(const ASuggestedName: string;
  out AFileName: string): Boolean;
begin
  AFileName := '';
  try
    SaveDialog.FileName := TPath.Combine(TPath.GetDocumentsPath, ASuggestedName);
  except
    SaveDialog.FileName := ASuggestedName;
  end;
  Result := SaveDialog.Execute;
  if Result then
    AFileName := SaveDialog.FileName;
end;

function TSystemInfoForm.SaveTextFile(const AFileName, AText: string;
  out AError: string): Boolean;
begin
  AError := '';
  Result := False;
  try
    TFile.WriteAllBytes(AFileName, TEncoding.UTF8.GetBytes(AText));
    Result := True;
  except
    on Error: Exception do
    begin
      AError := Error.Message;
      Result := False;
    end;
  end;
end;

end.
