unit FF2P.Fmx.QuickFolders;

interface

uses
  System.Classes,
  System.SysUtils,
  System.Math,
  System.Types,
  System.UITypes,
  System.Generics.Collections,
  FMX.Types,
  FMX.Controls,
  FMX.Forms,
  FMX.Layouts,
  FMX.StdCtrls,
  FMX.Menus,
  FMX.TextLayout,
  FF2P.Core.Bookmarks,
  FF2P.Presentation.Bookmarks,
  FF2P.Presentation.Copy,
  FF2P.Presentation.Language,
  FF2P.Presentation.Skin,
  FF2P.Fmx.FrameHost,
  FF2P.Fmx.AppFonts,
  FF2P.Fmx.DriveButton,
  FF2P.Fmx.StripScroll;

type
  TQuickBookmarkStoreFactory = reference to function(const AId: string): IBookmarkStore;

  TQuickFoldersFrame = class(TFrame, IBookmarksView)
    FolderScroll: THorzScrollBox;
    FolderButtons: TFlowLayout;
    ClickTimer: TTimer;
    FolderMenu: TPopupMenu;
    RenameFolderItem: TMenuItem;
    procedure RenameFolderClick(Sender: TObject);
    procedure OpenPending(Sender: TObject);
    procedure ScrollResized(Sender: TObject);
  private
    FPresenter: TBookmarkPresenter;
    FScroll: THorizontalStripScroll;
    FButtons: TObjectList<TDriveButtonFrame>;
    FItems: TArray<TBookmark>;
    FOpenId, FRemoveId, FContextId: string;
    FVisibilityChanged: TProc<Boolean>;
    FLanguage: IUiLanguage;
    procedure OpenFolderMenu(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Single);
    procedure Pick(Sender: TObject);
    procedure CloseFolder(Sender: TObject);
    procedure RemovePending;
  public
    destructor Destroy; override;
    procedure Attach(APresenter: TBookmarkPresenter);
    procedure Pin(const APath: string);
    procedure BindVisibility(const AChanged: TProc<Boolean>);
    procedure BindStripHeight(const AChanged: TProc<Single>);
    procedure ShowBookmarks(const AItems: TArray<TBookmark>);
    procedure ShowBookmarkStatus(const AMessage: string);
    procedure ApplyLanguage(const ALanguage: IUiLanguage);
  end;

  TQuickFoldersFactory = class(TInterfacedObject, IFrameFactory)
  private
    FStore: TQuickBookmarkStoreFactory;
    FNavigate: TSkinOpenLocation;
    FLanguage: IUiLanguage;
  public
    constructor Create(const AStore: TQuickBookmarkStoreFactory;
      const ANavigate: TSkinOpenLocation; const ALanguage: IUiLanguage);
    function MakeFrame(const ASpec: TFrameSpec): TFrameInstance;
  end;

implementation

uses
  Winapi.Windows,
  FF2P.Presentation.Drives,
  FF2P.Fmx.FileOperationDialog;

{$R *.fmx}

destructor TQuickFoldersFrame.Destroy;
begin
  TThread.RemoveQueuedEvents(nil, RemovePending);
  FreeAndNil(FScroll);
  FButtons.Free;
  FPresenter.Free;
  inherited;
end;

procedure TQuickFoldersFrame.Attach(APresenter: TBookmarkPresenter);
begin
  FPresenter := APresenter;
  FButtons := TObjectList<TDriveButtonFrame>.Create;
  FScroll := THorizontalStripScroll.Create(FolderScroll, FolderButtons);
  ClickTimer.Interval := GetDoubleClickTime;
  FPresenter.Refresh;
end;

procedure TQuickFoldersFrame.Pin(const APath: string);
begin
  FPresenter.PinFolder(APath);
end;

procedure TQuickFoldersFrame.BindVisibility(const AChanged: TProc<Boolean>);
begin
  FVisibilityChanged := AChanged;
  if Assigned(FVisibilityChanged) then
    FVisibilityChanged(Visible);
end;

procedure TQuickFoldersFrame.ShowBookmarks(const AItems: TArray<TBookmark>);
const
  QuickFolderLabelPadding = 4;
  QuickFolderButtonMargin = 2;
  QuickFolderMinWidth = 80;
  QuickFolderMaxWidth = 200;
  QuickFolderButtonHeight = 24;
var
  Item: TBookmark;
  Template: TDriveButtonFrame;
  Metric: TTextLayout;
  Widths: TArray<Single>;
