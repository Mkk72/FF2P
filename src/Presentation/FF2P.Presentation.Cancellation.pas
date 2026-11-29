unit FF2P.Presentation.Cancellation;

interface

uses
  System.SyncObjs,
  FF2P.Core.Operations;

type
  ICancellationSource = interface(IOperationCancellation)
    procedure Cancel;
  end;

  TCancellationSource = class(TInterfacedObject, ICancellationSource)
  private
    FCancelled: Integer;
  public
    procedure Cancel;
    function IsCancellationRequested: Boolean;
  end;

implementation

procedure TCancellationSource.Cancel;
begin
  TInterlocked.Exchange(FCancelled, 1);
end;

function TCancellationSource.IsCancellationRequested: Boolean;
begin
  Result := TInterlocked.CompareExchange(FCancelled, 0, 0) <> 0;
end;

end.
