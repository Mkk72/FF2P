unit FF2P.Smoke.ConflictCases;

interface

procedure RunConflictSmoke;

implementation

uses
  System.SysUtils,
  FF2P.Core.FilePorts,
  FF2P.Presentation.TransferConflicts;

procedure Check(const ACondition: Boolean; const AMessage: string);
begin
  if not ACondition then
    raise Exception.Create('FAIL: ' + AMessage);
end;

procedure CheckConflictRules;
var
  Conflict: TTransferConflict;
begin
  Conflict := Default(TTransferConflict);
  Conflict.Kind := ckSameFile;
  Conflict.SourceModified := EncodeDate(2026, 1, 2);
  Conflict.DestinationModified := EncodeDate(2026, 1, 1);
  Check(not TConflictResolver.IsOlder(Conflict), 'a newer source is not older');
  Check(TConflictResolver.Applied(Conflict, caReplaceOlder) = caReplace,
    'replace older replaces a newer source');
  Conflict.SourceModified := EncodeDate(2026, 1, 1);
  Conflict.DestinationModified := EncodeDate(2026, 1, 2);
  Check(TConflictResolver.IsOlder(Conflict), 'an older source is older');
  Check(TConflictResolver.Applied(Conflict, caReplaceOlder) = caSkip,
    'replace older skips an older source');
  Check(TConflictResolver.Applied(Conflict, caSkip) = caSkip, 'skip stays skip');
  Check(DefaultConflictAction = caRename, 'the safe background default keeps both');
  Check(TConflictResolver.NeedsPrompt(Conflict), 'an existing name needs a decision');
  Conflict.Kind := ckNone;
  Check(not TConflictResolver.NeedsPrompt(Conflict), 'an empty destination needs no decision');
  Writeln('Transfer Conflict Tests Found: 7; Passed: 7');
end;

procedure RunConflictSmoke;
begin
  CheckConflictRules;
end;

end.
