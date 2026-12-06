# DROP TABLE / DROP VIEW leave their default security class behind (#6868)

**Upstream check (2026-12-06).** No upstream PR mentions #6868; no comments. pavel-zotov links gh-827, gh-5775 and gh-4990 as possibly related. `upstream/master` is `36fcb9c344`; this branch is cut from it.

**Problem.** Measured on master: creating and dropping a table and a view leaves 2 rows in RDB$SECURITY_CLASSES (SQL$DEFAULTn); RECREATE leaves one per version, a GTT one too. RDB$USER_PRIVILEGES came back to its starting count here, so that half of the report doesn't reproduce on 6.0.

**Cause (read in source).** Each relation gets RDB$SECURITY_CLASS (SQL$n) and RDB$DEFAULT_CLASS (SQL$DEFAULTn, numbered by its own generator in grant.epp). `DropRelationNode::execute` deletes only the first.

**Fix.** It deletes RDB$DEFAULT_CLASS too when it's a SQL$DEFAULT class.

**Proof.** [test.py](drop-relation-default-class/test.py), each case counts classes left after DROP:
- table and view, a table with SELECT and column UPDATE grants, RECREATE TABLE, a GTT
- unchanged: another table keeps its grants and default class
- [red 1/5](drop-relation-default-class/red-2026-12-06.md) on master `9ee1900666`, [green 5/5](drop-relation-default-class/green-2026-12-06.md)
- firebird-qa: 695 of the 719 security / DROP / RECREATE tests run, the same 29 failures as master; core_2668 run alone passes on both

**Branch.** `fix/drop-relation-default-class` (`110de2c617`), PR text in [PR.md](drop-relation-default-class/PR.md), not posted.
