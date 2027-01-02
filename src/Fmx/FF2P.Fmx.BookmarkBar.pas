unit FF2P.Fmx.BookmarkBar;

interface

uses
  System.Classes,
  System.Types,
  System.SysUtils,
  System.UITypes,
  System.Generics.Collections,
  FMX.Types,
  FMX.Controls,
  FMX.Effects,
  FMX.Layouts,
  FMX.Forms,
  FMX.StdCtrls,
  FMX.Objects,
  FMX.Menus,
  FF2P.Core.Bookmarks,
  FF2P.Presentation.Bookmarks,
  FF2P.Presentation.Copy,
  FF2P.Presentation.Skin,
  FF2P.Presentation.Language,
  FF2P.Fmx.BookmarkDrag,
  FF2P.Fmx.BookmarkMenu,
  FF2P.Fmx.BookmarkButton,
  FF2P.Fmx.StripScroll;

type
  TPendingBookmarkDrop = record
    Payload: TBookmarkDrop;
    Target: string;
    ParentId: string;
    Index: Integer;
    Reorder: Boolean;
  end;

  TBookmarkBarFrame = class(TFrame, IBookmarksView)
    Background: TRectangle;
    TopScroll: THorzScrollBox;
    VerticalScroll: TVertScrollBox;
    TopButtons: TFlowLayout;
    EditButton: TSpeedButton;
    EditGlow: TGlowEffect;
    GroupPopup: TPopup;
    InsertLine: TRectangle;
    StatusText: TLabel;
    BookmarkContextMenu: TPopupMenu;
    CopyBookmarkItem: TMenuItem;
    CutBookmarkItem: TMenuItem;
    RenameBookmarkItem: TMenuItem;
    NewBookmarkFolderItem: TMenuItem;
  DragHoverTimer: TTimer;
  AutoCloseTimer: TTimer;
    PasteBookmarkItem: TMenuItem;
    DeleteBookmarkItem: TMenuItem;
    EditBookmarkItem: TMenuItem;
  procedure DragHoverTick(Sender: TObject);
  procedure AutoCloseTick(Sender: TObject);
    procedure CutBookmarkClick(Sender: TObject);
    procedure RenameBookmarkClick(Sender: TObject);
    procedure NewBookmarkFolderClick(Sender: TObject);
    procedure CopyBookmarkClick(Sender: TObject);
    procedure PasteBookmarkClick(Sender: TObject);
    procedure DeleteBookmarkClick(Sender: TObject);
    procedure EditBookmarkClick(Sender: TObject);
    procedure TopClick(Sender: TObject);
    procedure ToggleEditing(Sender: TObject);
    procedure TopScrollResized(Sender: TObject);
    procedure VerticalScrollResized(Sender: TObject);
  private
    FPresenter: TBookmarkPresenter;
    FStripScroll: THorizontalStripScroll;
    FLinkDrag: TBookmarkLinkDrag;
    FItems: TArray<TBookmark>;
    FMenus: TObjectList<TBookmarkMenuFrame>;
    FPendingDrops: TQueue<TPendingBookmarkDrop>;
    FToggleEditor: TProc;
    FEditing: Boolean;
    FContextId: string;
    FContextX, FContextY: Single;
    FContextPending: Boolean;
    FDragHover: TRectangle;
    FOrientation: TActionOrientation;
    FSettings: TBookmarkMenuSettings;
    FLanguage: IUiLanguage;
    procedure CancelDragHover;
    procedure DragButtonLeft(Sender: TObject);
    procedure DragOverButton(Sender: TObject; const Data: TDragObject; const Point: TPointF;
      var Operation: TDragOperation);
    procedure OpenBookmarkContext(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Single);
    procedure FillButtons(AHost: TFlowLayout; const AGroup: string; ALevel: Integer);
    procedure FitButtonRows(AHost: TFlowLayout);
    procedure HoverButton(Sender: TObject);
    procedure LeaveButton(Sender: TObject);
    procedure OpenMenu(AButton: TRectangle; ALevel: Integer);
    function SubmenuTop(AButton: TRectangle; AParent, AMenu: TBookmarkMenuFrame): Single;
  procedure TrimMenus(AKeep: Integer);
  procedure ScheduleAutoClose;
    procedure CancelAutoClose;
    procedure ApplyEditButtonStyle;
  procedure MenuMouseEnter(Sender: TObject);
  procedure MenuMouseLeave(Sender: TObject);
    procedure ResizePopup;
    procedure ConfigureDrop(AControl: TControl; const ATarget: string);
    procedure ApplyPendingDrops;
    function HostVertical(AHost: TFlowLayout): Boolean;
    function DropItems(AHost: TFlowLayout): TArray<TBookmarkDropItem>;
    function ResolveBookmarkDrop(AControl: TControl; const Data: TDragObject;
      const Point: TPointF; out APending: TPendingBookmarkDrop): Boolean;
    procedure ShowInsertLine(AHost: TFlowLayout; APointer: Single);
    procedure ClearInsertLines;
    procedure ShowBookmarkContext;
    procedure FolderDragOver(Sender: TObject; const Data: TDragObject; const Point: TPointF;
      var Operation: TDragOperation);
    procedure FolderDropped(Sender: TObject; const Data: TDragObject; const Point: TPointF);
  public
    destructor Destroy; override;
    procedure ConfigureMenus(const ASettings: TBookmarkMenuSettings; AOrientation: TActionOrientation);
    procedure ApplyMenuSettings(const ASettings: TBookmarkMenuSettings);
    procedure ApplyTheme;
    procedure Attach(APresenter: TBookmarkPresenter);
    function PinFolder(const APath: string): TBookmarkPinOutcome;
    procedure BindStripHeight(const AChanged: TProc<Single>);
    procedure ConfigureEditor(const AToggle: TProc; AEditing: Boolean);
    function TopButton(AIndex: Integer): TRectangle;
    function MenuButton(ALevel, AIndex: Integer): TRectangle;
    function MenuCount: Integer;
    procedure ShowBookmarks(const AItems: TArray<TBookmark>);
    procedure ShowBookmarkStatus(const AMessage: string);
    procedure ApplyLanguage(const ALanguage: IUiLanguage);
  end;

