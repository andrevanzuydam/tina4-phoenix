# SET or DROP DEFAULT rebuilds the column's indices (#5262)

**Upstream check (2026-12-05).** No upstream PR, issue or comment covers it; #5262 (2015) has none. `upstream/master` is `36fcb9c344`; this branch is cut from it, and the rebuild happens there too.

**Problem.** `ALTER TABLE t ALTER c SET DEFAULT ...` or `DROP DEFAULT` on a column with an index rebuilds every index on that column, reading the whole table, though a default never changes a stored value. The identity options (`RESTART WITH`, `SET INCREMENT BY`) do the same. On 100,000 rows of 900 bytes: about 105,000 page fetches and 0.36-0.39 s per statement, against 850 fetches with no index (measured on master). ([red](default-no-index-rebuild/red-2026-12-05.md): 7 of 7 such changes rebuild.)

**Cause (measured with a temporary backtrace, then read in source).**
- The rebuild is `IDX_create_index` called from `StoreIndexNode::create`, from `ModifyIndexNode::modify`, from `AlterRelationNode::execute`.
- `AlterRelationNode::modifyField` handles a default, a dropped default, a dropped identity, identity options, or a new type, one per clause. Whatever the clause did, it ends by calling `AlterDomainNode::modifyLocalFieldIndex`, which queues every index on the column (and every expression or condition index that depends on it) for a drop and a rebuild.
- `AlterDomainNode` only calls it when the domain's type changes, so `ALTER DOMAIN ... SET DEFAULT` never rebuilt (measured: 7,086 fetches).

**Fix.** In `modifyField`, call `modifyLocalFieldIndex` only for the type branch: not when the clause is a default, a dropped default, a dropped identity or identity options. Those leave the stored values as they are.

**Proof.** [test.py](default-no-index-rebuild/test.py), one database with 50,000 rows and seven indices (plain, unique, long string, descending two-column, expression on the column, domain column, identity), page fetches read from MON$IO_STATS around each statement and its commit:
- SET DEFAULT (the issue's case, a unique column, a long string, the expression index's column), DROP DEFAULT, identity RESTART and SET INCREMENT: from 66,000-171,000 fetches each to about 9,400
- controls: ALTER DOMAIN SET DEFAULT stays cheap (7,043); a column type change and a domain type change still rebuild (171,347 and 62,833)
- afterwards every index answers its query, the new default is used on insert, the unique index still refuses a duplicate
- red 10/17 on upstream `36fcb9c344`, [green 17/17](default-no-index-rebuild/green-2026-12-05.md)

**Not covered.** The remaining 9,400 fetches are the DDL and its commit with seven indices on the table; not broken down further. ALTER COLUMN with a new type still rebuilds even when the new type gives the same keys (say VARCHAR(10) to VARCHAR(20)); that's a separate, larger question.

**Branch.** `fix/default-no-index-rebuild` (`f0b56cb93a`), PR text in [PR.md](default-no-index-rebuild/PR.md), not posted.
