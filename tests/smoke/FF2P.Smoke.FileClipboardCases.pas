unit FF2P.Smoke.FileClipboardCases;

interface

procedure RunFileClipboardSmoke;

implementation

uses
  System.SysUtils,
  FF2P.Core.FilePorts,
  FF2P.Core.FileClipboard,
  FF2P.Core.Operations,
  FF2P.Presentation.Skin,
  FF2P.Presentation.FileDrag,
  FF2P.Presentation.FileClipboard;

type
  TFakeFileClipboard = class(TInterfacedObject, IFileClipboard)
  public
    Files: TArray<TFileLocation>;
    Cut: Boolean;
    Present: Boolean;
    PutCount: Integer;
    procedure PutFiles(const ASources: TArray<TFileLocation>; ACut: Boolean);
    function TryGetFiles(out ASources: TArray<TFileLocation>; out ACut: Boolean): Boolean;
  end;

procedure TFakeFileClipboard.PutFiles(const ASources: TArray<TFileLocation>; ACut: Boolean);
begin
  Inc(PutCount);
  Files := ASources;
  Cut := ACut;
end;

function TFakeFileClipboard.TryGetFiles(out ASources: TArray<TFileLocation>;
  out ACut: Boolean): Boolean;
begin
  ASources := Files;
  ACut := Cut;
  Result := Present and (Length(Files) > 0);
end;

procedure Check(ACondition: Boolean; const AScenario: string);
begin
  if not ACondition then
    raise Exception.Create('FAIL: ' + AScenario);
  Writeln('PASS: ', AScenario);
end;

function Entry(const APath: string): TFileEntry;
begin
  Result := Default(TFileEntry);
  Result.Name := ExtractFileName(APath);
  Result.Location.ProviderId := 'local';
  Result.Location.Path := APath;
end;

function MakeBinding(const ASource: string): TSkinBinding;
begin
  Result := Default(TSkinBinding);
  Result.Key := 'Ctrl+C';
  Result.Source := ASource;
end;

procedure RunFileClipboardSmoke;
var
  Clipboard: TFakeFileClipboard;
  Context: TOperationContext;
  Entries: TArray<TFileEntry>;
  CopyAction, CutAction: TFileClipboardCopyAction;
  PasteAction: TFileClipboardPasteAction;
  Outcome: TOperationOutcome;
  Output: TNoOutput;
  Started: Boolean;
  Request: TFileDragRequest;
  StartedPanel: string;
  StartedDestination: TFileLocation;
  Destination: TFileLocation;
  Binding: TSkinBinding;
begin
  Clipboard := TFakeFileClipboard.Create;
  Entries := [Entry('C:\source\a.txt'), Entry('C:\source\b.txt')];
  Context := Default(TOperationContext);

  CopyAction := TFileClipboardCopyAction.Create(
    function(const ASource: string): TArray<TFileEntry>
    begin
      if ASource = 'active' then
        Result := Entries
      else
        Result := nil;
    end, Clipboard, False, 'Select a file or folder', 'Copied to clipboard: %d');
  Outcome := CopyAction.Execute(MakeBinding('active'), Context, Output);
  Check((Outcome.Status = osSucceeded) and (Clipboard.PutCount = 1) and
    (Length(Clipboard.Files) = 2) and not Clipboard.Cut,
    'copy action puts selected files on the clipboard');
  Check((CopyAction.Execute(MakeBinding('peer'), Context, Output).Status = osFailed) and
    (Clipboard.PutCount = 1), 'copy action reports an empty selection without touching the clipboard');

  CutAction := TFileClipboardCopyAction.Create(
    function(const ASource: string): TArray<TFileEntry>
    begin
      Result := Entries;
    end, Clipboard, True, 'Select a file or folder', 'Cut to clipboard: %d');
  Outcome := CutAction.Execute(MakeBinding('active'), Context, Output);
  Check((Outcome.Status = osSucceeded) and Clipboard.Cut,
    'cut action marks the clipboard files for moving');

  Clipboard.Files := nil;
  SetLength(Clipboard.Files, 2);
  Clipboard.Files[0] := Entries[0].Location;
  Clipboard.Files[1] := Entries[1].Location;
  Clipboard.Cut := True;
  Clipboard.Present := True;
  Destination := Default(TFileLocation);
  Destination.ProviderId := 'local';
  Destination.Path := 'C:\target';
  Started := False;
  PasteAction := TFileClipboardPasteAction.Create(Clipboard,
    function: string
    begin
      Result := 'files.right';
    end,
    function: TFileLocation
    begin
      Result := Destination;
    end,
    procedure(const ARequest: TFileDragRequest; const APanelId: string;
      const ADestination: TFileLocation)
    begin
      Started := True;
      Request := ARequest;
      StartedPanel := APanelId;
      StartedDestination := ADestination;
    end,
    'The clipboard has no files', 'Pasted: %d');
  Binding := MakeBinding('active');
  Outcome := PasteAction.Execute(Binding, Context, Output);
  Check(Started and (Outcome.Status = osSucceeded) and (Request.Kind = fdkMove) and
    (Length(Request.Sources) = 2) and (StartedPanel = 'files.right') and
    (StartedDestination.Path = 'C:\target'), 'paste action starts a move for cut files into the active panel');

  Clipboard.Present := False;
  Started := False;
  Outcome := PasteAction.Execute(Binding, Context, Output);
  Check((Outcome.Status = osFailed) and not Started, 'paste action reports an empty clipboard');
end;

end.
