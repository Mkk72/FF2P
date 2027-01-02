unit FF2P.Fmx.SystemCaretSmoke;

interface

uses
  FF2P.Fmx.FrameHost,
  FF2P.Fmx.Main;

// Reads GetGUIThreadInfo as RuEn does.
procedure RunSystemCaretFmxSmoke(AForm: TWorkspaceForm; AHost: TFrameHost; const ASmokeRoot: string);

implementation

uses
  System.Classes,
  System.SysUtils,
  System.Types,
  System.IOUtils,
  System.Diagnostics,
  System.UITypes,
  Winapi.Windows,
  FMX.Types,
  FMX.Controls,
  FMX.Text,
  FMX.Forms,
  FMX.Edit,
  FMX.Memo,
  FMX.Platform.Win,
  FF2P.Fmx.Files,
  FF2P.Fmx.SelectionMaskDialog,
  FF2P.Fmx.StartActivation,
  FF2P.Fmx.Smoke,
  FF2P.Presentation.FilePanel;

type
  TModalCaretProbe = class
  private
    FForm: TSelectionMaskForm;
    FStep: Integer;
  public
    Seen: Boolean;
    procedure Tick(Sender: TObject);
  end;

procedure Check(ACondition: Boolean; const AMessage: string);
begin
  if not ACondition then
    raise Exception.Create('FAIL: ' + AMessage);
  WriteSmokeLine('PASS: ' + AMessage);
end;

function ThreadInfo: TGUIThreadInfo;
begin
  Result := Default(TGUIThreadInfo);
  Result.cbSize := SizeOf(Result);
  if not GetGUIThreadInfo(GetCurrentThreadId, Result) then
    RaiseLastOSError;
end;

procedure Settle;
var
  Done: Boolean;
begin
  Application.ProcessMessages;
  Application.DoIdle(Done);
end;

function CaretOn(AForm: TCommonCustomForm): Boolean;
var
  Info: TGUIThreadInfo;
begin
  Settle;
  Info := ThreadInfo;
  Result := (Info.hwndCaret <> 0) and (Info.hwndCaret = Info.hwndFocus) and
    (Info.hwndFocus = FormToHWND(AForm)) and (Info.flags and GUI_CARETBLINKING = 0);
end;

function NoCaret: Boolean;
begin
  Settle;
  Result := ThreadInfo.hwndCaret = 0;
end;

function CaretRect: TRect;
begin
  Settle;
  Result := ThreadInfo.rcCaret;
end;

// FMX scrolls on a timer, so the caret follows a few messages later.
function MovedCaretRect(const AFrom: TRect): TRect;
var
  Watch: TStopwatch;
begin
  Watch := TStopwatch.StartNew;
  repeat
    Result := CaretRect;
    if Result <> AFrom then
      Break;
    Sleep(5);
  until Watch.ElapsedMilliseconds > 1000;
end;

// The cursor control that FMX draws, in the pixels of the window.
function FieldCursor(AForm: TCommonCustomForm; AField: TControl): TRect;
var
  Caret: TCustomCaret;
  Drawn: TRectF;
  Scale: Single;
begin
  Settle;
  Caret := (AField as ICaret).GetObject;
  if not Caret.Displayed or (Caret.Flasher.Caret <> Caret) then
    raise Exception.Create('FAIL: FMX does not draw its cursor in the field');
  Drawn := ((Caret.Flasher as IControl).GetObject as TControl).AbsoluteRect;
  Scale := WindowHandleToPlatform(AForm.Handle).Scale;
  Result := TRect.Create(Round(Drawn.Left * Scale), Round(Drawn.Top * Scale),
    Round(Drawn.Right * Scale), Round(Drawn.Bottom * Scale));
end;

function SamePlace(const ACaret, ACursor: TRect): Boolean;
begin
  Result := (Abs(ACaret.Left - ACursor.Left) <= 1) and (Abs(ACaret.Top - ACursor.Top) <= 1) and
    (Abs(ACaret.Bottom - ACursor.Bottom) <= 1) and (ACaret.Height > 5);
