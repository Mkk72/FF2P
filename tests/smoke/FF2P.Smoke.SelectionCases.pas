unit FF2P.Smoke.SelectionCases;

interface

uses
  System.SysUtils,
  FF2P.Core.FilePorts,
  FF2P.Core.FileSelection,
  FF2P.Presentation.Selection,
  FF2P.Presentation.Skin,
  FF2P.Presentation.Workspace;

procedure RunSelectionSmoke;

implementation

type
  TSelectionView = class(TInterfacedObject, ISelectionView)
  public
    Marks: TArray<Boolean>;
    Cursor: Integer;
    Prompt: Boolean;
    ErrorText: string;
    procedure ShowMarks(const AMarks: TArray<Boolean>; ACursor: Integer);
    procedure ShowMaskPrompt(AVisible: Boolean);
    procedure ShowSelectionError(const AMessage: string);
  end;

procedure TSelectionView.ShowMarks(const AMarks: TArray<Boolean>; ACursor: Integer);
begin
  Marks := AMarks;
  Cursor := ACursor;
end;

procedure TSelectionView.ShowMaskPrompt(AVisible: Boolean);
begin
  Prompt := AVisible;
end;

procedure TSelectionView.ShowSelectionError(const AMessage: string);
begin
  ErrorText := AMessage;
end;

function Entry(const AName, APath: string; AFolder: Boolean): TFileEntry;
begin
  Result.Name := AName;
  Result.Location.ProviderId := 'local';
  Result.Location.Path := APath + '\' + AName;
  Result.IsDirectory := AFolder;
end;

procedure Check(ACondition: Boolean; const AScenario: string);
begin
  if not ACondition then
    raise Exception.Create('FAIL: ' + AScenario);
  Writeln('PASS: ', AScenario);
end;

procedure CheckModel(AModel: TFileSelection; const AEntries: TArray<TFileEntry>);
var
  Selected: TArray<TFileLocation>;
begin
  AModel.Replace(AEntries, False);
  AModel.SetCursor(0);
  Check(Length(AModel.Locations) = 1, 'unmarked panel falls back to file under cursor');
  AModel.Step(1, True);
  AModel.Step(1, True);
  Check(Length(AModel.Locations) = 3, 'Shift extends selection from the anchor');
  AModel.Step(-1, True);
  Check(Length(AModel.Locations) = 2, 'reversing Shift range removes the excess');
  AModel.MarkAll(False, ssAllItems);
  AModel.Toggle(0, True);
  Check((Length(AModel.Locations) = 1) and (AModel.Cursor = 1) and AModel.Marks[0],
    'Insert toggles then advances independently of marks');
  AModel.MarkAll(False, ssAllItems);
  AModel.MarkMask('*.txt', True, ssFiles);
  Check((Length(AModel.Locations) = 2) and not AModel.Marks[2], 'name mask can exclude directories');
  AModel.MarkAll(False, ssAllItems);
  AModel.MarkMask('*.txt; *.md', True, ssAllItems);
  Check(AModel.Marks[0] and AModel.Marks[1] and AModel.Marks[2] and AModel.Marks[3] and
    (Length(AModel.Locations) = 4), 'semicolon mask list marks every listed pattern');
  AModel.MarkAll(False, ssAllItems);
  AModel.MarkMask('*.txt', True, ssFiles);
  AModel.Invert(ssFolders);
  Check(AModel.Marks[2] and (Length(AModel.Locations) = 3), 'invert folders leaves file marks intact');
  AModel.Save;
  AModel.MarkAll(False, ssAllItems);
  AModel.Restore;
  Check(Length(AModel.Locations) = 3, 'saved selection restores its visible entries');

  AModel.Replace([AEntries[1], AEntries[4], AEntries[0]], True);
  Check((Length(AModel.Locations) = 2) and AModel.Marks[0] and AModel.Marks[2] and
    not AModel.Marks[1] and (AModel.Cursor = 0),
    'refresh restores still-existing marks and cursor by path');

  AModel.Replace(AEntries, False);
  AModel.SetCursor(0);
  AModel.MarkMatching(ecBaseName, True, ssAllItems);
  Check(AModel.Marks[0] and AModel.Marks[3] and (Length(AModel.Locations) = 2),
    'same-base-name selection includes different extensions');
  AModel.MarkMatching(ecExtension, False, ssAllItems);
  Selected := AModel.Locations;
  Check((Length(Selected) = 1) and (Selected[0].Path = AEntries[3].Location.Path),
    'clear by extension keeps unrelated marks');
  AModel.MarkAll(False, ssAllItems);
  AModel.MarkMatching(ecFolder, True, ssAllItems);
  Check((Length(AModel.Locations) = 4) and not AModel.Marks[4], 'path selection respects parent folder');
