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
  public
    procedure Attach(const AModel: IBookmarks; const AToggle: TProc;
      const ASettings: TBookmarkMenuSettings; const AAppearance: TFilePanelAppearance);
    procedure Reset;
  end;

implementation

{$R *.fmx}

procedure TBookmarkEditorFrame.Attach(const AModel: IBookmarks; const AToggle: TProc;
  const ASettings: TBookmarkMenuSettings; const AAppearance: TFilePanelAppearance);
var
  Bar: TBookmarkBarFrame;
  Split: TSplitInstance;
begin
  Bar := TBookmarkBarFrame.Create(Self);
  Bar.Parent := BarSlot;
  Bar.ConfigureMenus(ASettings, aoHorizontal);
  Bar.Attach(TBookmarkPresenter.Create('bookmark-editor', Bar, AModel, nil));
  Bar.ConfigureEditor(AToggle, True);

  Split := MakeHorizontalSplit(0);
  Split.View.Parent := PaneSlot;
  FLeft := TBookmarkEditPane.Create(nil);
  FLeft.Parent := Split.FirstSlot;
  FLeft.Attach(TBookmarkDirectoryPresenter.Create(FLeft, AModel), AAppearance);
  FRight := TBookmarkEditPane.Create(nil);
  FRight.Parent := Split.SecondSlot;
  FRight.Attach(TBookmarkDirectoryPresenter.Create(FRight, AModel), AAppearance);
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

procedure TBookmarkEditorFrame.Reset;
begin
  FLeft.Reset;
  FRight.Reset;
  FLeft.Rows.SetFocus;
end;

end.
