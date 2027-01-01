# No hash join for a derived table with a PARTITION BY window (issue 9505)

**Status 2027-01-01:** fixed on `fix/gh-9505` (`bdcd5f9bff` on upstream `e93472a054`), pushed to the fork for CI; qa test on `fix/window-partition-hash-test`. Not posted. Issue open, not assigned, no comments.

- **Issue:** [#9505](https://github.com/FirebirdSQL/firebird/issues/9505). Two derived tables with `row_number() over (partition by k order by id)` joined on `id`: 5.0 picks `PLAN HASH`, 6.0 `PLAN JOIN`, and the window is computed again for every outer row (1,033,824 fetches against 2,069, measured 2026-12-27). Without PARTITION BY 6.0 still picks HASH.
- **Regression** from `11d79a7459` (dyemanov, 2026-11-28, fix for #9333), measured: bisect over the 69 commits between `cbc687dbe7` and `1e3faa8d16` that touch RecordSourceNodes, the optimizer or ExprNodes ([bisect.out](window-map-computable/bisect.out)); its parent `07d0859b98` gives HASH, it gives JOIN.
- **Not the cause:** `28bc822df9` and `e09789c71c` (the #8628 follow-ups) - my first theory; both are before `07d0859b98`, which is green.
- **Cause (read in source):** `11d79a7459` made `WindowSourceNode::computable()` also check `window.group`, `window.regroup`, `window.order` and `window.frameExtent`. `regroup` is the BLR of `partitionRemapped`: the partition expressions remapped to the window's own map, so its fields are on `window.stream`. The activator only turns on the streams of the inner RSE, so `regroup` is never computable and every derived table with PARTITION BY looks dependent on the outer stream. ORDER BY and `group` are on the inner streams and pass.
- **Fix:** leave `regroup` out of `computable()` and `findDependentFromStreams()`: an outer reference in the partition is in `group` (the original expressions) and in the map's sources, both still checked. `collectStreams()` keeps it (it only adds `window.stream`, already added).
- **Tests** ([cases.sql](window-map-computable/cases.sql), expected in [EXPECTED.md](window-map-computable/EXPECTED.md)): c1 PARTITION BY join, c2 no PARTITION BY, c3 GROUP BY join, c4/c5 LATERAL window/aggregate over the outer row, c6 LATERAL with the outer reference only in PARTITION BY. Red on `base-e934` (the fix's base): c1 JOIN, the rest as expected ([cases-red.out](window-map-computable/cases-red.out)). My c3 theory (aggregates regressed too) was wrong: HASH on master.

## Results 2027-01-01 (measured)

- Green on `r9505` (build 2660 + the fix): all six cases as expected, c1 `PLAN HASH` again, c4-c6 right counts, no error ([cases-green.out](window-map-computable/cases-green.out)). The fix removes only the `regroup` checks, so it also shows that check was what failed.
- qa subset (gh_9505, gh_9333, gh_9333_extra, gh_8628 and every test with a window, LATERAL or PARTITION BY, 216 run): base 10 failed, fix 9; only gh_9505 differs; 0 fail only with the fix; gh_9333 and gh_8628 pass on both ([qa-subset.log](window-map-computable/qa-subset.log)).
- Full suite (upstream firebird-qa `8b080c90`, 3,367 tests, one run at a time): base 94 failed, fix 92; 0 fail only with the fix; 2 fail only on the base (gh_8219, test_disconnect_05, flaky) ([full-suite-compare.txt](window-map-computable/full-suite-compare.txt)). gh_9505 isn't in upstream qa yet.
- Fork CI [run 53161237589](https://github.com/andrevanzuydam/tina4-phoenix/actions/runs/53161237589): 22 green, macOS x64 still running.
- Debug build: running (slot `dbg-0101`, both fixes together).

## Duplicate of PR #9542 (found 2027-01-01)

- mariuz opened [#9542](https://github.com/FirebirdSQL/firebird/pull/9542) on 2026-12-29: same cause, fixed by activating the window's own streams in `computable()` (`activator.add(this)`) instead of dropping the `regroup` check. No review yet; CI 18 passed, macOS arm64 failed.
- Tested on our base (`e93472a054` + its commit, engine `pr9542`): the six cases give what we expected ([cases-pr9542.out](window-map-computable/cases-pr9542.out)); the 216-test subset is the same as ours and as master apart from gh_9505, which passes ([log](window-map-computable/qa-subset-pr9542-and-debug.log)).
- Our branch `fix/gh-9505` stays on the fork, not posted. A note for #9542 offering our qa test: [PR9542-COMMENT.md](window-map-computable/PR9542-COMMENT.md).
- The debug build (`dbg-0101`) with our fix: cases as green, gh_9505 passes, no assertion.
