unit FF2P.Windows.FileDrag;

interface

uses
  System.SysUtils,
  Winapi.Windows,
  Winapi.ActiveX;

type
  TWindowsFileDragEffect = (wdeNone, wdeCopy, wdeMove, wdeLink);
  TWindowsFileDragEffects = set of TWindowsFileDragEffect;

{ Builds the CF_HDROP payload: a DROPFILES header followed by a widestring
  path list terminated by two zero characters. }
function BuildDropFilesPayload(const APaths: TArray<string>): TBytes;

{ Creates the OLE data object that exposes the paths as CF_HDROP. Kept
  separate so the offered formats can be checked without a mouse gesture. }
function CreateWindowsFileDragData(const APaths: TArray<string>;
  APreferred: TWindowsFileDragEffect): IDataObject;

{ Runs the system OLE drag loop with CF_HDROP so other Windows programs can
  accept dropped files. APreferred is reported through CFSTR_PREFERREDDROPEFFECT;
  AAllowed limits the effects a drop target may report. }
function ExecuteWindowsFileDrag(AOwner: HWND; const APaths: TArray<string>;
  const AAllowed: TWindowsFileDragEffects; APreferred: TWindowsFileDragEffect;
  out AEffect: TWindowsFileDragEffect): Boolean;

implementation

uses
  Winapi.ShellAPI;

const
  PreferredDropEffectFormat = 'Preferred DropEffect';
  PerformedDropEffectFormat = 'Performed DropEffect';

type
  TFileDropFilesHeader = record
    pFiles: DWORD;
    pt: TPoint;
    fNC: BOOL;
    fWide: BOOL;
  end;
  PFileDropFilesHeader = ^TFileDropFilesHeader;

  TFileDragFormatEnumerator = class(TInterfacedObject, IEnumFormatEtc)
  private
    FFormats: TArray<TFormatEtc>;
    FIndex: Integer;
  public
    constructor Create(const AFormats: TArray<TFormatEtc>);
    function Next(celt: Longint; out elt; pceltFetched: PLongint): HResult; stdcall;
    function Skip(celt: Longint): HResult; stdcall;
    function Reset: HResult; stdcall;
    function Clone(out Enum: IEnumFormatEtc): HResult; stdcall;
  end;

  TFileDragDataSource = class(TInterfacedObject, IDataObject)
  private
    FPaths: TArray<string>;
    FPreferredEffect: DWORD;
    FPerformedEffect: DWORD;
    FPreferredFormat: UINT;
    FPerformedFormat: UINT;
    FFormats: TArray<TFormatEtc>;
    function MediumFor(const AFormatEtc: TFormatEtc; out AMedium: TStgMedium): HRESULT;

    function GetData(const FormatEtcIn: TFormatEtc; out Medium: TStgMedium): HRESULT; stdcall;
    function GetDataHere(const FormatEtc: TFormatEtc; out Medium: TStgMedium): HRESULT; stdcall;
    function QueryGetData(const FormatEtc: TFormatEtc): HRESULT; stdcall;
    function GetCanonicalFormatEtc(const FormatEtc: TFormatEtc;
      out FormatEtcout: TFormatEtc): HRESULT; stdcall;
    function SetData(const FormatEtc: TFormatEtc; var Medium: TStgMedium;
      fRelease: BOOL): HRESULT; stdcall;
    function EnumFormatEtc(dwDirection: Longint;
      out EnumFormatEtc: IEnumFormatEtc): HRESULT; stdcall;
    function DAdvise(const FormatEtc: TFormatEtc; advf: Longint;
      const advsink: IAdviseSink; out dwConnection: Longint): HRESULT; stdcall;
    function DUnadvise(dwConnection: Longint): HRESULT; stdcall;
    function EnumDAdvise(out EnumAdvise: IEnumStatData): HRESULT; stdcall;
  public
    constructor Create(const APaths: TArray<string>; APreferred: DWORD);
  end;

function EffectToDword(AEffect: TWindowsFileDragEffect): DWORD;
const
  Values: array[TWindowsFileDragEffect] of DWORD = (DROPEFFECT_NONE,
    DROPEFFECT_COPY, DROPEFFECT_MOVE, DROPEFFECT_LINK);
begin
  Result := Values[AEffect];
end;

function DwordToEffect(AValue: DWORD): TWindowsFileDragEffect;
begin
  if (AValue and DROPEFFECT_MOVE) <> 0 then
    Result := wdeMove
  else if (AValue and DROPEFFECT_LINK) <> 0 then
    Result := wdeLink
  else if (AValue and DROPEFFECT_COPY) <> 0 then
    Result := wdeCopy
  else
    Result := wdeNone;
end;

