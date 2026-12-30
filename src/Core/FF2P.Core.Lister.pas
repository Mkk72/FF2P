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

  TTextScrollStep = record
    Extend: Boolean;
    Forward: Boolean;
    Position: Single;
    class function Adjacent(AForward: Boolean): TTextScrollStep; static;
    class function Plan(ATop, AContent, AViewport, ADelta: Single;
      AHasPrevious, AHasNext: Boolean): TTextScrollStep; static;
    function AnchoredTop(ASharedHeight, AWindowHeight, AViewport: Single): Single;
  end;

  TFileViewer = class
  private
    FFileName: string;
    FMode: TViewerMode;
    FEncoding: TViewerEncoding;
    FEffectiveEncoding: TViewerEncoding;
    FTotalSize: Int64;
    function ResolveEncoding(AStream: TFileStream; AOffset: Int64): TViewerEncoding;
    procedure ReadStreamPage(AStream: TFileStream; AOffset: Int64; out APage: TViewerPage;
      AEncoding: TViewerEncoding);
    function DecodeText(const ABytes: TBytes; AEncoding: TViewerEncoding): string;
    function FormatHex(const ABytes: TBytes; AOffset: Int64): string;
  public
    constructor Create(const AFileName: string);
    function ReadPage(AOffset: Int64; out APage: TViewerPage): Boolean;
    function MatchWithContext(const AText: string; AFirst, ALast: Int64;
      const AMatch: TFunc<string, Integer, Integer, Boolean>): Boolean;
    function LastPageStart(AFirst, ALast: Int64): Int64;
    function ReadScrollWindow(AFirst, ALast: Int64; AForward: Boolean;
      out AWindow, AShared: TViewerPage): Boolean;
    function ReadAllText(out AText: string): Boolean;
    function PreferPagedText: Boolean;
    function FindPage(AFrom: Int64; AForward: Boolean; const AMatch: TFunc<string, Boolean>;
      out APage: TViewerPage; AOverlap: Integer = 0;
      const AWindowMatch: TFunc<TViewerPage, Boolean> = nil): Boolean;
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
  System.IOUtils,
  System.Math,
  FF2P.Core.Signatures;

const
  TextPageSize = 64 * 1024;
  LargeTextThreshold = 256 * 1024;
  LargeTextPageSize = 16 * 1024;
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

class function TTextScrollStep.Adjacent(AForward: Boolean): TTextScrollStep;
begin
  Result.Extend := True;
  Result.Forward := AForward;
  Result.Position := 0;
end;

class function TTextScrollStep.Plan(ATop, AContent, AViewport, ADelta: Single;
  AHasPrevious, AHasNext: Boolean): TTextScrollStep;
var
  Bottom: Single;
begin
  Bottom := Max(Single(0), AContent - AViewport);
  Result.Forward := ADelta > 0;
  Result.Position := ATop + ADelta;
  Result.Extend := (Result.Forward and AHasNext and (Result.Position >= Bottom)) or
    ((ADelta < 0) and AHasPrevious and (Result.Position <= 0));
  if Result.Extend and Result.Forward then
    Result.Position := Result.Position - Bottom;
  if not Result.Extend then
    Result.Position := EnsureRange(Result.Position, Single(0), Bottom);
end;

function TTextScrollStep.AnchoredTop(ASharedHeight, AWindowHeight, AViewport: Single): Single;
var
  Anchor: Single;
begin
  if Forward then
    Anchor := ASharedHeight - AViewport
  else
    Anchor := AWindowHeight - ASharedHeight;
  Result := EnsureRange(Max(Single(0), Anchor) + Position,
    Single(0), Max(Single(0), AWindowHeight - AViewport));
end;

constructor TFileViewer.Create(const AFileName: string);
begin
  inherited Create;
  FFileName := AFileName;
  FMode := vmText;
  FEncoding := veAuto;
  FEffectiveEncoding := veUtf8;
end;

function TFileViewer.PreferPagedText: Boolean;
begin
  Result := TFile.GetSize(FFileName) > LargeTextThreshold;
end;

