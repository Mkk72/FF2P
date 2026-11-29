unit FF2P.Fmx.BookmarkFactory;

interface

uses
  System.SysUtils,
  FF2P.Core.Bookmarks,
  FF2P.Presentation.Bookmarks,
  FF2P.Presentation.Skin,
  FF2P.Fmx.FrameHost,
  FF2P.Fmx.BookmarkTree,
  FF2P.Fmx.BookmarkBar;

type
  TBookmarkTreeFactory = class(TInterfacedObject, IFrameFactory)
  private
    FBookmarks: IBookmarks;
    FNavigate: TBookmarkNavigation;
  public
    constructor Create(const ABookmarks: IBookmarks; const ANavigate: TBookmarkNavigation);
    function MakeFrame(const ASpec: TFrameSpec): TFrameInstance;
  end;

  TBookmarkBarFactory = class(TInterfacedObject, IFrameFactory)
  private
    FBookmarks: IBookmarks;
    FNavigate: TBookmarkNavigation;
    FToggle: TProc;
    FSettings: TBookmarkMenuSettings;
  public
    constructor Create(const ABookmarks: IBookmarks; const ANavigate: TBookmarkNavigation;
      const AToggle: TProc; const ASettings: TBookmarkMenuSettings);
    function MakeFrame(const ASpec: TFrameSpec): TFrameInstance;
  end;

implementation

constructor TBookmarkTreeFactory.Create(const ABookmarks: IBookmarks; const ANavigate: TBookmarkNavigation);
begin
  inherited Create;
  FBookmarks := ABookmarks;
  FNavigate := ANavigate;
end;

function TBookmarkTreeFactory.MakeFrame(const ASpec: TFrameSpec): TFrameInstance;
var
  View: TBookmarkTreeFrame;
begin
  Result := Default(TFrameInstance);
  View := TBookmarkTreeFrame.Create(nil);
  try
    View.Attach(TBookmarkPresenter.Create(ASpec.Id, View, FBookmarks, FNavigate));
    Result.View := View;
  except
    View.Free;
    raise;
  end;
end;

constructor TBookmarkBarFactory.Create(const ABookmarks: IBookmarks; const ANavigate: TBookmarkNavigation;
  const AToggle: TProc; const ASettings: TBookmarkMenuSettings);
begin
  inherited Create;
  FBookmarks := ABookmarks;
  FNavigate := ANavigate;
  FToggle := AToggle;
  FSettings := ASettings;
end;

function TBookmarkBarFactory.MakeFrame(const ASpec: TFrameSpec): TFrameInstance;
var
  View: TBookmarkBarFrame;
begin
  Result := Default(TFrameInstance);
  View := TBookmarkBarFrame.Create(nil);
  try
    View.ConfigureMenus(FSettings, ASpec.ActionOrientation);
    View.Attach(TBookmarkPresenter.Create(ASpec.Id, View, FBookmarks, FNavigate));
    View.ConfigureEditor(FToggle, False);
    Result.View := View;
    if ASpec.ActionOrientation = aoHorizontal then
      Result.BindStripHeight := View.BindStripHeight;
  except
    View.Free;
    raise;
  end;
end;

end.
