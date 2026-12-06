# `isql -x` writes SUSPEND for an external procedure without outputs (#7699)

**Upstream check (2026-12-06).** No upstream PR mentions #7699; sim1984: every version with UDR. `upstream/master` is `36fcb9c344`; this branch is cut from it.

**Problem.** `create procedure insert_row (n integer not null) external name '...' engine udr` (no RETURNS) extracts with the header `AS BEGIN SUSPEND; END`, which can't be created without outputs, and the replay loses the procedure.

**Cause (read in source).** An external procedure is stored with RDB$PROCEDURE_TYPE 1 (selectable) even without outputs - measured: type 1, outputs 0 - and `list_procedure_headers` chooses the header body from the type alone.

**Fix.** The header body is `EXIT` when the procedure is executable or has no outputs.

**Proof.** [test.py](isql-external-proc-no-outputs/test.py): extract, replay, compare name:type:outputs:engine
- an external procedure with no outputs and one with outputs; PSQL executable and selectable ones
- [red 0/2](isql-external-proc-no-outputs/red-2026-12-06.md) on master `9ee1900666`, [green 2/2](isql-external-proc-no-outputs/green-2026-12-06.md)
- firebird-qa: the 112 extract tests (105 run) fail the same 5 as master

**Branch.** `fix/isql-external-proc-no-outputs` (`37e2a4e869`), PR text in [PR.md](isql-external-proc-no-outputs/PR.md), not posted.
