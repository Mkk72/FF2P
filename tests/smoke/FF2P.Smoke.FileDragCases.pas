unit FF2P.Smoke.FileDragCases;

interface

procedure RunFileDragSmoke;

implementation

uses
  System.SysUtils,
  FF2P.Core.FilePorts,
  FF2P.Presentation.FileDrag;

procedure Check(const ACondition: Boolean; const AMessage: string);
begin
  if not ACondition then
    raise Exception.Create('FAIL: ' + AMessage);
end;

procedure CheckFileDragRules;
var
  Sources: TArray<TFileLocation>;
  Source, Destination: TFileLocation;
begin
  Check(DragKindFromModifiers(True, False, fdkMove) = fdkCopy, 'Ctrl forces copy');
  Check(DragKindFromModifiers(False, True, fdkCopy) = fdkMove, 'Shift forces move');
  Check(DragKindFromModifiers(False, False, fdkCopy) = fdkCopy, 'the default is kept without modifiers');
  Source := Default(TFileLocation);
  Source.Path := 'D:\Files';
  Destination := Default(TFileLocation);
  Destination.Path := 'D:\Files';
  Check(not CanDropInto([Source], Destination), 'cannot drop a folder into itself');
  Destination.Path := 'D:\Target';
  Check(CanDropInto([Source], Destination), 'a different folder accepts the drop');
  Destination.Path := '';
  Check(not CanDropInto([Source], Destination), 'an empty destination is rejected');
  Sources := nil;
  Check(not CanDropInto(Sources, Destination), 'an empty selection is rejected');
  Writeln('File Drag Tests Found: 7; Passed: 7');
end;

procedure RunFileDragSmoke;
begin
  CheckFileDragRules;
end;

end.
