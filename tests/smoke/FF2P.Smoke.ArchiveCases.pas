unit FF2P.Smoke.ArchiveCases;

interface

procedure RunArchiveSmoke;

implementation

uses
  System.SysUtils,
  System.IOUtils,
  System.Generics.Collections,
  FF2P.Core.FilePorts,
  FF2P.Core.Operations,
  FF2P.Core.Archives,
  FF2P.Core.ArchiveFileSystem;

type
  TFakeArchiveCatalog = class(TInterfacedObject, IArchiveCatalog)
  private
    FEntries: TDictionary<string, TArray<TArchiveEntry>>;
    FMaterialized: TDictionary<string, string>;
  public
    constructor Create;
    destructor Destroy; override;
    procedure AddArchive(const AArchivePath: string; const AEntries: array of string);
    procedure AddMaterialized(const AArchivePath, AEntry, ALocalPath: string);
    function ListEntries(const AArchivePath: string;
      out AEntries: TArray<TArchiveEntry>): TOperationOutcome;
    function Materialize(const AArchivePath, AInternalPath: string;
      AWholeArchive: Boolean; out ALocalPath: string): TOperationOutcome;
  end;

var
  CheckCount: Integer = 0;

procedure Check(ACondition: Boolean; const AMessage: string);
begin
  Inc(CheckCount);
  if not ACondition then
    raise Exception.Create('FAIL: ' + AMessage);
  Writeln('PASS: ', AMessage);
end;

constructor TFakeArchiveCatalog.Create;
begin
  inherited Create;
  FEntries := TDictionary<string, TArray<TArchiveEntry>>.Create;
  FMaterialized := TDictionary<string, string>.Create;
end;

destructor TFakeArchiveCatalog.Destroy;
begin
  FEntries.Free;
  FMaterialized.Free;
  inherited;
end;

procedure TFakeArchiveCatalog.AddArchive(const AArchivePath: string;
  const AEntries: array of string);
var
  Entries: TArray<TArchiveEntry>;
  Index: Integer;
begin
  SetLength(Entries, Length(AEntries));
  for Index := 0 to High(AEntries) do
  begin
    Entries[Index] := Default(TArchiveEntry);
    Entries[Index].Path := AEntries[Index];
    Entries[Index].SizeBytes := 1;
  end;
  FEntries.AddOrSetValue(AArchivePath, Entries);
end;

procedure TFakeArchiveCatalog.AddMaterialized(const AArchivePath, AEntry,
  ALocalPath: string);
begin
  FMaterialized.AddOrSetValue(AArchivePath + '|' +
    NormalizeArchiveInternalPath(AEntry), ALocalPath);
end;

function TFakeArchiveCatalog.ListEntries(const AArchivePath: string;
  out AEntries: TArray<TArchiveEntry>): TOperationOutcome;
begin
  if not FEntries.TryGetValue(AArchivePath, AEntries) then
    Exit(TOperationOutcome.Create(osFailed, 'Archive not found in fake catalog'));
  Result := TOperationOutcome.Create(osSucceeded);
end;

function TFakeArchiveCatalog.Materialize(const AArchivePath, AInternalPath: string;
  AWholeArchive: Boolean; out ALocalPath: string): TOperationOutcome;
begin
  ALocalPath := '';
  if (not AWholeArchive) and FMaterialized.TryGetValue(AArchivePath + '|' +
    NormalizeArchiveInternalPath(AInternalPath), ALocalPath) and
    TFile.Exists(ALocalPath) then
    Exit(TOperationOutcome.Create(osSucceeded));
  ALocalPath := '';
  Result := TOperationOutcome.Create(osFailed, 'Not materialized');
end;

procedure RunArchiveSmoke;
var
  Root, OuterZip, InnerTar, Nested7z: string;
  Catalog: TFakeArchiveCatalog;
  CurrentArchive, Remaining, InternalPrefix: string;
  Location: TArchiveLocation;
  Names: TArray<string>;
  ArchiveFormat: TArchiveFormat;
