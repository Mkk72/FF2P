unit FF2P.Storage.ToolbarTcImport;

interface

uses
  FF2P.Presentation.Toolbar;

function ReadCommanderToolbars(const ADirectory: string): TArray<TToolbarItem>;

implementation

uses
  System.SysUtils, System.StrUtils, System.IOUtils, System.IniFiles, System.Math,
  Winapi.Windows, Winapi.ShlObj;

const
  BarFiles: array[TToolbarPage] of string = ('DEFAULT.BAR', 'System.bar', 'UserBar.bar');
  BarSection = 'Buttonbar';
  KnownCommands: array[0..5] of string = ('cm_RereadSource', 'cm_ExchangeSelection',
    'cm_SearchFor', 'cm_SrcQuickview', 'cm_CopyNamesToClip', 'cm_CopyFullNamesToClip');
  MenuCommands: array[0..5] of string = ('MenuRefresh', 'MenuInvert',
    'MenuSearch', 'MenuViewFile', 'MenuCopyNames', 'MenuCopyPaths');

function ExpandPath(const AText, ADirectory: string): string;
var
  Text, Personal, SharedData: string;
  Required: DWORD;
  Buffer: array[0..MAX_PATH] of Char;
begin
  Text := StringReplace(AText, '%COMMANDER_PATH%', ADirectory, [rfReplaceAll, rfIgnoreCase]);
  if Succeeded(SHGetFolderPath(0, CSIDL_PERSONAL, 0, SHGFP_TYPE_CURRENT, Buffer)) then
    Personal := PChar(@Buffer[0]);
  if Succeeded(SHGetFolderPath(0, CSIDL_COMMON_APPDATA, 0, SHGFP_TYPE_CURRENT, Buffer)) then
    SharedData := PChar(@Buffer[0]);
  Text := StringReplace(Text, '%$PERSONAL%', Personal, [rfReplaceAll, rfIgnoreCase]);
  Text := StringReplace(Text, '%$COMMON_APPDATA%', SharedData, [rfReplaceAll, rfIgnoreCase]);
  Required := ExpandEnvironmentStrings(PChar(Text), nil, 0);
  if Required = 0 then
    RaiseLastOSError;
  SetLength(Result, Required);
  if ExpandEnvironmentStrings(PChar(Text), PChar(Result), Required) <> Required then
    RaiseLastOSError;
  SetLength(Result, Required - 1);
end;

procedure SplitLaunch(var AItem: TToolbarItem; const ACommand: string);
var
  Split: Integer;
begin
  AItem.Target := ACommand;
  if TFile.Exists(ACommand) then
    Exit;
  if ACommand.StartsWith('"') then
  begin
    Split := PosEx('"', ACommand, 2);
    if Split > 0 then
    begin
      AItem.Target := Copy(ACommand, 2, Split - 2);
      AItem.Arguments := Trim(Copy(ACommand, Split + 1, MaxInt) + ' ' + AItem.Arguments);
    end;
    Exit;
  end;
  Split := Pos(' ', ACommand);
  if (Split > 0) and not TPath.IsPathRooted(ACommand) then
  begin
    AItem.Target := Copy(ACommand, 1, Split - 1);
    AItem.Arguments := Trim(Copy(ACommand, Split + 1, MaxInt) + ' ' + AItem.Arguments);
  end;
end;

procedure ReadBinding(var AItem: TToolbarItem; const ACommand: string);
var
  Page: TToolbarPage;
  Index: Integer;
begin
  AItem.Kind := tkFF2P;
  for Page := Low(TToolbarPage) to High(TToolbarPage) do
    if SameText(ExtractFileName(ACommand), BarFiles[Page]) then
    begin
      AItem.Target := 'panel:' + IntToStr(Ord(Page));
      Exit;
    end;
  for Index := Low(KnownCommands) to High(KnownCommands) do
    if SameText(ACommand, KnownCommands[Index]) then
    begin
      AItem.Target := MenuCommands[Index];
      Exit;
    end;
  if StartsText('cm_', ACommand) or StartsText('em_', ACommand) then
    AItem.Target := 'tc:' + ACommand
  else if StartsText('cd ', ACommand) then
    AItem.Target := 'folder:' + Copy(ACommand, 4, MaxInt)
  else
  begin
    AItem.Kind := tkProgram;
    SplitLaunch(AItem, ACommand);
  end;
end;

function ReadCommanderToolbars(const ADirectory: string): TArray<TToolbarItem>;
var
  Encoding: TEncoding;
  Ini: TMemIniFile;
  Page: TToolbarPage;
  Index: Integer;
  Suffix, Filename, Command, Icon: string;
  Item: TToolbarItem;
begin
  Result := nil;
  Encoding := TEncoding.GetEncoding(1251);
  try
    for Page := Low(TToolbarPage) to High(TToolbarPage) do
    begin
      Filename := TPath.Combine(ADirectory, BarFiles[Page]);
      if not TFile.Exists(Filename) then
        Continue;
      Ini := TMemIniFile.Create(Filename, Encoding);
      try
        for Index := 1 to Min(Ini.ReadInteger(BarSection, 'Buttoncount', 0), 1000) do
        begin
          Suffix := IntToStr(Index);
          Command := ExpandPath(Trim(Ini.ReadString(BarSection, 'cmd' + Suffix, '')), ADirectory);
          if Command = '' then
            Continue;
          Item := Default(TToolbarItem);
          Item.Page := Page;
          Item.Caption := Ini.ReadString(BarSection, 'menu' + Suffix, '');
          Item.Hint := Item.Caption;
          Item.Arguments := ExpandPath(Ini.ReadString(BarSection, 'param' + Suffix, ''), ADirectory);
          Item.Directory := ExpandPath(Ini.ReadString(BarSection, 'path' + Suffix, ''), ADirectory);
          if Ini.ReadBool(BarSection, 'iconic' + Suffix, False) then
            Item.WindowMode := twMinimized;
          Icon := ExpandPath(Ini.ReadString(BarSection, 'button' + Suffix, ''), ADirectory);
          if (Icon <> '') and not TPath.IsPathRooted(Icon) then
            Icon := TPath.Combine(ADirectory, Icon);
          Item.Icon := Icon;
          ReadBinding(Item, Command);
          if Item.Caption = '' then
            Item.Caption := ExtractFileName(Item.Target);
          Result := Result + [Item];
        end;
      finally
        Ini.Free;
      end;
    end;
  finally
    Encoding.Free;
  end;
end;

end.