implementation

uses
  System.Math,
  FMX.TextLayout,
  FF2P.Fmx.FileOperationDialog,
  FF2P.Fmx.ToolbarIcons,
  FF2P.Presentation.Theme;

const
  BookmarkFolderStockIcon = 3;

{$R *.fmx}

procedure TBookmarkBarFrame.ApplyEditButtonStyle;
begin
  if Assigned(EditButton) then
    EditButton.TintColor := TAlphaColor(FSettings.EditorButtonColor);
  if Assigned(EditGlow) then
    EditGlow.GlowColor := TAlphaColor(FSettings.EditorButtonColor);
end;

destructor TBookmarkBarFrame.Destroy;
begin
  FContextPending := False;
  TThread.RemoveQueuedEvents(nil, ShowBookmarkContext);
  if Assigned(GroupPopup) then
    GroupPopup.IsOpen := False;
  if Assigned(DragHoverTimer) then
    CancelDragHover;
  FreeAndNil(FStripScroll);
  TThread.RemoveQueuedEvents(nil, ApplyPendingDrops);
  FPendingDrops.Free;
  FMenus.Free;
  FLinkDrag.Free;
  FPresenter.Free;
  inherited;
end;

procedure TBookmarkBarFrame.ConfigureMenus(const ASettings: TBookmarkMenuSettings;
  AOrientation: TActionOrientation);
begin
  FSettings := ASettings;
  ApplyEditButtonStyle;
  FOrientation := AOrientation;
  GroupPopup.VerticalOffset := ASettings.PanelGap;
  if AOrientation = aoVertical then
  begin
    TopButtons.Parent := VerticalScroll;
    TopButtons.Align := TAlignLayout.None;
    EditButton.Align := TAlignLayout.Top;
    EditButton.Height := 30;
  end;
  TopScroll.Visible := AOrientation = aoHorizontal;
  VerticalScroll.Visible := AOrientation = aoVertical;
end;

procedure TBookmarkBarFrame.ApplyMenuSettings(
  const ASettings: TBookmarkMenuSettings);
begin
  FSettings := ASettings;
  ApplyEditButtonStyle;
  GroupPopup.VerticalOffset := ASettings.PanelGap;
  TopButtons.Padding.Top := ASettings.PaddingTop;
  TopButtons.Padding.Bottom := ASettings.PaddingBottom;
  TopButtons.Padding.Left := ASettings.PaddingLeft;
  TopButtons.Padding.Right := ASettings.PaddingRight;
  if not Assigned(FMenus) then
    Exit;
  ShowBookmarks(FItems);
end;

procedure TBookmarkBarFrame.ApplyTheme;
  procedure Visit(AObject: TFmxObject);
  var
    Index: Integer;
    Child: TFmxObject;
  begin
    if AObject is TBookmarkButtonFrame then
      TBookmarkButtonFrame(AObject).ApplyTheme;
    for Index := 0 to AObject.ChildrenCount - 1 do
    begin
      Child := AObject.Children[Index];
      if Assigned(Child) then
        Visit(Child);
    end;
  end;
begin
  Background.Fill.Color := AppTheme.Chrome;
  StatusText.StyledSettings := StatusText.StyledSettings -
    [TStyledSetting.FontColor];
  StatusText.TextSettings.FontColor := AppTheme.TextSecondary;
  Visit(Self);
end;

procedure TBookmarkBarFrame.OpenBookmarkContext(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Single);
var
  Control: TControl;
  Cursor: TPointF;
  Index: Integer;