end;

function RunningState: TApplicationState;
begin
  Result := TApplicationState.Running;
end;

function CursorDrawn(AField: TControl): Boolean;
var
  Caret: TCustomCaret;
  Drawn: TControl;
begin
  Settle;
  Caret := (AField as ICaret).GetObject;
  Drawn := (Caret.Flasher as IControl).GetObject as TControl;
  Result := Caret.Displayed and (Caret.Flasher.Caret = Caret) and Drawn.Visible and
    (Drawn.Width >= 1) and (Drawn.Height > 5);
end;

// The window became active before the message loop, so FMX missed it.
procedure CheckFirstCursor(AForm: TWorkspaceForm; AHost: TFrameHost);
var
  StateQuery: TApplicationStateEvent;
begin
  AHost.FocusFilePanel('files.left');
  AForm.CommandLineEdit.Text := '';
  AForm.Active := False;
  AForm.CommandLineEdit.SetFocus;
  Check(not CursorDrawn(AForm.CommandLineEdit), 'FMX draws no cursor in a window it takes for inactive');
  AHost.FocusFilePanel('files.left');
  StateQuery := Application.ApplicationStateQuery;
  Application.ApplicationStateQuery := RunningState;
  try
    ActivateWhenRunning(AForm);
    Check(not AForm.Active, 'the start activation waits for the message loop');
    CheckSynchronize;
    Check(AForm.Active, 'the message loop activates the window after the start');
    AForm.CommandLineEdit.SetFocus;
    Check(CursorDrawn(AForm.CommandLineEdit) and AForm.CommandLineEdit.Text.IsEmpty,
      'the first visit to the command line shows the cursor before typing');
    Check(CaretOn(AForm), 'the first visit to the command line has the system caret');
  finally
    Application.ApplicationStateQuery := StateQuery;
  end;
end;

procedure CheckPlace(AForm: TWorkspaceForm; AHost: TFrameHost);
var
  Edit: TEdit;
  Memo: TMemo;
  First, Last: TRect;
  Key: Word;
  KeyChar: WideChar;
  Height, Index: Integer;
  StateQuery: TApplicationStateEvent;
begin
  StateQuery := Application.ApplicationStateQuery;
  Edit := TEdit.Create(nil);
  Memo := TMemo.Create(nil);
  try
    // FMX activates windows and draws the cursor only in a running program.
    Application.ApplicationStateQuery := RunningState;
    AForm.Active := True;
    Edit.Parent := AForm;
    Edit.SetBounds(120, 90, 160, 26);
    Memo.Parent := AForm;
    Memo.SetBounds(120, 130, 220, 90);
    Edit.Text := 'caret';
    Edit.SetFocus;
    Edit.CaretPosition := 0;
    First := CaretRect;
    Check(SamePlace(First, FieldCursor(AForm, Edit)), 'the system caret stands at the cursor of an edit');
    Edit.CaretPosition := 5;
    Last := CaretRect;
    Check((Last.Left > First.Left + 10) and SamePlace(Last, FieldCursor(AForm, Edit)),
      'the system caret follows the cursor of an edit');
    Key := 0;
    KeyChar := 'w';
    AForm.KeyDown(Key, KeyChar, []);
    First := CaretRect;
    Check((Edit.Text = 'caretw') and (First.Left > Last.Left) and
      SamePlace(First, FieldCursor(AForm, Edit)), 'typing moves the system caret');
    Edit.Position.X := Edit.Position.X + 40;
    Last := CaretRect;
    Check((Last.Left > First.Left + 30) and SamePlace(Last, FieldCursor(AForm, Edit)),
      'the system caret moves with the field');
    for Index := 1 to 30 do
      Memo.Lines.Add('line ' + Index.ToString);
    Memo.SetFocus;
    Memo.CaretPosition := TCaretPosition.Create(0, 2);
    First := CaretRect;
    Check(SamePlace(First, FieldCursor(AForm, Memo)), 'the system caret stands at the cursor of a memo');
    Memo.CaretPosition := TCaretPosition.Create(2, 2);
    Last := CaretRect;
    Check((Last.Top > First.Top + 10) and (Last.Left = First.Left) and
      SamePlace(Last, FieldCursor(AForm, Memo)), 'the system caret follows the line of a memo');
    Memo.ViewportPosition := TPointF.Create(0, 12);
    First := MovedCaretRect(Last);
    Check((First.Top < Last.Top - 5) and SamePlace(First, FieldCursor(AForm, Memo)),
      'scrolling a memo moves the system caret');
    Edit.Align := TAlignLayout.Bottom;
    Edit.SetFocus;
    First := CaretRect;
    Height := AForm.Height;
    AForm.Height := Height - 60;
    try
      Last := CaretRect;
      Check((Last.Top < First.Top - 20) and SamePlace(Last, FieldCursor(AForm, Edit)),
        'resizing the window moves the system caret');
    finally
      AForm.Height := Height;
    end;
  finally
    Application.ApplicationStateQuery := StateQuery;
    AHost.FocusFilePanel('files.left');
    Memo.Free;
    Edit.Free;
  end;
