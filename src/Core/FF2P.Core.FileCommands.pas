unit FF2P.Core.FileCommands;

interface

uses
  FF2P.Core.Operations,
  FF2P.Core.FilePorts,
  FF2P.Core.FileCommandContext;

const
  OpenLocationCommandId = 'panel.open-location';
  CopyFilesCommandId = 'files.copy';
  MoveFilesCommandId = 'files.move';
  DeleteFilesCommandId = 'files.delete';
  DeletePermanentCommandId = 'files.delete-permanent';
  RenameFileCommandId = 'files.rename';
  CreateDirectoryCommandId = 'files.create-directory';
  CreateTextFileCommandId = 'files.create-text';
  CopySameCommandId = 'files.copy-same';
  CreateShortcutCommandId = 'files.create-shortcut';
  SetAttributesCommandId = 'files.set-attributes';
  ShowPropertiesCommandId = 'files.properties';

type
  TDirectoryContents = record
    Location: TFileLocation;
    Entries: TArray<TFileEntry>;
  end;

  TOpenLocation = class(TInterfacedObject, IOperation<TFileLocation, TDirectoryContents>)
  private
    FReader: IDirectoryReader;
  public
    constructor Create(const AReader: IDirectoryReader);
    function Execute(const AInput: TFileLocation; const AContext: TOperationContext;
      out AOutput: TDirectoryContents): TOperationOutcome;
  end;

  TMeasureFolder = class(TInterfacedObject, IOperation<TFileLocation, Int64>)
  private
    FReader: IDirectoryReader;
  public
    constructor Create(const AReader: IDirectoryReader);
    function Execute(const AInput: TFileLocation; const AContext: TOperationContext;
      out AOutput: Int64): TOperationOutcome;
  end;

  TBranchLocation = class(TInterfacedObject, IOperation<TFileLocation, TDirectoryContents>)
  private
    FReader: IDirectoryReader;
  public
    constructor Create(const AReader: IDirectoryReader);
    function Execute(const AInput: TFileLocation; const AContext: TOperationContext;
      out AOutput: TDirectoryContents): TOperationOutcome;
  end;

  TCopyFiles = class(TInterfacedObject, IOperation<TFileCommandContext, TNoOutput>)
  private
    FFileCopy: IFileCopy;
  public
    constructor Create(const AFileCopy: IFileCopy);
    function Execute(const AInput: TFileCommandContext; const AContext: TOperationContext;
      out AOutput: TNoOutput): TOperationOutcome;
  end;

  TMoveFiles = class(TInterfacedObject, IOperation<TFileCommandContext, TNoOutput>)
  private
    FPort: IFileMove;
  public
    constructor Create(const APort: IFileMove);
    function Execute(const AInput: TFileCommandContext; const AContext: TOperationContext;
      out AOutput: TNoOutput): TOperationOutcome;
  end;

  TDeleteFiles = class(TInterfacedObject, IOperation<TFileCommandContext, TNoOutput>)
  private
    FPort: IFileDelete;
    FDisposition: TDeleteDisposition;
  public
    constructor Create(const APort: IFileDelete;
      ADisposition: TDeleteDisposition = ddRecycle);
    function Execute(const AInput: TFileCommandContext; const AContext: TOperationContext;
      out AOutput: TNoOutput): TOperationOutcome;
  end;

  TRenameFile = class(TInterfacedObject, IOperation<TFileCommandContext, TNoOutput>)
  private
    FPort: IFileRename;
  public
    constructor Create(const APort: IFileRename);
    function Execute(const AInput: TFileCommandContext; const AContext: TOperationContext;
      out AOutput: TNoOutput): TOperationOutcome;
  end;

  TCreateDirectory = class(TInterfacedObject, IOperation<TFileCommandContext, TNoOutput>)
  private
    FPort: IDirectoryCreate;
  public
    constructor Create(const APort: IDirectoryCreate);
    function Execute(const AInput: TFileCommandContext; const AContext: TOperationContext;
      out AOutput: TNoOutput): TOperationOutcome;
  end;

  TCreateTextFile = class(TInterfacedObject, IOperation<TFileCommandContext, TNoOutput>)
  private
    FPort: ITextFileCreate;
  public
    constructor Create(const APort: ITextFileCreate);
    function Execute(const AInput: TFileCommandContext; const AContext: TOperationContext;
      out AOutput: TNoOutput): TOperationOutcome;
  end;

  TCreateShortcut = class(TInterfacedObject, IOperation<TFileCommandContext, TNoOutput>)
  private
    FPort: IShortcutCreate;
  public
    constructor Create(const APort: IShortcutCreate);
    function Execute(const AInput: TFileCommandContext; const AContext: TOperationContext;
      out AOutput: TNoOutput): TOperationOutcome;
  end;

  TSetAttributes = class(TInterfacedObject, IOperation<TFileCommandContext, TNoOutput>)
  private
    FPort: IFileAttributes;
  public
    constructor Create(const APort: IFileAttributes);
    function Execute(const AInput: TFileCommandContext; const AContext: TOperationContext;
      out AOutput: TNoOutput): TOperationOutcome;
  end;

  TShowProperties = class(TInterfacedObject, IOperation<TFileCommandContext, TNoOutput>)
  private
    FPort: IFileProperties;
  public
    constructor Create(const APort: IFileProperties);
    function Execute(const AInput: TFileCommandContext; const AContext: TOperationContext;
      out AOutput: TNoOutput): TOperationOutcome;
  end;