begin
  if Button <> TMouseButton.mbRight then
    Exit;
  Control := TControl(Sender);
  FContextId := Control.TagString;
  Index := BookmarkIndex(FItems, FContextId);
  RenameBookmarkItem.Enabled := Index >= 0;
  CutBookmarkItem.Enabled := RenameBookmarkItem.Enabled;
  CopyBookmarkItem.Enabled := RenameBookmarkItem.Enabled;
  DeleteBookmarkItem.Enabled := RenameBookmarkItem.Enabled;
  EditBookmarkItem.Visible := (Index >= 0) and (FItems[Index].Kind = bkLink);
  PasteBookmarkItem.Enabled := FPresenter.CanPaste;
  Cursor := Control.LocalToScreen(PointF(X, Y));
  FContextX := Cursor.X;
  FContextY := Cursor.Y;
  FContextPending := True;
  GroupPopup.IsOpen := False;
  CancelAutoClose;
  TThread.RemoveQueuedEvents(nil, ShowBookmarkContext);
  TThread.ForceQueue(nil, ShowBookmarkContext);
end;

procedure TBookmarkBarFrame.ShowBookmarkContext;
begin
  if not FContextPending then
    Exit;
  FContextPending := False;
  TrimMenus(0);
  BookmarkContextMenu.Popup(FContextX, FContextY);
end;

procedure TBookmarkBarFrame.CutBookmarkClick(Sender: TObject);
begin
  FPresenter.CutBookmark(FContextId);
end;

procedure TBookmarkBarFrame.RenameBookmarkClick(Sender: TObject);
var
  Prompt: IFileNamePrompt;
  Name: string;
  Index: Integer;
begin
  Index := BookmarkIndex(FItems, FContextId);
  if Index < 0 then
    Exit;
  Prompt := TFileCommandPrompt.Create(Self, FLanguage);
  if Prompt.AskName(UiText(FLanguage, 'bookmark.rename_prompt', 'Rename bookmark'),
    FItems[Index].Title, Name) then
    FPresenter.Rename(FContextId, Name);
end;

procedure TBookmarkBarFrame.NewBookmarkFolderClick(Sender: TObject);
var
  Prompt: IFileNamePrompt;
  Name: string;
begin
  Prompt := TFileCommandPrompt.Create(Self, FLanguage);
  if Prompt.AskName(UiText(FLanguage, 'bookmark.new_folder_prompt',
    'New bookmark folder'), '', Name) then
    FPresenter.CreateFolderAt(FContextId, Name);
end;

procedure TBookmarkBarFrame.CopyBookmarkClick(Sender: TObject);
begin
  FPresenter.CopyBookmark(FContextId);
end;

procedure TBookmarkBarFrame.PasteBookmarkClick(Sender: TObject);
begin
  FPresenter.PasteBookmark(FContextId);
end;

procedure TBookmarkBarFrame.DeleteBookmarkClick(Sender: TObject);
begin
  GroupPopup.IsOpen := False;
  CancelAutoClose;
  TrimMenus(0);
  FPresenter.Remove(FContextId);
end;

procedure TBookmarkBarFrame.EditBookmarkClick(Sender: TObject);
var
  Item: TBookmark;
  Index: Integer;
begin
  Index := BookmarkIndex(FItems, FContextId);
  if Index < 0 then
    Exit;
  Item := FItems[Index];
  if EditBookmarkFields(Self, Item.Title, Item.Address, Item.Kind = bkFolder,
    FLanguage) then
    FPresenter.Edit(Item.Id, Item.Title, Item.Address);
end;

procedure TBookmarkBarFrame.ConfigureDrop(AControl: TControl; const ATarget: string);
begin
  AControl.TagString := ATarget;
  AControl.OnMouseDown := OpenBookmarkContext;
  AControl.OnDragOver := FolderDragOver;
  AControl.OnDragDrop := FolderDropped;
  AControl.OnDragLeave := DragButtonLeft;
end;

procedure TBookmarkBarFrame.Attach(APresenter: TBookmarkPresenter);
begin
  FPresenter := APresenter;
  FStripScroll := THorizontalStripScroll.Create(TopScroll, TopButtons);
  if FSettings.MaxRows = 0 then
    FSettings := DefaultBookmarkMenuSettings;
  GroupPopup.VerticalOffset := FSettings.PanelGap;
  TopButtons.Padding.Top := FSettings.PaddingTop;
  TopButtons.Padding.Bottom := FSettings.PaddingBottom;
  TopButtons.Padding.Left := FSettings.PaddingLeft;
  TopButtons.Padding.Right := FSettings.PaddingRight;
  FLinkDrag := TBookmarkLinkDrag.Create(TopButtons);
  FLinkDrag.OnContext := OpenBookmarkContext;
  FMenus := TObjectList<TBookmarkMenuFrame>.Create;
  FPendingDrops := TQueue<TPendingBookmarkDrop>.Create;
  ConfigureDrop(Self, '');
  ConfigureDrop(TopScroll, '');
  ConfigureDrop(TopScroll.Content, '');
  ConfigureDrop(VerticalScroll, '');
  ConfigureDrop(VerticalScroll.Content, '');
  ConfigureDrop(TopButtons, '');
  ConfigureDrop(EditButton, '');
  ConfigureDrop(StatusText, '');
  FPresenter.Refresh;
