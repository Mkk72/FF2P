unit FF2P.Core.Lister;

interface

uses
  System.Classes,
  System.SysUtils;

type
  TViewerMode = (vmText, vmHex);
  TViewerEncoding = (veAuto, veUtf8, veAnsi, veUtf16Le, veUtf16Be);
  TViewerFileKind = (vfkText, vfkImage, vfkPdf, vfkDjVu, vfkUnsupported);

  TViewerPage = record
    Content: string;
    Offset: Int64;
    NextOffset: Int64;
    TotalSize: Int64;
    AtStart: Boolean;
    AtEnd: Boolean;
  end;

  TFileViewer = class
  private
    FFileName: string;
    FMode: TViewerMode;
    FEncoding: TViewerEncoding;
    FEffectiveEncoding: TViewerEncoding;
    FTotalSize: Int64;
    function ResolveEncoding(AStream: TFileStream; AOffset: Int64): TViewerEncoding;
    function DecodeText(const ABytes: TBytes; AEncoding: TViewerEncoding): string;
    function FormatHex(const ABytes: TBytes; AOffset: Int64): string;
  public
    constructor Create(const AFileName: string);
    function ReadPage(AOffset: Int64; out APage: TViewerPage): Boolean;
    function ReadAllText(out AText: string): Boolean;
    function PageSize: Integer;
    property FileName: string read FFileName;
    property Mode: TViewerMode read FMode write FMode;
    property Encoding: TViewerEncoding read FEncoding write FEncoding;
    property TotalSize: Int64 read FTotalSize;
  end;

function ViewerEncodingFromIndex(AIndex: Integer): TViewerEncoding;
function ViewerEncodingIndex(AEncoding: TViewerEncoding): Integer;
function ViewerModeFromIndex(AIndex: Integer): TViewerMode;
function ViewerModeIndex(AMode: TViewerMode): Integer;
function ViewerFileKind(const AFileName: string): TViewerFileKind;
function IsInternalViewerSupported(const AFileName: string): Boolean;

implementation

uses
  FF2P.Core.Signatures;

const
  TextPageSize = 64 * 1024;
  HexPageSize = 16 * 256;
  TextViewerExtensions =
    '|.txt|.log|.ini|.cfg|.conf|.json|.jsonc|.xml|.csv|.tsv|.md|.markdown|' +
    '.html|.htm|.css|.scss|.less|.js|.mjs|.ts|.jsx|.tsx|.py|.pas|.dpr|.dpk|' +
    '.inc|.c|.h|.cpp|.cxx|.hpp|.cc|.cs|.java|.kt|.go|.rs|.rb|.php|.sh|' +
    '.bash|.bat|.cmd|.ps1|.sql|.yaml|.yml|.toml|.properties|.env|.reg|' +
    '.inf|.nfo|.srt|.sub|.ass|.vtt|.asc|.rst|.tex|.diff|.patch|.lst|' +
    '.editorconfig|.gitignore|.dockerignore|.makefile|.cmake|';
  BinaryViewerExtensions =
    '|.png|.jpg|.jpeg|.gif|.bmp|.ico|.webp|.tif|.tiff|.psd|.pdf|.doc|' +
    '.docx|.xls|.xlsx|.ppt|.pptx|.zip|.rar|.7z|.tar|.gz|.bz2|.xz|.cab|' +
    '.iso|.exe|.dll|.sys|.com|.msi|.mp3|.wav|.ogg|.flac|.mp4|.avi|.mkv|' +
    '.mov|.wmv|.ttf|.otf|.woff|.woff2|';
  PdfViewerExtensions = '|.pdf|';
  DjVuViewerExtensions = '|.djvu|.djv|';

function ViewerEncodingFromIndex(AIndex: Integer): TViewerEncoding;
begin
  case AIndex of
    1: Result := veUtf8;
    2: Result := veAnsi;
    3: Result := veUtf16Le;
    4: Result := veUtf16Be;
  else
    Result := veAuto;
  end;
end;

function ViewerEncodingIndex(AEncoding: TViewerEncoding): Integer;
begin
  Result := Ord(AEncoding);
end;

function ViewerModeFromIndex(AIndex: Integer): TViewerMode;
begin
  if AIndex = 1 then
    Result := vmHex
  else
    Result := vmText;
end;

function ViewerModeIndex(AMode: TViewerMode): Integer;
begin
  Result := Ord(AMode);
end;

function IsLikelyTextFile(const AFileName: string): Boolean;
var
  Stream: TFileStream;
  Buffer: array[0..4095] of Byte;
  Read, Index, ControlCount: Integer;
  B: Byte;
