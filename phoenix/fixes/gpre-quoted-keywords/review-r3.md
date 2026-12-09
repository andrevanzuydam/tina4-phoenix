# Review r3 - gpre quoted keywords (issue 791)

Fresh independent reviewer, 2026-12-09, given only the diff at `86daf4e360`, the issue, `test.sh`, `epp-sweep.sh` and `gh_791_test.py`, with the engines `g791-m` (master `52d10d4ff8`) and `g791-fix` (`86daf4e360`). Work files in the session scratchpad, not kept.

**Verdict: merge after fixes**

## What it measured

- test.sh: master 18 / 37 failing, fix 55 / 0 / 1 known. Sweep: build flags byte-identical, dialect 3 only fewer errors.
- Unchanged in its probes: `EXECUTE PROCEDURE "COUNT"`, selectable procedures, quoted DSQL statements and cursors, `EXECUTE IMMEDIATE` forms, `SET NAMES`, events, `COMMIT "DB"`, `SET TRANSACTION FOR`, `GEN_ID`, `BASED_ON` with quoted names, `DECLARE "DATE" TABLE`, GDML on `"ORDER"`, dialect 1 throughout.
- Improved beyond the tests: `_ISO8859_1 'COUNT'`, `UPDATE T SET "COUNT" = 2, "ORDER" = 3`, `JOIN "ORDER" "WHERE"`, DDL `DEFAULT 'NULL'`.

## Findings

| # | Class | Where | Finding |
|---|---|---|---|
| B1 | **blocker** | `gpre.cpp:2209` with `sqe.cpp:485` | With a table `"ORDER"` and a column `"ORDER"` in T: `SELECT "ORDER" INTO :v FROM T WHERE ID = 1;` then `SELECT ID INTO :v FROM "ORDER" WHERE "ORDER".ID = 7;` works on master (prints 7) and fails on the fix ("expected <relational operator>, encountered "."")."Stepping past the keyword" lands on whichever homonym was inserted last - the field - and `SQE_field` only walks homonyms when the head isn't a field. |
| S1 | should-fix | `gpre.cpp:2199` | Dialect 3 `EXEC SQL CONNECT 'DB'` / GDML `READY 'DB'` attached the handle DB on master; the fix opens a file named "DB" (as dialect 1 does). Silent runtime change. `DISCONNECT 'DB'` now an error. State it and test it. |
| K1 | note | - | The C string `"X"` inside `FOR X` stays broken; say so on the issue. |
| T1 | should-fix | `test.sh` | Cases are separate programs, so symbol state never builds up - how B1 slipped through. Add B1, S1, `_cs 'KEYWORD'`, multi-column `UPDATE SET`, a quoted keyword alias in JOIN, `DEFAULT 'NULL'`. |
| Q1 | should-fix | `gh_791_test.py:1-20` | A ported CORE ticket: name it `tests/bugs/core_0445_test.py` with `ISSUE: 791`, `JIRA: CORE-445`, `FBTEST: bugs.core_0445` (as `core_0461_test.py`). Add the B1 pair. |
| Q2 | nit | `gh_791_test.py` | `timeout=60` raises TimeoutExpired - an error, not a failure. First qa test that needs gpre installed; say so in the PR. |
| N1 | nit | `gpre.cpp:2197` | In dialect 2 `SQL_resolve_identifier` rejects double-quoted names, so "can name something" holds only for GDML there. |
| N2 | nit | `gpre.cpp:2207` | The "relation, field, alias or cursor" wording goes with B1. |
| N3 | nit | branch | Three commits and a merge: squash to one `Fix #791 - GPRE bug with dialect 3 database`. |
