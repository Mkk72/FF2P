unit FF2P.Presentation.Language;

interface

type
  IUiLanguage = interface
    function Text(const AKey, AFallback: string): string;
  end;

  TLanguageOption = record
    Code, Name: string;
  end;

  TLanguageOptions = TArray<TLanguageOption>;

function UiText(const ALanguage: IUiLanguage; const AKey, AFallback: string): string;
procedure SetCurrentUiLanguage(const ALanguage: IUiLanguage);
function CurrentUiText(const AKey, AFallback: string): string;

implementation

var
  CurrentUiLanguage: IUiLanguage;

procedure SetCurrentUiLanguage(const ALanguage: IUiLanguage);
begin
  CurrentUiLanguage := ALanguage;
end;

function CurrentUiText(const AKey, AFallback: string): string;
begin
  Result := UiText(CurrentUiLanguage, AKey, AFallback);
end;

function UiText(const ALanguage: IUiLanguage; const AKey, AFallback: string): string;
begin
  if Assigned(ALanguage) then
    Exit(ALanguage.Text(AKey, AFallback));
  Result := AFallback;
end;

end.