implementation

uses
  System.Generics.Collections;

constructor TOpenLocation.Create(const AReader: IDirectoryReader);
begin
  inherited Create;
  FReader := AReader;
end;

function TOpenLocation.Execute(const AInput: TFileLocation; const AContext: TOperationContext;
  out AOutput: TDirectoryContents): TOperationOutcome;
var
  Entries: TArray<TFileEntry>;
begin
  AOutput := Default(TDirectoryContents);
  Result := FReader.List(AInput, AContext, Entries);
  if Result.Status = osSucceeded then
  begin
    AOutput.Location := AInput;
    AOutput.Entries := Entries;
  end;
end;

constructor TMeasureFolder.Create(const AReader: IDirectoryReader);
begin
  inherited Create;
  FReader := AReader;
end;

function TMeasureFolder.Execute(const AInput: TFileLocation; const AContext: TOperationContext;
  out AOutput: Int64): TOperationOutcome;
var
  Pending: TStack<TFileLocation>;
  Entries: TArray<TFileEntry>;
  Entry: TFileEntry;
  Total: Int64;
begin
  AOutput := 0;
  Total := 0;
  Pending := TStack<TFileLocation>.Create;
  try
    Pending.Push(AInput);
    while Pending.Count > 0 do
    begin
      if Assigned(AContext.Cancellation) and AContext.Cancellation.IsCancellationRequested then
        Exit(TOperationOutcome.Create(osCancelled));
      Result := FReader.List(Pending.Pop, AContext, Entries);
      if Result.Status <> osSucceeded then
        Exit;
      for Entry in Entries do
        if not Entry.IsDirectory then
        begin
          if Entry.SizeBytes > High(Int64) - Total then
            Exit(TOperationOutcome.Create(osFailed, 'Folder size exceeds the supported range'));
          Inc(Total, Entry.SizeBytes);
        end
        else if not Entry.IsReparsePoint then
          Pending.Push(Entry.Location);
    end;
    AOutput := Total;
    Result := TOperationOutcome.Create(osSucceeded);
  finally
    Pending.Free;
  end;
end;

constructor TBranchLocation.Create(const AReader: IDirectoryReader);
begin
  inherited Create;
  FReader := AReader;
end;

function TBranchLocation.Execute(const AInput: TFileLocation; const AContext: TOperationContext;
  out AOutput: TDirectoryContents): TOperationOutcome;
type
  TBranchNode = record
    Location: TFileLocation;
    RelativeDir: string;
  end;
var
  Pending: TStack<TBranchNode>;
  Node, Child: TBranchNode;
  Entries: TArray<TFileEntry>;
  Entry: TFileEntry;
  BranchEntry: TFileEntry;
  Items: TList<TFileEntry>;
  Root: Boolean;
