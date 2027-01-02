unit FF2P.Presentation.ErrorReporter;

interface

uses
  System.SysUtils,
  FF2P.Core.ErrorLog;

type
  // Logs an unhandled error first and shows it second, so the record survives a failed dialog.
  TErrorReporter = class
  private
    FLog: IErrorLog;
    FShow: TProc<Exception>;
    FClock: TFunc<TDateTime>;
  public
    constructor Create(const ALog: IErrorLog; const AShow: TProc<Exception>;
      const AClock: TFunc<TDateTime> = nil);
    procedure Log(const ASource: string; AError: Exception);
    // Matches TExceptionEvent of the application object.
    procedure Handle(Sender: TObject; AError: Exception);
  end;

implementation

constructor TErrorReporter.Create(const ALog: IErrorLog; const AShow: TProc<Exception>;
  const AClock: TFunc<TDateTime>);
begin
  inherited Create;
  FLog := ALog;
  FShow := AShow;
  FClock := AClock;
  if not Assigned(FClock) then
    FClock :=
      function: TDateTime
      begin
        Result := Now;
      end;
end;

procedure TErrorReporter.Log(const ASource: string; AError: Exception);
var
  Entry: TErrorRecord;
begin
  if AError is EAbort then
    Exit;
  Entry.At := FClock();
  Entry.Source := ASource;
  Entry.ErrorClass := AError.ClassName;
  Entry.Message := AError.Message;
  Entry.Stack := AError.StackTrace;
  FLog.Write(Entry);
end;

procedure TErrorReporter.Handle(Sender: TObject; AError: Exception);
begin
  if AError is EAbort then
    Exit;
  Log('application', AError);
  if Assigned(FShow) then
    FShow(AError);
end;

end.
