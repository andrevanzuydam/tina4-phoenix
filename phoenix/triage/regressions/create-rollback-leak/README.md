# 6.0 regression: a rolled-back CREATE TABLE isn't released while a SuperServer database stays open

**Found:** 2026-12-25, in a review of the #9496 fix (not caused by it: master shows it).

**Symptom (measured, `repro.sh`, output in `repro.out`):** SuperServer, one attachment keeps the database open; `set autoddl off; create table t (id int); rollback;`, then three sweeps. The rolled-back table's RDB$PAGES rows (pointer page, index root, MRK_rollback marker) and pages stay until the database closes.

| Engine | after three sweeps | after the database closed and opened |
|---|---|---|
| 5.0 (a5-m) | no rows | no rows |
| `5a65d481da` (before the metacache merge) | no rows | no rows |
| `cbc687dbe7` (the metacache merge) | no rows | no rows |
| master `370a178c83` | `128/4`, `128/6`, `128/258` | no rows |

**Cause (read in source by the reviewer, a theory until bisected):** `DPM_scan_marker()` gets the relation with `getPerm(AUTOCREATE|NOSCAN|ERASED)`, and it returns nothing: the rolled-back create's entry is still in the cache element's list, never committed (`CacheVector.h` ~1132, `getData()`), so `getEntry()` finds none and AUTOCREATE doesn't apply. Embedded and Classic don't show it: the next process starts with an empty cache.

**Next:** bisect `cbc687dbe7..370a178c83` (1093 commits) with `repro.sh` (isql only, so the bisect engines work), then an issue with the bisected commit and a firebird-qa test.
