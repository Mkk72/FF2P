unit FF2P.Presentation.TemplatePicker;

interface

uses
  System.SysUtils;

type
  TTemplatePickerActions = record
    Names: TFunc<TArray<string>>;
    Preview: TFunc<string, string>;
    Load, Save, Remove: TProc<string>;
  end;

  ITemplatePickerView = interface
    procedure ShowTemplates(const ANames: TArray<string>; const ASelected: string);
    procedure ShowPreview(const AText: string);
    procedure ShowError(const AText: string);
  end;

  TTemplatePickerPresenter = class
  private
    FView: ITemplatePickerView;
    FActions: TTemplatePickerActions;
    procedure Execute(const AAction: TProc<string>; const AName: string; ARefresh: Boolean);
  public
    constructor Create(const AView: ITemplatePickerView; const AActions: TTemplatePickerActions);
    procedure Refresh(const ASelected: string = '');
    procedure Select(const AName: string);
    procedure Load(const AName: string);
    procedure Save(const AName: string);
    procedure Remove(const AName: string);
  end;

implementation

constructor TTemplatePickerPresenter.Create(const AView: ITemplatePickerView;
  const AActions: TTemplatePickerActions);
begin
  inherited Create;
  FView := AView;
  FActions := AActions;
end;

procedure TTemplatePickerPresenter.Refresh(const ASelected: string);
begin
  try
    FView.ShowTemplates(FActions.Names(), ASelected);
    Select(ASelected);
  except
    on Error: Exception do
      FView.ShowError(Error.Message);
  end;
end;

procedure TTemplatePickerPresenter.Select(const AName: string);
begin
  try
    FView.ShowPreview(FActions.Preview(AName));
  except
    on Error: Exception do
      FView.ShowError(Error.Message);
  end;
end;

procedure TTemplatePickerPresenter.Execute(const AAction: TProc<string>; const AName: string;
  ARefresh: Boolean);
begin
  if AName.Trim = '' then
    Exit;
  try
    AAction(AName.Trim);
    FView.ShowError('');
    if ARefresh then
      Refresh(AName.Trim);
  except
    on Error: Exception do
      FView.ShowError(Error.Message);
  end;
end;

procedure TTemplatePickerPresenter.Load(const AName: string);
begin
  Execute(FActions.Load, AName, False);
end;

procedure TTemplatePickerPresenter.Save(const AName: string);
begin
  Execute(FActions.Save, AName, True);
end;

procedure TTemplatePickerPresenter.Remove(const AName: string);
begin
  Execute(FActions.Remove, AName, True);
end;

end.
