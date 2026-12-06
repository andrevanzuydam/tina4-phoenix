# `isql -x` writes routine bodies before the triggers they need (#5078)

**Upstream check (2026-12-06).** No upstream PR covers it; #5078 (2015) has only an edit by Sean. `upstream/master` is `36fcb9c344`; this branch is cut from it.

**Problem.** A procedure that inserts into a view made updatable by its own BEFORE INSERT trigger extracts fine, but the script fails when run: "cannot update read-only view V_ALL_DATA - Error while parsing procedure SP_DATA_HANDLE's BLR". The same for a stored function and a package body.

**Cause (read in source).** `EXTRACT_ddl` writes the headers (stubs), then views, then the function, procedure and package bodies, then checks, computed columns and only then the triggers. When the body is compiled the view has no trigger yet, so it's read-only.

**Fix.** The three body lists move after `list_all_triggers`. Triggers, CHECK constraints and computed columns only need routine headers, which are still written earlier.

**Proof.** [test.py](isql-extract-bodies-after-triggers/test.py): build, `isql -x`, run the script on a new database with no errors, extract again (must match), and run a check query:
- the issue's procedure, a function and a package procedure writing to the view
- unchanged: a trigger calling a procedure, a computed column and a CHECK calling a function
- red 2/5 on upstream `36fcb9c344`, [green 5/5](isql-extract-bodies-after-triggers/green-2026-12-06.md)
- firebird-qa: the 61 tests that run `isql -x` fail the same 1 as master

**Not covered.** A view trigger that writes to another view made updatable by a trigger still depends on the triggers' own order (sorted by type, position and name).

**Branch.** `fix/isql-extract-bodies-after-triggers` (`a29272a377`), PR text in [PR.md](isql-extract-bodies-after-triggers/PR.md), not posted.
