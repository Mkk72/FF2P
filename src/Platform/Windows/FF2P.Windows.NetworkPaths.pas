unit FF2P.Windows.NetworkPaths;

interface

function ToUncPath(const APath: string): string;

implementation

uses
  System.SysUtils,
  Winapi.Windows;

function WNetGetConnectionW(lpLocalName: LPCWSTR; lpRemoteName: LPWSTR;
  lpnLength: LPDWORD): DWORD; stdcall; external 'mpr.dll' name 'WNetGetConnectionW';

function ToUncPath(const APath: string): string;
var
  Drive, Remote: string;
  Buffer: array[0..1023] of WideChar;
  Size: DWORD;
begin
  Result := APath;
  if (APath = '') or (APath.StartsWith('\\')) then
    Exit;
  if (Length(APath) < 2) or (APath[2] <> ':') then
    Exit;
  Drive := Copy(APath, 1, 2);
  Size := Length(Buffer);
  FillChar(Buffer, SizeOf(Buffer), 0);
  if WNetGetConnectionW(PWideChar(Drive), @Buffer[0], @Size) = NO_ERROR then
  begin
    Remote := string(@Buffer[0]);
    if Remote <> '' then
      Result := ExcludeTrailingPathDelimiter(Remote) + Copy(APath, 3, MaxInt);
  end;
end;

end.
