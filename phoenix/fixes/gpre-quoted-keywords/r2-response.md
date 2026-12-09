# Answers to review r2

Test-first again: the new cases went into `test.sh` and ran against the build before the answers (`ffeafd3e1f`, engine `g791-fix` at the time), then against `86daf4e360`. Runs: [gate/test-master-r2.txt](gate/test-master-r2.txt) (master 18 of 55), [gate/test-fix-r2.txt](gate/test-fix-r2.txt) (fix 55 of 55, 1 known).

| # | Answer | Evidence |
|---|---|---|
| G1 | **Fixed** (`86daf4e360`): only a double-quoted token is looked up in dialect 2 and 3. New cases `gdml-literal-context-X` and `cchar-context-X` were red on `ffeafd3e1f` and are green now. Nothing else moved: the 56 test programs and the reviewers' 68 probe files (r1 and r2) generate the same C and messages as before apart from those two, and the engine `.epp` files with the build's flags stay byte-identical to master. With `-sql_dialect 3`, `gpre_meta.epp` no longer loops forever on `'RDB$PROCEDURES'` (line 1347) - it runs to the end and reports the dialect 1 code after it; `show.epp` has 23 errors fewer. | measured |
| G2 | **Not fixed here.** The loop is older than the patch (master loops for any C string that names a relation in dialect 2) and comes from `PAR_action`'s catch path not moving past the token. Named in the PR as a separate problem; dialect 2 is a migration dialect. | read in source, reviewer's measurement |
| G3 | Noted; the `gpre_meta.epp` loop is gone with G1, the rest is unchanged by this patch and outside it. | measured |
| G4 | **Added** `update-literal-USER`, `ddl-default-USER` (checks the BLR in the generated C: gpre's DDL code doesn't compile against Firebird 6 headers, `isc_dyn_version_1` - a separate, older problem), `insert-literal-paren`, the two single-quoted context cases, `db-cstring-DATABASE` and `db-quoted-column-COUNT` with no `-sql_dialect`, `d2-string-literal-COUNT` and `d2-cstring-READY`. All red on master. Header nits fixed. | measured |
| G5 | **Done**: the summary line counts and names runs stopped after a minute as inconclusive. | - |
| G6 | **Done**, the `svc_mngr` pattern. | qa run below |
| G7 | **Done**, `timeout=60`. | - |
| G8 | **Done**: `act.bin_dir`, skip when there's no gpre. | - |
| G9 | Left: red on master already. | - |
| G10 | **Done**: one comment for the lookup rule (replacing the old dialect 1 one), two lines for the keyword rule and the chain. | - |

firebird-qa: `gh_791_test.py` red on master (`g791-m`), green on `86daf4e360` (`g791-fix`) - `~/projects/phoenix-qa-runs/g791-m-qa.log` and `g791-fix-qa.log`.
