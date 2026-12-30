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
  System.IOUtils,
  FF2P.Presentation.TransferConflicts,
  FF2P.Windows.FileCopy,
  FF2P.Windows.Conflicts;

const
  ShellPreserveFileExtensions = $00200000;
  PersistFileId: TGUID = '{0000010B-0000-0000-C000-000000000046}';

type
  TPlannedTransfer = record
    Source: TFileLocation;
    NewName: string;
    Replace: Boolean;
  end;

  TPlannedAction = reference to procedure(const AOperation: IFileOperation;
    const AItem: TPlannedTransfer);

  TPlannedProgress = class(TInterfacedObject, IOperationProgress, IOperationItemProgress)
  private
    FWork: IOperationProgress;
    FItems: IOperationItemProgress;
    FTotalItems: Integer;
    FPrevWorkTotal, FPrevWorkDone: Int64;
    FCurWorkTotal, FCurWorkDone: Int64;
    FPrevProcessed, FPrevSucceeded, FPrevSkipped, FPrevFailed: Integer;
    FCurProcessed, FCurSucceeded, FCurSkipped, FCurFailed: Integer;
  public
    constructor Create(const AContext: TOperationContext; ATotalItems, ASkipped: Integer);
    procedure CommitBatch;
    procedure Report(ACompleted, ATotal: Int64);
    procedure ReportItems(AProcessed, ATotal, ASucceeded, ASkipped, AFailed: Integer);
  end;

function LocalPathExists(const APath: string): Boolean;
begin
  Result := GetFileAttributesW(PWideChar(APath)) <> INVALID_FILE_ATTRIBUTES;
end;

constructor TPlannedProgress.Create(const AContext: TOperationContext;
  ATotalItems, ASkipped: Integer);
begin
  inherited Create;
  FWork := AContext.Progress;
  FItems := AContext.ItemProgress;
  FTotalItems := ATotalItems;
  FPrevProcessed := ASkipped;
  FPrevSkipped := ASkipped;
end;

procedure TPlannedProgress.CommitBatch;
begin
  Inc(FPrevProcessed, FCurProcessed);
  Inc(FPrevSucceeded, FCurSucceeded);
  Inc(FPrevSkipped, FCurSkipped);
  Inc(FPrevFailed, FCurFailed);
  FCurProcessed := 0;
  FCurSucceeded := 0;
  FCurSkipped := 0;
  FCurFailed := 0;
  Inc(FPrevWorkTotal, FCurWorkTotal);
  Inc(FPrevWorkDone, FCurWorkDone);
  FCurWorkTotal := 0;
  FCurWorkDone := 0;
end;

procedure TPlannedProgress.Report(ACompleted, ATotal: Int64);
begin
  FCurWorkDone := ACompleted;
  FCurWorkTotal := ATotal;
  if Assigned(FWork) then
    FWork.Report(FPrevWorkDone + ACompleted, FPrevWorkTotal + ATotal);
end;

procedure TPlannedProgress.ReportItems(AProcessed, ATotal, ASucceeded, ASkipped,
  AFailed: Integer);
begin
  FCurProcessed := AProcessed;
  FCurSucceeded := ASucceeded;
  FCurSkipped := ASkipped;
  FCurFailed := AFailed;
  if Assigned(FItems) then
    FItems.ReportItems(FPrevProcessed + AProcessed, FTotalItems,
      FPrevSucceeded + ASucceeded, FPrevSkipped + ASkipped,
      FPrevFailed + AFailed);
end;

function PlanShellTransfer(const ASources: TArray<TFileLocation>;
  const ADestination: TFileLocation; const ANameMask: string;
  const AContext: TOperationContext; out ASkipped: Integer): TArray<TPlannedTransfer>;
var
  Metadata: IConflictMetadata;
  Source: TFileLocation;
  SourcePath, DestinationDirectory, DesiredName, DestinationPath, CustomName: string;
  DestinationLocation: TFileLocation;
  Conflict: TTransferConflict;
  Action: TConflictAction;
  Item: TPlannedTransfer;
  Index: Integer;
