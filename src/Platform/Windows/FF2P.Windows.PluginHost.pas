unit FF2P.Windows.PluginHost;

interface

uses
  System.Generics.Collections,
  FF2P.Core.ArchiveFileSystem,
  FF2P.Core.Archives,
  FF2P.Core.FilePorts,
  FF2P.Core.Operations,
  FF2P.Windows.PluginApi,
  Winapi.Windows;

type
  TPluginKind = (pkWCX, pkWDX, pkWFX, pkWLX);

  IPluginRequestUI = interface
    function Request(APluginNr, ARequestType: Integer; const ATitle, AText: string;
      out AValue: string): Boolean;
  end;

  TWDXField = record
    Index: Integer;
    Name, Units: string;
    FieldType: Integer;
    Flags: Integer;
  end;

  TPluginEntry = class
  public
    Kind: TPluginKind;
    Name, FileName: string;
    Handle: HMODULE;
    Loaded: Boolean;
    LoadError: string;
    constructor Create(AKind: TPluginKind; const AName, AFileName: string);
    function Load: Boolean;
    procedure Unload;
  end;

  TWCXPlugin = class(TPluginEntry)
  private
    FOpenArchiveW: TWcxOpenArchiveW;
    FReadHeaderExW: TWcxReadHeaderExW;
    FProcessFileW: TWcxProcessFileW;
    FCloseArchive: TWcxCloseArchive;
    FSetProcessDataProcW: TWcxSetProcessDataProcW;
    FGetPackerCaps: TWcxGetPackerCaps;
    FPackFilesW: TWcxPackFilesW;
    FDeleteFilesW: TWcxDeleteFilesW;
  public
    function Load: Boolean; reintroduce;
    function Caps: Integer;
    function ListArchive(const AArchivePath: string;
      out AEntries: TArray<TArchiveEntry>): TOperationOutcome;
    function Extract(const AArchivePath, AInternalPath,
      ALocalPath: string): TOperationOutcome;
    function Pack(const AArchivePath, ASubPath, ASrcPath: string;
      const AItems: TArray<string>; AFlags: Integer): TOperationOutcome;
    function DeleteFiles(const AArchivePath: string;
      const AItems: TArray<string>): TOperationOutcome;
    function TestArchive(const AArchivePath: string): TOperationOutcome;
    class function IsDirectoryEntry(const AEntry: THeaderDataExW): Boolean;
    class function EntryModified(const AEntry: THeaderDataExW): TDateTime;
  end;

  TWDXPlugin = class(TPluginEntry)
  private
    FGetSupportedField: TWdxGetSupportedField;
    FGetValueW: TWdxGetValueW;
    FGetSupportedFieldFlags: TWdxGetSupportedFieldFlags;
    FSetDefaultParams: TWdxSetDefaultParams;
    FGetDetectString: TWdxGetDetectString;
    FFields: TArray<TWDXField>;
    FFieldsLoaded: Boolean;
  public
    constructor Create(const AName, AFileName: string);
    function Load: Boolean; reintroduce;
    function Fields: TArray<TWDXField>;
    function GetValue(const AFileName: string; AFieldIndex, AUnitIndex: Integer;
      out AValue: string; out AFieldType: Integer): Boolean;
    function MatchesValue(const AFileName: string; AFieldIndex: Integer;
      const AQuery: string; AMatchCase: Boolean): Boolean;
  end;

  TWLXPlugin = class(TPluginEntry)
  private
    FListLoadW: TWlxListLoadW;
    FListLoad: TWlxListLoad;
    FListLoadNextW: TWlxListLoadNextW;
    FListLoadNext: TWlxListLoadNext;
    FListCloseWindow: TWlxListCloseWindow;
    FListGetDetectString: TWlxListGetDetectString;
    FListSearchTextW: TWlxListSearchTextW;
    FListSearchText: TWlxListSearchText;
    FListSendCommand: TWlxListSendCommand;
    FDetectString: string;
    FDetectOverride: string;
    FDetectLoaded: Boolean;
  public
    constructor Create(const AName, AFileName: string);
    function Load: Boolean; reintroduce;
    function DetectString: string;
    procedure SetDetectOverride(const AValue: string);
    function MatchesFile(const AFileName: string): Boolean;
    function LoadView(AOwnerWindow: HWND; const AFileName: string;
      AShowFlags: Integer): NativeUInt;
    procedure CloseView(AView: NativeUInt);
    function LoadNext(AOwnerWindow: HWND; AView: NativeUInt;
      const AFileName: string; AShowFlags: Integer): Integer;
    function SearchText(AView: NativeUInt; const AText: string;
      ASearchParameter: Integer): Integer;
    function SendCommand(AView: NativeUInt; ACommand, AParameter: Integer): Integer;
  end;

  TWFXPlugin = class(TPluginEntry)
  private
    FFsInitW: TWfxFsInitW;
    FFsFindFirstW: TWfxFsFindFirstW;
    FFsFindNextW: TWfxFsFindNextW;
    FFsFindClose: TWfxFsFindClose;
    FFsGetFileW: TWfxFsGetFileW;
    FFsPutFileW: TWfxFsPutFileW;
    FFsDeleteFileW: TWfxFsDeleteFileW;
    FFsRemoveDirW: TWfxFsRemoveDirW;
    FFsMkDirW: TWfxFsMkDirW;
    FFsGetDefRootName: TWfxFsGetDefRootName;
    FFsSetCryptCallbackW: TWfxFsSetCryptCallbackW;
    FInitialized: Boolean;
  public
    constructor Create(const AName, AFileName: string);
    function Load: Boolean; reintroduce; virtual;
    function RootName: string; virtual;
    function List(const ARemotePath: string;
      out AEntries: TArray<TFileEntry>): TOperationOutcome; virtual;
    function GetFile(const ARemotePath, ALocalPath: string): Integer; virtual;
    function PutFile(const ALocalPath, ARemotePath: string): Integer; virtual;
    function DeleteFile(const ARemotePath: string): Boolean; virtual;
    function RemoveDir(const ARemotePath: string): Boolean; virtual;
    function MkDir(const ARemotePath: string): Boolean; virtual;
  end;

  TPluginHost = class
  private
    FPluginsRoot: string;
    FWCXPlugins: TObjectList<TWCXPlugin>;
    FWDXPlugins: TObjectList<TWDXPlugin>;
    FWFXPlugins: TObjectList<TWFXPlugin>;
    FWLXPlugins: TObjectList<TWLXPlugin>;
    FWLXPriority: TList<TWLXPlugin>;
    FArchiveExtensions: TDictionary<string, TWCXPlugin>;
    function SelectBinary(const APath: string): string;
    procedure ScanKind(const AFolder: string; AExtension: string;
      AKind: TPluginKind);
    procedure LoadWCXMap;
    procedure LoadWLXMap;
  public
    constructor Create(const ABaseDirectory: string);
    destructor Destroy; override;
    procedure Discover;
    procedure RegisterWFXPlugin(const APlugin: TWFXPlugin);
    procedure UnregisterWFXPlugin(const AName: string);
    function WCXForFile(const AArchivePath: string): TWCXPlugin;
    function WLXForFile(const AFileName: string): TWLXPlugin;
    function WFXForName(const AName: string): TWFXPlugin;
    function WCXPlugins: TArray<TWCXPlugin>;
    function WDXPlugins: TArray<TWDXPlugin>;
    function WFXPlugins: TArray<TWFXPlugin>;
    function WLXPlugins: TArray<TWLXPlugin>;
    function ArchiveExtensions: TArray<string>;
  end;

  TPluginArchiveCatalog = class(TInterfacedObject, IArchiveCatalog)
  private
    FHost: TPluginHost;
    FInner: IArchiveCatalog;
    function CachePath(const APlugin: TWCXPlugin; const AArchivePath: string): string;
  public
    constructor Create(const AHost: TPluginHost; const AInner: IArchiveCatalog);
    function ListEntries(const AArchivePath: string;
      out AEntries: TArray<TArchiveEntry>): TOperationOutcome;
    function Materialize(const AArchivePath, AInternalPath: string;
      AWholeArchive: Boolean; out ALocalPath: string): TOperationOutcome;
  end;

  TPluginArchiveEngine = class(TInterfacedObject, IArchiveEngine)
  private
    FHost: TPluginHost;
    FInner: IArchiveEngine;
  public
    constructor Create(const AHost: TPluginHost; const AInner: IArchiveEngine);
    function Pack(const ARequest: TArchivePackRequest): TOperationOutcome;
    function Extract(const ARequest: TArchiveExtractRequest): TOperationOutcome;
    function Test(const AArchivePath, APassword: string): TOperationOutcome;
    procedure SetProgressHandler(const AHandler: TArchiveProgressHandler);
  end;

  TWFXDirectoryReader = class(TInterfacedObject, IDirectoryReader)
  private
    FInner: IDirectoryReader;
    FHost: TPluginHost;
  public
    constructor Create(const AInner: IDirectoryReader; const AHost: TPluginHost);
    function List(const ADirectory: TFileLocation; const AContext: TOperationContext;
      out AEntries: TArray<TFileEntry>): TOperationOutcome;
  end;

