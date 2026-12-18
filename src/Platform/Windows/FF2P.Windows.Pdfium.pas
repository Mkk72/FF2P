unit FF2P.Windows.Pdfium;

interface

uses
  System.SysUtils,
  Winapi.Windows;

type
  TPdfRenderResult = record
    Width, Height: Integer;
    Pixels: TBytes;
  end;

  TWindowsPdfiumDocument = class
  private
    FLibrary: HMODULE;
    FDocument: Pointer;
    FPageCount: Integer;
    FInitLibrary: Pointer;
    FDestroyLibrary: Pointer;
    FLoadDocument: Pointer;
    FCloseDocument: Pointer;
    FGetPageCount: Pointer;
    FLoadPage: Pointer;
    FClosePage: Pointer;
    FGetPageWidth: Pointer;
    FGetPageHeight: Pointer;
    FBitmapCreate: Pointer;
    FBitmapDestroy: Pointer;
    FBitmapFill: Pointer;
    FBitmapRender: Pointer;
    FBitmapGetBuffer: Pointer;
    FBitmapGetStride: Pointer;
    procedure Clear;
  public
    constructor Create(const AFileName: string);
    destructor Destroy; override;
    function RenderPage(AIndex, AMaxWidth, AMaxHeight: Integer;
      out AResult: TPdfRenderResult): Boolean;
    property PageCount: Integer read FPageCount;
  end;

implementation

uses
  System.Math,
  System.IOUtils;

type
  TFPDFInitLibrary = procedure; cdecl;
  TFPDFDestroyLibrary = procedure; cdecl;
  TFPDFLoadDocument = function(const AFileName, APassword: PAnsiChar): Pointer; cdecl;
  TFPDFCloseDocument = procedure(ADocument: Pointer); cdecl;
  TFPDFGetPageCount = function(ADocument: Pointer): Integer; cdecl;
  TFPDFLoadPage = function(ADocument: Pointer; APageIndex: Integer): Pointer; cdecl;
  TFPDFClosePage = procedure(APage: Pointer); cdecl;
  TFPDFGetPageSize = function(APage: Pointer): Single; cdecl;
  TFPDFBitmapCreate = function(AWidth, AHeight, AAlpha: Integer): Pointer; cdecl;
  TFPDFBitmapDestroy = procedure(ABitmap: Pointer); cdecl;
  TFPDFBitmapFill = procedure(ABitmap: Pointer; ALeft, ATop, AWidth, AHeight: Integer;
    AColor: DWORD); cdecl;
  TFPDFBitmapRender = procedure(ABitmap, APage: Pointer; AStartX, AStartY, ASizeX,
    ASizeY, ARotate, AFlags: Integer); cdecl;
  TFPDFBitmapGetBuffer = function(ABitmap: Pointer): Pointer; cdecl;
  TFPDFBitmapGetStride = function(ABitmap: Pointer): Integer; cdecl;

function FindPdfium: string;
var
  Base: string;
  Candidates: TArray<string>;
  Candidate: string;
begin
  Base := ExtractFilePath(ParamStr(0));
  if SizeOf(Pointer) = 8 then
  begin
    SetLength(Candidates, 4);
    Candidates[0] := TPath.Combine(Base,
      'Modules\Viewer\QuickLook\QuickLook.Plugin\QuickLook.Plugin.PDFViewer\x64\pdfium.dll');
    Candidates[1] := TPath.Combine(Base,
      'Modules\Viewer\QuickLook\QuickLook.Plugin\QuickLook.Plugin.PDFViewer\x86\pdfium.dll');
    Candidates[2] := TPath.Combine(Base, 'pdfium.dll');
    Candidates[3] := TPath.Combine(Base,
      'Modules\Viewer\QuickLook\QuickLook.Plugin\QuickLook.Plugin.PDFViewer\pdfium.dll');
  end
  else
  begin
    SetLength(Candidates, 4);
    Candidates[0] := TPath.Combine(Base,
      'Modules\Viewer\QuickLook\QuickLook.Plugin\QuickLook.Plugin.PDFViewer\x86\pdfium.dll');
    Candidates[1] := TPath.Combine(Base,
      'Modules\Viewer\QuickLook\QuickLook.Plugin\QuickLook.Plugin.PDFViewer\x64\pdfium.dll');
    Candidates[2] := TPath.Combine(Base, 'pdfium.dll');
    Candidates[3] := TPath.Combine(Base,
      'Modules\Viewer\QuickLook\QuickLook.Plugin\QuickLook.Plugin.PDFViewer\pdfium.dll');
  end;
  for Candidate in Candidates do
    if FileExists(Candidate) then
      Exit(Candidate);
  Result := '';
