# PR - posted 2026-12-26 as FirebirdSQL/firebird#9510

**Title:** Fix #9496 - DROP TABLE doesn't free the table's pages
**From:** `andrevanzuydam/tina4-phoenix:fix/gh-9496-pr` (`becfa06a3e`, three commits: the static `MetaName` fix `ab5ca8ff78`, the release of dropped tables `e1c26944c9`, the release of moved tables' old copies `becfa06a3e`; the same tree as the tested `fix/gh-9496` at `2e043a6ebf`) **into** `FirebirdSQL/firebird:master` (`370a178c83`)

---

Since the shared metadata cache, a dropped table's pages are never freed: the RDB$PAGES rows go at the next database open or sweep, but the pages stay, no later table reuses them, and `gfix -v -full` reports them as orphans. `ALTER TABLE ... SET TABLESPACE` leaks the same way: the table's old copy is never freed. This PR frees both. For the moved table it needs two new RDB$PAGES row types. That's an on-disk change, so it's spelled out below.

Three batches of 10 create/fill/drop cycles (the script in #9496). Each batch runs in a new attachment, with two read-only attachments in between. Database size in pages after each batch:

| | batch 1 | batch 2 | batch 3 | gfix -v -full |
|---|---|---|---|---|
| master `370a178c83` | 1843 | 3443 | 4979 | 3788 orphan pages |
| with this change | 1843 | 1843 | 1843 | clean |
| 5.0.4 | 389 | 389 | 389 | clean |

## Dropped tables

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
- **Only release scans decide.** Markers are decided and pages released only by the full scans at database open and at sweep. The scans inside other work (page fetches, TIP and generator lookups, transaction start) and validation leave the markers alone.
- **Two locks, both without waiting.** EX on a key of the relation's lock that only marker scans use, so two Classic processes or sweep workers never decide the same markers. SW on the relation lock itself, which a move's PR or PW excludes and writers, holding SW, don't. A busy table still gets its markers decided. A temporary table's lock is built for the table, not for an attachment's instance, which a dropped one no longer has.
- **Tablespaces.**
  - Pages in a user tablespace are released only under the sweep's transaction, which holds the tablespace until it ends; at database open such a marker waits.
  - If the tablespace was dropped, only the rows go.
  - If it can't be opened, or a DROP TABLESPACE of it is still pending (in this process the cached tablespace says so, another process holds its lock in EX), the marker waits for a later sweep.

## Moved tables

**Cause.** `SET TABLESPACE` (`DPM_copy_data()`) leaves the old copy behind under the same markers as DROP TABLE: MRK_commit on the old page space, MRK_rollback on the new one. `TipCache::traState()` checks a committed marker against "does the object still exist?", to catch a dead transaction that's reported as committed. A moved table still exists, so every move's MRK_commit is taken as rolled back and erased, and the old copy stays for good.

A second problem shows up once the old copy can be freed. A table moved back into a page space before its old copy there is released leaves the pointer and root rows of two copies in one page space. RDB$PAGES has no column that says which copy a row belongs to, and `DPM_scan_pages()` keeps whichever row it reads last. On master, three moves out and back left pointer rows of three copies in the main file and 761 orphan pages. No other system table could hold this: RDB$RELATIONS only says where the table lives now, and RDB$TABLESPACES knows nothing about tables.

**Fix.**
- **The presence check asks the right question.** For a marker of a committed transaction, it asks whether RDB$RELATIONS puts the table in the marker's page space, not only whether the table exists. The rows are read in a read committed transaction of its own, because the system transaction would also see an ALTER or DROP that may still roll back. Without an answer the marker waits.
- **Two new RDB$PAGES row types:**
  - `MRK_old_copy` (259) is an earlier copy of a moved table. RDB$PAGE_SEQUENCE holds its index root page, and RDB$PAGE_NUMBER its first pointer page. The pointer pages are chained by `ppg_next`, so those two numbers find all of it.
  - `MRK_copy_drop` (260) frees the old copies of its page space once the oldest active transaction has passed its number.
- **A move retires a leftover copy first.** Before writing its own rows into a page space, a move turns the markers there into `MRK_copy_drop` and replaces a leftover copy's pointer and root rows with one `MRK_old_copy` row. So the pointer and root rows of a page space always belong to one copy. MRK_commit, MRK_drop and MRK_rollback release those rows, and `MRK_copy_drop` releases only old copies.
- **A page space is released once all of the table's markers there qualify.** The markers are checked again under the relation lock. An old copy is freed only if none of its pages is among the live table's pages in that page space: validation frees an unreleased copy as orphan pages, and the table may have taken them since.
- **One refusal.** `SET TABLESPACE` refuses to move a table that existed before the transaction back into the page space the same transaction moved it out of, with a new error, `isc_dyn_ts_move_back`. The committed copy is still there, and no rollback, undone or dead, could sort out two copies in one page space; other Classic processes still read the committed copy from their own cache. A table created in the same transaction has no committed copy, so it can go back (firebird-qa `test_create_table_ts_alter_table_drop_ts` does that with autoddl off). Moving on to another tablespace works as before, and so does the move back after a commit.

**On-disk change.** RDB$TABLESPACE_ID is new in ODS 14, which isn't released yet, so RDB$PAGES is still changing in this cycle. An engine without this change can't open a database that holds the new rows. Measured with master: the attach fails, and the engine then hangs while shutting the database down (`unwindAttach` -> `JRD_shutdown_database` -> `CCH_flush`). Only Firebird 6 snapshots meet such databases.

## Found on the way

`Tablespace::getName()` returned a function-static `MetaName("PRIMARY")`. A `MetaName` points into the dictionary of the database it was made in, so after that database closed, the name pointed into freed memory. In a server with more databases, the main file's tablespace object then answered to the name of a user tablespace (measured: a table of `TSA` got page space 1, and firebird-qa `functional/tablespace/test_gbak_ts_file_already_exists` failed with "missing pointer page in DPM_data_pages"). It's a separate commit: `getName()` returns the name by value.

Three more, all on master and not in this PR (issues drafted):
- `gfix -v -full` on a database with a tablespace frees the tablespace's page inventory page as an orphan; the tablespace is corrupt from the next allocation.
- A rolled-back CREATE TABLE isn't released while a SuperServer database stays open (5.0 and the metacache merge release it at once).
- In debug builds, a failed `CREATE GLOBAL TEMPORARY TABLE ... AS SELECT ... ON COMMIT PRESERVE ROWS` aborts on `fb_assert(!(relation->rel_flags & REL_ltt_created))`, a DSQL flag tested against the engine's relation flags.

## Testing

All on macOS arm64, embedded unless it says server. Scripts and outputs are in [drop-page-leak](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/triage/regressions/drop-page-leak); the last check run is in `v31-checks.out`, the debug build's in `debug-build-v31.out`.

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
| A table moved out with two sweeps, then back with two more (`move-release.sh`) | old rows stay, 148 orphan pages | only the live copy's rows, gfix clean |
| Moved out and back three times under an older transaction, the last move rolled back (`move-bounce.sh`, server) | pointer rows of three copies, 761 orphan pages, the next table grows the file | every old copy freed, the next table fits, no growth |
| A move rolled back, a second move uncommitted while a sweep runs, then rolled back (`move-retry-race.sh`, server) | 20000 rows, leaks | 20000 rows, aborted copies freed, clean |
| Two moves in one transaction, rolled back, and killed before it ends (`move-same-tra.sh`, `move-same-tra-crash.sh`, `move-same-tra-ss.sh`) | data right, leaks | the move back is refused; data right, clean |
| A table created, moved out and back in one transaction, then committed, rolled back, or killed (`move-created-tra.sh`) | commit leaks 154 pages and keeps two copies' rows | clean in all three |
| Moves rolled back, moves back under a held transaction (`ts-move.sh`, `move-twice.sh`, `move-rollback.sh`, `move-back.sh`) | data right, leaks | data right, copies freed |
| An old-copy row naming the live table's own pages (`plant-old-copy.sh`, test build) | - | nothing freed; without the cross-check the table is corrupt |
| A moved table with a writer's insert open during three sweeps (`busy-writer.sh`, server) | old copy stays | old copy released, the writer unaffected |
| Global temporary tables created and dropped in a loop during sweeps, as firebird-qa `core_2879` (`gtt-sweep-race.sh`, server) | 8 of 8 sweeps | 8 of 8 sweeps, server up |
| 240 Classic connections opening the database while a NO WAIT writer inserts (`conn-storm.sh`) | - | no lock conflict |

Release state written by earlier builds or by master, then opened by this change:

| State | the version before | with this change |
|---|---|---|
| Pages freed and reused, rows kept (`stale-v1.sh`, test build) | attach hangs | rows erased, new table whole |
| Only the data pages freed and reused (`stale-data.sh`, test build) | "database file appears corrupt" | new table whole |
| Only the big-record and blob tails freed and reused (`stale-tails.sh`, test build) | "database file appears corrupt" | new table whole |
| Master freed a moved table's old pages and kept the rows; the table moves back (`stale-move-back.sh`, `stale-move-self.sh`) | - | the rows go, no page of another table or of the new copy is freed |

- **firebird-qa:**
  - `tests/bugs/gh_9496_test.py` (FirebirdSQL/firebird-qa#75, updated to reattach between the batches) fails on master ("grew by 1600 pages") and passes with this change and on 5.0.4, through SuperServer.
  - `tests/bugs/gh_9496_move_test.py` (new, in the same qa PR) moves a table of 20000 rows into a tablespace, opens the database twice, then fills a new table of the same size in the main file: on master the main file grows by 161 pages, with this change it doesn't grow.
  - The full suite through SuperServer, master `370a178c83` against this change: 84 and 83 failures, none only with this change (`core_5637` fails only on master). `core_2668` was left out of the run with this change: it hangs or fails now and then on master too (2 of 5 runs alone passed on master, 5 of 5 with this change).
- **Debug build:** every case above through a debug build: the same results, and no assertion.
- **Reviews:** fourteen rounds on the release of dropped tables, five on the moved tables and the locks; the last one found no defects. Each finding got a test that failed first, then a change.

This PR was prepared with AI help. I reviewed all changes and ran the tests. I take responsibility for this contribution and welcome constructive critique during the review process.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
