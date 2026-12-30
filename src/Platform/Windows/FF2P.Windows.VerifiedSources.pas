unit FF2P.Windows.VerifiedSources;

interface

uses
  System.Generics.Collections;

type
  TVerifiedSource = record
  private
    FPath, FSavedCopy: string;
    FDirectory: Boolean;
  public
    class function Verify(const ASource, ACopy: string): TVerifiedSource; static;
    property Path: string read FPath;
    class procedure RemoveMatchingFile(const ASource, ACopy: string); static;
    procedure RemoveIfUnchanged;
  end;

procedure VerifySource(const ASource, ACopy: string; const AVerified: TList<TVerifiedSource>);

implementation

uses
  System.Classes,
  System.IOUtils,
  System.SysUtils,
  Winapi.Windows;

function MatchesSavedCopy(const ASource: TStream; const ACopy: string): Boolean;
var
  Saved: TFileStream;
  Buffer1, Buffer2: TBytes;
  Count: Integer;
begin
  Result := False;
  Saved := TFileStream.Create(ACopy, fmOpenRead or fmShareDenyWrite);
  try
    if ASource.Size <> Saved.Size then
      Exit;
    SetLength(Buffer1, 65536);
    SetLength(Buffer2, Length(Buffer1));
    repeat
      Count := ASource.Read(Buffer1[0], Length(Buffer1));
      if (Saved.Read(Buffer2[0], Count) <> Count) or
        not CompareMem(@Buffer1[0], @Buffer2[0], Count) then
        Exit;
    until Count = 0;
    Result := True;
  finally
    Saved.Free;
  end;
end;

class procedure TVerifiedSource.RemoveMatchingFile(const ASource, ACopy: string);
var
  Source: TVerifiedSource;
begin
  Source.FPath := ASource;
  Source.FSavedCopy := ACopy;
  Source.FDirectory := False;
  Source.RemoveIfUnchanged;
end;

class function TVerifiedSource.Verify(const ASource, ACopy: string): TVerifiedSource;
var
  Source: TFileStream;
begin
  if (FileGetAttr(ASource) and FILE_ATTRIBUTE_REPARSE_POINT) <> 0 then
    raise EInOutError.Create('Cannot verify link or missing source: ' + ASource);
  Result.FPath := ASource;
  Result.FSavedCopy := ACopy;
  Result.FDirectory := TDirectory.Exists(ASource);
  if Result.FDirectory then
  begin
    if not TDirectory.Exists(ACopy) then
      raise EInOutError.Create('Directory missing from the saved copy: ' + ASource);
    Exit;
  end;
  Source := TFileStream.Create(ASource, fmOpenRead or fmShareDenyWrite);
  try
    if not MatchesSavedCopy(Source, ACopy) then
      raise EInOutError.Create('File missing or changed during transfer: ' + ASource);
  finally
    Source.Free;
  end;
end;

function SetDeletionInfo(AFile: THandle; AClass: Integer; AData: Pointer;
  ASize: DWORD): BOOL; stdcall; external 'kernel32.dll' name 'SetFileInformationByHandle';

procedure TVerifiedSource.RemoveIfUnchanged;
const
  FileDispositionInfo = 4;
  DeleteAccess = $00010000;
var
  Handle: THandle;
  Source: THandleStream;
  MarkDelete: BOOL;
  Info: TByHandleFileInformation;
begin
  if FDirectory then
  begin
    if not RemoveDirectoryW(PWideChar(FPath)) then
      RaiseLastOSError;
    Exit;
  end;
  // Compare and mark the very same file for deletion. Deny concurrent writes and renames.
  Handle := CreateFileW(PWideChar(FPath), GENERIC_READ or DeleteAccess, FILE_SHARE_READ,
    nil, OPEN_EXISTING, FILE_FLAG_OPEN_REPARSE_POINT or FILE_FLAG_SEQUENTIAL_SCAN, 0);
  if Handle = INVALID_HANDLE_VALUE then
    RaiseLastOSError;
  try
    if not GetFileInformationByHandle(Handle, Info) then
      RaiseLastOSError;
    if (Info.dwFileAttributes and FILE_ATTRIBUTE_REPARSE_POINT) <> 0 then
      raise EInOutError.Create('Source became a link: ' + FPath);
    Source := THandleStream.Create(Handle);
    try
      if not MatchesSavedCopy(Source, FSavedCopy) then
        raise EInOutError.Create('Source changed after verification: ' + FPath);
      MarkDelete := True;
      if not SetDeletionInfo(Handle, FileDispositionInfo, @MarkDelete, SizeOf(MarkDelete)) then
        RaiseLastOSError;
    finally
      Source.Free;
    end;
  finally
    CloseHandle(Handle);
  end;
end;

procedure VerifySource(const ASource, ACopy: string; const AVerified: TList<TVerifiedSource>);
var
  Entry: string;
  Verified: TVerifiedSource;
begin
  Verified := TVerifiedSource.Verify(ASource, ACopy);
  if Verified.FDirectory then
    for Entry in TDirectory.GetFileSystemEntries(ASource) do
      VerifySource(Entry, TPath.Combine(ACopy, ExtractFileName(Entry)), AVerified);
  AVerified.Add(Verified);
end;

end.
