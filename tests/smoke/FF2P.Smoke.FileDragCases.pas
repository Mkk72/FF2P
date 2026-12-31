unit FF2P.Smoke.FileDragCases;

interface

procedure RunFileDragSmoke;

implementation

uses
  System.SysUtils,
  FF2P.Core.FilePorts,
  FF2P.Core.Operations,
  FF2P.Core.FileCommands,
  FF2P.Core.FileCommandContext,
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

type
  TShortcutPortFake = class(TInterfacedObject, IShortcutCreate)
  public
    Targets: TArray<string>;
    function CreateShortcut(const ATarget: TFileLocation; const ADestination: TFileLocation;
      const AName: string; const AContext: TOperationContext): TOperationOutcome;
  end;

function TShortcutPortFake.CreateShortcut(const ATarget: TFileLocation;
  const ADestination: TFileLocation; const AName: string;
  const AContext: TOperationContext): TOperationOutcome;
begin
  Targets := Targets + [ATarget.Path];
  if SameText(ATarget.Path, 'D:\Files\taken.txt') then
    Result := TOperationOutcome.Create(osFailed, 'taken')
  else
    Result := TOperationOutcome.Create(osSucceeded);
end;

function At(const APath: string): TFileLocation;
begin
  Result := Default(TFileLocation);
  Result.Path := APath;
end;

procedure CheckShortcuts;
var
  Port: TShortcutPortFake;
  Command: IOperation<TFileCommandContext, TNoOutput>;
  Output: TNoOutput;
  Outcome: TOperationOutcome;

  function Run(const ASources: TArray<TFileLocation>; const AName: string): TOperationOutcome;
  begin
    Port.Targets := nil;
    Result := Command.Execute(TFileCommandContext.Capture(At('D:\Files'), At('D:\Target'),
      ASources, AName, False), Default(TOperationContext), Output);
  end;

begin
  Port := TShortcutPortFake.Create;
  Command := TCreateShortcut.Create(Port);
  Outcome := Run([At('D:\Files\a.txt'), At('D:\Files\b.txt')], '');
  Check((Outcome.Status = osSucceeded) and (Length(Port.Targets) = 2) and
    (Port.Targets[1] = 'D:\Files\b.txt'), 'every dropped file gets its own shortcut');
  Outcome := Run([At('D:\Files\taken.txt'), At('D:\Files\b.txt')], '');
  Check((Outcome.Status = osFailed) and (Outcome.MessageText = 'taken') and
    (Length(Port.Targets) = 2), 'a taken name is reported and does not stop the others');
  Outcome := Run([At('D:\Files\a.txt'), At('D:\Files\b.txt')], 'one');
  Check((Outcome.Status = osFailed) and (Length(Port.Targets) = 0),
    'one name cannot serve several shortcuts');
  Outcome := Run(nil, '');
  Check((Outcome.Status = osFailed) and (Length(Port.Targets) = 0),
    'an empty selection creates no shortcut');
  Writeln('Shortcut Tests Found: 4; Passed: 4');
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
  CheckShortcuts;
  CheckNameRanges;
end;

end.
