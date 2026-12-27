unit FF2P.Storage.SettingsIni;

interface

uses
  System.IniFiles,
  FF2P.Presentation.FilePanel,
  FF2P.Presentation.Bookmarks,
  FF2P.Presentation.FileView,
  FF2P.Presentation.Fonts,
  FF2P.Presentation.SplitRatio,
  FF2P.Presentation.ExternalPrograms,
  FF2P.Presentation.PathHistory,
  FF2P.Presentation.Search,
  FF2P.Presentation.CommandLine,
  FF2P.Presentation.Workspace,
  FF2P.Presentation.FolderTabs,
  FF2P.Presentation.Settings,
  FF2P.Core.Archives;

type
  TSearchHistoryIni = class(TInterfacedObject, ISearchHistoryStore)
  private
    FFileName: string;
  public
    constructor Create(const AFileName: string);
    function Values(AField: TSearchHistoryField): TArray<string>;
    procedure Remember(const AValues: TSearchHistoryValues);
  end;

  TCommandLineHistoryIni = class(TInterfacedObject, ICommandLineHistory)
  private
    FFileName: string;
  public
    constructor Create(const AFileName: string);
    function Values: TArray<string>;
    procedure Remember(const ACommand: string);
  end;

  TFileMaskHistoryIni = class(TInterfacedObject, IFileMaskHistory)
  private
    FFileName: string;
  public
    constructor Create(const AFileName: string);
    function Masks: TArray<string>;
    procedure Remember(const AMask: string);
  end;

  TFileColumnWidthIni = class(TInterfacedObject, IFileColumnWidthStore)
  private
    FFileName: string;
  public
    constructor Create(const AFileName: string);
    function LoadWidths(const ASkin, APanel: string): TFileColumnWidths;
    procedure SaveWidth(const ASkin, APanel: string; AColumn: TFileColumn; AWidth: Integer);
  end;

  TSplitRatioIni = class(TInterfacedObject, ISplitRatioStore)
  private
    FFileName: string;
  public
    constructor Create(const AFileName: string);
    function LoadRatio(const ASkinId, ASplitId: string): Integer;
    procedure SaveRatio(const ASkinId, ASplitId: string; ARatio: Integer);
  end;

  TWorkspaceSessionIni = class(TInterfacedObject, IWorkspaceSessionStore)
  private
    FFileName: string;
  public
    constructor Create(const AFileName: string);
    function Load: TWorkspaceState;
    procedure Save(const AState: TWorkspaceState);
  end;

  TPanelNavigationIni = class(TInterfacedObject, IPanelNavigationStore)
  private
    FFileName: string;
  public
    constructor Create(const AFileName: string);
    function LastDirectory(const AProfile, AVolume: string): string;
    procedure SaveDirectory(const AProfile, AVolume, APath: string);
  end;

procedure SaveIniAtomically(AIni: TMemIniFile; const AFileName: string);
procedure LoadExternalProgramPaths(const AFileName: string; out AViewer, AEditor: string);
function LoadExternalProgramSettings(const AFileName: string): TExternalProgramSettings;
procedure SaveExternalProgramSettings(const AFileName: string;
  const ASettings: TExternalProgramSettings);
function DefaultPowerShellPath: string;
function LoadCommandShell(const AFileName: string): string;
function LoadUiLanguageCode(const AFileName: string): string;
procedure SaveUiLanguageCode(const AFileName, ACode: string);
function LoadBookmarkMenuSettings(const AFileName: string): TBookmarkMenuSettings;
procedure SaveBookmarkMenuSettings(const AFileName: string;
  const ASettings: TBookmarkMenuSettings);
function LoadFilePanelAppearance(const AFileName: string): TFilePanelAppearance;
function LoadLightFilePanelAppearance(const AFileName: string): TFilePanelAppearance;
function LoadFilePanelAppearanceFor(const AFileName: string;
  ADark: Boolean): TFilePanelAppearance;
procedure SaveFilePanelAppearance(const AFileName: string;
  const AAppearance: TFilePanelAppearance);
function LoadFileFormats(const AFileName: string): TFileFormatSettings;
procedure SaveFileFormats(const AFileName: string;
  const AFormat: TFileFormatSettings);
procedure LoadDrivePadding(const AFileName: string; out ATop, ABottom: Integer);
function LoadFileRowHeight(const AFileName: string): Integer;
function LoadWorkspaceBars(const AFileName: string): TWorkspaceBars;
procedure SaveWorkspaceBars(const AFileName: string; const ABars: TWorkspaceBars);
function LoadConfirmationSettings(const AFileName: string): TConfirmationSettings;
procedure SaveConfirmationSettings(const AFileName: string;
  const ASettings: TConfirmationSettings);
function LoadGeneralSettings(const AFileName: string): TGeneralSettings;
procedure SaveGeneralSettings(const AFileName: string;
  const ASettings: TGeneralSettings);
function LoadDirectoryHistorySettings(const AFileName: string): TDirectoryHistorySettings;
procedure SaveDirectoryHistorySettings(const AFileName: string;
  const ASettings: TDirectoryHistorySettings);
function LoadDirectoryWatchSettings(const AFileName: string): TDirectoryWatchSettings;
procedure SaveDirectoryWatchSettings(const AFileName: string;
  const ASettings: TDirectoryWatchSettings);
function LoadFtpSettings(const AFileName: string): TFtpSettings;
procedure SaveFtpSettings(const AFileName: string; const ASettings: TFtpSettings);
function LoadArchiveSettings(const AFileName: string): TArchiveSettings;
procedure SaveArchiveSettings(const AFileName: string; const ASettings: TArchiveSettings);
function LoadUiFontSettings(const AFileName: string;
  const AFontsSection: string = 'Fonts';
  const ARulesSection: string = 'FontRules'): TUiFontSettings;
procedure SaveUiFontSettings(const AFileName: string; const ASettings: TUiFontSettings;
  const AFontsSection: string = 'Fonts';
  const ARulesSection: string = 'FontRules');
function LoadUiFontSettingsFor(const AFileName: string;
  ADark: Boolean): TUiFontSettings;
procedure SaveUiFontSettingsFor(const AFileName: string;
  const ASettings: TUiFontSettings; ADark: Boolean);

implementation

uses
  System.SysUtils,
  System.Math,
  System.NetEncoding,
  System.IOUtils
  {$IFDEF MSWINDOWS}
  , Winapi.Windows
  {$ENDIF}
  ;

const
  Section = 'BookmarkMenus';
  FileSection = 'FilePanels';
  DriveSection = 'DriveButtons';
  BarsSection = 'Bars';
  ConfirmationSection = 'Confirmations';
  FormatsSection = 'FileFormats';
  DarkFileSection = 'FilePanelsDark';
  UiFontsVersion = '5';
  BookmarkLayoutVersion = '2';

function LegacyUiFontDefaults: TUiFontSettings;
begin
  Result := DefaultUiFontSettings;
  Result.Panel := DefaultFontSpec('Segoe UI', 12);
  Result.Main := DefaultFontSpec('Segoe UI', 11);
  Result.Dialog := DefaultFontSpec('Segoe UI', 11);
  Result.Menu := Result.Main;
  Result.ActionBar := Result.Main;
  Result.Drives := Result.Main;
  Result.Bookmarks := Result.Main;
  Result.QuickFolders := Result.Main;
  Result.Folders := Result.Panel;
  Result.Files := Result.Panel;
  Result.FileTypeRules := nil;
end;

procedure SaveIniAtomically(AIni: TMemIniFile; const AFileName: string);
var
  Directory, Temp: string;
begin
  Directory := ExtractFileDir(AFileName);
  TDirectory.CreateDirectory(Directory);
  Temp := TPath.Combine(Directory, TPath.GetRandomFileName);
  try
    AIni.Rename(Temp, False);
    AIni.UpdateFile;
    {$IFDEF MSWINDOWS}
    if not MoveFileExW(PWideChar(Temp), PWideChar(AFileName), MOVEFILE_REPLACE_EXISTING or
      MOVEFILE_WRITE_THROUGH) then
      RaiseLastOSError;
    {$ELSE}
    if not RenameFile(Temp, AFileName) then
      RaiseLastOSError;
    {$ENDIF}
  finally
    if TFile.Exists(Temp) then
      TFile.Delete(Temp);
  end;
end;

const
  MaskHistorySection = 'FileFilterHistory';
  FileColumnKeys: array[TFileColumn] of string = ('Name', 'Extension', 'Size', 'Modified');

const
  SearchHistorySections: array[TSearchHistoryField] of string =
    ('SearchHistory.Mask', 'SearchHistory.LookIn', 'SearchHistory.FindText');

const
  SharedHistorySection = 'History';
  DefaultHistoryLimit = 25;

function ReadHistoryLimit(AIni: TMemIniFile): Integer;
begin
  Result := Max(0, AIni.ReadInteger(SharedHistorySection, 'Limit', DefaultHistoryLimit));
end;

procedure EnsureHistoryLimit(AIni: TMemIniFile);
begin
  if not AIni.ValueExists(SharedHistorySection, 'Limit') then
    AIni.WriteInteger(SharedHistorySection, 'Limit', DefaultHistoryLimit);
end;

function SearchHistoryLimit(AIni: TMemIniFile): Integer;
begin
  Result := ReadHistoryLimit(AIni);
end;

function ReadEncodedHistory(AIni: TMemIniFile; const ASection: string;
  ALimit: Integer): TArray<string>;
var
  Index, Count: Integer;
  Encoded: string;
begin
  Result := nil;
  Count := EnsureRange(AIni.ReadInteger(ASection, 'Count', 0), 0, ALimit);
  for Index := 0 to Count - 1 do
  begin
    Encoded := AIni.ReadString(ASection, 'Value' + IntToStr(Index), '');
    if Encoded <> '' then
      Result := Result + [TNetEncoding.Base64.Decode(Encoded)];
  end;
end;

procedure WriteEncodedHistory(AIni: TMemIniFile; const ASection: string;
  const AHistory: TArray<string>);
