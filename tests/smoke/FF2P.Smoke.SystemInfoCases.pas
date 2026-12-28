unit FF2P.Smoke.SystemInfoCases;

interface

procedure RunSystemInfoSmoke;

implementation

uses
  System.Classes,
  System.SysUtils,
  System.DateUtils,
  System.IOUtils,
  System.JSON,
  FF2P.Core.SystemInfo,
  FF2P.Presentation.Language,
  FF2P.Presentation.SystemInfo,
  FF2P.Storage.LanguageIni,
  FF2P.Windows.SystemInfo;

type
  TStaticJsonSource = class(TInterfacedObject, ISystemInfoJsonSource)
  public
    Json: string;
    Failure: string;
    LoadCount: Integer;
    function LoadJson: string;
  end;

  TRecordingView = class(TInterfacedObject, ISystemInfoView)
  public
    ReportTitle: string;
    ReportText: string;
    Status: string;
    SuggestedName: string;
    SavedFileName: string;
    SavedText: string;
    AskResult: Boolean;
    SaveResult: Boolean;
    AskCount: Integer;
    SaveCount: Integer;
    CanSave: Boolean;
    procedure ShowReport(const ATitle, AReportText: string; const ACanSave: Boolean);
    procedure ShowStatus(const AMessage: string);
    function AskSaveFileName(const ASuggestedName: string; out AFileName: string): Boolean;
    function SaveTextFile(const AFileName, AText: string; out AError: string): Boolean;
  end;

procedure Check(const ACondition: Boolean; const AScenario: string);
begin
  if not ACondition then
    raise Exception.Create('FAIL: ' + AScenario);
  Writeln('PASS: ', AScenario);
end;

function TStaticJsonSource.LoadJson: string;
begin
  Inc(LoadCount);
  if Failure <> '' then
    raise Exception.Create(Failure);
  Result := Json;
end;

procedure TRecordingView.ShowReport(const ATitle, AReportText: string; const ACanSave: Boolean);
begin
  ReportTitle := ATitle;
  ReportText := AReportText;
  CanSave := ACanSave;
end;

procedure TRecordingView.ShowStatus(const AMessage: string);
begin
  Status := AMessage;
end;

function TRecordingView.AskSaveFileName(const ASuggestedName: string;
  out AFileName: string): Boolean;
begin
  Inc(AskCount);
  SuggestedName := ASuggestedName;
  AFileName := SavedFileName;
  Result := AskResult;
end;

function TRecordingView.SaveTextFile(const AFileName, AText: string;
  out AError: string): Boolean;
begin
  Inc(SaveCount);
  SavedFileName := AFileName;
  SavedText := AText;
  if SaveResult then
  begin
    AError := '';
    Result := True;
  end
  else
  begin
    AError := 'disk full';
    Result := False;
  end;
end;

function SampleJson: string;
var
  Lines: TStringList;
begin
  Lines := TStringList.Create;
  try
    Lines.Add('{');
    Lines.Add('  "ok": true,');
    Lines.Add('  "computerName": "TESTPC",');
    Lines.Add('  "computer": {"vendor": "Acme", "model": "PC-1", "chassis": "laptop"},');
    Lines.Add('  "os": {"name": "Windows 11 Pro", "version": "10.0.1", "marketingName": "24H2", "build": "26100", "kernel": "26100.1", "architecture": "x86_64", "bits": 64},');
    Lines.Add('  "cpus": [{"vendor": "TestCPU", "model": "Test CPU 9000", "physicalCores": 8, "logicalCores": 16, "maxFrequencyHz": 5000000000, "cacheL2Bytes": 2097152, "cacheL3Bytes": 33554432}],');
    Lines.Add('  "memory": {"totalBytes": 34359738368, "slots": 4, "maxCapacityBytes": 68719476736, "modules": [{"name": "DIMMA1", "vendor": "Kingston", "model": "KF-16", "type": "DDR5", "sizeBytes": 17179869184, "frequencyHz": 6000000000}]},');
    Lines.Add('  "mainboard": {"vendor": "Acme", "name": "Board X", "version": "1.0", "firmwareVendor": "AMI", "firmwareVersion": "1.2", "firmwareDate": "2025-01-02"},');
    Lines.Add('  "gpus": [{"vendor": "Vendor", "name": "Test GPU", "type": "discrete", "memoryBytes": 8589934592, "driverVersion": "32.0.1"}],');
    Lines.Add('  "disks": [{"vendor": "WD", "model": "TestDisk", "sizeBytes": 1099511627776, "bus": "NVMe", "mounts": ["C: (NTFS)"]}],');
    Lines.Add('  "network": [');
    Lines.Add('    {"name": "Ethernet", "description": "Test NIC", "isUp": true, "mac": "AA:BB:CC:DD:EE:FF", "ipv4": ["192.168.1.10"], "ipv6": []},');
    Lines.Add('    {"name": "Idle", "description": "Idle NIC", "isUp": false, "mac": "", "ipv4": [], "ipv6": []}');
    Lines.Add('  ],');
    Lines.Add('  "sound": [{"name": "Test Audio", "manufacturer": "Acme", "status": "OK"}],');
    Lines.Add('  "monitors": [{"name": "Test Monitor", "width": 2560, "height": 1440}],');
    Lines.Add('  "batteries": [{"vendor": "Acme", "model": "Battery", "technology": "Li-ion", "designCapacityWh": 60.0, "fullChargeCapacityWh": 58.0}]');
    Lines.Add('}');
    Result := Lines.Text;
  finally
    Lines.Free;
  end;
