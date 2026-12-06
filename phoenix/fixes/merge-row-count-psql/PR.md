# SUPERSEDED - do not post. Duplicate of #4722, fixed on `fix/merge-row-count`; see ../merge-row-count/PR.md

# Pull request draft - not posted

**Title:** Fix #NNNN - ROW_COUNT after MERGE in PSQL counts only the last inserted row
**From:** `andrevanzuydam/tina4-phoenix:fix/merge-row-count-psql` (`596e86e735`) **into** `FirebirdSQL/firebird:master`

---

Fixes #NNNN.

Inside PSQL, ROW_COUNT after a MERGE that updates 5 rows and inserts 2 is 1; the same MERGE as a statement reports 7. MERGE's UPDATE and DELETE carry MARK_MERGE, its INSERT doesn't, so `StoreNode` - not the direct body of a FOR - clears the counters before counting each row.

The change: MERGE writes `blr_marks` with MARK_MERGE on its INSERT (the parser already accepts marks on `blr_store`), and `StoreNode` doesn't clear the counters when MARK_MERGE is set. The MERGE's FOR clears them once when it opens.

## Testing

9 checks ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/merge-row-count-psql)): update + insert, insert only, both into a view, delete + update, nothing matched; plain INSERT, INSERT ... SELECT and the DSQL MERGE count unchanged. On master 4 fail; with the change all 9 pass.

firebird-qa: the 79 tests with MERGE or ROW_COUNT fail the same 4 tests on master and with this change. Full suite: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
