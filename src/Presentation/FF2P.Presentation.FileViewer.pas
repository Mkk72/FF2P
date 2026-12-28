unit FF2P.Presentation.FileViewer;

interface

uses
  System.SysUtils,
  FF2P.Core.FilePorts,
  FF2P.Core.Operations,
  FF2P.Core.ArchiveFileSystem,
  FF2P.Core.Signatures,
  FF2P.Presentation.Skin,
  FF2P.Presentation.ExternalPrograms;

type
  TFileViewerOpen = reference to function(const ALocalPath, ADisplayPath: string;
    out AError: string): Boolean;

  TFileViewerAction = class(TInterfacedObject, IOperation<TSkinBinding, TNoOutput>)
  private
    FSource: TFileCursorSource;
    FCatalog: IArchiveCatalog;
    FOpen: TFileViewerOpen;
    FNoFileMessage: string;
  public
    constructor Create(const ASource: TFileCursorSource; const ACatalog: IArchiveCatalog;
      const AOpen: TFileViewerOpen; const ANoFileMessage: string);
    function Execute(const AInput: TSkinBinding; const AContext: TOperationContext;
      out AOutput: TNoOutput): TOperationOutcome;
  end;

  // Opens a local file whose extension does not identify an image, but whose signature
  // is a known image format (for example a PNG named .tplv), through the configured
  // viewer. Files with a normal extension or non-image content keep the usual opener.
  TContentAwareFileOpener = class(TInterfacedObject, IFileOpen)
  private
    FInner: IFileOpen;
    FOpenImage: TFileViewerOpen;
  public
    constructor Create(const AInner: IFileOpen; const AOpenImage: TFileViewerOpen);
    function Open(const ALocation: TFileLocation;
      const AContext: TOperationContext): TOperationOutcome;
  end;

implementation

constructor TFileViewerAction.Create(const ASource: TFileCursorSource;
  const ACatalog: IArchiveCatalog; const AOpen: TFileViewerOpen;
  const ANoFileMessage: string);
begin
  inherited Create;
  FSource := ASource;
  FCatalog := ACatalog;
  FOpen := AOpen;
  FNoFileMessage := ANoFileMessage;
end;

function TFileViewerAction.Execute(const AInput: TSkinBinding;
  const AContext: TOperationContext; out AOutput: TNoOutput): TOperationOutcome;
var
  Entry: TFileEntry;
  Location: TArchiveLocation;
  LocalPath, ErrorText: string;
begin
  AOutput := Default(TNoOutput);
  if AContext.IsCancelled then
    Exit(TOperationOutcome.Create(osCancelled));
  if not FSource(AInput.Source, Entry) or Entry.IsDirectory or
    (Entry.Location.Path = '') then
    Exit(TOperationOutcome.Create(osFailed, FNoFileMessage));
  LocalPath := Entry.Location.Path;
  if ParseArchiveLocation(LocalPath, Location) and Location.IsArchive and
    (Location.InternalPath <> '') and Assigned(FCatalog) then
  begin
    Result := MaterializeArchiveLocation(FCatalog, Entry.Location.Path, False,
      LocalPath);
    if Result.Status <> osSucceeded then
      Exit;
  end;
  ErrorText := '';
  try
    if not FOpen(LocalPath, Entry.Location.Path, ErrorText) then
      Exit(TOperationOutcome.Create(osFailed, ErrorText));
  except
    on Error: Exception do
      Exit(TOperationOutcome.Create(osFailed, Error.Message));
  end;
  Result := TOperationOutcome.Create(osSucceeded);
end;

constructor TContentAwareFileOpener.Create(const AInner: IFileOpen;
  const AOpenImage: TFileViewerOpen);
begin
  inherited Create;
  FInner := AInner;
  FOpenImage := AOpenImage;
end;

function TContentAwareFileOpener.Open(const ALocation: TFileLocation;
  const AContext: TOperationContext): TOperationOutcome;
var
  ErrorText: string;
begin
  if AContext.IsCancelled then
    Exit(TOperationOutcome.Create(osCancelled));
  if Assigned(FOpenImage) and IsLocalImageContentFile(ALocation.Path) then
  begin
    ErrorText := '';
    try
      if FOpenImage(ALocation.Path, ALocation.Path, ErrorText) then
        Exit(TOperationOutcome.Create(osSucceeded));
    except
      on Error: Exception do
        ErrorText := Error.Message;
    end;
    if ErrorText <> '' then
      Exit(TOperationOutcome.Create(osFailed, ErrorText));
  end;
  Result := FInner.Open(ALocation, AContext);
end;

end.
