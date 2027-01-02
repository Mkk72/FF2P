unit FF2P.Windows.StackTrace;

interface

// Fills Exception.StackTrace with "module+offset" lines for every exception raised later.
procedure EnableStackTraces;

implementation

uses
  System.SysUtils,
  Winapi.Windows;

const
  MaxFrames = 32;

type
  PStackFrames = ^TStackFrames;
  TStackFrames = record
    Count: Integer;
    Frames: array[0..MaxFrames - 1] of Pointer;
  end;

function CaptureStackBackTrace(FramesToSkip, FramesToCapture: DWORD; BackTrace: Pointer;
  BackTraceHash: PDWORD): Word; stdcall;
  external 'kernel32.dll' name 'RtlCaptureStackBackTrace';

function CaptureFrames(P: System.PExceptionRecord): Pointer;
var
  Stack: PStackFrames;
begin
  New(Stack);
  Stack.Count := CaptureStackBackTrace(1, MaxFrames, @Stack.Frames[0], nil);
  Result := Stack;
end;

function FrameText(AAddress: Pointer): string;
var
  Info: TMemoryBasicInformation;
  Name: array[0..MAX_PATH] of Char;
  Base: NativeUInt;
begin
  Result := '$' + IntToHex(NativeUInt(AAddress));
  if VirtualQuery(AAddress, Info, SizeOf(Info)) = 0 then
    Exit;
  Base := NativeUInt(Info.AllocationBase);
  if (Base <> 0) and (GetModuleFileName(HMODULE(Base), Name, Length(Name)) > 0) then
    Result := ExtractFileName(string(PChar(@Name[0]))) + '+$' +
      IntToHex(NativeUInt(AAddress) - Base, 8);
end;

function FramesText(AInfo: Pointer): string;
var
  Stack: PStackFrames;
  Index: Integer;
begin
  Result := '';
  Stack := AInfo;
  if Stack = nil then
    Exit;
  for Index := 0 to Stack.Count - 1 do
    Result := Result + FrameText(Stack.Frames[Index]) + sLineBreak;
end;

procedure ReleaseFrames(AInfo: Pointer);
begin
  if AInfo <> nil then
    Dispose(PStackFrames(AInfo));
end;

procedure EnableStackTraces;
begin
  // CleanUp first: an exception raised in between must be able to free its frames.
  Exception.CleanUpStackInfoProc := ReleaseFrames;
  Exception.GetStackInfoStringProc := FramesText;
  Exception.GetExceptionStackInfoProc := CaptureFrames;
end;

end.
