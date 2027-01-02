unit SystemCaret.Fmx;

interface

// Call once after Application.Initialize; it covers every form of the program.
procedure EnableSystemCaret;

implementation

uses
  System.SysUtils,
  System.Types,
  System.Messaging,
  FMX.Types,
  FMX.Controls,
  FMX.Forms,
  FMX.Platform.Win,
  SystemCaret.Core,
  SystemCaret.Windows;

type
  TFmxTextFocus = class(TInterfacedObject, ITextFocusSource)
  private
    FCaret: ISystemCaret;
    function FocusedForm: TCommonCustomForm;
    function CursorParent(AField: TControl; ACaret: TCustomCaret): TControl;
    function CursorOf(const AField: IControl): TRectF;
  public
    constructor Create(const ACaret: ISystemCaret);
    function Current: TTextFocus;
  end;

  // Idle comes after every handled batch of messages, in modal windows too.
  TIdleCaretUpdater = class
  private
    FKeeper: TSystemCaretKeeper;
    procedure Idle(const Sender: TObject; const AMessage: TMessage);
  public
    constructor Create;
    destructor Destroy; override;
  end;

var
  Updater: TIdleCaretUpdater;

procedure EnableSystemCaret;
begin
  if not Assigned(Updater) then
    Updater := TIdleCaretUpdater.Create;
end;

constructor TFmxTextFocus.Create(const ACaret: ISystemCaret);
begin
  inherited Create;
  FCaret := ACaret;
end;

function TFmxTextFocus.FocusedForm: TCommonCustomForm;
var
  Window: TCaretWindow;
  Index: Integer;
begin
  Window := FCaret.FocusWindow;
  if Window <> 0 then
    for Index := 0 to Screen.FormCount - 1 do
      if FormToHWND(Screen.Forms[Index]) = Window then
        Exit(Screen.Forms[Index]);
  Result := nil;
end;

function TFmxTextFocus.CursorParent(AField: TControl; ACaret: TCustomCaret): TControl;
var
  Flasher: IFlasher;
  Drawn: IControl;
begin
  // The drawn cursor is a control shared by all the fields. A memo puts it into its scrolled
  // content, so the place is counted from there; a cursor not drawn yet is counted from the field.
  Result := AField;
  Flasher := ACaret.Flasher;
  if Assigned(Flasher) and (Flasher.Caret = ACaret) and Supports(Flasher, IControl, Drawn) and
    Assigned(TControl(Drawn.GetObject).ParentControl) then
    Result := TControl(Drawn.GetObject).ParentControl;
end;

function TFmxTextFocus.CursorOf(const AField: IControl): TRectF;
var
  Field: TControl;
  Caret: ICaret;
begin
  Field := TControl(AField.GetObject);
  if Supports(AField, ICaret, Caret) then
    Result := TRectF.Create(CursorParent(Field, Caret.GetObject).LocalToAbsolute(Caret.GetObject.Pos),
      Caret.GetObject.Size.cx, Caret.GetObject.Size.cy)
  else
  begin
    // An unknown cursor is taken for the left edge of the field.
    Result := Field.AbsoluteRect;
    Result.Width := 1;
  end;
end;

function TFmxTextFocus.Current: TTextFocus;
var
  Form: TCommonCustomForm;
  Field: IVirtualKeyboardControl;
  Access: IReadOnly;
begin
  Result := Default(TTextFocus);
  Form := FocusedForm;
  if not Assigned(Form) or not Assigned(Form.Focused) then
    Exit;
  Result.Window := FormToHWND(Form);
  // FMX edits and memos have both interfaces; a control that lacks one is not taken for a field.
  Result.IsText := Supports(Form.Focused, IVirtualKeyboardControl, Field) and
    Supports(Form.Focused, IReadOnly, Access);
  if Result.IsText then
  begin
    Result.IsPassword := Field.IsPassword;
    Result.IsReadOnly := Access.ReadOnly;
    Result.Cursor := CursorOf(Form.Focused);
    Result.Scale := WindowHandleToPlatform(Form.Handle).Scale;
  end;
end;

constructor TIdleCaretUpdater.Create;
var
  Caret: ISystemCaret;
begin
  inherited Create;
  Caret := CreateWindowsCaret;
  FKeeper := TSystemCaretKeeper.Create(TFmxTextFocus.Create(Caret), Caret);
  TMessageManager.DefaultManager.SubscribeToMessage(TIdleMessage, Idle);
end;

destructor TIdleCaretUpdater.Destroy;
begin
  TMessageManager.DefaultManager.Unsubscribe(TIdleMessage, Idle);
  FKeeper.Free;
  inherited;
end;

procedure TIdleCaretUpdater.Idle(const Sender: TObject; const AMessage: TMessage);
begin
  FKeeper.Update;
end;

initialization

finalization
  FreeAndNil(Updater);

end.
