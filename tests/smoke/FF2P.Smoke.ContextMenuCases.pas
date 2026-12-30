unit FF2P.Smoke.ContextMenuCases;

interface

procedure RunContextMenuSmoke;

implementation

uses
  System.SysUtils,
  FF2P.Core.FilePorts,
  FF2P.Core.Operations,
  FF2P.Presentation.ContextMenu,
  FF2P.Windows.ShellContextMenu,
  FF2P.Windows.ShellSession;

procedure Check(ACondition: Boolean; const AScenario: string);
begin
  if not ACondition then
    raise Exception.Create('FAIL: ' + AScenario);
  Writeln('PASS: ', AScenario);
end;

function Entry(const AName, APath: string): TFileEntry;
begin
  Result := Default(TFileEntry);
  Result.Name := AName;
  Result.Location.ProviderId := 'local';
  Result.Location.Path := APath;
end;

function Location(const APath: string): TFileLocation;
begin
  Result.ProviderId := 'local';
  Result.Path := APath;
end;

procedure RunContextMenuSmoke;
var
  Selected: TArray<TFileEntry>;
  Current: TFileLocation;
  Targets: TContextMenuTargets;
  Detector: TRightHoldDetector;
  Settings: TShellSettings;
  Menu: ISystemContextMenu;
  Outcome: TOperationOutcome;
begin
  Current := Location('C:\work');
  Selected := nil;
  Targets := ResolveContextMenuTargets(Selected, Current, False);
  Check(Targets.Background and (Length(Targets.Locations) = 1) and
    (Targets.Locations[0].Path = 'C:\work'),
    'empty selection targets the current folder');

  Selected := [Entry('alpha.txt', 'C:\work\alpha.txt'), Entry('beta.txt', 'C:\work\beta.txt')];
  Targets := ResolveContextMenuTargets(Selected, Current, False);
  Check(not Targets.Background and (Length(Targets.Locations) = 2) and
    (Targets.Locations[0].Path = 'C:\work\alpha.txt') and
    (Targets.Locations[1].Path = 'C:\work\beta.txt'),
    'selected entries keep their order as item targets');

  Selected := [Entry('..', 'C:\')];
  Targets := ResolveContextMenuTargets(Selected, Current, False);
  Check(Targets.Background and (Length(Targets.Locations) = 1) and
    (Targets.Locations[0].Path = 'C:\work'),
    'parent entry is never an item target');

  Selected := [Entry('..', 'C:\'), Entry('alpha.txt', 'C:\work\alpha.txt')];
  Targets := ResolveContextMenuTargets(Selected, Current, False);
  Check(not Targets.Background and (Length(Targets.Locations) = 1) and
    (Targets.Locations[0].Path = 'C:\work\alpha.txt'),
    'parent entry is filtered from a mixed selection');

  Selected := [Entry('alpha.txt', 'C:\work\alpha.txt')];
  Targets := ResolveContextMenuTargets(Selected, Current, True);
  Check(Targets.Background and (Length(Targets.Locations) = 1) and
    (Targets.Locations[0].Path = 'C:\work'),
    'empty space forces the current folder even with a selection');

  Detector := TRightHoldDetector.Create(1000, 4);
  try
    Detector.Start(10, 10, 100);
    Check(not Detector.Release(1099), 'right hold shorter than the delay is ignored');
    Check(not Detector.Active, 'release resets the detector');

    Detector.Start(10, 10, 100);
    Check(not Detector.Due(1100), 'right hold at exactly the delay is not due');
    Check(not Detector.Release(1100), 'right hold at exactly the delay is ignored');
    Check(not Detector.Active, 'exact delay release resets the detector');

    Detector.Start(10, 10, 100);
    Check(Detector.Due(1101) and Detector.Reached, 'right hold longer than the delay becomes due once');
    Check(not Detector.Due(1200), 'due is reported only once');
    Check(Detector.Release(1300), 'release accepts a held right button');
    Check(not Detector.Active and not Detector.Reached, 'accepted release resets the detector');
    Check(not Detector.Release(1400), 'second release is not accepted');

    Detector.Start(10, 10, 100);
    Detector.Move(14, 10);
    Check(Detector.Active and Detector.Due(1101), 'movement within tolerance keeps the hold');
    Detector.Move(16, 10);
    Check(Detector.Active and Detector.Release(1102), 'movement after becoming due still accepts release');

    Detector.Start(10, 10, 100);
    Detector.Move(15, 10);
    Check(not Detector.Active and not Detector.Due(1101) and not Detector.Release(1200),
      'movement beyond tolerance cancels the hold');

    Detector.Start(10, 10, 100);
    Detector.Cancel;
    Check(not Detector.Active and not Detector.Due(1101) and not Detector.Release(1200),
      'cancelled hold never opens the menu');
  finally
    Detector.Free;
  end;

  Settings := Default(TShellSettings);
  Settings.UiMode := suHeadless;
  Menu := TWindowsShellContextMenu.Create(Settings);
  try
    Selected := [Entry('alpha.txt', 'C:\work\alpha.txt')];
    Outcome := Menu.Show([Selected[0].Location], False, 0, 0);
    Check(Outcome.Status = osUnavailable, 'system context menu refuses to open without a window');
  finally
    Menu := nil;
  end;

  Settings := Default(TShellSettings);
  Settings.UiMode := suInteractive;
  Settings.OwnerWindow := 0;
  Menu := TWindowsShellContextMenu.Create(Settings);
  try
    Selected := [Entry('alpha.txt', 'C:\work\alpha.txt')];
    Outcome := Menu.Show(nil, False, 0, 0);
    Check(Outcome.Status = osUnavailable, 'system context menu requires targets');
    Outcome := Menu.Show([Selected[0].Location], False, 0, 0);
    Check(Outcome.Status = osUnavailable, 'system context menu requires an owner window');
    Check(ShellCommandOutcome(0).Status = osSucceeded, 'an executed menu command succeeds');
    Outcome := ShellCommandOutcome(HRESULT($80070005));
    Check((Outcome.Status = osFailed) and Outcome.MessageText.Contains('0x80070005'),
      'a failed menu command reports its code instead of asking for another menu');
    Check(ShellCommandOutcome(HRESULT($800704C7)).Status = osCancelled,
      'a command cancelled by the user is not an error');
  finally
    Menu := nil;
  end;

  Writeln('Context Menu Tests Found: 25; Passed: 25');
end;

end.
