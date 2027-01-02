unit FF2P.Storage.ErrorLogFile;

interface

uses
  System.SyncObjs,
  FF2P.Core.ErrorLog;

const
  ErrorLogMaxBytes = 512 * 1024;
  ErrorLogArchives = 3;

type
  // Appends to errors.log; a full file becomes errors.1.log, the oldest one is dropped.
  TErrorLogFile = class(TInterfacedObject, IErrorLog)
  private
    FDirectory, FBuild: string;
    FMaxBytes: Int64;
    FArchives: Integer;
    FLock: TCriticalSection;
    function ArchiveName(AIndex: Integer): string;
    procedure Append(const AText: string);
    procedure Rotate;
  public
    constructor Create(const ADirectory, ABuild: string; AMaxBytes: Int64 = ErrorLogMaxBytes;
      AArchives: Integer = ErrorLogArchives);
    destructor Destroy; override;
    procedure Write(const AError: TErrorRecord);
    function FileName: string;
  end;

implementation

uses
  System.Classes,
  System.SysUtils,
  System.IOUtils;

constructor TErrorLogFile.Create(const ADirectory, ABuild: string; AMaxBytes: Int64;
  AArchives: Integer);
begin
  inherited Create;
  FDirectory := ADirectory;
  FBuild := ABuild;
  FMaxBytes := AMaxBytes;
  FArchives := AArchives;
  FLock := TCriticalSection.Create;
end;

destructor TErrorLogFile.Destroy;
begin
  FLock.Free;
  inherited;
end;

function TErrorLogFile.FileName: string;
begin
  Result := TPath.Combine(FDirectory, 'errors.log');
end;

function TErrorLogFile.ArchiveName(AIndex: Integer): string;
begin
  Result := TPath.Combine(FDirectory, 'errors.' + AIndex.ToString + '.log');
end;

procedure TErrorLogFile.Rotate;
var
  Index: Integer;
begin
  if not TFile.Exists(FileName) or (TFile.GetSize(FileName) < FMaxBytes) then
    Exit;
  if TFile.Exists(ArchiveName(FArchives)) then
    TFile.Delete(ArchiveName(FArchives));
  for Index := FArchives - 1 downto 1 do
    if TFile.Exists(ArchiveName(Index)) then
      TFile.Move(ArchiveName(Index), ArchiveName(Index + 1));
  TFile.Move(FileName, ArchiveName(1));
end;

procedure TErrorLogFile.Append(const AText: string);
var
  Stream: TFileStream;
  Bytes: TBytes;
  Mode: Word;
begin
  Mode := fmCreate;
  if TFile.Exists(FileName) then
    Mode := fmOpenReadWrite;
  Stream := TFileStream.Create(FileName, Mode or fmShareDenyWrite);
  try
    Bytes := TEncoding.UTF8.GetBytes(AText);
    Stream.Seek(0, soEnd);
    Stream.WriteBuffer(Bytes, Length(Bytes));
  finally
    Stream.Free;
  end;
end;

procedure TErrorLogFile.Write(const AError: TErrorRecord);
begin
  FLock.Enter;
  try
    try
      TDirectory.CreateDirectory(FDirectory);
      Rotate;
      Append(FormatErrorRecord(AError, FBuild));
    except
      // The log is written while another error is being handled: a full disk or
      // a read-only folder must not replace that error with its own.
      on Exception do;
    end;
  finally
    FLock.Leave;
  end;
end;

end.