function IsWFXPath(const APath: string): Boolean;
function ParseWFXPath(const APath: string;
  out APluginName, ARemotePath: string): Boolean;
procedure RegisterGlobalPluginHost(const AHost: TPluginHost);
function GlobalPluginHost: TPluginHost;
procedure RegisterPluginRequestUI(const AUI: IPluginRequestUI);

implementation

uses
  System.Classes,
  System.IniFiles,
  System.IOUtils,
  System.Masks,
  System.SysUtils,
  FF2P.Windows.Paths;

var
  GlobalHost: TPluginHost;
  GlobalRequestUI: IPluginRequestUI;
  WFXCryptPasswords: TDictionary<string, string>;

function ContinueProcess(FileName: PWideChar; Size: Longint): Longint; stdcall;
begin
  Result := 1;
end;

function HashPath(const APath: string): string;
var
  Index: Integer;
  Value: Cardinal;
begin
  Value := 2166136261;
  for Index := 1 to Length(APath) do
  begin
    Value := Value xor Ord(APath[Index]);
    Value := Value * 16777619;
  end;
  Result := IntToHex(Value, 8);
end;

constructor TPluginEntry.Create(AKind: TPluginKind; const AName, AFileName: string);
begin
  inherited Create;
  Kind := AKind;
  Name := AName;
  FileName := AFileName;
end;

function TPluginEntry.Load: Boolean;
begin
  if Loaded then
    Exit(True);
  if Handle = 0 then
    Handle := LoadLibraryExW(PWideChar(FileName), 0, LOAD_WITH_ALTERED_SEARCH_PATH);
  Loaded := Handle <> 0;
  if not Loaded then
    LoadError := SysErrorMessage(GetLastError);
  Result := Loaded;
end;

procedure TPluginEntry.Unload;
begin
  if Handle <> 0 then
  begin
    FreeLibrary(Handle);
    Handle := 0;
  end;
  Loaded := False;
end;

function TWCXPlugin.Load: Boolean;
begin
  if Loaded then
    Exit(True);
  if not inherited Load then
    Exit(False);
  FOpenArchiveW := TWcxOpenArchiveW(GetProcAddress(Handle, 'OpenArchiveW'));
  FReadHeaderExW := TWcxReadHeaderExW(GetProcAddress(Handle, 'ReadHeaderExW'));
  FProcessFileW := TWcxProcessFileW(GetProcAddress(Handle, 'ProcessFileW'));
  FCloseArchive := TWcxCloseArchive(GetProcAddress(Handle, 'CloseArchive'));
  FSetProcessDataProcW := TWcxSetProcessDataProcW(GetProcAddress(Handle,
    'SetProcessDataProcW'));
  FGetPackerCaps := TWcxGetPackerCaps(GetProcAddress(Handle, 'GetPackerCaps'));
  FPackFilesW := TWcxPackFilesW(GetProcAddress(Handle, 'PackFilesW'));
  FDeleteFilesW := TWcxDeleteFilesW(GetProcAddress(Handle, 'DeleteFilesW'));
  if not Assigned(FOpenArchiveW) or not Assigned(FReadHeaderExW) or
    not Assigned(FProcessFileW) or not Assigned(FCloseArchive) then
  begin
    LoadError := 'Required Unicode WCX entry points are missing';
    Unload;
    Exit(False);
  end;
  Result := True;
end;

function BuildWideList(const AItems: TArray<string>): string;
var
  Index: Integer;
begin
  Result := '';
  for Index := 0 to High(AItems) do
    Result := Result + AItems[Index] + #0;
  Result := Result + #0;
end;

function TWCXPlugin.Pack(const AArchivePath, ASubPath, ASrcPath: string;
  const AItems: TArray<string>; AFlags: Integer): TOperationOutcome;
var
  ArchiveName, SubPath, SourcePath, AddList: string;
  Code: Integer;
begin
  if not Load then
    Exit(TOperationOutcome.Create(osFailed, 'Cannot load WCX plugin: ' + LoadError));
  if not Assigned(FPackFilesW) then
    Exit(TOperationOutcome.Create(osFailed, 'WCX PackFilesW is not supported'));
  if Assigned(FSetProcessDataProcW) then
    FSetProcessDataProcW(High(TArcHandle), ContinueProcess);
  ArchiveName := AArchivePath;
  SubPath := ASubPath;
  SourcePath := ASrcPath;
  AddList := BuildWideList(AItems);
  Code := FPackFilesW(PWideChar(ArchiveName),
    PWideChar(SubPath), PWideChar(SourcePath), PWideChar(AddList), AFlags);
  if Code <> E_SUCCESS then
    Exit(TOperationOutcome.Create(osFailed,
      Format('WCX PackFiles failed (%d)', [Code])));
  Result := TOperationOutcome.Create(osSucceeded);
end;

function TWCXPlugin.DeleteFiles(const AArchivePath: string;
  const AItems: TArray<string>): TOperationOutcome;
var
  ArchiveName, DeleteList: string;
  Code: Integer;
begin
  if not Load then
    Exit(TOperationOutcome.Create(osFailed, 'Cannot load WCX plugin: ' + LoadError));
  if not Assigned(FDeleteFilesW) then
    Exit(TOperationOutcome.Create(osFailed, 'WCX DeleteFilesW is not supported'));
  if Assigned(FSetProcessDataProcW) then
    FSetProcessDataProcW(High(TArcHandle), ContinueProcess);
  ArchiveName := AArchivePath;
  DeleteList := BuildWideList(AItems);
  Code := FDeleteFilesW(PWideChar(ArchiveName), PWideChar(DeleteList));
  if Code <> E_SUCCESS then
    Exit(TOperationOutcome.Create(osFailed,
      Format('WCX DeleteFiles failed (%d)', [Code])));
  Result := TOperationOutcome.Create(osSucceeded);
end;

function TWCXPlugin.TestArchive(const AArchivePath: string): TOperationOutcome;
var
  OpenData: TOpenArchiveDataW;
  Header: THeaderDataExW;
  Handle: TArcHandle;
  Code: Integer;
  ArchiveName: string;
