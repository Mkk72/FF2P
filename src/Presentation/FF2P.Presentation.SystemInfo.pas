unit FF2P.Presentation.SystemInfo;

interface

uses
  System.Classes,
  System.SysUtils,
  System.StrUtils,
  System.JSON,
  FF2P.Core.SystemInfo,
  FF2P.Presentation.Language;

type
  ISystemInfoView = interface
    ['{78B1D63F-3C7A-4DBB-9A4C-3F0C1E4E7D11}']
    procedure ShowReport(const ATitle, AReportText: string; const ACanSave: Boolean);
    procedure ShowStatus(const AMessage: string);
    function AskSaveFileName(const ASuggestedName: string; out AFileName: string): Boolean;
    function SaveTextFile(const AFileName, AText: string; out AError: string): Boolean;
  end;

  TSystemInfoReportBuilder = class
  private
    FLanguage: IUiLanguage;
    FGeneratedAt: TDateTime;
    function L(const AKey, AFallback: string): string;
  public
    constructor Create(const ALanguage: IUiLanguage; const AGeneratedAt: TDateTime);
    function Build(const AJson: string): TSystemInfoReport;
  end;

  TSystemInfoPresenter = class
  private
    FSource: ISystemInfoJsonSource;
    FView: ISystemInfoView;
    FLanguage: IUiLanguage;
    FNow: TFunc<TDateTime>;
    FReport: TSystemInfoReport;
    FHasReport: Boolean;
    function TextFunc: TSystemInfoText;
  public
    constructor Create(const ASource: ISystemInfoJsonSource; const AView: ISystemInfoView;
      const ALanguage: IUiLanguage = nil; const ANow: TFunc<TDateTime> = nil);
    procedure Load;
    procedure SaveMarkdown;
    property HasReport: Boolean read FHasReport;
    property Report: TSystemInfoReport read FReport;
  end;

implementation

function InvFormat(const AFormat: string; const AValue: Extended): string;
begin
  Result := FormatFloat(AFormat, AValue, TFormatSettings.Invariant);
end;

function FormatBytes(const ABytes: Int64): string;
var
  Value: Extended;
  UnitName: string;
begin
  Result := '';
  if ABytes <= 0 then
    Exit;
  if ABytes >= Int64(1) shl 40 then
  begin
    Value := ABytes / (Int64(1) shl 40);
    UnitName := 'TiB';
  end
  else if ABytes >= Int64(1) shl 30 then
  begin
    Value := ABytes / (Int64(1) shl 30);
    UnitName := 'GiB';
  end
  else if ABytes >= Int64(1) shl 20 then
  begin
    Value := ABytes / (Int64(1) shl 20);
    UnitName := 'MiB';
  end
  else
  begin
    Value := ABytes / 1024;
    UnitName := 'KiB';
  end;
  Result := InvFormat('0.##', Value) + ' ' + UnitName;
end;

function FormatFrequency(const AHertz: Int64): string;
begin
  if AHertz <= 0 then
    Exit('');
  if AHertz >= 1000000000 then
    Result := InvFormat('0.00', AHertz / 1000000000) + ' GHz'
  else
    Result := InvFormat('0', AHertz / 1000000) + ' MHz';
end;

function FormatWmiDate(const AValue: string): string;
begin
  Result := AValue;
  if (Length(AValue) = 10) and (AValue[5] = '-') and (AValue[8] = '-') then
    Result := Copy(AValue, 9, 2) + '.' + Copy(AValue, 6, 2) + '.' + Copy(AValue, 1, 4);
end;

function ModelName(const AVendor, AModel: string): string;
begin
  if AVendor = '' then
    Exit(AModel);
  if AModel = '' then
    Exit(AVendor);
  if Pos(LowerCase(AVendor), LowerCase(AModel)) > 0 then
    Result := AModel
  else
    Result := AVendor + ' ' + AModel;
end;

function JoinParts(const AParts: array of string): string;
var
  Part: string;
