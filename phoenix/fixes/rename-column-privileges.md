# Renaming a column leaves its privileges on the old name (#5775)

**Upstream check (2026-12-06).** No upstream PR covers it. #5775 (2017): the reporter couldn't repeat a drop case, pavel-zotov found the rename case ("ticket should be re-opened"). `upstream/master` is `36fcb9c344`; this branch is cut from it.

**Problem (measured).** After `grant update (c1) on t to u1` and `alter table t alter c1 to c2`:
- RDB$USER_PRIVILEGES still names C1, so `isql -x` writes `GRANT UPDATE (C1) ON T TO USER U1`, which fails on replay ("Field C1 ... does not exist") and the copy loses the privilege
- worse: after any later GRANT on the table (it rebuilds the ACL from RDB$USER_PRIVILEGES), U1 may update a newly added column that happens to be called C1, and `revoke update (c2) on t from u1` doesn't remove U1's access to C2
- the same for REFERENCES (col)

**Cause (read in source).** `AlterRelationNode`'s TYPE_ALTER_COL_NAME renames RDB$RELATION_FIELDS, the index segments and the NOT NULL bookkeeping, but not RDB$USER_PRIVILEGES.RDB$FIELD_NAME.

**Fix.** The rename also moves the relation's privilege rows for that column to the new name.

**Proof.** [test.py](rename-column-privileges/test.py), embedded, plus `isql -x`:
- the privilege rows follow the rename, also for REFERENCES; another table's column of the old name keeps its rows
- U1 updates C2; a new C1 stays refused even after a later GRANT on the table; the other column stays granted
- `isql -x` replays with no error and U1 may update C2 in the copy; REVOKE by the new name works
- red 4/10 on upstream `36fcb9c344`, [green 10/10](rename-column-privileges/green-2026-12-06.md)
- firebird-qa: the 208 tests with GRANT, REVOKE or column renames fail the same 5 as master

**Not covered.** Rows already stale in existing databases stay as they are; they'd need a one-off UPDATE of RDB$USER_PRIVILEGES.

**Branch.** `fix/rename-column-privileges` (`cae3f054ff`), PR text in [PR.md](rename-column-privileges/PR.md), not posted.
