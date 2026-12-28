unit FF2P.Core.Signatures;

interface

uses
  System.Classes,
  System.SysUtils;

type
  TFileContentClass = (fccUnknown, fccArchive, fccImage);

  TDetectedArchiveFormat = (dafUnknown, dafZip, dafRar, dafRar5, daf7z, dafGzip,
    dafBzip2, dafXz, dafTar, dafCab, dafIso);

  TDetectedImageFormat = (difUnknown, difPng, difJpeg, difGif, difBmp, difTiff,
    difWebp, difIco);

  TFileSignature = record
    ContentClass: TFileContentClass;
    ArchiveFormat: TDetectedArchiveFormat;
    ImageFormat: TDetectedImageFormat;
  end;

const
  // Covers the ISO 9660 "CD001" marker at offset $8001 and the TAR "ustar" magic at 257.
  SignatureProbeSize = $8010;

function DetectSignatureInBytes(const ABytes: TBytes): TFileSignature;
function DetectFileSignature(const AFileName: string): TFileSignature;
function IsKnownImageExtension(const AFileName: string): Boolean;
function IsLocalImageContentFile(const AFileName: string): Boolean;
function ImageFormatExtension(const AFormat: TDetectedImageFormat): string;

implementation

function ByteAt(const ABytes: TBytes; const AIndex: Integer): Integer; inline;
begin
  if (AIndex >= 0) and (AIndex < Length(ABytes)) then
    Result := ABytes[AIndex]
  else
    Result := -1;
end;

function U16LE(const ABytes: TBytes; const AIndex: Integer): Integer;
begin
  Result := ByteAt(ABytes, AIndex) or (ByteAt(ABytes, AIndex + 1) shl 8);
end;

function U32LE(const ABytes: TBytes; const AIndex: Integer): Int64;
begin
  Result := Int64(ByteAt(ABytes, AIndex)) or
    (Int64(ByteAt(ABytes, AIndex + 1)) shl 8) or
    (Int64(ByteAt(ABytes, AIndex + 2)) shl 16) or
    (Int64(ByteAt(ABytes, AIndex + 3)) shl 24);
end;

function MatchesAt(const ABytes: TBytes; const AOffset: Integer;
  const APattern: array of Byte): Boolean;
var
  Index: Integer;
begin
  Result := True;
  for Index := 0 to High(APattern) do
    if ByteAt(ABytes, AOffset + Index) <> APattern[Index] then
      Exit(False);
end;

function IsZipSignature(const ABytes: TBytes): Boolean;
begin
  Result :=
    MatchesAt(ABytes, 0, [$50, $4B, $03, $04]) or
    MatchesAt(ABytes, 0, [$50, $4B, $05, $06]) or
    MatchesAt(ABytes, 0, [$50, $4B, $07, $08]);
end;

function IsBmpSignature(const ABytes: TBytes): Boolean;
var
  HeaderSize: Integer;
begin
  Result := False;
  if not MatchesAt(ABytes, 0, [$42, $4D]) then
    Exit;
  if Length(ABytes) < 18 then
    Exit;
  HeaderSize := Integer(U32LE(ABytes, 14));
  Result := (HeaderSize = 12) or (HeaderSize = 40) or (HeaderSize = 52) or
    (HeaderSize = 56) or (HeaderSize = 64) or (HeaderSize = 108) or
    (HeaderSize = 124);
end;