end;

function SectionIndex(const AReport: TSystemInfoReport; const ATitle: string): Integer;
var
  Index: Integer;
begin
  for Index := 0 to High(AReport.Sections) do
    if AReport.Sections[Index].Title = ATitle then
      Exit(Index);
  Result := -1;
end;

function FieldValue(const AReport: TSystemInfoReport; const ASection, AField: string;
  const AIndex: Integer = 0): string;
var
  S, F, Found: Integer;
begin
  Result := '';
  S := SectionIndex(AReport, ASection);
  if S < 0 then
    Exit;
  Found := 0;
  for F := 0 to High(AReport.Sections[S].Fields) do
    if AReport.Sections[S].Fields[F].Name = AField then
    begin
      if Found = AIndex then
        Exit(AReport.Sections[S].Fields[F].Value);
      Inc(Found);
    end;
end;

function FieldCount(const AReport: TSystemInfoReport; const ASection, AField: string): Integer;
var
  S, F: Integer;
begin
  Result := 0;
  S := SectionIndex(AReport, ASection);
  if S < 0 then
    Exit;
  for F := 0 to High(AReport.Sections[S].Fields) do
    if AReport.Sections[S].Fields[F].Name = AField then
      Inc(Result);
end;

function ContainsText(const AValue, ANeedle: string): Boolean;
begin
  Result := Pos(ANeedle, AValue) > 0;
end;

procedure RunSystemInfoSmoke;
var
  Builder: TSystemInfoReportBuilder;
  Report: TSystemInfoReport;
  Markdown, Plain, Text, FileName: string;
  Source: TStaticJsonSource;
  Source2: TStaticJsonSource;
  View: TRecordingView;
  View2: TRecordingView;
  Presenter: TSystemInfoPresenter;
  NowFunc: TFunc<TDateTime>;
  Russian: IUiLanguage;
  LanguageDir: string;
  Sample: string;
  Section: TSystemInfoSection;
  Raised: Boolean;
  Json: string;
  Bridge: TWindowsSystemInfoSource;
