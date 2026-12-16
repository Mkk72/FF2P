unit FF2P.Windows.ShellContextMenu;

interface

uses
  System.SysUtils,
  FF2P.Core.FilePorts,
  FF2P.Core.Operations,
  FF2P.Windows.ShellSession;

type
  TWindowsShellContextMenu = class(TInterfacedObject, ISystemContextMenu)
  private
    FSettings: TShellSettings;
  public
    constructor Create(const ASettings: TShellSettings);
    function Show(const ATargets: TArray<TFileLocation>; ABackground: Boolean;
      AScreenX, AScreenY: Integer): TOperationOutcome;
  end;

implementation

uses
  System.Win.ComObj,
  Winapi.Windows,
  Winapi.ActiveX,
  Winapi.CommCtrl,
  Winapi.Messages;

type
  PCMInvokeCommandInfo = ^TCMInvokeCommandInfo;
  TCMInvokeCommandInfo = record
    cbSize: DWORD;
    fMask: DWORD;
    hwnd: HWND;
    lpVerb: LPCSTR;
    lpParameters: LPCSTR;
    lpDirectory: LPCSTR;
    nShow: Integer;
    dwHotKey: DWORD;
    hIcon: THandle;
  end;

  IContextMenu = interface(IInterface)
  ['{000214E4-0000-0000-C000-000000000046}']
    function QueryContextMenu(Menu: HMENU; IndexMenu, IdCmdFirst, IdCmdLast, Flags: UINT): HRESULT; stdcall;
    function InvokeCommand(const AInfo: PCMInvokeCommandInfo): HRESULT; stdcall;
    function GetCommandString(IdCmd: UINT_PTR; AType: UINT; AReserved: PUINT;
      AName: LPSTR; AMax: UINT): HRESULT; stdcall;
  end;

  IContextMenu2 = interface(IContextMenu)
  ['{000214F4-0000-0000-C000-000000000046}']
    function HandleMenuMsg(AMsg: UINT; AWParam: WPARAM; ALParam: LPARAM): HRESULT; stdcall;
  end;

  IContextMenu3 = interface(IContextMenu2)
  ['{BCFCE0A0-EC17-11D0-8D10-00A0C90F2719}']
    function HandleMenuMessage(AMsg: UINT; AWParam: WPARAM; ALParam: LPARAM;
      out AResult: LRESULT): HRESULT; stdcall;
  end;

  IShellFolder = interface(IInterface)
  ['{000214E6-0000-0000-C000-000000000046}']
    function ParseDisplayName(AWindow: HWND; ABindCtx: Pointer; AName: PWideChar;
      out AEaten: ULONG; out APidl: Pointer; AAttributes: PULONG): HRESULT; stdcall;
    function EnumObjects(AWindow: HWND; AFlags: DWORD; out AEnum: Pointer): HRESULT; stdcall;
    function BindToObject(APidl: Pointer; ABindCtx: Pointer; const AIdent: TIID;
      out AObject: IInterface): HRESULT; stdcall;
    function BindToStorage(APidl: Pointer; ABindCtx: Pointer; const AIdent: TIID;
      out AStorage: IInterface): HRESULT; stdcall;
    function CompareIDs(AParam: LPARAM; APidl1, APidl2: Pointer): HRESULT; stdcall;
    function CreateViewObject(AWindow: HWND; const AIdent: TIID;
      out AMenu: IContextMenu): HRESULT; stdcall;
    function GetAttributesOf(AItems: UINT; APidls: Pointer; var AAttributes: DWORD): HRESULT; stdcall;
    function GetUIObjectOf(AWindow: HWND; AItems: UINT; APidls: Pointer;
      const AIdent: TIID; AReserved: PUINT; out AMenu: IContextMenu): HRESULT; stdcall;
    function GetDisplayNameOf(APidl: Pointer; AFlags: DWORD; out AName: Pointer): HRESULT; stdcall;
    function SetNameOf(AWindow: HWND; APidl: Pointer; AName: PWideChar; AFlags: DWORD;
      out ANewPidl: Pointer): HRESULT; stdcall;
  end;

  TContextMenuForwarder = class
  public
    Menu2: IContextMenu2;
    Menu3: IContextMenu3;
  end;

const
  IID_IShellFolder: TGUID = '{000214E6-0000-0000-C000-000000000046}';
  IID_IContextMenu: TGUID = '{000214E4-0000-0000-C000-000000000046}';
  IID_IContextMenu2: TGUID = '{000214F4-0000-0000-C000-000000000046}';
  IID_IContextMenu3: TGUID = '{BCFCE0A0-EC17-11D0-8D10-00A0C90F2719}';
  ContextMenuSubclassId: UINT_PTR = 1;
  ContextMenuFirstCommand = 1;
  ContextMenuLastCommand = $7FFF;
  CMF_NORMAL = 0;

function SHParseDisplayName(AName: LPCWSTR; ABindCtx: Pointer; out APidl: Pointer;
  AAttributesIn: ULONG; AAttributesOut: PULONG): HRESULT; stdcall;
  external 'shell32.dll' name 'SHParseDisplayName';
