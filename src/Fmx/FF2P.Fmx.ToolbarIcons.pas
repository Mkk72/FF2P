unit FF2P.Fmx.ToolbarIcons;

interface

uses System.Types, FMX.Graphics;

function LoadToolbarIcon(const ASource: string; ABitmap: FMX.Graphics.TBitmap): Boolean;
function LoadDriveIcon(const APath: string; ABitmap: FMX.Graphics.TBitmap): Boolean;
function LoadGenericFileIcon(ABitmap: FMX.Graphics.TBitmap): Boolean;
function LoadStockIcon(AStockId: Integer; ABitmap: FMX.Graphics.TBitmap): Boolean;
function LoadLinkIcon(const APath: string; ABitmap: FMX.Graphics.TBitmap): Boolean;
function IsToolbarGlyph(const ASource: string): Boolean;
function ToolbarIconContentRect(const ABitmap: FMX.Graphics.TBitmap): TRect;
function ToolbarIconTargetRect(AButtonWidth, AButtonHeight: Single): TRectF;
procedure SaveToolbarIcon(const AFileName: string; ABitmap: FMX.Graphics.TBitmap);

implementation

uses
  System.SysUtils, System.IOUtils, System.Classes, Winapi.Windows, Winapi.ShellAPI,
  FMX.Surfaces;

procedure SaveToolbarIcon(const AFileName: string; ABitmap: FMX.Graphics.TBitmap);
type
  TIconDirectory = packed record
    Reserved, Kind, Count: Word;
    Width, Height, Colors, ImageReserved: Byte;
    Planes, Bits: Word;
    DataSize, DataOffset: Cardinal;
  end;
var
  Header: TIconDirectory;
  Surface: TBitmapSurface;
  Png, Data: TMemoryStream;
  Icon: FMX.Graphics.TBitmap;
  Box: TRectF;
begin
  if ABitmap.IsEmpty then
    Exit;
  Surface := TBitmapSurface.Create;
  Png := TMemoryStream.Create;
  Data := TMemoryStream.Create;
  Icon := FMX.Graphics.TBitmap.Create(32, 32);
  try
    Icon.Clear(0);
    Box := TRectF.Create(0, 0, 32, 32);
    if not Icon.Canvas.BeginScene then
      raise EInOutError.Create('Cannot render icon');
    try
      Icon.Canvas.DrawBitmap(ABitmap, TRectF.Create(0, 0, ABitmap.Width, ABitmap.Height), Box, 1);
    finally
      Icon.Canvas.EndScene;
    end;
    Surface.Assign(Icon);
    if not TBitmapCodecManager.SaveToStream(Png, Surface, '.png') then
      raise EInOutError.Create('Cannot encode icon');
    Header := Default(TIconDirectory);
    Header.Kind := 1;
    Header.Count := 1;
    Header.Width := 32;
    Header.Height := 32;
    Header.Planes := 1;
    Header.Bits := 32;
    Header.DataSize := Png.Size;
    Header.DataOffset := SizeOf(Header);
    Data.WriteBuffer(Header, SizeOf(Header));
    Data.CopyFrom(Png, 0);
    Data.SaveToFile(AFileName);
  finally
    Icon.Free;
    Data.Free;
    Png.Free;
    Surface.Free;
  end;
end;

function IsToolbarGlyph(const ASource: string): Boolean;
begin
  Result := (ASource <> '') and (Length(ASource) <= 4) and not ASource.Contains('.');
end;

function DrawShellIcon(AIcon: HICON; ABitmap: FMX.Graphics.TBitmap): Boolean;
const
  Side = 32;
var
  Info: TBitmapInfo;
  Bits: Pointer;
  DIB: HBITMAP;
  DC: HDC;
  Previous: HGDIOBJ;
  Map: TBitmapData;
  Row: Integer;
