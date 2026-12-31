unit FF2P.Fmx.Files;

interface

uses
  System.Classes,
  System.SysUtils,
  System.Types,
  System.Rtti,
  System.UITypes,
  System.Generics.Collections,
  FMX.Types,
  FMX.Controls,
  FMX.Controls.Presentation,
  FMX.Forms,
  FMX.Layouts,
  FMX.StdCtrls,
  FMX.Edit,
  FMX.ComboEdit,
  FMX.ListBox,
  FF2P.Fmx.PathHistoryList,
  FMX.Objects,
  FMX.Grid,
  FMX.Menus,
  FMX.Graphics,
  FMX.TextLayout,
  FF2P.Core.FilePorts,
  FF2P.Core.FileCommands,
  FF2P.Core.ArchiveFileSystem,
  FF2P.Presentation.FileView,
  FF2P.Presentation.Fonts,
  FF2P.Fmx.AppFonts,
  FF2P.Presentation.Theme,
  FF2P.Presentation.PanelChrome,
  FF2P.Core.FileSelection,
  FF2P.Presentation.Selection,
  FF2P.Presentation.FilePanel,
  FF2P.Fmx.Shortcuts,
  FF2P.Windows.DirectoryWatch,
  FF2P.Fmx.FileStatus,
  FF2P.Fmx.StripScroll,
  FF2P.Fmx.FileDrag,
  FF2P.Presentation.FileDrag,
  FF2P.Presentation.Bookmarks,
  FF2P.Presentation.Language,
  FF2P.Presentation.Search,
  FF2P.Presentation.Actions,
  FF2P.Presentation.FileVerbs,
  FF2P.Presentation.FileTextCopy,
  FF2P.Presentation.ContextMenu;

