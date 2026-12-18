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
    FolderName, FolderSize, FolderDate: TFontSpec;
    FileName, FileType, FileSize, FileDate: TFontSpec;
    FolderNameStyleSet, FolderSizeStyleSet, FolderDateStyleSet: Boolean;
    FileNameStyleSet, FileTypeStyleSet, FileSizeStyleSet, FileDateStyleSet: Boolean;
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
function FontSpecForFileColumn(const ASettings: TUiFontSettings;
  const AExtension: string; AIsFolder: Boolean;
  AColumnIndex: Integer): TFontSpec;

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
  Result.FolderName := Default(TFontSpec);
  Result.FolderSize := Default(TFontSpec);
  Result.FolderDate := Default(TFontSpec);
  Result.FileName := Default(TFontSpec);
  Result.FileType := Default(TFontSpec);
  Result.FileSize := Default(TFontSpec);
  Result.FileDate := Default(TFontSpec);
  Result.FolderNameStyleSet := False;
  Result.FolderSizeStyleSet := False;
  Result.FolderDateStyleSet := False;
  Result.FileNameStyleSet := False;
  Result.FileTypeStyleSet := False;
  Result.FileSizeStyleSet := False;
  Result.FileDateStyleSet := False;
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
    SameFontSpec(ALeft.FolderName, ARight.FolderName) and
    SameFontSpec(ALeft.FolderSize, ARight.FolderSize) and
    SameFontSpec(ALeft.FolderDate, ARight.FolderDate) and
    SameFontSpec(ALeft.FileName, ARight.FileName) and
    SameFontSpec(ALeft.FileType, ARight.FileType) and
    SameFontSpec(ALeft.FileSize, ARight.FileSize) and
    SameFontSpec(ALeft.FileDate, ARight.FileDate) and
    (ALeft.FolderNameStyleSet = ARight.FolderNameStyleSet) and
    (ALeft.FolderSizeStyleSet = ARight.FolderSizeStyleSet) and
    (ALeft.FolderDateStyleSet = ARight.FolderDateStyleSet) and
    (ALeft.FileNameStyleSet = ARight.FileNameStyleSet) and
    (ALeft.FileTypeStyleSet = ARight.FileTypeStyleSet) and
    (ALeft.FileSizeStyleSet = ARight.FileSizeStyleSet) and
    (ALeft.FileDateStyleSet = ARight.FileDateStyleSet) and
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

function FontSpecForFileColumn(const ASettings: TUiFontSettings;
  const AExtension: string; AIsFolder: Boolean;
  AColumnIndex: Integer): TFontSpec;
var
  Base, Override: TFontSpec;
  StyleSet: Boolean;
begin
  Base := FontSpecForFile(ASettings, AExtension, AIsFolder);
  Override := DefaultFontSpec('', 0);
  StyleSet := False;
  if AIsFolder then
  begin
    case AColumnIndex of
      0: begin
        Override := ASettings.FolderName;
        StyleSet := ASettings.FolderNameStyleSet;
      end;
      2: begin
        Override := ASettings.FolderSize;
        StyleSet := ASettings.FolderSizeStyleSet;
      end;
      3: begin
        Override := ASettings.FolderDate;
        StyleSet := ASettings.FolderDateStyleSet;
      end;
    end;
  end
  else
  begin
    case AColumnIndex of
      0: begin
        Override := ASettings.FileName;
        StyleSet := ASettings.FileNameStyleSet;
      end;
      1: begin
        Override := ASettings.FileType;
        StyleSet := ASettings.FileTypeStyleSet;
      end;
      2: begin
        Override := ASettings.FileSize;
        StyleSet := ASettings.FileSizeStyleSet;
      end;
      3: begin
        Override := ASettings.FileDate;
        StyleSet := ASettings.FileDateStyleSet;
      end;
    end;
  end;
  if (Override.Name = '') or (Override.Size <= 0) then
  begin
    Result := Base;
    if Override.Color <> 0 then
      Result.Color := Override.Color;
    Exit;
  end;
  Result := Override;
  if not StyleSet then
  begin
    Result.Bold := Base.Bold;
    Result.Italic := Base.Italic;
  end;
  if Result.Color = 0 then
    Result.Color := Base.Color;
end;

end.
