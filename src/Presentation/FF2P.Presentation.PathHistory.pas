unit FF2P.Presentation.PathHistory;

interface

uses
  System.SysUtils;

const
  PathHistoryRowHeight = 22;
  PathHistoryMaxVisibleRows = 12;
  DefaultDirectoryHistoryLimit = 30;
  MinDirectoryHistoryLimit = 5;
  MaxDirectoryHistoryLimit = 100;
  DefaultDirectoryHistoryWidth = 0;
  MinDirectoryHistoryWidth = 240;
  MaxDirectoryHistoryWidth = 1200;

type
  TDirectoryHistorySettings = record
    RecentLimit: Integer;
    PopupWidth: Integer;
    ShowIcons: Boolean;
  end;

function DefaultDirectoryHistorySettings: TDirectoryHistorySettings;
function PathHistoryInitialIndex(const AItems: TArray<string>;
  const AInitial: string): Integer;
function PathHistoryPopupHeight(AItemCount: Integer): Single;

implementation

function DefaultDirectoryHistorySettings: TDirectoryHistorySettings;
begin
  Result.RecentLimit := DefaultDirectoryHistoryLimit;
  Result.PopupWidth := DefaultDirectoryHistoryWidth;
  Result.ShowIcons := True;
end;

function PathHistoryInitialIndex(const AItems: TArray<string>;
  const AInitial: string): Integer;
var
  Index: Integer;
begin
  for Index := 0 to High(AItems) do
    if SameText(AItems[Index], AInitial) then
      Exit(Index);
  if Length(AItems) > 0 then
    Result := 0
  else
    Result := -1;
end;

function PathHistoryPopupHeight(AItemCount: Integer): Single;
var
  Rows: Integer;
begin
  if AItemCount <= 0 then
    Exit(PathHistoryRowHeight);
  Rows := AItemCount;
  if Rows > PathHistoryMaxVisibleRows then
    Rows := PathHistoryMaxVisibleRows;
  Result := Rows * PathHistoryRowHeight;
end;

end.
