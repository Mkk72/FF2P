unit FF2P.Storage.TextFile;

interface

uses
  System.SysUtils,
  FF2P.Presentation.TextEditor;

type
  TTextFileStore = class(TInterfacedObject, ITextFileStore)
  public
    function Size(const AFileName: string): Int64;
    function Read(const AFileName: string): TBytes;
    procedure Write(const AFileName: string; const ABytes: TBytes);
    function Stamp(const AFileName: string): string;
  end;

function LoadEditorDisplay(const AFileName: string): TEditorDisplay;
procedure SaveEditorDisplay(const AFileName: string; const ADisplay: TEditorDisplay);

implementation

uses
  System.Classes,
  System.IOUtils,
  System.IniFiles;

const
  EditorSection = 'Editor';

function TTextFileStore.Size(const AFileName: string): Int64;
begin
  Result := TFile.GetSize(AFileName);
end;

function TTextFileStore.Read(const AFileName: string): TBytes;
var
  Stream: TFileStream;
begin
  Stream := TFileStream.Create(AFileName, fmOpenRead or fmShareDenyNone);
  try
    SetLength(Result, Stream.Size);
    if Length(Result) > 0 then
      Stream.ReadBuffer(Result[0], Length(Result));
  finally
    Stream.Free;
  end;
end;

{ Writes into the existing file: its permissions, attributes and links stay. }
procedure TTextFileStore.Write(const AFileName: string; const ABytes: TBytes);
var
  Stream: TFileStream;
begin
  Stream := TFileStream.Create(AFileName, fmOpenReadWrite or fmShareDenyWrite);
  try
    if Length(ABytes) > 0 then
      Stream.WriteBuffer(ABytes[0], Length(ABytes));
    Stream.Size := Length(ABytes);
  finally
    Stream.Free;
  end;
end;

function TTextFileStore.Stamp(const AFileName: string): string;
begin
  Result := Format('%d|%s', [TFile.GetSize(AFileName),
    FormatDateTime('yyyymmddhhnnsszzz', TFile.GetLastWriteTimeUtc(AFileName))]);
end;

function LoadEditorDisplay(const AFileName: string): TEditorDisplay;
var
  Ini: TMemIniFile;
begin
  Result := DefaultEditorDisplay;
  if not TFile.Exists(AFileName) then
    Exit;
  Ini := TMemIniFile.Create(AFileName, TEncoding.UTF8);
  try
    Result.FontName := Ini.ReadString(EditorSection, 'FontName', Result.FontName);
    Result.FontSize := Ini.ReadInteger(EditorSection, 'FontSize', Result.FontSize);
    Result.WordWrap := Ini.ReadBool(EditorSection, 'WordWrap', Result.WordWrap);
  finally
    Ini.Free;
  end;
  Result := ValidEditorDisplay(Result);
end;

procedure SaveEditorDisplay(const AFileName: string; const ADisplay: TEditorDisplay);
var
  Ini: TMemIniFile;
begin
  Ini := TMemIniFile.Create(AFileName, TEncoding.UTF8);
  try
    Ini.WriteString(EditorSection, 'FontName', ADisplay.FontName);
    Ini.WriteInteger(EditorSection, 'FontSize', ADisplay.FontSize);
    Ini.WriteBool(EditorSection, 'WordWrap', ADisplay.WordWrap);
    Ini.UpdateFile;
  finally
    Ini.Free;
  end;
end;

end.