end;

procedure TModalCaretProbe.Tick(Sender: TObject);
var
  Info: TGUIThreadInfo;
begin
  Inc(FStep);
  if FStep = 1 then
    FForm.MaskEdit.SetFocus
  else
  begin
    // No Settle here: the modal loop itself has to keep the caret.
    Info := ThreadInfo;
    Seen := (Info.hwndCaret <> 0) and (Info.hwndCaret = FormToHWND(FForm)) and
      (Info.hwndFocus = Info.hwndCaret);
    FForm.ModalResult := mrCancel;
  end;
end;

procedure CheckFields(AForm: TWorkspaceForm; AHost: TFrameHost);
var
  Edit: TEdit;
  Memo: TMemo;
begin
  AHost.FocusFilePanel('files.left');
  Check(NoCaret, 'the file list has no system caret');
  AForm.CommandLineEdit.SetFocus;
  Check(CaretOn(AForm), 'the command line has a hidden system caret on the focused window');
  AHost.FocusFilePanel('files.left');
  Check(NoCaret, 'returning to the files removes the system caret');
  Edit := TEdit.Create(nil);
  Memo := TMemo.Create(nil);
  try
    Edit.Parent := AForm;
    Memo.Parent := AForm;
    Edit.SetFocus;
    Check(CaretOn(AForm), 'an edit has the system caret');
    Edit.Password := True;
    Check(NoCaret, 'a password edit has no system caret');
    Edit.Password := False;
    Edit.ReadOnly := True;
    Check(NoCaret, 'a read-only edit has no system caret');
    Memo.SetFocus;
    Check(CaretOn(AForm), 'a memo has the system caret');
    Memo.ReadOnly := True;
    Check(NoCaret, 'a read-only memo has no system caret');
  finally
    AHost.FocusFilePanel('files.left');
    Memo.Free;
    Edit.Free;
  end;
end;

procedure CheckRename(AForm: TWorkspaceForm; AHost: TFrameHost; const ASmokeRoot: string);
var
  Root: string;
  Frame: TFilePanelFrame;
  Panel: TFilePanelPresenter;
  Watch: TStopwatch;
  Index, Found: Integer;
begin
  Root := TPath.Combine(ASmokeRoot, 'system caret');
  TDirectory.CreateDirectory(Root);
  TFile.WriteAllText(TPath.Combine(Root, 'name.txt'), 'name');
  Frame := AHost.FileFrames[0];
  Panel := AHost.FindFilePanel('files.left');
  Panel.Activate;
  Panel.Navigate(Root);
  Found := -1;
  Watch := TStopwatch.StartNew;
  repeat
    Application.ProcessMessages;
    for Index := 0 to High(Panel.AllEntries) do
      if Panel.AllEntries[Index].Name = 'name.txt' then
        Found := Index;
    Sleep(5);
  until (Found >= 0) or (Watch.ElapsedMilliseconds > 5000);
  Check(Found >= 0, 'the system caret fixture file is listed');
  Panel.Select(Found);
  Frame.DetailGrid.Row := Found;
  Application.ProcessMessages;
  Check(Frame.StartInlineRename and CaretOn(AForm), 'F2 rename has the system caret');
  Frame.CancelInlineRename;
  Check(NoCaret, 'cancelling the rename removes the system caret');
