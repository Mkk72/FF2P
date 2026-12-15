unit FF2P.Windows.ShellFiles;

interface

uses
  System.SysUtils,
  System.Win.ComObj,
  Winapi.Windows,
  Winapi.ActiveX,
  Winapi.ShellAPI,
  Winapi.ShlObj,
  FF2P.Core.FilePorts,
  FF2P.Core.Operations,
  FF2P.Windows.Paths,
  FF2P.Windows.ShellSession,
  FF2P.Windows.ShellProgress;

type
  TShellFileOperations = class(TInterfacedObject, IFileCopy, IFileMove,
    IFileRename, IFileDelete, IDirectoryCreate,
    ITextFileCreate, IShortcutCreate, IFileAttributes, IFileProperties)
  private
    FSettings: TShellSettings;
    function RunTransfer(const AContext: TOperationContext; const AQueue: TShellQueue;
      const ASources: TArray<TFileLocation>): TOperationOutcome;
    procedure CheckNameAvailable(const APath: string);
    procedure RequireRecycleVolume(const ASource: TFileLocation);
    function MutationItem(const ALocation: TFileLocation; AAllowRoot: Boolean = False): IShellItem;
  public
    constructor Create(const ASettings: TShellSettings);
    function Copy(const ARequest: TCopyRequest; const AContext: TOperationContext): TOperationOutcome;
    function Move(const ASources: TArray<TFileLocation>; const ADestination: TFileLocation;
      const AContext: TOperationContext): TOperationOutcome;
    function Rename(const ASource: TFileLocation; const ANewName: string;
      const AContext: TOperationContext): TOperationOutcome;
    function Delete(const ASources: TArray<TFileLocation>; ADisposition: TDeleteDisposition;
      const AContext: TOperationContext): TOperationOutcome;
    function CreateDirectory(const AParent: TFileLocation; const AName: string;
      const AContext: TOperationContext): TOperationOutcome;
    function CreateTextFile(const AParent: TFileLocation; const AName: string;
      const AContext: TOperationContext): TOperationOutcome;
    function CreateShortcut(const ATarget: TFileLocation; const ADestination: TFileLocation;
      const AName: string; const AContext: TOperationContext): TOperationOutcome;
    function SetAttributes(const ALocation: TFileLocation;
      const AAttributes: FF2P.Core.FilePorts.TFileAttributes;
      const AContext: TOperationContext): TOperationOutcome;
    function ApplyAttributes(const ALocation: TFileLocation; const AChanges: TAttributeChanges;
      ARecursive: Boolean; ASetModified: Boolean; const AModifiedAt: TDateTime;
      const AContext: TOperationContext): TOperationOutcome;
    function ShowProperties(const ALocations: TArray<TFileLocation>;
      const AContext: TOperationContext): TOperationOutcome;
  end;

  TShellFileOpener = class(TInterfacedObject, IFileOpen)
  private
    FSettings: TShellSettings;
  public
    constructor Create(const ASettings: TShellSettings);
    function Open(const ALocation: TFileLocation; const AContext: TOperationContext): TOperationOutcome;
  end;

  TShellFileVerbLauncher = class(TInterfacedObject, IFileVerbLauncher)
  private
    FSettings: TShellSettings;
  public
    constructor Create(const ASettings: TShellSettings);
    function Launch(const ALocation: TFileLocation; const AVerb: string;
      const AContext: TOperationContext): TOperationOutcome;
  end;

implementation

uses
  System.IOUtils;

const
  ShellPreserveFileExtensions = $00200000;
  PersistFileId: TGUID = '{0000010B-0000-0000-C000-000000000046}';

constructor TShellFileOperations.Create(const ASettings: TShellSettings);
begin
  inherited Create;
  FSettings := ASettings;
end;

function TShellFileOperations.MutationItem(const ALocation: TFileLocation; AAllowRoot: Boolean): IShellItem;
var
  Path: string;
begin
  if FSettings.MutationRoot = '' then
    Exit(ShellItem(ALocation));
  Path := TPath.GetFullPath(RequireLocalPath(ALocation));
  RequireContainedPath(FSettings.MutationRoot, Path, AAllowRoot);
  Result := ShellItem(LocalLocation(Path));
end;

function TShellFileOperations.RunTransfer(const AContext: TOperationContext;
  const AQueue: TShellQueue; const ASources: TArray<TFileLocation>): TOperationOutcome;
var
  Settings: TShellSettings;
  Flags: DWORD;
