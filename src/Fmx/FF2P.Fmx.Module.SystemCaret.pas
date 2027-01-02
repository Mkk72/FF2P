unit FF2P.Fmx.Module.SystemCaret;

interface

uses
  FF2P.Fmx.Composition;

// Lets keyboard tools such as RuEn see that a text field has the focus.
procedure ConfigureSystemCaret(AContext: TWorkspaceContext);

implementation

uses
  SystemCaret.Fmx;

procedure ConfigureSystemCaret(AContext: TWorkspaceContext);
begin
  EnableSystemCaret;
end;

end.