function MakeFormatEtc(ACfFormat: UINT; ATymed: DWORD): TFormatEtc;
begin
  Result.cfFormat := Word(ACfFormat);
  Result.ptd := nil;
  Result.dwAspect := DVASPECT_CONTENT;
  Result.lindex := -1;
  Result.Tymed := ATymed;
end;

function BuildDropFilesPayload(const APaths: TArray<string>): TBytes;
var
  Total, Offset, Index, PathLength: Integer;
  Path: string;
  Header: PFileDropFilesHeader;
begin
  Total := SizeOf(TFileDropFilesHeader);
  for Path in APaths do
    Inc(Total, (Length(Path) + 1) * SizeOf(WideChar));
  Inc(Total, SizeOf(WideChar));

  SetLength(Result, Total);
  FillChar(Result[0], Total, 0);
  Header := PFileDropFilesHeader(@Result[0]);
  Header^.pFiles := SizeOf(TFileDropFilesHeader);
  Header^.pt.X := 0;
  Header^.pt.Y := 0;
  Header^.fNC := False;
  Header^.fWide := True;

  Offset := SizeOf(TFileDropFilesHeader);
  for Index := 0 to High(APaths) do
  begin
    Path := APaths[Index];
    PathLength := Length(Path);
    if PathLength > 0 then
      Move(PWideChar(Path)^, Result[Offset], PathLength * SizeOf(WideChar));
    Inc(Offset, (PathLength + 1) * SizeOf(WideChar));
  end;
end;

function AllocGlobalBytes(const ABytes: TBytes): HGLOBAL;
var
  P: Pointer;
begin
  Result := GlobalAlloc(GMEM_MOVEABLE or GMEM_ZEROINIT, Length(ABytes));
  if Result = 0 then
    Exit;
  if Length(ABytes) = 0 then
    Exit;
  P := GlobalLock(Result);
  if P = nil then
  begin
    GlobalFree(Result);
    Result := 0;
    Exit;
  end;
  try
    Move(ABytes[0], P^, Length(ABytes));
  finally
    GlobalUnlock(Result);
  end;
end;

function AllocGlobalDword(AValue: DWORD): HGLOBAL;
var
  P: Pointer;
begin
  Result := GlobalAlloc(GMEM_MOVEABLE or GMEM_ZEROINIT, SizeOf(DWORD));
  if Result = 0 then
    Exit;
  P := GlobalLock(Result);
  if P = nil then
  begin
    GlobalFree(Result);
    Result := 0;
    Exit;
  end;
  try
    PDWORD(P)^ := AValue;
  finally
    GlobalUnlock(Result);
  end;
end;

{ TFileDragFormatEnumerator }

constructor TFileDragFormatEnumerator.Create(const AFormats: TArray<TFormatEtc>);
begin
  inherited Create;
  FFormats := System.Copy(AFormats);
  FIndex := 0;
end;

function TFileDragFormatEnumerator.Next(celt: Longint; out elt;
  pceltFetched: PLongint): HResult;
var
  Count: Longint;
  Dest: PByte;
begin
  Count := 0;
  Dest := PByte(@elt);
  while (Count < celt) and (FIndex < Length(FFormats)) do
  begin
    Move(FFormats[FIndex], Dest^, SizeOf(TFormatEtc));
    Inc(Dest, SizeOf(TFormatEtc));
    Inc(FIndex);
    Inc(Count);
  end;
  if pceltFetched <> nil then
    pceltFetched^ := Count;
  if Count = celt then
    Result := S_OK
  else
    Result := S_FALSE;
end;

function TFileDragFormatEnumerator.Skip(celt: Longint): HResult;
var
  Remaining: Integer;
begin
  Remaining := Length(FFormats) - FIndex;
  if celt > Remaining then
    FIndex := Length(FFormats)
  else if celt > 0 then
    Inc(FIndex, celt);
  if celt <= Remaining then
    Result := S_OK
  else
    Result := S_FALSE;
end;

function TFileDragFormatEnumerator.Reset: HResult;
begin
  FIndex := 0;
  Result := S_OK;
end;

function TFileDragFormatEnumerator.Clone(out Enum: IEnumFormatEtc): HResult;
var
  Copy_: TFileDragFormatEnumerator;
begin
  Copy_ := TFileDragFormatEnumerator.Create(FFormats);
  Copy_.FIndex := FIndex;
  Enum := Copy_;
  Result := S_OK;
end;

{ TFileDragDataSource }

constructor TFileDragDataSource.Create(const APaths: TArray<string>;
  APreferred: DWORD);
begin
  inherited Create;
  FPaths := System.Copy(APaths);
  FPreferredEffect := APreferred;
  FPreferredFormat := RegisterClipboardFormat(PreferredDropEffectFormat);
  FPerformedFormat := RegisterClipboardFormat(PerformedDropEffectFormat);
  SetLength(FFormats, 2);
  FFormats[0] := MakeFormatEtc(CF_HDROP, TYMED_HGLOBAL);
  FFormats[1] := MakeFormatEtc(FPreferredFormat, TYMED_HGLOBAL);
