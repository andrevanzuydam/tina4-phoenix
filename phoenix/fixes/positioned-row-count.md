# ROW_COUNT keeps counting across positioned UPDATEs (#6065)

**Upstream check (2026-12-06).** No upstream PR covers it and #6065 (2018) has no comments. `upstream/master` is `36fcb9c344`; this branch is cut from it.

**Problem.** Inside `for select ... as cursor c`, three `update t ... where current of c` of the same row give ROW_COUNT 1, 2, 3; one per row of a three-row loop also gives 1, 2, 3; DELETE WHERE CURRENT OF after an UPDATE gives 2.

**Cause (read in source).** `req_records_affected` is cleared when a FOR opens or fetches its cursor with update counters (a searched UPDATE or DELETE is such a FOR), and STORE clears it when it isn't the body of a FOR. A positioned MODIFY or ERASE has no FOR of its own and never clears it, so each one adds to the last.

**Fix.** MODIFY and ERASE marked `MARK_POSITIONED` clear the counters before counting their row. Searched statements and MERGE are untouched.

**Proof.** [test.py](positioned-row-count/test.py):
- the issue's three updates 1,1,1; UPDATE then DELETE 1,1; each row of a loop 1; a positioned UPDATE after a searched one 1
- unchanged: searched UPDATE 5, searched DELETE 2, INSERT 1, SELECT INTO 1; DSQL "Records affected" for UPDATE, DELETE, MERGE, UPDATE OR INSERT and RETURNING the same as master
- red 5/8 on upstream `36fcb9c344`, [green 8/8](positioned-row-count/green-2026-12-06.md)
- firebird-qa: the 688 tests with ROW_COUNT, CURRENT OF or SET COUNT fail the same tests as master apart from test_disconnect_05/06 and a gbak perf smoke test under load - all three pass when rerun alone

**Found on the way.** ROW_COUNT after a MERGE in PSQL is 1 where DSQL reports 7 - in UNREPORTED.md, same on master.

**Branch.** `fix/positioned-row-count` (`b75e1b0c07`), PR text in [PR.md](positioned-row-count/PR.md), not posted.