begin
  Settings := FSettings;
  if AContext.Unattended then
    Settings.UiMode := suHeadless;
  Flags := FOF_NOCONFIRMMKDIR;
  if Settings.UiMode = suHeadless then
    Flags := Flags or FOF_RENAMEONCOLLISION or ShellPreserveFileExtensions
  else if AContext.ReplaceConfirmed then
    Flags := Flags or FOF_NOCONFIRMATION
  else if AContext.RenameConfirmed then
    Flags := Flags or FOF_RENAMEONCOLLISION or ShellPreserveFileExtensions;
  Result := RunShellBatch(Settings, Flags, AContext, AQueue, ASources);
end;

procedure TShellFileOperations.CheckNameAvailable(const APath: string);
begin
  if (FSettings.UiMode = suHeadless) and
    (GetFileAttributesW(PWideChar(APath)) <> INVALID_FILE_ATTRIBUTES) then
    raise EArgumentException.CreateFmt('Destination already exists: %s', [APath]);
end;

procedure TShellFileOperations.RequireRecycleVolume(const ASource: TFileLocation);
var
  Path, Root: string;
begin
  if FSettings.UiMode <> suHeadless then
    Exit;
  Path := RequireLocalPath(ASource);
  Root := IncludeTrailingPathDelimiter(ExtractFileDrive(Path));
  if GetDriveTypeW(PWideChar(Root)) <> DRIVE_FIXED then
    raise EArgumentException.CreateFmt('Recycle Bin is unavailable for this volume: %s', [Root]);
end;

function TShellFileOperations.Copy(const ARequest: TCopyRequest;
  const AContext: TOperationContext): TOperationOutcome;
var
  Request: TCopyRequest;
begin
  if Length(ARequest.Sources) = 0 then
    Exit(TOperationOutcome.Create(osFailed, 'No files were selected'));

  Request := ARequest;
  Result := RunTransfer(AContext,
    procedure(const Operation: IFileOperation)
    var
      Source: TFileLocation;
      Destination: IShellItem;
    begin
      Destination := MutationItem(Request.Destination, True);
      for Source in Request.Sources do
        if Request.Name <> '' then
          OleCheck(Operation.CopyItem(MutationItem(Source), Destination,
            PWideChar(ApplyNameMask(ExtractFileName(RequireLocalPath(Source)), Request.Name)), nil))
        else
          OleCheck(Operation.CopyItem(MutationItem(Source), Destination, nil, nil));
    end, Request.Sources);
end;

function TShellFileOperations.Move(const ASources: TArray<TFileLocation>;
  const ADestination: TFileLocation; const AContext: TOperationContext): TOperationOutcome;
var
  Sources: TArray<TFileLocation>;
  Target: TFileLocation;
begin
  if Length(ASources) = 0 then
    Exit(TOperationOutcome.Create(osFailed, 'No files were selected'));

  Sources := ASources;
  Target := ADestination;
  Result := RunTransfer(AContext,
    procedure(const Operation: IFileOperation)
    var
      Source: TFileLocation;
      Destination: IShellItem;
    begin
      Destination := MutationItem(Target, True);
      for Source in Sources do
        OleCheck(Operation.MoveItem(MutationItem(Source), Destination, nil, nil));
    end, Sources);
end;

function TShellFileOperations.Rename(const ASource: TFileLocation; const ANewName: string;
  const AContext: TOperationContext): TOperationOutcome;
var
  Source: TFileLocation;
  Leaf: string;
begin
  Source := ASource;
  Leaf := ANewName;
  Result := RunShellBatch(FSettings, 0, AContext,
    procedure(const Operation: IFileOperation)
    var
      SourcePath, DestinationPath: string;
    begin
      RequireLeafName(Leaf);
      SourcePath := ExcludeTrailingPathDelimiter(RequireLocalPath(Source));
      DestinationPath := ExtractFilePath(SourcePath) + Leaf;
      if not SameText(SourcePath, DestinationPath) then
        CheckNameAvailable(DestinationPath);
      OleCheck(Operation.RenameItem(MutationItem(Source), PWideChar(Leaf), nil));
    end);
end;

function TShellFileOperations.Delete(const ASources: TArray<TFileLocation>;
  ADisposition: TDeleteDisposition; const AContext: TOperationContext): TOperationOutcome;
var
  Sources: TArray<TFileLocation>;
  Flags: DWORD;
  Recycle: Boolean;