begin
  Result := '';
  for Part in AParts do
    if Part.Trim <> '' then
    begin
      if Result <> '' then
        Result := Result + ' ' + #$2022 + ' ';
      Result := Result + Part.Trim;
    end;
end;

function JsonValue(const AObject: TJSONObject; const AName: string): TJSONValue;
begin
  Result := nil;
  if Assigned(AObject) then
    Result := AObject.Values[AName];
end;

function JsonObject(const AObject: TJSONObject; const AName: string): TJSONObject;
var
  Value: TJSONValue;
begin
  Result := nil;
  Value := JsonValue(AObject, AName);
  if Value is TJSONObject then
    Result := TJSONObject(Value);
end;

function JsonArray(const AObject: TJSONObject; const AName: string): TJSONArray;
var
  Value: TJSONValue;
begin
  Result := nil;
  Value := JsonValue(AObject, AName);
  if Value is TJSONArray then
    Result := TJSONArray(Value);
end;

function JsonString(const AObject: TJSONObject; const AName: string;
  const ADefault: string = ''): string;
var
  Value: TJSONValue;
begin
  Result := ADefault;
  Value := JsonValue(AObject, AName);
  if Value is TJSONString then
    Result := TJSONString(Value).Value
  else if Value is TJSONNumber then
    Result := Value.Value;
end;

function JsonInt(const AObject: TJSONObject; const AName: string): Int64;
var
  Value: TJSONValue;
begin
  Result := 0;
  Value := JsonValue(AObject, AName);
  if Value is TJSONNumber then
    Result := Trunc(TJSONNumber(Value).AsDouble);
end;

function JsonBool(const AObject: TJSONObject; const AName: string; const ADefault: Boolean): Boolean;
var
  Value: TJSONValue;
begin
  Result := ADefault;
  Value := JsonValue(AObject, AName);
  if Value is TJSONTrue then
    Result := True
  else if Value is TJSONFalse then
    Result := False;
end;

function JsonStrings(const AObject: TJSONObject; const AName: string): TArray<string>;
var
  Value: TJSONValue;
  Items: TJSONArray;
  Index: Integer;
begin
  Result := nil;
  Value := JsonValue(AObject, AName);
  if not (Value is TJSONArray) then
    Exit;
  Items := TJSONArray(Value);
  for Index := 0 to Items.Count - 1 do
    if Items.Items[Index] is TJSONString then
    begin
      SetLength(Result, Length(Result) + 1);
      Result[High(Result)] := TJSONString(Items.Items[Index]).Value;
    end;
end;

function JoinStrings(const AItems: TArray<string>; const ASeparator: string): string;
var
  Item: string;
begin
  Result := '';
  for Item in AItems do
    if Item <> '' then
    begin
      if Result <> '' then
        Result := Result + ASeparator;
      Result := Result + Item;
    end;
end;

function HasRoutableIPv4(const AValues: TArray<string>): Boolean;
var
  Value: string;
begin
  Result := False;
  for Value in AValues do
    if (Value <> '') and (Copy(Value, 1, 8) <> '169.254.') and (Copy(Value, 1, 4) <> '127.') then
      Exit(True);
end;

{ TSystemInfoReportBuilder }

constructor TSystemInfoReportBuilder.Create(const ALanguage: IUiLanguage;
  const AGeneratedAt: TDateTime);
begin
  inherited Create;
  FLanguage := ALanguage;
  FGeneratedAt := AGeneratedAt;
end;

function TSystemInfoReportBuilder.L(const AKey, AFallback: string): string;
begin
  Result := UiText(FLanguage, AKey, AFallback);
  if Result = '' then
    Result := AFallback;
end;

