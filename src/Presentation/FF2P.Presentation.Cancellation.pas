unit FF2P.Presentation.Cancellation;

interface

uses
  System.SyncObjs,
  FF2P.Core.Operations;

type
  ICancellationSource = interface(IOperationCancellation)
    procedure Cancel;
  end;

  IPausableCancellation = interface(ICancellationSource)
    procedure Pause;
    procedure Resume;
    function IsPaused: Boolean;
  end;

  TCancellationSource = class(TInterfacedObject, ICancellationSource, IPausableCancellation, IOperationPause)
  private
    FCancelled: Integer;
    FPaused: Integer;
  public
    procedure Cancel;
    procedure Pause;
    procedure Resume;
    function IsCancellationRequested: Boolean;
    function IsPaused: Boolean;
  end;

implementation

procedure TCancellationSource.Cancel;
begin
  TInterlocked.Exchange(FCancelled, 1);
  TInterlocked.Exchange(FPaused, 0);
end;

procedure TCancellationSource.Pause;
begin
  if TInterlocked.CompareExchange(FCancelled, 0, 0) = 0 then
    TInterlocked.Exchange(FPaused, 1);
end;

procedure TCancellationSource.Resume;
begin
  TInterlocked.Exchange(FPaused, 0);
end;

function TCancellationSource.IsCancellationRequested: Boolean;
begin
  Result := TInterlocked.CompareExchange(FCancelled, 0, 0) <> 0;
end;

function TCancellationSource.IsPaused: Boolean;
begin
  Result := TInterlocked.CompareExchange(FPaused, 0, 0) <> 0;
end;

end.
