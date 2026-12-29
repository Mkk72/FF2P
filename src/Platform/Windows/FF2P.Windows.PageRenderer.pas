unit FF2P.Windows.PageRenderer;

interface

uses
  System.SysUtils;

type
  TPagePixels = record
    Width, Height: Integer;
    Pixels: TBytes;
    Error: string;
  end;

  IPageSource = interface
    function Count: Integer;
    function Decode(AIndex, AWidth, AHeight: Integer): TPagePixels;
  end;

  TPageReady = procedure(AIndex: Integer; const APage: TPagePixels) of object;

  IPageRenderer = interface
    procedure Request(AFirst, ALast, AWidth, AHeight: Integer);
    procedure Detach;
  end;

function OpenPdfSource(const APath: string): IPageSource;
function OpenDjvuSource(const APath: string): IPageSource;
function CreatePageRenderer(const ASource: IPageSource; AReady: TPageReady): IPageRenderer;

implementation

uses
  System.Classes,
  System.Math,
  System.SyncObjs,
  FF2P.Windows.Pdfium,
  FF2P.Windows.Djvu;

type
  TPdfSource = class(TInterfacedObject, IPageSource)
  private
    FDocument: TWindowsPdfiumDocument;
  public
    constructor Create(const APath: string);
    destructor Destroy; override;
    function Count: Integer;
    function Decode(AIndex, AWidth, AHeight: Integer): TPagePixels;
  end;

  TDjvuSource = class(TInterfacedObject, IPageSource)
  private
    FDocument: TWindowsDjvuDocument;
  public
    constructor Create(const APath: string);
    destructor Destroy; override;
    function Count: Integer;
    function Decode(AIndex, AWidth, AHeight: Integer): TPagePixels;
  end;

  // Request, Deliver and Detach run on the main thread. The worker owns a
  // reference to the decoder until it has finished the current page.
  TPageRenderer = class(TInterfacedObject, IPageRenderer)
  private
    FSource: IPageSource;
    FReady: TPageReady;
    FFirst, FLast, FWidth, FHeight, FNext: Integer;
    FBusy: Boolean;
    procedure StartNext;
    procedure Deliver(AIndex, AWidth, AHeight: Integer; const APage: TPagePixels);
  public
    constructor Create(const ASource: IPageSource; AReady: TPageReady);
    procedure Request(AFirst, ALast, AWidth, AHeight: Integer);
    procedure Detach;
  end;

constructor TPdfSource.Create(const APath: string);
begin
  inherited Create;
  FDocument := TWindowsPdfiumDocument.Create(APath);
end;

destructor TPdfSource.Destroy;
begin
  FDocument.Free;
  inherited;
end;

function TPdfSource.Count: Integer;
begin
  Result := FDocument.PageCount;
end;

function TPdfSource.Decode(AIndex, AWidth, AHeight: Integer): TPagePixels;
var
  Frame: TPdfRenderResult;
begin
  Result := Default(TPagePixels);
  if not FDocument.RenderPage(AIndex, AWidth, AHeight, Frame) then
  begin
    Result.Error := 'viewer.pdf.render_failed';
    Exit;
  end;
  Result.Width := Frame.Width;
  Result.Height := Frame.Height;
  Result.Pixels := Frame.Pixels;
end;

constructor TDjvuSource.Create(const APath: string);
begin
  inherited Create;
  FDocument := TWindowsDjvuDocument.Create(APath);
end;

destructor TDjvuSource.Destroy;
begin
  FDocument.Free;
  inherited;
end;

function TDjvuSource.Count: Integer;
begin
  Result := FDocument.PageCount;
end;

function TDjvuSource.Decode(AIndex, AWidth, AHeight: Integer): TPagePixels;
var
  Frame: TDjVuRenderResult;
  I: Integer;
begin
  Result := Default(TPagePixels);
  if not FDocument.RenderPage(AIndex, AWidth, AHeight, Frame) then
  begin
    Result.Error := 'viewer.djvu.render_failed';
    Exit;
  end;
  Result.Width := Frame.Width;
  Result.Height := Frame.Height;
  SetLength(Result.Pixels, Frame.Width * Frame.Height * 4);
  for I := 0 to Frame.Width * Frame.Height - 1 do
  begin
    Result.Pixels[I * 4] := Frame.Pixels[I * 3 + 2];
    Result.Pixels[I * 4 + 1] := Frame.Pixels[I * 3 + 1];
    Result.Pixels[I * 4 + 2] := Frame.Pixels[I * 3];
    Result.Pixels[I * 4 + 3] := $FF;
  end;
end;

constructor TPageRenderer.Create(const ASource: IPageSource; AReady: TPageReady);
begin
  inherited Create;
  FSource := ASource;
  FReady := AReady;
  FLast := -1;
end;

procedure TPageRenderer.Detach;
begin
  FReady := nil;
  FLast := -1;
end;

procedure TPageRenderer.Request(AFirst, ALast, AWidth, AHeight: Integer);
begin
  if (FFirst = AFirst) and (FLast = ALast) and (FWidth = AWidth) and (FHeight = AHeight) then
    Exit;
  FFirst := AFirst;
  FLast := ALast;
  FWidth := AWidth;
  FHeight := AHeight;
  FNext := AFirst;
  StartNext;
end;

procedure TPageRenderer.StartNext;
var
  KeepAlive: IPageRenderer;
  Index, W, H: Integer;
begin
  if FBusy or not Assigned(FReady) or (FNext > FLast) then
    Exit;
  FBusy := True;
  KeepAlive := Self;
  Index := FNext;
  Inc(FNext);
  W := FWidth;
  H := FHeight;
  TThread.CreateAnonymousThread(
    procedure
    var
      Page: TPagePixels;
    begin
      try
        Page := FSource.Decode(Index, W, H);
      except
        on E: Exception do
          Page.Error := E.Message;
      end;
      TThread.ForceQueue(nil,
        procedure
        begin
          if Assigned(KeepAlive) then
            Deliver(Index, W, H, Page);
        end);
    end).Start;
end;

procedure TPageRenderer.Deliver(AIndex, AWidth, AHeight: Integer; const APage: TPagePixels);
begin
  FBusy := False;
  if not Assigned(FReady) then
    Exit;
  if (AWidth = FWidth) and (AHeight = FHeight) and
    (AIndex >= FFirst) and (AIndex <= FLast) then
    FReady(AIndex, APage);
  StartNext;
end;

function OpenPdfSource(const APath: string): IPageSource;
begin
  Result := TPdfSource.Create(APath);
end;

function OpenDjvuSource(const APath: string): IPageSource;
begin
  Result := TDjvuSource.Create(APath);
end;

function CreatePageRenderer(const ASource: IPageSource; AReady: TPageReady): IPageRenderer;
begin
  Result := TPageRenderer.Create(ASource, AReady);
end;

end.