end;

procedure CheckWindows(AForm: TWorkspaceForm);
var
  Window, Native: HWND;
begin
  Window := FormToHWND(AForm);
  AForm.CommandLineEdit.SetFocus;
  Check(CaretOn(AForm), 'the command line has the system caret before leaving the window');
  Native := CreateWindowEx(0, 'EDIT', 'native', WS_OVERLAPPEDWINDOW or WS_VISIBLE,
    50, 50, 200, 80, 0, 0, HInstance, nil);
  try
    Winapi.Windows.SetFocus(Native);
    Settle;
    Check((ThreadInfo.hwndFocus = Native) and (ThreadInfo.hwndCaret = Native),
      'a native field keeps its own caret');
  finally
    DestroyWindow(Native);
  end;
  SetActiveWindow(Window);
  Winapi.Windows.SetFocus(Window);
  Check(CaretOn(AForm), 'the system caret is back after a native window');
  ShowWindow(Window, SW_MINIMIZE);
  Winapi.Windows.SetFocus(0);
  Check(NoCaret, 'leaving the window removes the system caret');
  ShowWindow(Window, SW_RESTORE);
  SetActiveWindow(Window);
  Winapi.Windows.SetFocus(Window);
  AForm.CommandLineEdit.SetFocus;
  Check(CaretOn(AForm), 'returning to the window brings the system caret back');
end;

procedure CheckDialogs(AForm: TWorkspaceForm; AHost: TFrameHost);
var
  Dialog: TSelectionMaskForm;
  Probe: TModalCaretProbe;
  Timer: TTimer;
  Before: HWND;
begin
  Dialog := TSelectionMaskForm.Create(nil);
  Probe := TModalCaretProbe.Create;
  Timer := TTimer.Create(nil);
  try
    Probe.FForm := Dialog;
    Timer.Interval := 200;
    Timer.OnTimer := Probe.Tick;
    Timer.Enabled := True;
    Dialog.ShowModal;
    Timer.Enabled := False;
    Check(Probe.Seen, 'a field of a modal window has the system caret');
    Dialog.Show;
    Dialog.MaskEdit.SetFocus;
    Check(CaretOn(Dialog), 'a field of a second window has the system caret');
    Before := FormToHWND(Dialog);
    if Dialog.BorderStyle = TFmxFormBorderStyle.Sizeable then
      Dialog.BorderStyle := TFmxFormBorderStyle.Single
    else
      Dialog.BorderStyle := TFmxFormBorderStyle.Sizeable;
    Check(FormToHWND(Dialog) <> Before, 'the second window is recreated');
    Dialog.Activate;
    Winapi.Windows.SetFocus(FormToHWND(Dialog));
    Dialog.MaskEdit.SetFocus;
    Check(CaretOn(Dialog), 'a recreated window gets the system caret again');
  finally
    Timer.Free;
    Dialog.Free;
    Probe.Free;
  end;
  AForm.Activate;
  Winapi.Windows.SetFocus(FormToHWND(AForm));
  AHost.FocusFilePanel('files.left');
  Check(NoCaret, 'closing a window with a focused field leaves no system caret');
end;

procedure RunSystemCaretFmxSmoke(AForm: TWorkspaceForm; AHost: TFrameHost; const ASmokeRoot: string);
begin
  AForm.Activate;
  Winapi.Windows.SetFocus(FormToHWND(AForm));
  CheckFirstCursor(AForm, AHost);
  CheckFields(AForm, AHost);
  CheckPlace(AForm, AHost);
  CheckRename(AForm, AHost, ASmokeRoot);
  CheckWindows(AForm);
  CheckDialogs(AForm, AHost);
  WriteSmokeLine('System Caret FMX Tests Found: 34; Passed: 34');
end;

end.
