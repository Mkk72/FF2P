unit FF2P.Windows.PluginApi;

interface

uses
  Winapi.Windows;

type
  TArcHandle = NativeUInt;
  TPluginHandle = NativeUInt;

const
  E_SUCCESS = 0;
  E_END_ARCHIVE = 10;
  E_NO_MEMORY = 11;
  E_BAD_DATA = 12;
  E_BAD_ARCHIVE = 13;
  E_UNKNOWN_FORMAT = 14;
  E_EOPEN = 15;
  E_ECREATE = 16;
  E_ECLOSE = 17;
  E_EREAD = 18;
  E_EWRITE = 19;
  E_SMALL_BUF = 20;
  E_EABORTED = 21;
  E_NO_FILES = 22;
  E_TOO_MANY_FILES = 23;
  E_NOT_SUPPORTED = 24;
  E_HANDLED = -32769;
  E_UNKNOWN = 32768;

  PK_OM_LIST = 0;
  PK_OM_EXTRACT = 1;
  PK_SKIP = 0;
  PK_TEST = 1;
  PK_EXTRACT = 2;
  PK_VOL_ASK = 0;
  PK_VOL_NOTIFY = 1;
  PK_PACK_MOVE_FILES = 1;
  PK_PACK_SAVE_PATHS = 2;
  PK_PACK_ENCRYPT = 4;
  PK_CAPS_NEW = 1;
  PK_CAPS_MODIFY = 2;
  PK_CAPS_MULTIPLE = 4;
  PK_CAPS_DELETE = 8;
  PK_CAPS_OPTIONS = 16;
  PK_CAPS_MEMPACK = 32;
  PK_CAPS_BY_CONTENT = 64;
  PK_CAPS_SEARCHTEXT = 128;
  PK_CAPS_HIDE = 256;
  PK_CAPS_ENCRYPT = 512;

  ft_nomorefields = 0;
  ft_numeric_32 = 1;
  ft_numeric_64 = 2;
  ft_numeric_floating = 3;
  ft_date = 4;
  ft_time = 5;
  ft_boolean = 6;
  ft_multiplechoice = 7;
  ft_string = 8;
  ft_fulltext = 9;
  ft_datetime = 10;
  ft_stringw = 11;
  ft_fulltextw = 12;
  ft_nosuchfield = -1;
  ft_fileerror = -2;
  ft_fieldempty = -3;
  ft_ondemand = -4;
  ft_notsupported = -5;
  ft_setcancel = -6;
  ft_delayed = 0;
  ft_setsuccess = 0;
  contflags_edit = 1;
  contflags_substsize = 2;
  contflags_substdatetime = 4;
  contflags_substdate = 6;
  contflags_substtime = 8;
  contflags_substattributes = 10;
  contflags_substattributestr = 12;
  contflags_passthrough_size_float = 14;
  contflags_substmask = 14;
  contflags_fieldedit = 16;
  contst_readnewdir = 1;
  contst_refreshpressed = 2;
  contst_showhint = 4;

  FS_FILE_OK = 0;
  FS_FILE_EXISTS = 1;
  FS_FILE_NOTFOUND = 2;
  FS_FILE_READERROR = 3;
  FS_FILE_WRITEERROR = 4;
  FS_FILE_USERABORT = 5;
  FS_FILE_NOTSUPPORTED = 6;
  FS_FILE_EXISTSRESUMEALLOWED = 7;
  FS_EXEC_OK = 0;
  FS_EXEC_ERROR = 1;
  FS_EXEC_YOURSELF = -1;
  FS_EXEC_SYMLINK = -2;
  FS_COPYFLAGS_OVERWRITE = 1;
  FS_COPYFLAGS_RESUME = 2;
  FS_COPYFLAGS_MOVE = 4;
  FS_STATUS_START = 0;
  FS_STATUS_END = 1;
  FS_STATUS_OP_LIST = 1;
  FS_STATUS_OP_GET_SINGLE = 2;
  FS_STATUS_OP_GET_MULTI = 3;
  FS_STATUS_OP_PUT_SINGLE = 4;
  FS_STATUS_OP_PUT_MULTI = 5;
  FS_STATUS_OP_RENMOV_SINGLE = 6;
  FS_STATUS_OP_RENMOV_MULTI = 7;
  FS_STATUS_OP_DELETE = 8;
  FS_STATUS_OP_ATTRIB = 9;
  FS_STATUS_OP_MKDIR = 10;
  FS_STATUS_OP_EXEC = 11;
  FS_STATUS_OP_CALCSIZE = 12;
  FS_STATUS_OP_SEARCH = 13;

  lc_copy = 1;
  lc_newparams = 2;
  lc_selectall = 3;
  lc_setpercent = 4;
  lcp_wraptext = 1;
  lcp_fittowindow = 2;
  lcp_ansi = 4;
  lcp_ascii = 8;
  lcp_variable = 12;
  lcp_forceshow = 16;
  lcp_fitlargeronly = 32;
  lcp_center = 64;
  lcs_findfirst = 1;
  lcs_matchcase = 2;
  lcs_wholewords = 4;
  lcs_backwards = 8;
  itm_percent = $FFFE;
  itm_fontstyle = $FFFD;
  itm_wrap = $FFFC;
  itm_fit = $FFFB;
  itm_next = $FFFA;
  itm_center = $FFF9;
  LISTPLUGIN_OK = 0;
  LISTPLUGIN_ERROR = 1;

