# PR draft - NOT posted (waits for Andre)

**Title:** Fix #9496 - DROP TABLE doesn't free the table's pages
**From:** `andrevanzuydam/tina4-phoenix:fix/gh-9496` (`e8a63aab41`, four commits; squashed to one commit on a fresh branch before posting) **into** `FirebirdSQL/firebird:master` (`370a178c83`)

---

Since the shared metadata cache, a dropped table's pages are freed later, at a database open, once every transaction that saw the drop has ended. The RDB$PAGES rows go then, but the pages don't. So no later table reuses them, and `gfix -v -full` reports them as orphans.

Three batches of 10 create/fill/drop cycles (the script in #9496). Each batch runs in a new attachment, with two read-only attachments in between. Database size in pages after each batch:

| | batch 1 | batch 2 | batch 3 | gfix -v -full |
|---|---|---|---|---|
| master `370a178c83` | 1843 | 3443 | 4979 | 3788 orphan pages |
| with this change | 1843 | 1843 | 1843 | clean |
| 5.0.4 | 389 | 389 | 389 | clean |

**Cause.** Two things in `dpm.epp`, and the first one hid the second:
- `DPM_scan_marker()` looks the relation up with `NOSCAN`. In a new attachment its `RelationPages` are still empty, so `DPM_delete_relation()` skips `DPM_delete_relation_pages()` and only erases the RDB$PAGES rows.
- `DPM_delete_relation()` erases the rows by `relPages->getPageSpaceId()`, read after `DPM_delete_relation_pages()` has reset `relPages`, page space id included. So when the pages are known, they're freed and the rows stay.

**Fix.**
- `DPM_scan_marker()` reads the pointer and index root pages from RDB$PAGES before deleting. It calls `DPM_scan_pages()` with a new `scanMarkers = false` argument, so the markers aren't handled again.
- `DPM_delete_relation()` takes the page space id first.

Both are needed. With only the first one, the rows stay. The next database open then frees the same pages again, by which time they belong to another table, and the attach fails on a corrupt pointer page (measured).

Freeing pages at this point is new, so the marker path now has to free them only once:
- **Under the relation lock.** Every Classic process and every sweep worker scans the markers. So the pages are freed under the relation lock (no wait), and only if the exact marker that qualified is still in RDB$PAGES. A table that reused the relation id since then isn't touched.
- **Rows first.** `DPM_delete_relation()` erases and writes the RDB$PAGES rows before releasing the pages. A crash in between loses the pages instead of freeing them twice.
- **Tablespaces are left alone.** For a table in a user tablespace, only the rows are erased, as master does today. The tablespace may have been dropped with its pages since. Telling a dropped one from a live one meant reading RDB$TABLESPACES during this scan, at database open. Two ways of doing that (`MET_tablespace()` and a plain `FOR` on RDB$TABLESPACES) both left the next table, in another tablespace, without its pointer page. firebird-qa's `functional/tablespace/test_gbak_ts_file_already_exists` then fails with "missing pointer page in DPM_data_pages" (measured, every run). I don't know why yet, so the leak stays for tables in tablespaces.

The race is read in code, not reproduced: 5 rounds of 8 Classic processes opening the database at once found nothing, with or without the lock.

Databases written by current 6.0 snapshots can hold RDB$PAGES rows of tables whose pages were already freed. These come from the second bug, in a SuperServer that knew the pages. This change would free those pages a second time. That only affects unreleased 6.0 databases, and I haven't measured it.

## Testing

All embedded on macOS arm64 unless stated. Scripts are in [drop-page-leak](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/triage/regressions/drop-page-leak).
- **#9496:** the table above (`reattach.sh`).
- **One dropped table, three attachments:** the rows go at the second open, gfix is clean.
- **A `CREATE TABLE ... AS SELECT ... WITH DATA` that fails while filling** (`ctas-fail.sql`), the other caller that deletes known pages: its RDB$PAGES rows go at once, gfix is clean.
- **A table in a tablespace, dropped, with and without `DROP TABLESPACE` before the next open** (`ts-drop.sh`): opens and gfix are clean, as on master.
- **firebird-qa `functional/tablespace`:** the same single failure as master (`test_move_rollback`).
- **8 Classic processes opening the database at once**, 5 rounds (`race.sh`): no errors, no growth, gfix clean.
- **firebird-qa:** `tests/bugs/gh_9496_test.py` (FirebirdSQL/firebird-qa#75, updated to reattach between the batches) fails on master ("grew by 1600 pages") and passes with this change and on 5.0.4, through SuperServer. The full suite through SuperServer, master `370a178c83` against this change: 84 and 83 failures of 3233, none only with this change. The one only on master, `core_5637`, passes alone on both.
- **Debug build:** every case above, plus firebird-qa `functional/tablespace` and `gh_9496` through a debug server. Same results, and no assertion.

## Open points, from code review, not reproduced

- **Databases written by current 6.0 snapshots.** These can hold RDB$PAGES rows, markers included, for tables whose pages the old `DPM_delete_relation()` already freed (the second bug). This change frees those pages again. It affects unreleased databases only.
- **A moved table.** If a table is moved into a tablespace and back to the main file before the first drop marker qualifies, the old and new rows for the main file could mix. A table moved and moved back, then two reattaches and a new table filled, kept all its rows on master and with this change, and both leave the same 154 orphan pages ([script](https://github.com/andrevanzuydam/tina4-phoenix/blob/phoenix/phoenix/triage/regressions/drop-page-leak/ts-move.sh)).
- **A stale or short pointer page list** in a Classic process's cache. The rescan in `get_pointer_page()` runs after the rows are erased.

This PR was prepared with AI help. I reviewed all changes and ran the tests. I take responsibility for this contribution and welcome constructive critique during the review process.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