end;

procedure TWindowsPdfiumDocument.Clear;
begin
  if Assigned(FDocument) and Assigned(FCloseDocument) then
    TFPDFCloseDocument(FCloseDocument)(FDocument);
  FDocument := nil;
  if Assigned(FBitmapDestroy) then
    FBitmapDestroy := nil;
  if Assigned(FDestroyLibrary) and (FLibrary <> 0) then
    TFPDFDestroyLibrary(FDestroyLibrary)();
  FDestroyLibrary := nil;
  if FLibrary <> 0 then
    FreeLibrary(FLibrary);
  FLibrary := 0;
  FInitLibrary := nil;
  FLoadDocument := nil;
  FGetPageCount := nil;
  FLoadPage := nil;
  FClosePage := nil;
  FGetPageWidth := nil;
  FGetPageHeight := nil;
  FBitmapCreate := nil;
  FBitmapFill := nil;
  FBitmapRender := nil;
  FBitmapGetBuffer := nil;
  FBitmapGetStride := nil;
  FPageCount := 0;
end;

constructor TWindowsPdfiumDocument.Create(const AFileName: string);
var
  LibraryPath: string;
  FileNameUtf8: UTF8String;
begin
  inherited Create;
  LibraryPath := FindPdfium;
  if LibraryPath = '' then
    raise Exception.Create('PDFium library is not available');
  FLibrary := LoadLibrary(PWideChar(LibraryPath));
  if FLibrary = 0 then
    raise Exception.Create('Could not load PDFium library: ' + LibraryPath);
  try
    FInitLibrary := Pointer(GetProcAddress(FLibrary, 'FPDF_InitLibrary'));
    FDestroyLibrary := Pointer(GetProcAddress(FLibrary, 'FPDF_DestroyLibrary'));
    FLoadDocument := Pointer(GetProcAddress(FLibrary, 'FPDF_LoadDocument'));
    FCloseDocument := Pointer(GetProcAddress(FLibrary, 'FPDF_CloseDocument'));
    FGetPageCount := Pointer(GetProcAddress(FLibrary, 'FPDF_GetPageCount'));
    FLoadPage := Pointer(GetProcAddress(FLibrary, 'FPDF_LoadPage'));
    FClosePage := Pointer(GetProcAddress(FLibrary, 'FPDF_ClosePage'));
    FGetPageWidth := Pointer(GetProcAddress(FLibrary, 'FPDF_GetPageWidthF'));
    FGetPageHeight := Pointer(GetProcAddress(FLibrary, 'FPDF_GetPageHeightF'));
    FBitmapCreate := Pointer(GetProcAddress(FLibrary, 'FPDFBitmap_Create'));
    FBitmapDestroy := Pointer(GetProcAddress(FLibrary, 'FPDFBitmap_Destroy'));
    FBitmapFill := Pointer(GetProcAddress(FLibrary, 'FPDFBitmap_FillRect'));
    FBitmapRender := Pointer(GetProcAddress(FLibrary, 'FPDF_RenderPageBitmap'));
    FBitmapGetBuffer := Pointer(GetProcAddress(FLibrary, 'FPDFBitmap_GetBuffer'));
    FBitmapGetStride := Pointer(GetProcAddress(FLibrary, 'FPDFBitmap_GetStride'));
    if not Assigned(FInitLibrary) or not Assigned(FDestroyLibrary) or
      not Assigned(FLoadDocument) or not Assigned(FCloseDocument) or
      not Assigned(FGetPageCount) or not Assigned(FLoadPage) or
      not Assigned(FClosePage) or not Assigned(FGetPageWidth) or
      not Assigned(FGetPageHeight) or not Assigned(FBitmapCreate) or
      not Assigned(FBitmapDestroy) or not Assigned(FBitmapFill) or
      not Assigned(FBitmapRender) or not Assigned(FBitmapGetBuffer) or
      not Assigned(FBitmapGetStride) then
      raise Exception.Create('PDFium library is incomplete');
    TFPDFInitLibrary(FInitLibrary)();
    FileNameUtf8 := UTF8String(AFileName);
    FDocument := TFPDFLoadDocument(FLoadDocument)(PAnsiChar(FileNameUtf8), nil);
    if not Assigned(FDocument) then
      raise Exception.Create('Could not open PDF document');
    FPageCount := TFPDFGetPageCount(FGetPageCount)(FDocument);
  except
    Clear;
    raise;
  end;