type
  TChangeVolProcW = function(ArcName: PWideChar; Mode: Longint): Longint; stdcall;
  TProcessDataProcW = function(FileName: PWideChar; Size: Longint): Longint; stdcall;

  THeaderDataExW = packed record
    ArcName: array[0..1023] of WideChar;
    FileName: array[0..1023] of WideChar;
    Flags: Longint;
    PackSize, PackSizeHigh, UnpSize, UnpSizeHigh: Longword;
    HostOS, FileCRC, FileTime, UnpVer, Method, FileAttr: Longint;
    CmtBuf: PAnsiChar;
    CmtBufSize, CmtSize, CmtState: Longint;
    Reserved: array[0..1023] of AnsiChar;
  end;

  TOpenArchiveDataW = packed record
    ArcName: PWideChar;
    OpenMode, OpenResult: Longint;
    CmtBuf: PWideChar;
    CmtBufSize, CmtSize, CmtState: Longint;
  end;

  TPackDefaultParamStruct = record
    Size, PluginInterfaceVersionLow, PluginInterfaceVersionHi: Longint;
    DefaultIniName: array[0..259] of AnsiChar;
  end;

  TWcxOpenArchiveW = function(var AData: TOpenArchiveDataW): TArcHandle; stdcall;
  TWcxReadHeaderExW = function(AHandle: TArcHandle;
    var AHeader: THeaderDataExW): Integer; stdcall;
  TWcxProcessFileW = function(AHandle: TArcHandle; AOperation: Integer;
    ADestPath, ADestName: PWideChar): Integer; stdcall;
  TWcxCloseArchive = function(AHandle: TArcHandle): Integer; stdcall;
  TWcxSetProcessDataProcW = procedure(AHandle: TArcHandle;
    AProc: TProcessDataProcW); stdcall;
  TWcxGetPackerCaps = function: Integer; stdcall;
  TWcxPackFilesW = function(APackedFile, ASubPath, ASrcPath,
    AAddList: PWideChar; AFlags: Integer): Integer; stdcall;
  TWcxDeleteFilesW = function(APackedFile, ADeleteList: PWideChar): Integer; stdcall;

  TContentDefaultParamStruct = record
    Size, PluginInterfaceVersionLow, PluginInterfaceVersionHi: Longint;
    DefaultIniName: array[0..259] of AnsiChar;
  end;
  PContentDefaultParamStruct = ^TContentDefaultParamStruct;

  TWdxGetDetectString = procedure(DetectString: PAnsiChar; MaxLen: Integer); stdcall;
  TWdxGetSupportedField = function(FieldIndex: Integer; FieldName: PAnsiChar;
    Units: PAnsiChar; MaxLen: Integer): Integer; stdcall;
  TWdxGetValueW = function(FileName: PWideChar; FieldIndex, UnitIndex: Integer;
    FieldValue: PByte; MaxLen, Flags: Integer): Integer; stdcall;
  TWdxGetValue = function(FileName: PAnsiChar; FieldIndex, UnitIndex: Integer;
    FieldValue: PByte; MaxLen, Flags: Integer): Integer; stdcall;
  TWdxSetDefaultParams = procedure(AParams: PContentDefaultParamStruct); stdcall;
  TWdxGetSupportedFieldFlags = function(FieldIndex: Integer): Integer; stdcall;
  TWdxStopGetValueW = procedure(FileName: PWideChar); stdcall;

  TWfxFileTime = record
    dwLowDateTime, dwHighDateTime: DWORD;
  end;

  TWfxFindDataW = record
    dwFileAttributes: DWORD;
    ftCreationTime, ftLastAccessTime, ftLastWriteTime: TWfxFileTime;
    nFileSizeHigh, nFileSizeLow, dwReserved0, dwReserved1: DWORD;
    cFileName: array[0..259] of WideChar;
    cAlternateFileName: array[0..13] of WideChar;
  end;

  TWfxProgressProcW = function(PluginNr: Integer; SourceName, TargetName: PWideChar;
    PercentDone: Integer): Integer; stdcall;
  TWfxLogProcW = procedure(PluginNr, MsgType: Integer; LogString: PWideChar); stdcall;
  TWfxRequestProcW = function(PluginNr, RequestType: Integer;
    CustomTitle, CustomText, ReturnedText: PWideChar;
    MaxLen: Integer): BOOL; stdcall;
  TWfxCryptProcW = function(PluginNr, CryptoNumber, Mode: Integer;
    ConnectionName, Password: PWideChar; MaxLen: Integer): Integer; stdcall;

  TWfxFsInitW = function(PluginNr: Integer; ProgressProc: TWfxProgressProcW;
    LogProc: TWfxLogProcW; RequestProc: TWfxRequestProcW): Integer; stdcall;
  TWfxFsFindFirstW = function(Path: PWideChar;
    var FindData: TWfxFindDataW): TPluginHandle; stdcall;
  TWfxFsFindNextW = function(Handle: TPluginHandle;
    var FindData: TWfxFindDataW): BOOL; stdcall;
  TWfxFsFindClose = function(Handle: TPluginHandle): Integer; stdcall;
  TWfxFsGetFileW = function(RemoteName, LocalName: PWideChar;
    CopyFlags: Integer; RemoteInfo: Pointer): Integer; stdcall;
  TWfxFsPutFileW = function(LocalName, RemoteName: PWideChar;
    CopyFlags: Integer): Integer; stdcall;
  TWfxFsDeleteFileW = function(RemoteName: PWideChar): BOOL; stdcall;
  TWfxFsRemoveDirW = function(RemoteName: PWideChar): BOOL; stdcall;
  TWfxFsMkDirW = function(RemoteDir: PWideChar): BOOL; stdcall;
  TWfxFsGetDefRootName = procedure(DefRootName: PAnsiChar; MaxLen: Integer); stdcall;
  TWfxFsSetCryptCallbackW = procedure(CryptProc: TWfxCryptProcW;
    CryptoNr, Flags: Integer); stdcall;

  TListDefaultParamStruct = record
    Size, PluginInterfaceVersionLow, PluginInterfaceVersionHi: Longint;
    DefaultIniName: array[0..31999] of AnsiChar;
  end;
  PListDefaultParamStruct = ^TListDefaultParamStruct;

  TWlxListLoadW = function(ParentWin: HWND; FileToLoad: PWideChar;
    ShowFlags: Integer): NativeUInt; stdcall;
  TWlxListLoad = function(ParentWin: HWND; FileToLoad: PAnsiChar;
    ShowFlags: Integer): NativeUInt; stdcall;
  TWlxListLoadNextW = function(ParentWin, PluginWin: NativeUInt;
    FileToLoad: PWideChar; ShowFlags: Integer): Integer; stdcall;
  TWlxListLoadNext = function(ParentWin, PluginWin: NativeUInt;
    FileToLoad: PAnsiChar; ShowFlags: Integer): Integer; stdcall;
  TWlxListCloseWindow = procedure(ListWin: NativeUInt); stdcall;
  TWlxListGetDetectString = procedure(DetectString: PAnsiChar; MaxLen: Integer); stdcall;
  TWlxListSearchTextW = function(ListWin: NativeUInt; SearchString: PWideChar;
    SearchParameter: Integer): Integer; stdcall;
  TWlxListSearchText = function(ListWin: NativeUInt; SearchString: PAnsiChar;
    SearchParameter: Integer): Integer; stdcall;
  TWlxListSearchDialog = function(ListWin: NativeUInt; FindNext: Integer): Integer; stdcall;
  TWlxListSendCommand = function(ListWin: NativeUInt; Command, Parameter: Integer): Integer; stdcall;
  TWlxListSetDefaultParams = procedure(AParams: PListDefaultParamStruct); stdcall;

implementation

end.
