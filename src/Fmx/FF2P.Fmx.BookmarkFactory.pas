unit FF2P.Fmx.BookmarkFactory;

interface

uses
  System.SysUtils,
  FF2P.Core.Bookmarks,
  FF2P.Presentation.Bookmarks,
  FF2P.Presentation.Skin,
  FF2P.Presentation.Language,
  FF2P.Fmx.FrameHost,
  FF2P.Fmx.AppFonts,
  FF2P.Fmx.BookmarkTree,
  FF2P.Fmx.BookmarkBar;

type
  TBookmarkTreeFactory = class(TInterfacedObject, IFrameFactory)
  private
    FBookmarks: IBookmarks;
    FNavigate: TBookmarkNavigation;
    FLanguage: IUiLanguage;
  public
    constructor Create(const ABookmarks: IBookmarks; const ANavigate: TBookmarkNavigation;
      const ALanguage: IUiLanguage);
    function MakeFrame(const ASpec: TFrameSpec): TFrameInstance;
  end;

  TBookmarkBarFactory = class(TInterfacedObject, IFrameFactory)
  private
    FBookmarks: IBookmarks;
    FNavigate: TBookmarkNavigation;
    FToggle: TProc;
    FSettings: TBookmarkMenuSettings;
    FLanguage: IUiLanguage;
  public
    constructor Create(const ABookmarks: IBookmarks; const ANavigate: TBookmarkNavigation;
      const AToggle: TProc; const ASettings: TBookmarkMenuSettings;
      const ALanguage: IUiLanguage);
    function MakeFrame(const ASpec: TFrameSpec): TFrameInstance;
  end;

implementation

constructor TBookmarkTreeFactory.Create(const ABookmarks: IBookmarks;
  const ANavigate: TBookmarkNavigation; const ALanguage: IUiLanguage);
begin
  inherited Create;
  FBookmarks := ABookmarks;
  FNavigate := ANavigate;
  FLanguage := ALanguage;
end;

function TBookmarkTreeFactory.MakeFrame(const ASpec: TFrameSpec): TFrameInstance;
var
  View: TBookmarkTreeFrame;
begin
  Result := Default(TFrameInstance);
  View := TBookmarkTreeFrame.Create(nil);
  try
    View.ApplyLanguage(FLanguage);
    View.Attach(TBookmarkPresenter.Create(ASpec.Id, View, FBookmarks, FNavigate,
      FLanguage));
    ApplyFontToControlTree(View, GetCurrentUiFonts.Bookmarks);
    Result.View := View;
  except
    View.Free;
    raise;
  end;
end;

constructor TBookmarkBarFactory.Create(const ABookmarks: IBookmarks; const ANavigate: TBookmarkNavigation;
  const AToggle: TProc; const ASettings: TBookmarkMenuSettings;
  const ALanguage: IUiLanguage);
begin
  inherited Create;
  FBookmarks := ABookmarks;
  FNavigate := ANavigate;
  FToggle := AToggle;
  FSettings := ASettings;
  FLanguage := ALanguage;
end;

function TBookmarkBarFactory.MakeFrame(const ASpec: TFrameSpec): TFrameInstance;
var
  View: TBookmarkBarFrame;
begin
  Result := Default(TFrameInstance);
  View := TBookmarkBarFrame.Create(nil);
  try
    View.ApplyLanguage(FLanguage);
    View.ConfigureMenus(FSettings, ASpec.ActionOrientation);
    View.Attach(TBookmarkPresenter.Create(ASpec.Id, View, FBookmarks, FNavigate,
      FLanguage));
    View.ConfigureEditor(FToggle, False);
    View.ApplyTheme;
    ApplyFontToControlTree(View, GetCurrentUiFonts.Bookmarks);
    Result.View := View;
    Result.PinBookmark :=
      function(const APath: string): TBookmarkPinOutcome
      begin
        Result := View.PinFolder(APath);
      end;
    if ASpec.ActionOrientation = aoHorizontal then
      Result.BindStripHeight := View.BindStripHeight;
  except
    View.Free;
    raise;
  end;
end;

end.