function TFileViewer.PageSize: Integer;
begin
  if FMode = vmHex then
    Exit(HexPageSize);
  if FTotalSize > LargeTextThreshold then
    Exit(LargeTextPageSize);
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
begin
  APage := Default(TViewerPage);
  if not FileExists(FFileName) then
    Exit(False);
  Stream := TFileStream.Create(FFileName, fmOpenRead or fmShareDenyNone);
  try
    FTotalSize := Stream.Size;
    ReadStreamPage(Stream, AOffset, APage, ResolveEncoding(Stream, AOffset));
    Result := True;
  finally
    Stream.Free;
  end;
end;

function TFileViewer.MatchWithContext(const AText: string; AFirst, ALast: Int64;
  const AMatch: TFunc<string, Integer, Integer, Boolean>): Boolean;
var
  Neighbor: TViewerPage;
  Prefix, Suffix: string;
begin
  // The guards only supply lookaround. Neither is selectable in the displayed text.
  if (AFirst > 0) and ReadPage(Max(Int64(0), AFirst - PageSize), Neighbor) then
    Prefix := Copy(Neighbor.Content, Max(1, Length(Neighbor.Content) - 1), 2);
  if (ALast < FTotalSize) and ReadPage(ALast, Neighbor) then
    Suffix := Copy(Neighbor.Content, 1, 2);
  Result := AMatch(Prefix + AText + Suffix, Length(Prefix), Length(AText));
end;

function TFileViewer.LastPageStart(AFirst, ALast: Int64): Int64;
begin
  Result := Max(AFirst, ((ALast - 1) div PageSize) * PageSize);
end;

function TFileViewer.ReadScrollWindow(AFirst, ALast: Int64; AForward: Boolean;
  out AWindow, AShared: TViewerPage): Boolean;
var
  Next: TViewerPage;
  SharedOffset, NextOffset: Int64;
begin
  Result := False;
  if AForward then
  begin
    SharedOffset := LastPageStart(AFirst, ALast);
    NextOffset := ALast;
  end
  else
  begin
    if AFirst <= 0 then
      Exit;
    SharedOffset := AFirst;
    NextOffset := Max(Int64(0), AFirst - PageSize);
  end;
  if not ReadPage(SharedOffset, AShared) or not ReadPage(NextOffset, Next) or
    (Next.NextOffset <= Next.Offset) then
    Exit;
  if AForward then
  begin
    AWindow := AShared;
    AWindow.Content := AShared.Content + Next.Content;
    AWindow.NextOffset := Next.NextOffset;
    AWindow.AtEnd := Next.AtEnd;
  end
  else
  begin
    AWindow := Next;
    AWindow.Content := Next.Content + AShared.Content;
    AWindow.NextOffset := AShared.NextOffset;
    AWindow.AtEnd := AShared.AtEnd;
  end;
  Result := True;
end;

function TFileViewer.FindPage(AFrom: Int64; AForward: Boolean;
  const AMatch: TFunc<string, Boolean>; out APage: TViewerPage; AOverlap: Integer;
  const AWindowMatch: TFunc<TViewerPage, Boolean>): Boolean;
var
  Stream: TFileStream;
  Last, Offset, Step, Index: Int64;
  Encoding: TViewerEncoding;
  Adjacent: TViewerPage;
  Edge: string;

  function MatchesEdge: Boolean;
  begin
    Result := False;
    if (AOverlap <= 0) or (Abs(Adjacent.Offset - APage.Offset) <> Step) then
      Exit;
    if AForward <> (Adjacent.Offset < APage.Offset) then
      Exit;
    if AForward then
      Edge := Adjacent.Content.Substring(Max(0, Length(Adjacent.Content) - AOverlap)) +
        Copy(APage.Content, 1, AOverlap)
    else
      Edge := APage.Content.Substring(Max(0, Length(APage.Content) - AOverlap)) +
        Copy(Adjacent.Content, 1, AOverlap);
    if not AMatch(Edge) then
      Exit;
    if AForward then
    begin
      APage.Content := Adjacent.Content + APage.Content;
      APage.Offset := Adjacent.Offset;
      APage.AtStart := Adjacent.AtStart;
    end
    else
    begin
      APage.Content := APage.Content + Adjacent.Content;
      APage.NextOffset := Adjacent.NextOffset;
      APage.AtEnd := Adjacent.AtEnd;
    end;
    Result := True;
  end;
