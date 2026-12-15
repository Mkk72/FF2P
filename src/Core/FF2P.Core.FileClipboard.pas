unit FF2P.Core.FileClipboard;

interface

uses
  FF2P.Core.FilePorts;

type
  IFileClipboard = interface
    procedure PutFiles(const ASources: TArray<TFileLocation>; ACut: Boolean);
    function TryGetFiles(out ASources: TArray<TFileLocation>; out ACut: Boolean): Boolean;
  end;

implementation

end.