begin
  if Length(ASources) = 0 then
    Exit(TOperationOutcome.Create(osFailed, 'No files were selected'));

  Sources := ASources;
  Flags := FOF_WANTNUKEWARNING;
  Recycle := ADisposition = ddRecycle;
  if Recycle then
    Flags := Flags or ShellRecycleOnDelete
  else if FSettings.UiMode = suHeadless then
    Flags := FOF_NOCONFIRMATION;

  Result := RunShellBatch(FSettings, Flags, AContext,
    procedure(const Operation: IFileOperation)
    var
      Source: TFileLocation;
    begin
      for Source in Sources do
      begin
        if Recycle then
          RequireRecycleVolume(Source);
        OleCheck(Operation.DeleteItem(MutationItem(Source), nil));
      end;
    end, Sources);
end;

function TShellFileOperations.CreateDirectory(const AParent: TFileLocation;
  const AName: string; const AContext: TOperationContext): TOperationOutcome;
var
  Parent: TFileLocation;
  Leaf: string;
begin
  Parent := AParent;
  Leaf := AName;
  Result := RunShellBatch(FSettings, FOF_NOCONFIRMMKDIR, AContext,
    procedure(const Operation: IFileOperation)
    begin
      RequireLeafName(Leaf);
      CheckNameAvailable(IncludeTrailingPathDelimiter(RequireLocalPath(Parent)) + Leaf);
      OleCheck(Operation.NewItem(MutationItem(Parent, True), FILE_ATTRIBUTE_DIRECTORY,
        PWideChar(Leaf), nil, nil));
    end);
end;

constructor TShellFileOpener.Create(const ASettings: TShellSettings);
begin
  inherited Create;
  FSettings := ASettings;
end;

function TShellFileOpener.Open(const ALocation: TFileLocation;
  const AContext: TOperationContext): TOperationOutcome;
var
  Info: TShellExecuteInfoW;
  Path, Directory: string;
  InitResult: HRESULT;
  ErrorCode: DWORD;
begin
  if CancellationRequested(AContext) then
    Exit(TOperationOutcome.Create(osCancelled));
  try
    Path := RequireLocalPath(ALocation);
  except
    on Error: EArgumentException do
      Exit(TOperationOutcome.Create(osFailed, Error.Message));
  end;

  InitResult := CoInitializeEx(nil, COINIT_APARTMENTTHREADED);
  if Failed(InitResult) then
    Exit(ShellOutcome(InitResult));
  try
    Directory := ExtractFilePath(Path);
    Info := Default(TShellExecuteInfoW);
    Info.cbSize := SizeOf(Info);
    Info.Wnd := FSettings.OwnerWindow;
    Info.lpFile := PWideChar(Path);
    Info.lpDirectory := PWideChar(Directory);
    Info.nShow := SW_SHOWNORMAL;
    Info.fMask := SEE_MASK_NOASYNC;
    if FSettings.UiMode = suHeadless then
      Info.fMask := Info.fMask or SEE_MASK_FLAG_NO_UI;
    if ShellExecuteExW(@Info) then
      Exit(TOperationOutcome.Create(osSucceeded));

    ErrorCode := GetLastError;
    if ErrorCode = ERROR_CANCELLED then
      Exit(TOperationOutcome.Create(osCancelled));
    Result := WindowsFailure(Path, ErrorCode);
  finally
    CoUninitialize;
  end;
end;

constructor TShellFileVerbLauncher.Create(const ASettings: TShellSettings);
begin
  inherited Create;
  FSettings := ASettings;
end;

function TShellFileVerbLauncher.Launch(const ALocation: TFileLocation;
  const AVerb: string; const AContext: TOperationContext): TOperationOutcome;
var
  Info: TShellExecuteInfoW;
  Path, Directory: string;
  InitResult: HRESULT;
  ErrorCode: DWORD;
begin
  if CancellationRequested(AContext) then
    Exit(TOperationOutcome.Create(osCancelled));
  try
    Path := RequireLocalPath(ALocation);
  except
    on Error: EArgumentException do
      Exit(TOperationOutcome.Create(osFailed, Error.Message));
  end;
  InitResult := CoInitializeEx(nil, COINIT_APARTMENTTHREADED);
  if Failed(InitResult) then
    Exit(ShellOutcome(InitResult));
  try
    Directory := ExtractFilePath(Path);
    Info := Default(TShellExecuteInfoW);
    Info.cbSize := SizeOf(Info);
    Info.Wnd := FSettings.OwnerWindow;
    Info.lpVerb := PWideChar(AVerb);
    Info.lpFile := PWideChar(Path);
    Info.lpDirectory := PWideChar(Directory);
    Info.nShow := SW_SHOWNORMAL;
    Info.fMask := SEE_MASK_NOASYNC;
    if FSettings.UiMode = suHeadless then
      Info.fMask := Info.fMask or SEE_MASK_FLAG_NO_UI;
    if ShellExecuteExW(@Info) then
      Exit(TOperationOutcome.Create(osSucceeded));
    ErrorCode := GetLastError;
    if ErrorCode = ERROR_CANCELLED then
      Exit(TOperationOutcome.Create(osCancelled));
    Result := WindowsFailure(Path, ErrorCode);
  finally
    CoUninitialize;
  end;
