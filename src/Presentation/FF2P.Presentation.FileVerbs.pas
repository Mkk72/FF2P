unit FF2P.Presentation.FileVerbs;

interface

uses
  System.SysUtils,
  FF2P.Core.FilePorts,
  FF2P.Core.Operations,
  FF2P.Presentation.Skin;

const
  OpenWithCommandId = 'files.open-with';
  RunAsCommandId = 'files.run-as';
  RunAsUserCommandId = 'files.run-as-user';

type
  TCursorFileSource = reference to function(const ASource: string;
    out AEntry: TFileEntry): Boolean;

  TFileVerbAction = class(TInterfacedObject, IOperation<TSkinBinding, TNoOutput>)
  private
    FCursor: TCursorFileSource;
    FLauncher: IFileVerbLauncher;
    FVerb, FNoFileMessage: string;
  public
    constructor Create(const ACursor: TCursorFileSource; const ALauncher: IFileVerbLauncher;
      const AVerb, ANoFileMessage: string);
    function Execute(const AInput: TSkinBinding; const AContext: TOperationContext;
      out AOutput: TNoOutput): TOperationOutcome;
  end;

implementation

constructor TFileVerbAction.Create(const ACursor: TCursorFileSource;
  const ALauncher: IFileVerbLauncher; const AVerb, ANoFileMessage: string);
begin
  inherited Create;
  FCursor := ACursor;
  FLauncher := ALauncher;
  FVerb := AVerb;
  FNoFileMessage := ANoFileMessage;
end;

function TFileVerbAction.Execute(const AInput: TSkinBinding;
  const AContext: TOperationContext; out AOutput: TNoOutput): TOperationOutcome;
var
  Entry: TFileEntry;
begin
  AOutput := Default(TNoOutput);
  if AContext.IsCancelled then
    Exit(TOperationOutcome.Create(osCancelled));
  if not FCursor(AInput.Source, Entry) or Entry.IsDirectory then
    Exit(TOperationOutcome.Create(osFailed, FNoFileMessage));
  Result := FLauncher.Launch(Entry.Location, FVerb, AContext);
end;

end.