begin
  AOutput := Default(TDirectoryContents);
  Items := TList<TFileEntry>.Create;
  Pending := TStack<TBranchNode>.Create;
  try
    Node.Location := AInput;
    Node.RelativeDir := '';
    Pending.Push(Node);
    Root := True;
    while Pending.Count > 0 do
    begin
      if Assigned(AContext.Cancellation) and AContext.Cancellation.IsCancellationRequested then
        Exit(TOperationOutcome.Create(osCancelled));
      Node := Pending.Pop;
      Result := FReader.List(Node.Location, AContext, Entries);
      if Result.Status <> osSucceeded then
      begin
        if Root then
          Exit;
        Continue;
      end;
      Root := False;
      for Entry in Entries do
        if Entry.IsDirectory then
        begin
          if not Entry.IsReparsePoint then
          begin
            BranchEntry := Entry;
            if Node.RelativeDir = '' then
              BranchEntry.RelativePath := Entry.Name
            else
              BranchEntry.RelativePath := Node.RelativeDir + '\' + Entry.Name;
            Child.Location := Entry.Location;
            Child.RelativeDir := BranchEntry.RelativePath;
            Pending.Push(Child);
          end;
        end
        else
        begin
          BranchEntry := Entry;
          if Node.RelativeDir = '' then
            BranchEntry.RelativePath := Entry.Name
          else
            BranchEntry.RelativePath := Node.RelativeDir + '\' + Entry.Name;
          Items.Add(BranchEntry);
        end;
    end;
    AOutput.Location := AInput;
    AOutput.Entries := Items.ToArray;
    Result := TOperationOutcome.Create(osSucceeded);
  finally
    Pending.Free;
    Items.Free;
  end;
end;

constructor TCopyFiles.Create(const AFileCopy: IFileCopy);
begin
  inherited Create;
  FFileCopy := AFileCopy;
end;

function TCopyFiles.Execute(const AInput: TFileCommandContext; const AContext: TOperationContext;
  out AOutput: TNoOutput): TOperationOutcome;
var
  Request: TCopyRequest;
begin
  AOutput := Default(TNoOutput);
  Request := AInput.CopyRequest;
  if Length(Request.Sources) = 0 then
    Exit(TOperationOutcome.Create(osFailed, 'No files were selected'));

  Result := FFileCopy.Copy(Request, AContext);
end;

constructor TMoveFiles.Create(const APort: IFileMove);
begin
  inherited Create;
  FPort := APort;
end;

function TMoveFiles.Execute(const AInput: TFileCommandContext; const AContext: TOperationContext;
  out AOutput: TNoOutput): TOperationOutcome;
var
  Request: TCopyRequest;
begin
  AOutput := Default(TNoOutput);
  Request := AInput.CopyRequest;
  if Length(Request.Sources) = 0 then
    Exit(TOperationOutcome.Create(osFailed, 'Invalid number of selected items'));
  Result := FPort.Move(Request.Sources, Request.Destination, AContext);
end;

constructor TDeleteFiles.Create(const APort: IFileDelete;
  ADisposition: TDeleteDisposition);
begin
  inherited Create;
  FPort := APort;
  FDisposition := ADisposition;
end;

function TDeleteFiles.Execute(const AInput: TFileCommandContext; const AContext: TOperationContext;
  out AOutput: TNoOutput): TOperationOutcome;
var
  Request: TCopyRequest;
begin
  AOutput := Default(TNoOutput);
  Request := AInput.CopyRequest;
  if Length(Request.Sources) = 0 then
    Exit(TOperationOutcome.Create(osFailed, 'Invalid number of selected items'));
  Result := FPort.Delete(Request.Sources, FDisposition, AContext);
end;

constructor TRenameFile.Create(const APort: IFileRename);
begin
  inherited Create;
  FPort := APort;
end;

function TRenameFile.Execute(const AInput: TFileCommandContext; const AContext: TOperationContext;
  out AOutput: TNoOutput): TOperationOutcome;