function SHBindToParent(APidl: Pointer; const AIdent: TIID; out AParent: IInterface;
  out ALast: Pointer): HRESULT; stdcall;
  external 'shell32.dll' name 'SHBindToParent';

function ContextMenuSubclassProc(AWindow: HWND; AMsg: UINT; AWParam: WPARAM; ALParam: LPARAM;
  AId: UINT_PTR; ARefData: DWORD_PTR): LRESULT; stdcall;
var
  Forwarder: TContextMenuForwarder;
  HandledResult: LRESULT;
begin
  if (AMsg <> WM_INITMENUPOPUP) and (AMsg <> WM_DRAWITEM) and
    (AMsg <> WM_MEASUREITEM) and (AMsg <> WM_MENUSELECT) then
    Exit(DefSubclassProc(AWindow, AMsg, AWParam, ALParam));
  Forwarder := TContextMenuForwarder(Pointer(ARefData));
  if Assigned(Forwarder) then
  begin
    if Assigned(Forwarder.Menu3) then
    begin
      HandledResult := 0;
      if Succeeded(Forwarder.Menu3.HandleMenuMessage(AMsg, AWParam, ALParam, HandledResult)) then
        Exit(HandledResult);
    end
    else if Assigned(Forwarder.Menu2) then
      if Succeeded(Forwarder.Menu2.HandleMenuMsg(AMsg, AWParam, ALParam)) then
        Exit(0);
  end;
  Result := DefSubclassProc(AWindow, AMsg, AWParam, ALParam);
end;

constructor TWindowsShellContextMenu.Create(const ASettings: TShellSettings);
begin
  inherited Create;
  FSettings := ASettings;
end;

function TWindowsShellContextMenu.Show(const ATargets: TArray<TFileLocation>;
  ABackground: Boolean; AScreenX, AScreenY: Integer): TOperationOutcome;
var
  InitResult, Hr: HRESULT;
  Owner: HWND;
  Menu: HMENU;
  FullPidls: TArray<Pointer>;
  ChildPidls: TArray<Pointer>;
  Pidl, LastPidl: Pointer;
  ParentIntf, BoundIntf: IInterface;
  ParentFolder, FolderFolder: IShellFolder;
  ContextMenu: IContextMenu;
  Forwarder: TContextMenuForwarder;
  Info: TCMInvokeCommandInfo;
  Command, Offset: UINT;
  Subclassed: Boolean;
  Index: Integer;
  Path: string;

  procedure ReleasePidls;
  var
    I: Integer;
  begin
    for I := 0 to High(FullPidls) do
      if FullPidls[I] <> nil then
      begin
        CoTaskMemFree(FullPidls[I]);
        FullPidls[I] := nil;
      end;
  end;

  function FailMessage(const AMessage: string): TOperationOutcome;
  begin
    Result := TOperationOutcome.Create(osFailed, AMessage);
  end;