end;

function TFileDragDataSource.MediumFor(const AFormatEtc: TFormatEtc;
  out AMedium: TStgMedium): HRESULT;
begin
  FillChar(AMedium, SizeOf(AMedium), 0);
  Result := DV_E_FORMATETC;
  if AFormatEtc.cfFormat = CF_HDROP then
  begin
    AMedium.Tymed := TYMED_HGLOBAL;
    AMedium.HGLOBAL := AllocGlobalBytes(BuildDropFilesPayload(FPaths));
    if AMedium.HGLOBAL = 0 then
      Result := E_OUTOFMEMORY
    else
      Result := S_OK;
  end
  else if AFormatEtc.cfFormat = FPreferredFormat then
  begin
    AMedium.Tymed := TYMED_HGLOBAL;
    AMedium.HGLOBAL := AllocGlobalDword(FPreferredEffect);
    if AMedium.HGLOBAL = 0 then
      Result := E_OUTOFMEMORY
    else
      Result := S_OK;
  end;
end;

function TFileDragDataSource.GetData(const FormatEtcIn: TFormatEtc;
  out Medium: TStgMedium): HRESULT;
begin
  FillChar(Medium, SizeOf(Medium), 0);
  Result := QueryGetData(FormatEtcIn);
  if Result <> S_OK then
    Exit;
  Result := MediumFor(FormatEtcIn, Medium);
end;

function TFileDragDataSource.GetDataHere(const FormatEtc: TFormatEtc;
  out Medium: TStgMedium): HRESULT;
begin
  FillChar(Medium, SizeOf(Medium), 0);
  Result := E_NOTIMPL;
end;

function TFileDragDataSource.QueryGetData(const FormatEtc: TFormatEtc): HRESULT;
begin
  if FormatEtc.dwAspect <> DVASPECT_CONTENT then
    Exit(DV_E_DVASPECT);
  if (FormatEtc.lindex <> -1) and (FormatEtc.lindex <> 0) then
    Exit(DV_E_LINDEX);
  if (FormatEtc.cfFormat <> CF_HDROP) and
    ((FPreferredFormat = 0) or (FormatEtc.cfFormat <> Word(FPreferredFormat))) then
    Exit(DV_E_FORMATETC);
  if (FormatEtc.Tymed and TYMED_HGLOBAL) = 0 then
    Exit(DV_E_TYMED);
  Result := S_OK;
end;

function TFileDragDataSource.GetCanonicalFormatEtc(const FormatEtc: TFormatEtc;
  out FormatEtcout: TFormatEtc): HRESULT;
begin
  FormatEtcout := FormatEtc;
  FormatEtcout.ptd := nil;
  Result := DATA_S_SAMEFORMATETC;
end;

function TFileDragDataSource.SetData(const FormatEtc: TFormatEtc;
  var Medium: TStgMedium; fRelease: BOOL): HRESULT;
var
  P: Pointer;
  Value: DWORD;
  Release: Boolean;
begin
  Result := E_NOTIMPL;
  Release := fRelease;
  try
    if (FormatEtc.cfFormat = Word(FPerformedFormat)) and
      (GlobalSize(Medium.HGlobal) >= SizeOf(DWORD)) and
      (Medium.Tymed = TYMED_HGLOBAL) then
    begin
      P := GlobalLock(Medium.HGLOBAL);
      if P <> nil then
      begin
        Value := PDWORD(P)^;
        GlobalUnlock(Medium.HGLOBAL);
        FPerformedEffect := Value;
      end;
      Result := S_OK;
    end;
  finally
    if Release and (Result = S_OK) then
      ReleaseStgMedium(Medium);
  end;
end;

function TFileDragDataSource.EnumFormatEtc(dwDirection: Longint;
  out EnumFormatEtc: IEnumFormatEtc): HRESULT;
begin
  EnumFormatEtc := nil;
  if dwDirection <> DATADIR_GET then
    Exit(E_NOTIMPL);
  EnumFormatEtc := TFileDragFormatEnumerator.Create(FFormats);
  Result := S_OK;
end;

function TFileDragDataSource.DAdvise(const FormatEtc: TFormatEtc;
  advf: Longint; const advsink: IAdviseSink; out dwConnection: Longint): HRESULT;
begin
  dwConnection := 0;
  Result := OLE_E_ADVISENOTSUPPORTED;
end;

function TFileDragDataSource.DUnadvise(dwConnection: Longint): HRESULT;
begin
  Result := OLE_E_ADVISENOTSUPPORTED;
end;

function TFileDragDataSource.EnumDAdvise(out EnumAdvise: IEnumStatData): HRESULT;
begin
  EnumAdvise := nil;
  Result := OLE_E_ADVISENOTSUPPORTED;