end;

function TBookmarkBarFrame.PinFolder(const APath: string): TBookmarkPinOutcome;
begin
  if Assigned(FPresenter) then
    Result := FPresenter.PinFolder(APath)
  else
    Result := bpoFailed;
end;

procedure TBookmarkBarFrame.ConfigureEditor(const AToggle: TProc; AEditing: Boolean);
begin
  FToggleEditor := AToggle;
  FEditing := AEditing;
  EditButton.Visible := Assigned(FToggleEditor) and AEditing;
  EditButton.IsPressed := FEditing;
  EditGlow.Enabled := FEditing;
  ApplyEditButtonStyle;
end;

procedure TBookmarkBarFrame.ApplyLanguage(const ALanguage: IUiLanguage);
begin
  FLanguage := ALanguage;
  EditButton.Hint := UiText(ALanguage, 'bookmark.edit', 'Edit bookmarks');
  RenameBookmarkItem.Text := UiText(ALanguage, 'bookmark.context.rename', 'Rename');
  CutBookmarkItem.Text := UiText(ALanguage, 'bookmark.context.cut', 'Cut');
  CopyBookmarkItem.Text := UiText(ALanguage, 'bookmark.context.copy', 'Copy');
  PasteBookmarkItem.Text := UiText(ALanguage, 'bookmark.context.paste', 'Paste');
  DeleteBookmarkItem.Text := UiText(ALanguage, 'bookmark.context.delete', 'Delete');
  EditBookmarkItem.Text := UiText(ALanguage, 'bookmark.context.edit_target',
    'Edit target');
  NewBookmarkFolderItem.Text := UiText(ALanguage, 'bookmark.context.new_folder',
    'New folder');
end;

procedure TBookmarkBarFrame.ToggleEditing(Sender: TObject);
begin
  GroupPopup.IsOpen := False;
  EditButton.IsPressed := FEditing;
  if Assigned(FToggleEditor) then
    FToggleEditor();
end;

function TBookmarkBarFrame.TopButton(AIndex: Integer): TRectangle;
begin
  Result := TBookmarkButtonFrame(TopButtons.Children[AIndex]).Button;
end;

function TBookmarkBarFrame.MenuButton(ALevel, AIndex: Integer): TRectangle;
begin
  Result := TBookmarkButtonFrame(FMenus[ALevel].Items.Children[AIndex]).Button;
end;

function TBookmarkBarFrame.MenuCount: Integer;
begin
  Result := FMenus.Count;
end;

procedure TBookmarkBarFrame.ShowBookmarkStatus(const AMessage: string);
begin
  StatusText.Text := AMessage;
  StatusText.Visible := AMessage <> '';
end;

procedure TBookmarkBarFrame.ShowBookmarks(const AItems: TArray<TBookmark>);
begin
  ClearInsertLines;
  CancelDragHover;
  GroupPopup.IsOpen := False;
  GroupPopup.PlacementTarget := TopButtons;
  TrimMenus(0);
  FItems := AItems;
  FillButtons(TopButtons, '', -1);
  TopScrollResized(TopScroll);
  VerticalScrollResized(VerticalScroll);
end;

procedure TBookmarkBarFrame.TopScrollResized(Sender: TObject);
begin
  if Assigned(FStripScroll) and TopScroll.Visible then
    FStripScroll.Refresh;
end;

procedure TBookmarkBarFrame.VerticalScrollResized(Sender: TObject);
begin
  if FOrientation <> aoVertical then
    Exit;
  TopButtons.Width := BookmarkVerticalStripWidth(VerticalScroll.Width, VerticalScroll.Height,
    TopButtons.Height, VerticalScroll.Tag);
  FitButtonRows(TopButtons);
end;

procedure TBookmarkBarFrame.FitButtonRows(AHost: TFlowLayout);
var
  Index: Integer;
  Width: Single;
begin
  Width := BookmarkRowWidth(AHost.Width, AHost.Padding.Left, AHost.Padding.Right);
  AHost.BeginUpdate;
  try
    for Index := 0 to AHost.ChildrenCount - 1 do
      TBookmarkButtonFrame(AHost.Children[Index]).Width := Width;
  finally
    AHost.EndUpdate;
  end;
end;

procedure TBookmarkBarFrame.BindStripHeight(const AChanged: TProc<Single>);
begin
  FStripScroll.BindHeight(AChanged);