begin
  Result := False;
  APage := Default(TViewerPage);
  Stream := TFileStream.Create(FFileName, fmOpenRead or fmShareDenyNone);
  try
    FTotalSize := Stream.Size;
    Step := PageSize;
    Encoding := ResolveEncoding(Stream, 0);
    if FTotalSize = 0 then
      Exit;
    Last := (FTotalSize - 1) div Step;
    Index := AFrom div Step;
    if AOverlap > 0 then
      ReadStreamPage(Stream, AFrom, Adjacent, Encoding);
    for Offset := 1 to Last + 1 do
    begin
      if AForward then
        Inc(Index)
      else
        Dec(Index);
      if Index > Last then
        Index := 0;
      if Index < 0 then
        Index := Last;
      ReadStreamPage(Stream, Index * Step, APage, Encoding);
      if Assigned(AWindowMatch) then
      begin
        if not APage.AtEnd then
        begin
          ReadStreamPage(Stream, APage.NextOffset, Adjacent, Encoding);
          APage.Content := APage.Content + Adjacent.Content;
          APage.NextOffset := Adjacent.NextOffset;
          APage.AtEnd := Adjacent.AtEnd;
        end;
        if AWindowMatch(APage) then
          Exit(True);
      end
      else if MatchesEdge or AMatch(APage.Content) then
        Exit(True);
      if AOverlap > 0 then
        Adjacent := APage;
    end;
  finally
    Stream.Free;
  end;
end;

procedure TFileViewer.ReadStreamPage(AStream: TFileStream; AOffset: Int64;
  out APage: TViewerPage; AEncoding: TViewerEncoding);
var
  Bytes: TBytes;
  Count, Read, First, Limit: Integer;
  Remaining: Int64;
  WordEncoding: Boolean;

  function Utf16Unit(AIndex: Integer): Word;
  begin
    if AEncoding = veUtf16Le then
      Result := Bytes[AIndex] or (Bytes[AIndex + 1] shl 8)
    else
      Result := (Bytes[AIndex] shl 8) or Bytes[AIndex + 1];
  end;

begin
  APage := Default(TViewerPage);
  if AOffset < 0 then
    AOffset := 0;
  if AOffset > FTotalSize then
    AOffset := FTotalSize;
  APage.Offset := AOffset;
  APage.TotalSize := FTotalSize;
  APage.AtStart := AOffset = 0;
  Remaining := FTotalSize - AOffset;
  Count := PageSize;
  if Remaining < Count then
    Count := Integer(Remaining);
  // Keep logical offsets fixed. A character belongs to the page where it starts.
  WordEncoding := (FMode = vmText) and ((AEncoding = veUtf16Le) or (AEncoding = veUtf16Be));
  Limit := Count;
  if WordEncoding then
    Inc(Limit, Integer(Min(Int64(2), Remaining - Count)));
  if (FMode = vmText) and (AEncoding = veUtf8) then
    Inc(Limit, Integer(Min(Int64(3), Remaining - Count)));
  SetLength(Bytes, Limit);
  AStream.Position := AOffset;
  Read := 0;
  if Limit > 0 then
    Read := AStream.Read(Bytes[0], Limit);
  Count := Min(Count, Read);
  APage.NextOffset := AOffset + Count;
  APage.AtEnd := APage.NextOffset >= FTotalSize;
  First := 0;
  Limit := Count;
  if WordEncoding then
  begin
    if (AOffset > 0) and (Count >= 2) and ((Utf16Unit(0) and $FC00) = $DC00) then
      First := 2;
    if (Count >= 2) and (Read >= Count + 2) and
      ((Utf16Unit(Count - 2) and $FC00) = $D800) and ((Utf16Unit(Count) and $FC00) = $DC00) then
      Inc(Limit, 2);
  end;
  if (FMode = vmText) and (AEncoding = veUtf8) then
  begin
    if AOffset > 0 then
      while (First < Count) and (First < 3) and ((Bytes[First] and $C0) = $80) do
        Inc(First);
    while (Limit < Read) and ((Bytes[Limit] and $C0) = $80) do
      Inc(Limit);
  end;
  SetLength(Bytes, Limit);
  if First > 0 then
    Delete(Bytes, 0, First);
  if FMode = vmHex then
    APage.Content := FormatHex(Bytes, AOffset)
  else
    APage.Content := DecodeText(Bytes, AEncoding);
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
