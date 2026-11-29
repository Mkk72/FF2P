unit FF2P.Fmx.ActionBar;

interface

uses
  System.Classes,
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
    procedure ActionClick(const Sender: TCustomListBox; const Item: TListBoxItem);
  private
    FPresenter: TActionBarPresenter;
  public
    destructor Destroy; override;
    procedure Attach(APresenter: TActionBarPresenter);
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
  except
    View.Free;
    raise;
  end;
end;

end.