type
  TDropMenuEvent = reference to procedure(const AScreenPoint: TPointF);

  TFileDropEvent = reference to procedure(const ARequest: TFileDragRequest;
    const ATargetPanelId: string; const ADestination: TFileLocation);
  TDirectoryChangedEvent = reference to procedure(const APath: string);
  TPlaceChosenEvent = reference to procedure(const APlace: string);
  TFilePermissionsEvent = reference to procedure(const ALocations: TArray<TFileLocation>);
  TInlineRenameEvent = reference to procedure(const APanelId, ANewName: string);

  TFilePanelFrame = class(TFrame, IFilePanelView, ISelectionView, IFileDetailsView,
    ISearchResultsView, IFileColumnWidthView)
    AddressScroll: THorzScrollBox;
    AddressBar: TLayout;
    CrumbScroll: THorzScrollBox;
    CrumbBar: TLayout;
    AddressBackground: TRectangle;
    FilterPanel: TRectangle;
    FilterToggleButton, ColumnsToggleButton, PathToggleButton: TSpeedButton;
    RefreshButton: TButton;
    ReturnToFilesButton: TButton;
    AddressEdit: TEdit;
    InlineRenameEdit: TEdit;
    AddressHistoryButton: TButton;
    DirectoryUpButton, DirectoryRootButton: TSpeedButton;
    StatusSlot: TLayout;
    FilterEdit: TComboEdit;
    ClearFilterButton: TButton;
    FilterPresetButton: TButton;
    ModeButton: TButton;
    DetailGrid: TStringGrid;
    AddressHistoryPopup: TPopup;
    ContextHoldTimer: TTimer;
    FileContextMenu: TPopupMenu;
    SaveClipboardItem: TMenuItem;
    ContextOpenWithItem: TMenuItem;
    ContextOpenArchiveItem: TMenuItem;
    ContextRunAsItem: TMenuItem;
    ContextRunAsUserItem: TMenuItem;
    ContextPropertiesItem: TMenuItem;
    ContextAttributesItem: TMenuItem;
    ContextPermissionsItem: TMenuItem;
    DropMenu: TPopupMenu;
    DropCopyItem: TMenuItem;
    DropMoveItem: TMenuItem;
    DropShortcutItem: TMenuItem;
    NameColumn: TStringColumn;
    ExtensionColumn: TStringColumn;
    SizeColumn: TStringColumn;
    ModifiedColumn: TStringColumn;
    FileIconsCheck: TCheckBox;
    FolderIconsCheck: TCheckBox;
    ColumnsScroll: THorzScrollBox;
    ColumnsBar: TLayout;
    ExtensionCheck: TCheckBox;
    SizeCheck: TCheckBox;
    ModifiedCheck: TCheckBox;
    procedure SaveClipboardClick(Sender: TObject);
    procedure ContextOpenWithClick(Sender: TObject);
    procedure ContextOpenArchiveClick(Sender: TObject);
    procedure ContextRunAsClick(Sender: TObject);
    procedure ContextRunAsUserClick(Sender: TObject);
    procedure ContextPropertiesClick(Sender: TObject);
    procedure ContextAttributesClick(Sender: TObject);
    procedure ContextPermissionsClick(Sender: TObject);
    procedure ContextUncClick(Sender: TObject);
    procedure ContextPlaceClick(Sender: TObject);
    procedure InvokeContextCommand(const ACommandId: string);
    procedure ContextHoldTimerTick(Sender: TObject);
    procedure DropCopyItemClick(Sender: TObject);
    procedure DropMoveItemClick(Sender: TObject);
    procedure DropShortcutItemClick(Sender: TObject);
    procedure AddressStyleApplied(Sender: TObject);
    procedure GridStyleApplied(Sender: TObject);
    procedure DirectoryUpClick(Sender: TObject);
    procedure DirectoryRootClick(Sender: TObject);
    procedure ScrollRowsResized(Sender: TObject);
    procedure ClearFilterClick(Sender: TObject);
    procedure FilterEntered(Sender: TObject);
    procedure FilterHistoryClosed(Sender: TObject);
    procedure AddressHistoryClick(Sender: TObject);
    procedure FilterPresetClick(Sender: TObject);
    procedure ModeClick(Sender: TObject);
    procedure ColumnsChanged(Sender: TObject);
    procedure IconsChanged(Sender: TObject);
    procedure GridChanged(Sender: TObject);
    procedure FitBriefColumn(Sender: TObject);
    procedure GridHeaderClick(const Column: TColumn);
    procedure ColumnResized(Sender: TObject);
    procedure GridHeaderDraw(Sender: TObject; const Canvas: TCanvas; const Column: TColumn;
      const Bounds: TRectF);
    procedure GridBackground(Sender: TObject; const Canvas: TCanvas; const Column: TColumn;
      const Bounds: TRectF; const Row: Integer; const Value: TValue; const State: TGridDrawStates);
    procedure GridCellDraw(Sender: TObject; const Canvas: TCanvas; const Column: TColumn;
      const Bounds: TRectF; const Row: Integer; const Value: TValue; const State: TGridDrawStates);
    function RowIcon(const ARow: TFileDetailRow): TBitmap;
    procedure GridMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Single);
    procedure FilterKeyDown(Sender: TObject; var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
    procedure FolderDragMove(Sender: TObject; Shift: TShiftState; X, Y: Single);
    procedure GridMouseUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Single);
    procedure GridMouseWheel(Sender: TObject; Shift: TShiftState;
      WheelDelta: Integer; var Handled: Boolean);
    procedure AddressKeyDown(Sender: TObject; var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
    function CompleteAddressPath: Boolean;
    procedure ListKeyDown(Sender: TObject; var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
    procedure InlineRenameKeyDown(Sender: TObject; var Key: Word; var KeyChar: WideChar;
      Shift: TShiftState);
    procedure InlineRenameExit(Sender: TObject);
    procedure PanelEntered(Sender: TObject);
    procedure ListOpened(Sender: TObject);
    procedure RefreshClick(Sender: TObject);
    procedure ReturnToFilesClick(Sender: TObject);
    procedure ChromeToggleClick(Sender: TObject);
  private
    FPresenter: TFilePanelPresenter;
    FActions: IActionDispatcher;
    FPanelId: string;
    FAddressScroll, FColumnsScroll: THorizontalControlRow;
    FColumnWidths: TFileColumnWidthPresenter;
    FFilterPresets: IFileFilterPresetStore;
    FFilterLanguage: IUiLanguage;
    FLanguage: IUiLanguage;
    FLastMask: string;
    FLastMaskScope: TSelectionScope;
    FStatus: TFileStatusFrame;
    FUpdating, FApplyingViewSettings: Boolean;
    FDetails: TArray<TFileDetailRow>;
    FBriefNames: TArray<string>;
    FMarks, FShownMarks: TArray<Boolean>;
    FSettings: TFileViewSettings;
    FAppearance: TFilePanelAppearance;
    FCursor: Integer;
    FDetailedNameWidth: Single;
    FIconCache: TDictionary<string, TBitmap>;
    FTransferDrag: TFileTransferDrag;
    FOnDropFiles: TFileDropEvent;
    FOnDirectoryChanged: TDirectoryChangedEvent;
    FLastShownPath: string;
    FDirectorySwitchPending: Boolean;
    FPendingTopRestore: Boolean;
    FPendingTopRow: Integer;
    FDirectoryWatch: TWindowsDirectoryWatcher;
    FAddressHistory: TStringList;
    FAddressHistoryLimit: Integer;
    FAddressHistoryWidth: Integer;
    FAddressHistoryIcons: Boolean;
    FAddressHistoryList: TPathHistoryListFrame;
    FOnOpenPlace: TPlaceChosenEvent;
    FOnPermissions: TFilePermissionsEvent;
    FLastEscapeTick: Cardinal;
    FDropRequest: TFileDragRequest;
    FDropDestination: TFileLocation;
    FOnDropMenu: TDropMenuEvent;
    FRightHold: TRightHoldDetector;
    FSystemContextMenu: ISystemContextMenu;
    FHoldTracking, FHoldBackground, FHoldPopupDetached: Boolean;
    FContextUseAppMenu: Boolean;
    FContextSelectionOnly: Boolean;
    FChrome: TPanelChromeState;
    FPathBarVisible, FSearchActive: Boolean;
    FOnInlineRename: TInlineRenameEvent;
    FInlineRenaming: Boolean;
    FInlineRenameOriginal: string;
    FInlineRenameSelLength: Integer;
    procedure ApplyChromeVisibility;
    procedure PaintGridSurface(Sender: TObject; Canvas: TCanvas; const Bounds: TRectF);
    function EnsureAddressHistoryList: TPathHistoryListFrame;
    procedure CloseAddressHistory;
    procedure AddressHistoryPicked(const APath: string);
    procedure ShowSystemContextMenu(ABackground: Boolean; AX, AY: Single);
    procedure ShowFileContextMenu(AX, AY: Single);
    procedure StartDirectoryWatch(const APath: string);
    procedure UpdateCrumbs(const APath: string);
    procedure CrumbClick(Sender: TObject);
    procedure RememberAddressPath(const APath: string);
    procedure DoDrop(const AKind: TFileDragKind);
    procedure QueueDropMenu(const APoint: TPointF);
    procedure CancelRightHold;
    procedure GridDragOver(Sender: TObject; const Data: TDragObject; const Point: TPointF;
      var Operation: TDragOperation);
    procedure GridDragDrop(Sender: TObject; const Data: TDragObject; const Point: TPointF);
    procedure ApplyFilter(const AMask: string);
    procedure UpdateFilterHistory;
    procedure UpdateRowCaption(AIndex: Integer);
    procedure UpdateRowCaptions;
    function SortColumn(const AColumn: TColumn): TFileColumn;
    procedure ShowColumnWidth(AColumn: TFileColumn; AWidth: Integer);
    procedure FocusRows;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure ApplyAppearance(const AAppearance: TFilePanelAppearance);
    procedure Attach(APresenter: TFilePanelPresenter);
    procedure ConfigureFileActions(const AActions: IActionDispatcher; const APanelId, AClipboardCaption: string);
    procedure SetAddressHistoryLimit(ALimit: Integer);
    procedure SetAddressHistoryWidth(AWidth: Integer);
    procedure SetAddressHistoryIcons(AIcons: Boolean);
    procedure ApplyDirectoryWatch;
    procedure ApplyLanguage(const ALanguage: IUiLanguage);
    procedure ApplyContextMenuItem(AItem: TMenuItem; const ALanguage: IUiLanguage);
    procedure ConfigureSystemContextMenu(const AService: ISystemContextMenu);
    procedure ShowSystemMenuFromKeyboard;
    procedure ConfigureColumnWidths(const AStore: IFileColumnWidthStore; const ASkin, APanel: string);
    procedure ConfigureFilter(const AHistory: IFileMaskHistory; const APresets: IFileFilterPresetStore;
      const ALanguage: IUiLanguage);
    procedure FocusFileList;
    procedure ConfigureInlineRename(const AEvent: TInlineRenameEvent);
    function StartInlineRename: Boolean;
    procedure CancelInlineRename;
    procedure CommitInlineRename;
    procedure ShowAddressHistory;
    procedure ShowHistoryList;
    procedure ShowDirectory(const APath: string; const ARows: TArray<string>);
    procedure ShowDetails(const ARows: TArray<TFileDetailRow>);
    procedure ShowViewSettings(const ASettings: TFileViewSettings);
    procedure ShowPanelBars(APathVisible, AStatusVisible: Boolean);
    procedure ShowStatus(const AMessage: string);
    procedure ShowSearchMode(AActive: Boolean);
    procedure ShowMarks(const AMarks: TArray<Boolean>; ACursor: Integer);
    procedure ShowMaskPrompt(AVisible: Boolean);
    procedure ShowSelectionError(const AMessage: string);
    property TransferDrag: TFileTransferDrag read FTransferDrag;
    property OnDropFiles: TFileDropEvent read FOnDropFiles write FOnDropFiles;
    // Replaces the popup menu of a right-button drop; the smoke test must not open a modal menu.
    property OnDropMenu: TDropMenuEvent read FOnDropMenu write FOnDropMenu;
    property OnDirectoryChanged: TDirectoryChangedEvent read FOnDirectoryChanged write FOnDirectoryChanged;
    property OnOpenPlace: TPlaceChosenEvent read FOnOpenPlace write FOnOpenPlace;
    property OnPermissions: TFilePermissionsEvent read FOnPermissions write FOnPermissions;
    property AddressHistoryList: TPathHistoryListFrame read FAddressHistoryList;
  end;

procedure DrawFileWarningIcon(const ACanvas: TCanvas; const ABounds: TRectF;
  ALeft, ASide: Single; AFont: TFont);

var
  DirectoryWatchEnabled: Boolean = True;
  DirectoryWatchDelayMs: Integer = 200;
  DirectoryWatchNetwork: Boolean = True;
  DirectoryWatchNotification: Boolean = False;
  SingleClickOpen: Boolean = False;
  AddressAutoCompleteEnabled: Boolean = True;
  FileFormatAlignValues: Boolean = False;
  FileFormatColumnSeparators: Boolean = False;

implementation

uses
  System.Math,
  System.IOUtils,
  FF2P.Fmx.FilterPresets,
  FF2P.Fmx.SelectionMaskDialog,
  FF2P.Fmx.PathHistoryDialog,
  FF2P.Presentation.PathHistory,
  FF2P.Fmx.ToolbarIcons,
  FF2P.Core.Operations,
  FF2P.Presentation.SelectionMask,
  FF2P.Presentation.Skin,
  FF2P.Presentation.ClipboardSave,
  FMX.Grid.Style
  {$IFDEF MSWINDOWS}
  , Winapi.Windows
  {$ENDIF}
  ;

{$R *.fmx}

function RowCaption(const ARow: TFileDetailRow; AMarked: Boolean): string;
const
  MarkPrefix: array[Boolean] of string = ('  ', '+ ');
  IconGlyphs: array[TFileRowIcon] of string =
    ('', #$D83D#$DCC4' ', #$D83D#$DCC1' ', #$D83D#$DCC1' ', #$D83D#$DCC4' ');
begin
  Result := MarkPrefix[AMarked] + IconGlyphs[ARow.Icon] + ARow.Name;
end;

constructor TFilePanelFrame.Create(AOwner: TComponent);
begin
  inherited;
  InlineRenameEdit.OnKeyDown := InlineRenameKeyDown;
  InlineRenameEdit.OnExit := InlineRenameExit;
  FIconCache := TDictionary<string, FMX.Graphics.TBitmap>.Create;
  FCursor := -1;
  FAddressHistory := TStringList.Create;
  FAddressHistoryLimit := DefaultDirectoryHistoryLimit;
  FAddressHistoryWidth := DefaultDirectoryHistoryWidth;
  FAddressHistoryIcons := True;
  FRightHold := TRightHoldDetector.Create(1000, 4);
  FSettings := DefaultFileViewSettings;
  FDetailedNameWidth := NameColumn.Width;
  FPathBarVisible := True;
  FSearchActive := False;
  FChrome := [];
  FAddressScroll := THorizontalControlRow.Create(AddressScroll, AddressBar,
    [ReturnToFilesButton, AddressHistoryButton, FilterToggleButton, ColumnsToggleButton,
     PathToggleButton, DirectoryUpButton, DirectoryRootButton], AddressEdit.Tag);
  // FMX orders right-aligned controls by their design position; the directory
  // buttons use later design X values so they stay at the end of the row.
  FColumnsScroll := THorizontalControlRow.Create(ColumnsScroll, ColumnsBar,
    [ModeButton, FileIconsCheck, FolderIconsCheck, ExtensionCheck, SizeCheck, ModifiedCheck]);
  FLastMask := '*';
  FLastMaskScope := ssAllItems;
  ApplyAppearance(DefaultFilePanelAppearance);
  AddressBackground.Fill.Color := AppTheme.Chrome;
  ApplyChromeVisibility;
  ScrollRowsResized(Self);
end;

procedure TFilePanelFrame.ApplyAppearance(const AAppearance: TFilePanelAppearance);
var
  IconColor: TAlphaColor;
begin
  FAppearance := AAppearance;
  if Assigned(FStatus) then
    FStatus.SetTextColor(TAlphaColor(AAppearance.StatusTextColor));
  AddressBackground.Fill.Color := AppTheme.Chrome;
  IconColor := AppTheme.TextPrimary;
  FilterToggleButton.TextSettings.FontColor := IconColor;
  ColumnsToggleButton.TextSettings.FontColor := IconColor;
  PathToggleButton.TextSettings.FontColor := IconColor;
  DirectoryUpButton.TextSettings.FontColor := IconColor;
  DirectoryRootButton.TextSettings.FontColor := IconColor;
  DetailGrid.RowHeight := AAppearance.RowHeight;
  ColumnsBar.Padding.Top := AAppearance.ColumnsPaddingTop;
  ColumnsBar.Padding.Bottom := AAppearance.ColumnsPaddingBottom;
  DetailGrid.Repaint;
end;

destructor TFilePanelFrame.Destroy;
var
  Icon: FMX.Graphics.TBitmap;
begin
  CloseAddressHistory;
  if Assigned(FAddressHistoryList) then
  begin
    FAddressHistoryList.Parent := nil;
    FreeAndNil(FAddressHistoryList);
  end;
  FreeAndNil(FDirectoryWatch);
  FreeAndNil(FAddressHistory);
  FreeAndNil(FAddressScroll);
  FreeAndNil(FColumnsScroll);
  FreeAndNil(FColumnWidths);
  FreeAndNil(FRightHold);
  FTransferDrag.Free;
  FPresenter.Free;
  FPresenter := nil;
  if Assigned(FIconCache) then
  begin
    for Icon in FIconCache.Values do
      Icon.Free;
    FreeAndNil(FIconCache);
  end;
  inherited;
end;

procedure TFilePanelFrame.Attach(APresenter: TFilePanelPresenter);
begin
  FPresenter := APresenter;
  FStatus := TFileStatusFrame.Create(Self);
  FStatus.Parent := StatusSlot;
  FStatus.SetTextColor(TAlphaColor(FAppearance.StatusTextColor));
  FPresenter.ConfigureSummary(FStatus);
  DetailGrid.AutoCapture := True;
  DetailGrid.OnMouseDown := GridMouseDown;
  DetailGrid.OnMouseUp := GridMouseUp;
  DetailGrid.OnMouseWheel := GridMouseWheel;
  DetailGrid.OnMouseMove := FolderDragMove;
  DetailGrid.OnKeyDown := ListKeyDown;
  DetailGrid.OnDblClick := ListOpened;
  DetailGrid.OnEnter := PanelEntered;
  DetailGrid.OnDrawColumnCell := GridCellDraw;
  DetailGrid.DefaultDrawing := False;
  FTransferDrag := TFileTransferDrag.Create;
  FTransferDrag.OnBegin := CancelRightHold;
  DetailGrid.OnDragOver := GridDragOver;
  DetailGrid.OnDragDrop := GridDragDrop;
end;

procedure TFilePanelFrame.FocusFileList;
begin
  FPresenter.Activate;
  FocusRows;
end;

procedure TFilePanelFrame.ConfigureInlineRename(const AEvent: TInlineRenameEvent);
begin
  FOnInlineRename := AEvent;
end;

function TFilePanelFrame.StartInlineRename: Boolean;
var
  Entry: TFileEntry;
  Row, SelectLength: Integer;
  Ext: string;
  Cell: TRect;
  Origin: TPointF;
  IconOffset: Single;
begin
  Result := False;
  if FInlineRenaming or not Assigned(FPresenter) then
    Exit;
  if not FPresenter.TryCursorEntry(Entry) then
    Exit;
  if (Entry.Name = '') or (Entry.Name = '..') or (Entry.Location.Path = '') then
    Exit;
  Row := DetailGrid.Row;
  if (Row < 0) or (Row >= DetailGrid.RowCount) then
    Row := FCursor;
  if (Row < 0) or (Row >= DetailGrid.RowCount) then
    Exit;
  InlineRenameEdit.StyledSettings := InlineRenameEdit.StyledSettings -
    [TStyledSetting.Size, TStyledSetting.Style, TStyledSetting.FontColor];
  InlineRenameEdit.TextSettings.Font.Assign(DetailGrid.TextSettings.Font);
  InlineRenameEdit.TextSettings.FontColor := FAppearance.TextColor;
  InlineRenameEdit.Text := Entry.Name;
  // CellRect includes the header row at index 0; data row R is at R + 1.
  Cell := DetailGrid.CellRect(0, Row + 1);
  Origin := AbsoluteToLocal(DetailGrid.LocalToAbsolute(PointF(Cell.Left, Cell.Top)));
  IconOffset := 22;
  InlineRenameEdit.Position.X := Origin.X + IconOffset;
  InlineRenameEdit.Position.Y := Origin.Y;
  InlineRenameEdit.Width := Cell.Right - Cell.Left - IconOffset;
  if InlineRenameEdit.Width < 48 then
    InlineRenameEdit.Width := 48;
  InlineRenameEdit.Height := Cell.Bottom - Cell.Top;
  if InlineRenameEdit.Height < 22 then
    InlineRenameEdit.Height := 22;
  if Entry.IsDirectory then
    SelectLength := Length(Entry.Name)
  else
  begin
    Ext := ExtractFileExt(Entry.Name);
    SelectLength := Length(Entry.Name) - Length(Ext);
    if SelectLength <= 0 then
      SelectLength := Length(Entry.Name);
  end;
  FInlineRenameOriginal := Entry.Name;
  FInlineRenameSelLength := SelectLength;
  FInlineRenaming := True;
  InlineRenameEdit.Visible := True;
  InlineRenameEdit.BringToFront;
  InlineRenameEdit.SetFocus;
  InlineRenameEdit.SelStart := 0;
  InlineRenameEdit.SelLength := SelectLength;
  TThread.ForceQueue(nil,
    procedure
    begin
      if FInlineRenaming and InlineRenameEdit.Visible then
      begin
        InlineRenameEdit.SetFocus;
        InlineRenameEdit.SelStart := 0;
        InlineRenameEdit.SelLength := FInlineRenameSelLength;
      end;
    end);
  Result := True;
end;

procedure TFilePanelFrame.CancelInlineRename;
begin
  if not FInlineRenaming then
    Exit;
  FInlineRenaming := False;
  InlineRenameEdit.Visible := False;
  InlineRenameEdit.Text := '';
  FInlineRenameOriginal := '';
  FInlineRenameSelLength := 0;
  if Assigned(FPresenter) then
    DetailGrid.SetFocus;
end;

procedure TFilePanelFrame.CommitInlineRename;
var
  NewName: string;
begin
  if not FInlineRenaming then
    Exit;
  NewName := InlineRenameEdit.Text.Trim;
  FInlineRenaming := False;
  InlineRenameEdit.Visible := False;
  InlineRenameEdit.Text := '';
  if Assigned(FPresenter) then
    DetailGrid.SetFocus;
  if (NewName <> '') and not SameText(NewName, FInlineRenameOriginal) and
    Assigned(FOnInlineRename) then
    FOnInlineRename(FPanelId, NewName);
  FInlineRenameOriginal := '';
  FInlineRenameSelLength := 0;
end;

procedure TFilePanelFrame.InlineRenameKeyDown(Sender: TObject; var Key: Word;
  var KeyChar: WideChar; Shift: TShiftState);
begin
  if Shift <> [] then
    Exit;
  if Key = vkEscape then
  begin
    Key := 0;
    KeyChar := #0;
    CancelInlineRename;
  end
  else if Key = vkReturn then
  begin
    Key := 0;
    KeyChar := #0;
    CommitInlineRename;
  end;
end;

procedure TFilePanelFrame.InlineRenameExit(Sender: TObject);
begin
  if FInlineRenaming then
    CancelInlineRename;
end;

procedure TFilePanelFrame.FocusRows;
begin
  DetailGrid.SetFocus;
end;

procedure TFilePanelFrame.ShowDirectory(const APath: string; const ARows: TArray<string>);
begin
  AddressEdit.Text := APath;
  FBriefNames := ARows;
  if (APath <> '') and not SameText(APath, FLastShownPath) then
  begin
    FDirectorySwitchPending := True;
    FLastShownPath := APath;
    StartDirectoryWatch(APath);
    UpdateCrumbs(APath);
    RememberAddressPath(APath);
    if Assigned(FOnDirectoryChanged) then
      FOnDirectoryChanged(APath);
  end;
end;

procedure TFilePanelFrame.RememberAddressPath(const APath: string);
var
  Index: Integer;
begin
  if (not Assigned(FAddressHistory)) or (APath = '') then
    Exit;
  Index := FAddressHistory.IndexOf(APath);
  if Index >= 0 then
    FAddressHistory.Delete(Index);
  FAddressHistory.Insert(0, APath);
  while FAddressHistory.Count > FAddressHistoryLimit do
    FAddressHistory.Delete(FAddressHistory.Count - 1);
end;

procedure TFilePanelFrame.SetAddressHistoryLimit(ALimit: Integer);
begin
  if ALimit < MinDirectoryHistoryLimit then
    ALimit := MinDirectoryHistoryLimit
  else if ALimit > MaxDirectoryHistoryLimit then
    ALimit := MaxDirectoryHistoryLimit;
  FAddressHistoryLimit := ALimit;
  if Assigned(FAddressHistory) then
    while FAddressHistory.Count > FAddressHistoryLimit do
      FAddressHistory.Delete(FAddressHistory.Count - 1);
end;

procedure TFilePanelFrame.SetAddressHistoryWidth(AWidth: Integer);
begin
  if AWidth <= 0 then
    FAddressHistoryWidth := 0
  else if AWidth < MinDirectoryHistoryWidth then
    AWidth := MinDirectoryHistoryWidth
  else if AWidth > MaxDirectoryHistoryWidth then
    AWidth := MaxDirectoryHistoryWidth;
  if AWidth > 0 then
    FAddressHistoryWidth := AWidth;
end;

procedure TFilePanelFrame.SetAddressHistoryIcons(AIcons: Boolean);
begin
  FAddressHistoryIcons := AIcons;
end;

procedure TFilePanelFrame.ShowHistoryList;
var
  Dialog: TPathHistoryForm;
  Items: TArray<string>;
begin
  if not Assigned(FPresenter) then
    Exit;
  Items := FPresenter.NavigationHistory;
  if Length(Items) = 0 then
    Exit;
  Dialog := TPathHistoryForm.Create(Self);
  try
    Dialog.Attach(UiText(FLanguage, 'panel.navigation_history', 'Navigation history'),
      Items, FPresenter.CurrentLocation.Path, FLanguage);
    if (Dialog.ShowModal = mrOk) and (Dialog.Selected <> '') then
      FPresenter.Navigate(Dialog.Selected);
  finally
    Dialog.Free;
  end;
  FocusFileList;
end;

function TFilePanelFrame.EnsureAddressHistoryList: TPathHistoryListFrame;
begin
  if not Assigned(FAddressHistoryList) then
  begin
    FAddressHistoryList := TPathHistoryListFrame.Create(Self);
    FAddressHistoryList.Parent := AddressHistoryPopup;
    FAddressHistoryList.OnPick := AddressHistoryPicked;
    FAddressHistoryList.OnCancel := CloseAddressHistory;
  end;
  Result := FAddressHistoryList;
end;

procedure TFilePanelFrame.CloseAddressHistory;
begin
  if Assigned(AddressHistoryPopup) and AddressHistoryPopup.IsOpen then
    AddressHistoryPopup.IsOpen := False;
end;

procedure TFilePanelFrame.AddressHistoryPicked(const APath: string);
begin
  CloseAddressHistory;
  if Assigned(FPresenter) and (APath <> '') then
    FPresenter.Navigate(APath);
  FocusFileList;
end;

procedure TFilePanelFrame.ShowAddressHistory;
var
  List: TPathHistoryListFrame;
  Items: TArray<string>;
  Index: Integer;
  PopupWidth: Single;
begin
  if (not Assigned(FAddressHistory)) or (FAddressHistory.Count = 0) or
    (not Assigned(FPresenter)) then
    Exit;
  if Assigned(AddressHistoryPopup) and AddressHistoryPopup.IsOpen then
  begin
    CloseAddressHistory;
    Exit;
  end;
  SetLength(Items, FAddressHistory.Count);
  for Index := 0 to FAddressHistory.Count - 1 do
    Items[Index] := FAddressHistory[Index];
  List := EnsureAddressHistoryList;
  List.Attach(Items, FLastShownPath, FAddressHistoryIcons);
  AddressHistoryPopup.PlacementTarget := AddressScroll;
  if FAddressHistoryWidth > 0 then
    PopupWidth := FAddressHistoryWidth
  else
    PopupWidth := AddressScroll.Width;
  AddressHistoryPopup.PopupFormSize := TSizeF.Create(PopupWidth,
    PathHistoryPopupHeight(Length(Items)));
  AddressHistoryPopup.IsOpen := True;
  List.HistoryList.SetFocus;
end;

procedure TFilePanelFrame.CrumbClick(Sender: TObject);
begin
  if Assigned(FPresenter) and (Sender is TControl) and (TControl(Sender).TagString <> '') then
    FPresenter.Navigate(TControl(Sender).TagString);
end;

procedure TFilePanelFrame.UpdateCrumbs(const APath: string);
var
  Cumulative, Segment: string;
  Index, P: Integer;
  Button: TButton;
  Metric: TTextLayout;
  TotalWidth: Double;
begin
  if not Assigned(CrumbBar) then
    Exit;
  CrumbBar.DeleteChildren;
  TotalWidth := 0;
  if (APath = '') or not Assigned(FPresenter) then
  begin
    CrumbBar.Width := 0;
    Exit;
  end;
  Index := 1;
  while Index <= Length(APath) do
  begin
    P := Index;
    while (P <= Length(APath)) and (APath[P] <> '\') do
      Inc(P);
    if (P <= Length(APath)) and (APath[P] = '\') then
    begin
      Cumulative := Copy(APath, 1, P);
      Segment := Copy(APath, Index, P - Index);
      Index := P + 1;
    end
    else
    begin
      Cumulative := APath;
      Segment := Copy(APath, Index, MaxInt);
      Index := Length(APath) + 1;
    end;
    if Segment = '' then
      Continue;
    Button := TButton.Create(Self);
    Button.Parent := CrumbBar;
    Button.Text := Segment;
    Button.TagString := Cumulative;
    Button.OnClick := CrumbClick;
    Metric := TTextLayoutManager.DefaultTextLayout.Create;
    try
      Metric.Font.Assign(Button.TextSettings.Font);
      Metric.Text := Segment;
      Button.Width := Metric.TextWidth + 16;
    finally
      Metric.Free;
    end;
    Button.Height := CrumbBar.Height;
    Button.Position.X := TotalWidth;
    Button.Position.Y := 0;
    TotalWidth := TotalWidth + Button.Width + 2;
  end;
  CrumbBar.Width := TotalWidth;
end;

function IsNetworkPath(const APath: string): Boolean;
var
  Root: string;
begin
  if APath.StartsWith('\\') then
    Exit(True);
  Root := ExtractFileDrive(APath);
  if Root = '' then
    Exit(False);
  Result := GetDriveTypeW(PWideChar(IncludeTrailingPathDelimiter(Root))) =
    DRIVE_REMOTE;
end;

procedure TFilePanelFrame.StartDirectoryWatch(const APath: string);
begin
  if not DirectoryWatchEnabled then
    Exit;
  if not DirectoryWatchNetwork and IsNetworkPath(APath) then
    Exit;
  if not Assigned(FDirectoryWatch) then
    FDirectoryWatch := TWindowsDirectoryWatcher.Create;
  FDirectoryWatch.Watch(APath, DirectoryWatchDelayMs,
    procedure
    begin
      TThread.Queue(nil,
        procedure
        begin
          if Assigned(FPresenter) and not (csDestroying in ComponentState) then
          begin
            FPresenter.Refresh;
            if DirectoryWatchNotification then
              ShowStatus(UiText(FLanguage, 'panel.refreshed',
                'Folder updated'));
          end;
        end);
    end);
end;

procedure TFilePanelFrame.ApplyDirectoryWatch;
begin
  if not Assigned(FPresenter) then
    Exit;
  if DirectoryWatchEnabled then
    StartDirectoryWatch(FPresenter.CurrentLocation.Path)
  else if Assigned(FDirectoryWatch) then
    FDirectoryWatch.Stop;
end;

procedure TFilePanelFrame.ShowDetails(const ARows: TArray<TFileDetailRow>);
var
  Index, I, J, NewTop, OldTopIndex: Integer;
  OldNames: TArray<string>;
  Switched: Boolean;
begin
  if FInlineRenaming then
    CancelInlineRename;
  Switched := FDirectorySwitchPending;
  FDirectorySwitchPending := False;
  OldTopIndex := 0;
  if not Switched and (Length(FDetails) > 0) then
  begin
    OldTopIndex := DetailGrid.TopRow;
    if OldTopIndex < 0 then
      OldTopIndex := 0;
    if OldTopIndex > High(FDetails) then
      OldTopIndex := High(FDetails);
    SetLength(OldNames, Length(FDetails));
    for I := 0 to High(FDetails) do
      OldNames[I] := FDetails[I].Name;
  end;
  FUpdating := True;
  FDetails := ARows;
  FMarks := nil;
  FCursor := -1;
  DetailGrid.BeginUpdate;
  try
    DetailGrid.RowCount := Length(ARows);
    for Index := 0 to High(ARows) do
    begin
      DetailGrid.Cells[1, Index] := ARows[Index].Extension;
      DetailGrid.Cells[2, Index] := ARows[Index].SizeText;
      DetailGrid.Cells[3, Index] := ARows[Index].ModifiedText;
    end;
    UpdateRowCaptions;
    FMarks := nil;
    FShownMarks := nil;
    SetLength(FShownMarks, Length(ARows));
  finally
    DetailGrid.EndUpdate;
    FUpdating := False;
  end;
  FitBriefColumn(DetailGrid);
  DetailGrid.Repaint;
  NewTop := 0;
  if not Switched and (Length(OldNames) > 0) and (Length(ARows) > 0) then
  begin
    NewTop := -1;
    for I := OldTopIndex to High(OldNames) do
    begin
      for J := 0 to High(ARows) do
        if SameText(ARows[J].Name, OldNames[I]) then
        begin
          NewTop := J;
          Break;
        end;
      if NewTop >= 0 then
        Break;
    end;
    if NewTop < 0 then
      for I := OldTopIndex - 1 downto 0 do
      begin
        for J := 0 to High(ARows) do
          if SameText(ARows[J].Name, OldNames[I]) then
          begin
            NewTop := J;
            Break;
          end;
        if NewTop >= 0 then
          Break;
      end;
    if NewTop < 0 then
      NewTop := 0;
    if NewTop > High(ARows) then
      NewTop := High(ARows);
  end;
  DetailGrid.TopRow := NewTop;
  FPendingTopRow := NewTop;
  FPendingTopRestore := True;
end;

procedure TFilePanelFrame.ScrollRowsResized(Sender: TObject);
begin
  if Assigned(FAddressScroll) then
    FAddressScroll.Refresh;
  if Assigned(FColumnsScroll) then
    FColumnsScroll.Refresh;
end;

{ The grid paints its own selection over the cells, at its own row. FF2P draws
  the cursor itself, so the native one must stay invisible. Its copies keep the
  names of the style resources and reset opacity, hence the brushes. }
procedure HideNativeCursor(AControl: TFmxObject);
var
  Index: Integer;
begin
  if AControl is TControl then
    TControl(AControl).Opacity := 0;
  if AControl is TShape then
  begin
    TShape(AControl).Fill.Kind := TBrushKind.None;
    TShape(AControl).Stroke.Kind := TBrushKind.None;
  end;
  for Index := 0 to AControl.ChildrenCount - 1 do
    HideNativeCursor(AControl.Children[Index]);
end;

procedure TFilePanelFrame.GridStyleApplied(Sender: TObject);
const
  NativeCursorParts: array[0..1] of string = ('selection', 'focus');
var
  Background, Part: TControl;
  Name: string;
  Index: Integer;
begin
  for Name in NativeCursorParts do
  begin
    if DetailGrid.FindStyleResource<TControl>(Name, Part) then
      HideNativeCursor(Part);
    if Assigned(DetailGrid.Content) then
      for Index := 0 to DetailGrid.Content.ChildrenCount - 1 do
        if SameText(DetailGrid.Content.Children[Index].StyleName, Name) then
          HideNativeCursor(DetailGrid.Content.Children[Index]);
  end;
  // The styled background also owns the grid header, cells and scrollbars.
  if DetailGrid.FindStyleResource<TControl>('background', Background) then
    Background.OnPaint := PaintGridSurface;
end;

procedure TFilePanelFrame.PaintGridSurface(Sender: TObject; Canvas: TCanvas;
  const Bounds: TRectF);
var
  Saved: TCanvasSaveState;
begin
  Saved := Canvas.SaveState;
  try
    Canvas.Fill.Kind := TBrushKind.Solid;
    Canvas.Fill.Color := FAppearance.BackgroundColor;
    Canvas.FillRect(Bounds, 0, 0, [], 1);
  finally
    Canvas.RestoreState(Saved);
  end;
end;

procedure TFilePanelFrame.AddressStyleApplied(Sender: TObject);
var
  Background: TControl;
begin
  if AddressEdit.FindStyleResource<TControl>('background', Background) then
    Background.Opacity := 0;
end;

procedure TFilePanelFrame.ConfigureFilter(const AHistory: IFileMaskHistory;
  const APresets: IFileFilterPresetStore; const ALanguage: IUiLanguage);
begin
  FFilterPresets := APresets;
  FFilterLanguage := ALanguage;
  FilterPresetButton.Enabled := Assigned(APresets);
  DropCopyItem.Text := UiText(ALanguage, 'drop.copy', 'Copy');
  DropMoveItem.Text := UiText(ALanguage, 'drop.move', 'Move');
  DropShortcutItem.Text := UiText(ALanguage, 'drop.shortcut', 'Create shortcut');
  FPresenter.ConfigureFilterHistory(AHistory);
  UpdateFilterHistory;
end;

procedure TFilePanelFrame.UpdateFilterHistory;
var
  CurrentText, Mask: string;
begin
  CurrentText := FilterEdit.Text;
  FilterEdit.Items.BeginUpdate;
  try
    FilterEdit.Items.Clear;
    for Mask in FPresenter.FilterHistory do
      FilterEdit.Items.Add(Mask);
  finally
    FilterEdit.Items.EndUpdate;
  end;
  FilterEdit.Text := CurrentText;
end;

procedure TFilePanelFrame.ApplyFilter(const AMask: string);
begin
  FPresenter.SetFilter(AMask);
  UpdateFilterHistory;
end;

procedure TFilePanelFrame.FilterEntered(Sender: TObject);
begin
  PanelEntered(Sender);
  if Assigned(FPresenter) then
    UpdateFilterHistory;
end;

procedure TFilePanelFrame.FilterHistoryClosed(Sender: TObject);
begin
  if Assigned(FPresenter) and (FilterEdit.ItemIndex >= 0) and
    (FilterEdit.Text = FilterEdit.Items[FilterEdit.ItemIndex]) then
    ApplyFilter(FilterEdit.Text);
end;

procedure TFilePanelFrame.AddressHistoryClick(Sender: TObject);
begin
  ShowAddressHistory;
end;

procedure TFilePanelFrame.DirectoryUpClick(Sender: TObject);
begin
  if Assigned(FPresenter) then
  begin
    FPresenter.NavigateUp;
    FocusFileList;
  end;
end;

procedure TFilePanelFrame.DirectoryRootClick(Sender: TObject);
begin
  if Assigned(FPresenter) then
  begin
    FPresenter.NavigateRoot;
    FocusFileList;
  end;
end;

procedure TFilePanelFrame.FilterPresetClick(Sender: TObject);
var
  Dialog: TFilterPresetsForm;
begin
  if not Assigned(FFilterPresets) then
    Exit;
  FPresenter.Activate;
  Dialog := TFilterPresetsForm.Create(Self);
  try
    Dialog.Attach(FFilterPresets, FilterEdit.Text, FFilterLanguage);
    if Dialog.ShowModal = mrOk then
    begin
      ApplyFilter(Dialog.SelectedMask);
      FilterEdit.Text := FPresenter.ViewSettings.Pattern;
    end;
  finally
    Dialog.Free;
  end;
end;

procedure TFilePanelFrame.ClearFilterClick(Sender: TObject);
begin
  if not Assigned(FPresenter) then
    Exit;
  FPresenter.Activate;
  ApplyFilter('');
  FilterEdit.Text := FPresenter.ViewSettings.Pattern;
  FilterEdit.SetFocus;
end;

procedure TFilePanelFrame.ModeClick(Sender: TObject);
var
  Settings: TFileViewSettings;
begin
  Settings := FPresenter.ViewSettings;
  Settings.Detailed := not Settings.Detailed;
  FPresenter.ChangeView(Settings);
  FocusFileList;
end;

procedure TFilePanelFrame.ColumnsChanged(Sender: TObject);
var
  Settings: TFileViewSettings;
begin
  if FApplyingViewSettings or not Assigned(FPresenter) then
    Exit;
  Settings := FPresenter.ViewSettings;
  Settings.Hidden := [];
  if not ExtensionCheck.IsChecked then
    Include(Settings.Hidden, dcExtension);
  if not SizeCheck.IsChecked then
    Include(Settings.Hidden, dcSize);
  if not ModifiedCheck.IsChecked then
    Include(Settings.Hidden, dcModified);
  FPresenter.ChangeView(Settings);
end;

procedure TFilePanelFrame.IconsChanged(Sender: TObject);
var
  Settings: TFileViewSettings;
begin
  if FApplyingViewSettings or not Assigned(FPresenter) then
    Exit;
  Settings := FPresenter.ViewSettings;
  Settings.HideFileIcons := not FileIconsCheck.IsChecked;
  Settings.HideFolderIcons := not FolderIconsCheck.IsChecked;
  FPresenter.ChangeView(Settings);
end;

procedure TFilePanelFrame.ShowViewSettings(const ASettings: TFileViewSettings);
var
  WasDetailed: Boolean;
begin
  FApplyingViewSettings := True;
  try
    WasDetailed := FSettings.Detailed;
    if FSettings.Detailed and not ASettings.Detailed then
      FDetailedNameWidth := NameColumn.Width;
    if not FSettings.Detailed and ASettings.Detailed then
      NameColumn.Width := FDetailedNameWidth;
    if (FilterEdit.Text = FSettings.Pattern) or (ASettings.Pattern <> FSettings.Pattern) then
      FilterEdit.Text := ASettings.Pattern;
    FSettings := ASettings;
    ExtensionCheck.Visible := ASettings.Detailed;
    SizeCheck.Visible := ASettings.Detailed;
    ModifiedCheck.Visible := ASettings.Detailed;
    FColumnsScroll.Refresh;
    if ASettings.Detailed then
      ModeButton.Text := UiText(FLanguage, 'panel.mode.details', 'Details')
    else
      ModeButton.Text := UiText(FLanguage, 'panel.mode.brief', 'Brief');
    ExtensionColumn.Visible := ASettings.Detailed and not (dcExtension in ASettings.Hidden);
    SizeColumn.Visible := ASettings.Detailed and not (dcSize in ASettings.Hidden);
    ModifiedColumn.Visible := ASettings.Detailed and not (dcModified in ASettings.Hidden);
    ExtensionCheck.IsChecked := not (dcExtension in ASettings.Hidden);
    SizeCheck.IsChecked := not (dcSize in ASettings.Hidden);
    ModifiedCheck.IsChecked := not (dcModified in ASettings.Hidden);
    FileIconsCheck.IsChecked := not ASettings.HideFileIcons;
    FolderIconsCheck.IsChecked := not ASettings.HideFolderIcons;
    if WasDetailed <> ASettings.Detailed then
      UpdateRowCaptions;
    FitBriefColumn(DetailGrid);
    DetailGrid.Repaint;
  finally
    FApplyingViewSettings := False;
  end;
end;

procedure TFilePanelFrame.ConfigureColumnWidths(const AStore: IFileColumnWidthStore;
  const ASkin, APanel: string);
begin
  if AStore = nil then
    Exit;
  FColumnWidths := TFileColumnWidthPresenter.Create(Self, AStore, ASkin, APanel);
  FApplyingViewSettings := True;
  try
    FColumnWidths.Restore;
  finally
    FApplyingViewSettings := False;
  end;
end;

procedure TFilePanelFrame.ShowColumnWidth(AColumn: TFileColumn; AWidth: Integer);
begin
  if AColumn = fsName then
  begin
    FDetailedNameWidth := AWidth;
    if not FSettings.Detailed then
      Exit;
  end;
  DetailGrid.Columns[Ord(AColumn)].Width := AWidth;
end;

procedure TFilePanelFrame.ColumnResized(Sender: TObject);
var
  Column: TColumn;
begin
  if FApplyingViewSettings or not FSettings.Detailed or not Assigned(FColumnWidths) then
    Exit;
  Column := TColumn(Sender);
  if Column.Visible then
    FColumnWidths.ChangeWidth(SortColumn(Column), Column.Width);
end;

function TFilePanelFrame.SortColumn(const AColumn: TColumn): TFileColumn;
const
  SortColumns: array[0..3] of TFileColumn = (fsName, fsExtension, fsSize, fsModified);
begin
  Result := SortColumns[AColumn.Index];
end;

procedure TFilePanelFrame.GridHeaderClick(const Column: TColumn);
var
  Additive: Boolean;
begin
  if not Assigned(FPresenter) then
    Exit;
  {$IFDEF MSWINDOWS}
  Additive := GetKeyState(VK_SHIFT) < 0;
  {$ELSE}
  Additive := False;
  {$ENDIF}
  FPresenter.Activate;
  FPresenter.SortBy(SortColumn(Column), Additive);
end;

procedure ApplyCanvasFont(ACanvas: TCanvas; const ASpec: TFontSpec); forward;

procedure TFilePanelFrame.GridHeaderDraw(Sender: TObject; const Canvas: TCanvas;
  const Column: TColumn; const Bounds: TRectF);
const
  Glyph: array[Boolean] of string = (#$25B4, #$25BE);
var
  Reverse, Sorted: Boolean;
  TextBounds, ArrowBounds: TRectF;
  Saved: TCanvasSaveState;
begin
  Sorted := FileSortDirection(FSettings, SortColumn(Column), Reverse);
  FileHeaderTextBounds(Bounds, Sorted, TextBounds, ArrowBounds);
  Saved := Canvas.SaveState;
  try
    Canvas.Fill.Kind := TBrushKind.Solid;
    if Assigned(FPresenter) and FPresenter.IsActive and (FAppearance.HeaderActiveColor <> 0) then
      Canvas.Fill.Color := FAppearance.HeaderActiveColor
    else
      Canvas.Fill.Color := FAppearance.BackgroundColor;
    Canvas.FillRect(Bounds, 0, 0, [], 1);
    Canvas.Fill.Color := FAppearance.HeaderTextColor;
    ApplyCanvasFont(Canvas, GetCurrentUiFonts.Panel);
    if FileDetailHeaderAlignsCenter(SortColumn(Column)) then
      Canvas.FillText(TextBounds, Column.Header, False, 1, [], TTextAlign.Center,
        TTextAlign.Center)
    else if FileDetailHeaderAlignsTrailing(SortColumn(Column)) then
      Canvas.FillText(TextBounds, Column.Header, False, 1, [], TTextAlign.Trailing, TTextAlign.Center)
    else
      Canvas.FillText(TextBounds, Column.Header, False, 1, [], TTextAlign.Leading, TTextAlign.Center);
    if Sorted then
      Canvas.FillText(ArrowBounds, Glyph[Reverse], False, 1, [], TTextAlign.Trailing, TTextAlign.Center);
  finally
    Canvas.RestoreState(Saved);
  end;
end;

function SystemColorValue(AColorIndex: Integer): TAlphaColor; forward;

procedure TFilePanelFrame.GridBackground(Sender: TObject; const Canvas: TCanvas;
  const Column: TColumn; const Bounds: TRectF; const Row: Integer; const Value: TValue;
  const State: TGridDrawStates);
var
  Saved: TCanvasSaveState;
  Background, BaseBackground: TAlphaColor;
  Marked, CursorActive, InactiveCursor: Boolean;
begin
  if (Row < 0) or (Row >= Length(FDetails)) then
    Exit;
  if FileFormatColumnSeparators then
  begin
    Canvas.Stroke.Color := AppTheme.Divider;
    Canvas.Stroke.Thickness := 1;
    Canvas.DrawLine(PointF(Bounds.Right - 0.5, Bounds.Top),
      PointF(Bounds.Right - 0.5, Bounds.Bottom), 1);
  end;
  Marked := (Row < Length(FMarks)) and FMarks[Row];
  CursorActive := (not Assigned(FPresenter)) or FPresenter.IsActive;
  InactiveCursor := (Row = FCursor) and not CursorActive;
  if InactiveCursor and not Marked and FAppearance.InverseCursor then
  begin
    BaseBackground := FDetails[Row].Background;
    if (BaseBackground and $FF000000) = 0 then
      if Odd(Row) then
        BaseBackground := FAppearance.AlternateBackgroundColor
      else
        BaseBackground := FAppearance.BackgroundColor;
    Background := CursorBackgroundColor(FAppearance, BaseBackground, True);
  end
  else
    Background := FileRowBackground(FDetails[Row].Background, Marked,
      (Row = FCursor) and CursorActive, FAppearance);
  if Background = 0 then
    if Odd(Row) then
      Background := FAppearance.AlternateBackgroundColor
    else
      Background := FAppearance.BackgroundColor;
  if (Row = FCursor) and FAppearance.InverseCursor and
    FAppearance.UseSystemCursor then
    Background := SystemColorValue(COLOR_HIGHLIGHT);
  Saved := Canvas.SaveState;
  try
    Canvas.Fill.Kind := TBrushKind.Solid;
    Canvas.Fill.Color := Background;
    Canvas.FillRect(Bounds, 0, 0, [], 1);
  finally
    Canvas.RestoreState(Saved);
  end;
end;

procedure ApplyCanvasFont(ACanvas: TCanvas; const ASpec: TFontSpec);
begin
  if (not Assigned(ACanvas)) or (ASpec.Name = '') then
    Exit;
  ACanvas.Font.Family := ASpec.Name;
  ACanvas.Font.Size := ASpec.Size;
  if ASpec.Bold then
    ACanvas.Font.Style := ACanvas.Font.Style + [TFontStyle.fsBold]
  else
    ACanvas.Font.Style := ACanvas.Font.Style - [TFontStyle.fsBold];
  if ASpec.Italic then
    ACanvas.Font.Style := ACanvas.Font.Style + [TFontStyle.fsItalic]
  else
    ACanvas.Font.Style := ACanvas.Font.Style - [TFontStyle.fsItalic];
end;

function SystemColorValue(AColorIndex: Integer): TAlphaColor;
var
  Color: Cardinal;
begin
  Color := GetSysColor(AColorIndex);
  Result := TAlphaColor($FF000000 or ((Color and $FF) shl 16) or
    (Color and $FF00) or ((Color and $FF0000) shr 16));
end;

procedure DrawCursorBorder(ACanvas: TCanvas; const AColumn: TColumn;
  const ABounds: TRectF; const AAppearance: TFilePanelAppearance;
  AColumnCount: Integer; AInactive: Boolean);
var
  Width: Integer;
  Edge: TAlphaColor;
begin
  Width := AAppearance.CursorBorderWidth;
  if AAppearance.UseSystemCursor then
    Edge := SystemColorValue(COLOR_HIGHLIGHT)
  else if AInactive and (AAppearance.CursorInactiveBorderColor <> 0) then
    Edge := TAlphaColor(AAppearance.CursorInactiveBorderColor)
  else
    Edge := TAlphaColor(AAppearance.CursorBorderColor);
  if (Width <= 0) or ((Edge and $FF000000) = 0) or (AColumn.Index < 0) then
    Exit;
  ACanvas.Fill.Kind := TBrushKind.Solid;
  ACanvas.Fill.Color := Edge;
  ACanvas.FillRect(RectF(ABounds.Left, ABounds.Top, ABounds.Right,
    ABounds.Top + Width), 0, 0, [], 1);
  ACanvas.FillRect(RectF(ABounds.Left, ABounds.Bottom - Width,
    ABounds.Right, ABounds.Bottom), 0, 0, [], 1);
  if AColumn.Index = 0 then
    ACanvas.FillRect(RectF(ABounds.Left, ABounds.Top, ABounds.Left + Width,
      ABounds.Bottom), 0, 0, [], 1);
  if AColumn.Index >= AColumnCount - 1 then
    ACanvas.FillRect(RectF(ABounds.Right - Width, ABounds.Top,
      ABounds.Right, ABounds.Bottom), 0, 0, [], 1);
end;

procedure TFilePanelFrame.GridCellDraw(Sender: TObject; const Canvas: TCanvas; const Column: TColumn;
  const Bounds: TRectF; const Row: Integer; const Value: TValue; const State: TGridDrawStates);
var
  Icon: FMX.Graphics.TBitmap;
  Layout: TTextLayout;
  Prefix, Text: string;
  X, Side: Single;
  Marked, CursorActive, InactiveCursor: Boolean;
  Background, BaseBackground: TAlphaColor;
  FillBounds: TRectF;
  ValueBounds: TRectF;
  Saved: TCanvasSaveState;
  Spec: TFontSpec;
  TextColor: TAlphaColor;
begin
  if (Row < 0) or (Row >= Length(FDetails)) then
    Exit;
  Marked := (Row < Length(FMarks)) and FMarks[Row];
  Spec := FontSpecForFile(GetCurrentUiFonts, FDetails[Row].Extension,
    FDetails[Row].IsFolder);
  if (Spec.Color <> 0) and
    (not FAppearance.DarkTheme or not IsDarkFontColor(Spec.Color)) then
    TextColor := Spec.Color
  else
    TextColor := FAppearance.TextColor;
  if (Row = FCursor) and (FAppearance.CursorTextColor <> 0) then
    TextColor := FAppearance.CursorTextColor;
  if (Row = FCursor) and FAppearance.InverseCursor and
    FAppearance.UseSystemCursor then
    TextColor := SystemColorValue(COLOR_HIGHLIGHTTEXT);
  Text := Value.ToString;
  if Row = FCursor then
  begin
    CursorActive := (not Assigned(FPresenter)) or FPresenter.IsActive;
    InactiveCursor := not CursorActive;
    BaseBackground := FDetails[Row].Background;
    if (BaseBackground and $FF000000) = 0 then
      if Odd(Row) then
        BaseBackground := FAppearance.AlternateBackgroundColor
      else
        BaseBackground := FAppearance.BackgroundColor;
    if InactiveCursor and not Marked and FAppearance.InverseCursor then
      Background := CursorBackgroundColor(FAppearance, BaseBackground, True)
    else
    begin
      Background := FileRowBackground(FDetails[Row].Background, Marked,
        CursorActive, FAppearance);
      if Background = 0 then
        if Odd(Row) then
          Background := FAppearance.AlternateBackgroundColor
        else
          Background := FAppearance.BackgroundColor;
    end;
    if FAppearance.InverseCursor and FAppearance.UseSystemCursor then
      Background := SystemColorValue(COLOR_HIGHLIGHT);
    FillBounds := Bounds;
    if Row = FCursor then
      FillBounds.Inflate(3, 3);
    Saved := Canvas.SaveState;
    try
      Canvas.Fill.Kind := TBrushKind.Solid;
      Canvas.Fill.Color := BaseBackground;
      Canvas.FillRect(FillBounds, 0, 0, [], 1);
      Canvas.Fill.Color := Background;
      Canvas.FillRect(FillBounds, 0, 0, [], 1);
    finally
      Canvas.RestoreState(Saved);
    end;
  end;
  Saved := Canvas.SaveState;
  try
    if Text <> '' then
    begin
      if Marked then
      begin
        Canvas.Fill.Color := FAppearance.SelectedTextColor;
        ApplyCanvasFont(Canvas, Spec);
        if FAppearance.SelectedTextBold then
          Canvas.Font.Style := Canvas.Font.Style + [TFontStyle.fsBold]
        else
          Canvas.Font.Style := Canvas.Font.Style - [TFontStyle.fsBold];
      end
      else
      begin
        Canvas.Fill.Color := TextColor;
        ApplyCanvasFont(Canvas, Spec);
      end;
      ValueBounds := FileDetailValueBounds(Bounds, SortColumn(Column),
        FileFormatAlignValues);
      if FileDetailValueAlignsTrailing(SortColumn(Column), FileFormatAlignValues) then
        Canvas.FillText(ValueBounds, Text, False, 1, [], TTextAlign.Trailing,
          TTextAlign.Center)
      else
        Canvas.FillText(ValueBounds, Text, False, 1, [], TTextAlign.Leading,
          TTextAlign.Center);
    end;
  finally
    Canvas.RestoreState(Saved);
  end;
  if Row = FCursor then
    DrawCursorBorder(Canvas, Column, FillBounds, FAppearance,
      DetailGrid.ColumnCount, InactiveCursor);
  if Column <> NameColumn then
    Exit;
  if Marked then
    Prefix := '+ '
  else
    Prefix := '  ';
  Layout := TTextLayoutManager.DefaultTextLayout.Create;
  try
    Layout.Font.Family := Spec.Name;
    Layout.Font.Size := Spec.Size;
    Layout.Font.Style := [];
    if Spec.Bold then
      Layout.Font.Style := Layout.Font.Style + [TFontStyle.fsBold];
    if Spec.Italic then
      Layout.Font.Style := Layout.Font.Style + [TFontStyle.fsItalic];
    Layout.WordWrap := False;
    Layout.Text := Prefix;
    X := Bounds.Left + Layout.TextWidth;
  finally
    Layout.Free;
  end;
  Side := FSettings.IconSize;
  if (Side < 12) or (Side > 32) then
    Side := 16;
  if Side > Bounds.Height then
    Side := Bounds.Height;
  if FDetails[Row].Warning then
  begin
    DrawFileWarningIcon(Canvas, Bounds, X, Side, DetailGrid.TextSettings.Font);
    Exit;
  end;
  Icon := RowIcon(FDetails[Row]);
  if not Assigned(Icon) or Icon.IsEmpty then
    Exit;
  Canvas.DrawBitmap(Icon, TRectF.Create(0, 0, Icon.Width, Icon.Height),
    RectF(X, Bounds.Top + (Bounds.Height - Side) / 2,
      X + Side, Bounds.Top + (Bounds.Height + Side) / 2), 1);
end;
procedure DrawFileWarningIcon(const ACanvas: TCanvas; const ABounds: TRectF;
  ALeft, ASide: Single; AFont: TFont);
var
  Badge: TRectF;
  Saved: TCanvasSaveState;
begin
  Badge := RectF(ALeft, ABounds.Top + (ABounds.Height - ASide) / 2,
    ALeft + ASide, ABounds.Top + (ABounds.Height + ASide) / 2);
  Saved := ACanvas.SaveState;
  try
    ACanvas.Fill.Kind := TBrushKind.Solid;
    ACanvas.Fill.Color := TAlphaColors.White;
    ACanvas.FillRect(Badge, 2.5, 2.5, AllCorners, 1);
    ACanvas.Fill.Color := $FFD32F2F;
    if Assigned(AFont) then
      ACanvas.Font.Assign(AFont);
    ACanvas.Font.Size := 11;
    ACanvas.Font.Style := [TFontStyle.fsBold];
    ACanvas.FillText(Badge, '!', False, 1, [], TTextAlign.Center, TTextAlign.Center);
  finally
    ACanvas.RestoreState(Saved);
  end;
end;

function TFilePanelFrame.RowIcon(const ARow: TFileDetailRow): FMX.Graphics.TBitmap;
var
  FullName, FullPath, CacheKey, Extension: string;
  PerFile: Boolean;
begin
  Result := nil;
  if (ARow.Icon = riNone) or not Assigned(FPresenter) or (ARow.Name = '..') then
    Exit;
  if ARow.Icon = riGeneric then
  begin
    CacheKey := 'generic';
    if FIconCache.TryGetValue(CacheKey, Result) then
      Exit;
    Result := FMX.Graphics.TBitmap.Create(32, 32);
    if not LoadGenericFileIcon(Result) then
    begin
      Result.Free;
      Result := nil;
    end;
    FIconCache.AddOrSetValue(CacheKey, Result);
    Exit;
  end;
  if ARow.Icon = riFolder then
  begin
    FullPath := TPath.Combine(FPresenter.CurrentLocation.Path, ARow.Name);
    CacheKey := 'folder:' + LowerCase(ARow.Name);
  end
  else if ARow.Icon = riFolderGeneric then
  begin
    CacheKey := 'folder-generic';
    if FIconCache.TryGetValue(CacheKey, Result) then
      Exit;
    Result := FMX.Graphics.TBitmap.Create(32, 32);
    if not LoadStockIcon(3, Result) then
    begin
      Result.Free;
      Result := nil;
    end;
    FIconCache.AddOrSetValue(CacheKey, Result);
    Exit;
  end
  else
  begin
    if ARow.Extension <> '' then
      FullName := ARow.Name + '.' + ARow.Extension
    else
      FullName := ARow.Name;
    FullPath := TPath.Combine(FPresenter.CurrentLocation.Path, FullName);
    Extension := LowerCase(ARow.Extension);
    PerFile := IsPerFileIconExtension(Extension);
    if PerFile then
      CacheKey := 'path:' + FullPath
    else
      CacheKey := 'ext:' + Extension;
  end;
  if FIconCache.TryGetValue(CacheKey, Result) then
    Exit;
  Result := FMX.Graphics.TBitmap.Create(32, 32);
  if not LoadDriveIcon(FullPath, Result) then
  begin
    Result.Free;
    Result := nil;
  end;
  FIconCache.AddOrSetValue(CacheKey, Result);
end;

procedure TFilePanelFrame.FitBriefColumn(Sender: TObject);
var
  Width: Single;
begin
  if FSettings.Detailed or not Assigned(NameColumn) then
    Exit;
  Width := DetailGrid.ViewportSize.Width;
  if (Width > 0) and (NameColumn.Width <> Width) then
    NameColumn.Width := Width;
end;

procedure TFilePanelFrame.GridChanged(Sender: TObject);
begin
  if FUpdating or not Assigned(FPresenter) then
    Exit;
  FCursor := DetailGrid.Row;
  FPresenter.TrackCursor(FCursor);
  DetailGrid.Repaint;
end;

procedure TFilePanelFrame.ConfigureFileActions(const AActions: IActionDispatcher;
  const APanelId, AClipboardCaption: string);
begin
  FActions := AActions;
  FPanelId := APanelId;
  SaveClipboardItem.Text := AClipboardCaption;
end;

procedure TFilePanelFrame.ApplyContextMenuItem(AItem: TMenuItem;
  const ALanguage: IUiLanguage);
const
  Captions: array[0..19] of record Name, Key: string; end = (
    (Name: 'ContextPlacesItem'; Key: 'menu.places'),
    (Name: 'ContextPlaceDesktop'; Key: 'menu.desktop'),
    (Name: 'ContextPlaceDocuments'; Key: 'menu.documents'),
    (Name: 'ContextPlaceDownloads'; Key: 'menu.downloads'),
    (Name: 'ContextPlaceWindows'; Key: 'menu.windowsfolder'),
    (Name: 'ContextPlaceThisPc'; Key: 'menu.thispc'),
    (Name: 'ContextPlaceRecycleBin'; Key: 'menu.recyclebin'),
    (Name: 'ContextPlaceControlPanel'; Key: 'menu.controlpanel'),
    (Name: 'ContextPlacePrinters'; Key: 'menu.printers'),
    (Name: 'ContextPlaceFonts'; Key: 'menu.fonts'),
    (Name: 'ContextPlaceNetwork'; Key: 'menu.networkplaces'),
    (Name: 'SaveClipboardItem'; Key: 'menu.saveclipboard'),
    (Name: 'ContextUncItem'; Key: 'menu.copyuncpaths'),
    (Name: 'ContextOpenWithItem'; Key: 'context.open_with'),
    (Name: 'ContextOpenArchiveItem'; Key: 'context.open_archive'),
    (Name: 'ContextRunAsItem'; Key: 'context.run_as_admin'),
    (Name: 'ContextRunAsUserItem'; Key: 'menu.runasuser'),
    (Name: 'ContextPropertiesItem'; Key: 'menu.properties'),
    (Name: 'ContextAttributesItem'; Key: 'menu.attributes'),
    (Name: 'ContextPermissionsItem'; Key: 'menu.permissions'));
var
  Index: Integer;
  Child: TMenuItem;
begin
  for Index := 0 to High(Captions) do
    if AItem.Name = Captions[Index].Name then
    begin
      AItem.Text := UiText(ALanguage, Captions[Index].Key, AItem.Text);
      Break;
    end;
  for Index := 0 to AItem.ItemsCount - 1 do
  begin
    Child := AItem.Items[Index];
    ApplyContextMenuItem(Child, ALanguage);
  end;
end;

procedure TFilePanelFrame.ApplyLanguage(const ALanguage: IUiLanguage);
var
  Index: Integer;
begin
  FLanguage := ALanguage;
  FFilterLanguage := ALanguage;
  ReturnToFilesButton.Text := UiText(ALanguage, 'search.return_to_files', 'Return to files');
  RefreshButton.Text := UiText(ALanguage, 'panel.refresh', 'Refresh');
  RefreshButton.Hint := UiText(ALanguage, 'panel.refresh.hint',
    'Reread the file list in the current folder');
  ClearFilterButton.Text := UiText(ALanguage, 'panel.filter.clear', 'Clr');
  ClearFilterButton.Hint := UiText(ALanguage, 'panel.filter.clear.hint',
    'Clear the file filter');
  FilterPresetButton.Text := UiText(ALanguage, 'panel.filter.preset', 'Preset');
  FilterToggleButton.Hint := UiText(ALanguage, 'panel.filter.toggle', 'Filter');
  ColumnsToggleButton.Hint := UiText(ALanguage, 'panel.columns.toggle',
    'Column settings');
  PathToggleButton.Hint := UiText(ALanguage, 'panel.path.toggle', 'Path breadcrumbs');
  AddressEdit.TextPrompt := UiText(ALanguage, 'panel.path.placeholder', 'Folder path');
  AddressHistoryButton.Hint := UiText(ALanguage, 'panel.history.hint',
    'Recent folders (Ctrl+Down)');
  NameColumn.Header := UiText(ALanguage, 'panel.column.name', 'Name');
  ExtensionColumn.Header := UiText(ALanguage, 'panel.column.type', 'Type');
  SizeColumn.Header := UiText(ALanguage, 'panel.column.size', 'Size');
  ModifiedColumn.Header := UiText(ALanguage, 'panel.column.modified', 'Date');
  FileIconsCheck.Text := UiText(ALanguage, 'panel.file_icons', 'File icons');
  FolderIconsCheck.Text := UiText(ALanguage, 'panel.folder_icons', 'Folder icons');
  ExtensionCheck.Text := UiText(ALanguage, 'panel.extension', 'Extension');
  SizeCheck.Text := UiText(ALanguage, 'panel.bytes', 'Bytes');
  ModifiedCheck.Text := UiText(ALanguage, 'panel.modified', 'Modified');
  if FSettings.Detailed then
    ModeButton.Text := UiText(ALanguage, 'panel.mode.details', 'Details')
  else
    ModeButton.Text := UiText(ALanguage, 'panel.mode.brief', 'Brief');
  DropCopyItem.Text := UiText(ALanguage, 'drop.copy', 'Copy');
  DropMoveItem.Text := UiText(ALanguage, 'drop.move', 'Move');
  DropShortcutItem.Text := UiText(ALanguage, 'drop.shortcut', 'Create shortcut');
  for Index := 0 to FileContextMenu.ItemsCount - 1 do
    ApplyContextMenuItem(FileContextMenu.Items[Index], ALanguage);
  if Assigned(FPresenter) then
    FPresenter.SetLanguage(ALanguage);
end;

procedure TFilePanelFrame.ConfigureSystemContextMenu(const AService: ISystemContextMenu);
begin
  FSystemContextMenu := AService;
end;

procedure TFilePanelFrame.ShowSystemMenuFromKeyboard;
begin
  ShowSystemContextMenu(False, DetailGrid.Width / 2, DetailGrid.Height / 2);
end;

procedure TFilePanelFrame.ShowSystemContextMenu(ABackground: Boolean; AX, AY: Single);
var
  Targets: TContextMenuTargets;
  ScreenPoint: TPointF;
  Outcome: TOperationOutcome;
begin
  if not Assigned(FSystemContextMenu) or not Assigned(FPresenter) then
    Exit;
  Targets := ResolveContextMenuTargets(FPresenter.SelectedEntries, FPresenter.CurrentLocation,
    ABackground);
  ScreenPoint := DetailGrid.LocalToScreen(PointF(AX, AY));
  Outcome := FSystemContextMenu.Show(Targets.Locations, Targets.Background,
    Round(ScreenPoint.X), Round(ScreenPoint.Y));
  if Outcome.Status = osSucceeded then
    FPresenter.Refresh
  else if Outcome.Status = osUnavailable then
    ShowFileContextMenu(AX, AY)
  else if Outcome.MessageText <> '' then
    ShowStatus(Outcome.MessageText);
end;

procedure TFilePanelFrame.ShowFileContextMenu(AX, AY: Single);
var
  ScreenPoint: TPointF;
  Entry: TFileEntry;
begin
  if not Assigned(FileContextMenu) then
    Exit;
  ContextOpenArchiveItem.Visible := Assigned(FPresenter) and
    FPresenter.TryCursorEntry(Entry) and not Entry.IsDirectory and
    IsArchiveFileLocation(Entry.Location.Path);
  ScreenPoint := DetailGrid.LocalToScreen(PointF(AX, AY));
  FileContextMenu.Popup(Round(ScreenPoint.X), Round(ScreenPoint.Y));
end;

procedure TFilePanelFrame.ContextHoldTimerTick(Sender: TObject);
begin
  if not FHoldTracking or not Assigned(FRightHold) then
  begin
    ContextHoldTimer.Enabled := False;
    Exit;
  end;
  if FRightHold.Due(GetTickCount) then
  begin
    ContextHoldTimer.Enabled := False;
    if not FHoldPopupDetached then
    begin
      DetailGrid.PopupMenu := nil;
      FHoldPopupDetached := True;
    end;
  end;
end;

procedure TFilePanelFrame.SaveClipboardClick(Sender: TObject);
var
  Binding: TSkinBinding;
  Output: TNoOutput;
  Outcome: TOperationOutcome;
begin
  if not Assigned(FActions) or not Assigned(FPresenter) then
    Exit;
  Binding := Default(TSkinBinding);
  Binding.Source := FPanelId;
  Outcome := FActions.Invoke(SaveClipboardCommandId, Binding, Default(TOperationContext), Output);
  if Outcome.Status = osSucceeded then
    FPresenter.Refresh;
  ShowStatus(Outcome.MessageText);
end;

procedure TFilePanelFrame.InvokeContextCommand(const ACommandId: string);
var
  Binding: TSkinBinding;
  Output: TNoOutput;
  Outcome: TOperationOutcome;
begin
  if not Assigned(FActions) or not Assigned(FPresenter) then
    Exit;
  Binding := Default(TSkinBinding);
  Binding.CommandId := ACommandId;
  Binding.Source := FPanelId;
  Outcome := FActions.Invoke(ACommandId, Binding, Default(TOperationContext), Output);
  ShowStatus(Outcome.MessageText);
end;

procedure TFilePanelFrame.ContextOpenWithClick(Sender: TObject);
begin
  InvokeContextCommand(OpenWithCommandId);
end;

procedure TFilePanelFrame.ContextOpenArchiveClick(Sender: TObject);
var
  Entry: TFileEntry;
begin
  if Assigned(FPresenter) and FPresenter.TryCursorEntry(Entry) and
    (not Entry.IsDirectory) and IsArchiveFileLocation(Entry.Location.Path) then
    FPresenter.Navigate(Entry.Location.Path);
end;

procedure TFilePanelFrame.ContextRunAsClick(Sender: TObject);
begin
  InvokeContextCommand(RunAsCommandId);
end;

procedure TFilePanelFrame.ContextRunAsUserClick(Sender: TObject);
begin
  InvokeContextCommand(RunAsUserCommandId);
end;

procedure TFilePanelFrame.ContextPropertiesClick(Sender: TObject);
begin
  InvokeContextCommand(ShowPropertiesCommandId);
end;

procedure TFilePanelFrame.ContextAttributesClick(Sender: TObject);
begin
  InvokeContextCommand(SetAttributesCommandId);
end;

procedure TFilePanelFrame.ContextPermissionsClick(Sender: TObject);
begin
  if Assigned(FOnPermissions) and Assigned(FPresenter) then
    FOnPermissions(FPresenter.SelectedLocations);
end;

procedure TFilePanelFrame.ContextUncClick(Sender: TObject);
begin
  InvokeContextCommand(CopyUncPathsCommandId);
end;

procedure TFilePanelFrame.ContextPlaceClick(Sender: TObject);
const
  PlaceKinds: array[1..10] of string = ('desktop', 'documents', 'downloads', 'windows',
    'thispc', 'recyclebin', 'controlpanel', 'printers', 'fonts', 'network');
var
  Tag: Integer;
begin
  if not Assigned(FOnOpenPlace) or not (Sender is TMenuItem) then
    Exit;
  Tag := TMenuItem(Sender).Tag;
  if (Tag >= Low(PlaceKinds)) and (Tag <= High(PlaceKinds)) then
    FOnOpenPlace(PlaceKinds[Tag]);
end;

procedure TFilePanelFrame.GridMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Single);
var
  RowIndex: Integer;
begin
  if not Assigned(FPresenter) then
    Exit;
  FPresenter.Activate;
  RowIndex := DetailGrid.RowByPoint(X, Y);
  FTransferDrag.Cancel;
  if RowIndex >= 0 then
    FPresenter.SelectionPresenter.HandleMouse(MouseGesture(Button, Shift), RowIndex);
  if ((Button = TMouseButton.mbLeft) or (Button = TMouseButton.mbRight)) and (RowIndex >= 0) then
    FTransferDrag.Arm(FPresenter.DragLocations(RowIndex),
      DragKindFromModifiers(ssCtrl in Shift, ssShift in Shift, fdkCopy),
      FPanelId, DetailGrid, X, Y, Button = TMouseButton.mbRight,
      FPresenter.DragFolder(RowIndex));
  if Button = TMouseButton.mbRight then
  begin
    FContextUseAppMenu := ssCtrl in Shift;
    FContextSelectionOnly := (ssAlt in Shift) and not (ssCtrl in Shift);
    DetailGrid.PopupMenu := nil;
    FRightHold.Start(Round(X), Round(Y), GetTickCount);
    FHoldTracking := True;
    FHoldBackground := RowIndex < 0;
    FHoldPopupDetached := False;
    ContextHoldTimer.Enabled := True;
  end
  else
  begin
    FRightHold.Cancel;
    FHoldTracking := False;
    FHoldPopupDetached := False;
    ContextHoldTimer.Enabled := False;
  end;
end;

procedure TFilePanelFrame.FilterKeyDown(Sender: TObject; var Key: Word; var KeyChar: WideChar;
  Shift: TShiftState);
begin
  if (Key <> vkReturn) or not Assigned(FPresenter) then
    Exit;
  ApplyFilter(FilterEdit.Text);
  Key := 0;
  KeyChar := #0;
end;

procedure TFilePanelFrame.ShowStatus(const AMessage: string);
begin
  if Assigned(FStatus) then
    FStatus.ShowMessage(AMessage);
end;

procedure TFilePanelFrame.ShowPanelBars(APathVisible, AStatusVisible: Boolean);
begin
  FPathBarVisible := APathVisible;
  StatusSlot.Visible := AStatusVisible;
  ApplyChromeVisibility;
end;

procedure TFilePanelFrame.ApplyChromeVisibility;
begin
  AddressScroll.Visible := FPathBarVisible;
  ReturnToFilesButton.Visible := FSearchActive;
  FilterToggleButton.Visible := PanelChromeButtonVisible(FPathBarVisible);
  ColumnsToggleButton.Visible := PanelChromeButtonVisible(FPathBarVisible);
  PathToggleButton.Visible := PanelChromeButtonVisible(FPathBarVisible);
  FilterToggleButton.Enabled := not FSearchActive;
  ColumnsToggleButton.Enabled := not FSearchActive;
  PathToggleButton.Enabled := not FSearchActive;
  // FMX inserts a newly visible aligned control at the top of its strip, so
  // reveal the panels from bottom to top to keep columns directly above the grid.
  FilterPanel.Visible := False;
  ColumnsScroll.Visible := False;
  CrumbScroll.Visible := False;
  if PanelChromeVisible(FChrome, pcColumns, FPathBarVisible, FSearchActive) then
    ColumnsScroll.Visible := True;
  if PanelChromeVisible(FChrome, pcPath, FPathBarVisible, FSearchActive) then
    CrumbScroll.Visible := True;
  if PanelChromeVisible(FChrome, pcFilter, FPathBarVisible, FSearchActive) then
    FilterPanel.Visible := True;
  FilterToggleButton.IsPressed := pcFilter in FChrome;
  ColumnsToggleButton.IsPressed := pcColumns in FChrome;
  PathToggleButton.IsPressed := pcPath in FChrome;
  if Assigned(FAddressScroll) then
    FAddressScroll.Refresh;
  if ColumnsScroll.Visible and Assigned(FColumnsScroll) then
    FColumnsScroll.Refresh;
end;

procedure TFilePanelFrame.ChromeToggleClick(Sender: TObject);
begin
  FChrome := TogglePanelChrome(FChrome, TPanelChromePart(TControl(Sender).Tag));
  ApplyChromeVisibility;
end;

procedure TFilePanelFrame.UpdateRowCaption(AIndex: Integer);
var
  Caption: string;
  Row: TFileDetailRow;
begin
  if (AIndex < 0) or (AIndex > High(FDetails)) then
    Exit;
  Row := FDetails[AIndex];
  if not FSettings.Detailed and (AIndex < Length(FBriefNames)) then
    Row.Name := FBriefNames[AIndex];
  Caption := RowCaption(Row, (AIndex < Length(FMarks)) and FMarks[AIndex]);
  DetailGrid.Cells[0, AIndex] := Caption;
end;

procedure TFilePanelFrame.UpdateRowCaptions;
var
  Index: Integer;
begin
  for Index := 0 to High(FDetails) do
    UpdateRowCaption(Index);
end;

procedure TFilePanelFrame.ShowMarks(const AMarks: TArray<Boolean>; ACursor: Integer);
var
  Index: Integer;
begin
  FUpdating := True;
  FMarks := AMarks;
  FCursor := ACursor;
  DetailGrid.BeginUpdate;
  try
    if Length(FShownMarks) <> Length(AMarks) then
      UpdateRowCaptions
    else
      for Index := 0 to High(AMarks) do
        if FShownMarks[Index] <> AMarks[Index] then
          UpdateRowCaption(Index);
    FShownMarks := Copy(AMarks);
    DetailGrid.Row := ACursor;
    if FPendingTopRestore then
    begin
      DetailGrid.TopRow := FPendingTopRow;
      FPendingTopRestore := False;
    end;
  finally
    DetailGrid.EndUpdate;
    FUpdating := False;
  end;
  DetailGrid.Repaint;
end;

procedure TFilePanelFrame.ShowMaskPrompt(AVisible: Boolean);
var
  Dialog: TSelectionMaskForm;
  Mode: TSelectionMaskMode;
begin
  if not AVisible or not Assigned(FPresenter) or not SelectionMaskDialogEnabled then
    Exit;
  if FPresenter.SelectionPresenter.MaskClearing then
    Mode := smmClear
  else
    Mode := smmMark;
  Dialog := TSelectionMaskForm.Create(Self);
  try
    Dialog.Attach(FFilterLanguage, Mode, FFilterPresets, FLastMask, FLastMaskScope);
    if Dialog.ShowModal = mrOk then
    begin
      FLastMask := Dialog.SelectedMask;
      FLastMaskScope := Dialog.SelectedScope;
      FPresenter.SelectionPresenter.ApplyMask(FLastMask, FLastMaskScope);
    end
    else
      FPresenter.SelectionPresenter.CancelMask;
  finally
    Dialog.Free;
  end;
end;

procedure TFilePanelFrame.ShowSelectionError(const AMessage: string);
begin
  if Assigned(FStatus) then
    FStatus.ShowMessage(AMessage);
end;

procedure TFilePanelFrame.FolderDragMove(Sender: TObject; Shift: TShiftState; X, Y: Single);
begin
  if ssLeft in Shift then
  begin
    FTransferDrag.Move(X, Y);
  end
  else if ssRight in Shift then
  begin
    if FHoldTracking and not FHoldPopupDetached then
    begin
      FRightHold.Move(Round(X), Round(Y));
      if not FRightHold.Active then
      begin
        FHoldTracking := False;
        ContextHoldTimer.Enabled := False;
      end;
    end;
    // A long press before the movement does not matter: moving means dragging.
    FTransferDrag.Move(X, Y);
  end
  else
  begin
    FTransferDrag.Cancel;
    if FHoldTracking and not FHoldPopupDetached then
    begin
      FRightHold.Cancel;
      FHoldTracking := False;
      ContextHoldTimer.Enabled := False;
    end;
  end;
end;

procedure TFilePanelFrame.GridMouseUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Single);
var
  Background: Boolean;
begin
  if Button = TMouseButton.mbLeft then
  begin
    if SingleClickOpen and FTransferDrag.IsArmed and
      (DetailGrid.RowByPoint(X, Y) >= 0) then
      FPresenter.OpenSelected;
    FTransferDrag.Cancel;
  end
  else if Button = TMouseButton.mbRight then
  begin
    FTransferDrag.Cancel;
    if not FHoldTracking then
      Exit;
    FHoldTracking := False;
    ContextHoldTimer.Enabled := False;
    FRightHold.Release(GetTickCount);
    FHoldPopupDetached := False;
    Background := FHoldBackground;
    if FContextUseAppMenu then
      ShowFileContextMenu(X, Y)
    else if not FContextSelectionOnly then
      ShowSystemContextMenu(Background, X, Y);
  end;
end;

procedure TFilePanelFrame.GridMouseWheel(Sender: TObject; Shift: TShiftState;
  WheelDelta: Integer; var Handled: Boolean);
const
  RowsPerNotch = 3;
var
  Notches, Target: Integer;
begin
  if WheelDelta = 0 then
    Exit;
  Notches := WheelDelta div 120;
  if Notches = 0 then
  begin
    if WheelDelta > 0 then
      Notches := 1
    else
      Notches := -1;
  end;
  Target := DetailGrid.TopRow - Notches * RowsPerNotch;
  if Target < 0 then
    Target := 0
  else if Target > DetailGrid.RowCount - 1 then
    Target := DetailGrid.RowCount - 1;
  if Target < 0 then
    Target := 0;
  if Target <> DetailGrid.TopRow then
    DetailGrid.TopRow := Target;
  Handled := True;
end;

procedure TFilePanelFrame.GridDragOver(Sender: TObject; const Data: TDragObject;
  const Point: TPointF; var Operation: TDragOperation);
var
  Request: TFileDragRequest;
begin
  Operation := TDragOperation.None;
  if not Assigned(FOnDropFiles) or not Assigned(FPresenter) or not TryFileDrag(Data, Request) then
    Exit;
  if not CanDropInPanel(Request, FPanelId, FPresenter.CurrentLocation) then
    Exit;
  if Request.Kind = fdkMove then
    Operation := TDragOperation.Move
  else
    Operation := TDragOperation.Copy;
end;

procedure TFilePanelFrame.GridDragDrop(Sender: TObject; const Data: TDragObject;
  const Point: TPointF);
var
  Request: TFileDragRequest;
  Destination: TFileLocation;
begin
  if not Assigned(FOnDropFiles) or not Assigned(FPresenter) then
    Exit;
  if not TryFileDrag(Data, Request) then
    Exit;
  Destination := FPresenter.CurrentLocation;
  if not CanDropInPanel(Request, FPanelId, Destination) then
    Exit;
  if Request.RightButton then
  begin
    FDropRequest := Request;
    FDropDestination := Destination;
    QueueDropMenu(Point);
    Exit;
  end;
  FOnDropFiles(Request, FPanelId, Destination);
end;

{ The drop arrives inside the OLE drag loop, where a modal menu would keep the
  drag and the mouse capture alive, so the menu opens after the loop returns. }
procedure TFilePanelFrame.QueueDropMenu(const APoint: TPointF);
var
  ScreenPoint: TPointF;
begin
  ScreenPoint := DetailGrid.LocalToScreen(APoint);
  TThread.ForceQueue(nil,
    procedure
    begin
      if Assigned(FOnDropMenu) then
        FOnDropMenu(ScreenPoint)
      else
        DropMenu.Popup(Round(ScreenPoint.X), Round(ScreenPoint.Y));
    end);
end;

procedure TFilePanelFrame.CancelRightHold;
begin
  FRightHold.Cancel;
  FHoldTracking := False;
  FHoldPopupDetached := False;
  ContextHoldTimer.Enabled := False;
end;

procedure TFilePanelFrame.DoDrop(const AKind: TFileDragKind);
var
  Request: TFileDragRequest;
  Destination: TFileLocation;
begin
  Request := FDropRequest;
  Request.Kind := AKind;
  Destination := FDropDestination;
  FDropRequest := Default(TFileDragRequest);
  FDropDestination := Default(TFileLocation);
  if Assigned(FOnDropFiles) then
    FOnDropFiles(Request, FPanelId, Destination);
end;

procedure TFilePanelFrame.DropCopyItemClick(Sender: TObject);
begin
  DoDrop(fdkCopy);
end;

procedure TFilePanelFrame.DropMoveItemClick(Sender: TObject);
begin
  DoDrop(fdkMove);
end;

procedure TFilePanelFrame.DropShortcutItemClick(Sender: TObject);
begin
  DoDrop(fdkShortcut);
end;

procedure TFilePanelFrame.AddressKeyDown(Sender: TObject; var Key: Word; var KeyChar: WideChar;
  Shift: TShiftState);
begin
  if (Key = vkReturn) and Assigned(FPresenter) then
  begin
    FPresenter.Navigate(AddressEdit.Text);
    Key := 0;
    KeyChar := #0;
  end
  else if (Key = vkTab) and (Shift = []) then
  begin
    if CompleteAddressPath then
    begin
      Key := 0;
      KeyChar := #0;
    end;
  end
  else if (Key = vkDown) and (ssCtrl in Shift) then
  begin
    ShowAddressHistory;
    Key := 0;
    KeyChar := #0;
  end;
end;

function TFilePanelFrame.CompleteAddressPath: Boolean;
var
  Text, DirPart, Prefix: string;
  Search: TSearchRec;
  Match: string;
  Count: Integer;
begin
  Result := False;
  if not AddressAutoCompleteEnabled then
    Exit;
  if not Assigned(FPresenter) then
    Exit;
  Text := Trim(AddressEdit.Text);
  if Text = '' then
    Exit;
  DirPart := ExtractFileDir(Text);
  Prefix := ExtractFileName(Text);
  if DirPart = '' then
  begin
    DirPart := FPresenter.CurrentLocation.Path;
    Prefix := Text;
  end;
  if not TDirectory.Exists(DirPart) then
    Exit;
  Count := 0;
  Match := '';
  if System.SysUtils.FindFirst(IncludeTrailingPathDelimiter(DirPart) + '*', faAnyFile, Search) = 0 then
  try
    repeat
      if (Search.Name = '.') or (Search.Name = '..') then
        Continue;
      if not SameText(Copy(Search.Name, 1, Length(Prefix)), Prefix) then
        Continue;
      Inc(Count);
      if Count = 1 then
        Match := Search.Name
      else
        Break;
    until System.SysUtils.FindNext(Search) <> 0;
  finally
    System.SysUtils.FindClose(Search);
  end;
  if Count <> 1 then
    Exit;
  AddressEdit.Text := IncludeTrailingPathDelimiter(DirPart) + Match;
  AddressEdit.CaretPosition := Length(AddressEdit.Text);
  Result := True;
end;

procedure TFilePanelFrame.ListKeyDown(Sender: TObject; var Key: Word; var KeyChar: WideChar;
  Shift: TShiftState);
begin
  if not Assigned(FPresenter) then
    Exit;
  if (Key = vkEscape) and (Shift = []) then
  begin
    if (FLastEscapeTick <> 0) and (GetTickCount - FLastEscapeTick <= 600) then
    begin
      FLastEscapeTick := 0;
      FPresenter.SelectionPresenter.HandleCommand('selection.clear-all');
      Key := 0;
      KeyChar := #0;
      Exit;
    end;
    FLastEscapeTick := GetTickCount;
    Exit;
  end;
  if (Key = vkBack) and (Shift = []) then
    FPresenter.NavigateUp
  else if Key = vkReturn then
    FPresenter.OpenSelected
  else if not FPresenter.SelectionPresenter.HandleKey(ShortcutName(Key, Shift)) then
    Exit;
  Key := 0;
  KeyChar := #0;
end;

procedure TFilePanelFrame.PanelEntered(Sender: TObject);
begin
  if Assigned(FPresenter) then
    FPresenter.Activate;
end;

procedure TFilePanelFrame.ListOpened(Sender: TObject);
begin
  if Assigned(FPresenter) then
    FPresenter.OpenSelected;
end;

procedure TFilePanelFrame.ShowSearchMode(AActive: Boolean);
begin
  FSearchActive := AActive;
  AddressEdit.ReadOnly := AActive;
  if AActive and FilterEdit.DroppedDown then
    FilterEdit.CloseDropDown;
  ApplyChromeVisibility;
end;

procedure TFilePanelFrame.ReturnToFilesClick(Sender: TObject);
begin
  FPresenter.ReturnToFiles;
  FocusFileList;
end;

procedure TFilePanelFrame.RefreshClick(Sender: TObject);
begin
  if Assigned(FPresenter) then
  begin
    FPresenter.Activate;
    FPresenter.Refresh;
  end;
end;

end.
