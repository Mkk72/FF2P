unit FF2P.Core.SystemInfo;

interface

uses
  System.Classes,
  System.SysUtils;

type
  TSystemInfoField = record
    Name: string;
    Value: string;
  end;

  TSystemInfoSection = record
    Title: string;
    Fields: TArray<TSystemInfoField>;
  end;

  TSystemInfoReport = record
    GeneratedAt: TDateTime;
    ComputerName: string;
    Sections: TArray<TSystemInfoSection>;
  end;

  TSystemInfoText = reference to function(const AKey, AFallback: string): string;

  ISystemInfoJsonSource = interface
    ['{B94A0C8D-BB47-4D84-9D0B-8E4E5D98A6F2}']
    function LoadJson: string;
  end;

function SystemInfoText(const AText: TSystemInfoText; const AKey, AFallback: string): string;
function FormatSystemInfoText(const AReport: TSystemInfoReport;
  const AText: TSystemInfoText = nil): string;
function FormatSystemInfoMarkdown(const AReport: TSystemInfoReport;
  const AText: TSystemInfoText = nil): string;
function SystemInfoMarkdownFileName(const AReport: TSystemInfoReport): string;

implementation

function SystemInfoText(const AText: TSystemInfoText; const AKey, AFallback: string): string;
begin
  if Assigned(AText) then
    Result := AText(AKey, AFallback)
  else
    Result := AFallback;
  if Result = '' then
    Result := AFallback;
end;

function SanitizeLine(const AValue: string): string;
begin
  Result := AValue.Replace(#13#10, ' ').Replace(#10, ' ').Replace(#13, ' ');
  Result := Result.Trim;
end;

function EscapeMarkdownInline(const AValue: string): string;
var
  C: Char;
begin
  Result := '';
  for C in SanitizeLine(AValue) do
  begin
    if C = #0 then
      Continue;
    if C = '\' then
      Result := Result + '\\'
    else if C = '*' then
      Result := Result + '\*'
    else if C = '_' then
      Result := Result + '\_'
    else if C = '`' then
      Result := Result + '\`'
    else if C = '[' then
      Result := Result + '\['
    else if C = ']' then
      Result := Result + '\]'
    else if C = '<' then
      Result := Result + '\<'
    else if C = '>' then
      Result := Result + '\>'
    else
      Result := Result + C;
  end;
end;

function FormatSystemInfoText(const AReport: TSystemInfoReport;
  const AText: TSystemInfoText): string;
var
  Lines: TStringList;
  Section: TSystemInfoSection;
  Field: TSystemInfoField;
  Title, Generated: string;
  Head: string;
begin
  Lines := TStringList.Create;
  try
    Title := SystemInfoText(AText, 'sysinfo.title', 'System information');
    if AReport.ComputerName <> '' then
      Head := Title + ' ' + #$2014 + ' ' + AReport.ComputerName
    else
      Head := Title;
    Lines.Add(Head);
    Generated := SystemInfoText(AText, 'sysinfo.generated', 'Generated');
    Lines.Add(Generated + ': ' + FormatDateTime('dd.mm.yyyy hh:nn', AReport.GeneratedAt));
    for Section in AReport.Sections do
    begin
      Lines.Add('');
      Lines.Add(UpperCase(Section.Title));
      for Field in Section.Fields do
      begin
        if SanitizeLine(Field.Value) = '' then
          Continue;
        Lines.Add('  ' + Field.Name + ': ' + SanitizeLine(Field.Value));
      end;
    end;
    Result := Lines.Text;
  finally
    Lines.Free;
  end;
end;

function FormatSystemInfoMarkdown(const AReport: TSystemInfoReport;
  const AText: TSystemInfoText): string;
var
  Lines: TStringList;
  Section: TSystemInfoSection;
  Field: TSystemInfoField;
  Title, Generated: string;
  Head: string;
  Part: string;
begin
  Lines := TStringList.Create;
  try
    Title := SystemInfoText(AText, 'sysinfo.title', 'System information');
    if AReport.ComputerName <> '' then
      Title := Title + ' ' + #$2014 + ' ' + AReport.ComputerName;
    Lines.Add('# ' + EscapeMarkdownInline(Title));
    Lines.Add('');
    Generated := SystemInfoText(AText, 'sysinfo.generated', 'Generated');
    Lines.Add('_' + EscapeMarkdownInline(Generated) + ': ' +
      FormatDateTime('dd.mm.yyyy hh:nn', AReport.GeneratedAt) + '_');
    for Section in AReport.Sections do
    begin
      Lines.Add('');
      Lines.Add('## ' + EscapeMarkdownInline(Section.Title));
      for Field in Section.Fields do
      begin
        if SanitizeLine(Field.Value) = '' then
          Continue;
        Head := '- **' + EscapeMarkdownInline(Field.Name) + ':** ';
        Part := EscapeMarkdownInline(Field.Value);
        Lines.Add(Head + Part);
      end;
    end;
    Result := Lines.Text;
  finally
    Lines.Free;
  end;
end;

function SystemInfoMarkdownFileName(const AReport: TSystemInfoReport): string;
begin
  Result := 'system-info-' + FormatDateTime('yyyymmdd-hhnnss', AReport.GeneratedAt) + '.md';
end;

end.
