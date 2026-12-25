# PR draft - NOT posted (waits for Andre)

**Title:** Fix #9496 - DROP TABLE doesn't free the table's pages
**From:** `andrevanzuydam/tina4-phoenix:fix/gh-9496` (`e1441c52bf`, one commit) **into** `FirebirdSQL/firebird:master` (`370a178c83`)

---

Since the shared metadata cache, a dropped table's pages are meant to be freed later, at a database open once every transaction that saw the drop has ended. The RDB$PAGES rows go then, but the pages don't. So no later table reuses them, and `gfix -v -full` reports them as orphans.

Three batches of 10 create/fill/drop cycles (the script in #9496). Each batch runs in a new attachment, with two read-only attachments in between. Database size in pages after each batch:

| | batch 1 | batch 2 | batch 3 | gfix -v -full |
|---|---|---|---|---|
| master `370a178c83` | 1843 | 3443 | 4979 | 3788 orphan pages |
| with this change | 1843 | 1843 | 1843 | clean |
| 5.0.4 | 389 | 389 | 389 | clean |

**Cause.** Two things in `dpm.epp`, and the first one hid the second:
- `DPM_scan_marker()` looks the relation up with `NOSCAN`. In a new attachment its `RelationPages` are still empty, so `DPM_delete_relation()` skips `DPM_delete_relation_pages()` and only erases the RDB$PAGES rows.
- `DPM_delete_relation()` erases the rows by `relPages->getPageSpaceId()`, read after `DPM_delete_relation_pages()` has reset `relPages`, page space id included. So when the pages are known, they're freed but the rows stay.

**Fix.**
- `DPM_scan_marker()` reads the pointer and index root pages from RDB$PAGES before deleting. It calls `DPM_scan_pages()` with a new `scanMarkers = false` argument, so the markers aren't handled a second time.
- `DPM_delete_relation()` takes the page space id before the pages are freed.

Both are needed. With only the first change, the rows stay, and the next database open frees the same pages again. By then they belong to another table, and the attach fails with a corrupt pointer page.

## Testing

- **#9496 measurement:** the table above ([script](https://github.com/andrevanzuydam/tina4-phoenix/blob/phoenix/phoenix/triage/regressions/drop-page-leak/reattach.sh)), embedded, macOS arm64.
- **A `CREATE TABLE ... AS SELECT ... WITH DATA` that fails while filling** ([script](https://github.com/andrevanzuydam/tina4-phoenix/blob/phoenix/phoenix/triage/regressions/drop-page-leak/ctas-fail.sql)). This is the other caller that deletes known pages. With this change its RDB$PAGES rows go at once, where master keeps them until the transaction ends. gfix is clean on both.
- **firebird-qa:** `tests/bugs/gh_9496_test.py` (FirebirdSQL/firebird-qa#75, updated to reattach between the batches) fails on master ("grew by 1600 pages") and passes with this change and on 5.0.4. The full suite, master against this change, both through SuperServer: RESULTS.

This PR was prepared with AI help. I reviewed all changes and ran the tests. I take responsibility for this contribution and welcome constructive critique during the review process.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
