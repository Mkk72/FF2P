unit FF2P.Core.FilePorts;

interface

uses
  FF2P.Core.Operations;

type
  TFileLocation = record
    ProviderId: string;
    Path: string;
  end;

  TFileAttribute = (fatReadOnly, fatHidden, fatSystem, fatArchive, fatCompressed, fatEncrypted);
  TFileAttributes = set of TFileAttribute;

  TFileEntry = record
    Location: TFileLocation;
    Name: string;
    IsDirectory: Boolean;
    IsReparsePoint: Boolean;
    Attributes: TFileAttributes;
    SizeBytes: Int64;
    ModifiedAt: TDateTime;
  end;

  IDirectoryReader = interface
    function List(const ADirectory: TFileLocation; const AContext: TOperationContext;
      out AEntries: TArray<TFileEntry>): TOperationOutcome;
  end;

  TCopyRequest = record
    Sources: TArray<TFileLocation>;
    Destination: TFileLocation;
  end;

  IFileCopy = interface
    function Copy(const ARequest: TCopyRequest; const AContext: TOperationContext): TOperationOutcome;
  end;

  IFileMove = interface
    function Move(const ASources: TArray<TFileLocation>; const ADestination: TFileLocation;
      const AContext: TOperationContext): TOperationOutcome;
  end;

  IFileRename = interface
    function Rename(const ASource: TFileLocation; const ANewName: string;
      const AContext: TOperationContext): TOperationOutcome;
  end;

  TDeleteDisposition = (ddRecycle, ddPermanent);

  IFileDelete = interface
    function Delete(const ASources: TArray<TFileLocation>; ADisposition: TDeleteDisposition;
      const AContext: TOperationContext): TOperationOutcome;
  end;

  IDirectoryCreate = interface
    function CreateDirectory(const AParent: TFileLocation; const AName: string;
      const AContext: TOperationContext): TOperationOutcome;
  end;

  IFileOpen = interface
    function Open(const ALocation: TFileLocation; const AContext: TOperationContext): TOperationOutcome;
  end;

  TVolumeInfo = record
    Root: TFileLocation;
    IsNetwork: Boolean;
  end;

  IAliasTargets = interface
    function TryTarget(const AName: string; out ATarget: string): Boolean;
  end;

  IVolumeReader = interface
    function ListVolumes(out AVolumes: TArray<TVolumeInfo>): TOperationOutcome;
  end;

implementation

end.
