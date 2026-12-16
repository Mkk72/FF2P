unit FF2P.Presentation.ContextMenu;

interface

uses
  System.SysUtils,
  FF2P.Core.FilePorts;

type
  TContextMenuTargets = record
    Locations: TArray<TFileLocation>;
    Background: Boolean;
  end;

  TRightHoldDetector = class
  private
    FDelayMs: Cardinal;
    FTolerance: Integer;
    FActive: Boolean;
    FReached: Boolean;
    FPressX, FPressY: Integer;
    FPressTick: Cardinal;
  public
    constructor Create(ADelayMs: Cardinal = 1000; ATolerance: Integer = 4);
    procedure Start(AX, AY: Integer; ATick: Cardinal);
    procedure Move(AX, AY: Integer);
    procedure Cancel;
    function Due(ATick: Cardinal): Boolean;
    function Release(ATick: Cardinal): Boolean;
    property Active: Boolean read FActive;
    property Reached: Boolean read FReached;
  end;

function ResolveContextMenuTargets(const ASelected: TArray<TFileEntry>;
  const ACurrentDirectory: TFileLocation; AForceBackground: Boolean): TContextMenuTargets;

implementation

constructor TRightHoldDetector.Create(ADelayMs: Cardinal; ATolerance: Integer);
begin
  inherited Create;
  FDelayMs := ADelayMs;
  FTolerance := ATolerance;
end;

procedure TRightHoldDetector.Start(AX, AY: Integer; ATick: Cardinal);
begin
  FActive := True;
  FReached := False;
  FPressX := AX;
  FPressY := AY;
  FPressTick := ATick;
end;

procedure TRightHoldDetector.Move(AX, AY: Integer);
var
  DX, DY: Integer;
begin
  if not FActive or FReached then
    Exit;
  DX := AX - FPressX;
  DY := AY - FPressY;
  if Int64(DX) * DX + Int64(DY) * DY > Int64(FTolerance) * FTolerance then
    Cancel;
end;

procedure TRightHoldDetector.Cancel;
begin
  FActive := False;
  FReached := False;
end;

function TRightHoldDetector.Due(ATick: Cardinal): Boolean;
begin
  Result := FActive and not FReached and (ATick - FPressTick > FDelayMs);
  if Result then
    FReached := True;
end;

function TRightHoldDetector.Release(ATick: Cardinal): Boolean;
begin
  Result := FActive and (FReached or (ATick - FPressTick > FDelayMs));
  FActive := False;
  FReached := False;
end;

function ResolveContextMenuTargets(const ASelected: TArray<TFileEntry>;
  const ACurrentDirectory: TFileLocation; AForceBackground: Boolean): TContextMenuTargets;
var
  Entry: TFileEntry;
  Count: Integer;
begin
  Result := Default(TContextMenuTargets);
  if not AForceBackground then
  begin
    SetLength(Result.Locations, Length(ASelected));
    Count := 0;
    for Entry in ASelected do
      if Entry.Name <> '..' then
      begin
        Result.Locations[Count] := Entry.Location;
        Inc(Count);
      end;
    SetLength(Result.Locations, Count);
  end;
  if Length(Result.Locations) = 0 then
  begin
    Result.Background := True;
    SetLength(Result.Locations, 1);
    Result.Locations[0] := ACurrentDirectory;
  end;
end;

end.
