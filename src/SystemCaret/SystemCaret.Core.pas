unit SystemCaret.Core;

// FMX draws its own text cursor, so other programs cannot see that text is being typed.
// This module keeps an invisible system caret on the window while an editable field has the focus.
// It needs nothing but the RTL here and FMX in SystemCaret.Fmx: copy the folder to use it elsewhere.

interface

uses
  System.Types;

type
  TCaretWindow = NativeUInt;

  TTextFocus = record
    // The window whose control has the focus; 0 when there is none.
    Window: TCaretWindow;
    IsText, IsPassword, IsReadOnly: Boolean;
    // The drawn cursor in the units of the form, and pixels in one unit.
    Cursor: TRectF;
    Scale: Single;
    function NeedsCaret: Boolean;
    // The cursor in client pixels, at least one pixel in size.
    function CursorPixels: TRect;
  end;

  ITextFocusSource = interface
    ['{6E1B7C52-0B0D-4E0B-9C43-5B1C5C0A7D11}']
    function Current: TTextFocus;
  end;

  // The caret of the current thread: Windows keeps one for all its windows.
  ISystemCaret = interface
    ['{A3C0F0B4-7C0E-4C55-8B39-2F6C1E0B9D22}']
    function FocusWindow: TCaretWindow;
    function CaretWindow: TCaretWindow;
    procedure CreateHidden(AWindow: TCaretWindow; const ASize: TSize);
    procedure MoveTo(const APosition: TPoint);
    procedure DestroyCurrent;
  end;

  TSystemCaretKeeper = class
  private
    FFocus: ITextFocusSource;
    FCaret: ISystemCaret;
    FOwned: TCaretWindow;
    FBounds: TRect;
    procedure Place(AWindow: TCaretWindow; const ABounds: TRect);
    procedure Release;
  public
    constructor Create(const AFocus: ITextFocusSource; const ACaret: ISystemCaret);
    // Brings the caret in line with the focus. Cheap enough to call on every idle.
    procedure Update;
  end;

implementation

uses
  System.Math;

function TTextFocus.NeedsCaret: Boolean;
begin
  Result := (Window <> 0) and IsText and not IsPassword and not IsReadOnly;
end;

function TTextFocus.CursorPixels: TRect;
begin
  Result.Left := Round(Cursor.Left * Scale);
  Result.Top := Round(Cursor.Top * Scale);
  Result.Right := Max(Result.Left + 1, Round(Cursor.Right * Scale));
  Result.Bottom := Max(Result.Top + 1, Round(Cursor.Bottom * Scale));
end;

constructor TSystemCaretKeeper.Create(const AFocus: ITextFocusSource; const ACaret: ISystemCaret);
begin
  inherited Create;
  FFocus := AFocus;
  FCaret := ACaret;
end;

procedure TSystemCaretKeeper.Update;
var
  Focus: TTextFocus;
begin
  Focus := FFocus.Current;
  if not Focus.NeedsCaret or (Focus.Window <> FCaret.FocusWindow) then
    Release
  else
    Place(Focus.Window, Focus.CursorPixels);
end;

procedure TSystemCaretKeeper.Place(AWindow: TCaretWindow; const ABounds: TRect);
var
  Lost: Boolean;
begin
  // The real state is asked every time: a recreated window or a native field drops our caret.
  Lost := FCaret.CaretWindow <> AWindow;
  // Windows cannot resize a caret, only make another one.
  if Lost or (ABounds.Size <> FBounds.Size) then
  begin
    FCaret.CreateHidden(AWindow, ABounds.Size);
    FCaret.MoveTo(ABounds.TopLeft);
  end
  else if ABounds.TopLeft <> FBounds.TopLeft then
    FCaret.MoveTo(ABounds.TopLeft);
  FBounds := ABounds;
  FOwned := AWindow;
end;

procedure TSystemCaretKeeper.Release;
begin
  if FOwned = 0 then
    Exit;
  // A native field may have replaced our caret with its own.
  if FCaret.CaretWindow = FOwned then
    FCaret.DestroyCurrent;
  FOwned := 0;
end;

end.