begin
  Result := False;
  Info := Default(TBitmapInfo);
  Info.bmiHeader.biSize := SizeOf(TBitmapInfoHeader);
  Info.bmiHeader.biWidth := Side;
  Info.bmiHeader.biHeight := -Side;
  Info.bmiHeader.biPlanes := 1;
  Info.bmiHeader.biBitCount := 32;
  DIB := CreateDIBSection(0, Info, DIB_RGB_COLORS, Bits, 0, 0);
  if DIB = 0 then
    Exit;
  try
    DC := CreateCompatibleDC(0);
    if DC = 0 then
      Exit;
    try
      Previous := SelectObject(DC, DIB);
      try
        FillChar(Bits^, Side * Side * 4, 0);
        if not DrawIconEx(DC, 0, 0, AIcon, Side, Side, 0, 0, DI_NORMAL) then
          Exit;
        ABitmap.SetSize(Side, Side);
        if not ABitmap.Map(TMapAccess.Write, Map) then
          Exit;
        try
          for Row := 0 to Side - 1 do
            Move(PByte(NativeUInt(Bits) + NativeUInt(Row * Side * 4))^,
              Map.GetScanline(Row)^, Side * 4);
          Result := True;
        finally
          ABitmap.Unmap(Map);
        end;
      finally
        SelectObject(DC, Previous);
      end;
    finally
      DeleteDC(DC);
    end;
  finally
    DeleteObject(DIB);
  end;
end;

function ToolbarIconContentRect(const ABitmap: FMX.Graphics.TBitmap): TRect;
var
  Data: TBitmapData;
  X, Y, MinX, MinY, MaxX, MaxY: Integer;
  Row: PByte;
begin
  Result := Rect(0, 0, ABitmap.Width, ABitmap.Height);
  if ABitmap.IsEmpty or not ABitmap.Map(TMapAccess.Read, Data) then
    Exit;
  try
    MinX := ABitmap.Width;
    MinY := ABitmap.Height;
    MaxX := -1;
    MaxY := -1;
    for Y := 0 to ABitmap.Height - 1 do
    begin
      Row := Data.GetScanline(Y);
      for X := 0 to ABitmap.Width - 1 do
        if PByte(NativeUInt(Row) + NativeUInt(X) * 4 + 3)^ > 16 then
        begin
          if X < MinX then
            MinX := X;
          if X > MaxX then
            MaxX := X;
          if Y < MinY then
            MinY := Y;
          if Y > MaxY then
            MaxY := Y;
        end;
    end;
    if MaxX >= MinX then
      Result := Rect(MinX, MinY, MaxX + 1, MaxY + 1);
  finally
    ABitmap.Unmap(Data);
  end;
end;

function ToolbarIconTargetRect(AButtonWidth, AButtonHeight: Single): TRectF;
const
  Side = 16;
var
  Top: Single;
begin
  Top := (AButtonHeight - Side - 2) / 2;
  if Top < 0 then
    Top := 0;
  Result := RectF((AButtonWidth - Side) / 2, Top, (AButtonWidth + Side) / 2, Top + Side);
end;

function LoadToolbarIcon(const ASource: string; ABitmap: FMX.Graphics.TBitmap): Boolean;
var
  Path, Extension: string;
  IconIndex, Comma: Integer;
  Icon, SmallIcon: HICON;
begin
  Result := False;
  if (ASource = '') or IsToolbarGlyph(ASource) then
    Exit;
  Path := ASource;
  IconIndex := 0;
  Comma := LastDelimiter(',', Path);
  if (Comma > 0) and TryStrToInt(Copy(Path, Comma + 1, MaxInt).Trim, IconIndex) then
    Path := Copy(Path, 1, Comma - 1).Trim;
  if not TFile.Exists(Path) then
    Exit;
  Extension := TPath.GetExtension(Path).ToLower;
  try
    if (Extension = '.dll') or (Extension = '.exe') or (Extension = '.ico') then
    begin
      Icon := 0;
      SmallIcon := 0;
      ExtractIconEx(PChar(Path), IconIndex, Icon, SmallIcon, 1);
      try
        if Icon <> 0 then
          Result := DrawShellIcon(Icon, ABitmap)
        else if SmallIcon <> 0 then
          Result := DrawShellIcon(SmallIcon, ABitmap);
      finally
        if Icon <> 0 then
          DestroyIcon(Icon);
        if SmallIcon <> 0 then
          DestroyIcon(SmallIcon);
      end;
    end
    else
    begin
      ABitmap.LoadFromFile(Path);
      Result := not ABitmap.IsEmpty;
    end;
  except
    on Exception do
      ABitmap.SetSize(0, 0);
  end;
