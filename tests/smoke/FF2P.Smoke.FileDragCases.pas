unit FF2P.Smoke.FileDragCases;

interface

procedure RunFileDragSmoke;

implementation

uses
  System.SysUtils,
  FF2P.Core.FilePorts,
  FF2P.Presentation.FileDrag,
  FF2P.Presentation.NameEdit;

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

procedure CheckNameRange(const AText: string; AKind: TNameEditKind; const AExpected, AMessage: string);
var
  Range: TNameRange;
begin
  Range := NameEditRange(AText, AKind);
  Check(Copy(AText, Range.Start + 1, Range.Length) = AExpected, AMessage);
end;

procedure CheckNameRanges;
begin
  CheckNameRange('D:\Target\report.txt', nekFile, 'report', 'a copy target selects the name without its folder and type');
  CheckNameRange('archive.tar.gz', nekFile, 'archive.tar', 'only the last extension is kept');
  CheckNameRange('D:\Target\.gitignore', nekFile, '.gitignore', 'a name made of an extension is selected whole');
  CheckNameRange('D:\Target\', nekFile, 'D:\Target\', 'a path without a name is selected whole');
  CheckNameRange('D:\my.folder', nekWhole, 'D:\my.folder', 'a folder target is selected whole');
  CheckNameRange('D:\Target\my.folder', nekFolder, 'my.folder', 'a folder name keeps its dots in the selection');
  Check((OperationNameKind('', 2) = nekWhole) and (OperationNameKind('a.txt', 0) = nekFile) and
    (OperationNameKind('my.folder', 1) = nekFolder), 'the selection follows what is being copied');
  CheckNameRange('', nekFile, '', 'an empty edit has an empty selection');
  Writeln('Name Edit Tests Found: 8; Passed: 8');
end;

procedure RunFileDragSmoke;
begin
  CheckFileDragRules;
  CheckNameRanges;
end;

end.
