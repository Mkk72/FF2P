unit FF2P.Storage.NetworkConnectionsIni;

interface

uses
  System.SysUtils,
  FF2P.Presentation.NetworkConnections;

type
  TNetworkConnectionsIni = class(TInterfacedObject, IConnectionStorage)
  private
    FFileName: string;
    FLegacyFtpFileName: string;
  public
    constructor Create(const AFileName: string;
      const ALegacyFtpFileName: string = '');
    function Load: TArray<TConnectionRecord>;
    procedure Save(const ARecords: TArray<TConnectionRecord>);
  end;

implementation

uses
  System.Classes,
  System.IniFiles,
  System.IOUtils,
  System.NetEncoding,
  Winapi.Windows;

const
  CryptUiForbidden = $1;

type
  TDataBlob = record
    cbData: DWORD;
    pbData: PByte;
  end;

function CryptProtectData(const ADataIn: TDataBlob; ADescription: PWideChar;
  AEntropy: Pointer; AReserved: Pointer; APrompt: Pointer; AFlags: DWORD;
  var ADataOut: TDataBlob): BOOL; stdcall; external 'crypt32.dll'
  name 'CryptProtectData';
function CryptUnprotectData(const ADataIn: TDataBlob; ADescription: PPWideChar;
  AEntropy: Pointer; AReserved: Pointer; APrompt: Pointer; AFlags: DWORD;
  var ADataOut: TDataBlob): BOOL; stdcall; external 'crypt32.dll'
  name 'CryptUnprotectData';