function TSystemInfoReportBuilder.Build(const AJson: string): TSystemInfoReport;
var
  RootValue: TJSONValue;
  Root, Device, Item: TJSONObject;
  Arr: TJSONArray;
  Section: TSystemInfoSection;
  Index: Integer;
  Text, Model, Arch, Version, Marketing, Chassis, ChassisKey, Parts, Cache, Line: string;
  Count, Slots, Bits: Integer;
  Hz, Bytes: Int64;
  Preferred, Up, All, Chosen: TStringList;
  IPv4: TArray<string>;
  MonitorW, MonitorH, Full, Design: Int64;
  PartsList: TArray<string>;

  procedure ResetSection;
  begin
    Section.Title := '';
    SetLength(Section.Fields, 0);
  end;

  procedure Add(const AKey, AFallback, AValue: string);
  begin
    if AValue.Trim = '' then
      Exit;
    SetLength(Section.Fields, Length(Section.Fields) + 1);
    Section.Fields[High(Section.Fields)].Name := L(AKey, AFallback);
    Section.Fields[High(Section.Fields)].Value := AValue.Trim;
  end;

  procedure Finish(const AKey, AFallback: string);
  begin
    if Length(Section.Fields) = 0 then
      Exit;
    Section.Title := L(AKey, AFallback);
    SetLength(Result.Sections, Length(Result.Sections) + 1);
    Result.Sections[High(Result.Sections)] := Section;
    ResetSection;
  end;

  function HasIP(const ANic: TJSONObject): Boolean;
  begin
    Result := HasRoutableIPv4(JsonStrings(ANic, 'ipv4'));
  end;

  function NetworkLine(const ANic: TJSONObject): string;
  var
    IP, Description: string;
  begin
    Description := JsonString(ANic, 'description');
    if Description = JsonString(ANic, 'name') then
      Description := '';
    IP := JoinStrings(JsonStrings(ANic, 'ipv4'), ', ');
    Result := JoinParts([JsonString(ANic, 'name'), Description, IP,
      IfThen(JsonString(ANic, 'mac') <> '', 'MAC ' + JsonString(ANic, 'mac'), '')]);
  end;