end;

function TShellFileOperations.CreateShortcut(const ATarget: TFileLocation;  const ADestination: TFileLocation; const AName: string;
  const AContext: TOperationContext): TOperationOutcome;
var
  TargetPath, LinkPath, Name: string;
  ShellLink: IShellLinkW;
  Persist: IPersistFile;
  InitResult: HRESULT;
begin
  Name := AName;
  if (Name <> '') and not SameText(ExtractFileExt(Name), '.lnk') then
    Name := Name + '.lnk';
  if Name = '' then
    Name := ExtractFileName(ExcludeTrailingPathDelimiter(RequireLocalPath(ATarget))) + '.lnk';
  RequireLeafName(Name);
  TargetPath := RequireLocalPath(ATarget);
  LinkPath := IncludeTrailingPathDelimiter(RequireLocalPath(ADestination)) + Name;
  if FSettings.MutationRoot <> '' then
    RequireContainedPath(FSettings.MutationRoot, LinkPath);
  if GetFileAttributesW(PWideChar(LinkPath)) <> INVALID_FILE_ATTRIBUTES then
    Exit(TOperationOutcome.Create(osFailed, 'A file with this name already exists'));
  InitResult := CoInitializeEx(nil, COINIT_APARTMENTTHREADED);
  if Failed(InitResult) then
    Exit(TOperationOutcome.Create(osFailed, 'Cannot initialize COM'));
  try
    try
      OleCheck(CoCreateInstance(CLSID_ShellLink, nil, CLSCTX_INPROC_SERVER,
        IID_IShellLinkW, ShellLink));
      OleCheck(ShellLink.SetPath(PWideChar(TargetPath)));
      OleCheck(ShellLink.QueryInterface(PersistFileId, Persist));
      OleCheck(Persist.Save(PWideChar(LinkPath), True));
      Result := TOperationOutcome.Create(osSucceeded);
    except
      on Error: Exception do
        Result := TOperationOutcome.Create(osFailed, Error.Message);
    end;
  finally
    CoUninitialize;
  end;
end;

function TShellFileOperations.CreateTextFile(const AParent: TFileLocation;
  const AName: string; const AContext: TOperationContext): TOperationOutcome;
var
  Path: string;
begin
  RequireLeafName(AName);
  Path := IncludeTrailingPathDelimiter(RequireLocalPath(AParent)) + AName;
  if FSettings.MutationRoot <> '' then
    RequireContainedPath(FSettings.MutationRoot, Path);
  if GetFileAttributesW(PWideChar(Path)) <> INVALID_FILE_ATTRIBUTES then
    Exit(TOperationOutcome.Create(osFailed, 'A file with this name already exists'));
  try
    TFile.WriteAllText(Path, '');
  except
    on Error: Exception do
      Exit(TOperationOutcome.Create(osFailed, Error.Message));
  end;
  Result := TOperationOutcome.Create(osSucceeded);
end;

function TShellFileOperations.SetAttributes(const ALocation: TFileLocation;
  const AAttributes: FF2P.Core.FilePorts.TFileAttributes;
  const AContext: TOperationContext): TOperationOutcome;
var
  Path: string;
  Current, Updated: DWORD;
begin
  Path := RequireLocalPath(ALocation);
  if FSettings.MutationRoot <> '' then
    RequireContainedPath(FSettings.MutationRoot, Path);
  Current := GetFileAttributesW(PWideChar(Path));
  if Current = INVALID_FILE_ATTRIBUTES then
    Exit(WindowsFailure(Path, GetLastError));
  Updated := Current;
  if fatReadOnly in AAttributes then
    Updated := Updated or FILE_ATTRIBUTE_READONLY
  else
    Updated := Updated and not FILE_ATTRIBUTE_READONLY;
  if fatHidden in AAttributes then
    Updated := Updated or FILE_ATTRIBUTE_HIDDEN
  else
    Updated := Updated and not FILE_ATTRIBUTE_HIDDEN;
  if fatSystem in AAttributes then
    Updated := Updated or FILE_ATTRIBUTE_SYSTEM
  else
    Updated := Updated and not FILE_ATTRIBUTE_SYSTEM;
  if fatArchive in AAttributes then
    Updated := Updated or FILE_ATTRIBUTE_ARCHIVE
  else
    Updated := Updated and not FILE_ATTRIBUTE_ARCHIVE;
  if not SetFileAttributesW(PWideChar(Path), Updated) then
    Exit(WindowsFailure(Path, GetLastError));
  Result := TOperationOutcome.Create(osSucceeded);
