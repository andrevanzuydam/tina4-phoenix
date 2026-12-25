# Issue draft - NOT posted (waits for Andre)

**Title:** Debug build: failed CREATE GLOBAL TEMPORARY TABLE ... AS SELECT ... ON COMMIT PRESERVE ROWS aborts on an assert meant for local temporary tables (6.0)

---

In a debug build, a `CREATE GLOBAL TEMPORARY TABLE ... AS SELECT ... WITH DATA ON COMMIT PRESERVE ROWS` whose select fails aborts the engine on `fb_assert(!(relation->rel_flags & REL_ltt_created))` in `DPM_delete_relation()`. The assert tests a DSQL flag against the engine's relation flags.

**Reproduce** (debug build of master `370a178c83` plus our fix branch, which doesn't touch this line; embedded, macOS arm64; script `repro.sh` next to this file):

```sql
create global temporary table g as select 1/0 as x from rdb$database with data on commit preserve rows;
```

```
Assertion (!(relation->rel_flags & REL_ltt_created)) failure: .../jrd/dpm.cpp 2193
```

isql exits with code 134 (abort). Expected: a division by zero error, and the engine carries on.

**Where (read in source):** `REL_ltt_created` is a `dsql_rel` flag, 32 (`dsql.h:173`). `RelationPermanent::rel_flags` uses 0x20 for `REL_temp_conn` (`Relation.h:1067`), the flag of every GTT ON COMMIT PRESERVE ROWS. The assert came with #1095 (LOCAL TEMPORARY TABLE, `27ae3dfc2f`); the failed CTAS reaches `DPM_delete_relation()` from the catch block in `DdlNodes.epp` (~10074). Release builds aren't affected.

Prepared with help from Claude (AI); I reviewed it.
