# 6.0 regression: a restore drops the RDB$DEPENDENCIES rows of computed fields

**Found:** 2026-12-07, during the #3540 fix work (WORK.md "Surprises"); needs check in `phoenix/diligence/needs/restore-computed-dependencies.md`. **Not reported yet** - the draft is [ISSUE.md](ISSUE.md). Test on our firebird-qa fork: `tests/bugs/gh_NNNN_restore_computed_deps_test.py`, branch `fix/restore-computed-deps-test` (`8f350b3288`), renamed after the issue number once it's filed.

**Symptom (measured):** after `gbak -b` / `gbak -c` on master, the computed fields of a table have no rows in RDB$DEPENDENCIES. The function they use can be dropped, and `select` on the table then fails with `function "PUBLIC"."F_TWICE" is not defined`.

## Evidence

- **Small repro** - [init.sql](init.sql), [deps.sql](deps.sql), [drop.sql](drop.sql), run by [run.sh](run.sh) `<bindir> <workdir>` (create, list the computed-field rows, backup, restore, list again, drop the function on the restored copy):
  - **master `427c899009` (6.0.0.2550), embedded:** 7 rows on the source, 0 after restore, the drop succeeds and the select fails - [evidence/master-427c899009.out](evidence/master-427c899009.out).
  - **3.0.14.33856, 4.0.7.3271, 5.0.4.1812** (`firebirdsql/firebird:3/4/5`, one `docker run --rm` each, scripts in through tar on stdin): 7 rows before and after, drop refused "there are 1 dependencies", select returns `1, 2` - [evidence/release-3.out](evidence/release-3.out), [release-4.out](evidence/release-4.out), [release-5.out](evidence/release-5.out). All three match the firebird-qa test's `expected_deps` and `expected_drop_5x` line for line after its substitutions.
- **Bisect** (Linux builds in Docker, `~/projects/phoenix-linux`, the wider needs-n5 script with 33 rows) - [evidence/bisect-deps.out](evidence/bisect-deps.out):
  - `5a65d481da` (parent of `cbc687dbe7`): 33 / 33, drop refused on the restored database.
  - `cbc687dbe7` "Merge branch 'metacache'" (AlexPeshkoff, 2026-02-21): 33 / 21, the 12 lost rows are all computed-field rows, the drop succeeds and the select fails.
- **Wider needs check** (2026-12-07): [evidence/needs-n5/](evidence/needs-n5/) - 3.0.14, 4.0.7, 5.0.4 keep 33/33; 6.0.0.2179, 2535 and 2550 all give 33/21. A 5.0.4 backup restored on master loses the same 12 rows, so the 5.0 -> 6.0 upgrade is hit.
- **firebird-qa test, red on master:** `qa.sh setup` on a private copy of master (`phoenix-engines/rd-m`, port 3212), `QA_SRC=~/projects/firebird-qa-wt/restore-deps qa.sh run ... rd-m-red tests/bugs/gh_NNNN_restore_computed_deps_test.py`: FAILED at the restored-database check (the source check passed, the restored list is empty) - [evidence/qa-master-red.md](evidence/qa-master-red.md), [qa-master-red.junit.xml](evidence/qa-master-red.junit.xml).
- **The test's 6.0 drop expectation** (`expected_drop_6x`) was checked on the same master by a scratch variant that drops the function on the source database instead: PASSED. So on a fixed master the test turns green, unless the fix changes the message.
- The pytest itself hasn't run on 3.0/4.0/5.0 (no firebird-qa server for them here); the green there is the same isql+gbak steps compared with its expectations, as above.

## Cause (read in source, master `427c899009`)

gbak fills RDB$COMPUTED_BLR with a late UPDATE (`update_global_field()`, src/burp/restore.epp:12318). In 5.0 that UPDATE posted `dfw_arg_force_computed` (v5.0-release src/jrd/vio.cpp:3566) and `modify_field` set `REL_get_dependencies` (v5.0-release src/jrd/dfw.epp:6365-6374). On master VIO_modify `case rel_fields` only calls `removeDependsFrom()` (src/jrd/vio.cpp:3644, src/jrd/Relation.cpp:406), nothing sets the flag, and the scan at src/jrd/met.epp:3501-3509 parses the BLR without collecting dependencies. `removeDepends()` in `commit_relation` phase 3 (src/jrd/dfw.epp:3975-3979) is commented out. DDL sets the flag itself (src/dsql/DdlNodes.epp:9967, 10943), so `ALTER TABLE ... COMPUTED BY` keeps its rows.

**Fix:** not attempted - it's AlexPeshkoff's metacache code (his `880e1abb3d`, 2026-11-18, "Fixed regression when check dependencies of computed fields", is next to it). The theory for the smallest fix is in the needs check, section 4; it's untested.

**Watch:** our own #3540 fix (`core_3165_test`, gbak stores a placeholder computed BLR in the first phase of the restore) touches the same restore path. If that fix lands first, rerun this test on it - the placeholder would be scanned at creation and the real BLR still comes by the late UPDATE.

## Cause - proven by experiment (2026-12-07)

master `427c899009` built twice on Linux (Docker), unchanged and with one line added in `VIO_modify`, `case rel_fields`, right after `rel->removeDependsFrom(fldName);`: `rel->rel_flags |= REL_get_dependencies;` ([evidence/cause-experiment.diff](evidence/cause-experiment.diff)). Same 33-row script:

| build | rows before / after restore | drop the function on the restored db |
|---|---|---|
| unchanged | 33 / 21 | succeeds, then "function F_TWICE is not defined" |
| with the line | 33 / 33 | refused: "cannot delete" |

So the missing rescan request is the cause. The line is an experiment, not a proposed fix - whether the flag belongs on that object, and whether the old rows need removing too (dfw.epp's commented-out `removeDepends()`), is the metadata cache author's call.