begin
  Result := nil;
  ASkipped := 0;
  Metadata := TWindowsConflictMetadata.Create;
  DestinationDirectory := RequireLocalPath(ADestination);
  for Index := 0 to High(ASources) do
  begin
    Source := ASources[Index];
    SourcePath := RequireLocalPath(Source);
    CustomName := EffectiveItemName(AContext, Index);
    if CustomName <> '' then
      DesiredName := CustomName
    else
    begin
      DesiredName := ExtractFileName(ExcludeTrailingPathDelimiter(SourcePath));
      if ANameMask <> '' then
        DesiredName := ApplyNameMask(DesiredName, ANameMask);
    end;
    DestinationPath := IncludeTrailingPathDelimiter(DestinationDirectory) + DesiredName;
    Item.Source := Source;
    Item.NewName := '';
    if (CustomName <> '') or (ANameMask <> '') then
      Item.NewName := DesiredName;
    Item.Replace := False;
    DestinationLocation := ADestination;
    DestinationLocation.Path := DestinationPath;
    Conflict := Default(TTransferConflict);
    if Metadata.TryDescribe(Source, DestinationLocation, Conflict) then
    begin
      Action := TConflictResolver.ApplyPolicy(Conflict,
        EffectiveConflictPolicy(AContext, Index));
      if Action = caSkip then
      begin
        Inc(ASkipped);
        Continue;
      end;
      if Action = caRename then
        Item.NewName := ExtractFileName(UniqueConflictPath(DestinationPath,
          Conflict.SourceIsDirectory, LocalPathExists))
      else
        Item.Replace := True;
    end;
    Result := Result + [Item];
  end;
end;

function RunPlannedTransfer(const ASettings: TShellSettings;
  const AContext: TOperationContext; const APlanned: TArray<TPlannedTransfer>;
  ASkipped: Integer; const AExecute: TPlannedAction): TOperationOutcome;
var
  KeepItems, ReplaceItems: TArray<TPlannedTransfer>;
  Item: TPlannedTransfer;
  Wrapper: TPlannedProgress;
  BatchContext: TOperationContext;
  AnyCompleted, AnyFailed, AnyCancelled, AnyPartial: Boolean;
  Messages: TArray<string>;

  procedure AddMessage(const AText: string);
  var
    Existing: string;
  begin
    if AText = '' then
      Exit;
    for Existing in Messages do
      if Existing = AText then
        Exit;
    Messages := Messages + [AText];
  end;

  procedure Collect(const AOutcome: TOperationOutcome);
  begin
    case AOutcome.Status of
      osSucceeded: AnyCompleted := True;
      osPartial:
        begin
          AnyCompleted := True;
          AnyPartial := True;
          AddMessage(AOutcome.MessageText);
        end;
      osCancelled: AnyCancelled := True;
      osFailed:
        begin
          AnyFailed := True;
          AddMessage(AOutcome.MessageText);
        end;
      osUnavailable:
        begin
          AnyFailed := True;
          AddMessage(AOutcome.MessageText);
        end;
    end;
  end;

  procedure RunGroup(const AItems: TArray<TPlannedTransfer>; AReplace: Boolean);
  var
    Settings: TShellSettings;
    Flags: DWORD;
    Sources: TArray<TFileLocation>;
    LocalItems: TArray<TPlannedTransfer>;
    PlannedItem: TPlannedTransfer;
  begin
    if Length(AItems) = 0 then
      Exit;
    LocalItems := AItems;
    Settings := ASettings;
    if AContext.Unattended then
      Settings.UiMode := suHeadless;
    Flags := FOF_NOCONFIRMMKDIR;
    if Settings.UiMode = suHeadless then
    begin
      if AReplace then
        Flags := Flags or FOF_NOCONFIRMATION
      else
        Flags := Flags or FOF_RENAMEONCOLLISION or ShellPreserveFileExtensions;
    end
    else if AReplace then
      Flags := Flags or FOF_NOCONFIRMATION
    else
      Flags := Flags or FOF_RENAMEONCOLLISION or ShellPreserveFileExtensions;
    Sources := nil;
    for PlannedItem in LocalItems do
      Sources := Sources + [PlannedItem.Source];
    Collect(RunShellBatch(Settings, Flags, BatchContext,
      procedure(const Operation: IFileOperation)
      var
        Index: Integer;
      begin
        for Index := 0 to High(LocalItems) do
          AExecute(Operation, LocalItems[Index]);
      end, Sources));
    Wrapper.CommitBatch;
  end;

