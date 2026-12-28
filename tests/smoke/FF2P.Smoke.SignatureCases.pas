unit FF2P.Smoke.SignatureCases;

interface

procedure RunSignatureSmoke;

implementation

uses
  System.Classes,
  System.SysUtils,
  System.IOUtils,
  FF2P.Core.Signatures,
  FF2P.Core.Archives,
  FF2P.Core.ArchiveFileSystem,
  FF2P.Core.FilePorts,
  FF2P.Core.Operations,
  FF2P.Core.Lister,
  FF2P.Presentation.FileViewer;

type
  TRecordingOpener = class(TInterfacedObject, IFileOpen)
  public
    Calls: Integer;
    LastPath: string;
    function Open(const ALocation: TFileLocation;
      const AContext: TOperationContext): TOperationOutcome;
  end;

procedure Check(const ACondition: Boolean; const AScenario: string);
begin
  if not ACondition then
    raise Exception.Create('FAIL: ' + AScenario);
  Writeln('PASS: ', AScenario);
end;

function TRecordingOpener.Open(const ALocation: TFileLocation;
  const AContext: TOperationContext): TOperationOutcome;
begin
  Inc(Calls);
  LastPath := ALocation.Path;
  Result := TOperationOutcome.Create(osSucceeded);
end;

function LocalFile(const APath: string): TFileLocation;
begin
  Result := Default(TFileLocation);
  Result.Path := APath;
end;

function Bytes(const AValues: array of Byte): TBytes;
var
  Index: Integer;
begin
  SetLength(Result, Length(AValues));
  for Index := 0 to High(AValues) do
    Result[Index] := AValues[Index];
end;

procedure WriteFixture(const APath: string; const AValues: array of Byte);
begin
  TFile.WriteAllBytes(APath, Bytes(AValues));
end;

procedure WriteTarFixture(const APath: string);
var
  Data: TBytes;
begin
  SetLength(Data, 512);
  Data[0] := Ord('f');
  Data[1] := Ord('i');
  Data[2] := Ord('l');
  Data[3] := Ord('e');
  Data[257] := Ord('u');
  Data[258] := Ord('s');
  Data[259] := Ord('t');
  Data[260] := Ord('a');
  Data[261] := Ord('r');
  TFile.WriteAllBytes(APath, Data);
end;

procedure WriteIsoFixture(const APath: string);
var
  Data: TBytes;
begin
  SetLength(Data, $8006);
  Data[$8001] := Ord('C');
  Data[$8002] := Ord('D');
  Data[$8003] := Ord('0');
  Data[$8004] := Ord('0');
  Data[$8005] := Ord('1');
  TFile.WriteAllBytes(APath, Data);
end;

procedure RunSignatureSmoke;
var
  Root, ZipTplv, ImageTplv, ImageBin, ImageTxt, ImagePng, ZipAsPng, ZipAsTxt,
    TextTplv, MissingTplv, TarPath, IsoPath, DocxPath, XlsxPath: string;
  Signature: TFileSignature;
  Inner: TRecordingOpener;
  Opener: TContentAwareFileOpener;
  ImageCalls: Integer;
  ImagePathSeen, ImageError: string;
  ImageResult: Boolean;
  Outcome: TOperationOutcome;
  Location: TArchiveLocation;
  ViewerOpen: TFileViewerOpen;