begin
  if FSettings.UiMode = suHeadless then
    Exit(TOperationOutcome.Create(osUnavailable, 'System context menu is unavailable.'));
  if FSettings.OwnerWindow = 0 then
    Exit(FailMessage('No owner window for the system context menu.'));
  if Length(ATargets) = 0 then
    Exit(FailMessage('No targets for the system context menu.'));

  InitResult := CoInitializeEx(nil, COINIT_APARTMENTTHREADED);
  if Failed(InitResult) then
    Exit(FailMessage('Cannot initialize the shell context menu.'));
  Owner := FSettings.OwnerWindow;
  Menu := 0;
  Forwarder := nil;
  Subclassed := False;
  FullPidls := nil;
  ChildPidls := nil;
  try
    try
      Menu := CreatePopupMenu;
      if Menu = 0 then
        Exit(FailMessage('Cannot create the system context menu.'));

      ContextMenu := nil;
      if ABackground then
      begin
        Path := ATargets[0].Path;
        if Path = '' then
          Exit(FailMessage('Cannot locate the folder for the system context menu.'));
        SetLength(FullPidls, 1);
        Pidl := nil;
        Hr := SHParseDisplayName(PWideChar(Path), nil, Pidl, 0, nil);
        if Failed(Hr) or (Pidl = nil) then
          Exit(FailMessage('Cannot locate the folder for the system context menu.'));
        FullPidls[0] := Pidl;
        ParentIntf := nil;
        LastPidl := nil;
        Hr := SHBindToParent(Pidl, IID_IShellFolder, ParentIntf, LastPidl);
        if Failed(Hr) or not Assigned(ParentIntf) then
          Exit(FailMessage('Cannot bind the folder for the system context menu.'));
        FolderFolder := nil;
        if LastPidl = nil then
        begin
          if Failed(ParentIntf.QueryInterface(IID_IShellFolder, FolderFolder)) then
            Exit(FailMessage('Cannot bind the folder for the system context menu.'));
        end
        else
        begin
          ParentFolder := nil;
          if Failed(ParentIntf.QueryInterface(IID_IShellFolder, ParentFolder)) then
            Exit(FailMessage('Cannot bind the folder for the system context menu.'));
          BoundIntf := nil;
          Hr := ParentFolder.BindToObject(LastPidl, nil, IID_IShellFolder, BoundIntf);
          if Failed(Hr) or not Assigned(BoundIntf) then
            Exit(FailMessage('Cannot bind the folder for the system context menu.'));
          FolderFolder := nil;
          if Failed(BoundIntf.QueryInterface(IID_IShellFolder, FolderFolder)) then
            Exit(FailMessage('Cannot bind the folder for the system context menu.'));
        end;
        Hr := FolderFolder.CreateViewObject(Owner, IID_IContextMenu, ContextMenu);
        if Failed(Hr) or not Assigned(ContextMenu) then
          Exit(FailMessage('Cannot get the folder context menu.'));
      end
      else
      begin
        SetLength(FullPidls, Length(ATargets));
        SetLength(ChildPidls, Length(ATargets));
        ParentFolder := nil;
        for Index := 0 to High(ATargets) do
        begin
          Path := ATargets[Index].Path;
          if Path = '' then
            Exit(FailMessage('Cannot locate an item for the system context menu.'));
          Pidl := nil;
          Hr := SHParseDisplayName(PWideChar(Path), nil, Pidl, 0, nil);
          if Failed(Hr) or (Pidl = nil) then
            Exit(FailMessage('Cannot locate an item for the system context menu.'));
          FullPidls[Index] := Pidl;
          ParentIntf := nil;
          LastPidl := nil;
          Hr := SHBindToParent(Pidl, IID_IShellFolder, ParentIntf, LastPidl);
          if Failed(Hr) or not Assigned(ParentIntf) or (LastPidl = nil) then
            Exit(FailMessage('Cannot bind an item for the system context menu.'));
          if Index = 0 then
          begin
            ParentFolder := nil;
            if Failed(ParentIntf.QueryInterface(IID_IShellFolder, ParentFolder)) then
              Exit(FailMessage('Cannot bind an item for the system context menu.'));
          end;
          ChildPidls[Index] := LastPidl;
        end;
        if not Assigned(ParentFolder) then
          Exit(FailMessage('Cannot bind an item for the system context menu.'));
        Hr := ParentFolder.GetUIObjectOf(Owner, Length(ATargets), @ChildPidls[0],
          IID_IContextMenu, nil, ContextMenu);
        if Failed(Hr) or not Assigned(ContextMenu) then
          Exit(FailMessage('Cannot get the item context menu.'));
      end;

      Hr := ContextMenu.QueryContextMenu(Menu, 0, ContextMenuFirstCommand,
        ContextMenuLastCommand, CMF_NORMAL);
      if Failed(Hr) then
        Exit(FailMessage('Cannot build the system context menu.'));
      if GetMenuItemCount(Menu) <= 0 then
        Exit(TOperationOutcome.Create(osCancelled));

      Forwarder := TContextMenuForwarder.Create;
      if Failed(ContextMenu.QueryInterface(IID_IContextMenu3, Forwarder.Menu3)) then
        Forwarder.Menu3 := nil;
      if Failed(ContextMenu.QueryInterface(IID_IContextMenu2, Forwarder.Menu2)) then
        Forwarder.Menu2 := nil;
      if not SetWindowSubclass(Owner, ContextMenuSubclassProc, ContextMenuSubclassId,
        DWORD_PTR(Forwarder)) then
        Exit(FailMessage('Cannot hook the system context menu messages.'));
      Subclassed := True;
      try
        Command := UINT(TrackPopupMenuEx(Menu, TPM_RETURNCMD or TPM_RIGHTBUTTON,
          AScreenX, AScreenY, Owner, nil));
      finally
        RemoveWindowSubclass(Owner, ContextMenuSubclassProc, ContextMenuSubclassId);
        Subclassed := False;
      end;

      if Command = 0 then
        Exit(TOperationOutcome.Create(osCancelled));
      if Command < ContextMenuFirstCommand then
        Exit(FailMessage('The system context menu returned an invalid command.'));
      Offset := Command - ContextMenuFirstCommand;
      Info := Default(TCMInvokeCommandInfo);
      Info.cbSize := SizeOf(TCMInvokeCommandInfo);
      Info.hwnd := Owner;
      Info.lpVerb := PAnsiChar(Pointer(NativeUInt(Word(Offset))));
      Info.nShow := SW_SHOWNORMAL;
      Hr := ContextMenu.InvokeCommand(@Info);
      if Failed(Hr) then
        Exit(FailMessage(Format('The system context menu command failed (0x%.8x).', [Cardinal(Hr)])));
      Result := TOperationOutcome.Create(osSucceeded);
    finally
      if Subclassed then
        RemoveWindowSubclass(Owner, ContextMenuSubclassProc, ContextMenuSubclassId);
      FreeAndNil(Forwarder);
      if Menu <> 0 then
        DestroyMenu(Menu);
      ReleasePidls;
    end;
  finally
    CoUninitialize;
  end;
end;

end.
