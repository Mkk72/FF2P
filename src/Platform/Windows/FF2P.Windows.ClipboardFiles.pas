unit FF2P.Windows.ClipboardFiles;

interface

uses
  System.SysUtils,
  FF2P.Presentation.ClipboardSave;

type
  TWindowsClipboardFileWriter = class(TInterfacedObject, IClipboardFileWriter)
  public
    function WriteNew(const ADirectory, AStem, AExtension: string;
      const ABytes: TBytes): string;
  end;

implementation

uses
  Winapi.Windows,
  System.IOUtils;

function TWindowsClipboardFileWriter.WriteNew(const ADirectory, AStem, AExtension: string;
  const ABytes: TBytes): string;
var
  TempPath, Name: string;
  Index: Integer;
  MoveError: Cardinal;
begin
  TempPath := TPath.Combine(ADirectory, '.ff2p-' + TGUID.NewGuid.ToString + '.tmp');
  try
    TFile.WriteAllBytes(TempPath, ABytes);
    Index := 1;
    Name := AStem;
    repeat
      Result := TPath.Combine(ADirectory, Name + AExtension);
      if MoveFile(PChar(TempPath), PChar(Result)) then
        Exit;
      MoveError := GetLastError;
      if (MoveError <> ERROR_ALREADY_EXISTS) and (MoveError <> ERROR_FILE_EXISTS) then
        RaiseLastOSError(MoveError);
      Inc(Index);
      Name := AStem + '-' + IntToStr(Index);
    until False;
  finally
    Winapi.Windows.DeleteFile(PChar(TempPath));
  end;
end;

end.
