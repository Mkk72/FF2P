unit FF2P.Core.Archives;

interface

uses
  System.SysUtils,
  FF2P.Core.FilePorts,
  FF2P.Core.Operations,
  FF2P.Core.Signatures;

type
  TArchiveFormat = (afZip, afRar, af7z, afTar, afTgz, afIso);
  TArchiveOverwrite = (aoOverwrite, aoSkip, aoRename);
  TArchiveProgressHandler = reference to procedure(const APercent: Integer);

  TArchiveSettings = record
    SevenZipPath: string;
    ZipCompression: Integer;
    ZipUnicode: Boolean;
    SevenZipCompression: Integer;
    SevenZipThreads: Integer;
    SevenZipSolid: Boolean;
    SevenZipEncryptNames: Boolean;
  end;

  TArchivePackRequest = record
    ArchivePath: string;
    BaseDirectory: string;
    Items: TArray<string>;
    Format: TArchiveFormat;
    Compression: Integer;
    Recursive: Boolean;
    DeleteSources: Boolean;
    Password: string;
    VolumeSize: Integer;
    Sfx: Boolean;
    TgzSourceTar: string;
    TgzTarMemberName: string;
    VolumeLabel: string;
  end;

  TArchiveExtractRequest = record
    ArchivePath: string;
    Destination: string;
    Overwrite: TArchiveOverwrite;
    EachToOwnFolder: Boolean;
    Mask: string;
    Password: string;
  end;

  IArchiveEngine = interface
    function Pack(const ARequest: TArchivePackRequest): TOperationOutcome;
    function Extract(const ARequest: TArchiveExtractRequest): TOperationOutcome;
    function Test(const AArchivePath, APassword: string): TOperationOutcome;
    procedure SetProgressHandler(const AHandler: TArchiveProgressHandler);
  end;

function ArchiveFormatNames: TArray<string>;
function ArchiveFormatExtension(AFormat: TArchiveFormat): string;
function ArchiveFormatFromExtension(const AFileName: string): TArchiveFormat;
function ArchiveBaseName(const ANames: TArray<string>): string;
function DefaultArchivePath(const ADirectory: string; const ANames: TArray<string>;
  AFormat: TArchiveFormat): string;
function BuildPackRequest(const ABaseDirectory, AArchivePath: string;
  const AItems: TArray<string>; AFormat: TArchiveFormat; ACompression: Integer;
  ARecursive, ADeleteSources: Boolean; const APassword: string = '';
  AVolumeSize: Integer = 0; ASfx: Boolean = False): TArchivePackRequest;
function BuildExtractRequest(const AArchivePath, ADestination: string;
  AOverwrite: TArchiveOverwrite; AEachToOwnFolder: Boolean;
  const AMask: string = ''; const APassword: string = ''): TArchiveExtractRequest;
function IsArchiveFile(const AFileName: string): Boolean;
procedure RegisterArchiveExtension(const AExtension: string);
function DefaultArchiveSettings: TArchiveSettings;

implementation

const
  FormatNames: array[TArchiveFormat] of string = ('ZIP', 'RAR', '7ZIP', 'TAR', 'TGZ', 'ISO');
  FormatExtensions: array[TArchiveFormat] of string = ('zip', 'rar', '7z', 'tar', 'tgz', 'iso');
var
  ExtraArchiveExtensions: TArray<string>;

procedure RegisterArchiveExtension(const AExtension: string);
var
  Extension: string;
  Index: Integer;
begin
  Extension := LowerCase(AExtension.Trim);
  if Extension.StartsWith('.') then
    Delete(Extension, 1, 1);
  if Extension = '' then
    Exit;
  for Index := 0 to High(ExtraArchiveExtensions) do
    if SameText(ExtraArchiveExtensions[Index], Extension) then
      Exit;
  ExtraArchiveExtensions := ExtraArchiveExtensions + [Extension];
end;

function DefaultArchiveSettings: TArchiveSettings;
begin
  Result.SevenZipPath := 'Modules\Total7zip\64\7z.exe';
  Result.ZipCompression := 9;
  Result.ZipUnicode := True;
  Result.SevenZipCompression := 9;
  Result.SevenZipThreads := 0;
  Result.SevenZipSolid := True;
  Result.SevenZipEncryptNames := False;
end;

function ArchiveFormatNames: TArray<string>;
var
  Format: TArchiveFormat;
  Index: Integer;
begin
  SetLength(Result, Ord(High(TArchiveFormat)) + 1);
  Index := 0;
  for Format := Low(TArchiveFormat) to High(TArchiveFormat) do
  begin
    Result[Index] := FormatNames[Format];
    Inc(Index);
  end;
