unit FF2P.Fmx.StartActivation;

interface

uses
  FMX.Forms;

// FMX ignores the activation of a window shown before Application.Run and takes the window for an
// inactive one, without a text cursor, until the user leaves it and comes back.
// Call right before Application.Run: the window is activated by the first pass of the message loop.
procedure ActivateWhenRunning(AForm: TCommonCustomForm);

implementation

uses
  System.Classes,
  Winapi.Windows,
  FMX.Platform.Win;

procedure ActivateWhenRunning(AForm: TCommonCustomForm);
begin
  TThread.ForceQueue(nil,
    procedure
    begin
      // The user may have gone to another window while the program was starting.
      if GetActiveWindow = FormToHWND(AForm) then
        AForm.Active := True;
    end);
end;

end.
