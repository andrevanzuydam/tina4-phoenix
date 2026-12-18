# A prepared DDL statement remembers the relation from its last execution

**Status (2026-12-18).** Fix on `fix/prepared-ddl-reexec` (`37a86252c2`, cut from upstream master `3522fcbad6`), posted as [#9474](https://github.com/FirebirdSQL/firebird/pull/9474), qa test [firebird-qa#71](https://github.com/FirebirdSQL/firebird-qa/pull/71) (`tests/bugs/gh_9474_test.py`). No upstream issue or PR found: 5 issue searches by symptom, PR searches for `METD_drop_relation` and `AlterRelationNode`. Found by review g4 of issue 1497 and screened in [triage/prepared-alter](../triage/prepared-alter/).

**Problem.** Prepare an ALTER TABLE once and execute it more than once. If one execution fails, every later execution says the table doesn't exist:
- `alter table t alter b set default 'x', alter b to a` with A already there: the first run gives the right error, every later run "Table "PUBLIC"."T" does not exist" (master) or "Table unknown" (3.0.14, 5.0.4). Measured on all three.
- It stays that way after the clash is gone: `alter table t alter b to c` fails while C exists, then C is dropped, and the next run still says the table doesn't exist (measured on master).
- A debug build crashes on that second run (SIGSEGV in `saveRelation()`, null `dsqlScratch->relation` dereferenced by its `fb_assert`; lldb backtrace, measured on a macOS arm64 debug build).
- An EXECUTE STATEMENT in a PSQL loop reuses its prepared statement and hits the same thing: a loop that tries `alter table t alter b to c`, drops C after the first failure and tries again ends with B still there (measured on master: columns A,B; with the fix A,C).
- A prepared `create or alter view v as select a from t`, run three times, fails on the third with `column "A" does not exist in table/view "PUBLIC"."V"` (measured on master; not checked on 5.0.4).

**Cause (read in source, confirmed by the fix).**
- `DsqlDdlRequest` keeps one `DsqlCompilerScratch` for all executions.
- `saveRelation()` stores the relation in `dsqlScratch->relation` and sets `FLAG_METADATA_SAVED`; while the flag is set it returns the stored relation without looking it up again.
- The catch in `AlterRelationNode::execute()` sets `relation` to NULL but leaves the flag, so the next execution gets NULL back and reports the table as missing.
- On success the flag stays too, so the next execution reuses the old relation: a stale one for views (the CREATE OR ALTER VIEW failure), and for ALTER TABLE one allocated in the previous transaction's pool (theory: it's freed when that transaction ends; nothing crashed in the debug build).
- The flag logic dates from 2009-2010 (`985bc2db87`, `0b7c21172a`, `ad57aa29a1`).

**Fix.** At the start of each execution, `DsqlDdlRequest::execute()` clears `FLAG_METADATA_SAVED` and `relation`, next to where it already clears `FLAG_ACTUAL_LTT_DDL`. `saveRelation()` is only called from the nodes' `execute()`, never from `dsqlPass()`, so nothing needs the old value. Four lines.

**Proof.** [test.py](prepared-ddl-reexec/test.py), 9 cases, each statement prepared once and run three times in separate transactions:
- failing ALTER keeps its error; failing ALTER succeeds once fixed; CREATE OR ALTER VIEW three times
- controls: succeeding ALTER, succeeding ALTER after the column changed underneath, CREATE TABLE and CREATE VIEW after DROP, failing CREATE TABLE
- case 9, the EXECUTE STATEMENT loop, added after review 1
- [red 5/9 on master b84db08316](prepared-ddl-reexec/red-master-b84db08316.txt), [green 9/9 with the fix](prepared-ddl-reexec/green-fix.txt), [9/9 on a debug build with the fix](prepared-ddl-reexec/green-debug.txt), no crash, no new assert in firebird.log (debug tree also carries the 1497 patch)
- firebird-qa test [qa-test.py](prepared-ddl-reexec/qa-test.py), fork branch `fix/prepared-ddl-reexec-test` (`75e7ac71`), marked `>=6.0`: red on master, green on the fix
- qa subset (206 DDL test files, 256 tests): master 18 failed, fix 17; the only difference is the new test (failing on master only). 
- full suite (3,321 tests, measured 2026-12-19): master 139 failed, fix 138. The new test fails on master only. core_6185 failed on the fix only ("invalid request BLR ... context not defined" in its init script) and gh_8219 on master only; re-run, core_6185 passed 20/20 on both engines and gh_8219 3/3, so both are flakes. `phoenix-qa-runs/pra-gate.log`
- fork CI run 50386627009: green on Linux, Windows, Alpine and Android; macOS arm64 not run ("not acquired by Runner", GitHub capacity), macOS x64 still building at the body edit. Results added to the #9474 body 2026-12-19
- [review 1](prepared-ddl-reexec/review-1.md): **merge after fixes**, all on the PR side: no upstream issue (15 searches), mark the qa test for 6.0 (done), mention EXECUTE STATEMENT (measured, added), mention that master reuses a relation from a finished transaction's pool after a successful ALTER (read in source, theory: no ASAN build), `regularCacheValid` also survives executions (theory, no red case). 18 extra cases matched or beat master.
- fork CI: run 50386627009, queued

**Separate bug, not this fix (measured on master and the fix).** A prepared `create table n as select a, b from t`, run again after `drop table n`, fails with a duplicate RDB$RELATION_FIELDS key for A: `defineQueryColumns` adds the query's columns to the node on every execution (review 1, read in source). CREATE TABLE AS SELECT is new in 6.0; logged in triage/LOG.md.

**Not covered.** 5.0.4 and 3.0.14 measured only for the failing ALTER (screen); the fix is written for master.
