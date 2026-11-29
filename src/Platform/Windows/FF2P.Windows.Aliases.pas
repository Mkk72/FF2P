unit FF2P.Windows.Aliases;

interface

uses
  FF2P.Core.FilePorts;

function ResolveWindowsAlias(const AText: string; const ATargets: IAliasTargets): string;

implementation

uses
  System.SysUtils,
  System.RegularExpressions,
  FF2P.Windows.Paths;

procedure ValidateComponents(const APath: string);
var
  Component: string;
begin
  for Component in APath.Split(['\']) do
    RequireLeafName(Component);
end;

function CheckedAliasTarget(const ATarget: string): string;
var
  Components: string;
begin
  Result := ATarget.Trim.Replace('/', '\');
  RequireLocalPath(LocalLocation(Result));
  if Result.StartsWith('\\') then
  begin
    Components := ExcludeTrailingPathDelimiter(Copy(Result, 3, MaxInt));
    if Pos('\', Components) = 0 then
      raise EArgumentException.Create('A UNC alias target requires a server and share');
    ValidateComponents(Components);
  end
  else if Length(Result) > 3 then
    ValidateComponents(ExcludeTrailingPathDelimiter(Copy(Result, 4, MaxInt)));
end;

function ResolveWindowsAlias(const AText: string; const ATargets: IAliasTargets): string;
var
  AliasText, Name, Target, Suffix: string;
  Separator: Integer;
begin
  if not AText.StartsWith('@') then
    Exit(AText);

  AliasText := AText.Replace('/', '\');
  Separator := Pos('\', AliasText);
  if Separator = 0 then
    Separator := Length(AliasText) + 1;
  Name := Copy(AliasText, 2, Separator - 2);
  if not TRegEx.IsMatch(Name, '\A[A-Za-z][A-Za-z0-9_-]*\z') then
    raise EArgumentException.Create('Invalid path alias: ' + Name);
  if not Assigned(ATargets) or not ATargets.TryTarget(Name, Target) then
    raise EArgumentException.Create('Unknown path alias: @' + Name);

  Result := CheckedAliasTarget(Target);
  Suffix := ExcludeTrailingPathDelimiter(Copy(AliasText, Separator + 1, MaxInt));
  if Suffix <> '' then
  begin
    ValidateComponents(Suffix);
    Result := IncludeTrailingPathDelimiter(Result) + Suffix;
  end;
end;

end.
