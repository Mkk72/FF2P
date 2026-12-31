unit FF2P.Presentation.TextEditor;

interface

uses
  System.SysUtils,
  FF2P.Core.Lister,
  FF2P.Core.TextDocument,
  FF2P.Presentation.Language;

type
  TEditorQuestion = (eqSaveChanges, eqOverwriteNewer, eqSaveAsUtf8);
  TEditorAnswer = (eaYes, eaNo, eaCancel);

  TEditorDisplay = record
    FontName: string;
    FontSize: Integer;
    WordWrap: Boolean;
  end;

  ITextFileStore = interface
    function Size(const AFileName: string): Int64;
    function Read(const AFileName: string): TBytes;
    procedure Write(const AFileName: string; const ABytes: TBytes);
    { Changes whenever the file on the disk changes. }
    function Stamp(const AFileName: string): string;
  end;

  ITextEditorView = interface
    function EditorText: string;
    procedure ShowEditorText(const AText: string);
    procedure ShowEditorStatus(const AMessage: string; AModified: Boolean);
    function AskEditor(AQuestion: TEditorQuestion): TEditorAnswer;
  end;

  { One editing session of one file. The session is active from Start to Finish;
    the text is in the view only while Editing, otherwise it waits as a draft. }
  TTextEditorPresenter = class
  private
    FView: ITextEditorView;
    FStore: ITextFileStore;
    FLanguage: IUiLanguage;
    FFileName, FStamp, FDraft, FErrorText: string;
    FDocument: TTextDocument;
    FActive, FEditing, FTouched: Boolean;
    { What the file becomes when it is saved. }
    FEncoding: TViewerEncoding;
    FHasBom: Boolean;
    function Fail(const AKey, ADefault: string): Boolean;
    function ShowDraft: Boolean;
    procedure ShowState;
  public
    constructor Create(const AView: ITextEditorView; const AStore: ITextFileStore);
    procedure ApplyLanguage(const ALanguage: IUiLanguage);
    function Start(const AFileName: string; AEncoding: TViewerEncoding): Boolean;
    procedure Suspend;
    procedure Resume;
    procedure Finish;
    procedure TextChanged;
    { The file itself changes only when it is saved. }
    procedure ChooseEncoding(AEncoding: TViewerEncoding; AHasBom: Boolean);
    function EncodingChanged: Boolean;
    function Draft: string;
    function Modified: Boolean;
    function Save: Boolean;
    { False when the user wants to stay in the editor. }
    function ConfirmLeave: Boolean;
    property Active: Boolean read FActive;
    property Editing: Boolean read FEditing;
    property Encoding: TViewerEncoding read FEncoding;
    property HasBom: Boolean read FHasBom;
    property ErrorText: string read FErrorText;
  end;

const
  MaximumEditedFileSize = 4 * 1024 * 1024;
  MinimumEditorFontSize = 6;
  MaximumEditorFontSize = 48;

function DefaultEditorDisplay: TEditorDisplay;
{ Replaces values that cannot be shown with the default ones. }
function ValidEditorDisplay(const ADisplay: TEditorDisplay): TEditorDisplay;

implementation

uses
  FF2P.Presentation.TextEncoding;

function DefaultEditorDisplay: TEditorDisplay;
begin
  Result.FontName := 'Consolas';
  Result.FontSize := 11;
  Result.WordWrap := True;
end;

function ValidEditorDisplay(const ADisplay: TEditorDisplay): TEditorDisplay;
begin
  Result := ADisplay;
  Result.FontName := ADisplay.FontName.Trim;
  if Result.FontName = '' then
    Result.FontName := DefaultEditorDisplay.FontName;
  if (Result.FontSize < MinimumEditorFontSize) or (Result.FontSize > MaximumEditorFontSize) then
    Result.FontSize := DefaultEditorDisplay.FontSize;
end;

function EndingName(const AEnding: string): string;
begin
  if AEnding = #10 then
    Result := 'LF'
  else if AEnding = #13 then
    Result := 'CR'
  else
    Result := 'CRLF';
end;

constructor TTextEditorPresenter.Create(const AView: ITextEditorView;
  const AStore: ITextFileStore);
begin
  inherited Create;
  FView := AView;
  FStore := AStore;
end;

procedure TTextEditorPresenter.ApplyLanguage(const ALanguage: IUiLanguage);
begin
  FLanguage := ALanguage;
end;

function TTextEditorPresenter.Fail(const AKey, ADefault: string): Boolean;
begin
  FErrorText := UiText(FLanguage, AKey, ADefault);
  Result := False;
end;

procedure TTextEditorPresenter.ShowState;
var
  Title: string;
begin
  Title := EncodingName(FEncoding);
  if FHasBom then
    Title := Title + ' BOM';
  FView.ShowEditorStatus(Format(UiText(FLanguage, 'editor.status', 'Editing: %s, %s'),
    [Title, EndingName(FDocument.Ending)]), FTouched or EncodingChanged);