end;

procedure TBookmarkBarFrame.FillButtons(AHost: TFlowLayout; const AGroup: string; ALevel: Integer);
var
  Entry: TBookmark;
  Frame: TBookmarkButtonFrame;
  Metric: TTextLayout;
  Entries: TArray<TBookmark>;
  Width, RowHeight: Single;
  ButtonWidths: TArray<Single>;
  FitTopButtons: Boolean;
  HasIcon: Boolean;
  LeftMargin: Single;
  Index: Integer;
begin
  AHost.TagString := AGroup;
  Entries := BookmarkChildren(FItems, AGroup);
  FitTopButtons := (ALevel < 0) and (FOrientation = aoHorizontal);
  AHost.HorizontalGap := FSettings.ButtonGap;
  AHost.VerticalGap := FSettings.ButtonGap;
  AHost.BeginUpdate;
  try
    AHost.DeleteChildren;
    Width := 0;
    RowHeight := 0;
    if FitTopButtons then
      SetLength(ButtonWidths, Length(Entries));
    Metric := TTextLayoutManager.DefaultTextLayout.Create;
    try
      Metric.WordWrap := False;
      Metric.MaxSize := PointF(Max(FSettings.MaxWidth, FSettings.MaxTopButtonWidth), FSettings.RowHeight);
      for Index := 0 to High(Entries) do
      begin
        Entry := Entries[Index];
        Frame := TBookmarkButtonFrame.Create(nil);
        Frame.Parent := AHost;
        Frame.ApplyTheme;
        Frame.Caption.Text := BookmarkCaption(Entry);
        if Entry.Kind = bkFolder then
          HasIcon := LoadStockIcon(BookmarkFolderStockIcon, Frame.Icon.Bitmap)
        else
          HasIcon := LoadLinkIcon(Entry.Address, Frame.Icon.Bitmap);
        Frame.Icon.Visible := HasIcon;
        if HasIcon then
          Frame.Caption.Margins.Left := 2
        else
          Frame.Caption.Margins.Left := 6;
        Frame.ShowOutline(FSettings.ButtonOutline);
        Frame.Button.Hint := Entry.Title;
        Frame.Button.ShowHint := True;
        Frame.Button.Tag := ALevel;
        ConfigureDrop(Frame, Entry.Id);
        ConfigureDrop(Frame.Button, Entry.Id);
        Frame.Button.OnDragOver := DragOverButton;
        Frame.Button.OnDragLeave := DragButtonLeft;
        Frame.Button.OnClick := TopClick;
        Frame.Button.OnMouseEnter := HoverButton;
        Frame.Button.OnMouseLeave := LeaveButton;
        Frame.Glow.GlowColor := FSettings.ButtonGlowColor;
        Frame.Glow.Softness := FSettings.ButtonGlowWidth;
        FLinkDrag.AttachRow(Frame.Button, Entry.Id);
        if ALevel >= 0 then
          Frame.Height := FSettings.RowHeight;
        RowHeight := Frame.Height;
        Metric.Font.Assign(Frame.Caption.TextSettings.Font);
        Metric.Text := Frame.Caption.Text;
        if HasIcon then
          LeftMargin := 6 + 16 + 2
        else
          LeftMargin := Frame.Caption.Margins.Left;
        Width := Max(Width, Metric.TextWidth + LeftMargin);
        if FitTopButtons then
        begin
          Frame.Width := BookmarkTopButtonWidth(Metric.TextWidth,
            LeftMargin, Frame.Caption.Margins.Right, FSettings.MaxTopButtonWidth);
          ButtonWidths[Index] := Frame.Width;
        end;
      end;
    finally
      Metric.Free;
    end;

    if FitTopButtons then
    begin
      AHost.Width := BookmarkTopButtonsSpan(ButtonWidths, FSettings);
      AHost.Height := RowHeight + FSettings.PaddingTop + FSettings.PaddingBottom;
      Exit;
    end;

    if ALevel >= 0 then
      AHost.Width := BookmarkMenuWidth(Width, 144, FSettings.MaxWidth) -
        FSettings.PaddingLeft - FSettings.PaddingRight;
    FitButtonRows(AHost);
    AHost.Height := BookmarkRectSpan(RowHeight, AHost.ChildrenCount, FSettings.ButtonGap) +
      AHost.Padding.Top + AHost.Padding.Bottom;
  finally
    AHost.EndUpdate;
  end;
end;

procedure TBookmarkBarFrame.HoverButton(Sender: TObject);
begin
  // Groups open on click only; a hover just highlights the button.
  TBookmarkButtonFrame(TRectangle(Sender).Owner).ShowHover(True);
  CancelAutoClose;
end;

procedure TBookmarkBarFrame.LeaveButton(Sender: TObject);
begin
  TBookmarkButtonFrame(TRectangle(Sender).Owner).ShowHover(False);
  ScheduleAutoClose;
