unit FF2P.Presentation.PanelChrome;

interface

type
  TPanelChromePart = (pcFilter, pcColumns, pcPath);
  TPanelChromeState = set of TPanelChromePart;

function TogglePanelChrome(const AState: TPanelChromeState;
  APart: TPanelChromePart): TPanelChromeState;
function PanelChromeVisible(const AState: TPanelChromeState; APart: TPanelChromePart;
  APathBarVisible, ASearchActive: Boolean): Boolean;
function PanelChromeButtonVisible(APathBarVisible: Boolean): Boolean;

implementation

function TogglePanelChrome(const AState: TPanelChromeState;
  APart: TPanelChromePart): TPanelChromeState;
begin
  Result := AState;
  if APart in Result then
    Exclude(Result, APart)
  else
    Include(Result, APart);
end;

function PanelChromeVisible(const AState: TPanelChromeState; APart: TPanelChromePart;
  APathBarVisible, ASearchActive: Boolean): Boolean;
begin
  Result := APathBarVisible and not ASearchActive and (APart in AState);
end;

function PanelChromeButtonVisible(APathBarVisible: Boolean): Boolean;
begin
  Result := APathBarVisible;
end;

end.
