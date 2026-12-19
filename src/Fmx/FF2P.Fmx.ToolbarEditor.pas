unit FF2P.Fmx.ToolbarEditor;

interface

uses
  System.Classes, System.SysUtils, System.Rtti, System.Generics.Collections, System.Types,
  FMX.Types, FMX.Graphics, FMX.NumberBox, FMX.Controls, FMX.Forms, FMX.Layouts,
  FMX.StdCtrls, FMX.Edit, FMX.Memo, FMX.Objects, FMX.ListBox, FMX.Grid, FMX.Dialogs,
  FF2P.Fmx.AppFonts,
  FF2P.Presentation.Toolbar, FF2P.Presentation.Language;

type
  TToolbarEditorForm = class(TForm, IToolbarEditorDialog)
    Catalog: TStringGrid;
    IconColumn, CaptionColumn, TargetColumn: TStringColumn;
    Editor, Footer, CommandOptions, FileOptions: TLayout;
    AddButton, ApplyButton, RemoveButton, UpButton, DownButton, OkButton, CancelButton: TButton;
    IconBrowse, FileBrowse, DirectoryBrowse, ExportIconButton: TButton;
    IconEdit, HintEdit, PathEdit, ArgumentsEdit, DirectoryEdit: TEdit;
    CaptionEdit: TMemo;
    IconPreview: TImage;
    GlyphPreview, Status: TLabel;
    IconLabel, CaptionLabel, HintLabel, PathLabel, ArgumentsLabel, DirectoryLabel,
      WindowLabel, GroupLabel, CommandLabel: TLabel;
    RunFile, RunWindows, RunFF2P: TRadioButton;
    GroupCombo, CommandCombo, WindowMode, PanelCombo: TComboBox;
    PanelHeader: TLayout;
    PanelLabel, IconSizeLabel, SmallSizeLabel: TLabel;
    NormalSize, SmallSize, ButtonWidthEdit: TNumberBox;
    ButtonWidthLabel: TLabel;
    SystemStyle, FlatStyle, SmallIcons: TCheckBox;
    FileDialog: TOpenDialog;
    SaveIconDialog: TSaveDialog;
    procedure RowChanged(Sender: TObject);
    procedure DrawIconCell(Sender: TObject; const Canvas: TCanvas; const Column: TColumn;
      const Bounds: TRectF; const Row: Integer; const Value: TValue; const State: TGridDrawStates);
    procedure PageChanged(Sender: TObject);
    procedure NewClick(Sender: TObject);
    procedure ApplyClick(Sender: TObject);
    procedure RemoveClick(Sender: TObject);
    procedure MoveClick(Sender: TObject);
    procedure KindChanged(Sender: TObject);
    procedure GroupChanged(Sender: TObject);
    procedure PreviewChanged(Sender: TObject);
    procedure ExportIconClick(Sender: TObject);
    procedure BrowseClick(Sender: TObject);
    procedure AcceptClick(Sender: TObject);
    procedure CancelClick(Sender: TObject);
  private
    FEditor: TToolbarEditor;
    FIcons: TObjectList<TBitmap>;
    FLanguage: IUiLanguage;
    FChoices: TArray<TToolbarChoice>;
    FItems, FAllItems: TArray<TToolbarItem>;
    FAllChoices: TArray<TToolbarChoice>;
    FPage: TToolbarPage;
    FIndex: Integer;
    FUpdating: Boolean;
    procedure OpenPage(APage: TToolbarPage);
    procedure StorePage;
    function SelectedKind: TToolbarKind;
    procedure ShowList(AIndex: Integer);
    procedure ShowItem(const AItem: TToolbarItem);
    procedure RebuildGroups;
    procedure RebuildCommands(const AGroup, ATarget: string);
    function ReadItem: TToolbarItem;
    function HasDraft: Boolean;
  public
    function Edit(const AItems: TArray<TToolbarItem>; const AChoices: TArray<TToolbarChoice>;
      const ALanguage: IUiLanguage; APage: TToolbarPage; const AStyle: TToolbarAppearance;
      out AResult: TArray<TToolbarItem>; out AResultStyle: TToolbarAppearance;
      out ASelectedPage: TToolbarPage): Boolean;
  end;

implementation

uses
  System.IOUtils, System.UITypes, FF2P.Fmx.ToolbarIcons;

{$R *.fmx}

function TToolbarEditorForm.Edit(const AItems: TArray<TToolbarItem>;
  const AChoices: TArray<TToolbarChoice>; const ALanguage: IUiLanguage;
  APage: TToolbarPage; const AStyle: TToolbarAppearance; out AResult: TArray<TToolbarItem>;
  out AResultStyle: TToolbarAppearance; out ASelectedPage: TToolbarPage): Boolean;
