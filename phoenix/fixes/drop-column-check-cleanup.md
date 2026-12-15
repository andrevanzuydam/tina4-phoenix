# Dropping a column erases every CHECK constraint of its table (not reported)

**Found** on 2026-12-06 while testing #5717. **Upstream check:** no issue or PR mentions it (searched "drop column check constraint", "check constraints dropped", "check constraint lost"). The code is from 9926ab88b4 (2024-08-01, "Reimplement system triggers in C++/GDML code"), so 6.0 only - theory: 5.0 still runs the BLR system trigger, not measured here. `upstream/master` is `36fcb9c344`; this branch is cut from it.

**Problem (measured).** `create table t (abc int not null, foo int, constraint c_foo check (foo > 0), constraint c_abc check (abc > 0))`, then `alter table t drop foo`: C_ABC disappears too - its check trigger and its RDB$RELATION_CONSTRAINTS row - and `insert into t (abc) values (-1)` is accepted. Silent: no error, no warning. Dropping a column no CHECK reads keeps them all.

**Cause (read in source).** `beforeDeleteRelationField` (SystemTriggers.epp) looks for CHECK constraints whose trigger depends on the dropped field: `RCL IN RDB$RELATION_CONSTRAINTS CROSS CHK IN RDB$CHECK_CONSTRAINTS CROSS DEP IN RDB$DEPENDENCIES` with RCL on the relation, DEP on the field and CHK on DEP's trigger - but no condition ties CHK to RCL. Every CHECK constraint of the table matches once any check trigger reads the field, and each is erased.

**Fix.** Two conditions: `CHK.RDB$SCHEMA_NAME = RCL.RDB$SCHEMA_NAME AND CHK.RDB$CONSTRAINT_NAME = RCL.RDB$CONSTRAINT_NAME`.

**Proof.** [test.py](drop-column-check-cleanup/test.py), a fresh database per case:
- the CHECKs on other columns stay and still refuse bad rows (one, two, and column-level CHECKs)
- both CHECKs on the dropped column go
- unchanged: dropping an unrelated column keeps all; a CHECK on the dropped column and another one still blocks the drop; NOT NULL elsewhere still refuses
- red 3/7 on upstream `36fcb9c344`, [green 7/7](drop-column-check-cleanup/green-2026-12-06.md)
- firebird-qa: the 108 tests with CHECK fail the same 4 as master

**Upstream.** Needs an issue first - draft in [ISSUE.md](drop-column-check-cleanup/ISSUE.md); PR text in [PR.md](drop-column-check-cleanup/PR.md). Neither posted.

**Branch.** `fix/drop-column-check-cleanup` (`90196807b2`).
