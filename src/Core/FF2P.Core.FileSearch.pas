unit FF2P.Core.FileSearch;

interface

uses
  FF2P.Core.FilePorts,
  FF2P.Core.Operations;

type
  TFileSearchRequest = record
    Root: TFileLocation;
    NameMask, Content: string;
    Recursive, MatchCase: Boolean;
  end;

  ISearchFileText = interface
    function Contains(const AFile: TFileLocation; const AText: string; AMatchCase: Boolean;
      const AContext: TOperationContext): Boolean;
  end;

  TFileSearch = class(TInterfacedObject,
    IOperation<TFileSearchRequest, TArray<TFileEntry>>)
  private
    FDirectories: IDirectoryReader;
    FText: ISearchFileText;
  public
    constructor Create(const ADirectories: IDirectoryReader; const AText: ISearchFileText);
    function Execute(const AInput: TFileSearchRequest; const AContext: TOperationContext;
      out AOutput: TArray<TFileEntry>): TOperationOutcome;
  end;

implementation

uses
  System.Classes,
  System.Generics.Collections,
  System.Masks,
  System.SysUtils;

constructor TFileSearch.Create(const ADirectories: IDirectoryReader; const AText: ISearchFileText);
begin
  inherited Create;
  FDirectories := ADirectories;
  FText := AText;
end;

function TFileSearch.Execute(const AInput: TFileSearchRequest; const AContext: TOperationContext;
  out AOutput: TArray<TFileEntry>): TOperationOutcome;
var
  Pending: TStack<TFileLocation>;
  Found: TList<TFileEntry>;
  Mask: TMask;
  Directory: TFileLocation;
  Entry: TFileEntry;
  Entries: TArray<TFileEntry>;
  Pattern: string;
  Inaccessible: Integer;
begin
  AOutput := nil;
  Pattern := AInput.NameMask.Trim;
  if (Pattern = '') or (Pattern = '*.*') then
    Pattern := '*';
  Mask := TMask.Create(Pattern);
  try
    Pending := TStack<TFileLocation>.Create;
    Found := TList<TFileEntry>.Create;
    try
      Inaccessible := 0;
      Pending.Push(AInput.Root);
      while Pending.Count > 0 do
      begin
        if AContext.IsCancelled then
          Break;
        Directory := Pending.Pop;
        Result := FDirectories.List(Directory, AContext, Entries);
        if Result.Status = osCancelled then
          Exit;
        if Result.Status <> osSucceeded then
        begin
          if Directory.Path = AInput.Root.Path then
            Exit;
          Inc(Inaccessible);
          Continue;
        end;
        for Entry in Entries do
        begin
          if AContext.IsCancelled then
            Break;
          if Entry.IsDirectory then
          begin
            if AInput.Recursive and not Entry.IsReparsePoint then
              Pending.Push(Entry.Location);
            Continue;
          end;
          if not Mask.Matches(Entry.Name) then
            Continue;
          try
            if (AInput.Content = '') or FText.Contains(Entry.Location, AInput.Content,
              AInput.MatchCase, AContext) then
              Found.Add(Entry);
          except
            on EInOutError do
              Inc(Inaccessible);
            on EStreamError do
              Inc(Inaccessible);
          end;
        end;
      end;
      AOutput := Found.ToArray;
      if AContext.IsCancelled then
        Exit(TOperationOutcome.Create(osCancelled));
      if Inaccessible > 0 then
        Exit(TOperationOutcome.Create(osPartial, Format('%d paths could not be read', [Inaccessible])));
      Result := TOperationOutcome.Create(osSucceeded);
    finally
      Found.Free;
      Pending.Free;
    end;
  finally
    Mask.Free;
  end;
end;

end.