begin
  Root := TPath.Combine(TPath.GetTempPath, 'FF2P\SignatureSmoke');
  if TDirectory.Exists(Root) then
    TDirectory.Delete(Root, True);
  TDirectory.CreateDirectory(Root);
  ZipTplv := TPath.Combine(Root, 'archive.tplv');
  ImageTplv := TPath.Combine(Root, 'picture.tplv');
  ImageBin := TPath.Combine(Root, 'picture.bin');
  ImageTxt := TPath.Combine(Root, 'picture.txt');
  ImagePng := TPath.Combine(Root, 'picture.png');
  ZipAsPng := TPath.Combine(Root, 'actually-zip.png');
  ZipAsTxt := TPath.Combine(Root, 'actually-zip.txt');
  DocxPath := TPath.Combine(Root, 'report.docx');
  XlsxPath := TPath.Combine(Root, 'sheet.xlsx');
  TextTplv := TPath.Combine(Root, 'notes.tplv');
  MissingTplv := TPath.Combine(Root, 'missing.tplv');
  TarPath := TPath.Combine(Root, 'sample.tar');
  IsoPath := TPath.Combine(Root, 'sample.iso');

  // ZIP header from the user's .tplv report: 50 4B 03 04 14 00 00 08 08 00 E7 76 9C 5D D8 53.
  WriteFixture(ZipTplv, [$50, $4B, $03, $04, $14, $00, $00, $08, $08, $00,
    $E7, $76, $9C, $5D, $D8, $53, $00, $00, $00, $00]);
  WriteFixture(ZipAsPng, [$50, $4B, $03, $04, $14, $00, $00, $08, $08, $00,
    $E7, $76, $9C, $5D, $D8, $53, $00, $00, $00, $00]);
  WriteFixture(ZipAsTxt, [$50, $4B, $03, $04, $14, $00, $00, $08, $08, $00,
    $E7, $76, $9C, $5D, $D8, $53]);
  WriteFixture(DocxPath, [$50, $4B, $03, $04, $14, $00, $00, $08, $08, $00,
    $E7, $76, $9C, $5D, $D8, $53]);
  WriteFixture(XlsxPath, [$50, $4B, $03, $04, $14, $00, $00, $08, $08, $00,
    $E7, $76, $9C, $5D, $D8, $53]);
  WriteFixture(ImageTplv, [$89, $50, $4E, $47, $0D, $0A, $1A, $0A, $00, $00]);
  WriteFixture(ImageBin, [$89, $50, $4E, $47, $0D, $0A, $1A, $0A, $00, $00]);
  WriteFixture(ImageTxt, [$89, $50, $4E, $47, $0D, $0A, $1A, $0A, $00, $00]);
  WriteFixture(ImagePng, [$89, $50, $4E, $47, $0D, $0A, $1A, $0A, $00, $00]);
  TFile.WriteAllText(TextTplv, 'plain text', TEncoding.ASCII);
  WriteTarFixture(TarPath);
  WriteIsoFixture(IsoPath);

  Signature := DetectSignatureInBytes(Bytes([$50, $4B, $03, $04, $14, $00, $00, $08,
    $08, $00, $E7, $76, $9C, $5D, $D8, $53]));
  Check((Signature.ContentClass = fccArchive) and (Signature.ArchiveFormat = dafZip),
    'ZIP local header PK 03 04 is detected as a ZIP archive');
  Check((DetectSignatureInBytes(Bytes([$50, $4B, $05, $06])).ArchiveFormat = dafZip) and
    (DetectSignatureInBytes(Bytes([$50, $4B, $07, $08])).ArchiveFormat = dafZip),
    'empty and spanned ZIP signatures are detected');
  Check(DetectSignatureInBytes(Bytes([$52, $61, $72, $21, $1A, $07, $00])).ArchiveFormat = dafRar,
    'RAR4 signature is detected');
  Check(DetectSignatureInBytes(Bytes([$52, $61, $72, $21, $1A, $07, $01, $00])).ArchiveFormat = dafRar5,
    'RAR5 signature is detected');
  Check(DetectSignatureInBytes(Bytes([$37, $7A, $BC, $AF, $27, $1C])).ArchiveFormat = daf7z,
    '7ZIP signature is detected');
  Check(DetectSignatureInBytes(Bytes([$1F, $8B, $08, $00])).ArchiveFormat = dafGzip,
    'GZIP signature is detected');
  Check(DetectSignatureInBytes(Bytes([$42, $5A, $68, Ord('9'), $31])).ArchiveFormat = dafBzip2,
    'BZIP2 signature is detected');
  Check(DetectSignatureInBytes(Bytes([$FD, $37, $7A, $58, $5A, $00])).ArchiveFormat = dafXz,
    'XZ signature is detected');
  Check(DetectSignatureInBytes(Bytes([$4D, $53, $43, $46])).ArchiveFormat = dafCab,
    'CAB signature is detected');
  Check(DetectFileSignature(TarPath).ArchiveFormat = dafTar,
    'TAR ustar header is detected');
  Check(DetectFileSignature(IsoPath).ArchiveFormat = dafIso,
    'ISO 9660 CD001 marker at offset 0x8001 is detected');

  Check(DetectSignatureInBytes(Bytes([$89, $50, $4E, $47, $0D, $0A, $1A, $0A])).ImageFormat = difPng,
    'PNG signature is detected');
  Check(DetectSignatureInBytes(Bytes([$FF, $D8, $FF, $E0])).ImageFormat = difJpeg,
    'JPEG signature is detected');
  Check(DetectSignatureInBytes(Bytes([Ord('G'), Ord('I'), Ord('F'), Ord('8'), Ord('9'), Ord('a')])).ImageFormat = difGif,
    'GIF89a signature is detected');
  Check(DetectSignatureInBytes(Bytes([$42, $4D, $00, $00, $00, $00, $00, $00, $00, $00,
    $00, $00, $00, $00, $28, $00, $00, $00])).ImageFormat = difBmp,
    'BMP signature with a valid DIB header is detected');
  Check(DetectSignatureInBytes(Bytes([$49, $49, $2A, $00, $08, $00])).ImageFormat = difTiff,
    'TIFF little-endian signature is detected');
  Check(DetectSignatureInBytes(Bytes([Ord('R'), Ord('I'), Ord('F'), Ord('F'), $00, $00,
    $00, $00, Ord('W'), Ord('E'), Ord('B'), Ord('P')])).ImageFormat = difWebp,
    'WebP RIFF/WEBP signature is detected');
  Check(DetectSignatureInBytes(Bytes([$00, $00, $01, $00, $01, $00])).ImageFormat = difIco,
    'ICO signature is detected');
  Check(DetectSignatureInBytes(Bytes([Ord('h'), Ord('e'), Ord('l'), Ord('l'), Ord('o')])).ContentClass = fccUnknown,
    'plain text has no archive or image signature');
  Check(DetectSignatureInBytes(Bytes([$42, $4D, Ord('x')])).ContentClass = fccUnknown,
    'BM bytes without a valid BMP header are not mistaken for an image');

  Check(IsArchiveFile(ZipTplv), 'a .tplv file with ZIP signature is an archive');
  Check(IsArchiveDirectoryTarget('archive.tplv', ZipTplv),
    'a ZIP .tplv opens as an archive directory');
  Check(IsArchiveFileLocation(ZipTplv), 'a ZIP .tplv is recognized as an archive location');
  Check(IsArchiveFile(ZipAsTxt), 'a ZIP signature wins over a .txt extension');
  Check(not IsArchiveFile(DocxPath) and not IsArchiveFileLocation(DocxPath) and
    not IsArchiveDirectoryTarget('report.docx', DocxPath) and
    not IsArchiveFile(XlsxPath) and not IsArchiveDirectoryTarget('sheet.xlsx', XlsxPath),
    'ZIP-based documents keep their document association instead of opening as archives');
  Check(not IsArchiveFile(ImageTplv) and not IsArchiveFileLocation(ImageTplv) and
    not IsArchiveDirectoryTarget('picture.tplv', ImageTplv),
    'a PNG .tplv is not treated as an archive');
  Check(IsArchiveFile(ZipAsPng) and IsArchiveDirectoryTarget('actually-zip.png', ZipAsPng),
    'an image extension does not hide ZIP content from archive detection');
  Check(not IsArchiveFile(MissingTplv), 'an unknown extension without a file keeps the old extension fallback');
  Check(ParseArchiveLocation(ZipTplv, Location) and Location.IsArchive and
    (Location.InternalPath = ''), 'ParseArchiveLocation accepts a ZIP .tplv');
  Check(not ParseArchiveLocation(ImageTplv, Location), 'ParseArchiveLocation rejects a PNG .tplv');

  Check(IsLocalImageContentFile(ImageTplv) and IsLocalImageContentFile(ImageBin) and
    IsLocalImageContentFile(ImageTxt),
    'image content with a non-image extension is routed to the viewer');
  Check(not IsLocalImageContentFile(ImagePng) and not IsLocalImageContentFile(ZipAsPng) and
    not IsLocalImageContentFile(TextTplv) and not IsLocalImageContentFile(MissingTplv),
    'known image extensions, archives and text keep the normal opener');
  Check(IsKnownImageExtension('photo.JPG') and IsKnownImageExtension('photo.webp') and
    not IsKnownImageExtension('archive.tplv'),
    'known image extensions are recognized case-insensitively');

  Check(ViewerFileKind(ImageTplv) = vfkImage, 'internal viewer detects a PNG named .tplv');
  Check(ViewerFileKind(ImageBin) = vfkImage, 'internal viewer detects a PNG named .bin');
  Check(ViewerFileKind(ImageTxt) = vfkImage, 'image signature wins over a .txt extension in the viewer');
  Check(ViewerFileKind(ZipTplv) = vfkUnsupported, 'internal viewer does not treat a ZIP .tplv as an image');
  Check(ViewerFileKind(TextTplv) = vfkText, 'a text .tplv still opens as text in the viewer');
  Check(ViewerFileKind(ImagePng) = vfkImage, 'a normal .png still opens as an image');

  Inner := TRecordingOpener.Create;
  ImageCalls := 0;
  ImagePathSeen := '';
  ImageError := '';
  ImageResult := True;
  ViewerOpen :=
    function(const ALocalPath, ADisplayPath: string; out AError: string): Boolean
    begin
      Inc(ImageCalls);
      ImagePathSeen := ALocalPath;
      AError := ImageError;
      Result := ImageResult;
    end;
  Opener := TContentAwareFileOpener.Create(Inner, ViewerOpen);
  Outcome := Opener.Open(LocalFile(ImageTplv), Default(TOperationContext));
  Check((Outcome.Status = osSucceeded) and (ImageCalls = 1) and (Inner.Calls = 0) and
    (ImagePathSeen = ImageTplv),
    'content-aware opener sends a PNG named .tplv to the configured viewer');
  Outcome := Opener.Open(LocalFile(TextTplv), Default(TOperationContext));
  Check((Outcome.Status = osSucceeded) and (ImageCalls = 1) and (Inner.Calls = 1) and
    (Inner.LastPath = TextTplv),
    'content-aware opener leaves a text .tplv to the normal opener');
  Outcome := Opener.Open(LocalFile(ImagePng), Default(TOperationContext));
  Check((Outcome.Status = osSucceeded) and (ImageCalls = 1) and (Inner.Calls = 2),
    'content-aware opener keeps the system association for a normal .png');
  Outcome := Opener.Open(LocalFile(DocxPath), Default(TOperationContext));
  Check((Outcome.Status = osSucceeded) and (Inner.Calls = 3),
    'content-aware opener leaves ZIP-based documents to the system application');
  ImageResult := False;
  ImageError := 'viewer failed';
  Outcome := Opener.Open(LocalFile(ImageTplv), Default(TOperationContext));
  Check((Outcome.Status = osFailed) and (Outcome.MessageText = 'viewer failed') and
    (Inner.Calls = 3),
    'content-aware opener reports a viewer failure instead of launching the unknown extension');
  ImageResult := False;
  ImageError := '';
  Outcome := Opener.Open(LocalFile(ImageTplv), Default(TOperationContext));
  Check((Outcome.Status = osSucceeded) and (Inner.Calls = 4),
    'content-aware opener falls back to the inner opener when the viewer gives no error');
  Outcome := Opener.Open(LocalFile('C:\nowhere\archive.zip\inner.tplv'), Default(TOperationContext));
  Check((Outcome.Status = osSucceeded) and (Inner.Calls = 5),
    'content-aware opener does not touch pseudo archive paths before the archive opener');
  Opener.Free;

  TDirectory.Delete(Root, True);
  Writeln('PASS: signature tests completed');
end;

end.
