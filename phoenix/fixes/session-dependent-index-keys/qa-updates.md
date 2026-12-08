# Why eight firebird-qa tests change for #9420

With the fix, `CREATE INDEX` on 6.0 refuses an expression or condition that depends on the session. Eight existing firebird-qa tests create such an index, so they fail on the fixed build. Each one was read against its issue and changed as little as possible, so it keeps testing what it was written for.

- **Branch:** `fix/session-index-test-updates` on andrevanzuydam/firebird-qa, built on upstream/master `a27f87a5`, one commit per test, tip `65987954`. Not opened as a PR.
- **Engines:** fix = `phoenix-engines/sidx-fix` (port 3240; the last two tests on `phoenix-engines/sidx4`, port 3242), master = `phoenix-engines/vsd-m` (`427c899009`, port 3207), through `phoenix/qa/qa.sh run`. Released versions through `phoenix/qa/old-red.sh` (3.0.14, 4.0.7, 5.0.4).
- **Before the change:** the first six pass on master; on the fix core_2833, core_4937 and gh_8793 error in their init script and core_5606, test_79b12a6f and test_all_cases_basic fail (runs `upd-base-*`); on the fix test_decfloat_ddl_indices errors in its script and gh_7257 fails (run `upd2-base-fix`).
- **After the change:** all eight pass on the fix; six pass on master, core_2833 and test_decfloat_ddl_indices fail on master by design (runs `upd-all-*`, `upd-8793-*`, `upd2-fix-1`, `upd2-master-1`).

## tests/bugs/core_2833_test.py - version split

