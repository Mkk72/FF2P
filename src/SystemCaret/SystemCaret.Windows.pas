unit SystemCaret.Windows;

interface

uses
  SystemCaret.Core;

function CreateWindowsCaret: ISystemCaret;

implementation

uses
  System.Types,
  Winapi.Windows;

type
  TWindowsCaret = class(TInterfacedObject, ISystemCaret)
  public
    function FocusWindow: TCaretWindow;
    function CaretWindow: TCaretWindow;
    procedure CreateHidden(AWindow: TCaretWindow; const ASize: TSize);
    procedure MoveTo(const APosition: TPoint);
    procedure DestroyCurrent;
  end;

function CreateWindowsCaret: ISystemCaret;
begin
  Result := TWindowsCaret.Create;
end;

function TWindowsCaret.FocusWindow: TCaretWindow;
begin
  Result := GetFocus;
end;

function TWindowsCaret.CaretWindow: TCaretWindow;
var
  Info: TGUIThreadInfo;
begin
  Info := Default(TGUIThreadInfo);
  Info.cbSize := SizeOf(Info);
  if GetGUIThreadInfo(GetCurrentThreadId, Info) then
    Result := Info.hwndCaret
  else
    Result := 0;
end;

procedure TWindowsCaret.CreateHidden(AWindow: TCaretWindow; const ASize: TSize);
begin
  // No ShowCaret: FMX draws the visible cursor. A refusal is not an error, the next idle retries.
  CreateCaret(AWindow, 0, ASize.cx, ASize.cy);
end;

procedure TWindowsCaret.MoveTo(const APosition: TPoint);
begin
  SetCaretPos(APosition.X, APosition.Y);
end;

procedure TWindowsCaret.DestroyCurrent;
begin
  DestroyCaret;
end;

end.