begin
  Result := False;
  if not FileExists(AFileName) then
    Exit;
  try
    Stream := TFileStream.Create(AFileName, fmOpenRead or fmShareDenyNone);
    try
      Read := Stream.Read(Buffer, SizeOf(Buffer));
    finally
      Stream.Free;
    end;
    if Read = 0 then
      Exit(True);
    if (Read >= 2) and (((Buffer[0] = $FF) and (Buffer[1] = $FE)) or
      ((Buffer[0] = $FE) and (Buffer[1] = $FF))) then
      Exit(True);
    if (Read >= 3) and (Buffer[0] = $EF) and (Buffer[1] = $BB) and
      (Buffer[2] = $BF) then
      Exit(True);
    ControlCount := 0;
    for Index := 0 to Read - 1 do
    begin
      B := Buffer[Index];
      if B = 0 then
        Exit(False);
      if (B < 32) and (B <> 9) and (B <> 10) and (B <> 12) and (B <> 13) then
        Inc(ControlCount);
    end;
    Result := (ControlCount * 100) <= (Read * 10);
  except
    Result := False;
  end;
end;

function IsInternalViewerSupported(const AFileName: string): Boolean;
begin
  Result := ViewerFileKind(AFileName) <> vfkUnsupported;
end;

function ViewerFileKind(const AFileName: string): TViewerFileKind;
var
  Extension: string;
  Signature: TFileSignature;
begin
  Extension := LowerCase(ExtractFileExt(AFileName));
  // Image content wins over a missing or wrong extension (for example a PNG named .tplv).
  Signature := DetectFileSignature(AFileName);
  if Signature.ImageFormat <> difUnknown then
    Exit(vfkImage);
  if IsKnownImageExtension(AFileName) then
    Exit(vfkImage);
  if Pos('|' + Extension + '|', PdfViewerExtensions) > 0 then
    Exit(vfkPdf);
  if Pos('|' + Extension + '|', DjVuViewerExtensions) > 0 then
    Exit(vfkDjVu);
  if Extension = '' then
  begin
    if IsLikelyTextFile(AFileName) then
      Exit(vfkText);
    Exit(vfkUnsupported);
  end;
  if Pos('|' + Extension + '|', TextViewerExtensions) > 0 then
    Exit(vfkText);
  if Pos('|' + Extension + '|', BinaryViewerExtensions) > 0 then
    Exit(vfkUnsupported);
  if IsLikelyTextFile(AFileName) then
    Exit(vfkText);
  Result := vfkUnsupported;
end;

constructor TFileViewer.Create(const AFileName: string);
begin
  inherited Create;
  FFileName := AFileName;
  FMode := vmText;
  FEncoding := veAuto;
  FEffectiveEncoding := veUtf8;
end;

function TFileViewer.PageSize: Integer;
begin
  if FMode = vmHex then
    Result := HexPageSize
  else
    Result := TextPageSize;
end;

function TFileViewer.ResolveEncoding(AStream: TFileStream;
  AOffset: Int64): TViewerEncoding;
var
  Header: array[0..2] of Byte;
  Read: Integer;
  Start: Int64;
begin
  if FEncoding <> veAuto then
    Exit(FEncoding);
  if Assigned(AStream) and (AStream.Size > 0) then
  begin
    Start := 0;
    AStream.Position := Start;
    Read := AStream.Read(Header, SizeOf(Header));
    if (Read >= 3) and (Header[0] = $EF) and (Header[1] = $BB) and (Header[2] = $BF) then
      Exit(veUtf8);
    if (Read >= 2) and (Header[0] = $FF) and (Header[1] = $FE) then
      Exit(veUtf16Le);
    if (Read >= 2) and (Header[0] = $FE) and (Header[1] = $FF) then
      Exit(veUtf16Be);
  end;
  Result := FEffectiveEncoding;
  if AOffset = 0 then
  begin
    FEffectiveEncoding := veUtf8;
    Result := veUtf8;
  end;
end;

function TFileViewer.DecodeText(const ABytes: TBytes;
  AEncoding: TViewerEncoding): string;
var
  Index: Integer;
