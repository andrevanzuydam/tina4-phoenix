# ALTER TRIGGER of a missing trigger says "Column unknown" (#6197)

**Upstream check (2026-12-06).** No upstream PR covers it and #6197 (2018) has no comments. `upstream/master` is `36fcb9c344`; this branch is cut from it.

**Problem.** `alter trigger xyzxx active after delete position 1000 as ... v = old.i ...` for a trigger that doesn't exist fails with "Column unknown OLD.I" instead of "Trigger XYZXX not found".

**Cause (read in source).** `CreateAlterTriggerNode::checkPermission` looks the trigger up to learn its type and table, and raises "not found" only when no type was found - but the statement gave one. Without the table, the body is compiled with no OLD/NEW contexts.

**Fix.** The lookup notes whether the trigger exists; a plain ALTER of a missing trigger raises "not found" whether or not a type was given.

**Proof.** [test.py](alter-missing-trigger/test.py): the issue's case, a type with an empty body, no type (as before) all say "not found"; ALTER of an existing trigger (with type and OLD, or INACTIVE), CREATE OR ALTER of a missing one work; a wrong column in an existing trigger still says "Column unknown". Red 6/7 on upstream, [green 7/7](alter-missing-trigger/green-2026-12-06.md). firebird-qa: the 117 tests with ALTER/CREATE OR ALTER/RECREATE TRIGGER fail the same 9 as master (test_blob_over_4gb left out - killed by memory with several suites running).

**Branch.** `fix/alter-missing-trigger` (`46ac8d5678`), PR text in [PR.md](alter-missing-trigger/PR.md), not posted.