begin
  for Item in APlanned do
    if Item.Replace then
      ReplaceItems := ReplaceItems + [Item]
    else
      KeepItems := KeepItems + [Item];
  if (Length(KeepItems) = 0) and (Length(ReplaceItems) = 0) then
  begin
    if Assigned(AContext.ItemProgress) then
      AContext.ItemProgress.ReportItems(ASkipped, ASkipped, 0, ASkipped, 0);
    if ASkipped > 0 then
      Exit(TOperationOutcome.Create(osPartial, Format('Skipped: %d', [ASkipped])))
    else
      Exit(TOperationOutcome.Create(osSucceeded));
  end;
  Wrapper := TPlannedProgress.Create(AContext, Length(APlanned) + ASkipped, ASkipped);
  BatchContext := AContext;
  BatchContext.Progress := Wrapper;
  BatchContext.ItemProgress := Wrapper;
  AnyCompleted := False;
  AnyFailed := False;
  AnyCancelled := False;
  AnyPartial := False;
  Messages := nil;
  RunGroup(KeepItems, False);
  RunGroup(ReplaceItems, True);
  if ASkipped > 0 then
    Messages := ['Skipped: ' + IntToStr(ASkipped)] + Messages;
  if AnyFailed then
  begin
    if AnyCompleted then
      Result.Status := osPartial
    else
      Result.Status := osFailed;
  end
  else if AnyCancelled then
  begin
    if AnyCompleted then
      Result.Status := osPartial
    else
      Result.Status := osCancelled;
  end
  else if AnyPartial or (ASkipped > 0) then
    Result.Status := osPartial
  else
    Result.Status := osSucceeded;
  Result.MessageText := string.Join('; ', Messages);
end;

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
  Planned: TArray<TPlannedTransfer>;
  Request: TCopyRequest;
  Skipped: Integer;
begin
  if Length(ARequest.Sources) = 0 then
    Exit(TOperationOutcome.Create(osFailed, 'No files were selected'));

  Request := ARequest;
  Planned := PlanShellTransfer(Request.Sources, Request.Destination, Request.Name,
    AContext, Skipped);
  Result := RunPlannedTransfer(FSettings, AContext, Planned, Skipped,
    procedure(const Operation: IFileOperation; const Item: TPlannedTransfer)
    var
      Destination: IShellItem;
    begin
      Destination := MutationItem(Request.Destination, True);
      if Item.NewName <> '' then
        OleCheck(Operation.CopyItem(MutationItem(Item.Source), Destination,
          PWideChar(Item.NewName), nil))
      else
        OleCheck(Operation.CopyItem(MutationItem(Item.Source), Destination, nil, nil));
    end);
end;

function TShellFileOperations.Move(const ASources: TArray<TFileLocation>;
  const ADestination: TFileLocation; const AContext: TOperationContext): TOperationOutcome;
var
  Planned: TArray<TPlannedTransfer>;
  Target: TFileLocation;
  Skipped: Integer;
begin
  if Length(ASources) = 0 then
    Exit(TOperationOutcome.Create(osFailed, 'No files were selected'));

  if AContext.Transfer.Enabled then
  begin
    var Mover: IFileMove := TCopyFileEx.Create(FSettings);
    Exit(Mover.Move(ASources, ADestination, AContext));
  end;
  Target := ADestination;
  Planned := PlanShellTransfer(ASources, Target, '', AContext, Skipped);
  Result := RunPlannedTransfer(FSettings, AContext, Planned, Skipped,
    procedure(const Operation: IFileOperation; const Item: TPlannedTransfer)
    var
      Destination: IShellItem;
    begin
      Destination := MutationItem(Target, True);
      if Item.NewName <> '' then
        OleCheck(Operation.MoveItem(MutationItem(Item.Source), Destination,
          PWideChar(Item.NewName), nil))
      else
        OleCheck(Operation.MoveItem(MutationItem(Item.Source), Destination, nil, nil));
    end);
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
  Flags := 0;
  Recycle := ADisposition = ddRecycle;
  if Recycle then
    Flags := Flags or FOF_WANTNUKEWARNING or ShellRecycleOnDelete
  else
    Flags := Flags or FOF_NOCONFIRMATION;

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
