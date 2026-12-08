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
    IFileRename, IFileDelete, IDirectoryCreate)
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
  end;

  TShellFileOpener = class(TInterfacedObject, IFileOpen)
  private
    FSettings: TShellSettings;
  public
    constructor Create(const ASettings: TShellSettings);
    function Open(const ALocation: TFileLocation; const AContext: TOperationContext): TOperationOutcome;
  end;

implementation

uses
  System.IOUtils;

const
  ShellPreserveFileExtensions = $00200000;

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

end.
