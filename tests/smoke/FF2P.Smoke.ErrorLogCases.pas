unit FF2P.Smoke.ErrorLogCases;

interface

procedure RunErrorLogSmoke;

implementation

uses
  System.SysUtils,
  System.IOUtils,
  FF2P.Core.ErrorLog,
  FF2P.Presentation.ErrorReporter,
  FF2P.Smoke.Temp,
  FF2P.Storage.ErrorLogFile,
  FF2P.Windows.StackTrace;

type
  TMemoryErrorLog = class(TInterfacedObject, IErrorLog)
  public
    Entries: TArray<TErrorRecord>;
    procedure Write(const AError: TErrorRecord);
  end;

procedure TMemoryErrorLog.Write(const AError: TErrorRecord);
begin
  Entries := Entries + [AError];
end;

procedure Check(const ACondition: Boolean; const AScenario: string);
begin
  if not ACondition then
    raise Exception.Create('FAIL: ' + AScenario);
  Writeln('PASS: ', AScenario);
end;

function SampleError(const AMessage: string): TErrorRecord;
begin
  Result := Default(TErrorRecord);
  Result.At := EncodeDate(2027, 1, 2) + EncodeTime(9, 8, 7, 6);
  Result.Source := 'application';
  Result.ErrorClass := 'EConvertError';
  Result.Message := AMessage;
end;

procedure CheckFormat;
var
  Entry: TErrorRecord;
  Text: string;
begin
  Entry := SampleError('first'#13#10'second');
  Entry.Stack := 'FF2P.exe+$00001234';
  Text := FormatErrorRecord(Entry, 'FF2P 2027-01-02 Win64');
  Check(Text = '2027-01-02 09:08:07.006 [application] EConvertError'#13#10 +
    '  first'#13#10'  second'#13#10'  Build: FF2P 2027-01-02 Win64'#13#10 +
    '  Stack:'#13#10'  FF2P.exe+$00001234'#13#10#13#10,
    'error record keeps time, class, every message line, build and stack');
  Check(not FormatErrorRecord(SampleError('x'), 'b').Contains('Stack:'),
    'error record omits an empty stack');
end;

procedure CheckReporter;
var
  Memory: TMemoryErrorLog;
  Log: IErrorLog;
  Reporter: TErrorReporter;
  Error: Exception;
  Shown, LoggedBeforeShow: Integer;
begin
  Memory := TMemoryErrorLog.Create;
  Log := Memory;
  Shown := 0;
  LoggedBeforeShow := 0;
  Reporter := TErrorReporter.Create(Log,
    procedure(AError: Exception)
    begin
      Inc(Shown);
      LoggedBeforeShow := Length(Memory.Entries);
    end,
    function: TDateTime
    begin
      Result := EncodeDate(2027, 1, 2);
    end);
  try
    Error := EConvertError.Create('bad value');
    try
      Reporter.Handle(nil, Error);
      Check((Shown = 1) and (LoggedBeforeShow = 1) and
        (Memory.Entries[0].ErrorClass = 'EConvertError') and
        (Memory.Entries[0].Message = 'bad value') and
        (Memory.Entries[0].At = EncodeDate(2027, 1, 2)),
        'unhandled error is logged before it is shown');
      Reporter.Log('startup', Error);
      Check((Shown = 1) and (Length(Memory.Entries) = 2) and
        (Memory.Entries[1].Source = 'startup'), 'startup error is logged without a dialog');
    finally
      Error.Free;
    end;
    Error := EAbort.Create('cancel');
    try
      Reporter.Handle(nil, Error);
      Check((Shown = 1) and (Length(Memory.Entries) = 2),
        'silent abort is neither logged nor shown');
    finally
      Error.Free;
    end;
  finally
    Reporter.Free;
  end;
end;

procedure CheckFile(const ARoot: string);
var
  Log: IErrorLog;
  Directory, Current: string;
  Index: Integer;
begin
  Directory := TPath.Combine(ARoot, 'logs');
  Current := TPath.Combine(Directory, 'errors.log');
  // One record is larger than the limit, so every next write rotates.
  Log := TErrorLogFile.Create(Directory, 'build', 10, 2);
  Log.Write(SampleError('Ошибка 1'));
  Check(TFile.ReadAllText(Current, TEncoding.UTF8).Contains('Ошибка 1'),
    'error log creates its folder and keeps Cyrillic text');
  for Index := 2 to 4 do
    Log.Write(SampleError('Ошибка ' + Index.ToString));
  Check(TFile.ReadAllText(Current, TEncoding.UTF8).Contains('Ошибка 4') and
    TFile.ReadAllText(TPath.Combine(Directory, 'errors.1.log'), TEncoding.UTF8).Contains('Ошибка 3') and
    TFile.ReadAllText(TPath.Combine(Directory, 'errors.2.log'), TEncoding.UTF8).Contains('Ошибка 2') and
    (Length(TDirectory.GetFiles(Directory)) = 3),
    'error log rotates and drops the oldest file');

  Directory := TPath.Combine(ARoot, 'appended');
  Log := TErrorLogFile.Create(Directory, 'build');
  Log.Write(SampleError('one'));
  Log.Write(SampleError('two'));
  Current := TFile.ReadAllText(TPath.Combine(Directory, 'errors.log'), TEncoding.UTF8);
  Check(Current.Contains('one') and Current.Contains('two') and
    (Length(TDirectory.GetFiles(Directory)) = 1), 'error log appends below the size limit');

  Current := TPath.Combine(ARoot, 'occupied');
  TFile.WriteAllText(Current, 'x');
  Log := TErrorLogFile.Create(Current, 'build');
  Log.Write(SampleError('lost'));
  Check(TFile.ReadAllText(Current) = 'x', 'an unwritable log folder does not raise a second error');
end;

procedure CheckStack;
var
  Stack: string;
begin
  EnableStackTraces;
  try
    raise EConvertError.Create('stack');
  except
    on Error: Exception do
      Stack := Error.StackTrace;
  end;
  Check(Stack.Contains(ExtractFileName(ParamStr(0)) + '+$'),
    'raised exception carries module offsets in its stack');
end;

procedure RunErrorLogSmoke;
var
  Root: string;
begin
  CheckFormat;
  CheckReporter;
  Root := CreateSmokeRoot('ERRORS');
  try
    CheckFile(Root);
  finally
    RemoveSmokeRoot(Root);
  end;
  CheckStack;
end;

end.
