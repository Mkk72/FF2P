unit FF2P.Presentation.FileClipboard;

interface

uses
  System.SysUtils,
  FF2P.Core.FilePorts,
  FF2P.Core.Operations,
  FF2P.Core.FileClipboard,
  FF2P.Presentation.Skin,
  FF2P.Presentation.FileDrag;

const
  ClipboardCopyCommandId = 'files.clipboard-copy';
  ClipboardCutCommandId = 'files.clipboard-cut';
  ClipboardPasteCommandId = 'files.clipboard-paste';

type
  TSelectedEntries = reference to function(const ASource: string): TArray<TFileEntry>;
  TFileClipboardStart = reference to procedure(const ARequest: TFileDragRequest;
    const APanelId: string; const ADestination: TFileLocation);

  TFileClipboardCopyAction = class(TInterfacedObject, IOperation<TSkinBinding, TNoOutput>)
  private
    FEntries: TSelectedEntries;
    FClipboard: IFileClipboard;
    FCut: Boolean;
    FEmptyMessage, FSuccessMessage: string;
  public
    constructor Create(const AEntries: TSelectedEntries; const AClipboard: IFileClipboard;
      ACut: Boolean; const AEmptyMessage, ASuccessMessage: string);
    function Execute(const AInput: TSkinBinding; const AContext: TOperationContext;
      out AOutput: TNoOutput): TOperationOutcome;
  end;

  TFileClipboardPasteAction = class(TInterfacedObject, IOperation<TSkinBinding, TNoOutput>)
  private
    FClipboard: IFileClipboard;
    FActivePanelId: TFunc<string>;
    FDestination: TFunc<TFileLocation>;
    FStart: TFileClipboardStart;
    FEmptyMessage, FSuccessMessage: string;
  public
    constructor Create(const AClipboard: IFileClipboard; const AActivePanelId: TFunc<string>;
      const ADestination: TFunc<TFileLocation>; const AStart: TFileClipboardStart;
      const AEmptyMessage, ASuccessMessage: string);
    function Execute(const AInput: TSkinBinding; const AContext: TOperationContext;
      out AOutput: TNoOutput): TOperationOutcome;
  end;

implementation

constructor TFileClipboardCopyAction.Create(const AEntries: TSelectedEntries;
  const AClipboard: IFileClipboard; ACut: Boolean;
  const AEmptyMessage, ASuccessMessage: string);
begin
  inherited Create;
  FEntries := AEntries;
  FClipboard := AClipboard;
  FCut := ACut;
  FEmptyMessage := AEmptyMessage;
  FSuccessMessage := ASuccessMessage;
end;

function TFileClipboardCopyAction.Execute(const AInput: TSkinBinding;
  const AContext: TOperationContext; out AOutput: TNoOutput): TOperationOutcome;
var
  Entries: TArray<TFileEntry>;
  Sources: TArray<TFileLocation>;
  Index: Integer;
begin
  AOutput := Default(TNoOutput);
  if AContext.IsCancelled then
    Exit(TOperationOutcome.Create(osCancelled));
  Entries := FEntries(AInput.Source);
  if Length(Entries) = 0 then
    Exit(TOperationOutcome.Create(osFailed, FEmptyMessage));
  SetLength(Sources, Length(Entries));
  for Index := 0 to High(Entries) do
    Sources[Index] := Entries[Index].Location;
  try
    FClipboard.PutFiles(Sources, FCut);
    Result := TOperationOutcome.Create(osSucceeded, Format(FSuccessMessage, [Length(Sources)]));
  except
    on Error: Exception do
      Result := TOperationOutcome.Create(osFailed, Error.Message);
  end;
end;

constructor TFileClipboardPasteAction.Create(const AClipboard: IFileClipboard;
  const AActivePanelId: TFunc<string>; const ADestination: TFunc<TFileLocation>;
  const AStart: TFileClipboardStart; const AEmptyMessage, ASuccessMessage: string);
begin
  inherited Create;
  FClipboard := AClipboard;
  FActivePanelId := AActivePanelId;
  FDestination := ADestination;
  FStart := AStart;
  FEmptyMessage := AEmptyMessage;
  FSuccessMessage := ASuccessMessage;
end;

function TFileClipboardPasteAction.Execute(const AInput: TSkinBinding;
  const AContext: TOperationContext; out AOutput: TNoOutput): TOperationOutcome;
var
  Sources: TArray<TFileLocation>;
  Cut: Boolean;
  Destination: TFileLocation;
  Request: TFileDragRequest;
begin
  AOutput := Default(TNoOutput);
  if AContext.IsCancelled then
    Exit(TOperationOutcome.Create(osCancelled));
  if not FClipboard.TryGetFiles(Sources, Cut) or (Length(Sources) = 0) then
    Exit(TOperationOutcome.Create(osFailed, FEmptyMessage));
  Destination := FDestination();
  if Destination.Path = '' then
    Exit(TOperationOutcome.Create(osFailed, FEmptyMessage));
  Request := Default(TFileDragRequest);
  Request.Sources := Sources;
  Request.Destination := Destination;
  if Cut then
    Request.Kind := fdkMove
  else
    Request.Kind := fdkCopy;
  Request.FromClipboard := True;
  FStart(Request, FActivePanelId(), Destination);
  Result := TOperationOutcome.Create(osSucceeded, Format(FSuccessMessage, [Length(Sources)]));
end;

end.