end;

procedure TBookmarkBarFrame.AutoCloseTick(Sender: TObject);
begin
  AutoCloseTimer.Enabled := False;
  if Assigned(GroupPopup) then
    GroupPopup.IsOpen := False;
  TrimMenus(0);
end;

procedure TBookmarkBarFrame.ScheduleAutoClose;
begin
  if Assigned(AutoCloseTimer) and Assigned(GroupPopup) and GroupPopup.IsOpen then
  begin
    AutoCloseTimer.Enabled := False;
    AutoCloseTimer.Enabled := True;
  end;
end;

procedure TBookmarkBarFrame.CancelAutoClose;
begin
  if Assigned(AutoCloseTimer) then
    AutoCloseTimer.Enabled := False;
end;

procedure TBookmarkBarFrame.MenuMouseEnter(Sender: TObject);
begin
  CancelAutoClose;
end;

procedure TBookmarkBarFrame.MenuMouseLeave(Sender: TObject);
begin
  ScheduleAutoClose;
end;

procedure TBookmarkBarFrame.TopClick(Sender: TObject);
var
  Button: TRectangle;
  Index: Integer;
begin
  Button := TRectangle(Sender);
  Index := BookmarkIndex(FItems, Button.TagString);
  if Index < 0 then
    Exit;
  if FPresenter.Select(FItems[Index]) then
    OpenMenu(Button, Button.Tag + 1)
  else
    GroupPopup.IsOpen := False;
end;

procedure TBookmarkBarFrame.TrimMenus(AKeep: Integer);
begin
  CancelDragHover;
  while FMenus.Count > AKeep do
    FMenus.Delete(FMenus.Count - 1);
  ResizePopup;
end;

procedure TBookmarkBarFrame.OpenMenu(AButton: TRectangle; ALevel: Integer);
var
  Menu: TBookmarkMenuFrame;
begin
  if GroupPopup.IsOpen and (ALevel < FMenus.Count) and
    (FMenus[ALevel].Items.TagString = AButton.TagString) then
    Exit;
  if ALevel = 0 then
  begin
    GroupPopup.IsOpen := False;
    GroupPopup.PlacementTarget := AButton;
  end;
  TrimMenus(ALevel);
  Menu := TBookmarkMenuFrame.Create(nil);
  FMenus.Add(Menu);
  if ALevel > 0 then
  begin
    Menu.Margins.Left := FSettings.PanelGap;
    Menu.Position.X := GroupPopup.PopupFormSize.Width;
  end;
  Menu.Parent := GroupPopup;
  Menu.PanelGlow.GlowColor := FSettings.PanelGlowColor;
  Menu.PanelGlow.Softness := FSettings.PanelGlowWidth;
  Menu.Card.Padding.Top := FSettings.PaddingTop;
  Menu.Card.Padding.Bottom := FSettings.PaddingBottom;
  Menu.Card.Padding.Left := FSettings.PaddingLeft;
  Menu.Card.Padding.Right := FSettings.PaddingRight;
  Menu.OnMouseEnter := MenuMouseEnter;
  Menu.Card.OnMouseEnter := MenuMouseEnter;
  Menu.OnMouseLeave := MenuMouseLeave;
  Menu.Card.OnMouseLeave := MenuMouseLeave;
  Menu.Scroll.OnMouseLeave := MenuMouseLeave;
  Menu.Items.OnMouseLeave := MenuMouseLeave;
  ConfigureDrop(Menu, AButton.TagString);
  ConfigureDrop(Menu.Card, AButton.TagString);
  ConfigureDrop(Menu.Scroll, AButton.TagString);
  ConfigureDrop(Menu.Scroll.Content, AButton.TagString);
  ConfigureDrop(Menu.Items, AButton.TagString);
  FillButtons(Menu.Items, AButton.TagString, ALevel);
  Menu.Width := Menu.Items.Width + FSettings.PaddingLeft + FSettings.PaddingRight;
  Menu.Card.Height := BookmarkMenuHeight(FSettings.RowHeight, Menu.Items.ChildrenCount,
    FSettings.MaxRows, FSettings.ButtonGap, FSettings.PaddingTop + FSettings.PaddingBottom);
  if ALevel > 0 then
    Menu.Card.Margins.Top := SubmenuTop(AButton, FMenus[ALevel - 1], Menu);
  ResizePopup;
  GroupPopup.IsOpen := True;
end;

function TBookmarkBarFrame.SubmenuTop(AButton: TRectangle;
  AParent, AMenu: TBookmarkMenuFrame): Single;
var
  Origin: TPointF;
begin
  Origin := AParent.LocalToScreen(PointF(0, 0));
  Result := BookmarkSubmenuTop(AButton.AbsoluteRect.Top - AParent.AbsoluteRect.Top,
    FSettings.PaddingTop, AMenu.Card.Height,
    Screen.DisplayFromPoint(Origin).WorkareaRect.Bottom - Origin.Y);
