unit FF2P.Fmx.QuickFolders;

interface

uses
  System.Classes,
  System.SysUtils,
  System.Generics.Collections,
  FMX.Types,
  FMX.Controls,
  FMX.Forms,
  FMX.Layouts,
  FMX.StdCtrls,
  FF2P.Core.Bookmarks,
  FF2P.Presentation.Bookmarks,
  FF2P.Presentation.Skin,
  FF2P.Fmx.FrameHost,
  FF2P.Fmx.DriveButton;

type
  TQuickBookmarkStoreFactory = reference to function(const AId: string): IBookmarkStore;

  TQuickFoldersFrame = class(TFrame, IBookmarksView)
    FolderScroll: THorzScrollBox;
    FolderButtons: TFlowLayout;
    ClickTimer: TTimer;
    procedure OpenPending(Sender: TObject);
  private
    FPresenter: TBookmarkPresenter;
    FButtons: TObjectList<TDriveButtonFrame>;
    FItems: TArray<TBookmark>;
    FOpenId, FRemoveId: string;
    FVisibilityChanged: TProc<Boolean>;
    procedure Pick(Sender: TObject);
    procedure CloseFolder(Sender: TObject);
    procedure RemovePending;
  public
    destructor Destroy; override;
    procedure Attach(APresenter: TBookmarkPresenter);
    procedure Pin(const APath: string);
    procedure BindVisibility(const AChanged: TProc<Boolean>);
    procedure ShowBookmarks(const AItems: TArray<TBookmark>);
    procedure ShowBookmarkStatus(const AMessage: string);
  end;

  TQuickFoldersFactory = class(TInterfacedObject, IFrameFactory)
  private
    FStore: TQuickBookmarkStoreFactory;
    FNavigate: TSkinOpenLocation;
  public
    constructor Create(const AStore: TQuickBookmarkStoreFactory; const ANavigate: TSkinOpenLocation);
    function MakeFrame(const ASpec: TFrameSpec): TFrameInstance;
  end;

implementation

uses
  Winapi.Windows,
  FF2P.Presentation.Drives;

{$R *.fmx}

destructor TQuickFoldersFrame.Destroy;
begin
  TThread.RemoveQueuedEvents(nil, RemovePending);
  FButtons.Free;
  FPresenter.Free;
  inherited;
end;

procedure TQuickFoldersFrame.Attach(APresenter: TBookmarkPresenter);
begin
  FPresenter := APresenter;
  FButtons := TObjectList<TDriveButtonFrame>.Create;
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
var
  Item: TBookmark;
  Template: TDriveButtonFrame;
  ButtonWidth: Single;
begin
  FItems := AItems;
  Visible := Length(AItems) > 0;
  if Assigned(FVisibilityChanged) then
    FVisibilityChanged(Visible);
  FolderButtons.BeginUpdate;
  try
    FButtons.Clear;
    ButtonWidth := 0;
    for Item in AItems do
    begin
      Template := TDriveButtonFrame.Create(nil);
      FButtons.Add(Template);
      Template.Width := FolderButtons.Tag;
      Template.ChooseDrive.Text := Item.Title;
      Template.ChooseDrive.TagString := Item.Id;
      Template.ChooseDrive.Hint := Item.Address;
      Template.ChooseDrive.ShowHint := True;
      Template.ChooseDrive.OnClick := Pick;
      Template.ChooseDrive.OnDblClick := CloseFolder;
      Template.Parent := FolderButtons;
      ButtonWidth := Template.Width;
    end;
    FolderButtons.Width := DriveButtonsWidth(ButtonWidth, FButtons.Count);
  finally
    FolderButtons.EndUpdate;
  end;
end;

procedure TQuickFoldersFrame.ShowBookmarkStatus(const AMessage: string);
begin
  Hint := AMessage;
  ShowHint := AMessage <> '';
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
  const ANavigate: TSkinOpenLocation);
begin
  inherited Create;
  FStore := AStore;
  FNavigate := ANavigate;
end;

function TQuickFoldersFactory.MakeFrame(const ASpec: TFrameSpec): TFrameInstance;
var
  Frame: TQuickFoldersFrame;
begin
  Result := Default(TFrameInstance);
  Frame := TQuickFoldersFrame.Create(nil);
  try
    Frame.TagString := ASpec.Id;
    Frame.Attach(TBookmarkPresenter.Create(ASpec.Id, Frame,
      TBookmarkManager.Create(FStore(ASpec.SkinId + '--' + ASpec.Id)), FNavigate));
    Result.View := Frame;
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