begin
  if not Load then
    Exit(TOperationOutcome.Create(osFailed, 'Cannot load WCX plugin: ' + LoadError));
  ArchiveName := AArchivePath;
  OpenData := Default(TOpenArchiveDataW);
  OpenData.ArcName := PWideChar(ArchiveName);
  OpenData.OpenMode := PK_OM_EXTRACT;
  Handle := FOpenArchiveW(OpenData);
  if (Handle = 0) or (Handle = High(TArcHandle)) then
    Exit(TOperationOutcome.Create(osFailed, 'WCX OpenArchive failed'));
  try
    if Assigned(FSetProcessDataProcW) then
      FSetProcessDataProcW(Handle, ContinueProcess);
    repeat
      Header := Default(THeaderDataExW);
      Code := FReadHeaderExW(Handle, Header);
      if Code = E_END_ARCHIVE then
        Break;
      if Code <> E_SUCCESS then
        Exit(TOperationOutcome.Create(osFailed,
          Format('WCX ReadHeaderEx failed (%d)', [Code])));
      if not IsDirectoryEntry(Header) then
      begin
        Code := FProcessFileW(Handle, PK_TEST, nil, Header.FileName);
        if Code <> E_SUCCESS then
          Exit(TOperationOutcome.Create(osFailed,
            Format('WCX ProcessFile test failed (%d)', [Code])));
      end;
    until False;
    Result := TOperationOutcome.Create(osSucceeded);
  finally
    try
      FCloseArchive(Handle);
    except
    end;
  end;
end;

function TWCXPlugin.Caps: Integer;
begin
  if not Load then
    Exit(0);
  if Assigned(FGetPackerCaps) then
    Result := FGetPackerCaps()
  else
    Result := 0;
end;

