# 6.0 regression: DROP TABLE doesn't free the table's pages

**Found:** 2026-12-24, while bisecting issue 1449 (DROP TABLE of a table in use). Posted 2026-12-24 as [FirebirdSQL/firebird#9496](https://github.com/FirebirdSQL/firebird/issues/9496) (text in [ISSUE.md](ISSUE.md)). firebird-qa test `tests/bugs/gh_9496_test.py` on our fork, branch `fix/drop-table-page-leak-test` (`01e94e0f`): passes on a5-m, fails on a6-m (grew by 1442 pages); qa PR [firebird-qa#75](https://github.com/FirebirdSQL/firebird-qa/pull/75).

**Symptom (measured):** create a table, fill it with 20,000 rows of 200 bytes, drop it, commit; repeat. Database size in pages afterwards, `gfix -v -full` orphan pages in brackets ([orphan-scale.out](orphan-scale.out)):

| Build | 1 cycle | 3 cycles | 10 cycles |
|---|---|---|---|
| 5.0.4 (`a5-m`, 5.0.5.2064) | 389 (0) | 389 (0) | 389 (0) |
| 6.0 at `5a65d481da` (parent of the merge) | 465 (0) | 465 (0) | 465 (0) |
| 6.0 at `cbc687dbe7` (Merge branch 'metacache', 2026-02-21) | 465 (2) | 796 (2) | 1843 (2) |
| master `ab8ca77377` (6.0.0.2610) | 465 (4) | 796 (308) | 1907 (1394) |

The table's runs create one other table first. The issue's own script ([issue-run.sql](issue-run.sql), [issue-run.out](issue-run.out)) gives 389 pages and 0 orphans on 5.0.4, 1843 and 6 on master: the orphan count varies, the growth doesn't. Embedded and through a SuperServer, and still there 10 seconds later and after a reconnect.

**Cause (bisected, measured):** `cbc687dbe7`, both builds in `phoenix-slots/bis-drop` (script `phoenix-slots/bisect-drop.sh`), engines `phoenix-engines/drop-5a65d481da` and `drop-cbc687dbe7`. The merge's engine has the new cache (385 `CacheElement` symbols), the parent none.

**Where (read in source, master):** DROP no longer frees pages in `dfw.epp`; `DPM_mark_relation()` writes a marker into `RDB$PAGES`, and `DPM_scan_marker()` (dpm.epp ~2384) frees them later through `DPM_delete_relation()` once `dbb_oldest_active` has passed the marker's transaction.

**What's left behind (measured, [orphan-cause.sql](orphan-cause.sql)):** after two drops, `RDB$PAGES` still holds rows for both dropped relation ids: the pointer page (type 4), the index root (type 6) and a marker (type 256, 257 after a reconnect). **Theory:** the marker is never acted on, or is acted on without freeing the pages; not traced further.

**Not affected (measured, [orphan-reuse.sql](orphan-reuse.sql)):** a table created after the drop gets a new id, sees no old rows, and its INSERT/SELECT work. No data comes back; it's space only. gfix's validation "fixes" the orphan pages (frees them).

**firebird-qa:** `tests/functional/metacache/drop_table_page_leak_test.py` on our fork, branch `fix/drop-table-page-leak-test` (`118a32c2`): passes on 5.0 (grows 24 pages, the limit is 150), fails on master (grows 1442). The two bisect engines can't run firebird-qa here: their `libfbclient` loads `@rpath/lib/libtommath.dylib`, which the driver can't resolve, and the load commands have no room for an extra rpath. Both sides measured with isql instead.

**Fix:** branch `fix/gh-9496` (slot `phoenix-slots/bis-drop`), PR draft in [phoenix/fixes/drop-page-leak/PR.md](../../../fixes/drop-page-leak/PR.md). Dropped tables (main file and tablespaces) and, since `6f524f3fa2`, the old copy a moved table leaves behind. Check runs per version in `v*-checks.out`.

**Moved tables (measured, `move-release.sh`, `move-bounce.sh`, `stale-move-back.sh`):** `ALTER TABLE SET TABLESPACE` leaves the old copy under the same markers as a drop. Master never frees it: the presence check in `TipCache::traState()` reads "the table still exists" as "the move was rolled back" and erases the marker. A move back before the release mixes two copies' pointer rows in one page space; RDB$PAGES can't tell them apart, so the fix records the old copy in one new row type (MRK_old_copy, 259) gated by a new marker (MRK_copy_drop, 260). Why and how: [NOTES.md](../../../NOTES.md), 2026-12-25 (evening).