- **What it tests:** CORE-2833 (#3219), an expression index using `CURRENT_DATE` crashed the server when the data changed (fixed in 2.1.4 / 2.5 RC3). Dmitry called the index "like using RANDOM", so `CURRENT_DATE` is the bug itself and there's no session-independent rewrite.
- **Change:** the `CREATE INDEX` moved from the init script to the head of the test script (before `set bail on`), so a refusal can be expected rather than failing the fixture. `expected_stdout_5x` is the old output; `expected_stdout_6x` is the refusal followed by the same rows, chosen with `act.is_version('<6')`. 3.x-5.x still create the index and run the updates through it.
- **Results:** fix PASS, master FAIL - master creates the index, so the 6.x expectation can't match until the fix is merged (the same as `gh_9420_test.py`). Released versions with old-red: 3.0.14, 4.0.7, 5.0.4 create the index and give the 5.x rows; the fix gives the refusal and then the same rows.
- **Commit:** `9bae75f8`

## tests/bugs/core_4937_test.py - session-independent rewrite

- **What it tests:** CORE-4937 (#5228), a view or subselect with `UNION` didn't use the expression index matching a computed column. `CURRENT_TIMESTAMP` was incidental.
- **Change:** the computed column, the index, the inserted data and the update all use `timestamp '2025-01-01 00:00:00'` instead of `current_timestamp` / `'now'`. The index expression still matches the computed column exactly, which is what the optimizer needs. Expected output unchanged (`seq=0, idx=400` for both queries). As a side effect the data no longer depends on the clock.
- **Results:** fix PASS, master PASS. Old-red with the init plus `set plan on`: 3.0.14, 4.0.7, 5.0.4 and the fix all use `T1_COMPUTED` in both queries, count 200. The red can't be shown - the bug was in 2.5.5 snapshots and the test's own notes say 3.0.0 never had it.
- **Commit:** `ec4d614f`

## tests/bugs/core_5606_test.py - session-independent rewrite

- **What it tests:** CORE-5606 (#5872), an error while computing an expression index key should name the index. Index `test_eval3` used `rdb$get_context('SYSTEM', s)`; the function was one of several built-ins checked.
- **Change:** `test_eval3` uses `char_to_uuid(s)`, another built-in that fails on the stored string ('FOO_&_BAR'). The expected lines for it become SQLSTATE 42000, `-expression evaluation not supported`, `-Human readable UUID argument for CHAR_TO_UUID must be of exact length 36`, in both the 5.x and 6.x outputs.
- **Results:** fix PASS, master PASS. Old-red: 3.0.14 red (the message has no index name - the bug), 4.0.7 and 5.0.4 green with the exact 5.x expected text.
- **Commit:** `d26e6c5d`

## tests/bugs/gh_8793_test.py - session-independent rewrite

- **What it tests:** PR #8793, gbak and fbsvcmgr should send restore errors to the right stream. It needs a unique index that fails to build on restore. The old trick used a session context variable set to 1 while the index was built, so restore saw NULL, every key became 0 and the index failed.
- **Change:** the key now comes from a table: `create unique index test_x_unq on test computed by ( coalesce((select k from tmp), 0) * id )` with `tmp.k = 1` when the index is built, then `update tmp set k = 0`. The index isn't touched by the update, but restore will build it again from the restored data, every key becomes 0, and it fails with the same messages (`Problematic key value is (<expression> = 0)`). Expected output unchanged. The fix doesn't refuse a scalar subquery, since it doesn't depend on the session.
- **Results:** fix PASS, master PASS. 6.0-only test, no old versions.
- **Commit:** `dafadf0f`

## tests/functional/metacache/test_79b12a6f.py - session-independent rewrite

- **What it tests:** commit 79b12a6 (6.0 metadata cache), base relation pages must be filled when an index is marked for deletion. It runs the same create / failing insert / rollback / drop sequence as core_5606 on five expression indexes.
- **Change:** the same as core_5606 - `TEST_EVAL3` uses `char_to_uuid(s)`, expected lines updated.
- **Results:** fix PASS, master PASS. The red needs a 6.0 snapshot from before 79b12a6 (May 2026), which we don't have, so it wasn't run.
- **Commit:** `1d364b5c`

## tests/functional/index/create/test_all_cases_basic.py - session-independent rewrite

- **What it tests:** that every permitted kind of index can be created, listed from `RDB$INDICES`. Two partial indexes, `test_k04_partial_computed` (5.x+) and `test_i03_partial_inactive` (6.x), used `where dt = current_date`.
- **Change:** both conditions became `where dt = date '01.01.2020'`, and the three expected condition-source lines with them. The brief suggested a 6.x branch that expects the refusal, but the listing is about which kinds of index can be created, not about `CURRENT_DATE` - a refusal branch would drop two of those kinds from the 6.x check, and `gh_9420_test.py` already covers the refusal. The rewrite also keeps the test passing on master.
- **Results:** fix PASS, master PASS. Old-red on 5.0.4: the index is created and its condition source reads `where dt = date '01.01.2020'`, the text the 5.x expectation now holds; the whole test wasn't run on 4.x / 5.x.
- **Commit:** `170be3a5`

## tests/functional/datatypes/test_decfloat_ddl_indices.py - version split

- **What it tests:** CORE-5535 (#5803), a table with 16 `DECFLOAT(34)` columns can take indices and data: a compound index on all 16, an expression index on their sum (`test_computed1`) and one on computed column `fff`, the same sum (`test_computed2`). DECFLOAT addition rounds in the session's mode, so 6.0 refuses both sum indices with `depends on the session (SET DECFLOAT ROUND)`. There's no session-independent sum of DECFLOATs.
- **Change:** `set bail off` before the two sum indices and `set bail on` after them, so the script carries on past the refusals (`set bail on` stays for the rest). `expected_stdout_5x` is the old output; `expected_stdout_6x` is the two refusals followed by the same row, chosen with `act.is_version('<6')`; `combine_output = True` so the refusals are compared. The compound index on the plain DECFLOAT columns is still created and checked on every version, and the insert and `select ... where fff > 0` give the same row on 6.x without the sum indices.
- **Results:** fix PASS, master FAIL - master creates both sum indices, so the 6.x expectation can't match until the fix is merged (only the refusal lines differ; the row matches). The same as core_2833 and `gh_9420_test.py`. Not run on 4.x / 5.x; the 5.x path is the old script plus two `set bail` lines, with the old expected output.
- **Commit:** `239587c2`

## tests/bugs/gh_7257_misc_datatypes_test.py - session-independent rewrite

- **What it tests:** #7257 (partial indices) for misc data types: per type, a partial index `computed by (f01) where f01 = <v_chk>` and a plain index on `f02`, 1000 rows with every 100th set to `v_chk`; both queries must use their index and count 10.
- **Change:** two passes, not one. The `date` pass used `current_date`, refused with `(CURRENT_DATE)`; `v_chk` is now `date '01.01.2020'` in the condition, the insert and the queries alike. The other rows are random dates in 2000-2002, so the count stays 10. The `double precision` pass was refused too, with `(SET DECFLOAT ROUND)`, before the date pass is reached: `-2.2250738585072014e-308` has scale -324 (17 digits, exponent -308), `CVT_get_numeric` treats that as an overflow and the engine compiles the literal as DECFLOAT (DSQL still describes it as DOUBLE), so the condition compared a double column with a DECFLOAT - on master and 5.x as well. `v_chk` is now `-1.7976931348623157e+308` (-DBL_MAX), which stays a double; the other rows are `rand() * DBL_MAX`, never negative, so the count stays 10. Expected output unchanged.
- **Results:** fix PASS, master PASS. With the change every pass still shows `Index "TEST_F01_<type>_PARTIAL" Full Scan` and `Index "TEST_F02_<type>_COMMON" Range Scan (full match)`, count 10, so the partial index on each type is still built and used. Not run on 5.x.
- **Commit:** `65987954`

Bottom line is six tests now run unchanged on every version, and core_2833 and test_decfloat_ddl_indices wait for the fix like `gh_9420_test.py` does.

## Note (orchestrator, 2026-12-08)

gh_8793 now builds its failing-on-restore index from a subquery (`coalesce((select k from tmp), 0) * id`). Review r1 flagged subqueries in index expressions as a worse form of the same bug (the key depends on other rows); the check does not refuse them yet. If it ever does, gh_8793 needs another way to fail on restore.

## Note (orchestrator, 2026-12-08, later)

The fix now lets a double or an INT64 meet DECFLOAT(34): `Decimal128::set(double)` goes through 17 digits (`%.016e`) and an INT64 has 19, so neither is rounded into 34 digits; only DECFLOAT(16) rounds them. With that, gh_7257's double precision pass (a double column against a literal the engine compiles as DECFLOAT) is accepted again, so its change was dropped: `51bf6d87` keeps only the date pass change. Measured: gh_7257 passes on the fix (4 runs) and on master (3 runs); test_decfloat_ddl_indices passes on the fix and fails on master by design, as core_2833 and gh_9420 do.

Branch tip: fix/session-index-test-updates = 51bf6d87.
