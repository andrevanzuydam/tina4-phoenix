# A prepared DDL statement remembers the relation from its last execution

**Status (2026-12-18).** Fix on `fix/prepared-ddl-reexec` (`37a86252c2`, cut from upstream master `3522fcbad6`), not posted. No upstream issue or PR found: 5 issue searches by symptom, PR searches for `METD_drop_relation` and `AlterRelationNode`. Found by review g4 of issue 1497 and screened in [triage/prepared-alter](../triage/prepared-alter/).

**Problem.** Prepare an ALTER TABLE once and execute it more than once. If one execution fails, every later execution says the table doesn't exist:
- `alter table t alter b set default 'x', alter b to a` with A already there: the first run gives the right error, every later run "Table "PUBLIC"."T" does not exist" (master) or "Table unknown" (3.0.14, 5.0.4). Measured on all three.
- It stays that way after the clash is gone: `alter table t alter b to c` fails while C exists, then C is dropped, and the next run still says the table doesn't exist (measured on master).
- A debug build crashes on that second run (SIGSEGV in `saveRelation()`, null `dsqlScratch->relation` dereferenced by its `fb_assert`; lldb backtrace, measured on a macOS arm64 debug build).
- A prepared `create or alter view v as select a from t`, run three times, fails on the third with `column "A" does not exist in table/view "PUBLIC"."V"` (measured on master; not checked on 5.0.4).

**Cause (read in source, confirmed by the fix).**
- `DsqlDdlRequest` keeps one `DsqlCompilerScratch` for all executions.
- `saveRelation()` stores the relation in `dsqlScratch->relation` and sets `FLAG_METADATA_SAVED`; while the flag is set it returns the stored relation without looking it up again.
- The catch in `AlterRelationNode::execute()` sets `relation` to NULL but leaves the flag, so the next execution gets NULL back and reports the table as missing.
- On success the flag stays too, so the next execution reuses the old relation: a stale one for views (the CREATE OR ALTER VIEW failure), and for ALTER TABLE one allocated in the previous transaction's pool (theory: it's freed when that transaction ends; nothing crashed in the debug build).
- The flag logic dates from 2009-2010 (`985bc2db87`, `0b7c21172a`, `ad57aa29a1`).

**Fix.** At the start of each execution, `DsqlDdlRequest::execute()` clears `FLAG_METADATA_SAVED` and `relation`, next to where it already clears `FLAG_ACTUAL_LTT_DDL`. `saveRelation()` is only called from the nodes' `execute()`, never from `dsqlPass()`, so nothing needs the old value. Four lines.

**Proof.** [test.py](prepared-ddl-reexec/test.py), 8 cases, each statement prepared once and run three times in separate transactions:
- failing ALTER keeps its error; failing ALTER succeeds once fixed; CREATE OR ALTER VIEW three times
- controls: succeeding ALTER, succeeding ALTER after the column changed underneath, CREATE TABLE and CREATE VIEW after DROP, failing CREATE TABLE
- [red 5/8 on master b84db08316](prepared-ddl-reexec/red-master-b84db08316.txt), [green 8/8 with the fix](prepared-ddl-reexec/green-fix.txt), [8/8 on a debug build with the fix](prepared-ddl-reexec/green-debug.txt), no crash, no new assert in firebird.log (debug tree also carries the 1497 patch)
- firebird-qa test [qa-test.py](prepared-ddl-reexec/qa-test.py), fork branch `fix/prepared-ddl-reexec-test`: red on master, green on the fix
- qa gate (206-test DDL subset, then full suite, master vs fix): running, `phoenix-qa-runs/pra-gate.log`
- fork CI: run 50386627009, queued

**Not covered.** 5.0.4 and 3.0.14 measured only for the failing ALTER (screen); the fix is written for master.