begin
  FLanguage := ALanguage;
  Caption := UiText(ALanguage, 'toolbar.title', Caption);
  IconColumn.Header := UiText(ALanguage, 'toolbar.icon_column', IconColumn.Header);
  CaptionColumn.Header := UiText(ALanguage, 'toolbar.name_column', CaptionColumn.Header);
  TargetColumn.Header := UiText(ALanguage, 'toolbar.command_column', TargetColumn.Header);
  AddButton.Text := UiText(ALanguage, 'toolbar.add', AddButton.Text);
  ApplyButton.Text := UiText(ALanguage, 'toolbar.apply', ApplyButton.Text);
  RemoveButton.Text := UiText(ALanguage, 'toolbar.remove', RemoveButton.Text);
  UpButton.Text := UiText(ALanguage, 'toolbar.up', UpButton.Text);
  DownButton.Text := UiText(ALanguage, 'toolbar.down', DownButton.Text);
  CancelButton.Text := UiText(ALanguage, 'toolbar.cancel', CancelButton.Text);
  OkButton.Text := UiText(ALanguage, 'common.ok', 'OK');
  IconLabel.Text := UiText(ALanguage, 'toolbar.icon', IconLabel.Text);
  CaptionLabel.Text := UiText(ALanguage, 'toolbar.name', CaptionLabel.Text);
  HintLabel.Text := UiText(ALanguage, 'toolbar.hint', HintLabel.Text);
  PathLabel.Text := UiText(ALanguage, 'toolbar.path', PathLabel.Text);
  ArgumentsLabel.Text := UiText(ALanguage, 'toolbar.arguments', ArgumentsLabel.Text);
  DirectoryLabel.Text := UiText(ALanguage, 'toolbar.directory', DirectoryLabel.Text);
  WindowLabel.Text := UiText(ALanguage, 'toolbar.window', WindowLabel.Text);
  GroupLabel.Text := UiText(ALanguage, 'toolbar.group', GroupLabel.Text);
  CommandLabel.Text := UiText(ALanguage, 'toolbar.command', CommandLabel.Text);
  RunFile.Text := UiText(ALanguage, 'toolbar.program', RunFile.Text);
  RunWindows.Text := UiText(ALanguage, 'toolbar.run_windows', RunWindows.Text);
  RunFF2P.Text := UiText(ALanguage, 'toolbar.run_ff2p', RunFF2P.Text);
  WindowMode.Items.Add(UiText(ALanguage, 'toolbar.normal', 'Normal'));
  WindowMode.Items.Add(UiText(ALanguage, 'toolbar.minimized', 'Minimized'));
  WindowMode.Items.Add(UiText(ALanguage, 'toolbar.maximized', 'Maximized'));
  ExportIconButton.Text := UiText(ALanguage, 'toolbar.export_icon', ExportIconButton.Text);
  IconSizeLabel.Text := UiText(ALanguage, 'toolbar.size', IconSizeLabel.Text);
  SmallSizeLabel.Text := UiText(ALanguage, 'toolbar.small_size', SmallSizeLabel.Text);
  SystemStyle.Text := UiText(ALanguage, 'toolbar.system_style', SystemStyle.Text);
  FlatStyle.Text := UiText(ALanguage, 'toolbar.flat', FlatStyle.Text);
  SmallIcons.Text := UiText(ALanguage, 'toolbar.small', SmallIcons.Text);
  ButtonWidthLabel.Text := UiText(ALanguage, 'toolbar.button_width', ButtonWidthLabel.Text);
  ButtonWidthEdit.Min := ToolbarMinButtonWidth;
  ButtonWidthEdit.Max := ToolbarMaxButtonWidth;
  NormalSize.Value := AStyle.IconSize;
  SmallSize.Value := AStyle.SmallIconSize;
  SystemStyle.IsChecked := AStyle.SystemStyle;
  FlatStyle.IsChecked := AStyle.Flat;
  SmallIcons.IsChecked := AStyle.Small;
  PanelLabel.Text := UiText(ALanguage, 'toolbar.panel', 'Action bar');
  PanelCombo.Items.Add(UiText(ALanguage, 'toolbar.page_main', 'Main'));
  PanelCombo.Items.Add(UiText(ALanguage, 'toolbar.page_system', 'System'));
  PanelCombo.Items.Add(UiText(ALanguage, 'toolbar.page_user', 'User'));
  FAllItems := Copy(AItems);
  FAllChoices := AChoices + [
    TToolbarChoice.Make(tkFF2P, PanelLabel.Text, PanelCombo.Items[0], 'panel:0'),
    TToolbarChoice.Make(tkFF2P, PanelLabel.Text, PanelCombo.Items[1], 'panel:1'),
    TToolbarChoice.Make(tkFF2P, PanelLabel.Text, PanelCombo.Items[2], 'panel:2')];
  FIcons := TObjectList<TBitmap>.Create;
  try
    PanelCombo.ItemIndex := Ord(APage);
    OpenPage(APage);
    ApplyDialogFont(Self);
    Result := ShowModal = mrOk;
    if Result then
    begin
      AResult := FAllItems;
      AResultStyle.IconSize := Round(NormalSize.Value);
      AResultStyle.SmallIconSize := Round(SmallSize.Value);
      AResultStyle.SystemStyle := SystemStyle.IsChecked;
      AResultStyle.Flat := FlatStyle.IsChecked;
      AResultStyle.Small := SmallIcons.IsChecked;
      ASelectedPage := FPage;
    end;
  finally
    FreeAndNil(FEditor);
    FreeAndNil(FIcons);
  end;