function EncodeBytes(const AData: TBytes): string;
begin
  if Length(AData) = 0 then
    Exit('');
  Result := TNetEncoding.Base64.EncodeBytesToString(AData).Replace(#13, '').Replace(#10, '');
end;

function DecodeBytes(const AValue: string): TBytes;
begin
  Result := nil;
  if AValue = '' then
    Exit;
  try
    Result := TNetEncoding.Base64.DecodeStringToBytes(AValue);
  except
    Result := nil;
  end;
end;

function ProtectSecret(const AValue: string): string;
var
  Source, Target: TBytes;
  InBlob, OutBlob: TDataBlob;
  Raw: TBytes;
begin
  if AValue = '' then
    Exit('');
  Source := TEncoding.UTF8.GetBytes(AValue);
  SetLength(Raw, Length(Source));
  Move(Source[0], Raw[0], Length(Source));
  InBlob := Default(TDataBlob);
  InBlob.cbData := Length(Raw);
  InBlob.pbData := @Raw[0];
  OutBlob := Default(TDataBlob);
  if CryptProtectData(InBlob, nil, nil, nil, nil, CryptUiForbidden, OutBlob) then
  try
    SetLength(Target, OutBlob.cbData);
    if OutBlob.cbData > 0 then
      Move(OutBlob.pbData^, Target[0], OutBlob.cbData);
    Exit('dpapi:' + EncodeBytes(Target));
  finally
    LocalFree(OutBlob.pbData);
  end;
  Result := 'plain:' + EncodeBytes(Source);
end;

function UnprotectSecret(const AValue: string): string;
var
  InBlob, OutBlob: TDataBlob;
  Raw, Plain: TBytes;
  Decoded: string;
begin
  Result := '';
  if AValue = '' then
    Exit;
  if AValue.StartsWith('dpapi:') then
  begin
    Raw := DecodeBytes(Copy(AValue, 7, MaxInt));
    if Length(Raw) = 0 then
      Exit;
    InBlob := Default(TDataBlob);
    InBlob.cbData := Length(Raw);
    InBlob.pbData := @Raw[0];
    OutBlob := Default(TDataBlob);
    if not CryptUnprotectData(InBlob, nil, nil, nil, nil, CryptUiForbidden, OutBlob) then
      Exit;
    try
      SetLength(Plain, OutBlob.cbData);
      if OutBlob.cbData > 0 then
        Move(OutBlob.pbData^, Plain[0], OutBlob.cbData);
      Result := TEncoding.UTF8.GetString(Plain);
    finally
      LocalFree(OutBlob.pbData);
    end;
  end
  else if AValue.StartsWith('plain:') then
  begin
    Plain := DecodeBytes(Copy(AValue, 7, MaxInt));
    Result := TEncoding.UTF8.GetString(Plain);
  end
  else
    Result := AValue;
end;

constructor TNetworkConnectionsIni.Create(const AFileName: string;
  const ALegacyFtpFileName: string);
begin
  inherited Create;
  FFileName := AFileName;
  FLegacyFtpFileName := ALegacyFtpFileName;
end;

function TNetworkConnectionsIni.Load: TArray<TConnectionRecord>;
var
  Ini: TMemIniFile;
  Sections: TStringList;
  Section, KindText, Host: string;
  Rec: TConnectionRecord;
  HasFtp: Boolean;

  procedure AddRecord(const ARecord: TConnectionRecord);
  begin
    Result := Result + [ARecord];
  end;

begin
  Result := nil;
  HasFtp := False;
  if TFile.Exists(FFileName) then
  begin
    Ini := TMemIniFile.Create(FFileName);
    Sections := TStringList.Create;
    try
      Ini.ReadSections(Sections);
      for Section in Sections do
      begin
        KindText := LowerCase(Ini.ReadString(Section, 'Type', ''));
        Rec := Default(TConnectionRecord);
        if KindText = 'net' then
        begin
          Rec.Kind := nckNet;
          Rec.LocalName := Ini.ReadString(Section, 'LocalName', '').Trim;
          Rec.RemoteName := Ini.ReadString(Section, 'RemoteName', '').Trim;
          Rec.Name := Ini.ReadString(Section, 'Name', Rec.LocalName);
          Rec.UserName := Ini.ReadString(Section, 'User', '');
          Rec.Password := UnprotectSecret(Ini.ReadString(Section, 'Password', ''));
          Rec.Id := Ini.ReadString(Section, 'Id', '');
          if (Rec.LocalName <> '') and (Rec.RemoteName <> '') then
            AddRecord(Rec);
        end
        else if KindText = 'ftp' then
        begin
          Rec.Kind := nckFtp;
          Rec.Name := Ini.ReadString(Section, 'Name', '');
          Host := Ini.ReadString(Section, 'Host', '').Trim;
          Rec.RemoteName := Host;
          Rec.Protocol := Ini.ReadString(Section, 'Protocol', 'SFTP');
          Rec.HostKey := Ini.ReadString(Section, 'HostKey', '');
          Rec.SkipHostKeyCheck := Ini.ReadBool(Section, 'SkipHostKeyCheck', False);
          Rec.Port := Ini.ReadInteger(Section, 'Port', 0);
          Rec.UserName := Ini.ReadString(Section, 'User', '');
          Rec.Password := UnprotectSecret(Ini.ReadString(Section, 'Password', ''));
          Rec.RemotePath := Ini.ReadString(Section, 'RemotePath', '');
          Rec.LocalName := Ini.ReadString(Section, 'LocalName', '');
          Rec.Id := Ini.ReadString(Section, 'Id', '');
          if Host <> '' then
          begin
            AddRecord(Rec);
            HasFtp := True;
          end;
        end;
      end;
    finally
      Sections.Free;
      Ini.Free;
    end;
  end;
  if (not HasFtp) and (FLegacyFtpFileName <> '') and TFile.Exists(FLegacyFtpFileName) then
  begin
    Ini := TMemIniFile.Create(FLegacyFtpFileName);
    Sections := TStringList.Create;
    try
      Ini.ReadSections(Sections);
      for Section in Sections do
      begin
        Host := Ini.ReadString(Section, 'Host', '').Trim;
        if Host = '' then
          Continue;
        Rec := Default(TConnectionRecord);
        Rec.Kind := nckFtp;
        Rec.Protocol := Ini.ReadString(Section, 'Protocol', 'SFTP');
        Rec.RemoteName := Host;
        Rec.Port := Ini.ReadInteger(Section, 'Port', 0);
        Rec.UserName := Ini.ReadString(Section, 'User', '');
        Rec.RemotePath := Ini.ReadString(Section, 'Remote', '');
        Rec.Name := Rec.Protocol + ' ' + Host;
        AddRecord(Rec);
      end;
    finally
      Sections.Free;
      Ini.Free;
    end;
  end;
end;

procedure TNetworkConnectionsIni.Save(const ARecords: TArray<TConnectionRecord>);
var
  Ini: TMemIniFile;
  Sections: TStringList;
  Section: string;
  Index: Integer;
begin
  if FFileName = '' then
    Exit;
  TDirectory.CreateDirectory(ExtractFileDir(FFileName));
  Ini := TMemIniFile.Create(FFileName);
  Sections := TStringList.Create;
  try
    Ini.ReadSections(Sections);
    for Section in Sections do
      Ini.EraseSection(Section);
    for Index := 0 to High(ARecords) do
    begin
      Section := 'Connection' + IntToStr(Index + 1);
      Ini.WriteString(Section, 'Id', ARecords[Index].Id);
      if ARecords[Index].Kind = nckNet then
      begin
        Ini.WriteString(Section, 'Type', 'Net');
        Ini.WriteString(Section, 'Name', ARecords[Index].Name);
        Ini.WriteString(Section, 'LocalName', ARecords[Index].LocalName);
        Ini.WriteString(Section, 'RemoteName', ARecords[Index].RemoteName);
      end
      else
      begin
        Ini.WriteString(Section, 'Type', 'FTP');
        Ini.WriteString(Section, 'Name', ARecords[Index].Name);
        Ini.WriteString(Section, 'Protocol', ARecords[Index].Protocol);
        Ini.WriteString(Section, 'HostKey', ARecords[Index].HostKey);
        Ini.WriteBool(Section, 'SkipHostKeyCheck', ARecords[Index].SkipHostKeyCheck);
        Ini.WriteString(Section, 'Host', ARecords[Index].RemoteName);
        Ini.WriteInteger(Section, 'Port', ARecords[Index].Port);
        Ini.WriteString(Section, 'RemotePath', ARecords[Index].RemotePath);
        Ini.WriteString(Section, 'LocalName', ARecords[Index].LocalName);
      end;
      Ini.WriteString(Section, 'User', ARecords[Index].UserName);
      Ini.WriteString(Section, 'Password', ProtectSecret(ARecords[Index].Password));
    end;
    Ini.UpdateFile;
  finally
    Sections.Free;
    Ini.Free;
  end;
end;

end.
