# ROW_COUNT after MERGE counts only the last insert (#4722)

**Upstream check (2026-12-05).** No upstream PR mentions #4722, MERGE's row count or ROW_COUNT. The issue has no comments beyond the original report. `upstream/master` has moved to `36fcb9c344` (named parameters, #9315); this branch is cut from it.

**Problem.** After a MERGE that inserts, PSQL's `ROW_COUNT` is 1 however many rows it handled. The report's MERGE updates 10 rows and inserts 40, and ROW_COUNT says 1. The request's own record counts, which isql's "Records affected" adds up, are right (50) - only ROW_COUNT is wrong. A MERGE that only updates or deletes is right too. ([red](merge-row-count/red-2026-12-05.md): 7 of 17 fail, every MERGE with a WHEN NOT MATCHED insert.)

**Cause (read in source).** `StoreNode::store` restarts the count (`req_records_affected.clear()`) unless its parent is a `ForNode`. That keeps `INSERT ... SELECT` counting, because there the insert sits straight under the FOR. MERGE's insert sits under an IF (or a compound) inside the MERGE's FOR loop, so each inserted row restarts the count and ROW_COUNT ends at 1. Updates and deletes never restart it.

**Fix.** `StoreNode::pass2` walks up to the nearest enclosing `ForNode`; if that loop is a MERGE (`MARK_MERGE`, which DSQL already writes on MERGE's `blr_for`), the insert takes `MARK_MERGE` too, and `store()` doesn't restart the count. Nothing changes in the BLR, so procedures and triggers already stored in a database pick it up as soon as they're compiled again by the engine - no recompile of the source needed.

**Proof.** [test.py](merge-row-count/test.py), each statement both in an EXECUTE BLOCK (ROW_COUNT) and as a plain statement (the request's insert + update + delete counts):
- the report's MERGE, insert-only, delete + insert, conditional insert, two WHEN NOT MATCHED branches, RETURNING, WHEN NOT MATCHED BY SOURCE, and MERGE into a view
- controls: INSERT ... SELECT (into a table and a view), INSERT VALUES, UPDATE, DELETE, UPDATE OR INSERT
- red 10/17 on master, [green 17/17](merge-row-count/green-2026-12-05.md)
- measured too: `ROW_COUNT` inside PSQL `FOR SELECT ... DO INSERT` loops (single insert, BEGIN...END with one and two inserts) is 1 per insert on master and with the fix, unchanged.

**Side note, not ours to fix here.** The Python driver's `affected_rows` picks one count by statement type, and MERGE reports itself as an INSERT, so it shows 40 for the report's MERGE and 0 for an update-only one. The engine's counts are right; the driver could add them up as isql does. That belongs to the driver's fork if we take it on.

**Branch.** `fix/merge-row-count` (`54d539c4bb`), PR text in [PR.md](merge-row-count/PR.md), not posted.
