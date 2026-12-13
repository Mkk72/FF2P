unit FF2P.Fmx.ClipboardReader;

interface

uses
  FF2P.Presentation.ClipboardSave;

type
  TFmxClipboardReader = class(TInterfacedObject, IClipboardSaveReader)
  public
    function Read: TClipboardData;
  end;

implementation

uses
  System.SysUtils,
  System.Classes,
  FMX.Platform,
  FMX.Clipboard,
  FMX.Graphics,
  FMX.Surfaces;

function TFmxClipboardReader.Read: TClipboardData;
var
  Clipboard: IFMXExtendedClipboardService;
  Surface: TBitmapSurface;
  Stream: TMemoryStream;
begin
  Result := Default(TClipboardData);
  if not TPlatformServices.Current.SupportsPlatformService(IFMXExtendedClipboardService, Clipboard) then
    raise EInOutError.Create('Clipboard is unavailable');

  if Clipboard.HasImage then
  begin
    Surface := Clipboard.GetImage;
    if Assigned(Surface) then
    try
      Stream := TMemoryStream.Create;
      try
        if not TBitmapCodecManager.SaveToStream(Stream, Surface, '.png') or (Stream.Size = 0) then
          raise EInOutError.Create('Cannot encode clipboard image as PNG');
        SetLength(Result.Bytes, Stream.Size);
        Stream.Position := 0;
        Stream.ReadBuffer(Result.Bytes[0], Length(Result.Bytes));
        Result.Kind := ckImage;
        Exit;
      finally
        Stream.Free;
      end;
    finally
      Surface.Free;
    end;
  end;

  if Clipboard.HasText then
  begin
    Result.Kind := ckText;
    Result.Bytes := TEncoding.UTF8.GetBytes(Clipboard.GetText);
  end;
end;

end.
