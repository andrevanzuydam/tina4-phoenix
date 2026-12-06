# Full firebird-qa suites, tests failing only with a fix (2026-12-06)

Each fix engine is cut from upstream `36fcb9c344`; the comparison is master `9ee1900666` (`num-base`). Every test failing with a fix and not on master was rerun alone on that fix's engine.

| Suite (fix) | Only with the fix | Rerun alone | Verdict |
|---|---|---|---|
| all twelve below | core_2140 | fails on every fix engine and on `ctr-fix`, passes on master | **Base drift**: `36fcb9c344` is "Feature #9204 - Named parameters"; the test expects "Column unknown X" for `:x` in EXECUTE STATEMENT, which is now valid |
| merge (#4722) | core_3323 | fails, and fails on `ctr-fix` too (ISQL workers end with -13, not 1) | **Base drift** - not the fix |
| dep (derived-table pushdown, #5169) | gh_4314 | fails: the plan now reads the view's tables by index inside the outer join | **Expected** - the improvement; firebird-qa fork branch `fix/derived-expr-pushdown` (`f7851a90`) has the 6.x plan |
| dbkey (#4852) | gh_9191 | passes | load flake |
| shf (#5509) | core_0337, core_0366, gh_9191 | pass | load flakes |
| dvc (#2667) | core_2668, read_consist_sttm_restart_max_limit | pass | load flakes |
| fkidx, ctr (#4067), voj (#5250), dnr (#5262), usj (#5327), usq (#5267), csf (#5646) | only core_2140 | - | base drift |

So no full suite so far shows a failure caused by its fix. Still running or queued: csn (#5036), xbt (#5078), cia (#4388), vsd (#5140), csc (#5392), shc (#5471), upc (#5483), cwd (#5550), gpa (#5558), ovb (#5629), dcl (CHECK cleanup), dcc (#5717), rcp (#5775).

## Flake noted later: core_6038 (2026-12-06, subsets)

core_6038 diffs firebird.log across its run. In the 112-test isql extract subset it failed twice (on `fix/isql-type-of-view-column` and `fix/isql-collations-before-charsets`, both isql-only changes) with `Srp Server / connection shutdown / Database is shutdown` lines stamped inside its window, and passed 2/2 each time when run alone; on `fix/isql-external-body-hex` the same list passed it. Theory: a database shut down by an earlier test in the list logs late. Treat a lone core_6038 failure with those lines as a flake.

## Hang noted: core_2668 (2026-12-06, #6868 subset)

core_2668 force-shuts the database while an isql holds a lock and an EXECUTE STATEMENT ON EXTERNAL waits. In the 719-test subset on `fix/drop-relation-default-class` the service shutdown never returned (isql idle 12 minutes, pytest's signal timeout can't interrupt the service call). Run alone it passes in about 6 s on both upstream (sd-base) and the fix. It also failed once before on dvc-fix. Treat a stall there as the test, and keep it out of long subset lists; the subset was rerun without it.

## Residue noted: RDB$DB_CREATORS (2026-12-06)

The first #8385 test granted CREATE DATABASE to TMP_BOSS and dropped the user without revoking it; the grant stays in the engine's security database and `isql -x` lists it, so core_4122 failed on sd-base, cdl-fix and cdl-qa. Revoked on all three; the test revokes before DROP USER now. Any fix test that grants database-level privileges must revoke them.

## Guard added: empty subset lists (2026-12-06)

A subset list built with `--include='*_test.py'` came out empty for #9103 (its tests are named `test_*.py`), and an empty list makes qa.sh run the whole suite. The run was stopped within a minute. The subset template (`dec-sub.sh`, copied for every subset) now refuses an empty list, and lists are built with `--include='*.py'`.

## Coverage note: subset lists (2026-12-06)

Every subset list built today with `grep ... --include='*_test.py'` matched only `tests/bugs/*_test.py`; firebird-qa's functional tests are named `test_*.py` and were left out. The counts in the PR drafts ("of the N tests ... M run") are accurate for what ran, but the coverage is the bugs suite only. Each fix's full-suite run (QA_RESULT) covers the functional tests; until it's in, "matches master" means the bugs-suite subset. Lists built from now on use `--include='*.py'`.
