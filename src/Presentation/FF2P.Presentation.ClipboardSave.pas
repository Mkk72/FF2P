unit FF2P.Presentation.ClipboardSave;

interface

uses
  System.SysUtils,
  FF2P.Core.Operations,
  FF2P.Presentation.Skin,
  FF2P.Presentation.FileTextCopy;

const
  SaveClipboardCommandId = 'files.save-clipboard';

type
  TClipboardKind = (ckEmpty, ckText, ckImage);
  TClipboardData = record
    Kind: TClipboardKind;
    Bytes: TBytes;
  end;

  IClipboardSaveReader = interface
    function Read: TClipboardData;
  end;

  IClipboardFileWriter = interface
    function WriteNew(const ADirectory, AStem, AExtension: string;
      const ABytes: TBytes): string;
  end;

  TSaveClipboardAction = class(TInterfacedObject, IOperation<TSkinBinding, TNoOutput>)
  private
    FDirectory: TDirectoryPathSource;
    FClipboard: IClipboardSaveReader;
    FWriter: IClipboardFileWriter;
    FNow: TFunc<TDateTime>;
    FNoDirectory, FEmpty, FSaved: string;
  public
    constructor Create(const ADirectory: TDirectoryPathSource; const AClipboard: IClipboardSaveReader;
      const AWriter: IClipboardFileWriter; const ANow: TFunc<TDateTime>;
      const ANoDirectory, AEmpty, ASaved: string);
    function Execute(const AInput: TSkinBinding; const AContext: TOperationContext;
      out AOutput: TNoOutput): TOperationOutcome;
  end;

implementation

constructor TSaveClipboardAction.Create(const ADirectory: TDirectoryPathSource;
  const AClipboard: IClipboardSaveReader; const AWriter: IClipboardFileWriter;
  const ANow: TFunc<TDateTime>; const ANoDirectory, AEmpty, ASaved: string);
begin
  inherited Create;
  FDirectory := ADirectory;
  FClipboard := AClipboard;
  FWriter := AWriter;
  FNow := ANow;
  FNoDirectory := ANoDirectory;
  FEmpty := AEmpty;
  FSaved := ASaved;
end;

function TSaveClipboardAction.Execute(const AInput: TSkinBinding; const AContext: TOperationContext;
  out AOutput: TNoOutput): TOperationOutcome;
const
  Suffix: array[ckText..ckImage] of string = ('-t', '-i');
  Extension: array[ckText..ckImage] of string = ('.md', '.png');
var
  Data: TClipboardData;
  Directory, Stem, Path: string;
begin
  AOutput := Default(TNoOutput);
  if AContext.IsCancelled then
    Exit(TOperationOutcome.Create(osCancelled));
  try
    Directory := FDirectory(AInput.Source);
    if Directory = '' then
      Exit(TOperationOutcome.Create(osFailed, FNoDirectory));
    Data := FClipboard.Read;
    if (Data.Kind = ckEmpty) or (Length(Data.Bytes) = 0) then
      Exit(TOperationOutcome.Create(osFailed, FEmpty));
    Stem := FormatDateTime('yymmdd-hhnnss', FNow()) + Suffix[Data.Kind];
    Path := FWriter.WriteNew(Directory, Stem, Extension[Data.Kind], Data.Bytes);
    Result := TOperationOutcome.Create(osSucceeded, Format(FSaved, [Path]));
  except
    on Error: Exception do
      Result := TOperationOutcome.Create(osFailed, Error.Message);
  end;
end;

end.
