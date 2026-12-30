unit FF2P.Presentation.FileDrag;

interface

uses
  System.SysUtils,
  FF2P.Core.FilePorts;

type
  TFileDragKind = (fdkCopy, fdkMove, fdkShortcut);

  TFileDragRequest = record
    Sources: TArray<TFileLocation>;
    Destination: TFileLocation;
    Kind: TFileDragKind;
    SourcePanelId: string;
    // The folder a bookmark made from this drag points to; empty for foreign files.
    Folder: string;
    RightButton: Boolean;
    FromClipboard: Boolean;
  end;

function ReachedDragThreshold(ADeltaX, ADeltaY: Single): Boolean;
function DragKindFromModifiers(ACtrl, AShift: Boolean; const ADefault: TFileDragKind): TFileDragKind;
function CanDropInto(const ASources: TArray<TFileLocation>; const ADestination: TFileLocation): Boolean;

function CanDropInPanel(const ARequest: TFileDragRequest; const APanelId: string;
  const ADestination: TFileLocation): Boolean;

implementation

function ReachedDragThreshold(ADeltaX, ADeltaY: Single): Boolean;
const
  Distance = 4;
begin
  Result := Sqr(ADeltaX) + Sqr(ADeltaY) >= Sqr(Distance);
end;

function CanDropInPanel(const ARequest: TFileDragRequest; const APanelId: string;
  const ADestination: TFileLocation): Boolean;
begin
  Result := ((ARequest.SourcePanelId = '') or not SameText(ARequest.SourcePanelId, APanelId)) and
    CanDropInto(ARequest.Sources, ADestination);
end;

function DragKindFromModifiers(ACtrl, AShift: Boolean; const ADefault: TFileDragKind): TFileDragKind;
begin
  if ACtrl then
    Result := fdkCopy
  else if AShift then
    Result := fdkMove
  else
    Result := ADefault;
end;

function CanDropInto(const ASources: TArray<TFileLocation>; const ADestination: TFileLocation): Boolean;
var
  Source: TFileLocation;
begin
  Result := (ADestination.Path <> '') and (Length(ASources) > 0);
  if not Result then
    Exit;
  for Source in ASources do
  begin
    if Source.Path = '' then
      Exit(False);
    if SameText(ExcludeTrailingPathDelimiter(Source.Path),
      ExcludeTrailingPathDelimiter(ADestination.Path)) then
      Exit(False);
  end;
end;

end.
