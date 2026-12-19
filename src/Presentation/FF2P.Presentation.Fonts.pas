unit FF2P.Presentation.Fonts;

interface

uses
  System.SysUtils;

type
  TFontSpec = record
    Name: string;
    Size: Integer;
    Bold: Boolean;
    Italic: Boolean;
    Color: Cardinal;
  end;

  TFileTypeFontRule = record
    Extension: string;
    Font: TFontSpec;
  end;

  TUiFontSettings = record
    Panel, Main, Dialog: TFontSpec;
    Menu, ActionBar, Drives, Bookmarks, QuickFolders: TFontSpec;
    Folders, Files: TFontSpec;
    FileTypeRules: TArray<TFileTypeFontRule>;
    UseDpi: Boolean;
    Dpi: Integer;
    FitDialogs: Boolean;
  end;

function DefaultFontSpec(const AName: string; ASize: Integer;
  ABold: Boolean = False; AItalic: Boolean = False): TFontSpec;
function DefaultUiFontSettings: TUiFontSettings;
function SameFontSpec(const ALeft, ARight: TFontSpec): Boolean;
function SameUiFontSettings(const ALeft, ARight: TUiFontSettings): Boolean;
function FontSpecText(const ASpec: TFontSpec): string;
function NormalizeFontExtension(const AExtension: string): string;
function FontSpecForFile(const ASettings: TUiFontSettings;
  const AExtension: string; AIsFolder: Boolean): TFontSpec;
function IsDarkFontColor(AColor: Cardinal): Boolean;
procedure ClearUiFontColors(var ASettings: TUiFontSettings);

implementation

function DefaultFontSpec(const AName: string; ASize: Integer;
  ABold, AItalic: Boolean): TFontSpec;
begin
  Result.Name := AName;
  Result.Size := ASize;
  Result.Bold := ABold;
  Result.Italic := AItalic;
  Result.Color := 0;
end;

function DefaultUiFontSettings: TUiFontSettings;
begin
  Result.Panel := DefaultFontSpec('Microsoft Sans Serif', 8, True);
  Result.Main := DefaultFontSpec('Microsoft Sans Serif', 8, True);
  Result.Dialog := DefaultFontSpec('Microsoft Sans Serif', 8);
  Result.Menu := Result.Main;
  Result.ActionBar := Result.Main;
  Result.Drives := Result.Main;
  Result.Bookmarks := Result.Main;
  Result.QuickFolders := Result.Main;
  Result.Folders := Result.Panel;
  Result.Files := Result.Panel;
  Result.FileTypeRules := nil;
  Result.UseDpi := False;
  Result.Dpi := 96;
  Result.FitDialogs := True;
end;

function SameFontSpec(const ALeft, ARight: TFontSpec): Boolean;
begin
  Result := SameText(ALeft.Name, ARight.Name) and (ALeft.Size = ARight.Size) and
    (ALeft.Bold = ARight.Bold) and (ALeft.Italic = ARight.Italic) and
    (ALeft.Color = ARight.Color);
end;

function SameUiFontSettings(const ALeft, ARight: TUiFontSettings): Boolean;
var
  Index: Integer;
begin
  Result := SameFontSpec(ALeft.Panel, ARight.Panel) and
    SameFontSpec(ALeft.Main, ARight.Main) and
    SameFontSpec(ALeft.Dialog, ARight.Dialog) and
    SameFontSpec(ALeft.Menu, ARight.Menu) and
    SameFontSpec(ALeft.ActionBar, ARight.ActionBar) and
    SameFontSpec(ALeft.Drives, ARight.Drives) and
    SameFontSpec(ALeft.Bookmarks, ARight.Bookmarks) and
    SameFontSpec(ALeft.QuickFolders, ARight.QuickFolders) and
    SameFontSpec(ALeft.Folders, ARight.Folders) and
    SameFontSpec(ALeft.Files, ARight.Files) and
    (ALeft.UseDpi = ARight.UseDpi) and (ALeft.Dpi = ARight.Dpi) and
    (ALeft.FitDialogs = ARight.FitDialogs);
  if not Result or (Length(ALeft.FileTypeRules) <> Length(ARight.FileTypeRules)) then
    Exit(False);
  for Index := 0 to High(ALeft.FileTypeRules) do
    if not SameText(ALeft.FileTypeRules[Index].Extension,
      ARight.FileTypeRules[Index].Extension) or
      not SameFontSpec(ALeft.FileTypeRules[Index].Font,
        ARight.FileTypeRules[Index].Font) then
      Exit(False);
end;

function FontSpecText(const ASpec: TFontSpec): string;
begin
  Result := ASpec.Name + ',' + IntToStr(ASpec.Size);
  if ASpec.Bold then
    Result := Result + ',b';
  if ASpec.Italic then
    Result := Result + ',i';
end;

function NormalizeFontExtension(const AExtension: string): string;
begin
  Result := LowerCase(Trim(AExtension));
  while (Length(Result) > 0) and (Result[1] = '*') do
    Delete(Result, 1, 1);
  if (Length(Result) > 0) and (Result[1] = '.') then
    Delete(Result, 1, 1);
end;

function FontSpecForFile(const ASettings: TUiFontSettings;
  const AExtension: string; AIsFolder: Boolean): TFontSpec;
var
  Rule: TFileTypeFontRule;
  Normalized: string;
begin
  if AIsFolder then
    Exit(ASettings.Folders);
  Normalized := NormalizeFontExtension(AExtension);
  for Rule in ASettings.FileTypeRules do
    if SameText(NormalizeFontExtension(Rule.Extension), Normalized) and
      (Rule.Font.Name <> '') and (Rule.Font.Size > 0) then
      Exit(Rule.Font);
  Result := ASettings.Files;
end;

function IsDarkFontColor(AColor: Cardinal): Boolean;
var
  R, G, B: Integer;
begin
  R := (AColor shr 16) and $FF;
  G := (AColor shr 8) and $FF;
  B := AColor and $FF;
  Result := (R * 299 + G * 587 + B * 114) div 1000 < 128;
end;

procedure ClearUiFontColors(var ASettings: TUiFontSettings);
var
  Index: Integer;
begin
  ASettings.Panel.Color := 0;
  ASettings.Main.Color := 0;
  ASettings.Dialog.Color := 0;
  ASettings.Menu.Color := 0;
  ASettings.ActionBar.Color := 0;
  ASettings.Drives.Color := 0;
  ASettings.Bookmarks.Color := 0;
  ASettings.QuickFolders.Color := 0;
  ASettings.Folders.Color := 0;
  ASettings.Files.Color := 0;
  for Index := 0 to High(ASettings.FileTypeRules) do
    ASettings.FileTypeRules[Index].Font.Color := 0;
end;

end.
