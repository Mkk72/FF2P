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

implementation

function UiText(const ALanguage: IUiLanguage; const AKey, AFallback: string): string;
begin
  if Assigned(ALanguage) then
    Exit(ALanguage.Text(AKey, AFallback));
  Result := AFallback;
end;

end.
