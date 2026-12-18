# Pull request - posted 2026-12-18 as https://github.com/FirebirdSQL/firebird/pull/9474 (qa test: https://github.com/FirebirdSQL/firebird-qa/pull/71)

Posted with the full suite and fork CI still running (Andre: "make the pr"); results added to the PR body 2026-12-19 (macOS CI still to add).

**Title:** A prepared ALTER TABLE that failed once says the table doesn't exist on every later execution
**From:** `andrevanzuydam/tina4-phoenix:fix/prepared-ddl-reexec` (`37a86252c2`) **into** `FirebirdSQL/firebird:master`

---

A prepared DDL statement keeps its compiler scratch between executions, and with it the relation the last execution saved. After a failed ALTER TABLE that relation is gone but the flag saying it was saved isn't, so every later execution reports the table as missing. This change clears both at the start of each execution.

```python
cur.execute("create table t (a int, b varchar(1), c int)")   # committed
ps = cur.prepare("alter table t alter b to c")
cur.execute(ps)    # Cannot rename column B to C. A column with that name already exists...
                   # (drop column c, commit)
cur.execute(ps)    # Table "PUBLIC"."T" does not exist
```

The same happens without a client-side prepare: an `EXECUTE STATEMENT` in a PSQL loop reuses its prepared statement, so a loop that retries `alter table t alter b to c` after dropping C never renames B. A debug build crashes on that second execution, on the `fb_assert` in `saveRelation()` that dereferences the null relation. Older versions give "Table unknown" instead (checked on 3.0.14 and 5.0.4).

**Cause.** `saveRelation()` stores the relation in `dsqlScratch->relation` and sets `FLAG_METADATA_SAVED`; while the flag is set it hands back the stored relation without looking it up. The catch in `AlterRelationNode::execute()` sets the relation to NULL but leaves the flag. After a successful execution both stay, and the next execution reuses the old relation:
- a prepared `create or alter view v as select a from t` fails on its third execution with `column "A" does not exist in table/view "PUBLIC"."V"`
- for ALTER TABLE the relation comes from `METD_get_relation()`, allocated in the previous transaction's pool. I read that in the source but couldn't show a crash from it.

**Fix.** `DsqlDdlRequest::execute()` clears `FLAG_METADATA_SAVED` and `relation` before each execution, next to where it already clears `FLAG_ACTUAL_LTT_DDL`. `saveRelation()` is only called from the nodes' `execute()`, never from `dsqlPass()`, so nothing needs the old value. The drop-schema loop already resets the same two values around its nested `AlterRelationNode::execute()`.

## Testing

9 cases, each statement prepared once and executed three times in separate transactions ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/prepared-ddl-reexec)):
- a failing ALTER keeps its own error; a failing ALTER succeeds once the clash is gone; CREATE OR ALTER VIEW three times; the EXECUTE STATEMENT loop
- controls: a succeeding ALTER, a succeeding ALTER after the column changed underneath it, CREATE TABLE and CREATE VIEW after a DROP, a failing CREATE TABLE

On master 4 fail; with the change all 9 pass, on a debug build too, with no new asserts.

firebird-qa: a new test, red on master and green with the change, is on my fork (`fix/prepared-ddl-reexec-test`); I'll open a PR with it there. The 206 test files that create, alter or prepare tables and views fail the same tests on master and with this change, apart from the new one. Full suite: FULL_SUITE_RESULT. The fork's CI: CI_RESULT.

Not in this PR: a prepared `CREATE TABLE ... AS SELECT` fails on its second execution (after a DROP) with a duplicate `RDB$RELATION_FIELDS` key, on master with or without this change. `defineQueryColumns` adds the query's columns again each time. That's a separate fix.

This PR was prepared with AI help. I reviewed all changes and ran the tests. I take responsibility for this contribution and welcome constructive critique during the review process.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
