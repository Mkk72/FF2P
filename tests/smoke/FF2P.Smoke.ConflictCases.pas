unit FF2P.Smoke.ConflictCases;

interface

procedure RunConflictSmoke;

implementation

uses
  System.SysUtils,
  FF2P.Core.FilePorts,
  FF2P.Core.Operations,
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

procedure CheckConflictPolicies;
var
  Conflict: TTransferConflict;
  Context: TOperationContext;
  Known: TArray<string>;
  Exists: TPathExistsProbe;
begin
  Conflict := Default(TTransferConflict);
  Conflict.Kind := ckSameFile;
  Conflict.SourceModified := EncodeDate(2026, 1, 1);
  Conflict.DestinationModified := EncodeDate(2026, 1, 2);
  Check(TConflictResolver.ApplyPolicy(Conflict, cpKeepBoth) = caRename,
    'keep both renames the incoming file');
  Check(TConflictResolver.ApplyPolicy(Conflict, cpReplace) = caReplace,
    'replace policy replaces an existing file');
  Check(TConflictResolver.ApplyPolicy(Conflict, cpSkip) = caSkip,
    'skip policy skips an existing file');
  Check(TConflictResolver.ApplyPolicy(Conflict, cpReplaceOlder) = caSkip,
    'replace older policy skips an older source');
  Conflict.SourceModified := EncodeDate(2026, 1, 3);
  Check(TConflictResolver.ApplyPolicy(Conflict, cpReplaceOlder) = caReplace,
    'replace older policy replaces an older destination');
  Conflict.Kind := ckFileVsDirectory;
  Check(TConflictResolver.ApplyPolicy(Conflict, cpReplace) = caSkip,
    'replace policy refuses a file over a folder');
  Check(TConflictResolver.ApplyPolicy(Conflict, cpKeepBoth) = caRename,
    'keep both policy renames a file colliding with a folder');
  Conflict.Kind := ckSameFile;
  Conflict.SameLocation := True;
  Check(TConflictResolver.ApplyPolicy(Conflict, cpReplace) = caSkip,
    'replace policy refuses to replace a file with itself');
  Conflict.SameLocation := False;

  Known := ['C:\dst\report.txt', 'C:\dst\report (2).txt'];
  Exists :=
    function(const APath: string): Boolean
    var
      Item: string;
    begin
      Result := False;
      for Item in Known do
        if SameText(Item, APath) then
          Exit(True);
    end;
  Check(UniqueConflictPath('C:\dst\report.txt', False, Exists) = 'C:\dst\report (3).txt',
    'renamed file keeps its extension and skips taken names');
  Known := ['C:\dst\archive.tar.gz', 'C:\dst\archive.tar (2).gz'];
  Check(UniqueConflictPath('C:\dst\archive.tar.gz', False, Exists) =
    'C:\dst\archive.tar (3).gz', 'renamed file keeps a multi-dot name and the last extension');
  Known := ['C:\dst\README'];
  Check(UniqueConflictPath('C:\dst\README', False, Exists) = 'C:\dst\README (2)',
    'renamed file without extension adds only the counter');
  Known := ['C:\dst\.gitignore'];
  Check(UniqueConflictPath('C:\dst\.gitignore', False, Exists) = 'C:\dst\.gitignore (2)',
    'renamed hidden file keeps its leading dot');
  Known := ['C:\dst\folder.v2'];
  Check(UniqueConflictPath('C:\dst\folder.v2', True, Exists) = 'C:\dst\folder.v2 (2)',
    'renamed folder does not split an extension-like suffix');
  Known := ['C:\dst\report.txt'];
  Check(UniqueConflictPath('C:\dst\report.txt', False, Exists) = 'C:\dst\report (2).txt',
    'renamed file takes the first free counter');

  Context := Default(TOperationContext);
  Context.ConflictPolicy := cpSkip;
  Context.ItemPolicies := [cpReplace];
  Check(EffectiveConflictPolicy(Context, 0) = cpReplace,
    'an item policy overrides the job conflict policy');
  Check(EffectiveConflictPolicy(Context, 1) = cpSkip,
    'other items use the job conflict policy');
  Context.ItemPolicies := nil;
  Check(EffectiveConflictPolicy(Context, 0) = cpSkip,
    'a missing item policy falls back to the job conflict policy');
  Context.ItemNames := ['custom.txt'];
  Check(EffectiveItemName(Context, 0) = 'custom.txt',
    'an item name overrides the source name');
  Check(EffectiveItemName(Context, 1) = '',
    'other items keep their source names');
  Writeln('Transfer Conflict Policy Tests Found: 19; Passed: 19');
end;

procedure CheckConflictRenameValidation;
var
  Conflict: TTransferConflict;
  Error: TConflictRenameError;
  Exists: TPathExistsProbe;
begin
  Conflict := Default(TTransferConflict);
  Conflict.Kind := ckSameFile;
  Conflict.Destination.Path := 'C:\dst\report.txt';
  Exists :=
    function(const APath: string): Boolean
    begin
      Result := SameText(APath, 'C:\dst\report.txt');
    end;
  Check(not ValidateConflictRename(Conflict, '   ', Exists, Error) and
    (Error = creEmpty), 'an empty rename name is rejected');
  Check(not ValidateConflictRename(Conflict, 'bad:name.txt', Exists, Error) and
    (Error = creInvalid), 'path separators and forbidden characters are rejected');
  Check(not ValidateConflictRename(Conflict, 'CON', Exists, Error) and
    (Error = creInvalid), 'a reserved device name is rejected');
  Check(not ValidateConflictRename(Conflict, 'name.', Exists, Error) and
    (Error = creInvalid), 'a trailing dot is rejected');
  Check(not ValidateConflictRename(Conflict, 'report.txt', Exists, Error) and
    (Error = creExists), 'an existing destination name is rejected');
  Check(ValidateConflictRename(Conflict, 'report-new.txt', Exists, Error) and
    (Error = creNone), 'a free leaf name is accepted');
  Writeln('Conflict Rename Validation Tests Found: 6; Passed: 6');
end;

procedure RunConflictSmoke;
begin
  CheckConflictRules;
  CheckConflictPolicies;
  CheckConflictRenameValidation;
end;

end.