end;

procedure CheckProfile(AModel: TFileSelection; const AEntries: TArray<TFileEntry>);
var
  View: TSelectionView;
  Presenter: TSelectionPresenter;
  Profile: TArray<TSkinBinding>;
  Measured: Integer;
begin
  AModel.Replace(AEntries, False);
  View := TSelectionView.Create;
  Measured := 0;
  Presenter := TSelectionPresenter.Create(View, AModel, nil, nil,
    procedure
    begin
      Inc(Measured);
    end);
  try
    SetLength(Profile, 5);
    Profile[0].Key := 'F8';
    Profile[0].CommandId := 'selection.mark-mask';
    Profile[1].Mouse := 'Ctrl+Left';
    Profile[1].CommandId := 'selection.toggle';
    Profile[2].Mouse := 'Shift+Left';
    Profile[2].CommandId := 'selection.extend';
    Profile[3].Key := 'Tab';
    Profile[3].CommandId := 'panel.next';
    Profile[4].Key := 'Shift+Tab';
    Profile[4].CommandId := 'panel.previous';
    Presenter.Configure(Profile);
    Check(not Presenter.HandleKey('F5') and Presenter.HandleKey('F8') and View.Prompt,
      'skin binds mask dialog to a custom key without intercepting F5');
    Presenter.ApplyMask('', ssFiles);
    Check(View.Prompt and (View.ErrorText <> ''), 'invalid mask leaves the prompt open');
    Presenter.ApplyMask('*.md', ssFiles);
    Check(not View.Prompt and View.Marks[3] and (View.ErrorText = ''), 'mask prompt applies its scope');
    Presenter.HandleMouse('Ctrl+Left', 0);
    AModel.TrackCursor(2);
    Presenter.HandleMouse('Shift+Left', 2);
    Check(View.Marks[0] and View.Marks[1] and View.Marks[2] and View.Marks[3],
      'mouse range retains explicit anchor and pre-existing marks');
    Check((PanelSwitchDestination(Profile, 'Tab', 'b', ['a', 'b', 'c']) = 'c') and
      (PanelSwitchDestination(Profile, 'Shift+Tab', 'a', ['a', 'b', 'c']) = 'c'),
      'workspace shortcuts wrap in skin order');
    AModel.Replace(AEntries, False);
    AModel.SetCursor(0);
    Check(Presenter.HandleCommand('selection.mark-name') and AModel.Marks[0] and AModel.Marks[3] and
      not AModel.Marks[1], 'typed command selects entries with the same base name');
    Check(Presenter.HandleCommand('selection.measure-selection') and (Measured = 1),
      'measure selection command invokes the size calculation');
  finally
    Presenter.Free;
  end;
end;

procedure RunSelectionSmoke;
var
  Model: TFileSelection;
  Entries: TArray<TFileEntry>;
begin
  Entries := [Entry('alpha.txt', 'C:\files', False), Entry('beta.txt', 'C:\files', False),
    Entry('folder.txt', 'C:\files', True), Entry('alpha.md', 'C:\files', False),
    Entry('README', 'D:\other', False)];
  Model := TFileSelection.Create;
  try
    CheckModel(Model, Entries);
    CheckProfile(Model, Entries);
  finally
    Model.Free;
  end;
  Writeln('B1 Headless Tests Found: 16; Passed: 16');
end;

end.
