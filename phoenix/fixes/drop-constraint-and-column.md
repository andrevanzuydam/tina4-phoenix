# ALTER TABLE DROP CONSTRAINT c, DROP column fails when c is on that column (#5717)

**Upstream check (2026-12-06).** No upstream PR covers it and #5717 (2017) has no comments. `upstream/master` is `36fcb9c344`; this branch is cut from it.

**Problem.** `alter table t drop constraint c_foo, drop foo` fails with "CONSTRAINT C_FOO does not exist" when C_FOO is a CHECK, UNIQUE or FOREIGN KEY on FOO; the same with the clauses the other way round. Separately the two statements work.

**Cause (read in source).** `AlterRelationNode::execute` carries out DROP column at once but collects DROP CONSTRAINT and runs it after the other clauses. Dropping the column already removes the constraints on it (system trigger or `deleteLocalField`), so the deferred drop finds nothing and raises msg 130.

**Fix.** Before any clause runs, the constraints named by DROP CONSTRAINT that exist are noted. A deferred drop that finds its constraint gone is skipped if it existed at the start - a DROP column of the same statement removed it. A constraint that never existed still gets "does not exist".

**Proof.** [test.py](drop-constraint-and-column/test.py), a fresh database per case:
- the issue's PK case, CHECK and UNIQUE on the column, UNIQUE with the clauses reversed, a FOREIGN KEY on the column, with data
- still refused: an unknown constraint with a drop column, an unknown constraint alone (the column stays)
- red 3/8 on upstream `36fcb9c344`, [green 8/8](drop-constraint-and-column/green-2026-12-06.md)
- firebird-qa: the 32 tests with DROP CONSTRAINT fail the same 2 as master

**Found on the way.** Dropping the column removed every CHECK of the table, not only those on the column - fixed separately on `fix/drop-column-check-cleanup` (not reported upstream).

**Branch.** `fix/drop-constraint-and-column` (`73ca2561fd`), PR text in [PR.md](drop-constraint-and-column/PR.md), not posted.
