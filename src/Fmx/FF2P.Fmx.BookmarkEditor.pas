unit FF2P.Fmx.BookmarkEditor;

interface

uses
  System.Classes,
  System.SysUtils,
  FMX.Types,
  FMX.Forms,
  FMX.Layouts,
  FF2P.Core.Bookmarks,
  FF2P.Presentation.BookmarkEditor,
  FF2P.Presentation.FileView,
  FF2P.Presentation.Bookmarks,
  FF2P.Presentation.Language,
  FF2P.Presentation.Skin,
  FF2P.Presentation.SplitRatio,
  FF2P.Fmx.BookmarkBar,
  FF2P.Fmx.BookmarkEditPane,
  FF2P.Fmx.BookmarkSourcePane,
  FF2P.Fmx.Factories,
  FF2P.Fmx.FrameHost;

type
  TBookmarkEditorFrame = class(TFrame)
    BarSlot: TLayout;
    PaneSlot: TLayout;
  private
    FLeft, FRight: TBookmarkEditPane;
    FSource: TBookmarkSourcePane;
    FLanguage: IUiLanguage;
  public
    procedure Attach(const AModel: IBookmarks; const AToggle: TProc;
      const ASettings: TBookmarkMenuSettings; const AAppearance: TFilePanelAppearance;
      const ALanguage: IUiLanguage = nil; const ARatioStore: ISplitRatioStore = nil;
      const ASkinId: string = '');
    procedure Reset;
    procedure ApplyLanguage(const ALanguage: IUiLanguage);
  end;

implementation

{$R *.fmx}

procedure TBookmarkEditorFrame.Attach(const AModel: IBookmarks; const AToggle: TProc;
  const ASettings: TBookmarkMenuSettings; const AAppearance: TFilePanelAppearance;
  const ALanguage: IUiLanguage; const ARatioStore: ISplitRatioStore;
  const ASkinId: string);
var
  Bar: TBookmarkBarFrame;
  Outer, Inner: TSplitInstance;
begin
  FLanguage := ALanguage;
  Bar := TBookmarkBarFrame.Create(Self);
  Bar.Parent := BarSlot;
  Bar.ConfigureMenus(ASettings, aoHorizontal);
  Bar.Attach(TBookmarkPresenter.Create('bookmark-editor', Bar, AModel, nil,
    ALanguage));
  Bar.ConfigureEditor(AToggle, True);
  Bar.ApplyLanguage(ALanguage);

  Outer := MakeHorizontalSplit(0);
  Outer.View.Parent := PaneSlot;
  Outer.ConfigureRatio(ARatioStore, ASkinId, 'bookmark-editor-left');
  if (not Assigned(ARatioStore)) or
    (ARatioStore.LoadRatio(ASkinId, 'bookmark-editor-left') = 0) then
    Outer.SetRatio(333);
  Inner := MakeHorizontalSplit(0);
  Inner.View.Parent := Outer.SecondSlot;
  Inner.ConfigureRatio(ARatioStore, ASkinId, 'bookmark-editor-right');
  if (not Assigned(ARatioStore)) or
    (ARatioStore.LoadRatio(ASkinId, 'bookmark-editor-right') = 0) then
    Inner.SetRatio(500);
  FLeft := TBookmarkEditPane.Create(nil);
  FLeft.Parent := Outer.FirstSlot;
  FLeft.Attach(TBookmarkDirectoryPresenter.Create(FLeft, AModel), AAppearance,
    ALanguage);
  FRight := TBookmarkEditPane.Create(nil);
  FRight.Parent := Inner.FirstSlot;
  FRight.Attach(TBookmarkDirectoryPresenter.Create(FRight, AModel), AAppearance,
    ALanguage);
  FLeft.SetPeer(
    function: string
    begin
      Result := FRight.GroupId;
    end);
  FRight.SetPeer(
    function: string
    begin
      Result := FLeft.GroupId;
    end);
  FSource := TBookmarkSourcePane.Create(nil);
  FSource.Parent := Inner.SecondSlot;
  FSource.Attach(ALanguage);
  FSource.ApplyLanguage(ALanguage);
end;

procedure TBookmarkEditorFrame.ApplyLanguage(const ALanguage: IUiLanguage);
begin
  FLanguage := ALanguage;
  if Assigned(FLeft) then
    FLeft.ApplyLanguage(ALanguage);
  if Assigned(FRight) then
    FRight.ApplyLanguage(ALanguage);
  if Assigned(FSource) then
    FSource.ApplyLanguage(ALanguage);
end;

procedure TBookmarkEditorFrame.Reset;
begin
  FLeft.Reset;
  FRight.Reset;
  if Assigned(FSource) then
    FSource.Reset;
  FLeft.Rows.SetFocus;
end;

end.
