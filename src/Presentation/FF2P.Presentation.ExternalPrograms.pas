unit FF2P.Presentation.ExternalPrograms;

interface

uses
  FF2P.Core.FilePorts,
  FF2P.Core.Operations,
  FF2P.Presentation.Skin;

const
  ViewFileCommandId = 'files.view';
  EditFileCommandId = 'files.edit';
  DefaultViewerProgram = 'external\Viewer\QuickLook\QuickLook.exe';
  DefaultEditorProgram = 'external\Editor\npp\notepad++.exe';

type
  IExternalProgramLauncher = interface
    function Launch(const AExecutable: string; const AFile: TFileLocation): TOperationOutcome;
  end;

  TFileCursorSource = reference to function(const ASource: string; out AEntry: TFileEntry): Boolean;

  TExternalProgramAction = class(TInterfacedObject, IOperation<TSkinBinding, TNoOutput>)
  private
    FSource: TFileCursorSource;
    FLauncher: IExternalProgramLauncher;
    FExecutable, FNoFileMessage: string;
  public
    constructor Create(const ASource: TFileCursorSource; const ALauncher: IExternalProgramLauncher;
      const AExecutable, ANoFileMessage: string);
    function Execute(const AInput: TSkinBinding; const AContext: TOperationContext;
      out AOutput: TNoOutput): TOperationOutcome;
  end;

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

function TExternalProgramAction.Execute(const AInput: TSkinBinding;
  const AContext: TOperationContext; out AOutput: TNoOutput): TOperationOutcome;
var
  Entry: TFileEntry;
begin
  AOutput := Default(TNoOutput);
  if Assigned(AContext.Cancellation) and AContext.Cancellation.IsCancellationRequested then
    Exit(TOperationOutcome.Create(osCancelled));
  if not FSource(AInput.Source, Entry) or Entry.IsDirectory or (Entry.Location.Path = '') then
    Exit(TOperationOutcome.Create(osFailed, FNoFileMessage));
  Result := FLauncher.Launch(FExecutable, Entry.Location);
end;

end.