end;

procedure TToolbarEditorForm.OpenPage(APage: TToolbarPage);
var
  Choices: TArray<TToolbarChoice>;
  Item: TToolbarItem;
  Choice: TToolbarChoice;
  Found: Boolean;
begin
  FreeAndNil(FEditor);
  FPage := APage;
  Choices := Copy(FAllChoices);
  for Item in ToolbarPageItems(FAllItems, APage) do
    if Item.Kind = tkFF2P then
    begin
      Found := False;
      for Choice in Choices do
        if (Choice.Kind = tkFF2P) and (Choice.Target = Item.Target) then
        begin
          Found := True;
          Break;
        end;
      if not Found then
        Choices := Choices + [TToolbarChoice.Make(tkFF2P,
          UiText(FLanguage, 'toolbar.imported', 'Imported'), Item.Caption, Item.Target)];
    end;
  FEditor := TToolbarEditor.Create(ToolbarPageItems(FAllItems, APage), Choices,
    FLanguage);
  ShowList(0);
end;

procedure TToolbarEditorForm.StorePage;
begin
  if HasDraft then
    FEditor.Update(FIndex, ReadItem);
  FAllItems := ToolbarOtherItems(FAllItems, FPage) + FEditor.Items;
end;

procedure TToolbarEditorForm.PageChanged(Sender: TObject);
begin
  if FUpdating or not Assigned(FEditor) or (PanelCombo.ItemIndex < 0) or
    (PanelCombo.ItemIndex = Ord(FPage)) then
    Exit;
  try
    StorePage;
    OpenPage(TToolbarPage(PanelCombo.ItemIndex));
    Status.Text := '';
  except
    on Error: Exception do
    begin
      FUpdating := True;
      try
        PanelCombo.ItemIndex := Ord(FPage);
      finally
        FUpdating := False;
      end;
      Status.Text := Error.Message;
    end;
  end;
end;

procedure TToolbarEditorForm.ShowList(AIndex: Integer);
var
  Index: Integer;
  Item: TToolbarItem;
  Choice: TToolbarChoice;
  Icon: TBitmap;
begin
  FItems := FEditor.Items;
  FUpdating := True;
  try
    FIcons.Clear;
    Catalog.RowCount := Length(FItems);
    for Index := 0 to High(FItems) do
    begin
      Item := FItems[Index];
      Icon := TBitmap.Create;
      FIcons.Add(Icon);
      LoadToolbarIcon(Item.Icon, Icon);
      if IsToolbarGlyph(Item.Icon) then
        Catalog.Cells[0, Index] := Item.Icon
      else
        Catalog.Cells[0, Index] := '';
      Catalog.Cells[1, Index] := Item.Caption;
      Catalog.Cells[2, Index] := Item.Target;
      for Choice in FEditor.Choices(Item.Kind) do
        if Choice.Target = Item.Target then
        begin
          Catalog.Cells[2, Index] := Choice.Caption;
          Break;
        end;
    end;
    if (AIndex >= 0) and (AIndex < Length(FItems)) then
      Catalog.Row := AIndex;
  finally
    FUpdating := False;
  end;
  if (AIndex >= 0) and (AIndex < Length(FItems)) then
  begin
    FIndex := AIndex;
    ShowItem(FItems[FIndex]);
  end
  else
  begin
    FIndex := -1;
    ShowItem(Default(TToolbarItem));
  end;
end;

