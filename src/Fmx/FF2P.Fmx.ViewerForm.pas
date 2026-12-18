unit FF2P.Fmx.ViewerForm;

interface

uses
  System.Classes,
  System.SysUtils,
  System.Math,
  System.Types,
  System.UITypes,
  FMX.Types,
  FMX.Controls,
  FMX.Forms,
  FMX.StdCtrls,
  FMX.Layouts,
  FMX.ListBox,
  FMX.Memo,
  FMX.Graphics,
  FF2P.Core.Lister,
  FF2P.Presentation.Language;

type
  TViewerForm = class(TForm)
    TopBar: TLayout;
    CloseButton: TButton;
    NextButton: TButton;
    PreviousButton: TButton;
    ModeButton: TButton;
    EncodingCombo: TComboBox;
    FileLabel: TLabel;
    StatusLabel: TLabel;
    ContentMemo: TMemo;
    procedure ViewerClose(Sender: TObject; var Action: TCloseAction);
    procedure ViewerKeyDown(Sender: TObject; var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
    procedure ModeButtonClick(Sender: TObject);
    procedure EncodingChange(Sender: TObject);
    procedure PreviousClick(Sender: TObject);
    procedure NextClick(Sender: TObject);
    procedure CloseClick(Sender: TObject);
  private
    FViewer: TFileViewer;
    FLanguage: IUiLanguage;
    FDisplayPath: string;
    FOffset, FNextOffset: Int64;
    FErrorText: string;
    procedure ApplyLanguage;
    procedure LoadPage(AOffset: Int64);
    procedure FillEncodingItems;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    function Attach(const ALanguage: IUiLanguage; const AFilePath,
      ADisplayPath: string): Boolean;
    property ErrorText: string read FErrorText;
  end;

implementation

{$R *.fmx}

constructor TViewerForm.Create(AOwner: TComponent);
begin
  inherited;
  OnClose := ViewerClose;
  OnKeyDown := ViewerKeyDown;
end;

destructor TViewerForm.Destroy;
begin
  FViewer.Free;
  inherited;
end;

procedure TViewerForm.FillEncodingItems;
var
  Index: Integer;
begin
  Index := EncodingCombo.ItemIndex;
  EncodingCombo.Items.Clear;
  EncodingCombo.Items.Add(UiText(FLanguage, 'viewer.encoding.auto', 'Auto'));
  EncodingCombo.Items.Add(UiText(FLanguage, 'viewer.encoding.utf8', 'UTF-8'));
  EncodingCombo.Items.Add(UiText(FLanguage, 'viewer.encoding.ansi', 'ANSI'));
  EncodingCombo.Items.Add(UiText(FLanguage, 'viewer.encoding.utf16le', 'UTF-16 LE'));
  EncodingCombo.Items.Add(UiText(FLanguage, 'viewer.encoding.utf16be', 'UTF-16 BE'));
  if Index < 0 then
    Index := 0;
  EncodingCombo.ItemIndex := Index;
end;

procedure TViewerForm.ApplyLanguage;
begin
  Caption := UiText(FLanguage, 'viewer.title', 'FF2P Viewer');
  CloseButton.Text := UiText(FLanguage, 'viewer.close', 'Close');
  PreviousButton.Text := UiText(FLanguage, 'viewer.previous', 'Previous');
  NextButton.Text := UiText(FLanguage, 'viewer.next', 'Next');
  FillEncodingItems;
  if Assigned(FViewer) then
  begin
    if FViewer.Mode = vmHex then
      ModeButton.Text := UiText(FLanguage, 'viewer.mode.text', 'Text')
    else
      ModeButton.Text := UiText(FLanguage, 'viewer.mode.hex', 'Hex');
  end
  else
    ModeButton.Text := UiText(FLanguage, 'viewer.mode.hex', 'Hex');
end;

function TViewerForm.Attach(const ALanguage: IUiLanguage; const AFilePath,
  ADisplayPath: string): Boolean;
begin
  Result := False;
  FErrorText := '';
  FLanguage := ALanguage;
  FDisplayPath := ADisplayPath;
  FViewer.Free;
  FViewer := TFileViewer.Create(AFilePath);
  FileLabel.Text := ADisplayPath;
  EncodingCombo.ItemIndex := 0;
  ApplyLanguage;
  EncodingCombo.ItemIndex := ViewerEncodingIndex(veAuto);
  ContentMemo.TextSettings.Font.Family := 'Consolas';
  try
    LoadPage(0);
    Result := FErrorText = '';
  except
    on Error: Exception do
    begin
      FErrorText := Error.Message;
      StatusLabel.Text := FErrorText;
    end;
  end;
  if not Result then
    FileLabel.Text := ADisplayPath;
end;

procedure TViewerForm.LoadPage(AOffset: Int64);
var
  Page: TViewerPage;
begin
  FErrorText := '';
  if not Assigned(FViewer) then
    Exit;
  try
    if not FViewer.ReadPage(AOffset, Page) then
    begin
      FErrorText := UiText(FLanguage, 'viewer.cannot_open', 'Cannot open file');
      StatusLabel.Text := FErrorText;
      Exit;
    end;
    FOffset := Page.Offset;
    FNextOffset := Page.NextOffset;
    ContentMemo.Text := Page.Content;
    PreviousButton.Enabled := not Page.AtStart;
    NextButton.Enabled := not Page.AtEnd;
    StatusLabel.Text := Format(UiText(FLanguage, 'viewer.status',
      'Offset %d of %d'), [FOffset, Page.TotalSize]);
  except
    on Error: Exception do
    begin
      FErrorText := Error.Message;
      StatusLabel.Text := FErrorText;
    end;
  end;
end;

procedure TViewerForm.ModeButtonClick(Sender: TObject);
begin
  if not Assigned(FViewer) then
    Exit;
  if FViewer.Mode = vmText then
    FViewer.Mode := vmHex
  else
    FViewer.Mode := vmText;
  if FViewer.Mode = vmHex then
    ModeButton.Text := UiText(FLanguage, 'viewer.mode.text', 'Text')
  else
    ModeButton.Text := UiText(FLanguage, 'viewer.mode.hex', 'Hex');
  LoadPage(0);
end;

procedure TViewerForm.EncodingChange(Sender: TObject);
begin
  if not Assigned(FViewer) or (EncodingCombo.ItemIndex < 0) then
    Exit;
  FViewer.Encoding := ViewerEncodingFromIndex(EncodingCombo.ItemIndex);
  LoadPage(0);
end;

procedure TViewerForm.PreviousClick(Sender: TObject);
begin
  if Assigned(FViewer) and (FOffset > 0) then
    LoadPage(Max(0, FOffset - FViewer.PageSize));
end;

procedure TViewerForm.NextClick(Sender: TObject);
begin
  if Assigned(FViewer) and (FNextOffset > FOffset) then
    LoadPage(FNextOffset);
end;

procedure TViewerForm.CloseClick(Sender: TObject);
begin
  Close;
end;

procedure TViewerForm.ViewerClose(Sender: TObject; var Action: TCloseAction);
begin
  Action := TCloseAction.caFree;
end;

procedure TViewerForm.ViewerKeyDown(Sender: TObject; var Key: Word;
  var KeyChar: WideChar; Shift: TShiftState);
begin
  if Key = vkEscape then
  begin
    Key := 0;
    Close;
  end
  else if Key = vkPrior then
  begin
    Key := 0;
    PreviousClick(nil);
  end
  else if Key = vkNext then
  begin
    Key := 0;
    NextClick(nil);
  end;
end;

end.