begin
  FItems := AItems;
  Visible := Length(AItems) > 0;
  if Assigned(FVisibilityChanged) then
    FVisibilityChanged(Visible);
  Widths := nil;
  FolderButtons.BeginUpdate;
  try
    FButtons.Clear;
    Metric := TTextLayoutManager.DefaultTextLayout.Create;
    try
      Metric.WordWrap := False;
      for Item in AItems do
      begin
        Template := TDriveButtonFrame.Create(nil);
        FButtons.Add(Template);
        Template.DriveCaption.Text := Item.Title;
        Template.DriveCaption.TextSettings.HorzAlign := TTextAlign.Center;
        Template.ChooseDrive.TagString := Item.Id;
        Template.ChooseDrive.Hint := Item.Address;
        Template.ChooseDrive.ShowHint := True;
        Template.ChooseDrive.OnMouseDown := OpenFolderMenu;
        Template.ChooseDrive.OnClick := Pick;
        Template.ChooseDrive.OnDblClick := CloseFolder;
        Template.DriveCaption.TextSettings.WordWrap := True;
        Template.Height := QuickFolderButtonHeight;
        Template.Parent := FolderButtons;
        Metric.Font.Assign(Template.DriveCaption.TextSettings.Font);
        Metric.Text := Item.Title;
        Template.Width := EnsureRange(DriveButtonWidth(Metric.TextWidth, QuickFolderLabelPadding,
          0), QuickFolderMinWidth, QuickFolderMaxWidth);
        Widths := Widths + [Template.Width];
      end;
    finally
      Metric.Free;
    end;
    FolderButtons.Width := DriveButtonsSpan(Widths);
  finally
    FolderButtons.EndUpdate;
  end;
  FScroll.Refresh;
end;

procedure TQuickFoldersFrame.BindStripHeight(const AChanged: TProc<Single>);
begin
  FScroll.BindHeight(AChanged);
end;

procedure TQuickFoldersFrame.ScrollResized(Sender: TObject);
begin
  if Assigned(FScroll) then
    FScroll.Refresh;
end;

procedure TQuickFoldersFrame.ShowBookmarkStatus(const AMessage: string);
begin
  Hint := AMessage;
  ShowHint := AMessage <> '';
end;

procedure TQuickFoldersFrame.ApplyLanguage(const ALanguage: IUiLanguage);
begin
  FLanguage := ALanguage;
  RenameFolderItem.Text := UiText(ALanguage, 'bookmark.rename', 'Rename');
end;

procedure TQuickFoldersFrame.OpenFolderMenu(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Single);
var
  Control: TControl;
  Cursor: TPointF;
begin
  if Button <> TMouseButton.mbRight then
    Exit;
  ClickTimer.Enabled := False;
  FOpenId := '';
  Control := TControl(Sender);
  FContextId := Control.TagString;
  Cursor := Control.LocalToScreen(PointF(X, Y));
  FolderMenu.Popup(Cursor.X, Cursor.Y);
end;

procedure TQuickFoldersFrame.RenameFolderClick(Sender: TObject);
var
  Index: Integer;
  Prompt: IFileNamePrompt;
  Name: string;
begin
  Index := BookmarkIndex(FItems, FContextId);
  if Index < 0 then
    Exit;
  Prompt := TFileCommandPrompt.Create(Self, FLanguage);
  if Prompt.AskName(UiText(FLanguage, 'bookmark.rename_quick',
    'Rename quick folder'), FItems[Index].Title, Name) then
    FPresenter.Rename(FContextId, Name);
end;

procedure TQuickFoldersFrame.Pick(Sender: TObject);
begin
  if TButton(Sender).TagString = FRemoveId then
    Exit;
  if (FOpenId <> '') and (FOpenId <> TButton(Sender).TagString) then
    OpenPending(nil);
  FOpenId := TButton(Sender).TagString;
  ClickTimer.Enabled := False;
  ClickTimer.Enabled := True;
end;

procedure TQuickFoldersFrame.OpenPending(Sender: TObject);
var
  Index: Integer;
begin
  ClickTimer.Enabled := False;
  Index := BookmarkIndex(FItems, FOpenId);
  FOpenId := '';
  if Index >= 0 then
    FPresenter.OpenLink(FItems[Index]);
end;

procedure TQuickFoldersFrame.CloseFolder(Sender: TObject);
begin
  ClickTimer.Enabled := False;
  FOpenId := '';
  FRemoveId := TButton(Sender).TagString;
  TThread.ForceQueue(nil, RemovePending);
end;

procedure TQuickFoldersFrame.RemovePending;
var
  Id: string;
begin
  Id := FRemoveId;
  FRemoveId := '';
  if Id <> '' then
    FPresenter.Remove(Id);
end;

constructor TQuickFoldersFactory.Create(const AStore: TQuickBookmarkStoreFactory;
  const ANavigate: TSkinOpenLocation; const ALanguage: IUiLanguage);
begin
  inherited Create;
  FStore := AStore;
  FNavigate := ANavigate;
  FLanguage := ALanguage;
end;

function TQuickFoldersFactory.MakeFrame(const ASpec: TFrameSpec): TFrameInstance;
var
  Frame: TQuickFoldersFrame;
begin
  Result := Default(TFrameInstance);
  Frame := TQuickFoldersFrame.Create(nil);
  try
    Frame.ApplyLanguage(FLanguage);
    Frame.TagString := ASpec.Id;
    Frame.Attach(TBookmarkPresenter.Create(ASpec.Id, Frame,
      TBookmarkManager.Create(FStore(ASpec.SkinId + '--' + ASpec.Id)), FNavigate,
      FLanguage));
    Result.View := Frame;
    ApplyFontToControlTree(Frame, GetCurrentUiFonts.QuickFolders);
    Result.BindStripHeight := Frame.BindStripHeight;
    Result.BindVisibility :=
      procedure(const AChanged: TProc<Boolean>)
      begin
        Frame.BindVisibility(AChanged);
      end;
    Result.PinFolder :=
      procedure(APath: string)
      begin
        Frame.Pin(APath);
      end;
  except
    Frame.Free;
    raise;
  end;
end;

end.
