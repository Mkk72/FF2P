unit FF2P.Presentation.SelectionMask;

interface

uses
  System.SysUtils,
  FF2P.Presentation.Language,
  FF2P.Presentation.Search;

type
  TSelectionMaskMode = (smmMark, smmClear);

function SelectionMaskCaption(const ALanguage: IUiLanguage; AMode: TSelectionMaskMode): string;
function SelectionMaskPromptText(const ALanguage: IUiLanguage): string;
function SelectionMaskTemplatesText(const ALanguage: IUiLanguage): string;
function SelectionMaskTemplateButtonText(const ALanguage: IUiLanguage): string;
function SelectionMaskScopeNames(const ALanguage: IUiLanguage): TArray<string>;
function SelectionMaskTemplateNames(const AStore: IFileFilterPresetStore): TArray<string>;

implementation

function SelectionMaskCaption(const ALanguage: IUiLanguage; AMode: TSelectionMaskMode): string;
begin
  if AMode = smmClear then
    Result := UiText(ALanguage, 'selection.mask.clear', 'Clear selection')
  else
    Result := UiText(ALanguage, 'selection.mask.mark', 'Add selection');
end;

function SelectionMaskPromptText(const ALanguage: IUiLanguage): string;
begin
  Result := UiText(ALanguage, 'selection.mask.prompt',
    'Enter a file mask (example: *.txt;*.doc) or a regular expression with ''<''' +
    ', for example, <[ab].*');
end;

function SelectionMaskTemplatesText(const ALanguage: IUiLanguage): string;
begin
  Result := UiText(ALanguage, 'selection.mask.templates',
    'or select a file type by template:');
end;

function SelectionMaskTemplateButtonText(const ALanguage: IUiLanguage): string;
begin
  Result := UiText(ALanguage, 'selection.mask.template', 'Template...');
end;

function SelectionMaskScopeNames(const ALanguage: IUiLanguage): TArray<string>;
begin
  Result := [
    UiText(ALanguage, 'selection.mask.scope_all', 'Files and folders'),
    UiText(ALanguage, 'selection.mask.scope_files', 'Files'),
    UiText(ALanguage, 'selection.mask.scope_folders', 'Folders')
  ];
end;

function SelectionMaskTemplateNames(const AStore: IFileFilterPresetStore): TArray<string>;
begin
  if Assigned(AStore) then
    Result := AStore.Names
  else
    Result := nil;
end;

end.
