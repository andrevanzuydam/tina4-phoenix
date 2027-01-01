# SET STATISTICS skips a PRESERVE ROWS temporary table (issue 9507)

**Status 2027-01-01:** fixed on `fix/gh-9507` (`65f3cf95b8` on upstream `e93472a054`), pushed to the fork for CI; qa test on `fix/gtt-set-statistics-test`. Not posted. Issue assigned to AlexPeshkoff on 2026-12-25, no comment or PR from him yet.

- **Issue:** [#9507](https://github.com/FirebirdSQL/firebird/issues/9507). After `set statistics index ib` on a GTT with ON COMMIT PRESERVE ROWS, RDB$STATISTICS stays -1 and the plan uses both indices; a permanent table with the same rows gets 1e-05 and one index.
- **Regression** since the metadata cache merge `cbc687dbe7` (measured on 2026-12-27: `5a65d481da` green). 5.0.4 green.
- **Measured 2027-01-01** ([cases.sql](gtt-set-statistics/cases.sql), expected in [EXPECTED.md](gtt-set-statistics/EXPECTED.md), output [cases-red.out](gtt-set-statistics/cases-red.out)): every value as expected on 5.0.4 and on master `1e3faa8d16` (2626); upstream since then doesn't touch dfw.epp, Relation.h/.cpp or the selectivity code in btr.cpp.
- **Cause (read in source):** `DFW_perform_work` runs every task with `TDBB_use_db_page_space` set. Before the merge SET STATISTICS was done by `create_index`, which ran inside `modify_index`; that wrapper cleared the flag for a PRESERVE ROWS table and ran the task again on the attachment's pages. The merge moved it to its own task, `set_statistics`, without the wrapper, so `getPages()` hands back the base pages, `isTempInstance` is false and the index is never measured. The wrapper itself is gone on master; LTTs got `forEachLttIndexRoot`.
- **Fix:** in `set_statistics`, clear the flag for a relation with `REL_temp_conn` while it finds the pages and measures, with `AutoSetRestoreFlag` as the rest of dfw.epp does. DELETE ROWS stays as 5.0 has it (not measured).
- **Tests:** the 4 cases above (PRESERVE ROWS with rows, DELETE ROWS, PRESERVE ROWS empty, permanent control); a firebird-qa test `gh_9507_test.py` with the same.

## Results 2027-01-01 (measured)

- Red/green on one base, build 2660 (`e93472a054`): without the fix IB -1 and `INDEX (IA, IB)` ([cases-red-base.out](gtt-set-statistics/cases-red-base.out)); with it 0.00001000 and `INDEX ("PUBLIC"."IB")`, DB/EB/PB unchanged ([cases-green.out](gtt-set-statistics/cases-green.out)). Engines `base-e934`, `r9507`.
- qa subset (gh_9507 + every test that mentions SET STATISTICS or GLOBAL TEMPORARY, 90 run): base 10 failed, fix 9; only gh_9507 differs (red on base, green with the fix); 0 fail only with the fix ([qa-subset.log](gtt-set-statistics/qa-subset.log)).
- Full suite (upstream firebird-qa `8b080c90`, 3,367 tests, one run at a time): base 94 failed, fix 91; 0 fail only with the fix; 3 fail only on the base (core_4388, gh_8219, test_disconnect_05), the same flaky tests the 9505 run shows ([full-suite-compare.txt](gtt-set-statistics/full-suite-compare.txt)). gh_9507 isn't in upstream qa yet, so it's not in this run.
- Fork CI [run 53158970246](https://github.com/andrevanzuydam/tina4-phoenix/actions/runs/53158970246): 20 green; Windows docker x64 failed building the builder image, before any source compiled (runner, re-run once the run ends); macOS arm64 cancelled with no runner; macOS x64 still running.
- Debug build: running (slot `dbg-0101`, both fixes together).