var
  Index: Integer;
  Encoded: string;
begin
  AIni.EraseSection(ASection);
  if Length(AHistory) = 0 then
    Exit;
  AIni.WriteInteger(ASection, 'Count', Length(AHistory));
  for Index := 0 to High(AHistory) do
  begin
    Encoded := TNetEncoding.Base64.Encode(AHistory[Index]);
    AIni.WriteString(ASection, 'Value' + IntToStr(Index), Encoded.Replace(#13, '').Replace(#10, ''));
  end;
end;

constructor TSearchHistoryIni.Create(const AFileName: string);
begin
  inherited Create;
  FFileName := AFileName;
end;

function TSearchHistoryIni.Values(AField: TSearchHistoryField): TArray<string>;
var
  Ini: TMemIniFile;
begin
  Ini := TMemIniFile.Create(FFileName, TEncoding.UTF8);
  try
    Result := ReadEncodedHistory(Ini, SearchHistorySections[AField], SearchHistoryLimit(Ini));
  finally
    Ini.Free;
  end;
end;

procedure TSearchHistoryIni.Remember(const AValues: TSearchHistoryValues);
var
  Ini: TMemIniFile;
  Field: TSearchHistoryField;
  Limit: Integer;
  History: TArray<string>;
  HistorySection: string;
begin
  Ini := TMemIniFile.Create(FFileName, TEncoding.UTF8);
  try
    Ini.AutoSave := False;
    Limit := SearchHistoryLimit(Ini);
    EnsureHistoryLimit(Ini);
    for Field := Low(Field) to High(Field) do
    begin
      HistorySection := SearchHistorySections[Field];
      History := RememberSearchValue(ReadEncodedHistory(Ini, HistorySection, Limit), AValues[Field],
        Limit, Field = shText);
      WriteEncodedHistory(Ini, HistorySection, History);
    end;
    if Ini.Modified then
      SaveIniAtomically(Ini, FFileName);
  finally
    Ini.Free;
  end;
end;

const
  CommandHistorySection = 'CommandLine.History';

constructor TCommandLineHistoryIni.Create(const AFileName: string);
begin
  inherited Create;
  FFileName := AFileName;
end;

function TCommandLineHistoryIni.Values: TArray<string>;
var
  Ini: TMemIniFile;
begin
  Ini := TMemIniFile.Create(FFileName, TEncoding.UTF8);
  try
    Result := ReadEncodedHistory(Ini, CommandHistorySection, ReadHistoryLimit(Ini));
  finally
    Ini.Free;
  end;
end;

procedure TCommandLineHistoryIni.Remember(const ACommand: string);
var
  Ini: TMemIniFile;
  Limit: Integer;
begin
  Ini := TMemIniFile.Create(FFileName, TEncoding.UTF8);
  try
    Ini.AutoSave := False;
    Limit := ReadHistoryLimit(Ini);
    EnsureHistoryLimit(Ini);
    WriteEncodedHistory(Ini, CommandHistorySection,
      RememberSearchValue(ReadEncodedHistory(Ini, CommandHistorySection, Limit), ACommand, Limit, True));
    if Ini.Modified then
      SaveIniAtomically(Ini, FFileName);
  finally
    Ini.Free;
  end;
end;

function ReadMaskHistory(AIni: TMemIniFile): TArray<string>;
var
  Index, Count: Integer;
  Mask: string;
begin
  Count := EnsureRange(AIni.ReadInteger(MaskHistorySection, 'Count', 0), 0, ReadHistoryLimit(AIni));
  Result := nil;
  for Index := 0 to Count - 1 do
  begin
    Mask := AIni.ReadString(MaskHistorySection, 'Mask' + IntToStr(Index), '');
    if Mask <> '' then
      Result := Result + [Mask];
  end;
end;

constructor TFileMaskHistoryIni.Create(const AFileName: string);
begin
  inherited Create;
  FFileName := AFileName;
end;

function TFileMaskHistoryIni.Masks: TArray<string>;
var
  Ini: TMemIniFile;
begin
  Ini := TMemIniFile.Create(FFileName, TEncoding.UTF8);
  try
    Result := ReadMaskHistory(Ini);
  finally
    Ini.Free;
  end;
end;

procedure TFileMaskHistoryIni.Remember(const AMask: string);
var
  Ini: TMemIniFile;
  History: TArray<string>;
  Index: Integer;
begin
  if AMask.Trim = '' then
    Exit;
  Ini := TMemIniFile.Create(FFileName, TEncoding.UTF8);
  try
    Ini.AutoSave := False;
    History := RememberFileMask(ReadMaskHistory(Ini), AMask, ReadHistoryLimit(Ini));
    Ini.WriteInteger(MaskHistorySection, 'Count', Length(History));
    for Index := 0 to High(History) do
      Ini.WriteString(MaskHistorySection, 'Mask' + IntToStr(Index), History[Index]);
    if Ini.Modified then
      SaveIniAtomically(Ini, FFileName);
  finally
    Ini.Free;
  end;
end;

function FileColumnSection(const ASkin, APanel: string): string;
begin
  Result := 'ColumnWidths.' + ASkin + '--' + APanel;
end;

constructor TFileColumnWidthIni.Create(const AFileName: string);
begin
  inherited Create;
  FFileName := AFileName;
end;

function TFileColumnWidthIni.LoadWidths(const ASkin, APanel: string): TFileColumnWidths;
var
  Ini: TMemIniFile;
  Column: TFileColumn;
  SectionName: string;
begin
  SectionName := FileColumnSection(ASkin, APanel);
  Ini := TMemIniFile.Create(FFileName, TEncoding.UTF8);
  try
    for Column := Low(TFileColumn) to High(TFileColumn) do
      Result[Column] := Ini.ReadInteger(SectionName, FileColumnKeys[Column], 0);
  finally
    Ini.Free;
  end;
end;

procedure TFileColumnWidthIni.SaveWidth(const ASkin, APanel: string; AColumn: TFileColumn;
  AWidth: Integer);
var
  Ini: TMemIniFile;
begin
  Ini := TMemIniFile.Create(FFileName, TEncoding.UTF8);
  try
    Ini.AutoSave := False;
    Ini.WriteInteger(FileColumnSection(ASkin, APanel), FileColumnKeys[AColumn], AWidth);
    if Ini.Modified then
      SaveIniAtomically(Ini, FFileName);
  finally
    Ini.Free;
  end;
end;

constructor TSplitRatioIni.Create(const AFileName: string);
begin
  inherited Create;
  FFileName := AFileName;
end;

function TSplitRatioIni.LoadRatio(const ASkinId, ASplitId: string): Integer;
var
  Ini: TMemIniFile;
begin
  Ini := TMemIniFile.Create(FFileName, TEncoding.UTF8);
  try
    Result := Ini.ReadInteger('SplitRatios.' + ASkinId, ASplitId, 0);
  finally
    Ini.Free;
  end;
end;

procedure TSplitRatioIni.SaveRatio(const ASkinId, ASplitId: string; ARatio: Integer);
var
  Ini: TMemIniFile;
begin
  Ini := TMemIniFile.Create(FFileName, TEncoding.UTF8);
  try
    Ini.AutoSave := False;
    Ini.WriteInteger('SplitRatios.' + ASkinId, ASplitId, ARatio);
    if Ini.Modified then
      SaveIniAtomically(Ini, FFileName);
  finally
    Ini.Free;
  end;
end;

function VolumePathKey(const AVolume: string): string;
var
  Octet: Byte;
begin
  Result := 'Path.';
  for Octet in TEncoding.UTF8.GetBytes(AVolume) do
    Result := Result + IntToHex(Octet, 2);
end;

constructor TPanelNavigationIni.Create(const AFileName: string);
begin
  inherited Create;
  FFileName := AFileName;
end;

function TPanelNavigationIni.LastDirectory(const AProfile, AVolume: string): string;
var
  Ini: TMemIniFile;
begin
  Ini := TMemIniFile.Create(FFileName, TEncoding.UTF8);
  try
    Result := Ini.ReadString(AProfile, VolumePathKey(AVolume), '');
  finally
    Ini.Free;
  end;
end;

procedure TPanelNavigationIni.SaveDirectory(const AProfile, AVolume, APath: string);
var
  Ini: TMemIniFile;
begin
  Ini := TMemIniFile.Create(FFileName, TEncoding.UTF8);
  try
    Ini.AutoSave := False;
    Ini.WriteString(AProfile, VolumePathKey(''), APath);
    if AVolume <> '' then
      Ini.WriteString(AProfile, VolumePathKey(AVolume), APath);
    if Ini.Modified then
      SaveIniAtomically(Ini, FFileName);
  finally
    Ini.Free;
  end;
end;

constructor TWorkspaceSessionIni.Create(const AFileName: string);
begin
  inherited Create;
  FFileName := AFileName;
end;

function TWorkspaceSessionIni.Load: TWorkspaceState;
var
  Ini: TMemIniFile;
  Index, TabIndex, Lock: Integer;
  PanelSection, TabSection: string;
  Panel: TWorkspacePanelState;
begin
  Result := Default(TWorkspaceState);
  Ini := TMemIniFile.Create(FFileName, TEncoding.UTF8);
  try
    if Ini.ReadInteger('Session', 'Version', 0) <> 1 then
      Exit;
    Result.SkinPath := Ini.ReadString('Session', 'Skin', '');
    Result.ActivePanel := Ini.ReadString('Session', 'ActivePanel', '');
    for Index := 0 to EnsureRange(Ini.ReadInteger('Session', 'Panels', 0), 0, 128) - 1 do
    begin
      Panel := Default(TWorkspacePanelState);
      PanelSection := 'Panel.' + IntToStr(Index);
      Panel.Id := Ini.ReadString(PanelSection, 'Id', '');
      Panel.Drive := Ini.ReadString(PanelSection, 'Drive', '');
      Panel.Tabs.Active := Ini.ReadInteger(PanelSection, 'ActiveTab', 0);
      SetLength(Panel.Tabs.Items, EnsureRange(Ini.ReadInteger(PanelSection, 'Tabs', 0), 0, 2048));
      for TabIndex := 0 to High(Panel.Tabs.Items) do
      begin
        TabSection := PanelSection + '.Tab.' + IntToStr(TabIndex);
        Panel.Tabs.Items[TabIndex].Path := Ini.ReadString(TabSection, 'Path', '');
        Panel.Tabs.Items[TabIndex].LockRoot := Ini.ReadString(TabSection, 'LockRoot', '');
        Lock := Ini.ReadInteger(TabSection, 'Lock', 0);
        if (Lock >= Ord(Low(TFolderTabLock))) and (Lock <= Ord(High(TFolderTabLock))) and
          (Panel.Tabs.Items[TabIndex].LockRoot <> '') then
          Panel.Tabs.Items[TabIndex].Lock := TFolderTabLock(Lock);
      end;
      if Panel.Id <> '' then
        Result.Panels := Result.Panels + [Panel];
    end;
  finally
    Ini.Free;
  end;
end;

procedure TWorkspaceSessionIni.Save(const AState: TWorkspaceState);
var
  Ini: TMemIniFile;
  Index, TabIndex: Integer;
  PanelSection, TabSection: string;
  Panel: TWorkspacePanelState;
  Tab: TFolderTab;
begin
  Ini := TMemIniFile.Create(FFileName, TEncoding.UTF8);
  try
    Ini.AutoSave := False;
    Ini.Clear;
    Ini.WriteInteger('Session', 'Version', 1);
    Ini.WriteString('Session', 'Skin', AState.SkinPath);
    Ini.WriteString('Session', 'ActivePanel', AState.ActivePanel);
    Ini.WriteInteger('Session', 'Panels', Length(AState.Panels));
    for Index := 0 to High(AState.Panels) do
    begin
      Panel := AState.Panels[Index];
      PanelSection := 'Panel.' + IntToStr(Index);
      Ini.WriteString(PanelSection, 'Id', Panel.Id);
      Ini.WriteString(PanelSection, 'Drive', Panel.Drive);
      Ini.WriteInteger(PanelSection, 'ActiveTab', Panel.Tabs.Active);
      Ini.WriteInteger(PanelSection, 'Tabs', Length(Panel.Tabs.Items));
      for TabIndex := 0 to High(Panel.Tabs.Items) do
      begin
        Tab := Panel.Tabs.Items[TabIndex];
        TabSection := PanelSection + '.Tab.' + IntToStr(TabIndex);
        Ini.WriteString(TabSection, 'Path', Tab.Path);
        Ini.WriteString(TabSection, 'LockRoot', Tab.LockRoot);
        Ini.WriteInteger(TabSection, 'Lock', Ord(Tab.Lock));
      end;
    end;
    SaveIniAtomically(Ini, FFileName);
  finally
    Ini.Free;
  end;
end;

function ReadColor(AIni: TMemIniFile; const ASection, AKey: string; ADefault: Cardinal): Cardinal;
var
  Value: string;
  Parsed: UInt64;
begin
  Result := ADefault;
  Value := AIni.ReadString(ASection, AKey, '');
  if (Length(Value) = 9) and (Value[1] = '#') and
    TryStrToUInt64('$' + Copy(Value, 2, 8), Parsed) then
    Result := Cardinal(Parsed);
end;

function ReadGlowWidth(AIni: TMemIniFile; const AKey: string; ADefault: Single): Single;
var
  Value: Double;
begin
  Result := ADefault;
  if TryStrToFloat(AIni.ReadString(Section, AKey, ''), Value, TFormatSettings.Invariant) and
    not IsNan(Value) and not IsInfinite(Value) then
    Result := EnsureRange(Value, 0.0, 1.0);
end;

procedure EnsureLayoutKeys(AIni: TMemIniFile; const ADefaults: TBookmarkMenuSettings);
var
  Changed: Boolean;

  procedure AddMissing(const AKey: string; AValue: Integer);
  begin
    if AIni.ValueExists(Section, AKey) then
      Exit;
    AIni.WriteInteger(Section, AKey, AValue);
    Changed := True;
  end;

begin
  Changed := False;
  AddMissing('ButtonOutline', Ord(ADefaults.ButtonOutline));
  AddMissing('PanelGap', ADefaults.PanelGap);
  AddMissing('ButtonGap', ADefaults.ButtonGap);
  AddMissing('MaxTopButtonWidth', ADefaults.MaxTopButtonWidth);
  AddMissing('PaddingTop', ADefaults.PaddingTop);
  AddMissing('PaddingBottom', ADefaults.PaddingBottom);
  AddMissing('PaddingLeft', ADefaults.PaddingLeft);
  AddMissing('PaddingRight', ADefaults.PaddingRight);
  if Changed then
    AIni.UpdateFile;
end;

function LoadBookmarkMenuSettings(const AFileName: string): TBookmarkMenuSettings;
var
  Ini: TMemIniFile;
  LayoutVersion: string;
begin
  Result := DefaultBookmarkMenuSettings;
  Ini := TMemIniFile.Create(AFileName, TEncoding.UTF8);
  try
    if not TFile.Exists(AFileName) then
    begin
      TDirectory.CreateDirectory(ExtractFileDir(AFileName));
      Ini.WriteInteger(Section, 'MaxWidth', Result.MaxWidth);
      Ini.WriteInteger(Section, 'MaxRows', Result.MaxRows);
      Ini.WriteInteger(Section, 'RowHeight', Result.RowHeight);
      Ini.WriteInteger('FilePanels', 'RowHeight', 19);
      Ini.WriteString(Section, 'PanelGlowColor', '#' + IntToHex(Result.PanelGlowColor, 8));
      Ini.WriteString(Section, 'ButtonGlowColor', '#' + IntToHex(Result.ButtonGlowColor, 8));
      Ini.WriteString(Section, 'EditorButtonColor', '#' +
        IntToHex(Result.EditorButtonColor, 8));
      Ini.WriteString(Section, 'PanelGlowWidth',
        FloatToStr(Result.PanelGlowWidth, TFormatSettings.Invariant));
      Ini.WriteString(Section, 'ButtonGlowWidth',
        FloatToStr(Result.ButtonGlowWidth, TFormatSettings.Invariant));
    end;
    EnsureLayoutKeys(Ini, Result);
    Result.MaxWidth := EnsureRange(Ini.ReadInteger(Section, 'MaxWidth', Result.MaxWidth), 144, 1600);
    Result.MaxTopButtonWidth := EnsureRange(Ini.ReadInteger(Section, 'MaxTopButtonWidth',
      Result.MaxTopButtonWidth), 24, 1600);
    Result.MaxRows := EnsureRange(Ini.ReadInteger(Section, 'MaxRows', Result.MaxRows), 1, 100);
    Result.RowHeight := EnsureRange(Ini.ReadInteger(Section, 'RowHeight', Result.RowHeight), 16, 80);
    Result.ButtonOutline := Ini.ReadBool(Section, 'ButtonOutline', Result.ButtonOutline);
    Result.PanelGap := EnsureRange(Ini.ReadInteger(Section, 'PanelGap', Result.PanelGap), 0, 32);
    Result.ButtonGap := EnsureRange(Ini.ReadInteger(Section, 'ButtonGap', Result.ButtonGap), 0, 32);
    Result.PaddingTop := EnsureRange(Ini.ReadInteger(Section, 'PaddingTop', Result.PaddingTop), 0, 32);
    Result.PaddingBottom := EnsureRange(Ini.ReadInteger(Section, 'PaddingBottom', Result.PaddingBottom), 0, 32);
    Result.PaddingLeft := EnsureRange(Ini.ReadInteger(Section, 'PaddingLeft', Result.PaddingLeft), 0, 32);
    Result.PaddingRight := EnsureRange(Ini.ReadInteger(Section, 'PaddingRight', Result.PaddingRight), 0, 32);
    Result.PanelGlowColor := ReadColor(Ini, Section, 'PanelGlowColor', Result.PanelGlowColor);
    Result.ButtonGlowColor := ReadColor(Ini, Section, 'ButtonGlowColor', Result.ButtonGlowColor);
    Result.EditorButtonColor := ReadColor(Ini, Section, 'EditorButtonColor',
      Result.EditorButtonColor);
    Result.PanelGlowWidth := ReadGlowWidth(Ini, 'PanelGlowWidth', Result.PanelGlowWidth);
    LayoutVersion := Ini.ReadString(Section, 'DefaultsVersion', '');
    // Legacy INIs stored 2 px at the top and bottom; the compact layout is 1 px.
    // Migrate only the old defaults so deliberately customised paddings survive.
    if (LayoutVersion = '') and (Result.PaddingTop = 2) and (Result.PaddingBottom = 2) then
    begin
      Result.PaddingTop := 1;
      Result.PaddingBottom := 1;
      Ini.WriteInteger(Section, 'PaddingTop', Result.PaddingTop);
      Ini.WriteInteger(Section, 'PaddingBottom', Result.PaddingBottom);
    end;
    if LayoutVersion = '' then
    begin
      Ini.WriteString(Section, 'DefaultsVersion', BookmarkLayoutVersion);
      Ini.UpdateFile;
    end;
    Result.ButtonGlowWidth := ReadGlowWidth(Ini, 'ButtonGlowWidth', Result.ButtonGlowWidth);
  finally
    Ini.Free;
  end;
end;

procedure SaveBookmarkMenuSettings(const AFileName: string;
  const ASettings: TBookmarkMenuSettings);
var
  Ini: TMemIniFile;
begin
  Ini := TMemIniFile.Create(AFileName, TEncoding.UTF8);
  try
    TDirectory.CreateDirectory(ExtractFileDir(AFileName));
    Ini.WriteInteger(Section, 'MaxWidth', ASettings.MaxWidth);
    Ini.WriteInteger(Section, 'MaxTopButtonWidth', ASettings.MaxTopButtonWidth);
    Ini.WriteInteger(Section, 'MaxRows', ASettings.MaxRows);
    Ini.WriteInteger(Section, 'RowHeight', ASettings.RowHeight);
    Ini.WriteString(Section, 'DefaultsVersion', BookmarkLayoutVersion);
    Ini.WriteBool(Section, 'ButtonOutline', ASettings.ButtonOutline);
    Ini.WriteInteger(Section, 'PanelGap', ASettings.PanelGap);
    Ini.WriteInteger(Section, 'ButtonGap', ASettings.ButtonGap);
    Ini.WriteInteger(Section, 'PaddingTop', ASettings.PaddingTop);
    Ini.WriteInteger(Section, 'PaddingBottom', ASettings.PaddingBottom);
    Ini.WriteInteger(Section, 'PaddingLeft', ASettings.PaddingLeft);
    Ini.WriteInteger(Section, 'PaddingRight', ASettings.PaddingRight);
    Ini.WriteString(Section, 'PanelGlowColor', '#' +
      IntToHex(ASettings.PanelGlowColor, 8));
    Ini.WriteString(Section, 'ButtonGlowColor', '#' +
      IntToHex(ASettings.ButtonGlowColor, 8));
    Ini.WriteString(Section, 'EditorButtonColor', '#' +
      IntToHex(ASettings.EditorButtonColor, 8));
    Ini.WriteString(Section, 'PanelGlowWidth',
      FloatToStr(ASettings.PanelGlowWidth, TFormatSettings.Invariant));
    Ini.WriteString(Section, 'ButtonGlowWidth',
      FloatToStr(ASettings.ButtonGlowWidth, TFormatSettings.Invariant));
    Ini.UpdateFile;
  finally
    Ini.Free;
  end;
end;

function LoadFileRowHeight(const AFileName: string): Integer;
var
  Ini: TMemIniFile;
begin
  Ini := TMemIniFile.Create(AFileName, TEncoding.UTF8);
  try
    Result := EnsureRange(Ini.ReadInteger('FilePanels', 'RowHeight', 19), 14, 80);
  finally
    Ini.Free;
  end;
end;

procedure EnsureSetting(AIni: TMemIniFile; const ASection, AKey, AValue: string);
begin
  if not AIni.ValueExists(ASection, AKey) then
    AIni.WriteString(ASection, AKey, AValue);
end;

function LoadLightFilePanelAppearance(const AFileName: string): TFilePanelAppearance;
var
  Ini: TMemIniFile;
begin
  Result := DefaultFilePanelAppearance;
  Ini := TMemIniFile.Create(AFileName, TEncoding.UTF8);
  try
    EnsureSetting(Ini, FileSection, 'RowHeight', IntToStr(Result.RowHeight));
    EnsureSetting(Ini, FileSection, 'ColumnsPaddingTop', IntToStr(Result.ColumnsPaddingTop));
    EnsureSetting(Ini, FileSection, 'ColumnsPaddingBottom', IntToStr(Result.ColumnsPaddingBottom));
    EnsureSetting(Ini, FileSection, 'MarkColor', '#' + IntToHex(Result.MarkColor, 8));
    EnsureSetting(Ini, FileSection, 'CursorColor', '#' + IntToHex(Result.CursorColor, 8));
    EnsureSetting(Ini, FileSection, 'CursorInactiveColor', '#' + IntToHex(Result.CursorInactiveColor, 8));
    EnsureSetting(Ini, FileSection, 'CursorBorderColor', '#' + IntToHex(Result.CursorBorderColor, 8));
    EnsureSetting(Ini, FileSection, 'CursorInactiveBorderColor', '#' + IntToHex(Result.CursorInactiveBorderColor, 8));
    EnsureSetting(Ini, FileSection, 'CursorBorderWidth', IntToStr(Result.CursorBorderWidth));
    EnsureSetting(Ini, FileSection, 'SelectedTextColor', '#' + IntToHex(Result.SelectedTextColor, 8));
    EnsureSetting(Ini, FileSection, 'SelectedTextBold', BoolToStr(Result.SelectedTextBold, True));
    EnsureSetting(Ini, FileSection, 'InverseCursor', BoolToStr(Result.InverseCursor, True));
    EnsureSetting(Ini, FileSection, 'InverseSelection', BoolToStr(Result.InverseSelection, True));
    EnsureSetting(Ini, FileSection, 'UseSystemCursor', BoolToStr(Result.UseSystemCursor, True));
    EnsureSetting(Ini, FileSection, 'DarkTheme', BoolToStr(Result.DarkTheme, True));
    EnsureSetting(Ini, FileSection, 'HeaderActiveColor', '#' + IntToHex(Result.HeaderActiveColor, 8));
    EnsureSetting(Ini, FileSection, 'BackgroundColor', '#' + IntToHex(Result.BackgroundColor, 8));
    EnsureSetting(Ini, FileSection, 'AlternateBackgroundColor', '#' + IntToHex(Result.AlternateBackgroundColor, 8));
    EnsureSetting(Ini, FileSection, 'TextColor', '#' + IntToHex(Result.TextColor, 8));
    EnsureSetting(Ini, FileSection, 'CursorTextColor', '#' + IntToHex(Result.CursorTextColor, 8));
    EnsureSetting(Ini, FileSection, 'HeaderTextColor', '#' + IntToHex(Result.HeaderTextColor, 8));
    EnsureSetting(Ini, FileSection, 'StatusTextColor', '#' + IntToHex(Result.StatusTextColor, 8));
    if Ini.Modified then
      Ini.UpdateFile;
    Result.RowHeight := EnsureRange(Ini.ReadInteger(FileSection, 'RowHeight', Result.RowHeight), 14, 80);
    Result.ColumnsPaddingTop := EnsureRange(Ini.ReadInteger(FileSection, 'ColumnsPaddingTop', Result.ColumnsPaddingTop), 0, 32);
    Result.ColumnsPaddingBottom := EnsureRange(Ini.ReadInteger(FileSection, 'ColumnsPaddingBottom', Result.ColumnsPaddingBottom), 0, 32);
    Result.MarkColor := ReadColor(Ini, FileSection, 'MarkColor', Result.MarkColor);
    Result.CursorColor := ReadColor(Ini, FileSection, 'CursorColor', Result.CursorColor);
    Result.CursorInactiveColor := ReadColor(Ini, FileSection,
      'CursorInactiveColor', Result.CursorInactiveColor);
    Result.CursorBorderColor := ReadColor(Ini, FileSection, 'CursorBorderColor',
      Result.CursorBorderColor);
    Result.CursorInactiveBorderColor := ReadColor(Ini, FileSection,
      'CursorInactiveBorderColor', Result.CursorInactiveBorderColor);
    Result.CursorBorderWidth := EnsureRange(Ini.ReadInteger(FileSection,
      'CursorBorderWidth', Result.CursorBorderWidth), 0, 8);
    Result.SelectedTextColor := ReadColor(Ini, FileSection, 'SelectedTextColor', Result.SelectedTextColor);
    Result.SelectedTextBold := Ini.ReadBool(FileSection, 'SelectedTextBold', Result.SelectedTextBold);
    Result.InverseCursor := Ini.ReadBool(FileSection, 'InverseCursor',
      Result.InverseCursor);
    Result.InverseSelection := Ini.ReadBool(FileSection, 'InverseSelection',
      Result.InverseSelection);
    Result.UseSystemCursor := Ini.ReadBool(FileSection, 'UseSystemCursor',
      Result.UseSystemCursor);
    Result.DarkTheme := Ini.ReadBool(FileSection, 'DarkTheme', Result.DarkTheme);
    Result.HeaderActiveColor := ReadColor(Ini, FileSection, 'HeaderActiveColor', Result.HeaderActiveColor);
    Result.BackgroundColor := ReadColor(Ini, FileSection, 'BackgroundColor',
      Result.BackgroundColor);
    Result.AlternateBackgroundColor := ReadColor(Ini, FileSection,
      'AlternateBackgroundColor', Result.AlternateBackgroundColor);
    Result.TextColor := ReadColor(Ini, FileSection, 'TextColor', Result.TextColor);
    Result.CursorTextColor := ReadColor(Ini, FileSection, 'CursorTextColor',
      Result.CursorTextColor);
    Result.HeaderTextColor := ReadColor(Ini, FileSection, 'HeaderTextColor',
      Result.HeaderTextColor);
    Result.StatusTextColor := ReadColor(Ini, FileSection, 'StatusTextColor',
      Result.StatusTextColor);
  finally
    Ini.Free;
  end;
end;

procedure ReadAppearanceColors(AIni: TMemIniFile; const ASection: string;
  var AAppearance: TFilePanelAppearance);
begin
  AAppearance.MarkColor := ReadColor(AIni, ASection, 'MarkColor',
    AAppearance.MarkColor);
  AAppearance.CursorColor := ReadColor(AIni, ASection, 'CursorColor',
    AAppearance.CursorColor);
  AAppearance.CursorInactiveColor := ReadColor(AIni, ASection,
    'CursorInactiveColor', AAppearance.CursorInactiveColor);
  AAppearance.CursorBorderColor := ReadColor(AIni, ASection,
    'CursorBorderColor', AAppearance.CursorBorderColor);
  AAppearance.CursorInactiveBorderColor := ReadColor(AIni, ASection,
    'CursorInactiveBorderColor', AAppearance.CursorInactiveBorderColor);
  AAppearance.CursorBorderWidth := EnsureRange(AIni.ReadInteger(ASection,
    'CursorBorderWidth', AAppearance.CursorBorderWidth), 0, 8);
  AAppearance.SelectedTextColor := ReadColor(AIni, ASection,
    'SelectedTextColor', AAppearance.SelectedTextColor);
  AAppearance.SelectedTextBold := AIni.ReadBool(ASection,
    'SelectedTextBold', AAppearance.SelectedTextBold);
  AAppearance.InverseCursor := AIni.ReadBool(ASection, 'InverseCursor',
    AAppearance.InverseCursor);
  AAppearance.InverseSelection := AIni.ReadBool(ASection, 'InverseSelection',
    AAppearance.InverseSelection);
  AAppearance.UseSystemCursor := AIni.ReadBool(ASection, 'UseSystemCursor',
    AAppearance.UseSystemCursor);
  AAppearance.HeaderActiveColor := ReadColor(AIni, ASection,
    'HeaderActiveColor', AAppearance.HeaderActiveColor);
  AAppearance.BackgroundColor := ReadColor(AIni, ASection, 'BackgroundColor',
    AAppearance.BackgroundColor);
  AAppearance.AlternateBackgroundColor := ReadColor(AIni, ASection,
    'AlternateBackgroundColor', AAppearance.AlternateBackgroundColor);
  AAppearance.TextColor := ReadColor(AIni, ASection, 'TextColor',
    AAppearance.TextColor);
  AAppearance.CursorTextColor := ReadColor(AIni, ASection, 'CursorTextColor',
    AAppearance.CursorTextColor);
  AAppearance.HeaderTextColor := ReadColor(AIni, ASection, 'HeaderTextColor',
    AAppearance.HeaderTextColor);
  AAppearance.StatusTextColor := ReadColor(AIni, ASection, 'StatusTextColor',
    AAppearance.StatusTextColor);
end;

procedure WriteAppearanceColors(AIni: TMemIniFile; const ASection: string;
  const AAppearance: TFilePanelAppearance);
begin
  AIni.WriteString(ASection, 'MarkColor', '#' + IntToHex(AAppearance.MarkColor, 8));
  AIni.WriteString(ASection, 'CursorColor', '#' + IntToHex(AAppearance.CursorColor, 8));
  AIni.WriteString(ASection, 'CursorInactiveColor', '#' +
    IntToHex(AAppearance.CursorInactiveColor, 8));
  AIni.WriteString(ASection, 'CursorBorderColor', '#' +
    IntToHex(AAppearance.CursorBorderColor, 8));
  AIni.WriteString(ASection, 'CursorInactiveBorderColor', '#' +
    IntToHex(AAppearance.CursorInactiveBorderColor, 8));
  AIni.WriteInteger(ASection, 'CursorBorderWidth',
    EnsureRange(AAppearance.CursorBorderWidth, 0, 8));
  AIni.WriteString(ASection, 'SelectedTextColor', '#' +
    IntToHex(AAppearance.SelectedTextColor, 8));
  AIni.WriteBool(ASection, 'SelectedTextBold', AAppearance.SelectedTextBold);
  AIni.WriteBool(ASection, 'InverseCursor', AAppearance.InverseCursor);
  AIni.WriteBool(ASection, 'InverseSelection', AAppearance.InverseSelection);
  AIni.WriteBool(ASection, 'UseSystemCursor', AAppearance.UseSystemCursor);
  AIni.WriteString(ASection, 'HeaderActiveColor', '#' +
    IntToHex(AAppearance.HeaderActiveColor, 8));
  AIni.WriteString(ASection, 'BackgroundColor', '#' +
    IntToHex(AAppearance.BackgroundColor, 8));
  AIni.WriteString(ASection, 'AlternateBackgroundColor', '#' +
    IntToHex(AAppearance.AlternateBackgroundColor, 8));
  AIni.WriteString(ASection, 'TextColor', '#' +
    IntToHex(AAppearance.TextColor, 8));
  AIni.WriteString(ASection, 'CursorTextColor', '#' +
    IntToHex(AAppearance.CursorTextColor, 8));
  AIni.WriteString(ASection, 'HeaderTextColor', '#' +
    IntToHex(AAppearance.HeaderTextColor, 8));
  AIni.WriteString(ASection, 'StatusTextColor', '#' +
    IntToHex(AAppearance.StatusTextColor, 8));
end;

function LoadFilePanelAppearanceFor(const AFileName: string;
  ADark: Boolean): TFilePanelAppearance;
var
  Ini: TMemIniFile;
  Light: TFilePanelAppearance;
begin
  Light := LoadLightFilePanelAppearance(AFileName);
  if not ADark then
  begin
    Result := Light;
    Result.DarkTheme := False;
    Exit;
  end;
  Result := DarkFilePanelAppearance;
  Result.RowHeight := Light.RowHeight;
  Result.ColumnsPaddingTop := Light.ColumnsPaddingTop;
  Result.ColumnsPaddingBottom := Light.ColumnsPaddingBottom;
  if TFile.Exists(AFileName) then
  begin
    Ini := TMemIniFile.Create(AFileName, TEncoding.UTF8);
    try
      ReadAppearanceColors(Ini, DarkFileSection, Result);
    finally
      Ini.Free;
    end;
  end;
  Result.DarkTheme := True;
end;

function LoadFilePanelAppearance(const AFileName: string): TFilePanelAppearance;
var
  Ini: TMemIniFile;
  DarkMode, HasDarkSection: Boolean;
  Legacy: TFilePanelAppearance;
begin
  DarkMode := False;
  HasDarkSection := False;
  if TFile.Exists(AFileName) then
  begin
    Ini := TMemIniFile.Create(AFileName, TEncoding.UTF8);
    try
      DarkMode := Ini.ReadBool(FileSection, 'DarkTheme', False);
      HasDarkSection := Ini.ValueExists(DarkFileSection, 'BackgroundColor');
    finally
      Ini.Free;
    end;
  end;
  if not HasDarkSection then
  begin
    Legacy := LoadLightFilePanelAppearance(AFileName);
    if IsDarkFontColor(Legacy.BackgroundColor) then
    begin
      Legacy.DarkTheme := True;
      SaveFilePanelAppearance(AFileName, Legacy);
      Ini := TMemIniFile.Create(AFileName, TEncoding.UTF8);
      try
        WriteAppearanceColors(Ini, FileSection, DefaultFilePanelAppearance);
        Ini.WriteBool(FileSection, 'DarkTheme', DarkMode);
        Ini.UpdateFile;
      finally
        Ini.Free;
      end;
    end;
  end;
  Result := LoadFilePanelAppearanceFor(AFileName, DarkMode);
end;

procedure SaveFilePanelAppearance(const AFileName: string;
  const AAppearance: TFilePanelAppearance);
var
  Ini: TMemIniFile;
begin
  Ini := TMemIniFile.Create(AFileName, TEncoding.UTF8);
  try
    Ini.WriteInteger(FileSection, 'RowHeight', AAppearance.RowHeight);
    Ini.WriteInteger(FileSection, 'ColumnsPaddingTop', AAppearance.ColumnsPaddingTop);
    Ini.WriteInteger(FileSection, 'ColumnsPaddingBottom', AAppearance.ColumnsPaddingBottom);
    Ini.WriteBool(FileSection, 'DarkTheme', AAppearance.DarkTheme);
    if AAppearance.DarkTheme then
      WriteAppearanceColors(Ini, DarkFileSection, AAppearance)
    else
      WriteAppearanceColors(Ini, FileSection, AAppearance);
    Ini.UpdateFile;
  finally
    Ini.Free;
  end;
end;

function FileDateFormatKey(const AValue: TFileDateFormat): string;
begin
  case AValue of
    fdfYearMonthDay: Result := 'YMD';
    fdfMonthDayYear: Result := 'MDY';
  else
    Result := 'DMY';
  end;
end;

function FileSeparatorKey(const AValue: TFileSeparator): string;
begin
  case AValue of
    fssComma: Result := 'Comma';
    fssNone: Result := 'None';
  else
    Result := 'Space';
  end;
end;

function FileSizeModeKey(const AValue: TFileSizeMode): string;
begin
  case AValue of
    fsmAuto: Result := 'Auto';
    fsmKilo: Result := 'KB';
  else
    Result := 'Bytes';
  end;
end;

function LoadFileFormats(const AFileName: string): TFileFormatSettings;
var
  Ini: TMemIniFile;
  Text: string;
begin
  Result := DefaultFileFormatSettings;
  if not TFile.Exists(AFileName) then
    Exit;
  Ini := TMemIniFile.Create(AFileName, TEncoding.UTF8);
  try
    Text := Ini.ReadString(FormatsSection, 'DateOrder', 'DMY');
    if SameText(Text, 'YMD') then
      Result.DateOrder := fdfYearMonthDay
    else if SameText(Text, 'MDY') then
      Result.DateOrder := fdfMonthDayYear;
    if SameText(Ini.ReadString(FormatsSection, 'TimeFormat', '24'), '12') then
      Result.TimeFormat := ftf12Hour;
    Text := Ini.ReadString(FormatsSection, 'ThousandSeparator', 'Space');
    if SameText(Text, 'Comma') then
      Result.ThousandSeparator := fssComma
    else if SameText(Text, 'None') then
      Result.ThousandSeparator := fssNone;
    if SameText(Ini.ReadString(FormatsSection, 'DecimalSeparator', 'Dot'), 'Comma') then
      Result.DecimalSeparator := fdsComma;
    Text := Ini.ReadString(FormatsSection, 'PanelSize', 'Bytes');
    if SameText(Text, 'Auto') then
      Result.PanelSize := fsmAuto
    else if SameText(Text, 'KB') then
      Result.PanelSize := fsmKilo;
    Text := Ini.ReadString(FormatsSection, 'StatusSize', 'KB');
    if SameText(Text, 'Bytes') then
      Result.StatusSize := fsmBytes
    else if SameText(Text, 'Auto') then
      Result.StatusSize := fsmAuto;
    Result.AlignValues := Ini.ReadBool(FormatsSection, 'AlignValues',
      Result.AlignValues);
    Result.ColumnSeparators := Ini.ReadBool(FormatsSection,
      'ColumnSeparators', Result.ColumnSeparators);
  finally
    Ini.Free;
  end;
end;

procedure SaveFileFormats(const AFileName: string;
  const AFormat: TFileFormatSettings);
var
  Ini: TMemIniFile;
begin
  Ini := TMemIniFile.Create(AFileName, TEncoding.UTF8);
  try
    Ini.WriteString(FormatsSection, 'DateOrder', FileDateFormatKey(AFormat.DateOrder));
    if AFormat.TimeFormat = ftf12Hour then
      Ini.WriteString(FormatsSection, 'TimeFormat', '12')
    else
      Ini.WriteString(FormatsSection, 'TimeFormat', '24');
    Ini.WriteString(FormatsSection, 'ThousandSeparator',
      FileSeparatorKey(AFormat.ThousandSeparator));
    if AFormat.DecimalSeparator = fdsComma then
      Ini.WriteString(FormatsSection, 'DecimalSeparator', 'Comma')
    else
      Ini.WriteString(FormatsSection, 'DecimalSeparator', 'Dot');
    Ini.WriteString(FormatsSection, 'PanelSize', FileSizeModeKey(AFormat.PanelSize));
    Ini.WriteString(FormatsSection, 'StatusSize', FileSizeModeKey(AFormat.StatusSize));
    Ini.WriteBool(FormatsSection, 'AlignValues', AFormat.AlignValues);
    Ini.WriteBool(FormatsSection, 'ColumnSeparators',
      AFormat.ColumnSeparators);
    Ini.UpdateFile;
  finally
    Ini.Free;
  end;
end;

function LoadWorkspaceBars(const AFileName: string): TWorkspaceBars;
var
  Ini: TMemIniFile;
  Bar: TWorkspaceBar;
begin
  Result := DefaultWorkspaceBars;
  Ini := TMemIniFile.Create(AFileName, TEncoding.UTF8);
  try
    for Bar := Low(TWorkspaceBar) to High(TWorkspaceBar) do
      if not Ini.ReadBool(BarsSection, WorkspaceBarKeys[Bar], True) then
        Exclude(Result, Bar);
  finally
    Ini.Free;
  end;
end;

procedure SaveWorkspaceBars(const AFileName: string; const ABars: TWorkspaceBars);
var
  Ini: TMemIniFile;
  Bar: TWorkspaceBar;
begin
  Ini := TMemIniFile.Create(AFileName, TEncoding.UTF8);
  try
    for Bar := Low(TWorkspaceBar) to High(TWorkspaceBar) do
      Ini.WriteBool(BarsSection, WorkspaceBarKeys[Bar], Bar in ABars);
    Ini.UpdateFile;
  finally
    Ini.Free;
  end;
end;

procedure LoadDrivePadding(const AFileName: string; out ATop, ABottom: Integer);
var
  Ini: TMemIniFile;
begin
  Ini := TMemIniFile.Create(AFileName, TEncoding.UTF8);
  try
    EnsureSetting(Ini, DriveSection, 'PaddingTop', '1');
    EnsureSetting(Ini, DriveSection, 'PaddingBottom', '1');
    if Ini.Modified then
      Ini.UpdateFile;
    ATop := EnsureRange(Ini.ReadInteger(DriveSection, 'PaddingTop', 1), 0, 32);
    ABottom := EnsureRange(Ini.ReadInteger(DriveSection, 'PaddingBottom', 1), 0, 32);
  finally
    Ini.Free;
  end;
end;

procedure LoadExternalProgramPaths(const AFileName: string; out AViewer, AEditor: string);
var
  Settings: TExternalProgramSettings;
begin
  Settings := LoadExternalProgramSettings(AFileName);
  AViewer := Settings.Viewer;
  AEditor := Settings.Editor;
end;

function LoadExternalProgramSettings(const AFileName: string): TExternalProgramSettings;
var
  Ini: TMemIniFile;
begin
  Result := DefaultExternalProgramSettings;
  if not TFile.Exists(AFileName) then
    Exit;
  Ini := TMemIniFile.Create(AFileName, TEncoding.UTF8);
  try
    Result.Viewer := Ini.ReadString('ExternalPrograms', 'Viewer',
      Result.Viewer).Trim;
    Result.Editor := Ini.ReadString('ExternalPrograms', 'Editor',
      Result.Editor).Trim;
    Result.InternalViewer := Ini.ReadBool('ExternalPrograms', 'InternalViewer',
      Result.InternalViewer);
  finally
    Ini.Free;
  end;
end;

procedure SaveExternalProgramSettings(const AFileName: string;
  const ASettings: TExternalProgramSettings);
var
  Ini: TMemIniFile;
begin
  Ini := TMemIniFile.Create(AFileName, TEncoding.UTF8);
  try
    Ini.WriteString('ExternalPrograms', 'Viewer', ASettings.Viewer.Trim);
    Ini.WriteString('ExternalPrograms', 'Editor', ASettings.Editor.Trim);
    Ini.WriteBool('ExternalPrograms', 'InternalViewer', ASettings.InternalViewer);
    Ini.UpdateFile;
  finally
    Ini.Free;
  end;
end;

function DefaultPowerShellPath: string;
  function Candidate(const ADirectory, ARelative: string): string;
  begin
    if ADirectory <> '' then
      Result := TPath.Combine(ADirectory, ARelative)
    else
      Result := '';
  end;
begin
  Result := Candidate(GetEnvironmentVariable('ProgramW6432'),
    'PowerShell\7\pwsh.exe');
  if (Result = '') or not TFile.Exists(Result) then
    Result := Candidate(GetEnvironmentVariable('ProgramFiles'),
      'PowerShell\7\pwsh.exe');
  if (Result = '') or not TFile.Exists(Result) then
    Result := Candidate(GetEnvironmentVariable('ProgramFiles(x86)'),
      'PowerShell\7\pwsh.exe');
  if (Result = '') or not TFile.Exists(Result) then
    Result := Candidate(GetEnvironmentVariable('LOCALAPPDATA'),
      'Microsoft\WindowsApps\pwsh.exe');
end;

function LoadCommandShell(const AFileName: string): string;
var
  Ini: TMemIniFile;
begin
  Ini := TMemIniFile.Create(AFileName, TEncoding.UTF8);
  try
    Result := Ini.ReadString('CommandLine', 'Executable',
      DefaultPowerShellPath);
  finally
    Ini.Free;
  end;
end;

function LoadUiLanguageCode(const AFileName: string): string;
var
  Ini: TMemIniFile;
begin
  Ini := TMemIniFile.Create(AFileName, TEncoding.UTF8);
  try
    if not Ini.ValueExists('UI', 'Language') then
    begin
      Ini.WriteString('UI', 'Language', 'en');
      Ini.UpdateFile;
    end;
    Result := Ini.ReadString('UI', 'Language', 'en').Trim;
  finally
    Ini.Free;
  end;
end;

procedure SaveUiLanguageCode(const AFileName, ACode: string);
var
  Ini: TMemIniFile;
begin
  if (AFileName = '') or (ACode = '') then
    Exit;
  Ini := TMemIniFile.Create(AFileName, TEncoding.UTF8);
  try
    Ini.WriteString('UI', 'Language', ACode);
    Ini.UpdateFile;
  finally
    Ini.Free;
  end;
end;

function LoadConfirmationSettings(const AFileName: string): TConfirmationSettings;
var
  Ini: TMemIniFile;
begin
  Result := DefaultConfirmationSettings;
  if not TFile.Exists(AFileName) then
    Exit;
  Ini := TMemIniFile.Create(AFileName, TEncoding.UTF8);
  try
    Result.ConfirmRecycleDelete := Ini.ReadBool(ConfirmationSection,
      'ConfirmRecycleDelete', Result.ConfirmRecycleDelete);
    Result.ConfirmPermanentDelete := Ini.ReadBool(ConfirmationSection,
      'ConfirmPermanentDelete', Result.ConfirmPermanentDelete);
    Result.ConfirmOverwrite := Ini.ReadBool(ConfirmationSection,
      'ConfirmOverwrite', Result.ConfirmOverwrite);
    Result.ConfirmReadOnly := Ini.ReadBool(ConfirmationSection,
      'ConfirmReadOnly', Result.ConfirmReadOnly);
    Result.ConfirmHiddenSystem := Ini.ReadBool(ConfirmationSection,
      'ConfirmHiddenSystem', Result.ConfirmHiddenSystem);
    Result.ConfirmDrag := Ini.ReadBool(ConfirmationSection,
      'ConfirmDrag', Result.ConfirmDrag);
  finally
    Ini.Free;
  end;
end;

procedure SaveConfirmationSettings(const AFileName: string;
  const ASettings: TConfirmationSettings);
var
  Ini: TMemIniFile;
begin
  Ini := TMemIniFile.Create(AFileName, TEncoding.UTF8);
  try
    Ini.WriteBool(ConfirmationSection, 'ConfirmRecycleDelete',
      ASettings.ConfirmRecycleDelete);
    Ini.WriteBool(ConfirmationSection, 'ConfirmPermanentDelete',
      ASettings.ConfirmPermanentDelete);
    Ini.WriteBool(ConfirmationSection, 'ConfirmOverwrite',
      ASettings.ConfirmOverwrite);
    Ini.WriteBool(ConfirmationSection, 'ConfirmReadOnly',
      ASettings.ConfirmReadOnly);
    Ini.WriteBool(ConfirmationSection, 'ConfirmHiddenSystem',
      ASettings.ConfirmHiddenSystem);
    Ini.WriteBool(ConfirmationSection, 'ConfirmDrag',
      ASettings.ConfirmDrag);
    Ini.UpdateFile;
  finally
    Ini.Free;
  end;
end;

function LoadGeneralSettings(const AFileName: string): TGeneralSettings;
var
  Ini: TMemIniFile;
begin
  Result := DefaultGeneralSettings;
  if not TFile.Exists(AFileName) then
    Exit;
  Ini := TMemIniFile.Create(AFileName, TEncoding.UTF8);
  try
    Result.SaveSessionOnExit := Ini.ReadBool('General', 'SaveSessionOnExit',
      Result.SaveSessionOnExit);
    Result.AltSearchEnabled := Ini.ReadBool('General', 'AltSearchEnabled',
      Result.AltSearchEnabled);
    Result.HistoryLimit := EnsureRange(Ini.ReadInteger(SharedHistorySection, 'Limit',
      Result.HistoryLimit), 0, 1000);
    Result.SingleClickOpen := Ini.ReadBool('General', 'SingleClickOpen',
      Result.SingleClickOpen);
    Result.DriveRootOnChange := Ini.ReadBool('General', 'DriveRootOnChange',
      Result.DriveRootOnChange);
    Result.SingleInstance := Ini.ReadBool('General', 'SingleInstance',
      Result.SingleInstance);
    Result.AutoCompletePath := Ini.ReadBool('General', 'AutoCompletePath',
      Result.AutoCompletePath);
    Result.NtfsTimeCorrection := Ini.ReadBool('General', 'NtfsTimeCorrection',
      Result.NtfsTimeCorrection);
    Result.MinimizeToTray := Ini.ReadBool('General', 'MinimizeToTray',
      Result.MinimizeToTray);
    Result.AltSearchFiles := Ini.ReadBool('General', 'AltSearchFiles',
      Result.AltSearchFiles);
    Result.AltSearchFolders := Ini.ReadBool('General', 'AltSearchFolders',
      Result.AltSearchFolders);
  finally
    Ini.Free;
  end;
end;

procedure SaveGeneralSettings(const AFileName: string;
  const ASettings: TGeneralSettings);
var
  Ini: TMemIniFile;
begin
  Ini := TMemIniFile.Create(AFileName, TEncoding.UTF8);
  try
    Ini.WriteBool('General', 'SaveSessionOnExit', ASettings.SaveSessionOnExit);
    Ini.WriteBool('General', 'AltSearchEnabled', ASettings.AltSearchEnabled);
    Ini.WriteBool('General', 'SingleClickOpen', ASettings.SingleClickOpen);
    Ini.WriteBool('General', 'DriveRootOnChange', ASettings.DriveRootOnChange);
    Ini.WriteBool('General', 'SingleInstance', ASettings.SingleInstance);
    Ini.WriteBool('General', 'AutoCompletePath', ASettings.AutoCompletePath);
    Ini.WriteBool('General', 'NtfsTimeCorrection',
      ASettings.NtfsTimeCorrection);
    Ini.WriteBool('General', 'MinimizeToTray', ASettings.MinimizeToTray);
    Ini.WriteBool('General', 'AltSearchFiles', ASettings.AltSearchFiles);
    Ini.WriteBool('General', 'AltSearchFolders', ASettings.AltSearchFolders);
    Ini.WriteInteger(SharedHistorySection, 'Limit',
      EnsureRange(ASettings.HistoryLimit, 0, 1000));
    Ini.UpdateFile;
  finally
    Ini.Free;
  end;
end;

function LoadDirectoryHistorySettings(const AFileName: string): TDirectoryHistorySettings;
var
  Ini: TMemIniFile;
begin
  Result := DefaultDirectoryHistorySettings;
  if not TFile.Exists(AFileName) then
    Exit;
  Ini := TMemIniFile.Create(AFileName, TEncoding.UTF8);
  try
    Result.RecentLimit := EnsureRange(Ini.ReadInteger('Navigation', 'RecentLimit',
      Result.RecentLimit), MinDirectoryHistoryLimit, MaxDirectoryHistoryLimit);
    Result.PopupWidth := EnsureRange(Ini.ReadInteger('Navigation', 'PopupWidth',
      Result.PopupWidth), 0, MaxDirectoryHistoryWidth);
    Result.ShowIcons := Ini.ReadBool('Navigation', 'Icons', Result.ShowIcons);
  finally
    Ini.Free;
  end;
end;

procedure SaveDirectoryHistorySettings(const AFileName: string;
  const ASettings: TDirectoryHistorySettings);
var
  Ini: TMemIniFile;
begin
  Ini := TMemIniFile.Create(AFileName, TEncoding.UTF8);
  try
    Ini.WriteInteger('Navigation', 'RecentLimit',
      EnsureRange(ASettings.RecentLimit, MinDirectoryHistoryLimit,
        MaxDirectoryHistoryLimit));
    Ini.WriteInteger('Navigation', 'PopupWidth',
      EnsureRange(ASettings.PopupWidth, 0,
        MaxDirectoryHistoryWidth));
    Ini.WriteBool('Navigation', 'Icons', ASettings.ShowIcons);
    Ini.UpdateFile;
  finally
    Ini.Free;
  end;
end;

function LoadDirectoryWatchSettings(const AFileName: string): TDirectoryWatchSettings;
var
  Ini: TMemIniFile;
begin
  Result := DefaultDirectoryWatchSettings;
  if not TFile.Exists(AFileName) then
    Exit;
  Ini := TMemIniFile.Create(AFileName, TEncoding.UTF8);
  try
    Result.Enabled := Ini.ReadBool('DirectoryWatch', 'Enabled', Result.Enabled);
    Result.DelayMs := EnsureRange(Ini.ReadInteger('DirectoryWatch', 'DelayMs',
      Result.DelayMs), 50, 5000);
    Result.WatchNetwork := Ini.ReadBool('DirectoryWatch', 'WatchNetwork',
      Result.WatchNetwork);
    Result.ShowNotification := Ini.ReadBool('DirectoryWatch',
      'ShowNotification', Result.ShowNotification);
  finally
    Ini.Free;
  end;
end;

procedure SaveDirectoryWatchSettings(const AFileName: string;
  const ASettings: TDirectoryWatchSettings);
var
  Ini: TMemIniFile;
begin
  Ini := TMemIniFile.Create(AFileName, TEncoding.UTF8);
  try
    Ini.WriteBool('DirectoryWatch', 'Enabled', ASettings.Enabled);
    Ini.WriteInteger('DirectoryWatch', 'DelayMs',
      EnsureRange(ASettings.DelayMs, 50, 5000));
    Ini.WriteBool('DirectoryWatch', 'WatchNetwork', ASettings.WatchNetwork);
    Ini.WriteBool('DirectoryWatch', 'ShowNotification',
      ASettings.ShowNotification);
    Ini.UpdateFile;
  finally
    Ini.Free;
  end;
end;

function LoadFtpSettings(const AFileName: string): TFtpSettings;
var
  Ini: TMemIniFile;
begin
  Result := DefaultFtpSettings;
  if not TFile.Exists(AFileName) then
    Exit;
  Ini := TMemIniFile.Create(AFileName, TEncoding.UTF8);
  try
    Result.WinScpPath := Ini.ReadString('FTP', 'WinScpPath',
      Result.WinScpPath).Trim;
    Result.DefaultProtocol := Ini.ReadString('FTP', 'DefaultProtocol',
      Result.DefaultProtocol).Trim;
    if (Result.DefaultProtocol <> 'FTP') and
      (Result.DefaultProtocol <> 'FTPS') then
      Result.DefaultProtocol := 'SFTP';
  finally
    Ini.Free;
  end;
end;

procedure SaveFtpSettings(const AFileName: string; const ASettings: TFtpSettings);
var
  Ini: TMemIniFile;
begin
  Ini := TMemIniFile.Create(AFileName, TEncoding.UTF8);
  try
    Ini.WriteString('FTP', 'WinScpPath', ASettings.WinScpPath.Trim);
    Ini.WriteString('FTP', 'DefaultProtocol', ASettings.DefaultProtocol.Trim);
    Ini.UpdateFile;
  finally
    Ini.Free;
  end;
end;

function LoadArchiveSettings(const AFileName: string): TArchiveSettings;
var
  Ini: TMemIniFile;
begin
  Result := DefaultArchiveSettings;
  if not TFile.Exists(AFileName) then
    Exit;
  Ini := TMemIniFile.Create(AFileName, TEncoding.UTF8);
  try
    Result.SevenZipPath := Ini.ReadString('Archives', 'SevenZipPath',
      Result.SevenZipPath).Trim;
    Result.ZipCompression := EnsureRange(Ini.ReadInteger('Archives',
      'ZipCompression', Result.ZipCompression), 0, 9);
    Result.ZipUnicode := Ini.ReadBool('Archives', 'ZipUnicode',
      Result.ZipUnicode);
    Result.SevenZipCompression := EnsureRange(Ini.ReadInteger('Archives',
      'SevenZipCompression', Result.SevenZipCompression), 0, 9);
    Result.SevenZipThreads := EnsureRange(Ini.ReadInteger('Archives',
      'SevenZipThreads', Result.SevenZipThreads), 0, 64);
    Result.SevenZipSolid := Ini.ReadBool('Archives', 'SevenZipSolid',
      Result.SevenZipSolid);
    Result.SevenZipEncryptNames := Ini.ReadBool('Archives',
      'SevenZipEncryptNames', Result.SevenZipEncryptNames);
  finally
    Ini.Free;
  end;
end;

procedure SaveArchiveSettings(const AFileName: string; const ASettings: TArchiveSettings);
var
  Ini: TMemIniFile;
begin
  Ini := TMemIniFile.Create(AFileName, TEncoding.UTF8);
  try
    Ini.WriteString('Archives', 'SevenZipPath', ASettings.SevenZipPath.Trim);
    Ini.WriteInteger('Archives', 'ZipCompression',
      EnsureRange(ASettings.ZipCompression, 0, 9));
    Ini.WriteBool('Archives', 'ZipUnicode', ASettings.ZipUnicode);
    Ini.WriteInteger('Archives', 'SevenZipCompression',
      EnsureRange(ASettings.SevenZipCompression, 0, 9));
    Ini.WriteInteger('Archives', 'SevenZipThreads',
      EnsureRange(ASettings.SevenZipThreads, 0, 64));
    Ini.WriteBool('Archives', 'SevenZipSolid', ASettings.SevenZipSolid);
    Ini.WriteBool('Archives', 'SevenZipEncryptNames',
      ASettings.SevenZipEncryptNames);
    Ini.UpdateFile;
  finally
    Ini.Free;
  end;
end;

function ReadUiFontSpec(AIni: TMemIniFile; const ASection,
  APrefix: string; const ADefault: TFontSpec): TFontSpec;
begin
  Result := ADefault;
  Result.Name := AIni.ReadString(ASection, APrefix + 'Name',
    Result.Name).Trim;
  Result.Size := EnsureRange(AIni.ReadInteger(ASection, APrefix + 'Size',
    Result.Size), 6, 72);
  Result.Bold := AIni.ReadBool(ASection, APrefix + 'Bold', Result.Bold);
  Result.Italic := AIni.ReadBool(ASection, APrefix + 'Italic', Result.Italic);
  Result.Color := ReadColor(AIni, ASection, APrefix + 'Color', Result.Color);
end;

procedure WriteUiFontSpec(AIni: TMemIniFile; const ASection,
  APrefix: string; const ASpec: TFontSpec);
begin
  AIni.WriteString(ASection, APrefix + 'Name', ASpec.Name);
  AIni.WriteInteger(ASection, APrefix + 'Size',
    EnsureRange(ASpec.Size, 6, 72));
  AIni.WriteBool(ASection, APrefix + 'Bold', ASpec.Bold);
  AIni.WriteBool(ASection, APrefix + 'Italic', ASpec.Italic);
  AIni.WriteString(ASection, APrefix + 'Color',
    '#' + IntToHex(ASpec.Color, 8));
end;

function LoadUiFontSettings(const AFileName: string;
  const AFontsSection: string; const ARulesSection: string): TUiFontSettings;
var
  Ini: TMemIniFile;
  Version: string;
  Index, Count, Actual: Integer;
  Rule: TFileTypeFontRule;
begin
  Result := DefaultUiFontSettings;
  if not TFile.Exists(AFileName) then
    Exit;
  Ini := TMemIniFile.Create(AFileName, TEncoding.UTF8);
  try
    Result.Panel.Name := Ini.ReadString(AFontsSection, 'PanelName',
      Result.Panel.Name).Trim;
    Result.Panel.Size := EnsureRange(Ini.ReadInteger(AFontsSection, 'PanelSize',
      Result.Panel.Size), 6, 72);
    Result.Panel.Bold := Ini.ReadBool(AFontsSection, 'PanelBold', Result.Panel.Bold);
    Result.Panel.Color := ReadColor(Ini, AFontsSection, 'PanelColor', Result.Panel.Color);
    Result.Main.Name := Ini.ReadString(AFontsSection, 'MainName',
      Result.Main.Name).Trim;
    Result.Main.Size := EnsureRange(Ini.ReadInteger(AFontsSection, 'MainSize',
      Result.Main.Size), 6, 72);
    Result.Main.Bold := Ini.ReadBool(AFontsSection, 'MainBold', Result.Main.Bold);
    Result.Main.Color := ReadColor(Ini, AFontsSection, 'MainColor', Result.Main.Color);
    Result.Dialog.Name := Ini.ReadString(AFontsSection, 'DialogName',
      Result.Dialog.Name).Trim;
    Result.Dialog.Size := EnsureRange(Ini.ReadInteger(AFontsSection, 'DialogSize',
      Result.Dialog.Size), 6, 72);
    Result.Dialog.Bold := Ini.ReadBool(AFontsSection, 'DialogBold',
      Result.Dialog.Bold);
    Result.Dialog.Color := ReadColor(Ini, AFontsSection, 'DialogColor',
      Result.Dialog.Color);
    Result.Menu := ReadUiFontSpec(Ini, AFontsSection, 'Menu', Result.Main);
    Result.ActionBar := ReadUiFontSpec(Ini, AFontsSection, 'ActionBar', Result.Main);
    Result.Drives := ReadUiFontSpec(Ini, AFontsSection, 'Drives', Result.Main);
    Result.Bookmarks := ReadUiFontSpec(Ini, AFontsSection, 'Bookmarks', Result.Main);
    Result.QuickFolders := ReadUiFontSpec(Ini, AFontsSection, 'QuickFolders',
      Result.Main);
    Result.Folders := ReadUiFontSpec(Ini, AFontsSection, 'Folders', Result.Panel);
    Result.Files := ReadUiFontSpec(Ini, AFontsSection, 'Files', Result.Panel);
    Result.FileTypeRules := nil;
    Count := Ini.ReadInteger(ARulesSection, 'Count', 0);
    SetLength(Result.FileTypeRules, Count);
    Actual := 0;
    for Index := 0 to Count - 1 do
    begin
      Rule.Extension := NormalizeFontExtension(Ini.ReadString(ARulesSection,
        'Extension' + IntToStr(Index), ''));
      Rule.Font := ReadUiFontSpec(Ini, ARulesSection, 'Rule' + IntToStr(Index),
        Result.Files);
      if Rule.Extension <> '' then
      begin
        Result.FileTypeRules[Actual] := Rule;
        Inc(Actual);
      end;
    end;
    SetLength(Result.FileTypeRules, Actual);
    Result.UseDpi := Ini.ReadBool(AFontsSection, 'UseDpi', Result.UseDpi);
    Result.Dpi := EnsureRange(Ini.ReadInteger(AFontsSection, 'Dpi', Result.Dpi), 72, 480);
    Result.FitDialogs := Ini.ReadBool(AFontsSection, 'FitDialogs',
      Result.FitDialogs);
    Version := Ini.ReadString(AFontsSection, 'DefaultsVersion', '');
    if (Version = '') and SameUiFontSettings(Result, LegacyUiFontDefaults) then
      Result := DefaultUiFontSettings;
  finally
    Ini.Free;
  end;
end;

procedure SaveUiFontSettings(const AFileName: string;
  const ASettings: TUiFontSettings;
  const AFontsSection: string; const ARulesSection: string);
var
  Ini: TMemIniFile;
  Index: Integer;
begin
  Ini := TMemIniFile.Create(AFileName, TEncoding.UTF8);
  try
    Ini.WriteString(AFontsSection, 'DefaultsVersion', UiFontsVersion);
    Ini.WriteString(AFontsSection, 'PanelName', ASettings.Panel.Name);
    Ini.WriteInteger(AFontsSection, 'PanelSize', EnsureRange(ASettings.Panel.Size, 6, 72));
    Ini.WriteBool(AFontsSection, 'PanelBold', ASettings.Panel.Bold);
    Ini.WriteString(AFontsSection, 'PanelColor', '#' + IntToHex(ASettings.Panel.Color, 8));
    Ini.WriteString(AFontsSection, 'MainName', ASettings.Main.Name);
    Ini.WriteInteger(AFontsSection, 'MainSize', EnsureRange(ASettings.Main.Size, 6, 72));
    Ini.WriteBool(AFontsSection, 'MainBold', ASettings.Main.Bold);
    Ini.WriteString(AFontsSection, 'MainColor', '#' + IntToHex(ASettings.Main.Color, 8));
    Ini.WriteString(AFontsSection, 'DialogName', ASettings.Dialog.Name);
    Ini.WriteInteger(AFontsSection, 'DialogSize', EnsureRange(ASettings.Dialog.Size, 6, 72));
    Ini.WriteBool(AFontsSection, 'DialogBold', ASettings.Dialog.Bold);
    Ini.WriteString(AFontsSection, 'DialogColor', '#' + IntToHex(ASettings.Dialog.Color, 8));
    WriteUiFontSpec(Ini, AFontsSection, 'Menu', ASettings.Menu);
    WriteUiFontSpec(Ini, AFontsSection, 'ActionBar', ASettings.ActionBar);
    WriteUiFontSpec(Ini, AFontsSection, 'Drives', ASettings.Drives);
    WriteUiFontSpec(Ini, AFontsSection, 'Bookmarks', ASettings.Bookmarks);
    WriteUiFontSpec(Ini, AFontsSection, 'QuickFolders', ASettings.QuickFolders);
    WriteUiFontSpec(Ini, AFontsSection, 'Folders', ASettings.Folders);
    WriteUiFontSpec(Ini, AFontsSection, 'Files', ASettings.Files);
    Ini.WriteInteger(ARulesSection, 'Count', Length(ASettings.FileTypeRules));
    for Index := 0 to High(ASettings.FileTypeRules) do
    begin
      Ini.WriteString(ARulesSection, 'Extension' + IntToStr(Index),
        ASettings.FileTypeRules[Index].Extension);
      WriteUiFontSpec(Ini, ARulesSection, 'Rule' + IntToStr(Index),
        ASettings.FileTypeRules[Index].Font);
    end;
    Ini.WriteBool(AFontsSection, 'UseDpi', ASettings.UseDpi);
    Ini.WriteInteger(AFontsSection, 'Dpi', EnsureRange(ASettings.Dpi, 72, 480));
    Ini.WriteBool(AFontsSection, 'FitDialogs', ASettings.FitDialogs);
    Ini.UpdateFile;
  finally
    Ini.Free;
  end;
end;

function LoadUiFontSettingsFor(const AFileName: string;
  ADark: Boolean): TUiFontSettings;
var
  Ini: TMemIniFile;
  HasDark: Boolean;
begin
  if not ADark then
    Exit(LoadUiFontSettings(AFileName));
  HasDark := False;
  if TFile.Exists(AFileName) then
  begin
    Ini := TMemIniFile.Create(AFileName, TEncoding.UTF8);
    try
      HasDark := Ini.ValueExists('FontsDark', 'PanelName');
    finally
      Ini.Free;
    end;
  end;
  if HasDark then
    Exit(LoadUiFontSettings(AFileName, 'FontsDark', 'FontRulesDark'));
  Result := LoadUiFontSettings(AFileName);
  ClearUiFontColors(Result);
end;

procedure SaveUiFontSettingsFor(const AFileName: string;
  const ASettings: TUiFontSettings; ADark: Boolean);
begin
  if ADark then
    SaveUiFontSettings(AFileName, ASettings, 'FontsDark', 'FontRulesDark')
  else
    SaveUiFontSettings(AFileName, ASettings);
end;

end.
