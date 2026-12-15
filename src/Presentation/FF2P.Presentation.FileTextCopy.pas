unit FF2P.Presentation.FileTextCopy;

interface

uses
  System.SysUtils,
  FF2P.Core.FilePorts,
  FF2P.Core.Operations,
  FF2P.Presentation.Skin;

const
  CopyNamesCommandId = 'files.copy-names';
  CopyPathsCommandId = 'files.copy-paths';
  CopyDirectoryPathCommandId = 'files.copy-directory-path';
  CopyUncPathsCommandId = 'files.copy-unc-paths';
  CopyDetailsCommandId = 'files.copy-details';
  CopyDetailsNoHeaderCommandId = 'files.copy-details-no-header';

type
  TFileTextSource = reference to function(const ASource: string): TArray<TFileEntry>;
  TDirectoryPathSource = reference to function(const ASource: string): string;
  TClipboardLines = reference to function(const ASource: string): TArray<string>;
  TUncResolver = reference to function(const APath: string): string;

  TFileTextAction = class(TInterfacedObject, IOperation<TSkinBinding, TNoOutput>)
  private
    FLines: TClipboardLines;
    FWrite: TProc<string>;
    FEmptyMessage, FSuccessMessage: string;
  public
    constructor Create(const ALines: TClipboardLines; const AWrite: TProc<string>;
      const AEmptyMessage, ASuccessMessage: string);
    function Execute(const AInput: TSkinBinding; const AContext: TOperationContext;
      out AOutput: TNoOutput): TOperationOutcome;
  end;

function FileTextLines(const ASource: TFileTextSource; AFullPath: Boolean): TClipboardLines;
function DirectoryTextLines(const ASource: TDirectoryPathSource): TClipboardLines;
function FileUncLines(const ASource: TFileTextSource; const AResolve: TUncResolver): TClipboardLines;

implementation

function FileUncLines(const ASource: TFileTextSource; const AResolve: TUncResolver): TClipboardLines;
begin
  Result :=
    function(const APanel: string): TArray<string>
    var
      Entries: TArray<TFileEntry>;
      Index: Integer;
      Path: string;
    begin
      Entries := ASource(APanel);
      SetLength(Result, Length(Entries));
      for Index := 0 to High(Entries) do
      begin
        Path := Entries[Index].Location.Path;
        if Assigned(AResolve) then
          Path := AResolve(Path);
        Result[Index] := Path;
      end;
    end;
end;

function FileTextLines(const ASource: TFileTextSource; AFullPath: Boolean): TClipboardLines;
begin
  Result :=
    function(const APanel: string): TArray<string>
    var
      Entries: TArray<TFileEntry>;
      Index: Integer;
    begin
      Entries := ASource(APanel);
      SetLength(Result, Length(Entries));
      for Index := 0 to High(Entries) do
        if AFullPath then
          Result[Index] := Entries[Index].Location.Path
        else
          Result[Index] := Entries[Index].Name;
    end;
end;

function DirectoryTextLines(const ASource: TDirectoryPathSource): TClipboardLines;
begin
  Result :=
    function(const APanel: string): TArray<string>
    var
      Path: string;
    begin
      Path := ASource(APanel);
      if Path = '' then
        Result := nil
      else
        Result := [Path];
    end;
end;

constructor TFileTextAction.Create(const ALines: TClipboardLines; const AWrite: TProc<string>;
  const AEmptyMessage, ASuccessMessage: string);
begin
  inherited Create;
  FLines := ALines;
  FWrite := AWrite;
  FEmptyMessage := AEmptyMessage;
  FSuccessMessage := ASuccessMessage;
end;

function TFileTextAction.Execute(const AInput: TSkinBinding; const AContext: TOperationContext;
  out AOutput: TNoOutput): TOperationOutcome;
var
  Lines: TArray<string>;
begin
  AOutput := Default(TNoOutput);
  if AContext.IsCancelled then
    Exit(TOperationOutcome.Create(osCancelled));
  Lines := FLines(AInput.Source);
  if Length(Lines) = 0 then
    Exit(TOperationOutcome.Create(osFailed, FEmptyMessage));
  try
    FWrite(string.Join(sLineBreak, Lines));
    Result := TOperationOutcome.Create(osSucceeded, Format(FSuccessMessage, [Length(Lines)]));
  except
    on Error: Exception do
      Result := TOperationOutcome.Create(osFailed, Error.Message);
  end;
end;

end.
