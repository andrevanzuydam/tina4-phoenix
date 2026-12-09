# Review r4 - gpre quoted keywords (issue 791)

Fresh independent reviewer, 2026-12-09, given only the diff at `9a54b7e8e1`, the issue, `test.sh`, `epp-sweep.sh` and `core_0445_test.py`, with `g791-m` and `g791-fix` to run. Work files in the session scratchpad, not kept.

**Verdict: merge after fixes** - no blocker; nothing that preprocessed correctly on master preprocesses differently (59 probes of its own, plus test.sh and the sweep).

| # | Class | Where | Finding |
|---|---|---|---|
| H1 | should-fix | branch | Squash to one commit `Fix #791 - GPRE bug with dialect 3 database`. |
| H2 | should-fix | `gpre.cpp:2205` | Say in the comment that `tok_symbol` deliberately still points at the keyword symbol, so keyword-named names stay reachable through homonyms. |
| H3 | nit | `sqe.cpp:272` | Test `tok_keyword != KW_none` instead. |
| H4 | nit | `sqe.cpp:269-272` | `isQuoted` also lets `FROM T 'ORDER'` be an alias; master already took `'xyz'`. Maintainer's choice. |
| H5 | nit | `core_0445_test.py` | Add a JOIN alias and `UPDATE ... SET "SELECT"`. |
| H6 | gaps | `test.sh` | JOIN/subquery/procedure aliases, quoted keyword columns in INSERT lists, UPDATE SET, `FOR UPDATE OF`; the `'-'` literal; single-quoted aliases. |
| H7 | pre-existing | `sqe.cpp:~553` | GROUP BY a column that shares a table's name, then HAVING: gpre ends the action early and the C doesn't compile (master too, unquoted and dialect 1). With `"ORDER"` master errors earlier; the fix reaches this older bug. |