end;

function LoadDriveIcon(const APath: string; ABitmap: FMX.Graphics.TBitmap): Boolean;
var
  Info: TShFileInfo;
begin
  Result := False;
  if APath = '' then
    Exit;
  ZeroMemory(@Info, SizeOf(Info));
  if SHGetFileInfo(PChar(APath), 0, Info, SizeOf(Info),
    SHGFI_ICON or SHGFI_LARGEICON) = 0 then
    Exit;
  try
    Result := DrawShellIcon(Info.hIcon, ABitmap);
  finally
    if Info.hIcon <> 0 then
      DestroyIcon(Info.hIcon);
  end;
end;

function LoadGenericFileIcon(ABitmap: FMX.Graphics.TBitmap): Boolean;
var
  Info: TShFileInfo;
begin
  Result := False;
  ZeroMemory(@Info, SizeOf(Info));
  if SHGetFileInfo(PChar('file'), FILE_ATTRIBUTE_NORMAL, Info, SizeOf(Info),
    SHGFI_USEFILEATTRIBUTES or SHGFI_ICON or SHGFI_LARGEICON) = 0 then
    Exit;
  try
    Result := DrawShellIcon(Info.hIcon, ABitmap);
  finally
    if Info.hIcon <> 0 then
      DestroyIcon(Info.hIcon);
  end;
end;

const
  SHGSI_ICON = $00000100;

type
  TFF2PStockIconInfo = record
    cbSize: Cardinal;
    hIcon: HICON;
    iSysImageIndex: Integer;
    iIcon: Integer;
    szPath: array[0..259] of WideChar;
  end;

function SHGetStockIconInfoFF2P(Siid: Cardinal; uFlags: Cardinal;
  var Psii: TFF2PStockIconInfo): HRESULT; stdcall;
  external 'shell32.dll' name 'SHGetStockIconInfo';

function LoadStockIcon(AStockId: Integer; ABitmap: FMX.Graphics.TBitmap): Boolean;
var
  Info: TFF2PStockIconInfo;
begin
  Result := False;
  ZeroMemory(@Info, SizeOf(Info));
  Info.cbSize := SizeOf(Info);
  if SHGetStockIconInfoFF2P(Cardinal(AStockId), SHGSI_ICON, Info) <> 0 then
    Exit;
  try
    Result := DrawShellIcon(Info.hIcon, ABitmap);
  finally
    if Info.hIcon <> 0 then
      DestroyIcon(Info.hIcon);
  end;
end;

function LoadLinkIcon(const APath: string; ABitmap: FMX.Graphics.TBitmap): Boolean;
const
  SFGAO_FOLDER = $20000000;
var
  Info: TShFileInfo;
begin
  Result := False;
  if APath = '' then
    Exit;
  ZeroMemory(@Info, SizeOf(Info));
  if SHGetFileInfo(PChar(APath), 0, Info, SizeOf(Info),
    SHGFI_ICON or SHGFI_LARGEICON or SHGFI_ATTRIBUTES) = 0 then
    Exit;
  try
    // A link to a directory must not look like a folder group.
    if (Info.dwAttributes and SFGAO_FOLDER) <> 0 then
      Exit;
    Result := DrawShellIcon(Info.hIcon, ABitmap);
  finally
    if Info.hIcon <> 0 then
      DestroyIcon(Info.hIcon);
  end;
end;

end.