procedure TToolbarEditorForm.DrawIconCell(Sender: TObject; const Canvas: TCanvas; const Column: TColumn;
  const Bounds: TRectF; const Row: Integer; const Value: TValue; const State: TGridDrawStates);
var
  Icon: TBitmap;
  Target: TRectF;
begin
  Column.DefaultDrawCell(Canvas, Bounds, Row, Value, State);
  if (Column <> IconColumn) or not Assigned(FIcons) or (Row < 0) or (Row >= FIcons.Count) then
    Exit;
  Icon := FIcons[Row];
  if Icon.IsEmpty then
    Exit;
  Target := RectF(0, 0, 18, 18);
  Target.Offset(Bounds.CenterPoint.X - 9, Bounds.CenterPoint.Y - 9);
  Canvas.DrawBitmap(Icon, RectF(0, 0, Icon.Width, Icon.Height), Target, 1);
end;

function TToolbarEditorForm.SelectedKind: TToolbarKind;
begin
  if RunWindows.IsChecked then
    Exit(tkWindows);
  if RunFF2P.IsChecked then
    Exit(tkFF2P);
  Result := tkProgram;
end;

procedure TToolbarEditorForm.ShowItem(const AItem: TToolbarItem);
begin
  FUpdating := True;
  try
    IconEdit.Text := AItem.Icon;
    CaptionEdit.Text := AItem.Caption;
    ButtonWidthEdit.Value := AItem.DisplayWidth;
    HintEdit.Text := AItem.Hint;
    PathEdit.Text := '';
    if AItem.Kind = tkProgram then
      PathEdit.Text := AItem.Target;
    ArgumentsEdit.Text := AItem.Arguments;
    DirectoryEdit.Text := AItem.Directory;
    WindowMode.ItemIndex := Ord(AItem.WindowMode);
    RunFile.IsChecked := AItem.Kind = tkProgram;
    RunWindows.IsChecked := AItem.Kind = tkWindows;
    RunFF2P.IsChecked := AItem.Kind = tkFF2P;
    RebuildGroups;
    RebuildCommands('', AItem.Target);
  finally
    FUpdating := False;
  end;
  PreviewChanged(IconEdit);
end;

procedure TToolbarEditorForm.RebuildGroups;
var
  Choice: TToolbarChoice;
begin
  FileOptions.Visible := SelectedKind = tkProgram;
  CommandOptions.Visible := not FileOptions.Visible;
  GroupCombo.Items.Clear;
  GroupCombo.Items.Add(UiText(FLanguage, 'toolbar.all', 'All groups'));
  for Choice in FEditor.Choices(SelectedKind) do
    if GroupCombo.Items.IndexOf(Choice.GroupName) < 0 then
      GroupCombo.Items.Add(Choice.GroupName);
  GroupCombo.ItemIndex := 0;
end;

procedure TToolbarEditorForm.RebuildCommands(const AGroup, ATarget: string);
var
  Index: Integer;
begin
  CommandCombo.Items.Clear;
  FChoices := FEditor.Choices(SelectedKind, AGroup);
  for Index := 0 to High(FChoices) do
  begin
    CommandCombo.Items.Add(FChoices[Index].Caption);
    if FChoices[Index].Target = ATarget then
      CommandCombo.ItemIndex := Index;
  end;
end;

procedure TToolbarEditorForm.KindChanged(Sender: TObject);
begin
  if FUpdating or not Assigned(FEditor) or not TRadioButton(Sender).IsChecked then
    Exit;
  FUpdating := True;
  try
    RebuildGroups;
    RebuildCommands('', '');
  finally
    FUpdating := False;
  end;
end;

procedure TToolbarEditorForm.GroupChanged(Sender: TObject);
var
  GroupName: string;
begin
  if FUpdating or not Assigned(FEditor) then
    Exit;
  GroupName := '';
  if GroupCombo.ItemIndex > 0 then
    GroupName := GroupCombo.Items[GroupCombo.ItemIndex];
  RebuildCommands(GroupName, '');
end;

procedure TToolbarEditorForm.RowChanged(Sender: TObject);
var
  NextIndex: Integer;
begin
  if FUpdating or not Assigned(FEditor) then
    Exit;
  NextIndex := Catalog.Row;
  if (NextIndex < 0) or (NextIndex >= Length(FItems)) or (NextIndex = FIndex) then
    Exit;
  try
    if HasDraft then
      FEditor.Update(FIndex, ReadItem);
    ShowList(NextIndex);
    Status.Text := '';
  except
    on Error: Exception do
    begin
      FUpdating := True;
      try
        if FIndex >= 0 then
          Catalog.Row := FIndex;
      finally
        FUpdating := False;
      end;
      Status.Text := Error.Message;
    end;
  end;
