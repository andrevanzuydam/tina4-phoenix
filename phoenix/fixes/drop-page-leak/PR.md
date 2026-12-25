# PR draft - NOT posted (waits for Andre)

**Title:** Fix #9496 - DROP TABLE doesn't free the table's pages
**From:** `andrevanzuydam/tina4-phoenix:fix/gh-9496` (`ab19be2703`; squashed before posting into two commits on a fresh branch: the static `MetaName` fix, then the release) **into** `FirebirdSQL/firebird:master` (`370a178c83`)

---

Since the shared metadata cache, a dropped table's pages are freed later, at a database open or a sweep, once every transaction that saw the drop has ended. The RDB$PAGES rows go then, but the pages don't. So no later table reuses them, and `gfix -v -full` reports them as orphans.

Three batches of 10 create/fill/drop cycles (the script in #9496). Each batch runs in a new attachment, with two read-only attachments in between. Database size in pages after each batch:

| | batch 1 | batch 2 | batch 3 | gfix -v -full |
|---|---|---|---|---|
| master `370a178c83` | 1843 | 3443 | 4979 | 3788 orphan pages |
| with this change | 1843 | 1843 | 1843 | clean |
| 5.0.4 | 389 | 389 | 389 | clean |

**Cause.** Two things in `dpm.epp`, and the first one hid the second:
- `DPM_scan_marker()` looks the relation up with `NOSCAN`. In a new attachment its `RelationPages` are still empty, so `DPM_delete_relation()` skips `DPM_delete_relation_pages()` and only erases the RDB$PAGES rows.
- `DPM_delete_relation()` erases the rows by `relPages->getPageSpaceId()`, read after `DPM_delete_relation_pages()` has reset `relPages`, page space id included. So when the pages are known, they're freed and the rows stay.

**Fix.** Once these pages are really released, a wrong release becomes corruption instead of a leak. So the release happens only when it's provably right, and anything uncertain leaks as before.
- **Read, then check.** `DPM_delete_relation()` reads the pages from RDB$PAGES, then checks them before releasing anything:
  - every pointer page, data page and index root page must be allocated in its page inventory page and belong to the relation, with the pointer page sequences and `ppg_eof` in order;
  - the fragment pages of big records must be orphan data pages of the relation;
  - blob pages must carry the blob's lead page and their sequence, as validation checks them.

  If the check fails, only the rows go.
- **Rows, pages, markers.** It erases and writes the page rows first, then releases, then erases the markers. A crash in between loses the pages instead of releasing them twice. The relation id stays taken until the release is done.
- **One drop handled once.** `DPM_scan_marker()` handles a drop under the relation lock (no wait) and only if that exact marker is still there. Every Classic process and every sweep worker scans the markers.
- **Only full scans release.** Pages are released only at database open and sweep, not from the scans inside TIP or generator page lookups, and not from validation.
- **Tablespaces.**
  - Pages in a user tablespace are released only under the sweep's transaction, which holds the tablespace until it ends; at database open such a marker waits.
  - If the tablespace was dropped, only the rows go.
  - If it can't be opened, or a DROP TABLESPACE of it is still pending (in this process the cached tablespace says so, another process holds its lock in EX), the marker waits for a later sweep.
- **Left as master, on purpose.** A table that still exists (a `SET TABLESPACE` marker) keeps its pages; only the marker goes.

**One more bug on the way.** `Tablespace::getName()` returned a function-static `MetaName("PRIMARY")`. A `MetaName` points into the dictionary of the database it was made in, so after that database closed, the name pointed into freed memory. In a server with more databases, the main file's tablespace object then answered to the name of a user tablespace (measured: a table of `TSA` got page space 1, and firebird-qa `functional/tablespace/test_gbak_ts_file_already_exists` failed with "missing pointer page in DPM_data_pages"). It's a separate commit: `getName()` returns the name by value.

## Testing

All on macOS arm64, embedded unless it says server. Scripts and outputs are in [drop-page-leak](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/triage/regressions/drop-page-leak).

| Case | master | with this change |
|---|---|---|
| #9496, three reattached batches (`reattach.sh`) | 1843 / 3443 / 4979 pages | 1843 / 1843 / 1843, gfix clean |
| A table with 4 pointer pages, twice (`big.sh`) | 6067 → 11827 | 6067 → 6067, clean |
| Big records and one- and two-level blobs, twice (`tails.sh`) | 6131 → 11955 | 6131 → 6131, clean |
| Sweep in a running SuperServer (`sweep.sh`) | 154 orphan pages | clean |
| 8 Classic processes opening at once, 5 rounds (`race.sh`) | - | no errors, no growth, clean |
| A failed `CREATE TABLE ... AS SELECT ... WITH DATA` (`ctas-fail.sql`) | clean | clean |
| The same, crashed between the row erase and the release (`crash-ctas.sh`, test build) | - | 162 pages leak, no other harm |
| #9496 in a tablespace, three batches with a sweep each (`ts-cycles.sh`) | 1587 / 3123 / 4659 tablespace pages | 1587 / 1587 / 1587 |
| Tablespace file missing at the next opens, then back, then a sweep (`ts-missing.sh`) | opens fine, leaks | opens fine, released at the sweep |
| A sweep during an uncommitted DROP TABLESPACE, SuperServer and Classic, rolled back and committed (`ts-drop-race.sh`, `ts-drop-race-classic.sh`) | rows erased during the drop | marker waits; released after a rollback, rows gone after a commit |
| Tables in tablespaces, with and without `DROP TABLESPACE` before the next open (`ts-drop.sh`) | clean | clean |
| Moves out and back, rolled back (`ts-move.sh`, `move-twice.sh`, `move-rollback.sh`, `move-back.sh`) | same leak | same leak, data right |

Release state written by earlier builds, then opened by this change:

| State (made with a test build) | the version before the check | with this change |
|---|---|---|
| Pages freed and reused, rows kept (`stale-v1.sh`) | attach hangs | rows erased, new table whole |
| Only the data pages freed and reused (`stale-data.sh`) | "database file appears corrupt" | new table whole |
| Only the big-record and blob tails freed and reused (`stale-tails.sh`) | "database file appears corrupt" | new table whole |

- **firebird-qa:**
  - `tests/bugs/gh_9496_test.py` (FirebirdSQL/firebird-qa#75, updated to reattach between the batches) fails on master ("grew by 1600 pages") and passes with this change and on 5.0.4, through SuperServer.
  - `functional/tablespace` gives the same single failure as master, `test_gbak_ts_file_already_exists` included.
  - The full suite through SuperServer, master `370a178c83` against this change: 84 and 82 failures, none only with this change. `core_2668` was left out of the run with this change: it hangs or fails now and then on master too (2 of 5 runs alone passed on master, 5 of 5 with this change).
- **Debug build:** every case above, plus `functional/tablespace` and `gh_9496` through a debug server. Same results, and no assertion.
- **Reviews:** fourteen rounds of independent code review. Each finding got a test that failed first, then a change.

This PR was prepared with AI help. I reviewed all changes and ran the tests. I take responsibility for this contribution and welcome constructive critique during the review process.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
