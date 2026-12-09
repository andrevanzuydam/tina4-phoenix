# Review r6 - gpre quoted keywords (issue 791)

Fresh independent reviewer, 2026-12-09, given only the diff at `006d9341c6`, the issue, `test.sh`, `epp-sweep.sh` and `core_0445_test.py`, with `g791-m` and `g791-fix` to run. Work files in the session scratchpad, not kept.

**Verdict: merge** - no blocker, no should-fix.

## What it measured

- test.sh: fix 67 / 0 / 8 known, master 23 / 44 / 8 known; known cases the same except group-by-having.
- epp-sweep, gpre and gpre_boot, 28 `.epp` files: build flags no difference; `-sql_dialect 3` identical `.cpp` wherever both produced one, errors only removed.
- `examples/` (`stat*.e`, `dyn*.e`, `api14.e`, `intlbld.e`, `empbuild.epp`) against employee.fdb, no switch, `-sql_dialect 3` and `1`: errors and generated C identical in all 69 runs.
- Its own cases in dialects 3, db, 2 and 1, including symbols accumulating over several statements (alias, column and table `"ORDER"` in one file), C strings `"END_FOR"`, `"}"`, `"EXEC"`, `"SQL"`, `"ON_ERROR"` inside FOR, `-e`: identical or better, none worse.
- core_0445_test.py, its exact logic through a stub harness: red on master (12 gpre errors), green on the fix; every plugin API it uses exists.
- Scope: the reporter's case (no switch, dialect 3 database) passes. The "Not fixed here" cases are fairly out of scope - each is a different mechanism and the same on master.

## Nits

| # | Where | Nit |
|---|---|---|
| N1 | `sqe.cpp:272` | `!isQuoted` also takes a single-quoted keyword as an alias (`FROM T 'ORDER'`); master already takes `FROM T 'x'`. `tok_dblquoted` or `tok_keyword != KW_none` would be stricter. |
| N2 | `sql.cpp:2620`, `4534` | UPDATE/DELETE aliases spelled like keywords still fail; name it in the PR as a follow-up. Skipping the keyword head for quoted tokens would probably cover it (theory). |
| N3 | `test.sh:133`, `:322` | `cchar-comma-in-for` passes on master but sat under "Fails today"; the "Not fixed here" heading only spoke of FOR contexts. |
| N4 | `core_0445_test.py:99` | Also run once without `-sql_dialect`, the reporter's case. |
| N5 | `core_0445_test.py:94` | Hand-built DSN is fine (keeps the port that `act.db.dsn` drops). |
| N6 | `core_0445_test.py:87` | `>=6.0` unless backported. |

## Answers

- N1: kept, as in r4 H3 and r5 I6 - it matches master's handling of `'x'`, and is the measured form.
- N2: named in the PR.
- N3: fixed - `cchar-comma-in-for` moved to "Must not change"; heading now "quoted names gpre already knows, and an older HAVING bug".
- N4: done after the full suite had finished on that qa checkout: `7339097f` runs gpre with `-sql_dialect 3` and again with no switch; red on master in both, green on the fix.
- N5, N6: nothing to do.