var
  Request: TCopyRequest;
begin
  AOutput := Default(TNoOutput);
  Request := AInput.CopyRequest;
  if Length(Request.Sources) <> 1 then
    Exit(TOperationOutcome.Create(osFailed, 'Invalid number of selected items'));
  Result := FPort.Rename(Request.Sources[0], AInput.Name, AContext);
end;

constructor TCreateDirectory.Create(const APort: IDirectoryCreate);
begin
  inherited Create;
  FPort := APort;
end;

function TCreateDirectory.Execute(const AInput: TFileCommandContext; const AContext: TOperationContext;
  out AOutput: TNoOutput): TOperationOutcome;
begin
  AOutput := Default(TNoOutput);
  Result := FPort.CreateDirectory(AInput.SourceDirectory, AInput.Name, AContext);
end;

constructor TCreateTextFile.Create(const APort: ITextFileCreate);
begin
  inherited Create;
  FPort := APort;
end;

function TCreateTextFile.Execute(const AInput: TFileCommandContext; const AContext: TOperationContext;
  out AOutput: TNoOutput): TOperationOutcome;
begin
  AOutput := Default(TNoOutput);
  Result := FPort.CreateTextFile(AInput.SourceDirectory, AInput.Name, AContext);
end;

constructor TCreateShortcut.Create(const APort: IShortcutCreate);
begin
  inherited Create;
  FPort := APort;
end;

function TCreateShortcut.Execute(const AInput: TFileCommandContext; const AContext: TOperationContext;
  out AOutput: TNoOutput): TOperationOutcome;
var
  Request: TCopyRequest;
  Source: TFileLocation;
  Outcome: TOperationOutcome;
begin
  AOutput := Default(TNoOutput);
  Request := AInput.CopyRequest;
  if (Length(Request.Sources) = 0) or
    ((Length(Request.Sources) > 1) and (AInput.Name <> '')) then
    Exit(TOperationOutcome.Create(osFailed, 'Select one item to create a shortcut'));
  // One name that is already taken must not stop the other shortcuts.
  Result := TOperationOutcome.Create(osSucceeded);
  for Source in Request.Sources do
  begin
    Outcome := FPort.CreateShortcut(Source, Request.Destination, AInput.Name, AContext);
    if (Outcome.Status <> osSucceeded) and (Result.Status = osSucceeded) then
      Result := Outcome;
  end;
end;

constructor TSetAttributes.Create(const APort: IFileAttributes);
begin
  inherited Create;
  FPort := APort;
end;

function TSetAttributes.Execute(const AInput: TFileCommandContext; const AContext: TOperationContext;
  out AOutput: TNoOutput): TOperationOutcome;
var
  Request: TCopyRequest;
  Source: TFileLocation;
begin
  AOutput := Default(TNoOutput);
  Request := AInput.CopyRequest;
  if Length(Request.Sources) = 0 then
    Exit(TOperationOutcome.Create(osFailed, 'No files were selected'));
  for Source in Request.Sources do
  begin
    if AInput.HasAttributeChanges then
      Result := FPort.ApplyAttributes(Source, AInput.AttributeChanges, AInput.Recursive,
        AInput.SetModified, AInput.ModifiedAt, AContext)
    else
      Result := FPort.SetAttributes(Source, AInput.Attributes, AContext);
    if Result.Status <> osSucceeded then
      Exit;
  end;
  Result := TOperationOutcome.Create(osSucceeded);
end;

constructor TShowProperties.Create(const APort: IFileProperties);
begin
  inherited Create;
  FPort := APort;
end;

function TShowProperties.Execute(const AInput: TFileCommandContext; const AContext: TOperationContext;
  out AOutput: TNoOutput): TOperationOutcome;
var
  Request: TCopyRequest;
begin
  AOutput := Default(TNoOutput);
  Request := AInput.CopyRequest;
  if Length(Request.Sources) = 0 then
    Exit(TOperationOutcome.Create(osFailed, 'No files were selected'));
  Result := FPort.ShowProperties(Request.Sources, AContext);
end;

end.