function DetectSignatureInBytes(const ABytes: TBytes): TFileSignature;
begin
  Result := Default(TFileSignature);

  // Archives (ZIP first: .tplv and other ZIP-based containers use PK\x03\x04).
  if IsZipSignature(ABytes) then
  begin
    Result.ContentClass := fccArchive;
    Result.ArchiveFormat := dafZip;
    Exit;
  end;
  if MatchesAt(ABytes, 0, [$52, $61, $72, $21, $1A, $07, $01, $00]) then
  begin
    Result.ContentClass := fccArchive;
    Result.ArchiveFormat := dafRar5;
    Exit;
  end;
  if MatchesAt(ABytes, 0, [$52, $61, $72, $21, $1A, $07, $00]) then
  begin
    Result.ContentClass := fccArchive;
    Result.ArchiveFormat := dafRar;
    Exit;
  end;
  if MatchesAt(ABytes, 0, [$37, $7A, $BC, $AF, $27, $1C]) then
  begin
    Result.ContentClass := fccArchive;
    Result.ArchiveFormat := daf7z;
    Exit;
  end;
  if MatchesAt(ABytes, 0, [$1F, $8B, $08]) then
  begin
    Result.ContentClass := fccArchive;
    Result.ArchiveFormat := dafGzip;
    Exit;
  end;
  if MatchesAt(ABytes, 0, [$42, $5A, $68]) and
    (ByteAt(ABytes, 3) >= Ord('1')) and (ByteAt(ABytes, 3) <= Ord('9')) then
  begin
    Result.ContentClass := fccArchive;
    Result.ArchiveFormat := dafBzip2;
    Exit;
  end;
  if MatchesAt(ABytes, 0, [$FD, $37, $7A, $58, $5A, $00]) then
  begin
    Result.ContentClass := fccArchive;
    Result.ArchiveFormat := dafXz;
    Exit;
  end;
  if MatchesAt(ABytes, 0, [$4D, $53, $43, $46]) then
  begin
    Result.ContentClass := fccArchive;
    Result.ArchiveFormat := dafCab;
    Exit;
  end;
  if MatchesAt(ABytes, 257, [Ord('u'), Ord('s'), Ord('t'), Ord('a'), Ord('r')]) then
  begin
    Result.ContentClass := fccArchive;
    Result.ArchiveFormat := dafTar;
    Exit;
  end;
  if MatchesAt(ABytes, $8001, [Ord('C'), Ord('D'), Ord('0'), Ord('0'), Ord('1')]) then
  begin
    Result.ContentClass := fccArchive;
    Result.ArchiveFormat := dafIso;
    Exit;
  end;

  // Images.
  if MatchesAt(ABytes, 0, [$89, $50, $4E, $47, $0D, $0A, $1A, $0A]) then
    Result.ImageFormat := difPng
  else if MatchesAt(ABytes, 0, [$FF, $D8, $FF]) then
    Result.ImageFormat := difJpeg
  else if MatchesAt(ABytes, 0, [Ord('G'), Ord('I'), Ord('F'), Ord('8'), Ord('7'), Ord('a')]) or
    MatchesAt(ABytes, 0, [Ord('G'), Ord('I'), Ord('F'), Ord('8'), Ord('9'), Ord('a')]) then
    Result.ImageFormat := difGif
  else if IsBmpSignature(ABytes) then
    Result.ImageFormat := difBmp
  else if MatchesAt(ABytes, 0, [$49, $49, $2A, $00]) or
    MatchesAt(ABytes, 0, [$4D, $4D, $00, $2A]) then
    Result.ImageFormat := difTiff
  else if MatchesAt(ABytes, 0, [$52, $49, $46, $46]) and
    MatchesAt(ABytes, 8, [$57, $45, $42, $50]) then
    Result.ImageFormat := difWebp
  else if MatchesAt(ABytes, 0, [$00, $00, $01, $00]) and
    (U16LE(ABytes, 4) > 0) then
    Result.ImageFormat := difIco;

  if Result.ImageFormat <> difUnknown then
    Result.ContentClass := fccImage;
end;

function DetectFileSignature(const AFileName: string): TFileSignature;
var
  Stream: TFileStream;
  Buffer: TBytes;
  ReadCount: Integer;
begin
  Result := Default(TFileSignature);
  if (AFileName = '') or not FileExists(AFileName) then
    Exit;
  try
    Stream := TFileStream.Create(AFileName, fmOpenRead or fmShareDenyNone);
    try
      SetLength(Buffer, SignatureProbeSize);
      ReadCount := Stream.Read(Buffer[0], Length(Buffer));
      if ReadCount < Length(Buffer) then
        SetLength(Buffer, ReadCount);
    finally
      Stream.Free;
    end;
    Result := DetectSignatureInBytes(Buffer);
  except
    on E: Exception do
      Result := Default(TFileSignature);
  end;
end;

function IsKnownImageExtension(const AFileName: string): Boolean;
const
  ImageExtensions = '|.png|.jpg|.jpeg|.bmp|.gif|.tif|.tiff|.webp|.ico|';
var
  Extension: string;
begin
  Extension := LowerCase(ExtractFileExt(AFileName));
  Result := (Extension <> '') and (Pos('|' + Extension + '|', ImageExtensions) > 0);
end;

function IsLocalImageContentFile(const AFileName: string): Boolean;
begin
  Result := FileExists(AFileName) and not IsKnownImageExtension(AFileName) and
    (DetectFileSignature(AFileName).ContentClass = fccImage);
end;

function ImageFormatExtension(const AFormat: TDetectedImageFormat): string;
begin
  case AFormat of
    difPng: Result := '.png';
    difJpeg: Result := '.jpg';
    difGif: Result := '.gif';
    difBmp: Result := '.bmp';
    difTiff: Result := '.tif';
    difWebp: Result := '.webp';
    difIco: Result := '.ico';
  else
    Result := '';
  end;
end;

end.
