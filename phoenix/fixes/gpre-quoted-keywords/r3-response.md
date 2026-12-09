# Answers to review r3

Test-first: `quoted-column-then-table-ORDER` (B1) and `connect-quoted-handle` (S1) went into `test.sh` as must-not-change cases. Both pass on master and were red on `86daf4e360`; both pass on `9a54b7e8e1`. Runs: [gate/test-master-r3.txt](gate/test-master-r3.txt) (master 20 of 55), [gate/test-fix-r3.txt](gate/test-fix-r3.txt) (fix 55 of 55, 3 known).

| # | Answer | Evidence |
|---|---|---|
| B1 | **Fixed by doing less** (`9a54b7e8e1`). The scanner goes back to master's lookup and master's symbol for a quoted token and only clears `tok_keyword`. The one caller that refused a quoted keyword because of its symbol, the alias check in `SQE_context`, now lets a quoted name through. Every caller that walks homonyms sees exactly what it saw on master. | measured |
| S1 | **Master's behaviour kept.** Going back to master's lookup also restores single-quoted lookups, so `CONNECT 'DB'` means the handle again in dialect 3. The price: the two single-quoted context cases from r2 (`FOR X ... WITH X.S = 'X'`, `'X'` inside `FOR X`) are back to failing as on master; they're in the "Not fixed here" section with the reason. Whether `'DB'` should mean a file in dialect 3 is a separate question for the maintainers. | measured |
| K1 | In the PR and the issue comment. | - |
| T1 | B1 and S1 added. The reviewers' probe files from all three rounds (144, [gate/probes-r3.txt](gate/probes-r3.txt)) run through master, the r2 fix and this one: wherever this fix differs from master, it matches the r2 fix (the cases the fix is for); every case where r2 differed from this one now matches master. `UPDATE T SET "COUNT" = 2, "ORDER" = 3` and the `JOIN ... "WHERE"` alias improved on r2 only and are back to master's error; they're the name-collision problem behind B1, not keywords. | measured |
| Q1 | **Done**: `tests/bugs/core_0445_test.py`, CORE-445 header, the B1 pair as controls. Red on master, green on `9a54b7e8e1`. | qa run |
| Q2 | Kept: a hang should stop the test, and an error says so. Named in the PR. | - |
| N1, N2 | The comments they were about are gone. | - |
| N3 | The branch is on GitHub, so no rewriting; the PR is squash-merged upstream or gets one clean commit on a fresh branch if they ask. | - |

Sweep at `9a54b7e8e1`: with the build's flags all 28 `.epp` files byte-identical to master through `gpre` and `gpre_boot`; with `-sql_dialect 3` no new error anywhere, `isql.epp` clean, `show.epp` and `DdlNodes.epp` fewer errors, `gpre_meta.epp` loops on both (inconclusive, stopped after a minute).
