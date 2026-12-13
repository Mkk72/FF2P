unit FF2P.Smoke.DriveCases;

interface

procedure RunDriveSmoke;

implementation

uses
  System.SysUtils,
  FF2P.Presentation.Drives;

procedure Check(const ACondition: Boolean; const AMessage: string);
begin
  if not ACondition then
    raise Exception.Create('FAIL: ' + AMessage);
end;

procedure CheckDriveLabels;
begin
  Check(DriveTitle('C:\', False) = 'C:', 'drive root keeps only the letter and colon');
  Check(DriveTitle('D:\', True) = 'D: (net)', 'network drive adds the network marker');
  Check(DriveTitle('\\server\share\', False) = '\\server\share',
    'UNC root drops the trailing backslash');
  Check(DriveTitle('E:', False) = 'E:', 'a caption without a trailing backslash is unchanged');
  Check((DriveButtonWidth(40, 4, 2) = 52) and (DriveButtonWidth(0, 4, 2) = 12),
    'button width adds the label padding and control margin on both sides');
  Check(DriveButtonsSpan([52, 12, 40]) = 104, 'span sums individual dynamic widths');
  Writeln('Drive Label Tests Found: 6; Passed: 6');
end;

procedure RunDriveSmoke;
begin
  CheckDriveLabels;
end;

end.