begin
  CheckCount := 0;
  Names := ArchiveFormatNames;
  Check((Length(Names) = 6) and (Names[0] = 'ZIP') and (Names[1] = 'RAR') and
    (Names[2] = '7ZIP') and (Names[3] = 'TAR') and (Names[4] = 'TGZ') and (Names[5] = 'ISO'),
    'archive format names map to TArchiveFormat in enum order');
  Check((ArchiveFormatExtension(afZip) = 'zip') and
    (ArchiveFormatExtension(afRar) = 'rar') and
    (ArchiveFormatExtension(af7z) = '7z') and
    (ArchiveFormatExtension(afTar) = 'tar') and
    (ArchiveFormatExtension(afTgz) = 'tgz'),
    'archive format extensions match their TArchiveFormat values');
  Check((ArchiveFormatFromExtension('a.tar') = afTar) and
    (ArchiveFormatFromExtension('a.7z') = af7z) and
    (ArchiveFormatFromExtension('A.TGZ') = afTgz) and
    (ArchiveFormatFromExtension('a.zip') = afZip) and
    (ArchiveFormatFromExtension('a.rar') = afRar),
    'archive formats are recognized from extensions without swapping TAR and 7ZIP');
  for ArchiveFormat := Low(TArchiveFormat) to High(TArchiveFormat) do
    Check(ArchiveFormatFromExtension('sample.' + ArchiveFormatExtension(ArchiveFormat)) = ArchiveFormat,
      'format round-trips through extension: ' + ArchiveFormatExtension(ArchiveFormat));
  Check((DefaultArchivePath('C:\out', ['file.txt'], afTar) = 'C:\out\file.txt.tar') and
    (DefaultArchivePath('C:\out', ['file.txt'], af7z) = 'C:\out\file.txt.7z'),
    'default archive paths use the correct TAR and 7ZIP extensions');

  Root := TPath.Combine(TPath.GetTempPath(), 'FF2P\ArchiveCoreTests');
  if TDirectory.Exists(Root) then
    TDirectory.Delete(Root, True);
  TDirectory.CreateDirectory(Root);
  OuterZip := TPath.Combine(Root, 'outer.zip');
  InnerTar := TPath.Combine(Root, 'cache', 'inner.tar');
  Nested7z := TPath.Combine(Root, 'cache', 'sub', 'nested.7z');
  TDirectory.CreateDirectory(TPath.Combine(Root, 'cache\sub'));
  TFile.WriteAllText(OuterZip, 'outer');
  TFile.WriteAllText(InnerTar, 'inner');
  TFile.WriteAllText(Nested7z, 'nested');
  try
    Check(ParseArchiveLocation(OuterZip + '\dir\inner.tar\docs\readme.txt', Location) and
      (Location.ArchivePath = OuterZip) and
      (Location.InternalPath = 'dir\inner.tar\docs\readme.txt') and Location.IsArchive,
      'archive location parsing splits the outer archive from the nested internal path');
    Check(IsArchiveFileLocation(OuterZip + '\dir\inner.tar'),
      'a nested archive path is recognized as an archive location');

    Catalog := TFakeArchiveCatalog.Create;
    try
      Catalog.AddArchive(OuterZip, ['root.txt', 'dir\inner.tar']);
      Catalog.AddArchive(InnerTar, ['docs\readme.txt', 'sub\nested.7z']);
      Catalog.AddArchive(Nested7z, ['deep.txt']);
      Catalog.AddMaterialized(OuterZip, 'dir\inner.tar', InnerTar);
      Catalog.AddMaterialized(InnerTar, 'sub\nested.7z', Nested7z);

      Check(ResolveArchiveLocation(Catalog, OuterZip + '\root.txt',
        CurrentArchive, Remaining, InternalPrefix) and
        (CurrentArchive = OuterZip) and (Remaining = 'root.txt') and
        (InternalPrefix = ''),
        'a plain file inside an archive resolves to the outer archive');
      Check(ResolveArchiveLocation(Catalog, OuterZip + '\dir',
        CurrentArchive, Remaining, InternalPrefix) and
        (CurrentArchive = OuterZip) and (Remaining = 'dir') and
        (InternalPrefix = ''),
        'a plain directory inside an archive resolves to the outer archive');
      Check(ResolveArchiveLocation(Catalog, OuterZip + '\dir\inner.tar\docs',
        CurrentArchive, Remaining, InternalPrefix) and
        (CurrentArchive = InnerTar) and (Remaining = 'docs') and
        (InternalPrefix = 'dir\inner.tar\'),
        'a nested archive inside a subdirectory resolves to its materialized archive');
      Check(ResolveArchiveLocation(Catalog, OuterZip + '\dir\inner.tar\sub\nested.7z\deep.txt',
        CurrentArchive, Remaining, InternalPrefix) and
        (CurrentArchive = Nested7z) and (Remaining = 'deep.txt') and
        (InternalPrefix = 'dir\inner.tar\sub\nested.7z\'),
        'multiple nested archives with folders and a 7z payload resolve through all levels');
      Check(ResolveArchiveLocation(Catalog, OuterZip + '\dir\inner.tar\sub\nested.7z',
        CurrentArchive, Remaining, InternalPrefix) and
        (CurrentArchive = Nested7z) and (Remaining = '') and
        (InternalPrefix = 'dir\inner.tar\sub\nested.7z\'),
        'a path ending at the deepest nested archive resolves to that archive root');
      Check(ResolveArchiveLocation(Catalog, OuterZip + '\dir\missing.tar\file.txt',
        CurrentArchive, Remaining, InternalPrefix) and
        (CurrentArchive = OuterZip) and (Remaining = 'dir\missing.tar\file.txt') and
        (InternalPrefix = ''),
        'a missing nested archive does not steal the path from the outer archive');
      Check(BuildArchiveLocationPath(OuterZip, 'dir\inner.tar\sub') =
        OuterZip + '\dir\inner.tar\sub',
        'archive location paths preserve nested structure and separators');
      Check(NormalizeArchiveInternalPath('/dir//inner.tar/./docs/') = 'dir\inner.tar\docs',
        'archive internal paths normalize separators and empty segments');
    finally
      Catalog.Free;
    end;

    Check(IsArchiveFile('x.tar') and IsArchiveFile('x.7z') and
      not IsArchiveFile('x.txt'),
      'tar and 7z files are recognized as archives');
  finally
    if TDirectory.Exists(Root) then
      TDirectory.Delete(Root, True);
  end;
  Writeln(Format('Archive Core Tests Found: %d; Passed: %d', [CheckCount, CheckCount]));
end;

end.
