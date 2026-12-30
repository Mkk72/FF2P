unit FF2P.Windows.IsoImage;

interface

uses
  FF2P.Core.ArchiveFileSystem,
  FF2P.Core.Archives,
  FF2P.Core.Operations;

function WriteDataIso(const ARequest: TArchivePackRequest): TOperationOutcome;
function CheckEditableIso(const APath: string; out ALabel: string): TOperationOutcome;

function CheckIsoStaging(const ACatalog: IArchiveCatalog; const AArchivePath,
  AStaging: string): TOperationOutcome;

implementation

uses
  System.SysUtils,
  System.Classes,
  System.IOUtils,
  System.Win.ComObj,
  Winapi.ActiveX,
  Winapi.Windows;

const
  SectorSize = 2048;
  IsoAndJoliet = 3;

type
  TIsoSector = array[0..SectorSize - 1] of Byte;

{ Joliet keeps the label as 16 big-endian UCS-2 characters. }
function JolietLabel(const ASector: TIsoSector): string;
var
  Index: Integer;
begin
  Result := '';
  for Index := 0 to 15 do
    Result := Result + Char(ASector[40 + Index * 2] shl 8 or ASector[41 + Index * 2]);
  Result := Trim(Result.Replace(#0, ''));
end;

{ Rock Ridge announces itself in the system use area of the first record of the
  root directory: SP comes from SUSP, RR and PX from RRIP itself. }
function HasRockRidge(AInput: TStream; ARootSector: Cardinal): Boolean;
const
  RecordHeader = 33;
var
  Sector: TIsoSector;
  Index: Integer;
begin
  AInput.Position := Int64(ARootSector) * SectorSize;
  AInput.ReadBuffer(Sector, SizeOf(Sector));
  Result := False;
  for Index := RecordHeader + Sector[32] to Sector[0] - 4 do
    if ((Sector[Index] = Ord('S')) and (Sector[Index + 1] = Ord('P')) and (Sector[Index + 2] = 7)) or
      ((Sector[Index] = Ord('R')) and (Sector[Index + 1] = Ord('R')) and (Sector[Index + 2] = 5)) or
      ((Sector[Index] = Ord('P')) and (Sector[Index + 1] = Ord('X')) and (Sector[Index + 2] >= 36)) then
      Exit(True);
end;

function CheckEditableIso(const APath: string; out ALabel: string): TOperationOutcome;
var
  Input: TFileStream;
  Sector: TIsoSector;
  LabelBytes: AnsiString;
  UnicodeLabel: string;
  RootSector: Cardinal;
  Index: Integer;
  Primary, Terminated: Boolean;
begin
  ALabel := '';
  Result := TOperationOutcome.Create(osFailed,
    'Запись доступна только для обычного образа данных ISO 9660/Joliet. Этот образ открыт только для чтения.');
  try
    Input := TFileStream.Create(APath, fmOpenRead or fmShareDenyWrite);
    try
      Primary := False;
      Terminated := False;
      RootSector := 0;
      for Index := 0 to 31 do
      begin
        if Input.Read(Sector, SizeOf(Sector)) <> SizeOf(Sector) then
        begin
          // A small image may end before the last sector that is looked at.
          if Terminated then
            Break;
          Exit;
        end;
        if Index < 16 then
        begin
          for var Value in Sector do
            if Value <> 0 then
              Exit;
          Continue;
        end;
        if Terminated then
        begin
          // UDF bridges have a volume recognition sequence after the ISO descriptors.
          if CompareMem(@Sector[1], PAnsiChar(AnsiString('BEA01')), 5) then
            Exit;
          Continue;
        end;
        if not CompareMem(@Sector[1], PAnsiChar(AnsiString('CD001')), 5) then
          Exit;
        case Sector[0] of
          1:
            begin
              if Primary or (Int64(PCardinal(@Sector[80])^) * SectorSize <> Input.Size) then
                Exit;
              Primary := True;
              SetString(LabelBytes, PAnsiChar(@Sector[40]), 32);
              ALabel := Trim(string(LabelBytes));
              RootSector := PCardinal(@Sector[158])^;
            end;
          2:
            begin
              if (Sector[88] <> 37) or (Sector[89] <> 47) then
                Exit;
              UnicodeLabel := JolietLabel(Sector);
            end;
          255: Terminated := True;
        else
          Exit;
        end;
      end;
      if UnicodeLabel <> '' then
        ALabel := UnicodeLabel;
      // Rebuilding would drop POSIX rights, owners and symbolic links.
      if Primary and Terminated and not HasRockRidge(Input, RootSector) then
        Result := TOperationOutcome.Create(osSucceeded);
    finally
      Input.Free;
    end;
  except
    on E: Exception do
      Result := TOperationOutcome.Create(osFailed, E.Message);
  end;
end;

function CheckIsoStaging(const ACatalog: IArchiveCatalog; const AArchivePath,
  AStaging: string): TOperationOutcome;
var
  Entries: TArray<TArchiveEntry>;
  Entry: TArchiveEntry;
  Path: string;
begin
  Result := ACatalog.ListEntries(AArchivePath, Entries);
  if Result.Status <> osSucceeded then
    Exit;
  for Entry in Entries do
  begin
    Path := TPath.Combine(AStaging, Entry.Path);
    if (Entry.IsDirectory and not TDirectory.Exists(Path)) or
      (not Entry.IsDirectory and (not TFile.Exists(Path) or (TFile.GetSize(Path) <> Entry.SizeBytes))) then
      Exit(TOperationOutcome.Create(osFailed, 'Incomplete ISO extraction: ' + Entry.Path));
  end;
end;

function OpenImageSource(APath: PWideChar; AMode: DWORD; out AStream: IStream): HRESULT;
  stdcall; external 'shlwapi.dll' name 'SHCreateStreamOnFileW';

procedure BuildImage(const ARequest: TArchivePackRequest);
var
  Image, Root, ImageResult: OleVariant;
  Source, Output: IStream;
  Destination: TFileStream;
  Name, Path, Base: string;
  Buffer: TBytes;
  Count: Longint;
begin
  Image := CreateOleObject('IMAPI2FS.MsftFileSystemImage');
  Image.FileSystemsToCreate := IsoAndJoliet;
  Image.FreeMediaBlocks := -1;
  Image.VolumeName := ARequest.VolumeLabel;
  Root := Image.Root;
  Base := IncludeTrailingPathDelimiter(ExpandFileName(ARequest.BaseDirectory));
  for Name in ARequest.Items do
  begin
    Path := ExpandFileName(TPath.Combine(Base, Name));
    if not Path.StartsWith(Base, True) or
      (FileGetAttr(Path) and FILE_ATTRIBUTE_REPARSE_POINT <> 0) then
      raise EInOutError.Create('Invalid ISO source: ' + Name);
    if TDirectory.Exists(Path) then
      Root.AddTree(Path, True)
    else
    begin
      OleCheck(OpenImageSource(PChar(Path), STGM_READ or STGM_SHARE_DENY_WRITE, Source));
      Root.AddFile(ExtractFileName(Path), IUnknown(Source));
    end;
  end;
  ImageResult := Image.CreateResultImage;
  Output := IUnknown(ImageResult.ImageStream) as IStream;
  Destination := TFileStream.Create(ARequest.ArchivePath, fmCreate);
  try
    SetLength(Buffer, 256 * 1024);
    repeat
      Count := 0;
      OleCheck(Output.Read(@Buffer[0], Length(Buffer), @Count));
      if Count > 0 then
        Destination.WriteBuffer(Buffer[0], Count);
    until Count = 0;
    if Destination.Size <> Int64(ImageResult.TotalBlocks) * SectorSize then
      raise EInOutError.Create('Incomplete ISO image');
  finally
    Destination.Free;
  end;
end;

function WriteDataIso(const ARequest: TArchivePackRequest): TOperationOutcome;
var
  Init: HRESULT;
begin
  Init := CoInitializeEx(nil, COINIT_APARTMENTTHREADED);
  try
    try
      if Init <> RPC_E_CHANGED_MODE then
        OleCheck(Init);
      BuildImage(ARequest);
      Result := TOperationOutcome.Create(osSucceeded);
    except
      on E: Exception do
        Result := TOperationOutcome.Create(osFailed, 'ISO: ' + E.Message);
    end;
  finally
    if Succeeded(Init) then
      CoUninitialize;
  end;
end;

end.
