unit FF2P.Presentation.FileViewer;

interface

uses
  System.SysUtils,
  FF2P.Core.FilePorts,
  FF2P.Core.Operations,
  FF2P.Core.ArchiveFileSystem,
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
    Result := FCatalog.Materialize(Location.ArchivePath, Location.InternalPath,
      False, LocalPath);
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

end.
