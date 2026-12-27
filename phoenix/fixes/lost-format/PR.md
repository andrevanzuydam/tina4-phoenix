# PR draft - NOT posted (waits for Andre)

**Title:** Fix #ISSUE - ALTER COLUMN TYPE commits without a new record format when a later DDL on the table fails
**From:** `andrevanzuydam/tina4-phoenix:fix/lost-format-pr` (`8c2d770b9f`, one commit, the same tree as the tested `fix/lost-format-after-failed-ddl` at `2da91b6ca5`) **into** `FirebirdSQL/firebird:master` (`1e3faa8d16`)

---

A table changed with ALTER COLUMN TYPE gets its new record format when a statement first loads its new version. If that statement is a DDL that fails, its savepoint undoes the format, but the metadata cache has already cleared the flag that asks for it. The COMMIT then keeps the new column type with the old format, and rows stored after the failure carry a format that never reaches RDB$FORMATS (#ISSUE). This PR has the savepoint remember the relations whose format was made under it, and gives them a version that makes the format again when the savepoint is undone.

**Cause.** `ListEntry::scan` (CacheVector.h) scans a version tagged CacheFlag::DB_VERSION and clears the flag when the scan returns. The relation's scan (met.epp) calls `RelationNode::makeVersion`, which stores the RDB$FORMATS row and RDB$FORMAT in the current transaction. DSQL runs each DDL statement under an AutoSavePoint, so when the DDL is the first to load the table and then fails, the rollback takes the format rows with it, and nothing asks for them again. A plain SELECT on the table loads it at prepare time, outside the statement savepoint, which is why the format survives when one runs in between. It came with the metacache merge `cbc687dbe7`; its first parent fails the COMMIT, as 5.0 does.

**Fix.**
- `Savepoint::addNewFormat()` records the relation id when `makeVersion` runs from a scan under a savepoint that isn't the transaction's own.
- `Savepoint::rollback()` calls `redoVersion()` for each. If the transaction's own uncommitted version hasn't been scanned yet, it gets DB_VERSION back. If it has, a fresh version goes on top (`storeObject(nullptr, TAG_FOR_UPDATE)`), as `newVersion()` does over a ready one, so the next scan, or the one at commit, builds a new object and makes the format. The scanned object is never rescanned: a scan only adds to the object it fills.
- `Savepoint::rollforward()` hands the records to the parent savepoint; the transaction-level savepoint keeps none, since it's undone only with the whole transaction.
- The undo path doesn't throw (it also runs from `~AutoSavePoint`): the cache lookup uses NOSCAN and the redo is guarded; if it can't be done, the format stays as the undo left it, as on master.

**Testing.** macOS arm64, embedded unless it says server. Scripts in [recheck/new](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/triage/recheck/new); the expected result is written at the top of each, before it was run.

| Case | master | with this change |
|---|---|---|
| ALTER TYPE, failed CREATE UNIQUE INDEX, COMMIT, new attachment (`format-lost.sql`) | RDB$FORMAT 1, 15 characters refused | RDB$FORMAT 2, stored |
| ALTER TYPE, a failed ALTER adding a column, a CHECK and a UNIQUE constraint, an INSERT, COMMIT, new attachment (`format-review2b.sql`) | "Format 3 missing for relation", then the attachment hangs | format 2, no extra column or constraint, every row read |
| A failed CREATE INDEX on an unknown column, CREATE VIEW and CREATE PROCEDURE naming an unknown column, two failed DDLs in a row (`format-edges.sql`) | three of four keep format 1 | all format 2, one new format each |
| A failing ALTER (NOT NULL over rows), ALTER + failed DDL + ROLLBACK (`format-edges.sql`) | format 1 | format 1 |
| ALTER, failed DDL, a second ALTER of the table (`format-edges.sql`) | format 2, one change lost | format 3, both changes (master makes one format per ALTER, `format-two-alters.sql`) |
| EXECUTE BLOCK: ALTER TYPE and a failing index through EXECUTE STATEMENT, the error caught; the same block failing (`format-psql.sql`) | format 1; format 1 | format 2; format 1, all undone |
| A view's BEFORE INSERT trigger after the redo (`format-review2.sql`) | fires once | fires once |
| ALTER, a view loading the table, ALTER, ROLLBACK (`format-review1.sql`) | all rolled back | all rolled back |
| firebird-qa `core_1894` (circular computed fields) | its output | the same output |

- **firebird-qa:** `tests/functional/table/alter/test_format_after_failed_ddl.py` (new, FirebirdSQL/firebird-qa#QAPR) fails on master ("Format 3 missing", then a hang until the timeout) and passes with this change, through SuperServer.
- **Full suite** through SuperServer, master `1e3faa8d16` against this change (`2da91b6ca5`): no test fails only with the change; 85 fail on master and 83 with it, the two extra on master being `core_3323` (timing) and `core_4359` (a user left behind by an earlier test).
- **CI:** the fork's CI on `2da91b6ca5`: all 23 jobs green (macOS arm64 was cancelled by the runner on the first attempt and passed on the rerun).
- **Debug build:** every case above through a debug build: the same results, no assertion.
- **Reviews:** three independent rounds. The first found that a scan during undo could throw inside `~AutoSavePoint` (the full suite then showed it: `core_1894` took the server down), the second that rescanning the same object loaded a view's triggers twice (measured: the trigger fired twice per insert). Both are fixed in this version; the third round found no defect.

This PR was prepared with AI help. I reviewed all changes and ran the tests. I take responsibility for this contribution and welcome constructive critique during the review process.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