begin
  Result := Default(TSystemInfoReport);
  Result.GeneratedAt := FGeneratedAt;
  ResetSection;
  RootValue := TJSONObject.ParseJSONValue(AJson);
  if not Assigned(RootValue) then
    raise EConvertError.Create('Empty response from the system information library');
  try
    if not (RootValue is TJSONObject) then
      raise EConvertError.Create('Invalid JSON from the system information library');
    Root := TJSONObject(RootValue);
    if not JsonBool(Root, 'ok', True) then
      raise Exception.Create(JsonString(Root, 'error', 'System information library failed'));
    Result.ComputerName := JsonString(Root, 'computerName');

    // Computer
    Device := JsonObject(Root, 'computer');
    Add('sysinfo.field.manufacturer', 'Manufacturer', JsonString(Device, 'vendor'));
    Add('sysinfo.field.model', 'Model', JsonString(Device, 'model'));
    Chassis := JsonString(Device, 'chassis');
    if (Chassis <> '') and (Chassis <> 'unknown') then
    begin
      if Chassis = 'all-in-one' then
        ChassisKey := 'allinone'
      else if Chassis = 'mini PC' then
        ChassisKey := 'minipc'
      else
        ChassisKey := Chassis;
      Add('sysinfo.field.chassis', 'Computer type', L('sysinfo.chassis.' + ChassisKey, Chassis));
    end;
    Finish('sysinfo.section.computer', 'Computer');

    // Operating system
    Device := JsonObject(Root, 'os');
    Add('sysinfo.field.os_name', 'Edition', JsonString(Device, 'name'));
    Version := JsonString(Device, 'version');
    Marketing := JsonString(Device, 'marketingName');
    if Marketing <> '' then
      if Version <> '' then
        Version := Version + ' (' + Marketing + ')'
      else
        Version := Marketing;
    Add('sysinfo.field.os_version', 'Version', Version);
    Add('sysinfo.field.os_build', 'Build', JsonString(Device, 'build'));
    Arch := JsonString(Device, 'architecture');
    Bits := JsonInt(Device, 'bits');
    if (Arch <> '') and (Bits > 0) then
      Arch := Arch + ' (' + IntToStr(Bits) + '-bit)';
    Add('sysinfo.field.os_arch', 'Architecture', Arch);
    Finish('sysinfo.section.os', 'Operating system');

    // Processors
    Arr := JsonArray(Root, 'cpus');
    if Assigned(Arr) then
      for Index := 0 to Arr.Count - 1 do
        if Arr.Items[Index] is TJSONObject then
        begin
          Device := TJSONObject(Arr.Items[Index]);
          Model := JsonString(Device, 'model');
          if Model = '' then
            Model := JsonString(Device, 'vendor');
          Add('sysinfo.field.processor', 'Processor', Model);
          Count := Integer(JsonInt(Device, 'physicalCores'));
          Slots := Integer(JsonInt(Device, 'logicalCores'));
          if (Count > 0) or (Slots > 0) then
            Add('sysinfo.field.cores_threads', 'Cores / threads', Format('%d / %d', [Count, Slots]));
          Hz := JsonInt(Device, 'maxFrequencyHz');
          if Hz > 0 then
            Add('sysinfo.field.frequency', 'Max frequency', FormatFrequency(Hz));
          Parts := '';
          Bytes := JsonInt(Device, 'cacheL2Bytes');
          if Bytes > 0 then
            Parts := 'L2 ' + FormatBytes(Bytes);
          Bytes := JsonInt(Device, 'cacheL3Bytes');
          if Bytes > 0 then
            Parts := JoinParts([Parts, 'L3 ' + FormatBytes(Bytes)]);
          Add('sysinfo.field.cache', 'Cache', Parts);
        end;
    Finish('sysinfo.section.cpu', 'Processor');

    // Memory
    Device := JsonObject(Root, 'memory');
    Bytes := JsonInt(Device, 'totalBytes');
    Add('sysinfo.field.memory_total', 'Installed memory', FormatBytes(Bytes));
    Arr := JsonArray(Device, 'modules');
    Count := 0;
    if Assigned(Arr) then
      Count := Arr.Count;
    Slots := Integer(JsonInt(Device, 'slots'));
    if (Slots > 0) and (Count > 0) then
      Add('sysinfo.field.memory_slots', 'Slots used', Format('%d / %d', [Count, Slots]));
    Bytes := JsonInt(Device, 'maxCapacityBytes');
    Add('sysinfo.field.memory_max', 'Max capacity', FormatBytes(Bytes));
    if Assigned(Arr) then
      for Index := 0 to Arr.Count - 1 do
        if Arr.Items[Index] is TJSONObject then
        begin
          Item := TJSONObject(Arr.Items[Index]);
          PartsList := nil;
          Bytes := JsonInt(Item, 'sizeBytes');
          if Bytes > 0 then
            PartsList := PartsList + [FormatBytes(Bytes)];
          Text := JsonString(Item, 'type');
          if Text <> '' then
            PartsList := PartsList + [Text];
          Hz := JsonInt(Item, 'frequencyHz');
          if Hz > 0 then
            PartsList := PartsList + [Format('%d MT/s', [Round(Hz / 1000000)])];
          Text := ModelName(JsonString(Item, 'vendor'), JsonString(Item, 'model'));
          if Text <> '' then
            PartsList := PartsList + [Text];
          Text := JsonString(Item, 'name');
          if Text <> '' then
            PartsList := PartsList + [Text];
          Add('sysinfo.field.memory_module', 'Memory module', JoinParts(PartsList));
        end;
    Finish('sysinfo.section.memory', 'Memory');

    // Mainboard and firmware
    Device := JsonObject(Root, 'mainboard');
    Add('sysinfo.field.board', 'Motherboard',
      ModelName(JsonString(Device, 'vendor'), JsonString(Device, 'name')));
    Add('sysinfo.field.board_version', 'Board revision', JsonString(Device, 'version'));
    Add('sysinfo.field.firmware', 'BIOS/UEFI',
      ModelName(JsonString(Device, 'firmwareVendor'), JsonString(Device, 'firmwareVersion')));
    Add('sysinfo.field.firmware_date', 'Firmware date',
      FormatWmiDate(JsonString(Device, 'firmwareDate')));
    Finish('sysinfo.section.board', 'Motherboard and BIOS');

    // Graphics
    Arr := JsonArray(Root, 'gpus');
    if Assigned(Arr) then
      for Index := 0 to Arr.Count - 1 do
        if Arr.Items[Index] is TJSONObject then
        begin
          Device := TJSONObject(Arr.Items[Index]);
          PartsList := nil;
          Text := JsonString(Device, 'name');
          if Text = '' then
            Text := JsonString(Device, 'vendor');
          if Text <> '' then
            PartsList := PartsList + [Text];
          Bytes := JsonInt(Device, 'memoryBytes');
          if Bytes > 0 then
            PartsList := PartsList + [FormatBytes(Bytes)];
          Text := JsonString(Device, 'driverVersion');
          if Text <> '' then
            PartsList := PartsList + [L('sysinfo.driver', 'driver') + ' ' + Text];
          Add('sysinfo.field.video', 'Graphics adapter', JoinParts(PartsList));
        end;
    Finish('sysinfo.section.video', 'Graphics');

    // Physical disks and volumes
    Arr := JsonArray(Root, 'disks');
    if Assigned(Arr) then
      for Index := 0 to Arr.Count - 1 do
        if Arr.Items[Index] is TJSONObject then
        begin
          Device := TJSONObject(Arr.Items[Index]);
          PartsList := nil;
          Text := ModelName(JsonString(Device, 'vendor'), JsonString(Device, 'model'));
          if Text <> '' then
            PartsList := PartsList + [Text];
          Bytes := JsonInt(Device, 'sizeBytes');
          if Bytes > 0 then
            PartsList := PartsList + [FormatBytes(Bytes)];
          Text := JsonString(Device, 'bus');
          if (Text <> '') and (Text <> 'unknown') then
            PartsList := PartsList + [Text];
          Text := JoinStrings(JsonStrings(Device, 'mounts'), ', ');
          if Text <> '' then
            PartsList := PartsList + [Text];
          Add('sysinfo.field.disk', 'Disk', JoinParts(PartsList));
        end;
    Finish('sysinfo.section.storage', 'Storage');

    // Network adapters: prefer connected adapters with a routable IPv4 address.
    Preferred := TStringList.Create;
    Up := TStringList.Create;
    All := TStringList.Create;
    try
      Arr := JsonArray(Root, 'network');
      if Assigned(Arr) then
        for Index := 0 to Arr.Count - 1 do
          if Arr.Items[Index] is TJSONObject then
          begin
            Device := TJSONObject(Arr.Items[Index]);
            Line := NetworkLine(Device);
            if Line = '' then
              Continue;
            All.Add(Line);
            if JsonBool(Device, 'isUp', False) then
            begin
              Up.Add(Line);
              if HasIP(Device) then
                Preferred.Add(Line);
            end;
          end;
      Chosen := Preferred;
      if Chosen.Count = 0 then
        Chosen := Up;
      if Chosen.Count = 0 then
        Chosen := All;
      for Index := 0 to Chosen.Count - 1 do
        Add('sysinfo.field.network', 'Network adapter', Chosen[Index]);
      Finish('sysinfo.section.network', 'Network');
    finally
      Preferred.Free;
      Up.Free;
      All.Free;
    end;

    // Sound devices
    Arr := JsonArray(Root, 'sound');
    if Assigned(Arr) then
      for Index := 0 to Arr.Count - 1 do
        if Arr.Items[Index] is TJSONObject then
        begin
          Device := TJSONObject(Arr.Items[Index]);
          Add('sysinfo.field.sound', 'Sound device', JsonString(Device, 'name'));
        end;
    Finish('sysinfo.section.sound', 'Sound');

    // Monitors
    Arr := JsonArray(Root, 'monitors');
    if Assigned(Arr) then
      for Index := 0 to Arr.Count - 1 do
        if Arr.Items[Index] is TJSONObject then
        begin
          Device := TJSONObject(Arr.Items[Index]);
          PartsList := nil;
          Text := JsonString(Device, 'name');
          if Text <> '' then
            PartsList := PartsList + [Text];
          MonitorW := JsonInt(Device, 'width');
          MonitorH := JsonInt(Device, 'height');
          if (MonitorW > 0) and (MonitorH > 0) then
            PartsList := PartsList + [Format('%d ' + #$00D7 + ' %d', [MonitorW, MonitorH])];
          Add('sysinfo.field.monitor', 'Monitor', JoinParts(PartsList));
        end;
    Finish('sysinfo.section.monitors', 'Monitors');

    // Batteries
    Arr := JsonArray(Root, 'batteries');
    if Assigned(Arr) then
      for Index := 0 to Arr.Count - 1 do
        if Arr.Items[Index] is TJSONObject then
        begin
          Device := TJSONObject(Arr.Items[Index]);
          PartsList := nil;
          Text := ModelName(JsonString(Device, 'vendor'), JsonString(Device, 'model'));
          if Text <> '' then
            PartsList := PartsList + [Text];
          Text := JsonString(Device, 'technology');
          if Text <> '' then
            PartsList := PartsList + [Text];
          Full := JsonInt(Device, 'fullChargeCapacityWh');
          Design := JsonInt(Device, 'designCapacityWh');
          if Full > 0 then
            PartsList := PartsList + [IntToStr(Full) + ' Wh']
          else if Design > 0 then
            PartsList := PartsList + [IntToStr(Design) + ' Wh'];
          Add('sysinfo.field.battery', 'Battery', JoinParts(PartsList));
        end;
    Finish('sysinfo.section.battery', 'Battery');

    if Length(Result.Sections) = 0 then
      raise Exception.Create('No system information was returned');
  finally
    RootValue.Free;
  end;
end;

{ TSystemInfoPresenter }

constructor TSystemInfoPresenter.Create(const ASource: ISystemInfoJsonSource;
  const AView: ISystemInfoView; const ALanguage: IUiLanguage; const ANow: TFunc<TDateTime>);
begin
  inherited Create;
  FSource := ASource;
  FView := AView;
  FLanguage := ALanguage;
  FNow := ANow;
  if not Assigned(FNow) then
    FNow := Now;
end;

function TSystemInfoPresenter.TextFunc: TSystemInfoText;
begin
  Result :=
    function(const AKey, AFallback: string): string
    begin
      Result := UiText(FLanguage, AKey, AFallback);
    end;
end;

procedure TSystemInfoPresenter.Load;
var
  Json, Title, Message: string;
  Builder: TSystemInfoReportBuilder;
begin
  FHasReport := False;
  Title := UiText(FLanguage, 'sysinfo.title', 'System information');
  try
    Json := FSource.LoadJson;
    Builder := TSystemInfoReportBuilder.Create(FLanguage, FNow());
    try
      FReport := Builder.Build(Json);
    finally
      Builder.Free;
    end;
    FHasReport := True;
    FView.ShowReport(Title, FormatSystemInfoText(FReport, TextFunc()), True);
  except
    on Error: Exception do
    begin
      Message := Format(UiText(FLanguage, 'sysinfo.collect_failed',
        'Could not collect system information: %s'), [Error.Message]);
      FView.ShowReport(Title, Message, False);
      FView.ShowStatus(Message);
    end;
  end;
end;

procedure TSystemInfoPresenter.SaveMarkdown;
var
  FileName, Error, Text, Message: string;
begin
  if not FHasReport then
    Exit;
  if not FView.AskSaveFileName(SystemInfoMarkdownFileName(FReport), FileName) then
    Exit;
  if FileName = '' then
    Exit;
  if ExtractFileExt(FileName) = '' then
    FileName := FileName + '.md';
  Text := FormatSystemInfoMarkdown(FReport, TextFunc());
  if FView.SaveTextFile(FileName, Text, Error) then
  begin
    Message := Format(UiText(FLanguage, 'sysinfo.saved', 'Saved: %s'), [FileName]);
    FView.ShowStatus(Message);
  end
  else
  begin
    Message := Format(UiText(FLanguage, 'sysinfo.save_failed', 'Could not save: %s'), [Error]);
    FView.ShowStatus(Message);
  end;
end;

end.
