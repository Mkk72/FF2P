unit FF2P.Fmx.NameFocus;

interface

uses
  System.Classes,
  FMX.Forms,
  FMX.Edit,
  FF2P.Presentation.NameEdit;

procedure SelectName(AEdit: TCustomEdit; AKind: TNameEditKind);
{ Focuses AEdit and selects the name. Showing a form can move the focus and select
  the whole text afterwards, so the selection is repeated once the form is up. }
procedure FocusName(AForm: TCustomForm; AEdit: TCustomEdit; AKind: TNameEditKind);
{ Puts the caret into AEdit when the form is shown. OnActivate is not used: Windows
  does not send it when the form opens behind another program. }
procedure FocusNameOnOpen(AForm: TCustomForm; AEdit: TCustomEdit;
  AKind: TNameEditKind);

implementation

type
  TNameFocus = class(TComponent)
  private
    FForm: TCustomForm;
    FEdit: TCustomEdit;
    FKind: TNameEditKind;
    FNext: TNotifyEvent;
    procedure Shown(Sender: TObject);
    procedure Apply;
  public
    constructor Create(AForm: TCustomForm; AEdit: TCustomEdit; AKind: TNameEditKind); reintroduce;
    destructor Destroy; override;
  end;

procedure SelectName(AEdit: TCustomEdit; AKind: TNameEditKind);
var
  Range: TNameRange;
begin
  Range := NameEditRange(AEdit.Text, AKind);
  AEdit.SelStart := Range.Start;
  AEdit.SelLength := Range.Length;
end;

constructor TNameFocus.Create(AForm: TCustomForm; AEdit: TCustomEdit; AKind: TNameEditKind);
begin
  inherited Create(AForm);
  FForm := AForm;
  FEdit := AEdit;
  FKind := AKind;
end;

destructor TNameFocus.Destroy;
begin
  TThread.RemoveQueuedEvents(nil, Apply);
  inherited;
end;

procedure TNameFocus.Apply;
begin
  FForm.ActiveControl := FEdit;
  FEdit.SetFocus;
  SelectName(FEdit, FKind);
end;

procedure FocusName(AForm: TCustomForm; AEdit: TCustomEdit; AKind: TNameEditKind);
var
  Focus: TNameFocus;
begin
  Focus := TNameFocus.Create(AForm, AEdit, AKind);
  Focus.Apply;
  TThread.ForceQueue(nil, Focus.Apply);
end;

procedure TNameFocus.Shown(Sender: TObject);
begin
  Apply;
  TThread.ForceQueue(nil, Apply);
  if Assigned(FNext) then
    FNext(Sender);
end;

procedure FocusNameOnOpen(AForm: TCustomForm; AEdit: TCustomEdit;
  AKind: TNameEditKind);
var
  Focus: TNameFocus;
begin
  Focus := TNameFocus.Create(AForm, AEdit, AKind);
  Focus.FNext := AForm.OnShow;
  AForm.OnShow := Focus.Shown;
end;

end.
