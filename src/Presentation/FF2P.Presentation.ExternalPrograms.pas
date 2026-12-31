unit FF2P.Presentation.ExternalPrograms;

interface

uses
  FF2P.Core.FilePorts,
  FF2P.Core.Operations,
  FF2P.Presentation.Skin;

const
  ViewFileCommandId = 'files.view';
  EditFileCommandId = 'files.edit';
  ViewExternalCommandId = 'files.view-external';
  EditExternalCommandId = 'files.edit-external';
  DefaultViewerProgram = 'Modules\Viewer\QuickLook\QuickLook.exe';
  DefaultEditorProgram = 'Modules\Editor\Npp\notepad++.exe';

type
  TExternalProgramSettings = record
    Viewer, Editor: string;
    InternalViewer: Boolean;
  end;

  TExternalProgramPathProvider = reference to function: string;

  IExternalProgramLauncher = interface
    function Launch(const AExecutable: string; const AFile: TFileLocation): TOperationOutcome;
  end;

  TFileCursorSource = reference to function(const ASource: string; out AEntry: TFileEntry): Boolean;

  TExternalProgramAction = class(TInterfacedObject, IOperation<TSkinBinding, TNoOutput>)
  private
    FSource: TFileCursorSource;
    FLauncher: IExternalProgramLauncher;
    FExecutable, FNoFileMessage: string;
    FExecutableProvider: TExternalProgramPathProvider;
  public
    constructor Create(const ASource: TFileCursorSource; const ALauncher: IExternalProgramLauncher;
      const AExecutable, ANoFileMessage: string);
    constructor CreateDynamic(const ASource: TFileCursorSource;
      const ALauncher: IExternalProgramLauncher;
      const AExecutable: TExternalProgramPathProvider; const ANoFileMessage: string);
    function Execute(const AInput: TSkinBinding; const AContext: TOperationContext;
      out AOutput: TNoOutput): TOperationOutcome;
  end;

function DefaultExternalProgramSettings: TExternalProgramSettings;

implementation

constructor TExternalProgramAction.Create(const ASource: TFileCursorSource;
  const ALauncher: IExternalProgramLauncher; const AExecutable, ANoFileMessage: string);
begin
  inherited Create;
  FSource := ASource;
  FLauncher := ALauncher;
  FExecutable := AExecutable;
  FNoFileMessage := ANoFileMessage;
end;

constructor TExternalProgramAction.CreateDynamic(const ASource: TFileCursorSource;
  const ALauncher: IExternalProgramLauncher;
  const AExecutable: TExternalProgramPathProvider; const ANoFileMessage: string);
begin
  inherited Create;
  FSource := ASource;
  FLauncher := ALauncher;
  FExecutableProvider := AExecutable;
  FNoFileMessage := ANoFileMessage;
end;

function TExternalProgramAction.Execute(const AInput: TSkinBinding;
  const AContext: TOperationContext; out AOutput: TNoOutput): TOperationOutcome;
var
  Entry: TFileEntry;
  Executable: string;
begin
  AOutput := Default(TNoOutput);
  if Assigned(AContext.Cancellation) and AContext.Cancellation.IsCancellationRequested then
    Exit(TOperationOutcome.Create(osCancelled));
  if not FSource(AInput.Source, Entry) or Entry.IsDirectory or (Entry.Location.Path = '') then
    Exit(TOperationOutcome.Create(osFailed, FNoFileMessage));
  Executable := FExecutable;
  if Assigned(FExecutableProvider) then
    Executable := FExecutableProvider();
  Result := FLauncher.Launch(Executable, Entry.Location);
end;

function DefaultExternalProgramSettings: TExternalProgramSettings;
begin
  Result.Viewer := DefaultViewerProgram;
  Result.Editor := DefaultEditorProgram;
  Result.InternalViewer := True;
end;

end.
