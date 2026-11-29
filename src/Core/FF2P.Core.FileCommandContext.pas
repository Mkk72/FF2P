unit FF2P.Core.FileCommandContext;

interface

uses
  FF2P.Core.FilePorts;

type
  TFileCommandContext = record
  strict private
    FSourceDirectory: TFileLocation;
    FDestinationDirectory: TFileLocation;
    FName: string;
    FBackground: Boolean;
    FSelectedLocations: TArray<TFileLocation>;
  public
    class function Capture(const ASourceDirectory, ADestinationDirectory: TFileLocation;
      const ASelectedLocations: TArray<TFileLocation>; const AName: string = ''; ABackground: Boolean = False): TFileCommandContext; static;
    function CopyRequest: TCopyRequest;
    property Background: Boolean read FBackground;
    property Name: string read FName;
    property SourceDirectory: TFileLocation read FSourceDirectory;
    property DestinationDirectory: TFileLocation read FDestinationDirectory;
  end;

implementation

class function TFileCommandContext.Capture(
  const ASourceDirectory, ADestinationDirectory: TFileLocation;
  const ASelectedLocations: TArray<TFileLocation>; const AName: string; ABackground: Boolean): TFileCommandContext;
begin
  Result.FName := AName;
  Result.FBackground := ABackground;
  Result.FSourceDirectory := ASourceDirectory;
  Result.FDestinationDirectory := ADestinationDirectory;
  Result.FSelectedLocations := System.Copy(ASelectedLocations);
end;

function TFileCommandContext.CopyRequest: TCopyRequest;
begin
  Result.Sources := System.Copy(FSelectedLocations);
  Result.Destination := FDestinationDirectory;
end;

end.
