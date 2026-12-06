# ROW_COUNT after MERGE in PSQL counts only the last inserted row - SUPERSEDED, duplicate of #4722

**Superseded.** This is #4722, fixed the day before on `fix/merge-row-count` ([record](merge-row-count.md)). That fix keeps the BLR unchanged (StoreNode::pass2 picks up MARK_MERGE from the enclosing FOR), so procedures already stored in a database get it too; this one writes a new marker and needs them recompiled. Keep the other one. This branch and test stay only as a second confirmation; nothing here goes upstream.

**Upstream check (2026-12-06).** No issue or PR covers it. Found while fixing #6065. Missed: #4722 is this bug. Branch cut from `36fcb9c344`.

**Problem.** In an EXECUTE BLOCK, a MERGE that updates 5 rows and inserts 2 leaves ROW_COUNT at 1. An insert-only MERGE of 2 rows also gives 1. The same MERGE from isql reports "Records affected: 7".

**Cause (read in source).** `StoreNode` clears `req_records_affected` unless its parent is a `ForNode`. MERGE's INSERT sits under the NOT MATCHED condition, so every insert cleared the counter and counted itself. MERGE's UPDATE and DELETE are marked MARK_MERGE; its INSERT never was.

**Fix.** `MergeNode::genBlr` writes MARK_MERGE on the INSERT (`StoreNode::parse` already reads marks), and `StoreNode` skips the clear when MARK_MERGE is set. The FOR clears the counters once when it opens.

**Proof.** [test.py](merge-row-count-psql/test.py):
- update + insert, insert only, both into a view, delete + update, nothing matched
- unchanged: plain INSERT, INSERT ... SELECT, the DSQL MERGE count
- [red 5/9](merge-row-count-psql/red-2026-12-06.md) on master `9ee1900666`, [green 9/9](merge-row-count-psql/green-2026-12-06.md)
- firebird-qa: the 79 tests with MERGE or ROW_COUNT fail the same 4 as master

**Branch.** `fix/merge-row-count-psql` (`596e86e735`), PR text in [PR.md](merge-row-count-psql/PR.md), not posted. Needs the issue number once the issue is up.
