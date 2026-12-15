unit FF2P.Windows.FileClipboard;

interface

uses
  FF2P.Core.FilePorts,
  FF2P.Core.FileClipboard;

type
  TWindowsFileClipboard = class(TInterfacedObject, IFileClipboard)
  public
    procedure PutFiles(const ASources: TArray<TFileLocation>; ACut: Boolean);
    function TryGetFiles(out ASources: TArray<TFileLocation>; out ACut: Boolean): Boolean;
  end;

implementation

uses
  System.SysUtils,
  Winapi.Windows,
  Winapi.ShellAPI,
  FF2P.Windows.Paths;

const
  PreferredDropEffectFormat = 'Preferred DropEffect';
  DropEffectCopy = 1;
  DropEffectMove = 2;

type
  TClipboardDropFiles = record
    pFiles: DWORD;
    pt: TPoint;
    fNC: BOOL;
    fWide: BOOL;
  end;
  PClipboardDropFiles = ^TClipboardDropFiles;

function OpenClipboardWithRetry: Boolean;
var
  Attempt: Integer;
begin
  Result := False;
  for Attempt := 1 to 20 do
  begin
    if OpenClipboard(0) then
      Exit(True);
    Sleep(25);
  end;
end;

procedure TWindowsFileClipboard.PutFiles(const ASources: TArray<TFileLocation>; ACut: Boolean);
var
  Paths: TArray<string>;
  Index: Integer;
  TotalSize: Integer;
  DropHandle, EffectHandle: HGLOBAL;
  Bytes: PByte;
  Cursor: PWideChar;
  Effect: PDWORD;
  EffectFormat: UINT;
begin
  SetLength(Paths, Length(ASources));
  for Index := 0 to High(ASources) do
    Paths[Index] := RequireLocalPath(ASources[Index]);
  if Length(Paths) = 0 then
    raise EArgumentException.Create('No files were selected');

  TotalSize := SizeOf(TClipboardDropFiles);
  for Index := 0 to High(Paths) do
    Inc(TotalSize, (Length(Paths[Index]) + 1) * SizeOf(Char));
  Inc(TotalSize, SizeOf(Char));

  DropHandle := GlobalAlloc(GMEM_MOVEABLE or GMEM_ZEROINIT, TotalSize);
  if DropHandle = 0 then
    raise EOutOfMemory.Create('Cannot allocate clipboard memory');
  Bytes := GlobalLock(DropHandle);
  if Bytes = nil then
  begin
    GlobalFree(DropHandle);
    raise EOutOfMemory.Create('Cannot lock clipboard memory');
  end;
  try
    PClipboardDropFiles(Bytes)^.pFiles := SizeOf(TClipboardDropFiles);
    PClipboardDropFiles(Bytes)^.fWide := True;
    Cursor := PWideChar(Bytes + SizeOf(TClipboardDropFiles));
    for Index := 0 to High(Paths) do
    begin
      Move(PWideChar(Paths[Index])^, Cursor^, (Length(Paths[Index]) + 1) * SizeOf(Char));
      Inc(Cursor, Length(Paths[Index]) + 1);
    end;
  finally
    GlobalUnlock(DropHandle);
  end;

  EffectHandle := GlobalAlloc(GMEM_MOVEABLE or GMEM_ZEROINIT, SizeOf(DWORD));
  if EffectHandle <> 0 then
  begin
    Effect := PDWORD(GlobalLock(EffectHandle));
    if Assigned(Effect) then
    begin
      if ACut then
        Effect^ := DropEffectMove
      else
        Effect^ := DropEffectCopy;
      GlobalUnlock(EffectHandle);
    end;
  end;

  if not OpenClipboardWithRetry then
  begin
    GlobalFree(DropHandle);
    if EffectHandle <> 0 then
      GlobalFree(EffectHandle);
    raise Exception.Create('The clipboard is busy');
  end;
  try
    EmptyClipboard;
    if SetClipboardData(CF_HDROP, DropHandle) = 0 then
    begin
      GlobalFree(DropHandle);
      if EffectHandle <> 0 then
        GlobalFree(EffectHandle);
      raise Exception.CreateFmt('Cannot put files on the clipboard: %d', [GetLastError]);
    end;
    if EffectHandle <> 0 then
    begin
      EffectFormat := RegisterClipboardFormat(PreferredDropEffectFormat);
      if (EffectFormat <> 0) and (SetClipboardData(EffectFormat, EffectHandle) = 0) then
        GlobalFree(EffectHandle);
    end;
  finally
    CloseClipboard;
  end;
end;

function TWindowsFileClipboard.TryGetFiles(out ASources: TArray<TFileLocation>;
  out ACut: Boolean): Boolean;
var
  Drop: HDROP;
  Count, Index, Length: Integer;
  Path: string;
  EffectHandle: THandle;
  Effect: PDWORD;
  EffectFormat: UINT;
begin
  ASources := nil;
  ACut := False;
  Result := False;
  if not OpenClipboardWithRetry then
    Exit;
  try
    if not IsClipboardFormatAvailable(CF_HDROP) then
      Exit;
    Drop := GetClipboardData(CF_HDROP);
    if Drop = 0 then
      Exit;
    Count := DragQueryFileW(Drop, $FFFFFFFF, nil, 0);
    for Index := 0 to Count - 1 do
    begin
      Length := DragQueryFileW(Drop, Index, nil, 0);
      if Length <= 0 then
        Continue;
      SetLength(Path, Length + 1);
      DragQueryFileW(Drop, Index, PWideChar(Path), Length + 1);
      SetLength(Path, Length);
      SetLength(ASources, System.Length(ASources) + 1);
      ASources[High(ASources)] := LocalLocation(Path);
    end;
    EffectFormat := RegisterClipboardFormat(PreferredDropEffectFormat);
    if EffectFormat <> 0 then
    begin
      EffectHandle := GetClipboardData(EffectFormat);
      if EffectHandle <> 0 then
      begin
        Effect := PDWORD(GlobalLock(EffectHandle));
        if Assigned(Effect) then
        try
          ACut := (Effect^ and DropEffectMove) <> 0;
        finally
          GlobalUnlock(EffectHandle);
        end;
      end;
    end;
    Result := System.Length(ASources) > 0;
  finally
    CloseClipboard;
  end;
end;

end.