class function TWCXPlugin.IsDirectoryEntry(const AEntry: THeaderDataExW): Boolean;
begin
  Result := ((AEntry.FileAttr and FILE_ATTRIBUTE_DIRECTORY) <> 0) or
    (string(AEntry.FileName).EndsWith('\'));
end;

class function TWCXPlugin.EntryModified(const AEntry: THeaderDataExW): TDateTime;
var
  FileTime: TFileTime;
  SystemTime: TSystemTime;
begin
  Result := 0;
  if DosDateTimeToFileTime(Word(AEntry.FileTime shr 16),
    Word(AEntry.FileTime and $FFFF), FileTime) and
    FileTimeToSystemTime(FileTime, SystemTime) then
    Result := SystemTimeToDateTime(SystemTime);
end;

function TWCXPlugin.ListArchive(const AArchivePath: string;
  out AEntries: TArray<TArchiveEntry>): TOperationOutcome;
var
  OpenData: TOpenArchiveDataW;
  Header: THeaderDataExW;
  Handle: TArcHandle;
  Code: Integer;
  Entry: TArchiveEntry;
  List: TList<TArchiveEntry>;
  ArchiveName: string;
begin
  AEntries := nil;
  if not Load then
    Exit(TOperationOutcome.Create(osFailed, 'Cannot load WCX plugin: ' + LoadError));
  ArchiveName := AArchivePath;
  OpenData := Default(TOpenArchiveDataW);
  OpenData.ArcName := PWideChar(ArchiveName);
  OpenData.OpenMode := PK_OM_LIST;
  Handle := FOpenArchiveW(OpenData);
  if (Handle = 0) or (Handle = High(TArcHandle)) then
    Exit(TOperationOutcome.Create(osFailed, 'WCX OpenArchive failed'));
  List := TList<TArchiveEntry>.Create;
  try
    if Assigned(FSetProcessDataProcW) then
      FSetProcessDataProcW(Handle, ContinueProcess);
    repeat
      Header := Default(THeaderDataExW);
      Code := FReadHeaderExW(Handle, Header);
      if Code = E_END_ARCHIVE then
        Break;
      if Code <> E_SUCCESS then
      begin
        Result := TOperationOutcome.Create(osFailed,
          Format('WCX ReadHeaderEx failed (%d)', [Code]));
        Exit;
      end;
      Entry := Default(TArchiveEntry);
      Entry.Path := NormalizeArchiveInternalPath(string(Header.FileName));
      Entry.IsDirectory := IsDirectoryEntry(Header);
      Entry.SizeBytes := Header.UnpSize + (Int64(Header.UnpSizeHigh) shl 32);
      Entry.ModifiedAt := EntryModified(Header);
      Entry.Encrypted := (Header.Flags and $04) <> 0;
      List.Add(Entry);
      if Assigned(FProcessFileW) then
        FProcessFileW(Handle, PK_SKIP, nil, Header.FileName);
    until False;
    AEntries := List.ToArray;
    Result := TOperationOutcome.Create(osSucceeded);
  finally
    try
      FCloseArchive(Handle);
    except
    end;
    List.Free;
  end;
end;

function TWCXPlugin.Extract(const AArchivePath, AInternalPath,
  ALocalPath: string): TOperationOutcome;
var
  OpenData: TOpenArchiveDataW;
  Header: THeaderDataExW;
  Handle: TArcHandle;
  Code: Integer;
  ArchiveName, Destination, Internal: string;
  Found: Boolean;
begin
  if not Load then
    Exit(TOperationOutcome.Create(osFailed, 'Cannot load WCX plugin: ' + LoadError));
  ArchiveName := AArchivePath;
  Internal := NormalizeArchiveInternalPath(AInternalPath);
  Destination := ExcludeTrailingPathDelimiter(ALocalPath);
  OpenData := Default(TOpenArchiveDataW);
  OpenData.ArcName := PWideChar(ArchiveName);
  OpenData.OpenMode := PK_OM_EXTRACT;
  Handle := FOpenArchiveW(OpenData);
  if (Handle = 0) or (Handle = High(TArcHandle)) then
    Exit(TOperationOutcome.Create(osFailed, 'WCX OpenArchive failed'));
  Found := False;
  try
    if Assigned(FSetProcessDataProcW) then
      FSetProcessDataProcW(Handle, ContinueProcess);
    repeat
      Header := Default(THeaderDataExW);
      Code := FReadHeaderExW(Handle, Header);
      if Code = E_END_ARCHIVE then
        Break;
      if Code <> E_SUCCESS then
        Exit(TOperationOutcome.Create(osFailed,
          Format('WCX ReadHeaderEx failed (%d)', [Code])));
      if SameText(NormalizeArchiveInternalPath(string(Header.FileName)), Internal) then
      begin
        if IsDirectoryEntry(Header) then
        begin
          TDirectory.CreateDirectory(Destination);
          Found := True;
          Continue;
        end;
        if ExtractFileDir(Destination) <> '' then
          TDirectory.CreateDirectory(ExtractFileDir(Destination));
        Code := FProcessFileW(Handle, PK_EXTRACT, nil, PWideChar(Destination));
        if Code <> E_SUCCESS then
          Exit(TOperationOutcome.Create(osFailed,
            Format('WCX ProcessFile failed (%d)', [Code])));
        Found := True;
        Break;
      end
      else if Assigned(FProcessFileW) then
        FProcessFileW(Handle, PK_SKIP, nil, Header.FileName);
    until False;
    if Found and (TFile.Exists(Destination) or TDirectory.Exists(Destination)) then
      Result := TOperationOutcome.Create(osSucceeded)
    else
      Result := TOperationOutcome.Create(osFailed, 'Archive entry was not extracted');
  finally
    try
      FCloseArchive(Handle);
    except
    end;
  end;
end;

constructor TWDXPlugin.Create(const AName, AFileName: string);
begin
  inherited Create(pkWDX, AName, AFileName);
end;

function TWDXPlugin.Load: Boolean;
var
  Params: TContentDefaultParamStruct;
  IniName: string;
begin
  if Loaded then
    Exit(True);
  if not inherited Load then
    Exit(False);
  FGetSupportedField := TWdxGetSupportedField(GetProcAddress(Handle,
    'ContentGetSupportedField'));
  FGetValueW := TWdxGetValueW(GetProcAddress(Handle, 'ContentGetValueW'));
  FGetSupportedFieldFlags := TWdxGetSupportedFieldFlags(GetProcAddress(Handle,
    'ContentGetSupportedFieldFlags'));
  FSetDefaultParams := TWdxSetDefaultParams(GetProcAddress(Handle,
    'ContentSetDefaultParams'));
  FGetDetectString := TWdxGetDetectString(GetProcAddress(Handle,
    'ContentGetDetectString'));
  if not Assigned(FGetSupportedField) or not Assigned(FGetValueW) then
  begin
    LoadError := 'Required WDX entry points are missing';
    Unload;
    Exit(False);
  end;
  if Assigned(FSetDefaultParams) then
  begin
    Params := Default(TContentDefaultParamStruct);
    Params.Size := SizeOf(Params);
    Params.PluginInterfaceVersionLow := 0;
    Params.PluginInterfaceVersionHi := 0;
    IniName := ChangeFileExt(FileName, '.ini');
    if Length(IniName) >= SizeOf(Params.DefaultIniName) then
      IniName := Copy(IniName, 1, SizeOf(Params.DefaultIniName) - 1);
    StrPLCopy(PAnsiChar(@Params.DefaultIniName[0]), AnsiString(IniName),
      SizeOf(Params.DefaultIniName));
    FSetDefaultParams(@Params);
  end;
  Result := True;
end;

function TWDXPlugin.Fields: TArray<TWDXField>;
var
  Index, FieldType, Flags: Integer;
  FieldName: array[0..1023] of AnsiChar;
  Units: array[0..1023] of AnsiChar;
  Field: TWDXField;
begin
  if FFieldsLoaded then
    Exit(FFields);
  FFields := nil;
  if Load then
  begin
    Index := 0;
    repeat
      FieldName[0] := #0;
      Units[0] := #0;
      FieldType := FGetSupportedField(Index, @FieldName[0], @Units[0],
        SizeOf(FieldName));
      if FieldType = ft_nomorefields then
        Break;
      if FieldType < 0 then
        Break;
      Flags := 0;
      if Assigned(FGetSupportedFieldFlags) then
        Flags := FGetSupportedFieldFlags(Index);
      Field := Default(TWDXField);
      Field.Index := Index;
      Field.Name := string(AnsiString(FieldName));
      Field.Units := string(AnsiString(Units));
      Field.FieldType := FieldType;
      Field.Flags := Flags;
      FFields := FFields + [Field];
      Inc(Index);
    until Index > 4096;
  end;
  FFieldsLoaded := True;
  Result := FFields;
end;

function TWDXPlugin.GetValue(const AFileName: string; AFieldIndex, AUnitIndex: Integer;
  out AValue: string; out AFieldType: Integer): Boolean;
var
  Buffer: array[0..8191] of Byte;
  FileName: string;
  Value: PWideChar;
  Code: Integer;
begin
  AValue := '';
  AFieldType := 0;
  if not Load then
    Exit(False);
  FileName := AFileName;
  FillChar(Buffer, SizeOf(Buffer), 0);
  Code := FGetValueW(PWideChar(FileName), AFieldIndex, AUnitIndex,
    @Buffer[0], SizeOf(Buffer), 0);
  AFieldType := Code;
  if Code < 0 then
    Exit(False);
  case Code of
    ft_stringw, ft_fulltextw:
      begin
        Value := PWideChar(@Buffer[0]);
        AValue := string(Value);
        Result := True;
      end;
    ft_string, ft_fulltext:
      begin
        AValue := string(AnsiString(PAnsiChar(@Buffer[0])));
        Result := True;
      end;
    ft_numeric_32:
      begin
        AValue := IntToStr(PInteger(@Buffer[0])^);
        Result := True;
      end;
    ft_numeric_64:
      begin
        AValue := IntToStr(PInt64(@Buffer[0])^);
        Result := True;
      end;
    ft_numeric_floating:
      begin
        AValue := FloatToStr(PDouble(@Buffer[0])^);
        Result := True;
      end;
    ft_boolean:
      begin
        AValue := BoolToStr(PInteger(@Buffer[0])^ <> 0, True);
        Result := True;
      end;
  else
    Result := False;
  end;
end;

function TWDXPlugin.MatchesValue(const AFileName: string; AFieldIndex: Integer;
  const AQuery: string; AMatchCase: Boolean): Boolean;
var
  Value: string;
  FieldType: Integer;
begin
  if not GetValue(AFileName, AFieldIndex, 0, Value, FieldType) then
    Exit(False);
  if AQuery = '' then
    Exit(Value <> '');
  if AMatchCase then
    Result := Pos(AQuery, Value) > 0
  else
    Result := Pos(LowerCase(AQuery), LowerCase(Value)) > 0;
end;

constructor TWLXPlugin.Create(const AName, AFileName: string);
begin
  inherited Create(pkWLX, AName, AFileName);
end;

function TWLXPlugin.Load: Boolean;
begin
  if Loaded then
    Exit(True);
  if not inherited Load then
    Exit(False);
  FListLoadW := TWlxListLoadW(GetProcAddress(Handle, 'ListLoadW'));
  FListLoad := TWlxListLoad(GetProcAddress(Handle, 'ListLoad'));
  FListLoadNextW := TWlxListLoadNextW(GetProcAddress(Handle, 'ListLoadNextW'));
  FListLoadNext := TWlxListLoadNext(GetProcAddress(Handle, 'ListLoadNext'));
  FListCloseWindow := TWlxListCloseWindow(GetProcAddress(Handle, 'ListCloseWindow'));
  FListGetDetectString := TWlxListGetDetectString(GetProcAddress(Handle,
    'ListGetDetectString'));
  FListSearchTextW := TWlxListSearchTextW(GetProcAddress(Handle,
    'ListSearchTextW'));
  FListSearchText := TWlxListSearchText(GetProcAddress(Handle,
    'ListSearchText'));
  FListSendCommand := TWlxListSendCommand(GetProcAddress(Handle,
    'ListSendCommand'));
  if (not Assigned(FListLoadW) and not Assigned(FListLoad)) or
    not Assigned(FListCloseWindow) then
  begin
    LoadError := 'Required WLX entry points are missing';
    Unload;
    Exit(False);
  end;
  Result := True;
end;

function TWLXPlugin.DetectString: string;
var
  Buffer: array[0..4095] of AnsiChar;
begin
  if FDetectOverride <> '' then
  begin
    FDetectLoaded := True;
    Exit(FDetectOverride);
  end;
  if FDetectLoaded then
    Exit(FDetectString);
  FDetectString := '';
  FDetectLoaded := True;
  if Load and Assigned(FListGetDetectString) then
  begin
    FillChar(Buffer, SizeOf(Buffer), 0);
    FListGetDetectString(@Buffer[0], SizeOf(Buffer));
    FDetectString := string(AnsiString(Buffer));
  end;
  Result := FDetectString;
end;

procedure TWLXPlugin.SetDetectOverride(const AValue: string);
begin
  FDetectOverride := AValue;
  FDetectLoaded := True;
  FDetectString := AValue;
end;

function TWLXPlugin.MatchesFile(const AFileName: string): Boolean;
var
  Detect, Extension: string;
begin
  Extension := UpperCase(ExtractFileExt(AFileName));
  if Extension = '' then
    Exit(False);
  Detect := UpperCase(DetectString);
  Result := (Pos('EXT="' + Extension + '"', Detect) > 0) or
    (Pos('EXT="*"', Detect) > 0);
end;

function TWLXPlugin.LoadView(AOwnerWindow: HWND; const AFileName: string;
  AShowFlags: Integer): NativeUInt;
var
  FileName: string;
begin
  Result := 0;
  if not Load then
    Exit;
  FileName := AFileName;
  if Assigned(FListLoadW) then
    Result := FListLoadW(AOwnerWindow, PWideChar(FileName), AShowFlags)
  else if Assigned(FListLoad) then
    Result := FListLoad(AOwnerWindow, PAnsiChar(AnsiString(FileName)), AShowFlags);
end;

procedure TWLXPlugin.CloseView(AView: NativeUInt);
begin
  if Load and Assigned(FListCloseWindow) and (AView <> 0) then
    FListCloseWindow(AView);
end;

function TWLXPlugin.LoadNext(AOwnerWindow: HWND; AView: NativeUInt;
  const AFileName: string; AShowFlags: Integer): Integer;
var
  FileName: string;
begin
  if not Load or ((not Assigned(FListLoadNextW)) and
    (not Assigned(FListLoadNext))) then
    Exit(LISTPLUGIN_ERROR);
  FileName := AFileName;
  if Assigned(FListLoadNextW) then
    Result := FListLoadNextW(AOwnerWindow, AView, PWideChar(FileName), AShowFlags)
  else
    Result := FListLoadNext(AOwnerWindow, AView, PAnsiChar(AnsiString(FileName)),
      AShowFlags);
end;

function TWLXPlugin.SearchText(AView: NativeUInt; const AText: string;
  ASearchParameter: Integer): Integer;
var
  Text: string;
begin
  if not Load or ((not Assigned(FListSearchTextW)) and
    (not Assigned(FListSearchText))) then
    Exit(LISTPLUGIN_ERROR);
  Text := AText;
  if Assigned(FListSearchTextW) then
    Result := FListSearchTextW(AView, PWideChar(Text), ASearchParameter)
  else
    Result := FListSearchText(AView, PAnsiChar(AnsiString(Text)), ASearchParameter);
end;

function TWLXPlugin.SendCommand(AView: NativeUInt; ACommand, AParameter: Integer): Integer;
begin
  if not Load or not Assigned(FListSendCommand) then
    Exit(LISTPLUGIN_ERROR);
  Result := FListSendCommand(AView, ACommand, AParameter);
end;

function WFXProgress(PluginNr: Integer; SourceName, TargetName: PWideChar;
  PercentDone: Integer): Integer; stdcall;
begin
  Result := 0;
end;

procedure WFXLog(PluginNr, MsgType: Integer; LogString: PWideChar); stdcall;
begin
end;

function WFXRequest(PluginNr, RequestType: Integer; CustomTitle, CustomText,
  ReturnedText: PWideChar; MaxLen: Integer): BOOL; stdcall;
var
  Title, Text, Value: string;
  UI: IPluginRequestUI;
  Accepted: Boolean;
begin
  Result := False;
  UI := GlobalRequestUI;
  if not Assigned(UI) then
    Exit;
  if CustomTitle <> nil then
    Title := string(CustomTitle)
  else
    Title := '';
  if CustomText <> nil then
    Text := string(CustomText)
  else
    Text := '';
  Value := '';
  Accepted := False;
  if TThread.CurrentThread.ThreadID = MainThreadID then
    Accepted := UI.Request(PluginNr, RequestType, Title, Text, Value)
  else
    TThread.Synchronize(nil,
      procedure
      begin
        Accepted := UI.Request(PluginNr, RequestType, Title, Text, Value);
      end);
  Result := Accepted;
  if Result and (ReturnedText <> nil) and (MaxLen > 0) then
    StrPLCopy(ReturnedText, Value, MaxLen);
end;

function WFXCrypt(PluginNr, CryptoNumber, Mode: Integer;
  ConnectionName, Password: PWideChar; MaxLen: Integer): Integer; stdcall;
var
  Key, Value: string;
begin
  Result := 0;
  if WFXCryptPasswords = nil then
    WFXCryptPasswords := TDictionary<string, string>.Create;
  Key := IntToStr(PluginNr) + '|' + IntToStr(CryptoNumber) + '|';
  if ConnectionName <> nil then
    Key := Key + string(ConnectionName);
  case Mode of
    1:
      begin
        if Password <> nil then
          Value := string(Password)
        else
          Value := '';
        WFXCryptPasswords.AddOrSetValue(Key, Value);
        Result := 1;
      end;
    2, 3:
      begin
        if WFXCryptPasswords.TryGetValue(Key, Value) and (Password <> nil) then
        begin
          StrPLCopy(Password, Value, MaxLen);
          Result := 1;
        end;
      end;
    6:
      begin
        WFXCryptPasswords.Remove(Key);
        Result := 1;
      end;
  end;
end;

constructor TWFXPlugin.Create(const AName, AFileName: string);
begin
  inherited Create(pkWFX, AName, AFileName);
end;

function TWFXPlugin.Load: Boolean;
begin
  if Loaded then
    Exit(True);
  if not inherited Load then
    Exit(False);
  FFsInitW := TWfxFsInitW(GetProcAddress(Handle, 'FsInitW'));
  FFsFindFirstW := TWfxFsFindFirstW(GetProcAddress(Handle, 'FsFindFirstW'));
  FFsFindNextW := TWfxFsFindNextW(GetProcAddress(Handle, 'FsFindNextW'));
  FFsFindClose := TWfxFsFindClose(GetProcAddress(Handle, 'FsFindClose'));
  FFsGetFileW := TWfxFsGetFileW(GetProcAddress(Handle, 'FsGetFileW'));
  FFsPutFileW := TWfxFsPutFileW(GetProcAddress(Handle, 'FsPutFileW'));
  FFsDeleteFileW := TWfxFsDeleteFileW(GetProcAddress(Handle, 'FsDeleteFileW'));
  FFsRemoveDirW := TWfxFsRemoveDirW(GetProcAddress(Handle, 'FsRemoveDirW'));
  FFsMkDirW := TWfxFsMkDirW(GetProcAddress(Handle, 'FsMkDirW'));
  FFsGetDefRootName := TWfxFsGetDefRootName(GetProcAddress(Handle,
    'FsGetDefRootName'));
  FFsSetCryptCallbackW := TWfxFsSetCryptCallbackW(GetProcAddress(Handle,
    'FsSetCryptCallbackW'));
  if not Assigned(FFsInitW) or not Assigned(FFsFindFirstW) or
    not Assigned(FFsFindNextW) or not Assigned(FFsFindClose) then
  begin
    LoadError := 'Required Unicode WFX entry points are missing';
    Unload;
    Exit(False);
  end;
  FFsInitW(1, @WFXProgress, @WFXLog, @WFXRequest);
  if Assigned(FFsSetCryptCallbackW) then
    FFsSetCryptCallbackW(@WFXCrypt, 1, 0);
  FInitialized := True;
  Result := True;
end;

function TWFXPlugin.RootName: string;
var
  Buffer: array[0..259] of AnsiChar;
begin
  if Load and Assigned(FFsGetDefRootName) then
  begin
    FillChar(Buffer, SizeOf(Buffer), 0);
    FFsGetDefRootName(@Buffer[0], SizeOf(Buffer));
    Result := string(AnsiString(Buffer));
    if Result <> '' then
      Exit;
  end;
  Result := Name;
end;

function TWFXPlugin.List(const ARemotePath: string;
  out AEntries: TArray<TFileEntry>): TOperationOutcome;
var
  FindData: TWfxFindDataW;
  Handle: TPluginHandle;
  Path: string;
  Entry: TFileEntry;
  Index: Integer;
  RootNameValue: string;
  ChildPath: string;
begin
  AEntries := nil;
  if not Load then
    Exit(TOperationOutcome.Create(osFailed, 'Cannot load WFX plugin: ' + LoadError));
  Path := ARemotePath;
  if Path = '' then
    Path := '\';
  FillChar(FindData, SizeOf(FindData), 0);
  Handle := FFsFindFirstW(PWideChar(Path), FindData);
  if (Handle = 0) or (Handle = High(TPluginHandle)) then
    Exit(TOperationOutcome.Create(osFailed, 'WFX FsFindFirst failed'));
  RootNameValue := Name;
  try
    repeat
      Entry := Default(TFileEntry);
      Entry.Name := string(FindData.cFileName);
      if (Entry.Name = '') or (Entry.Name = '.') or (Entry.Name = '..') then
      begin
        if not FFsFindNextW(Handle, FindData) then
          Break;
        Continue;
      end;
      Entry.IsDirectory := (FindData.dwFileAttributes and FILE_ATTRIBUTE_DIRECTORY) <> 0;
      Entry.SizeBytes := FindData.nFileSizeLow +
        (Int64(FindData.nFileSizeHigh) shl 32);
      if Path.EndsWith('\') then
        ChildPath := Path + Entry.Name
      else
        ChildPath := Path + '\' + Entry.Name;
      Entry.Location.ProviderId := 'wfx';
      Entry.Location.Path := 'wfx:' + RootNameValue + ChildPath;
      AEntries := AEntries + [Entry];
      if not FFsFindNextW(Handle, FindData) then
        Break;
    until False;
    Result := TOperationOutcome.Create(osSucceeded);
  finally
    FFsFindClose(Handle);
  end;
end;

function IsWFXPath(const APath: string): Boolean;
begin
  Result := LowerCase(APath).StartsWith('wfx:');
end;

function ParseWFXPath(const APath: string;
  out APluginName, ARemotePath: string): Boolean;
var
  Remainder: string;
  Position: Integer;
begin
  Result := False;
  APluginName := '';
  ARemotePath := '';
  if not IsWFXPath(APath) then
    Exit;
  Remainder := Copy(APath, 5, MaxInt);
  Position := Pos('\', Remainder);
  if Position > 0 then
  begin
    APluginName := Copy(Remainder, 1, Position - 1);
    ARemotePath := Copy(Remainder, Position, MaxInt);
  end
  else
    APluginName := Remainder;
  if ARemotePath = '' then
    ARemotePath := '\';
  Result := APluginName <> '';
end;

procedure RegisterGlobalPluginHost(const AHost: TPluginHost);
begin
  GlobalHost := AHost;
end;

procedure RegisterPluginRequestUI(const AUI: IPluginRequestUI);
begin
  GlobalRequestUI := AUI;
end;

function GlobalPluginHost: TPluginHost;
begin
  Result := GlobalHost;
end;

constructor TWFXDirectoryReader.Create(const AInner: IDirectoryReader;
  const AHost: TPluginHost);
begin
  inherited Create;
  FInner := AInner;
  FHost := AHost;
end;

function TWFXDirectoryReader.List(const ADirectory: TFileLocation;
  const AContext: TOperationContext; out AEntries: TArray<TFileEntry>): TOperationOutcome;
var
  PluginName, RemotePath: string;
  Plugin: TWFXPlugin;
begin
  AEntries := nil;
  if not IsWFXPath(ADirectory.Path) then
    Exit(FInner.List(ADirectory, AContext, AEntries));
  if not ParseWFXPath(ADirectory.Path, PluginName, RemotePath) then
    Exit(TOperationOutcome.Create(osFailed, 'Invalid WFX path'));
  if not Assigned(FHost) then
    Exit(TOperationOutcome.Create(osFailed, 'WFX host is unavailable'));
  Plugin := FHost.WFXForName(PluginName);
  if not Assigned(Plugin) then
    Exit(TOperationOutcome.Create(osFailed, 'WFX plugin is not loaded: ' + PluginName));
  Result := Plugin.List(RemotePath, AEntries);
end;

function TWFXPlugin.GetFile(const ARemotePath, ALocalPath: string): Integer;
var
  Remote, Local: string;
begin
  if not Load or not Assigned(FFsGetFileW) then
    Exit(FS_FILE_NOTSUPPORTED);
  Remote := ARemotePath;
  Local := ALocalPath;
  Result := FFsGetFileW(PWideChar(Remote), PWideChar(Local),
    FS_COPYFLAGS_OVERWRITE, nil);
end;

function TWFXPlugin.PutFile(const ALocalPath, ARemotePath: string): Integer;
var
  Remote, Local: string;
begin
  if not Load or not Assigned(FFsPutFileW) then
    Exit(FS_FILE_NOTSUPPORTED);
  Remote := ARemotePath;
  Local := ALocalPath;
  Result := FFsPutFileW(PWideChar(Local), PWideChar(Remote),
    FS_COPYFLAGS_OVERWRITE);
end;

function TWFXPlugin.DeleteFile(const ARemotePath: string): Boolean;
var
  Remote: string;
begin
  if not Load or not Assigned(FFsDeleteFileW) then
    Exit(False);
  Remote := ARemotePath;
  Result := FFsDeleteFileW(PWideChar(Remote));
end;

function TWFXPlugin.RemoveDir(const ARemotePath: string): Boolean;
var
  Remote: string;
begin
  if not Load or not Assigned(FFsRemoveDirW) then
    Exit(False);
  Remote := ARemotePath;
  Result := FFsRemoveDirW(PWideChar(Remote));
end;

function TWFXPlugin.MkDir(const ARemotePath: string): Boolean;
var
  Remote: string;
begin
  if not Load or not Assigned(FFsMkDirW) then
    Exit(False);
  Remote := ARemotePath;
  Result := FFsMkDirW(PWideChar(Remote));
end;

constructor TPluginHost.Create(const ABaseDirectory: string);
begin
  inherited Create;
  FPluginsRoot := TPath.Combine(ABaseDirectory, 'Modules\Plugins');
  FWCXPlugins := TObjectList<TWCXPlugin>.Create;
  FWDXPlugins := TObjectList<TWDXPlugin>.Create;
  FWFXPlugins := TObjectList<TWFXPlugin>.Create;
  FWLXPlugins := TObjectList<TWLXPlugin>.Create;
  FWLXPriority := TList<TWLXPlugin>.Create;
  FArchiveExtensions := TDictionary<string, TWCXPlugin>.Create;
end;

destructor TPluginHost.Destroy;
begin
  FArchiveExtensions.Free;
  FWLXPlugins.Free;
  FWLXPriority.Free;
  FWFXPlugins.Free;
  FWDXPlugins.Free;
  FWCXPlugins.Free;
  inherited;
end;

function TPluginHost.SelectBinary(const APath: string): string;
var
  Extension: string;
begin
  Result := APath;
  Extension := LowerCase(ExtractFileExt(APath));
  if SizeOf(Pointer) = 8 then
  begin
    if Extension.EndsWith('64') then
      Exit;
    if Extension.StartsWith('.') and (Length(Extension) > 1) then
    begin
      Result := ChangeFileExt(APath, Extension + '64');
      if not TFile.Exists(Result) then
        Result := '';
    end;
  end
  else
  begin
    if Extension.EndsWith('64') then
    begin
      Result := Copy(APath, 1, Length(APath) - 2);
      if not TFile.Exists(Result) then
        Result := '';
    end;
  end;
end;

procedure TPluginHost.ScanKind(const AFolder: string; AExtension: string;
  AKind: TPluginKind);
var
  Path: string;
  Entry: TPluginEntry;
  Name: string;
begin
  if not TDirectory.Exists(AFolder) then
    Exit;
  for Path in TDirectory.GetFiles(AFolder, '*' + AExtension, TSearchOption.soAllDirectories) do
  begin
    Name := ExtractFileName(Path);
    if AExtension.EndsWith('64') then
      Name := Copy(Name, 1, Length(Name) - 2);
    Name := ChangeFileExt(Name, '');
    Entry := TPluginEntry.Create(AKind, Name, Path);
    case AKind of
      pkWDX:
        begin
          Entry.Free;
          FWDXPlugins.Add(TWDXPlugin.Create(Name, Path));
        end;
      pkWFX:
        begin
          Entry.Free;
          FWFXPlugins.Add(TWFXPlugin.Create(Name, Path));
        end;
      pkWLX:
        begin
          Entry.Free;
          FWLXPlugins.Add(TWLXPlugin.Create(Name, Path));
        end;
    else
      Entry.Free;
    end;
  end;
end;

procedure TPluginHost.LoadWCXMap;
var
  Ini: TMemIniFile;
  Names: TStringList;
  Section, Name, Value, Path, Extension: string;
  Index: Integer;
  Plugin: TWCXPlugin;
  Existing: TWCXPlugin;
  HasEntries: Boolean;
begin
  Section := 'PackerPlugins64';
  if not TFile.Exists(TPath.Combine(FPluginsRoot, 'plugin-map.ini')) then
    Exit;
  Ini := TMemIniFile.Create(TPath.Combine(FPluginsRoot, 'plugin-map.ini'));
  Names := TStringList.Create;
  try
    Ini.ReadSection(Section, Names);
    HasEntries := False;
    for Index := 0 to Names.Count - 1 do
      if not SameText(Names[Index], 'exts') and
        not Names[Index].StartsWith('$') then
      begin
        HasEntries := True;
        Break;
      end;
    if not HasEntries then
    begin
      Section := 'PackerPlugins';
      Ini.ReadSection(Section, Names);
    end;
    for Index := 0 to Names.Count - 1 do
    begin
      Name := Names[Index];
      if SameText(Name, 'exts') or Name.StartsWith('$') then
        Continue;
      // ISO.wcx64 faults during extraction. Keep listing, viewing, launching and
      // rebuilding on the same native archive backend, even with a TC map installed.
      if SameText(Name, ArchiveFormatExtension(afIso)) then
        Continue;
      Value := Ini.ReadString(Section, Name, '');
      if Value = '' then
        Continue;
      Path := Trim(Copy(Value, Pos(',', Value) + 1, MaxInt));
      if Path = '' then
        Continue;
      Path := StringReplace(Path, '%COMMANDER_PATH%\Plugins\', '',
        [rfIgnoreCase]);
      if not TFile.Exists(Path) then
        Path := TPath.Combine(FPluginsRoot, Path);
      Path := SelectBinary(Path);
      if Path = '' then
        Continue;
      if not FArchiveExtensions.TryGetValue(LowerCase(Name), Existing) then
        Existing := nil;
      if Assigned(Existing) then
        FArchiveExtensions.AddOrSetValue(LowerCase(Name), Existing)
      else
      begin
        Plugin := nil;
        for Existing in FWCXPlugins do
          if SameText(Existing.FileName, Path) then
          begin
            Plugin := Existing;
            Break;
          end;
        if not Assigned(Plugin) then
        begin
          Plugin := TWCXPlugin.Create(pkWCX, ChangeFileExt(ExtractFileName(Path), ''),
            Path);
          FWCXPlugins.Add(Plugin);
        end;
        FArchiveExtensions.AddOrSetValue(LowerCase(Name), Plugin);
      end;
    end;
  finally
    Names.Free;
    Ini.Free;
  end;
end;

procedure TPluginHost.LoadWLXMap;
var
  Ini: TMemIniFile;
  Names: TStringList;
  Section, Name, Value, Path, DetectText: string;
  Index, Number: Integer;
  Plugin, Existing: TWLXPlugin;
  HasEntries: Boolean;
begin
  if not TFile.Exists(TPath.Combine(FPluginsRoot, 'plugin-map.ini')) then
    Exit;
  Ini := TMemIniFile.Create(TPath.Combine(FPluginsRoot, 'plugin-map.ini'));
  Names := TStringList.Create;
  try
    Section := 'ListerPlugins64';
    Ini.ReadSection(Section, Names);
    HasEntries := False;
    for Index := 0 to Names.Count - 1 do
      if TryStrToInt(Names[Index], Number) then
      begin
        HasEntries := True;
        Break;
      end;
    if not HasEntries then
    begin
      Section := 'ListerPlugins';
      Names.Clear;
      Ini.ReadSection(Section, Names);
    end;
    for Index := 0 to Names.Count - 1 do
    begin
      Name := Names[Index];
      if not TryStrToInt(Name, Number) then
        Continue;
      Value := Ini.ReadString(Section, Name, '');
      if Value = '' then
        Continue;
      Path := StringReplace(Value, '%COMMANDER_PATH%\Plugins\', '',
        [rfIgnoreCase]);
      if not TFile.Exists(Path) then
        Path := TPath.Combine(FPluginsRoot, Path);
      Path := SelectBinary(Path);
      if Path = '' then
        Continue;
      Plugin := nil;
      for Existing in FWLXPlugins do
        if SameText(Existing.FileName, Path) then
        begin
          Plugin := Existing;
          Break;
        end;
      if not Assigned(Plugin) then
      begin
        Plugin := TWLXPlugin.Create(ChangeFileExt(ExtractFileName(Path), ''),
          Path);
        FWLXPlugins.Add(Plugin);
      end;
      DetectText := Ini.ReadString(Section, Name + '_detect', '');
      if DetectText <> '' then
        Plugin.SetDetectOverride(DetectText);
      if FWLXPriority.IndexOf(Plugin) < 0 then
        FWLXPriority.Add(Plugin);
    end;
  finally
    Names.Free;
    Ini.Free;
  end;
end;

procedure TPluginHost.Discover;
begin
  LoadWCXMap;
  if SizeOf(Pointer) = 8 then
  begin
    ScanKind(TPath.Combine(FPluginsRoot, 'wdx'), '.wdx64', pkWDX);
    ScanKind(TPath.Combine(FPluginsRoot, 'wfx'), '.wfx64', pkWFX);
    ScanKind(TPath.Combine(FPluginsRoot, 'wlx'), '.wlx64', pkWLX);
  end
  else
  begin
    ScanKind(TPath.Combine(FPluginsRoot, 'wdx'), '.wdx', pkWDX);
    ScanKind(TPath.Combine(FPluginsRoot, 'wfx'), '.wfx', pkWFX);
    ScanKind(TPath.Combine(FPluginsRoot, 'wlx'), '.wlx', pkWLX);
  end;
  LoadWLXMap;
end;

procedure TPluginHost.RegisterWFXPlugin(const APlugin: TWFXPlugin);
begin
  if Assigned(APlugin) then
    FWFXPlugins.Add(APlugin);
end;

procedure TPluginHost.UnregisterWFXPlugin(const AName: string);
var
  Index: Integer;
begin
  for Index := 0 to FWFXPlugins.Count - 1 do
    if SameText(FWFXPlugins[Index].Name, AName) then
    begin
      FWFXPlugins.Delete(Index);
      Exit;
    end;
end;

function TPluginHost.WCXForFile(const AArchivePath: string): TWCXPlugin;
var
  Extension: string;
begin
  Extension := LowerCase(ExtractFileExt(AArchivePath));
  if Extension.StartsWith('.') then
    Delete(Extension, 1, 1);
  if not FArchiveExtensions.TryGetValue(Extension, Result) then
    Result := nil;
end;

function TPluginHost.WLXForFile(const AFileName: string): TWLXPlugin;
var
  Plugin: TWLXPlugin;
begin
  for Plugin in FWLXPriority do
    if Plugin.MatchesFile(AFileName) then
      Exit(Plugin);
  for Plugin in FWLXPlugins do
    if Plugin.MatchesFile(AFileName) then
      Exit(Plugin);
  Result := nil;
end;

function TPluginHost.WFXForName(const AName: string): TWFXPlugin;
var
  Plugin: TWFXPlugin;
begin
  for Plugin in FWFXPlugins do
    if SameText(Plugin.Name, AName) then
      Exit(Plugin);
  Result := nil;
end;

function TPluginHost.WCXPlugins: TArray<TWCXPlugin>;
begin
  Result := FWCXPlugins.ToArray;
end;

function TPluginHost.WDXPlugins: TArray<TWDXPlugin>;
begin
  Result := FWDXPlugins.ToArray;
end;

function TPluginHost.WFXPlugins: TArray<TWFXPlugin>;
begin
  Result := FWFXPlugins.ToArray;
end;

function TPluginHost.WLXPlugins: TArray<TWLXPlugin>;
begin
  Result := FWLXPlugins.ToArray;
end;

function TPluginHost.ArchiveExtensions: TArray<string>;
var
  Key: string;
begin
  Result := nil;
  for Key in FArchiveExtensions.Keys do
    Result := Result + [Key];
end;

constructor TPluginArchiveCatalog.Create(const AHost: TPluginHost;
  const AInner: IArchiveCatalog);
begin
  inherited Create;
  FHost := AHost;
  FInner := AInner;
end;

function TPluginArchiveCatalog.CachePath(const APlugin: TWCXPlugin;
  const AArchivePath: string): string;
var
  Key: string;
begin
  Key := AArchivePath + '|' + IntToStr(TFile.GetSize(AArchivePath)) + '|' +
    FloatToStr(TFile.GetLastWriteTime(AArchivePath));
  Result := TPath.Combine(TPath.GetTempPath, 'FF2P\PluginArchives',
    APlugin.Name + '-' + HashPath(Key));
end;

function TPluginArchiveCatalog.ListEntries(const AArchivePath: string;
  out AEntries: TArray<TArchiveEntry>): TOperationOutcome;
var
  Plugin: TWCXPlugin;
begin
  Plugin := FHost.WCXForFile(AArchivePath);
  if Assigned(Plugin) then
  begin
    Result := Plugin.ListArchive(AArchivePath, AEntries);
    if Result.Status = osSucceeded then
      Exit;
  end;
  Result := FInner.ListEntries(AArchivePath, AEntries);
end;

function TPluginArchiveCatalog.Materialize(const AArchivePath, AInternalPath: string;
  AWholeArchive: Boolean; out ALocalPath: string): TOperationOutcome;
var
  Plugin: TWCXPlugin;
  Entries: TArray<TArchiveEntry>;
  Cache, Target: string;
  Index: Integer;
  Internal: string;
begin
  ALocalPath := '';
  Plugin := FHost.WCXForFile(AArchivePath);
  if not Assigned(Plugin) then
    Exit(FInner.Materialize(AArchivePath, AInternalPath, AWholeArchive, ALocalPath));
  Cache := CachePath(Plugin, AArchivePath);
  TDirectory.CreateDirectory(Cache);
  Internal := NormalizeArchiveInternalPath(AInternalPath);
  if AWholeArchive then
  begin
    Result := Plugin.ListArchive(AArchivePath, Entries);
    if Result.Status <> osSucceeded then
      Exit;
    for Index := 0 to High(Entries) do
    begin
      Target := TPath.Combine(Cache, Entries[Index].Path);
      if Entries[Index].IsDirectory then
        TDirectory.CreateDirectory(Target)
      else
      begin
        TDirectory.CreateDirectory(ExtractFileDir(Target));
        Result := Plugin.Extract(AArchivePath, Entries[Index].Path, Target);
        if Result.Status <> osSucceeded then
          Exit;
      end;
    end;
    if Internal <> '' then
      ALocalPath := TPath.Combine(Cache, Internal)
    else
      ALocalPath := Cache;
    Exit(TOperationOutcome.Create(osSucceeded));
  end;
  if Internal = '' then
    Exit(TOperationOutcome.Create(osFailed, 'Archive entry is missing'));
  Target := TPath.Combine(Cache, Internal);
  if TFile.Exists(Target) or TDirectory.Exists(Target) then
  begin
    ALocalPath := Target;
    Exit(TOperationOutcome.Create(osSucceeded));
  end;
  TDirectory.CreateDirectory(ExtractFileDir(Target));
  Result := Plugin.Extract(AArchivePath, Internal, Target);
  if Result.Status = osSucceeded then
    ALocalPath := Target;
end;

function UniqueArchiveTarget(const APath: string): string;
var
  Directory, Stem, Extension: string;
  Index: Integer;
begin
  Directory := ExtractFileDir(APath);
  Extension := ExtractFileExt(APath);
  Stem := ChangeFileExt(ExtractFileName(APath), '');
  Index := 2;
  repeat
    Result := TPath.Combine(Directory,
      Stem + ' (' + IntToStr(Index) + ')' + Extension);
    Inc(Index);
  until not TFile.Exists(Result) and not TDirectory.Exists(Result);
end;

constructor TPluginArchiveEngine.Create(const AHost: TPluginHost;
  const AInner: IArchiveEngine);
begin
  inherited Create;
  FHost := AHost;
  FInner := AInner;
end;

function TPluginArchiveEngine.Pack(const ARequest: TArchivePackRequest): TOperationOutcome;
var
  Plugin: TWCXPlugin;
  Flags: Integer;
begin
  if Assigned(FHost) then
  begin
    Plugin := FHost.WCXForFile(ARequest.ArchivePath);
    if Assigned(Plugin) then
    begin
      Flags := PK_PACK_SAVE_PATHS;
      if ARequest.DeleteSources then
        Flags := Flags or PK_PACK_MOVE_FILES;
      Exit(Plugin.Pack(ARequest.ArchivePath, '', ARequest.BaseDirectory,
        ARequest.Items, Flags));
    end;
  end;
  Result := FInner.Pack(ARequest);
end;

function TPluginArchiveEngine.Extract(const ARequest: TArchiveExtractRequest): TOperationOutcome;
var
  Plugin: TWCXPlugin;
  Entries: TArray<TArchiveEntry>;
  Destination, Target: string;
  Mask: TMask;
  Index: Integer;
  ArchiveName: string;
begin
  if Assigned(FHost) then
  begin
    Plugin := FHost.WCXForFile(ARequest.ArchivePath);
    if Assigned(Plugin) then
    begin
      Result := Plugin.ListArchive(ARequest.ArchivePath, Entries);
      if Result.Status <> osSucceeded then
        Exit;
      Destination := ExcludeTrailingPathDelimiter(ARequest.Destination);
      if ARequest.EachToOwnFolder then
      begin
        ArchiveName := ExtractFileName(ARequest.ArchivePath);
        Destination := TPath.Combine(Destination,
          ChangeFileExt(ArchiveName, ''));
      end;
      TDirectory.CreateDirectory(Destination);
      Mask := nil;
      if (ARequest.Mask <> '') and (ARequest.Mask <> '*.*') then
        Mask := TMask.Create(ARequest.Mask);
      try
        for Index := 0 to High(Entries) do
        begin
          if Assigned(Mask) and
            not (Mask.Matches(Entries[Index].Path) or
              Mask.Matches(ExtractFileName(Entries[Index].Path))) then
            Continue;
          Target := TPath.Combine(Destination, Entries[Index].Path);
          if Entries[Index].IsDirectory then
          begin
            TDirectory.CreateDirectory(Target);
            Continue;
          end;
          TDirectory.CreateDirectory(ExtractFileDir(Target));
          if TFile.Exists(Target) then
          begin
            if ARequest.Overwrite = aoSkip then
              Continue;
            if ARequest.Overwrite = aoRename then
              Target := UniqueArchiveTarget(Target)
            else
              TFile.Delete(Target);
          end;
          Result := Plugin.Extract(ARequest.ArchivePath, Entries[Index].Path, Target);
          if Result.Status <> osSucceeded then
            Exit;
        end;
        Result := TOperationOutcome.Create(osSucceeded);
      finally
        Mask.Free;
      end;
      Exit;
    end;
  end;
  Result := FInner.Extract(ARequest);
end;

function TPluginArchiveEngine.Test(const AArchivePath, APassword: string): TOperationOutcome;
var
  Plugin: TWCXPlugin;
begin
  if Assigned(FHost) then
  begin
    Plugin := FHost.WCXForFile(AArchivePath);
    if Assigned(Plugin) then
      Exit(Plugin.TestArchive(AArchivePath));
  end;
  Result := FInner.Test(AArchivePath, APassword);
end;

procedure TPluginArchiveEngine.SetProgressHandler(const AHandler: TArchiveProgressHandler);
begin
  if Assigned(FInner) then
    FInner.SetProgressHandler(AHandler);
end;

end.