end;

procedure TBookmarkBarFrame.ResizePopup;
var
  ColumnSizes: TArray<TSizeF>;
  Index: Integer;
begin
  if FMenus.Count = 0 then
    Exit;
  SetLength(ColumnSizes, FMenus.Count);
  for Index := 0 to FMenus.Count - 1 do
    ColumnSizes[Index] := TSizeF.Create(FMenus[Index].Width + FMenus[Index].Margins.Left,
      FMenus[Index].Card.Height + FMenus[Index].Card.Margins.Top + FMenus[Index].Card.Margins.Bottom);
  GroupPopup.PopupFormSize := BookmarkPopupSize(ColumnSizes);
end;

procedure TBookmarkBarFrame.FolderDragOver(Sender: TObject; const Data: TDragObject; const Point: TPointF;
  var Operation: TDragOperation);
var
  Drop: TBookmarkDrop;
begin
  Operation := TDragOperation.None;
  if TryBookmarkDrag(Data, Drop) then
  begin
    CancelAutoClose;
    Operation := BookmarkDropOperation(Drop);
  end;
end;

procedure TBookmarkBarFrame.DragOverButton(Sender: TObject; const Data: TDragObject;
  const Point: TPointF; var Operation: TDragOperation);
var
  Button: TRectangle;
  Index: Integer;
  Host: TFlowLayout;
  Pending: TPendingBookmarkDrop;
  AbsPoint: TPointF;
begin
  FolderDragOver(Sender, Data, Point, Operation);
  if Operation = TDragOperation.None then
  begin
    ClearInsertLines;
    Exit;
  end;
  Button := TRectangle(Sender);
  Host := TFlowLayout(TBookmarkButtonFrame(Button.Owner).Parent);
  if ResolveBookmarkDrop(Button, Data, Point, Pending) and Pending.Reorder then
  begin
    AbsPoint := Button.LocalToAbsolute(Point);
    if HostVertical(Host) then
      ShowInsertLine(Host, AbsPoint.Y)
    else
      ShowInsertLine(Host, AbsPoint.X);
  end
  else
    ClearInsertLines;
  if Button = FDragHover then
    Exit;
  CancelDragHover;
  Index := BookmarkIndex(FItems, Button.TagString);
  if (Index >= 0) and (FItems[Index].Kind = bkFolder) and not Pending.Reorder then
  begin
    FDragHover := Button;
    DragHoverTimer.Enabled := True;
  end;
end;

procedure TBookmarkBarFrame.CancelDragHover;
begin
  DragHoverTimer.Enabled := False;
  FDragHover := nil;
end;

procedure TBookmarkBarFrame.DragButtonLeft(Sender: TObject);
begin
  ClearInsertLines;
  if Sender = FDragHover then
    CancelDragHover;
end;

procedure TBookmarkBarFrame.DragHoverTick(Sender: TObject);
var
  Button: TRectangle;
begin
  Button := FDragHover;
  CancelDragHover;
  if Assigned(Button) then
    OpenMenu(Button, Button.Tag + 1);
end;

procedure TBookmarkBarFrame.FolderDropped(Sender: TObject; const Data: TDragObject; const Point: TPointF);
var
  Pending: TPendingBookmarkDrop;
  Control: TControl;
begin
  CancelDragHover;
  ClearInsertLines;
  Control := TControl(Sender);
  if not ResolveBookmarkDrop(Control, Data, Point, Pending) then
  begin
    if not TryBookmarkDrag(Data, Pending.Payload) then
      Exit;
    Pending.Target := Control.TagString;
  end;
  FPendingDrops.Enqueue(Pending);
  if FPendingDrops.Count = 1 then
    TThread.ForceQueue(nil, ApplyPendingDrops);
end;

procedure TBookmarkBarFrame.ApplyPendingDrops;
var
  Pending: TPendingBookmarkDrop;
begin
  while FPendingDrops.Count > 0 do
  begin
    Pending := FPendingDrops.Dequeue;
    // Rebuilding the bookmark buttons can free the control that received OnDragDrop.
    if Pending.Payload.Group then
      FPresenter.RefuseGroupDrop
    else if Pending.Payload.LinkId <> '' then
    begin
      if Pending.Reorder then
        FPresenter.Reorder(Pending.Payload.LinkId, Pending.ParentId, Pending.Index)
      else
        FPresenter.DropLink(Pending.Payload.LinkId, Pending.Target);
    end
    else
      FPresenter.DropFolder(Pending.Payload.Path, Pending.Target, Pending.Payload.Alias);
  end;
end;

function TBookmarkBarFrame.HostVertical(AHost: TFlowLayout): Boolean;
begin
  Result := (AHost <> TopButtons) or (FOrientation = aoVertical);
end;