end;

function TShellFileOperations.ApplyAttributes(const ALocation: TFileLocation;
  const AChanges: TAttributeChanges; ARecursive: Boolean; ASetModified: Boolean;
  const AModifiedAt: TDateTime; const AContext: TOperationContext): TOperationOutcome;
var
  Path: string;
  Current, Updated: DWORD;

  procedure ApplyChange(const AAttribute: FF2P.Core.FilePorts.TFileAttribute;
    const AFlag: DWORD);
  begin
    case AChanges[AAttribute] of
      acSet: Updated := Updated or AFlag;
      acClear: Updated := Updated and not AFlag;
    end;
  end;

  function Apply(const APath: string): TOperationOutcome;
  var
    Attr: DWORD;
    Data: TWin32FindDataW;
    Pattern, EntryPath, Name: string;
    Handle: THandle;
  begin
    Attr := GetFileAttributesW(PWideChar(APath));
    if Attr = INVALID_FILE_ATTRIBUTES then
      Exit(WindowsFailure(APath, GetLastError));
    Updated := Attr;
    ApplyChange(fatReadOnly, FILE_ATTRIBUTE_READONLY);    ApplyChange(fatHidden, FILE_ATTRIBUTE_HIDDEN);
    ApplyChange(fatSystem, FILE_ATTRIBUTE_SYSTEM);
    ApplyChange(fatArchive, FILE_ATTRIBUTE_ARCHIVE);
    if Updated <> Attr then
      if not SetFileAttributesW(PWideChar(APath), Updated) then
        Exit(WindowsFailure(APath, GetLastError));
    if ASetModified then
      try
        TFile.SetLastWriteTime(APath, AModifiedAt);
      except
        on Error: Exception do
          Exit(TOperationOutcome.Create(osFailed, Error.Message));
      end;
    if ARecursive and ((Attr and FILE_ATTRIBUTE_DIRECTORY) <> 0) and
      ((Attr and FILE_ATTRIBUTE_REPARSE_POINT) = 0) then
    begin
      Pattern := IncludeTrailingPathDelimiter(APath) + '*';
      Handle := FindFirstFileW(PWideChar(Pattern), Data);
      if Handle = INVALID_HANDLE_VALUE then
        Exit(WindowsFailure(APath, GetLastError));
      try
        repeat
          if CancellationRequested(AContext) then
            Exit(TOperationOutcome.Create(osCancelled));
          Name := PWideChar(@Data.cFileName[0]);
          if (Name = '.') or (Name = '..') then
            Continue;
          EntryPath := IncludeTrailingPathDelimiter(APath) + Name;
          Result := Apply(EntryPath);
          if Result.Status <> osSucceeded then
            Exit;
        until not FindNextFileW(Handle, Data);
        if GetLastError <> ERROR_NO_MORE_FILES then
          Exit(WindowsFailure(APath, GetLastError));
      finally
        Winapi.Windows.FindClose(Handle);
      end;
    end;
    Result := TOperationOutcome.Create(osSucceeded);
  end;

begin
  if CancellationRequested(AContext) then
    Exit(TOperationOutcome.Create(osCancelled));
  try
    Path := RequireLocalPath(ALocation);
  except
    on Error: EArgumentException do
      Exit(TOperationOutcome.Create(osFailed, Error.Message));
  end;
  if FSettings.MutationRoot <> '' then
    RequireContainedPath(FSettings.MutationRoot, Path);
  Result := Apply(Path);
end;

function TShellFileOperations.ShowProperties(const ALocations: TArray<TFileLocation>;
  const AContext: TOperationContext): TOperationOutcome;
begin
  if Length(ALocations) = 0 then
    Exit(TOperationOutcome.Create(osFailed, 'No files were selected'));
  if not SHObjectProperties(FSettings.OwnerWindow, SHOP_FILEPATH,
    PWideChar(RequireLocalPath(ALocations[0])), nil) then
    Exit(TOperationOutcome.Create(osFailed, 'Cannot open the file properties'));
  Result := TOperationOutcome.Create(osSucceeded);
end;

end.
