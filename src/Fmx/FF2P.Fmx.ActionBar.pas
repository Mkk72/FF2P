unit FF2P.Fmx.ActionBar;

interface

uses
  System.Classes,
  System.SysUtils,
  FMX.Types,
  FMX.Controls,
  FMX.Forms,
  FMX.ListBox,
  FF2P.Presentation.Actions,
  FF2P.Presentation.Skin,
  FF2P.Fmx.FrameHost;

type
  TActionBarFrame = class(TFrame, IActionBarView)
    ActionsList: TListBox;
    procedure ActionsResized(Sender: TObject);
    procedure ActionClick(const Sender: TCustomListBox; const Item: TListBoxItem);
  private
    FPresenter: TActionBarPresenter;
    FOrientation: TActionOrientation;
    FHeightChanged: TProc<Single>;
  public
    destructor Destroy; override;
    procedure Attach(APresenter: TActionBarPresenter);
    procedure BindStripHeight(const AChanged: TProc<Single>);
    procedure ShowActions(const AButtons: TArray<TActionButton>; AOrientation: TActionOrientation);
    procedure ShowActionStatus(const AMessage: string);
  end;

  TActionBarFactory = class(TInterfacedObject, IFrameFactory)
  private
    FDispatch: IActionDispatcher;
    FBindings: TBindingSource;
  public
    constructor Create(const ADispatch: IActionDispatcher; const ABindings: TBindingSource);
    function MakeFrame(const ASpec: TFrameSpec): TFrameInstance;
  end;

implementation

{$R *.fmx}

destructor TActionBarFrame.Destroy;
begin
  FPresenter.Free;
  inherited;
end;

procedure TActionBarFrame.Attach(APresenter: TActionBarPresenter);
begin
  FPresenter := APresenter;
  FPresenter.Refresh;
end;

procedure TActionBarFrame.ShowActions(const AButtons: TArray<TActionButton>;
  AOrientation: TActionOrientation);
const
  Layouts: array[TActionOrientation] of TListStyle = (TListStyle.Horizontal, TListStyle.Vertical);
var
  Button: TActionButton;
  Caption: string;
begin
  FOrientation := AOrientation;
  ActionsList.ListStyle := Layouts[AOrientation];
  ActionsList.Items.BeginUpdate;
  try
    ActionsList.Items.Clear;
    for Button in AButtons do
    begin
      Caption := Button.Caption;
      if Button.Icon <> '' then
        Caption := Button.Icon + ' ' + Caption;
      ActionsList.Items.Add(Caption);
    end;
  finally
    ActionsList.Items.EndUpdate;
  end;
  ActionsResized(ActionsList);
end;

procedure TActionBarFrame.ActionsResized(Sender: TObject);
var
  Reserve: Single;
  ShowBars: Boolean;
begin
  Reserve := ActionScrollReserve(FOrientation, ActionsList.Width, ActionsList.ItemWidth,
    ActionsList.Tag, ActionsList.Count);
  ShowBars := (Reserve > 0) or (FOrientation = aoVertical);
  if ActionsList.ShowScrollBars <> ShowBars then
    ActionsList.ShowScrollBars := ShowBars;
  if Assigned(FHeightChanged) then
    FHeightChanged(Reserve);
end;

procedure TActionBarFrame.BindStripHeight(const AChanged: TProc<Single>);
begin
  FHeightChanged := AChanged;
  ActionsResized(ActionsList);
end;

procedure TActionBarFrame.ShowActionStatus(const AMessage: string);
begin
  Hint := AMessage;
  ShowHint := AMessage <> '';
end;

procedure TActionBarFrame.ActionClick(const Sender: TCustomListBox; const Item: TListBoxItem);
begin
  FPresenter.Activate(Item.Index);
end;

constructor TActionBarFactory.Create(const ADispatch: IActionDispatcher;
  const ABindings: TBindingSource);
begin
  inherited Create;
  FDispatch := ADispatch;
  FBindings := ABindings;
end;

function TActionBarFactory.MakeFrame(const ASpec: TFrameSpec): TFrameInstance;
var
  View: TActionBarFrame;
begin
  Result := Default(TFrameInstance);
  View := TActionBarFrame.Create(nil);
  try
    View.Attach(TActionBarPresenter.Create(View, FDispatch, FBindings, ASpec));
    Result.View := View;
    Result.BindStripHeight := View.BindStripHeight;
  except
    View.Free;
    raise;
  end;
end;

end.
