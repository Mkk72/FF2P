unit FF2P.Presentation.PanelCommands;

interface

uses
  System.SysUtils,
  FF2P.Core.FilePorts,
  FF2P.Core.Operations,
  FF2P.Presentation.Skin;

const
  SwapPanelsCommandId = 'panel.swap';
  OpenInPeerCommandId = 'panel.open-in-peer';

type
  TPanelIdsSource = reference to function: TArray<string>;
  TPanelLocationSource = reference to function(const APanelId: string): TFileLocation;
  TPanelNavigation = reference to procedure(const APanelId, APath: string);
  TPanelRoleResolver = reference to function(const ASource: string): string;
  TCursorEntrySource = reference to function(const ASource: string;
    out AEntry: TFileEntry): Boolean;

  TSwapPanelsAction = class(TInterfacedObject, IOperation<TSkinBinding, TNoOutput>)
  private
    FIds: TPanelIdsSource;
    FLocation: TPanelLocationSource;
    FNavigate: TPanelNavigation;
    FWrongCountMessage: string;
  public
    constructor Create(const AIds: TPanelIdsSource; const ALocation: TPanelLocationSource;
      const ANavigate: TPanelNavigation; const AWrongCountMessage: string);
    function Execute(const AInput: TSkinBinding; const AContext: TOperationContext;
      out AOutput: TNoOutput): TOperationOutcome;
  end;

  TOpenInPeerAction = class(TInterfacedObject, IOperation<TSkinBinding, TNoOutput>)
  private
    FResolveRole: TPanelRoleResolver;
    FCursor: TCursorEntrySource;
    FNavigate: TPanelNavigation;
    FFileCursorMessage: string;
  public
    constructor Create(const AResolveRole: TPanelRoleResolver; const ACursor: TCursorEntrySource;
      const ANavigate: TPanelNavigation; const AFileCursorMessage: string);
    function Execute(const AInput: TSkinBinding; const AContext: TOperationContext;
      out AOutput: TNoOutput): TOperationOutcome;
  end;

implementation

constructor TSwapPanelsAction.Create(const AIds: TPanelIdsSource;
  const ALocation: TPanelLocationSource; const ANavigate: TPanelNavigation;
  const AWrongCountMessage: string);
begin
  inherited Create;
  FIds := AIds;
  FLocation := ALocation;
  FNavigate := ANavigate;
  FWrongCountMessage := AWrongCountMessage;
end;

function TSwapPanelsAction.Execute(const AInput: TSkinBinding;
  const AContext: TOperationContext; out AOutput: TNoOutput): TOperationOutcome;
var
  Ids: TArray<string>;
  FirstPath, SecondPath: string;
begin
  AOutput := Default(TNoOutput);
  if AContext.IsCancelled then
    Exit(TOperationOutcome.Create(osCancelled));
  Ids := FIds();
  if Length(Ids) <> 2 then
    Exit(TOperationOutcome.Create(osFailed, FWrongCountMessage));
  FirstPath := FLocation(Ids[0]).Path;
  SecondPath := FLocation(Ids[1]).Path;
  if (FirstPath = '') or (SecondPath = '') then
    Exit(TOperationOutcome.Create(osFailed, FWrongCountMessage));
  FNavigate(Ids[0], SecondPath);
  FNavigate(Ids[1], FirstPath);
  Result := TOperationOutcome.Create(osSucceeded);
end;

constructor TOpenInPeerAction.Create(const AResolveRole: TPanelRoleResolver;
  const ACursor: TCursorEntrySource; const ANavigate: TPanelNavigation;
  const AFileCursorMessage: string);
begin
  inherited Create;
  FResolveRole := AResolveRole;
  FCursor := ACursor;
  FNavigate := ANavigate;
  FFileCursorMessage := AFileCursorMessage;
end;

function TOpenInPeerAction.Execute(const AInput: TSkinBinding;
  const AContext: TOperationContext; out AOutput: TNoOutput): TOperationOutcome;
var
  PeerId: string;
  Entry: TFileEntry;
begin
  AOutput := Default(TNoOutput);
  if AContext.IsCancelled then
    Exit(TOperationOutcome.Create(osCancelled));
  PeerId := FResolveRole('peer');
  if PeerId = '' then
    Exit(TOperationOutcome.Create(osFailed, FFileCursorMessage));
  if not FCursor(AInput.Source, Entry) or not Entry.IsDirectory then
    Exit(TOperationOutcome.Create(osFailed, FFileCursorMessage));
  FNavigate(PeerId, Entry.Location.Path);
  Result := TOperationOutcome.Create(osSucceeded);
end;

end.