end;

procedure TToolbarEditorForm.NewClick(Sender: TObject);
begin
  try
    if HasDraft then
      FEditor.Update(FIndex, ReadItem);
    ShowList(-1);
    CaptionEdit.SetFocus;
    Status.Text := '';
  except
    on Error: Exception do
      Status.Text := Error.Message;
  end;
end;

function TToolbarEditorForm.ReadItem: TToolbarItem;
begin
  Result := Default(TToolbarItem);
  Result.Kind := SelectedKind;
  Result.Page := FPage;
  Result.Caption := CaptionEdit.Text;
  Result.ButtonWidth := Round(ButtonWidthEdit.Value);
  Result.Icon := IconEdit.Text.Trim;
  Result.Hint := HintEdit.Text.Trim;
  if Result.Kind = tkProgram then
  begin
    Result.Target := PathEdit.Text.Trim;
    Result.Arguments := ArgumentsEdit.Text;
    Result.Directory := DirectoryEdit.Text.Trim;
    Result.WindowMode := TToolbarWindow(WindowMode.ItemIndex);
  end
  else if CommandCombo.ItemIndex >= 0 then
    Result.Target := FChoices[CommandCombo.ItemIndex].Target;
end;

function TToolbarEditorForm.HasDraft: Boolean;
begin
  Result := (FIndex >= 0) or (CaptionEdit.Text.Trim <> '') or (PathEdit.Text.Trim <> '') or
    (CommandCombo.ItemIndex >= 0) or (IconEdit.Text.Trim <> '') or (HintEdit.Text.Trim <> '');
end;

procedure TToolbarEditorForm.ApplyClick(Sender: TObject);
begin
  try
    ShowList(FEditor.Update(FIndex, ReadItem));
    Status.Text := '';
  except
    on Error: Exception do
      Status.Text := Error.Message;
  end;
end;

procedure TToolbarEditorForm.RemoveClick(Sender: TObject);
begin
  FEditor.Remove(FIndex);
  ShowList(0);
end;

procedure TToolbarEditorForm.MoveClick(Sender: TObject);
var
  Step: Integer;
begin
  if FIndex < 0 then
    Exit;
  Step := 1;
  if Sender = UpButton then
    Step := -1;
  try
    FEditor.Update(FIndex, ReadItem);
    ShowList(FEditor.Move(FIndex, Step));
  except
    on Error: Exception do
      Status.Text := Error.Message;
  end;
end;

procedure TToolbarEditorForm.PreviewChanged(Sender: TObject);
begin
  IconPreview.Bitmap.SetSize(0, 0);
  GlyphPreview.Text := '';
  if not LoadToolbarIcon(IconEdit.Text, IconPreview.Bitmap) and IsToolbarGlyph(IconEdit.Text) then
    GlyphPreview.Text := IconEdit.Text;
  ExportIconButton.Enabled := not IconPreview.Bitmap.IsEmpty;
end;

procedure TToolbarEditorForm.ExportIconClick(Sender: TObject);
begin
  if IconPreview.Bitmap.IsEmpty or not SaveIconDialog.Execute then
    Exit;
  try
    SaveToolbarIcon(SaveIconDialog.FileName, IconPreview.Bitmap);
  except
    on Error: Exception do
      Status.Text := Error.Message;
  end;
end;

procedure TToolbarEditorForm.BrowseClick(Sender: TObject);
var
  Directory: string;
begin
  if Sender = DirectoryBrowse then
  begin
    Directory := DirectoryEdit.Text;
    if SelectDirectory(UiText(FLanguage, 'toolbar.directory', 'Working directory'), '', Directory) then
      DirectoryEdit.Text := Directory;
    Exit;
  end;
  if Sender = IconBrowse then
  begin
    FileDialog.Filter := 'Images|*.png;*.bmp;*.jpg;*.jpeg;*.ico|All files|*.*';
    FileDialog.FileName := IconEdit.Text;
    if FileDialog.Execute then
      IconEdit.Text := FileDialog.FileName;
  end
  else
  begin
    FileDialog.Filter := 'All files|*.*';
    FileDialog.FileName := PathEdit.Text;
    if FileDialog.Execute then
      PathEdit.Text := FileDialog.FileName;
  end;
end;

procedure TToolbarEditorForm.AcceptClick(Sender: TObject);
begin
  try
    StorePage;
    ModalResult := mrOk;
  except
    on Error: Exception do
      Status.Text := Error.Message;
  end;
end;

procedure TToolbarEditorForm.CancelClick(Sender: TObject);
begin
  ModalResult := mrCancel;
end;

end.