end;

function ShellFileDrag(AOwner: HWND; const AData: IDataObject;
  const ADropSource: IDropSource; AAllowed: DWORD; out AEffect: Longint): HRESULT; stdcall;
  external 'shell32.dll' name 'SHDoDragDrop';

function ParseDragItem(AName: PWideChar; AContext: Pointer; out APidl: Pointer;
  AAttributes: DWORD; AResult: Pointer): HRESULT; stdcall;
  external 'shell32.dll' name 'SHParseDisplayName';
type
  IShellDragItems = interface(IUnknown)
    ['{B63EA76D-1F85-456F-A19C-48159EFA858B}']
    function BindToHandler(const AContext: IBindCtx; const AHandler, AIID: TGUID;
      out AData: IDataObject): HRESULT; stdcall;
  end;

function CreateShellItems(ACount: UINT; AItems: Pointer;
  out AArray: IShellDragItems): HRESULT; stdcall;
  external 'shell32.dll' name 'SHCreateShellItemArrayFromIDLists';

function ShellDragData(const APaths: TArray<string>; APreferred: DWORD): IDataObject;
const
  DataObjectId: TGUID = '{0000010E-0000-0000-C000-000000000046}';
  DataHandler: TGUID = '{B8C0BD9F-ED24-455C-83E6-D5390C4FE8C4}';
var
  ShellItems: IShellDragItems;
  Items: TArray<Pointer>;
  Index: Integer;
  Format: TFormatEtc;
  Medium: TStgMedium;
begin
  Result := nil;
  if Length(APaths) = 0 then
    Exit;
  SetLength(Items, Length(APaths));
  try
    for Index := 0 to High(APaths) do
      if (not FileExists(APaths[Index]) and not DirectoryExists(APaths[Index])) or
        Failed(ParseDragItem(PWideChar(APaths[Index]), nil, Items[Index], 0, nil)) then
        Exit;
    if Failed(CreateShellItems(Length(Items), @Items[0], ShellItems)) or
      Failed(ShellItems.BindToHandler(nil, DataHandler, DataObjectId, Result)) then
      Exit(nil);
    Format := MakeFormatEtc(CF_HDROP, TYMED_HGLOBAL);
    if Result.QueryGetData(Format) <> S_OK then
      Exit(nil);
    Format := MakeFormatEtc(RegisterClipboardFormat(PreferredDropEffectFormat), TYMED_HGLOBAL);
    Medium := Default(TStgMedium);
    Medium.tymed := TYMED_HGLOBAL;
    Medium.hGlobal := AllocGlobalDword(APreferred);
    if Medium.hGlobal = 0 then
      Exit(nil);
    if Failed(Result.SetData(Format, Medium, True)) then
    begin
      ReleaseStgMedium(Medium);
      Result := nil;
    end;
  finally
    for var Item in Items do
      CoTaskMemFree(Item);
  end;
end;

function CreateWindowsFileDragData(const APaths: TArray<string>;
  APreferred: TWindowsFileDragEffect): IDataObject;
begin
  Result := ShellDragData(APaths, EffectToDword(APreferred));
  if Assigned(Result) then
    Exit;
  Result := TFileDragDataSource.Create(APaths, EffectToDword(APreferred));
end;

function ExecuteWindowsFileDrag(AOwner: HWND; const APaths: TArray<string>;
  const AAllowed: TWindowsFileDragEffects; APreferred: TWindowsFileDragEffect;
  out AEffect: TWindowsFileDragEffect): Boolean;
var
  DataObject: IDataObject;
  Allowed, Effect: Longint;
  Status: HRESULT;
begin
  AEffect := wdeNone;
  if Length(APaths) = 0 then
    Exit(False);

  Allowed := DROPEFFECT_NONE;
  if wdeCopy in AAllowed then
    Allowed := Allowed or DROPEFFECT_COPY;
  if wdeMove in AAllowed then
    Allowed := Allowed or DROPEFFECT_MOVE;
  if wdeLink in AAllowed then
    Allowed := Allowed or DROPEFFECT_LINK;

  if Failed(OleInitialize(nil)) then
    Exit(False);
  try
    DataObject := CreateWindowsFileDragData(APaths, APreferred);
    Effect := DROPEFFECT_NONE;
    // Let the Shell own IDropSource and the OLE mouse loop for this window.
    Status := ShellFileDrag(AOwner, DataObject, nil, Allowed, Effect);
    Result := ((Status = DRAGDROP_S_DROP) or (Status = S_OK)) and (Effect <> DROPEFFECT_NONE);
    if Result then
      AEffect := DwordToEffect(Effect);
  finally
    DataObject := nil;
    OleUninitialize;
  end;
end;

end.