end;

destructor TWindowsPdfiumDocument.Destroy;
begin
  Clear;
  inherited;
end;

function TWindowsPdfiumDocument.RenderPage(AIndex, AMaxWidth, AMaxHeight: Integer;
  out AResult: TPdfRenderResult): Boolean;
var
  Page: Pointer;
  PageWidth, PageHeight, Scale: Single;
  Width, Height, Stride, Row: Integer;
  Bitmap: Pointer;
  Buffer: Pointer;
begin
  AResult := Default(TPdfRenderResult);
  Result := False;
  if (not Assigned(FDocument)) or (AIndex < 0) or (AIndex >= FPageCount) then
    Exit;
  if (AMaxWidth <= 0) or (AMaxHeight <= 0) then
    Exit;
  Page := TFPDFLoadPage(FLoadPage)(FDocument, AIndex);
  if not Assigned(Page) then
    Exit;
  try
    PageWidth := TFPDFGetPageSize(FGetPageWidth)(Page);
    PageHeight := TFPDFGetPageSize(FGetPageHeight)(Page);
    if (PageWidth <= 0) or (PageHeight <= 0) then
      Exit;
    Scale := Min(AMaxWidth / PageWidth, AMaxHeight / PageHeight);
    Width := Max(1, Round(PageWidth * Scale));
    Height := Max(1, Round(PageHeight * Scale));
    Bitmap := TFPDFBitmapCreate(FBitmapCreate)(Width, Height, 1);
    if not Assigned(Bitmap) then
      Exit;
    try
      TFPDFBitmapFill(FBitmapFill)(Bitmap, 0, 0, Width, Height, $FFFFFFFF);
      TFPDFBitmapRender(FBitmapRender)(Bitmap, Page, 0, 0, Width, Height, 0, 0);
      Buffer := TFPDFBitmapGetBuffer(FBitmapGetBuffer)(Bitmap);
      Stride := TFPDFBitmapGetStride(FBitmapGetStride)(Bitmap);
      if (not Assigned(Buffer)) or (Stride <= 0) then
        Exit;
      SetLength(AResult.Pixels, Width * Height * 4);
      for Row := 0 to Height - 1 do
        Move(PByte(NativeUInt(Buffer) + NativeUInt(Row * Stride))^,
          AResult.Pixels[Row * Width * 4], Width * 4);
      AResult.Width := Width;
      AResult.Height := Height;
      Result := True;
    finally
      TFPDFBitmapDestroy(FBitmapDestroy)(Bitmap);
    end;
  finally
    TFPDFClosePage(FClosePage)(Page);
  end;
end;

end.
