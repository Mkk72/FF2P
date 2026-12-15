unit FF2P.Windows.Paths;

interface

uses
  System.SysUtils,
  Winapi.Windows,
  FF2P.Core.FilePorts,
  FF2P.Core.Operations;

const
  LocalProviderId = 'local';

function LocalLocation(const APath: string): TFileLocation;
function RequireLocalPath(const ALocation: TFileLocation): string;
function ToExtendedPath(const APath: string): string;
procedure RequireLeafName(const AName: string);
procedure RequireContainedPath(const ARoot, APath: string; AAllowRoot: Boolean = False);
function WindowsFailure(const AAction: string; AError: DWORD): TOperationOutcome;
function CancellationRequested(const AContext: TOperationContext): Boolean;

implementation

uses
  System.IOUtils, System.StrUtils;

function LocalLocation(const APath: string): TFileLocation;
begin
  Result.ProviderId := LocalProviderId;
  Result.Path := APath;
end;

function ToExtendedPath(const APath: string): string;
begin
  Result := APath;
  if (APath = '') or (APath.StartsWith('\\?\')) or (APath.StartsWith('\\.\')) then
    Exit;
  if APath.StartsWith('\\') then
    Result := '\\?\UNC\' + Copy(APath, 3, MaxInt)
  else if (Length(APath) >= 2) and (APath[2] = ':') then
    Result := '\\?\' + APath;
end;
function RequireLocalPath(const ALocation: TFileLocation): string;
begin
  Result := ALocation.Path;
  if ALocation.ProviderId <> LocalProviderId then
    raise EArgumentException.CreateFmt('Unexpected Windows provider: %s', [ALocation.ProviderId]);

  if (Pos(#0, Result) > 0) or
    not (Result.StartsWith('\\') or
      ((Length(Result) >= 3) and CharInSet(Result[1], ['A'..'Z', 'a'..'z']) and
        (Result[2] = ':') and CharInSet(Result[3], ['\', '/']))) then
    raise EArgumentException.CreateFmt('An absolute Windows path is required: %s', [Result]);
end;

procedure RequireContainedPath(const ARoot, APath: string; AAllowRoot: Boolean);
var
  Root, Candidate, Current, Segment: string;
  Attributes: DWORD;
begin
  Root := ExcludeTrailingPathDelimiter(TPath.GetFullPath(ARoot));
  Candidate := ExcludeTrailingPathDelimiter(TPath.GetFullPath(APath));
  if SameText(Root, Candidate) then
  begin
    if not AAllowRoot then
      raise EArgumentException.Create('The test workspace root cannot be modified');
  end
  else if not SameText(Copy(Candidate, 1, Length(Root) + 1), IncludeTrailingPathDelimiter(Root)) then
    raise EArgumentException.CreateFmt('Path is outside the test workspace: %s', [APath]);

  for Segment in SplitString(Copy(Candidate, Length(Root) + 2, MaxInt), '\') do
    if Segment <> '' then
      RequireLeafName(Segment);
  Current := Candidate;
  while True do
  begin
    Attributes := GetFileAttributesW(PWideChar(Current));
    if (Attributes <> INVALID_FILE_ATTRIBUTES) and
      (Attributes and FILE_ATTRIBUTE_REPARSE_POINT <> 0) then
      raise EArgumentException.CreateFmt('Reparse point in test workspace: %s', [Current]);
    if SameText(Current, Root) then
      Break;
    Current := ExcludeTrailingPathDelimiter(ExtractFileDir(Current));
  end;
end;

procedure RequireLeafName(const AName: string);
var
  Character: Char;
begin
  if (AName = '') or (AName = '.') or (AName = '..') or
    AName.EndsWith('.') or AName.EndsWith(' ') then
    raise EArgumentException.CreateFmt('Invalid file name: %s', [AName]);

  for Character in AName do
    if (Ord(Character) < 32) or CharInSet(Character, ['\', '/', ':', '*', '?', '"', '<', '>', '|']) then
      raise EArgumentException.CreateFmt('Invalid file name: %s', [AName]);
end;

function WindowsFailure(const AAction: string; AError: DWORD): TOperationOutcome;
begin
  Result := TOperationOutcome.Create(osFailed,
    Format('%s: %s (%d)', [AAction, SysErrorMessage(AError), AError]));
end;

function CancellationRequested(const AContext: TOperationContext): Boolean;
begin
  Result := Assigned(AContext.Cancellation) and AContext.Cancellation.IsCancellationRequested;
end;

end.
