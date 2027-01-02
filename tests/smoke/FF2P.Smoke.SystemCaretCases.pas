unit FF2P.Smoke.SystemCaretCases;

interface

procedure RunSystemCaretSmoke;

implementation

uses
  System.SysUtils,
  System.Types,
  SystemCaret.Core;

type
  TFakeFocus = class(TInterfacedObject, ITextFocusSource)
  public
    Value: TTextFocus;
    function Current: TTextFocus;
  end;

  TFakeCaret = class(TInterfacedObject, ISystemCaret)
  public
    Focus, Caret: TCaretWindow;
    Created, Destroyed, Moved: Integer;
    Size: TSize;
    Position: TPoint;
    function FocusWindow: TCaretWindow;
    function CaretWindow: TCaretWindow;
    procedure CreateHidden(AWindow: TCaretWindow; const ASize: TSize);
    procedure MoveTo(const APosition: TPoint);
    procedure DestroyCurrent;
  end;

function TFakeFocus.Current: TTextFocus;
begin
  Result := Value;
end;

function TFakeCaret.FocusWindow: TCaretWindow;
begin
  Result := Focus;
end;

function TFakeCaret.CaretWindow: TCaretWindow;
begin
  Result := Caret;
end;

procedure TFakeCaret.MoveTo(const APosition: TPoint);
begin
  Position := APosition;
  Inc(Moved);
end;

procedure TFakeCaret.CreateHidden(AWindow: TCaretWindow; const ASize: TSize);
begin
  Size := ASize;
  Position := TPoint.Zero;
  Caret := AWindow;
  Inc(Created);
end;

procedure TFakeCaret.DestroyCurrent;
begin
  Caret := 0;
  Inc(Destroyed);
end;

procedure Check(const ACondition: Boolean; const AScenario: string);
begin
  if not ACondition then
    raise Exception.Create('FAIL: ' + AScenario);
  Writeln('PASS: ', AScenario);
end;

procedure CheckPlace(AFocus: TFakeFocus; ACaret: TFakeCaret; AKeeper: TSystemCaretKeeper);
var
  Created, Moved: Integer;
begin
  AFocus.Value.Window := 30;
  ACaret.Focus := 30;
  AFocus.Value.Scale := 1.5;
  AFocus.Value.Cursor := TRectF.Create(10, 20, 11, 36);
  AKeeper.Update;
  Check((ACaret.Position = TPoint.Create(15, 30)) and (ACaret.Size = TSize.Create(1, 24)),
    'the caret takes the cursor place and line height in pixels');
  Created := ACaret.Created;
  Moved := ACaret.Moved;
  AKeeper.Update;
  Check((ACaret.Created = Created) and (ACaret.Moved = Moved), 'a still cursor costs no caret calls');
  AFocus.Value.Cursor.Offset(8, 0);
  AKeeper.Update;
  Check((ACaret.Position = TPoint.Create(27, 30)) and (ACaret.Created = Created),
    'a moved cursor moves the same caret');
  AFocus.Value.Cursor.Height := 32;
  AKeeper.Update;
  Check((ACaret.Size.cy = 48) and (ACaret.Position = TPoint.Create(27, 30)),
    'another line height makes a caret of that height in the same place');
  ACaret.Caret := 0;
  ACaret.Position := TPoint.Zero;
  AKeeper.Update;
  Check(ACaret.Position = TPoint.Create(27, 30), 'a caret made again returns to its place');
  AFocus.Value.Cursor := TRectF.Empty;
  AKeeper.Update;
  Check(ACaret.Size = TSize.Create(1, 1), 'an empty cursor still gives a caret of one pixel');
end;

procedure RunSystemCaretSmoke;
var
  Focus: TFakeFocus;
  Caret: TFakeCaret;
  FocusSource: ITextFocusSource;
  SystemCaret: ISystemCaret;
  Keeper: TSystemCaretKeeper;
begin
  Focus := TFakeFocus.Create;
  FocusSource := Focus;
  Caret := TFakeCaret.Create;
  SystemCaret := Caret;
  Keeper := TSystemCaretKeeper.Create(FocusSource, SystemCaret);
  try
    Keeper.Update;
    Check((Caret.Created = 0) and (Caret.Destroyed = 0), 'no caret without a focused field');
    Focus.Value.Window := 10;
    Focus.Value.IsText := True;
    Caret.Focus := 10;
    Keeper.Update;
    Keeper.Update;
    Check((Caret.Caret = 10) and (Caret.Created = 1), 'an editable field gets one caret');
    Focus.Value.IsPassword := True;
    Keeper.Update;
    Check(Caret.Caret = 0, 'a password field has no caret');
    Focus.Value.IsPassword := False;
    Focus.Value.IsReadOnly := True;
    Keeper.Update;
    Check(Caret.Caret = 0, 'a read-only field has no caret');
    Focus.Value.IsReadOnly := False;
    Keeper.Update;
    Focus.Value.IsText := False;
    Keeper.Update;
    Check((Caret.Caret = 0) and (Caret.Destroyed = 2), 'leaving the field removes the caret');
    Focus.Value.IsText := True;
    Caret.Focus := 0;
    Keeper.Update;
    Check(Caret.Caret = 0, 'a field of a window without the system focus has no caret');
    Caret.Focus := 10;
    Keeper.Update;
    Caret.Caret := 0;
    Keeper.Update;
    Check(Caret.Caret = 10, 'a caret lost with its window is made again');
    Focus.Value.Window := 20;
    Caret.Focus := 20;
    Keeper.Update;
    Check(Caret.Caret = 20, 'the caret follows the focus to another window');
    Caret.Focus := 99;
    Caret.Caret := 99;
    Keeper.Update;
    Check(Caret.Caret = 99, 'the caret of a native field is left alone');
    CheckPlace(Focus, Caret, Keeper);
  finally
    Keeper.Free;
  end;
  Writeln('System Caret Headless Tests Found: 15; Passed: 15');
end;

end.
