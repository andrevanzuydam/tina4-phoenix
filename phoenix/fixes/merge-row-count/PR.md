# Pull request draft - not posted

**Title:** Fix #4722 - MERGE set ROW_COUNT to 1 when number of handled records more than 1
**From:** `andrevanzuydam/tina4-phoenix:fix/merge-row-count` (`54d539c4bb`) **into** `FirebirdSQL/firebird:master`

---

Fixes #4722.

After a MERGE that inserts, `ROW_COUNT` is 1 however many rows it handled, because every inserted row starts the count again. `StoreNode::store` restarts the count unless its parent is a `ForNode`, and MERGE's insert sits under an IF inside the MERGE loop, not straight under it.

The change: `StoreNode::pass2` finds the nearest enclosing `ForNode`, and if it's the MERGE loop (`MARK_MERGE`) the insert is marked `MARK_MERGE` as well and keeps the count going. The BLR doesn't change, so stored procedures and triggers get the right count without being recompiled from source.

## Testing

17 statements, each read through `ROW_COUNT` in an EXECUTE BLOCK and through the request's record counts ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/merge-row-count)):
- the issue's MERGE (10 updated, 40 inserted), insert-only, delete + insert, conditional and multiple WHEN NOT MATCHED, RETURNING, NOT MATCHED BY SOURCE, MERGE into a view
- controls: INSERT ... SELECT into a table and a view, INSERT VALUES, UPDATE, DELETE, UPDATE OR INSERT

On master the 7 MERGEs that insert give 1; with the change all 17 pass. `ROW_COUNT` after an insert inside a PSQL `FOR SELECT` loop stays 1, as before.

firebird-qa: of the 620 tests that mention MERGE, ROW_COUNT or "Records affected", 575 run; they fail the same 10 tests on master and with this change. Full suite: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