function TBookmarkBarFrame.DropItems(AHost: TFlowLayout): TArray<TBookmarkDropItem>;
var
  Index: Integer;
  Ids: TArray<string>;
  Bounds: TArray<TRectF>;
begin
  SetLength(Ids, AHost.ChildrenCount);
  SetLength(Bounds, AHost.ChildrenCount);
  for Index := 0 to AHost.ChildrenCount - 1 do
  begin
    Ids[Index] := TBookmarkButtonFrame(AHost.Children[Index]).Button.TagString;
    Bounds[Index] := TBookmarkButtonFrame(AHost.Children[Index]).Button.AbsoluteRect;
  end;
  Result := BookmarkDropItems(Ids, Bounds, HostVertical(AHost));
end;

function TBookmarkBarFrame.ResolveBookmarkDrop(AControl: TControl;
  const Data: TDragObject; const Point: TPointF;
  out APending: TPendingBookmarkDrop): Boolean;
var
  Drop: TBookmarkDrop;
  Button: TRectangle;
  Host: TFlowLayout;
  Index: Integer;
  Item: TBookmark;
  AbsPoint: TPointF;
  Action: TBookmarkDropAction;
  Items: TArray<TBookmarkDropItem>;
  Vertical: Boolean;
  Pointer: Single;
begin
  Result := False;
  APending := Default(TPendingBookmarkDrop);
  if not TryBookmarkDrag(Data, Drop) or (Drop.LinkId = '') then
    Exit;
  APending.Payload := Drop;
  Result := True;
  if (AControl is TRectangle) and Assigned(AControl.Owner) and
    (AControl.Owner is TBookmarkButtonFrame) then
  begin
    Button := TRectangle(AControl);
    Host := TFlowLayout(TBookmarkButtonFrame(Button.Owner).Parent);
    Index := BookmarkIndex(FItems, Button.TagString);
    if (Index >= 0) and Assigned(Host) then
    begin
      Item := FItems[Index];
      AbsPoint := Button.LocalToAbsolute(Point);
      Action := BookmarkDropAction(Button.AbsoluteRect, AbsPoint,
        HostVertical(Host), Item.Kind = bkFolder);
      if Action = bdaInto then
      begin
        APending.Target := Item.Id;
        Exit;
      end;
      Items := DropItems(Host);
      Vertical := HostVertical(Host);
      if Vertical then
        Pointer := AbsPoint.Y
      else
        Pointer := AbsPoint.X;
      APending.Reorder := True;
      APending.ParentId := Item.ParentId;
      APending.Index := BookmarkInsertIndex(Items, Pointer, Drop.LinkId);
      APending.Target := Item.Id;
      Exit;
    end;
  end;
  APending.Target := AControl.TagString;
end;

procedure TBookmarkBarFrame.ShowInsertLine(AHost: TFlowLayout; APointer: Single);
var
  Line: TRectangle;
  LineParent: TControl;
  Menu: TBookmarkMenuFrame;
  Index: Integer;
  Gap: Integer;
  Bounds: TArray<TRectF>;
  LineRect: TRectF;
  Local: TPointF;
begin
  ClearInsertLines;
  if (AHost = nil) or (AHost.ChildrenCount = 0) then
    Exit;
  Line := InsertLine;
  LineParent := Self;
  if AHost <> TopButtons then
  begin
    Menu := nil;
    for Index := 0 to FMenus.Count - 1 do
      if FMenus[Index].Items = AHost then
      begin
        Menu := FMenus[Index];
        Break;
      end;
    if Assigned(Menu) then
    begin
      Line := Menu.InsertLine;
      LineParent := Menu.Card;
    end;
  end;
  if (Line = nil) or (LineParent = nil) then
    Exit;

  SetLength(Bounds, AHost.ChildrenCount);
  for Index := 0 to AHost.ChildrenCount - 1 do
    Bounds[Index] := TBookmarkButtonFrame(AHost.Children[Index]).Button.AbsoluteRect;
  Gap := BookmarkDropGap(DropItems(AHost), APointer);
  LineRect := BookmarkInsertLineRect(AHost.AbsoluteRect, Bounds, Gap, HostVertical(AHost));
  Local := LineParent.AbsoluteToLocal(PointF(LineRect.Left, LineRect.Top));
  Line.Position.X := Local.X;
  Line.Position.Y := Local.Y;
  Line.Width := LineRect.Width;
  Line.Height := LineRect.Height;
  Line.Visible := True;
  Line.BringToFront;
end;

procedure TBookmarkBarFrame.ClearInsertLines;
var
  Index: Integer;
begin
  if Assigned(InsertLine) then
    InsertLine.Visible := False;
  if Assigned(FMenus) then
    for Index := 0 to FMenus.Count - 1 do
      if Assigned(FMenus[Index].InsertLine) then
        FMenus[Index].InsertLine.Visible := False;
end;

end.