end;

{ False when the view cannot hold the text as it is, so saving would spoil it. }
function TTextEditorPresenter.ShowDraft: Boolean;
begin
  FView.ShowEditorText(FDraft);
  Result := NormalizeEndings(FView.EditorText) = FDraft;
end;

function TTextEditorPresenter.Start(const AFileName: string;
  AEncoding: TViewerEncoding): Boolean;
var
  Document: TTextDocument;
  Stamp: string;
begin
  FErrorText := '';
  try
    if FStore.Size(AFileName) > MaximumEditedFileSize then
      Exit(Fail('editor.too_large',
        'The file is too large for the built-in editor'));
    Stamp := FStore.Stamp(AFileName);
    if not TryDecodeDocument(FStore.Read(AFileName), AEncoding, Document) then
      Exit(Fail('editor.not_text',
        'The file is not text in this encoding and cannot be edited safely'));
  except
    on Error: Exception do
    begin
      FErrorText := Error.Message;
      Exit(False);
    end;
  end;
  FFileName := AFileName;
  FStamp := Stamp;
  FDocument := Document;
  FEncoding := Document.Encoding;
  FHasBom := Document.HasBom;
  FDraft := NormalizeEndings(Document.Text);
  FTouched := False;
  FActive := True;
  FEditing := True;
  if not ShowDraft then
  begin
    Finish;
    Exit(Fail('editor.not_text',
      'The file is not text in this encoding and cannot be edited safely'));
  end;
  ShowState;
  Result := True;
end;

function TTextEditorPresenter.Draft: string;
begin
  if FEditing then
    FDraft := NormalizeEndings(FView.EditorText);
  Result := FDraft;
end;

function TTextEditorPresenter.Modified: Boolean;
begin
  Result := EncodingChanged or
    (FActive and FTouched and (Draft <> NormalizeEndings(FDocument.Text)));
end;

procedure TTextEditorPresenter.Suspend;
begin
  if not FEditing then
    Exit;
  Draft;
  FEditing := False;
end;

procedure TTextEditorPresenter.Resume;
begin
  if not FActive or FEditing then
    Exit;
  FEditing := True;
  ShowDraft;
  ShowState;
end;

procedure TTextEditorPresenter.Finish;
begin
  FActive := False;
  FEditing := False;
  FTouched := False;
  FDraft := '';
end;

function TTextEditorPresenter.EncodingChanged: Boolean;
begin
  Result := FActive and ((FEncoding <> FDocument.Encoding) or (FHasBom <> FDocument.HasBom));
end;

procedure TTextEditorPresenter.ChooseEncoding(AEncoding: TViewerEncoding; AHasBom: Boolean);
begin
  if not FEditing or (SavedEncodingIndex(AEncoding) < 0) then
    Exit;
  FEncoding := AEncoding;
  FHasBom := AHasBom and CanHaveBom(AEncoding);
  ShowState;
end;

procedure TTextEditorPresenter.TextChanged;
begin
  if not FEditing or FTouched then
    Exit;
  FTouched := True;
  ShowState;
end;

function TTextEditorPresenter.Save: Boolean;
var
  Updated: TTextDocument;
  Bytes: TBytes;
begin
  if not FActive then
    Exit(True);
  FErrorText := '';
  Updated := WithText(FDocument, Draft);
  Updated.Encoding := FEncoding;
  Updated.HasBom := FHasBom;
  try
    if (FStore.Stamp(FFileName) <> FStamp) and (FView.AskEditor(eqOverwriteNewer) <> eaYes) then
      Exit(False);
    if not TryEncodeDocument(Updated, Bytes) then
    begin
      if FView.AskEditor(eqSaveAsUtf8) <> eaYes then
        Exit(False);
      Updated.Encoding := veUtf8;
      Updated.HasBom := True;
      if not TryEncodeDocument(Updated, Bytes) then
      begin
        Fail('editor.save_failed', 'The file could not be saved');
        FView.ShowEditorStatus(FErrorText, True);
        Exit(False);
      end;
    end;
    FStore.Write(FFileName, Bytes);
    FStamp := FStore.Stamp(FFileName);
  except
    on Error: Exception do
    begin
      FErrorText := UiText(FLanguage, 'editor.save_failed', 'The file could not be saved') +
        ': ' + Error.Message;
      FView.ShowEditorStatus(FErrorText, True);
      Exit(False);
    end;
  end;
  FDocument := Updated;
  FEncoding := Updated.Encoding;
  FHasBom := Updated.HasBom;
  FTouched := False;
  ShowState;
  Result := True;
end;

function TTextEditorPresenter.ConfirmLeave: Boolean;
begin
  if not Modified then
    Exit(True);
  case FView.AskEditor(eqSaveChanges) of
    eaYes: Result := Save;
    eaNo: Result := True;
  else
    Result := False;
  end;
end;

end.
