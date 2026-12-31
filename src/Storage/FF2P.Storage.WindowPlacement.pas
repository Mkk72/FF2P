unit FF2P.Storage.WindowPlacement;

interface

uses
  FF2P.Presentation.WindowPlacement;

{ ASection names the window, for example ViewerWindow. }
function LoadWindowPlacement(const AFileName, ASection: string): TFormPlacement;
procedure SaveWindowPlacement(const AFileName, ASection: string;
  const APlacement: TFormPlacement);

implementation

uses
  System.SysUtils,
  System.IOUtils,
  System.IniFiles;

function LoadWindowPlacement(const AFileName, ASection: string): TFormPlacement;
var
  Ini: TMemIniFile;
begin
  Result := Default(TFormPlacement);
  if not TFile.Exists(AFileName) then
    Exit;
  Ini := TMemIniFile.Create(AFileName, TEncoding.UTF8);
  try
    Result.Left := Ini.ReadInteger(ASection, 'Left', 0);
    Result.Top := Ini.ReadInteger(ASection, 'Top', 0);
    Result.Width := Ini.ReadInteger(ASection, 'Width', 0);
    Result.Height := Ini.ReadInteger(ASection, 'Height', 0);
    Result.Maximized := Ini.ReadBool(ASection, 'Maximized', False);
  finally
    Ini.Free;
  end;
end;

procedure SaveWindowPlacement(const AFileName, ASection: string;
  const APlacement: TFormPlacement);
var
  Ini: TMemIniFile;
begin
  Ini := TMemIniFile.Create(AFileName, TEncoding.UTF8);
  try
    Ini.WriteInteger(ASection, 'Left', APlacement.Left);
    Ini.WriteInteger(ASection, 'Top', APlacement.Top);
    Ini.WriteInteger(ASection, 'Width', APlacement.Width);
    Ini.WriteInteger(ASection, 'Height', APlacement.Height);
    Ini.WriteBool(ASection, 'Maximized', APlacement.Maximized);
    Ini.UpdateFile;
  finally
    Ini.Free;
  end;
end;

end.
