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
  FF2P.Fmx.BookmarkBar,
  FF2P.Fmx.BookmarkEditPane,
  FF2P.Fmx.Factories,
  FF2P.Fmx.FrameHost;

type
  TBookmarkEditorFrame = class(TFrame)
    BarSlot: TLayout;
    PaneSlot: TLayout;
  private
    FLeft, FRight: TBookmarkEditPane;
    FLanguage: IUiLanguage;
  public
    procedure Attach(const AModel: IBookmarks; const AToggle: TProc;
      const ASettings: TBookmarkMenuSettings; const AAppearance: TFilePanelAppearance;
      const ALanguage: IUiLanguage = nil);
    procedure Reset;
    procedure ApplyLanguage(const ALanguage: IUiLanguage);
  end;

implementation

{$R *.fmx}

procedure TBookmarkEditorFrame.Attach(const AModel: IBookmarks; const AToggle: TProc;
  const ASettings: TBookmarkMenuSettings; const AAppearance: TFilePanelAppearance;
  const ALanguage: IUiLanguage);
var
  Bar: TBookmarkBarFrame;
  Split: TSplitInstance;
begin
  FLanguage := ALanguage;
  Bar := TBookmarkBarFrame.Create(Self);
  Bar.Parent := BarSlot;
  Bar.ConfigureMenus(ASettings, aoHorizontal);
  Bar.Attach(TBookmarkPresenter.Create('bookmark-editor', Bar, AModel, nil,
    ALanguage));
  Bar.ConfigureEditor(AToggle, True);
  Bar.ApplyLanguage(ALanguage);

  Split := MakeHorizontalSplit(0);
  Split.View.Parent := PaneSlot;
  FLeft := TBookmarkEditPane.Create(nil);
  FLeft.Parent := Split.FirstSlot;
  FLeft.Attach(TBookmarkDirectoryPresenter.Create(FLeft, AModel), AAppearance,
    ALanguage);
  FRight := TBookmarkEditPane.Create(nil);
  FRight.Parent := Split.SecondSlot;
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
end;

procedure TBookmarkEditorFrame.ApplyLanguage(const ALanguage: IUiLanguage);
begin
  FLanguage := ALanguage;
  if Assigned(FLeft) then
    FLeft.ApplyLanguage(ALanguage);
  if Assigned(FRight) then
    FRight.ApplyLanguage(ALanguage);
end;

procedure TBookmarkEditorFrame.Reset;
begin
  FLeft.Reset;
  FRight.Reset;
  FLeft.Rows.SetFocus;
end;

end.