begin
  Sample := SampleJson;
  NowFunc := function: TDateTime
    begin
      Result := EncodeDateTime(2026, 12, 28, 9, 45, 0, 0);
    end;

  Builder := TSystemInfoReportBuilder.Create(nil, NowFunc());
  try
    Report := Builder.Build(Sample);
  finally
    Builder.Free;
  end;
  Check((Report.ComputerName = 'TESTPC') and (Length(Report.Sections) >= 10),
    'system info builder parses the bridge JSON and creates all summary sections');
  Check((FieldValue(Report, 'Computer', 'Manufacturer') = 'Acme') and
    (FieldValue(Report, 'Computer', 'Model') = 'PC-1') and
    (FieldValue(Report, 'Computer', 'Computer type') = 'laptop'),
    'system info builder fills computer vendor, model and chassis');
  Check((FieldValue(Report, 'Operating system', 'Edition') = 'Windows 11 Pro') and
    (FieldValue(Report, 'Operating system', 'Version') = '10.0.1 (24H2)') and
    (FieldValue(Report, 'Operating system', 'Build') = '26100') and
    (FieldValue(Report, 'Operating system', 'Architecture') = 'x86_64 (64-bit)'),
    'system info builder fills OS edition, version, build and architecture');
  Check((FieldValue(Report, 'Processor', 'Processor') = 'Test CPU 9000') and
    (FieldValue(Report, 'Processor', 'Cores / threads') = '8 / 16') and
    (FieldValue(Report, 'Processor', 'Max frequency') = '5.00 GHz') and
    (FieldValue(Report, 'Processor', 'Cache') =
      'L2 2 MiB ' + #$2022 + ' L3 32 MiB'),
    'system info builder fills processor model, cores, frequency and cache');
  Check((FieldValue(Report, 'Memory', 'Installed memory') = '32 GiB') and
    (FieldValue(Report, 'Memory', 'Slots used') = '1 / 4') and
    (FieldValue(Report, 'Memory', 'Max capacity') = '64 GiB') and
    (FieldValue(Report, 'Memory', 'Memory module') =
      '16 GiB ' + #$2022 + ' DDR5 ' + #$2022 + ' 6000 MT/s ' + #$2022 + ' Kingston KF-16 ' + #$2022 + ' DIMMA1'),
    'system info builder fills total memory, slots and installed modules');
  Check((FieldValue(Report, 'Motherboard and BIOS', 'Motherboard') = 'Acme Board X') and
    (FieldValue(Report, 'Motherboard and BIOS', 'Board revision') = '1.0') and
    (FieldValue(Report, 'Motherboard and BIOS', 'BIOS/UEFI') = 'AMI 1.2') and
    (FieldValue(Report, 'Motherboard and BIOS', 'Firmware date') = '02.01.2025'),
    'system info builder fills mainboard and firmware details');
  Check(FieldValue(Report, 'Graphics', 'Graphics adapter') =
      'Test GPU ' + #$2022 + ' 8 GiB ' + #$2022 + ' driver 32.0.1',
    'system info builder fills graphics adapter, memory and driver');
  Check(FieldValue(Report, 'Storage', 'Disk') =
      'WD TestDisk ' + #$2022 + ' 1 TiB ' + #$2022 + ' NVMe ' + #$2022 + ' C: (NTFS)',
    'system info builder fills disk model, size, bus and volumes');
  Check((FieldCount(Report, 'Network', 'Network adapter') = 1) and
    ContainsText(FieldValue(Report, 'Network', 'Network adapter'), 'Ethernet') and
    ContainsText(FieldValue(Report, 'Network', 'Network adapter'), '192.168.1.10') and
    ContainsText(FieldValue(Report, 'Network', 'Network adapter'), 'MAC AA:BB:CC:DD:EE:FF'),
    'system info builder lists the connected network adapter and hides idle ones');
  Check((FieldValue(Report, 'Sound', 'Sound device') = 'Test Audio') and
    (FieldValue(Report, 'Monitors', 'Monitor') =
      'Test Monitor ' + #$2022 + ' 2560 ' + #$00D7 + ' 1440') and
    (FieldValue(Report, 'Battery', 'Battery') =
      'Acme Battery ' + #$2022 + ' Li-ion ' + #$2022 + ' 58 Wh'),
    'system info builder fills sound, monitor and battery summaries');

  Markdown := FormatSystemInfoMarkdown(Report, nil);
  Check(ContainsText(Markdown, '# System information ' + #$2014 + ' TESTPC') and
    ContainsText(Markdown, '_Generated: 28.12.2026 09:45_') and
    ContainsText(Markdown, '## Computer') and
    ContainsText(Markdown, '- **Manufacturer:** Acme') and
    ContainsText(Markdown, '- **Memory module:** 16 GiB ' + #$2022 + ' DDR5') and
    ContainsText(Markdown, '## Storage'),
    'system info Markdown contains title, date, sections and bold field names');
  Plain := FormatSystemInfoText(Report, nil);
  Check(ContainsText(Plain, 'COMPUTER') and
    ContainsText(Plain, '  Manufacturer: Acme') and
    not ContainsText(Plain, '**Manufacturer**'),
    'system info plain text keeps section headings and aligned fields without Markdown');
  FileName := SystemInfoMarkdownFileName(Report);
  Check(FileName = 'system-info-20261228-094500.md',
    'system info Markdown filename contains the report timestamp');

  Section.Title := 'Escaping';
  SetLength(Section.Fields, 1);
  Section.Fields[0].Name := 'Syntax';
  Section.Fields[0].Value := 'A*B_C `x` [y]';
  Report.Sections := [Section];
  Markdown := FormatSystemInfoMarkdown(Report, nil);
  Check(ContainsText(Markdown, '- **Syntax:** A\*B\_C \`x\` \[y\]'),
    'system info Markdown escapes special characters in values');

  LanguageDir := TPath.Combine(ExtractFileDir(ParamStr(0)), '..\..\languages');
  Russian := LoadUiLanguage(LanguageDir, 'ru');
  Check(Russian.Text('sysinfo.section.computer', '') <> '',
    'system info Russian language keys are present');
  Builder := TSystemInfoReportBuilder.Create(Russian, NowFunc());
  try
    Report := Builder.Build(Sample);
  finally
    Builder.Free;
  end;
  Check((SectionIndex(Report, Russian.Text('sysinfo.section.computer', '')) >= 0) and
    (FieldValue(Report, Russian.Text('sysinfo.section.computer', ''),
      Russian.Text('sysinfo.field.manufacturer', '')) = 'Acme'),
    'system info builder localizes section and field labels');

  Source := TStaticJsonSource.Create;
  Source.Json := Sample;
  View := TRecordingView.Create;
  View.AskResult := True;
  View.SaveResult := True;
  View.SavedFileName := 'C:\temp\sysinfo-report';
  Presenter := TSystemInfoPresenter.Create(Source, View, nil, NowFunc);
  Presenter.Load;
  Check(Presenter.HasReport and View.CanSave and
    ContainsText(View.ReportText, 'COMPUTER') and
    ContainsText(View.ReportText, 'Test CPU 9000'),
    'system info presenter loads the report and shows a plain-text page');
  Presenter.SaveMarkdown;
  Check((View.AskCount = 1) and (View.SaveCount = 1) and
    (View.SuggestedName = 'system-info-20261228-094500.md') and
    (View.SavedFileName = 'C:\temp\sysinfo-report.md') and
    (View.SavedText = FormatSystemInfoMarkdown(Presenter.Report, nil)) and
    ContainsText(View.Status, 'Saved: C:\temp\sysinfo-report.md'),
    'system info Save MD suggests the timestamp name, adds .md and saves Markdown');
  View.AskResult := False;
  Presenter.SaveMarkdown;
  Check((View.AskCount = 2) and (View.SaveCount = 1),
    'system info Save MD does nothing when the save dialog is cancelled');
  View.AskResult := True;
  View.SaveResult := False;
  View.Status := '';
  Presenter.SaveMarkdown;
  Check((View.SaveCount = 2) and ContainsText(View.Status, 'Could not save: disk full'),
    'system info Save MD reports write errors in the dialog status');
  View.SaveResult := True;

  Source2 := TStaticJsonSource.Create;
  Source2.Failure := 'bridge unavailable';
  View2 := TRecordingView.Create;
  Presenter := TSystemInfoPresenter.Create(Source2, View2, nil, NowFunc);
  Presenter.Load;
  Check(not Presenter.HasReport and not View2.CanSave and
    ContainsText(View2.ReportText, 'Could not collect system information: bridge unavailable') and
    ContainsText(View2.Status, 'bridge unavailable'),
    'system info presenter reports bridge failures instead of crashing');

  Builder := TSystemInfoReportBuilder.Create(nil, NowFunc());
  try
    Raised := False;
    try
      Builder.Build('{"ok":true,"computerName":"EMPTY"}');
    except
      on Error: Exception do
        Raised := ContainsText(Error.Message, 'No system information');
    end;
    Check(Raised, 'system info builder rejects an empty system response');
  finally
    Builder.Free;
  end;

  if SystemInfoBridgePath <> '' then
  begin
    Bridge := TWindowsSystemInfoSource.Create;
    Json := Bridge.LoadJson;
    Builder := TSystemInfoReportBuilder.Create(nil, Now());
    try
      Report := Builder.Build(Json);
    finally
      Builder.Free;
    end;
    Check(ContainsText(Json, '"ok":true') and (Length(Report.Sections) >= 5) and
      (SectionIndex(Report, 'Processor') >= 0) and
      (SectionIndex(Report, 'Operating system') >= 0) and
      (FieldValue(Report, 'Processor', 'Processor') <> ''),
      'live system information bridge returns CPU, OS and other components');
  end
  else
    Writeln('SKIP: live system information bridge (FF2PSystemInfo.dll not found)');

  Writeln('PASS: system information tests completed');
end;

end.
