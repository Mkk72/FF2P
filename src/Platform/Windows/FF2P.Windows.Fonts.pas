unit FF2P.Windows.Fonts;

interface

{ Families installed in Windows, sorted, without the vertical variants. }
function InstalledFontNames: TArray<string>;

implementation

uses
  System.Classes,
  Winapi.Windows;

function CollectFont(const AFont: TLogFontW; const AMetric: TTextMetricW;
  AType: DWORD; AData: LPARAM): Integer; stdcall;
begin
  Result := 1;
  if AFont.lfFaceName[0] <> '@' then
    TStringList(AData).Add(AFont.lfFaceName);
end;

function InstalledFontNames: TArray<string>;
var
  Names: TStringList;
  Filter: TLogFontW;
  Canvas: HDC;
begin
  Names := TStringList.Create(dupIgnore, True, False);
  try
    Filter := Default(TLogFontW);
    Filter.lfCharSet := DEFAULT_CHARSET;
    Canvas := GetDC(0);
    try
      EnumFontFamiliesExW(Canvas, Filter, @CollectFont, LPARAM(Names), 0);
    finally
      ReleaseDC(0, Canvas);
    end;
    Result := Names.ToStringArray;
  finally
    Names.Free;
  end;
end;

end.
