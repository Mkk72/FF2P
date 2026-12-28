unit FF2P.Windows.SystemInfo;

interface

uses
  System.SysUtils,
  FF2P.Core.SystemInfo;

type
  TWindowsSystemInfoSource = class(TInterfacedObject, ISystemInfoJsonSource)
  public
    function LoadJson: string;
  end;

function SystemInfoBridgePath: string;

implementation

uses
  System.Classes,
  System.IOUtils,
  Winapi.Windows;

const
  BridgeDllName = 'FF2PSystemInfo.dll';
  BridgeEntryPoint = 'ff2p_system_info_json';

type
  TSystemInfoJsonProc = function: PAnsiChar; stdcall;

var
  BridgeHandle: HMODULE = 0;
  BridgeProc: TSystemInfoJsonProc = nil;

function BridgeCandidates: TArray<string>;
var
  ExeDir, ArchSub: string;
begin
  ExeDir := ExtractFileDir(ParamStr(0));
  if SizeOf(Pointer) = 4 then
    ArchSub := 'x86'
  else
    ArchSub := 'x64';
  Result := [
    TPath.Combine(ExeDir, BridgeDllName),
    TPath.Combine(ExeDir, 'lib\' + ArchSub + '\' + BridgeDllName),
    TPath.Combine(ExeDir, 'lib\' + BridgeDllName),
    TPath.Combine(ExeDir, '..\lib\' + ArchSub + '\' + BridgeDllName),
    TPath.Combine(ExeDir, '..\lib\' + BridgeDllName),
    TPath.Combine(ExeDir, '..\..\lib\' + ArchSub + '\' + BridgeDllName),
    TPath.Combine(ExeDir, '..\..\lib\' + BridgeDllName),
    TPath.Combine(ExeDir, '..\..\..\lib\' + ArchSub + '\' + BridgeDllName),
    TPath.Combine(ExeDir, '..\..\..\lib\' + BridgeDllName)
  ];
end;

function SystemInfoBridgePath: string;
var
  Candidate: string;
begin
  Result := '';
  for Candidate in BridgeCandidates do
    if TFile.Exists(Candidate) then
      Exit(TPath.GetFullPath(Candidate));
end;

procedure EnsureBridgeLoaded;
var
  Path: string;
  Proc: Pointer;
  Candidate: string;
  Tried: TStringList;
begin
  if Assigned(BridgeProc) then
    Exit;
  Tried := TStringList.Create;
  try
    for Candidate in BridgeCandidates do
      if TFile.Exists(Candidate) then
      begin
        Path := TPath.GetFullPath(Candidate);
        BridgeHandle := LoadLibraryW(PWideChar(Path));
        if BridgeHandle <> 0 then
        begin
          Proc := GetProcAddress(BridgeHandle, BridgeEntryPoint);
          if Assigned(Proc) then
          begin
            BridgeProc := TSystemInfoJsonProc(Proc);
            Exit;
          end;
          FreeLibrary(BridgeHandle);
          BridgeHandle := 0;
        end;
        Tried.Add(Path);
      end;
    if Tried.Count = 0 then
      raise Exception.CreateFmt('System information library not found: %s', [BridgeDllName]);
    raise Exception.CreateFmt('Cannot load %s from: %s', [BridgeDllName, Tried.CommaText]);
  finally
    Tried.Free;
  end;
end;

function TWindowsSystemInfoSource.LoadJson: string;
var
  Text: PAnsiChar;
  Raw: AnsiString;
  Bytes: TBytes;
begin
  EnsureBridgeLoaded;
  Text := BridgeProc();
  if Text = nil then
    raise Exception.Create('System information library returned no data');
  Raw := AnsiString(Text);
  SetLength(Bytes, Length(Raw));
  if Length(Raw) > 0 then
    Move(Raw[1], Bytes[0], Length(Raw));
  Result := TEncoding.UTF8.GetString(Bytes);
end;

end.