begin
  try
    case AEncoding of
      veUtf8:
        begin
          Result := TEncoding.UTF8.GetString(ABytes);
          if (Length(Result) > 0) and (Result[1] = #$FEFF) then
            Delete(Result, 1, 1);
        end;
      veAnsi:
        Result := TEncoding.Default.GetString(ABytes);
      veUtf16Le:
        begin
          Result := TEncoding.Unicode.GetString(ABytes);
          if (Length(Result) > 0) and (Result[1] = #$FEFF) then
            Delete(Result, 1, 1);
        end;
      veUtf16Be:
        begin
          Result := TEncoding.BigEndianUnicode.GetString(ABytes);
          if (Length(Result) > 0) and (Result[1] = #$FEFF) then
            Delete(Result, 1, 1);
        end;
    else
      begin
        Result := TEncoding.UTF8.GetString(ABytes);
        if (Length(Result) > 0) and (Result[1] = #$FEFF) then
          Delete(Result, 1, 1);
      end;
    end;
  except
    on Error: Exception do
    begin
      try
        Result := TEncoding.Default.GetString(ABytes);
      except
        SetLength(Result, Length(ABytes));
        for Index := 0 to High(ABytes) do
          Result[Index + 1] := Char(ABytes[Index]);
      end;
    end;
  end;
end;

function TFileViewer.FormatHex(const ABytes: TBytes; AOffset: Int64): string;
var
  Line, HexText, AsciiText: string;
  Index, Column, Count: Integer;
  B: Byte;
  Offset: Int64;
begin
  Result := '';
  Count := Length(ABytes);
  Offset := AOffset;
  for Index := 0 to Count - 1 do
  begin
    if (Index mod 16) = 0 then
    begin
      Line := Format('%.8x  ', [Offset + Index]);
      HexText := '';
      AsciiText := '';
    end;
    B := ABytes[Index];
    if HexText <> '' then
      HexText := HexText + ' ';
    HexText := HexText + Format('%.2x', [B]);
    if (B >= 32) and (B < 127) then
      AsciiText := AsciiText + Char(B)
    else
      AsciiText := AsciiText + '.';
    if ((Index mod 16) = 15) or (Index = Count - 1) then
    begin
      for Column := ((Index mod 16) + 1) to 16 do
        HexText := HexText + '   ';
      Result := Result + Line + HexText + '  ' + AsciiText + sLineBreak;
    end;
  end;
end;

function TFileViewer.ReadPage(AOffset: Int64; out APage: TViewerPage): Boolean;
var
  Stream: TFileStream;
  Bytes: TBytes;
  Count, Read, Remaining: Integer;
  EffectiveEncoding: TViewerEncoding;
begin
  APage := Default(TViewerPage);
  Result := False;
  if not FileExists(FFileName) then
    Exit;
  Stream := TFileStream.Create(FFileName, fmOpenRead or fmShareDenyNone);
  try
    if AOffset < 0 then
      AOffset := 0;
    if AOffset > Stream.Size then
      AOffset := Stream.Size;
    APage.Offset := AOffset;
    APage.TotalSize := Stream.Size;
    FTotalSize := Stream.Size;
    APage.AtStart := AOffset <= 0;
    EffectiveEncoding := ResolveEncoding(Stream, AOffset);
    Count := PageSize;
    Remaining := Stream.Size - AOffset;
    if Remaining < Count then
      Count := Remaining;
    if Count < 0 then
      Count := 0;
    SetLength(Bytes, Count);
    Stream.Position := AOffset;
    Read := 0;
    if Count > 0 then
    begin
      Read := Stream.Read(Bytes[0], Count);
      SetLength(Bytes, Read);
    end;
    APage.NextOffset := AOffset + Read;
    APage.AtEnd := APage.NextOffset >= Stream.Size;
    if FMode = vmHex then
      APage.Content := FormatHex(Bytes, AOffset)
    else
      APage.Content := DecodeText(Bytes, EffectiveEncoding);
    Result := True;
  finally
    Stream.Free;
  end;
end;

function TFileViewer.ReadAllText(out AText: string): Boolean;
var
  Stream: TFileStream;
  Bytes: TBytes;
  EffectiveEncoding: TViewerEncoding;
begin
  AText := '';
  Result := False;
  if not FileExists(FFileName) then
    Exit;
  Stream := TFileStream.Create(FFileName, fmOpenRead or fmShareDenyNone);
  try
    if Stream.Size > High(Integer) then
      Exit;
    EffectiveEncoding := ResolveEncoding(Stream, 0);
    SetLength(Bytes, Stream.Size);
    Stream.Position := 0;
    if Length(Bytes) > 0 then
      Stream.ReadBuffer(Bytes[0], Length(Bytes));
    AText := DecodeText(Bytes, EffectiveEncoding);
    FTotalSize := Stream.Size;
    Result := True;
  finally
    Stream.Free;
  end;
end;

end.
