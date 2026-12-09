# Review r1 - rename-column-privileges (fix/rename-column-privileges, #5775 / CORE-5506)

Net diff: 18 added lines in `src/dsql/DdlNodes.epp`, `AlterRelationNode::execute`, case `Clause::TYPE_ALTER_COL_NAME`: after the RDB$RELATION_FIELDS rename and the NOT NULL check-constraint rename, a new `FOR ... PRIV IN RDB$USER_PRIVILEGES` renames `RDB$FIELD_NAME` from `fromName` to `toName` for rows on this schema/table with `RDB$OBJECT_TYPE = obj_relation`.

## What I checked

- **Fixes the reported case.** pavel-zotov's script (rename, then `show grants`/backup-restore) is exactly the stale `RDB$FIELD_NAME` the change rewrites. UPDATE(col) and REFERENCES(col) both live in these rows; all grantees and the WITH GRANT OPTION rows are renamed together, which is right - a rename must carry every row, unlike the drop path which filters `RDB$GRANTOR NOT MISSING`.
- **Permission to write the system table.** `VIO_modify` sends `rel_priv` to `protect_system_table_delupd(..., "UPDATE")` (src/jrd/vio.cpp ~3414), which lets internal GPRE requests through (`hasPowerfulStatement()`). Same mechanism the drop-column path relies on for ERASE.
- **No DFW needed.** `VIO_store` posts `dfw_grant` for new rows; `VIO_modify` posts nothing for `rel_priv`, and nothing is needed: the column's ACL lives in the security class named by `RDB$RELATION_FIELDS.RDB$SECURITY_CLASS`, which the existing `MODIFY RFL` leaves unchanged, and an ACL contains no column names. Access keeps working without a rebuild.
- **The ACL rebuild after the fix.** `save_field_privileges` in src/jrd/grant.epp ~802 joins `FLD CROSS PRV OVER RDB$RELATION_NAME, RDB$FIELD_NAME`. With the rows renamed, the next GRANT on the table rebuilds C2's class from C2's rows and gives a new column C1 nothing. Correct.
- **Paths.** Same transaction as the RFL modify (`transaction`, not `metaTransaction`), inside the existing `AutoSavePoint`, so a failure in a later clause undoes it. Multi-clause renames (`alter a to t, alter b to a, alter t to b`) run in order, each FOR matching only its own `fromName`. Rename to an existing name raises msg 205 before this code is reached; missing column raises 176 before it too. LTT renames go through `alterLocalTempTable` and have no privileges. Views can't reach this case (`REL_view` is rejected at the top). The grammar (`ALTER TABLE simple_table_name`) never yields a packaged name, so the missing package filter matches `deleteLocalField`'s own privilege ERASE and is fine.
- **Modifying the key being scanned.** Same pattern as the `MODIFY CHK` loop right above it; the index scan's bitmap is built before the loop, so changed rows are not revisited.
- **Lifetimes.** `AutoRequest request3` is released on every path; no fb_assert involved.
- **Concurrency.** A concurrent REVOKE of the same rows in another transaction gets the usual update conflict on RDB$USER_PRIVILEGES - normal DDL behaviour, nothing new.
- **Upstream.** Issue #5775 is still OPEN (reopened by pavel-zotov, critical). No PR found for `5775`, `CORE-5506`, "rename column privileges", "AlterRelationNode". upstream/master's `TYPE_ALTER_COL_NAME` case has no privilege handling.
- **firebird-qa.** No `core_5506`/`gh_5775` test, and no test combines `alter ... to ...` with column grants, so nothing pinned changes.
- **Test.** test.py: 4/10 on master (red-2026-12-06.md), 10/10 with the change (green-2026-12-06.md). The failing checks are the ones the fix targets (row renamed, REFERENCES renamed, new C1 not granted, isql -x replays, REVOKE by new name). The Python driver is fine here - no parameter description is involved.

## Findings

### should-fix 1 - the code comment describes the wrong failure
`src/dsql/DdlNodes.epp:10619-10621` (branch). The comment says a later GRANT "rebuilds the column's ACL without them". grant.epp ~802 joins RDB$RELATION_FIELDS to RDB$USER_PRIVILEGES by field name, so a stale row naming C1 matches no field: the renamed column's security class is *not* rebuilt and keeps its old ACL; the damage lands on a *new* column called C1, which gets the privilege, and REVOKE on C2 can't remove it. The red run confirms this (`still-granted-after-next-grant: ok` on master, `new-c1-not-granted: ok (want denied)`). PR.md already says it correctly. A core reviewer will check this against grant.epp and the wrong reason costs trust. Replace the three lines with a short "why":

```cpp
					// Column privileges name the column too; leaving the old name would grant it
					// to any column created later with that name (see #5775).
```

Also uses `CORE-5506`; the team's habit is "(see #NNNN)" with the GitHub number.

### should-fix 2 - upstream will want a firebird-qa test, and PR.md has placeholders
There is no firebird-qa test for #5775/CORE-5506. The reporter's script (grant UPDATE(z), rename z, `show grants` / select from RDB$USER_PRIVILEGES, then backup/restore or `isql -x` replay) is a ready-made `tests/bugs/gh_5775_test.py`; mention in the PR that one is offered or prepared. PR.md still carries `QA_RESULT` and `CI_RESULT` placeholders - fill them before it goes anywhere.

### nit 1 - existing damaged databases stay damaged
Databases where a column was renamed before this fix keep their stale rows (isql -x still writes the bad GRANT, the new-column-gets-it hole remains). Out of scope for the engine fix; worth one sentence in the PR so nobody expects the change to repair old metadata (a validation/cleanup query in the PR text would help users).

### nit 2 - request handle style
The neighbouring code in this case uses `AutoRequest`, so `AutoRequest request3` is consistent. The drop-column sibling uses a cached `drq_e_fld_prvs`. Either is acceptable; no change needed unless a reviewer asks for a cached request (that would need a new `drq_` id in drq.h - not worth it for a rare DDL).

## Siblings
- `deleteLocalField` (DdlNodes.epp ~7315) already erases the column's privilege rows on DROP COLUMN, so the rename was the only path leaving stale rows on table columns.
- No other rename path of a table column exists (views are recreated, LTTs have no grants).

VERDICT: merge after fixes