end;

function ArchiveFormatExtension(AFormat: TArchiveFormat): string;
begin
  Result := FormatExtensions[AFormat];
end;

function IsNonArchiveContainerExtension(const AExtension: string): Boolean;
const
  // ZIP-based documents/apps keep their own application association; they must not be
  // hijacked into the archive browser merely because ZIP is their container format.
  Extensions =
    '|.docx|.docm|.dotx|.dotm|.xlsx|.xlsm|.xltx|.xltm|.pptx|.pptm|.potx|.potm|' +
    '.ppsx|.ppsm|.odt|.ods|.odp|.odg|.ott|.ots|.otp|.jar|.war|.ear|.apk|.aab|' +
    '.xpi|.crx|.epub|.vsix|.vsdx|.vsdm|.xps|.oxps|.kmz|.nupkg|.appx|.msix|' +
    '.ipa|.whl|.egg|.sb3|.pages|.numbers|.key|';
begin
  Result := (AExtension <> '') and (Pos('|' + AExtension + '|', Extensions) > 0);
end;

function ArchiveFormatFromExtension(const AFileName: string): TArchiveFormat;
var
  Extension: string;
  Format: TArchiveFormat;
begin
  Extension := LowerCase(ExtractFileExt(AFileName));
  for Format := Low(TArchiveFormat) to High(TArchiveFormat) do
    if Extension = '.' + FormatExtensions[Format] then
      Exit(Format);
  Result := afZip;
end;

function IsArchiveFile(const AFileName: string): Boolean;
var
  Extension: string;
  Index: Integer;
  Signature: TFileSignature;
begin
  Extension := LowerCase(ExtractFileExt(AFileName));
  if IsNonArchiveContainerExtension(Extension) then
    Exit(False);
  // Content wins when the extension is absent, unknown, or simply wrong:
  // a .tplv ZIP is an archive, while a .zip file that is actually an image is not.
  if FileExists(AFileName) then
  begin
    Signature := DetectFileSignature(AFileName);
    if Signature.ContentClass = fccImage then
      Exit(False);
    if Signature.ContentClass = fccArchive then
      Exit(True);
  end;
  Result := (Extension = '.zip') or (Extension = '.rar') or (Extension = '.7z') or
    (Extension = '.tar') or (Extension = '.gz') or (Extension = '.tgz') or
    (Extension = '.bz2') or (Extension = '.xz') or (Extension = '.cab') or
    (Extension = '.iso');
  if Result then
    Exit;
  for Index := 0 to High(ExtraArchiveExtensions) do
    if Extension = '.' + ExtraArchiveExtensions[Index] then
    begin
      Result := True;
      Exit;
    end;
end;

function ArchiveBaseName(const ANames: TArray<string>): string;
begin
  if Length(ANames) = 0 then
    Exit('Archive');
  Result := ExtractFileName(ExcludeTrailingPathDelimiter(ANames[0]));
  if Result = '' then
    Result := 'Archive';
end;

function DefaultArchivePath(const ADirectory: string; const ANames: TArray<string>;
  AFormat: TArchiveFormat): string;
begin
  Result := IncludeTrailingPathDelimiter(ADirectory) + ArchiveBaseName(ANames) + '.' +
    ArchiveFormatExtension(AFormat);
end;

function BuildPackRequest(const ABaseDirectory, AArchivePath: string;
  const AItems: TArray<string>; AFormat: TArchiveFormat; ACompression: Integer;
  ARecursive, ADeleteSources: Boolean; const APassword: string;
  AVolumeSize: Integer; ASfx: Boolean): TArchivePackRequest;
begin
  Result := Default(TArchivePackRequest);
  Result.ArchivePath := AArchivePath;
  Result.BaseDirectory := ABaseDirectory;
  Result.VolumeLabel := 'FF2P';
  Result.Items := AItems;
  Result.Format := AFormat;
  Result.Compression := ACompression;
  Result.Recursive := ARecursive;
  Result.DeleteSources := ADeleteSources;
  Result.Password := APassword;
  Result.VolumeSize := AVolumeSize;
  Result.Sfx := ASfx;
end;

function BuildExtractRequest(const AArchivePath, ADestination: string;
  AOverwrite: TArchiveOverwrite; AEachToOwnFolder: Boolean;
  const AMask: string; const APassword: string): TArchiveExtractRequest;
begin
  Result := Default(TArchiveExtractRequest);
  Result.ArchivePath := AArchivePath;
  Result.Destination := ADestination;
  Result.Overwrite := AOverwrite;
  Result.EachToOwnFolder := AEachToOwnFolder;
  Result.Mask := AMask;
  Result.Password := APassword;
end;

end.
