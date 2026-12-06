# Problems found along the way, not reported upstream

Each one is noted against the fix where it turned up, so it can be raised with that PR. Nothing here is posted.

| Found while | Problem | Evidence | With which PR |
|---|---|---|---|
| #5509 `fix/bin-shift-width` | BIN_SHL_ROT and BIN_SHR_ROT are in the function table (`SysFunction.cpp`) but not in the parser: SQL gets "Function unknown". Their code takes the count modulo `sizeof(SINT64)` = 8, not 64, so they would rotate wrong if anyone exposed them. | measured: `select bin_shl_rot(1, 1)` - Function unknown; read in source: `rotshift = shift % sizeof(SINT64)` | #5509 - one line in the PR; dead code or a missing feature is for the maintainers to say |
| #5646 `fix/cursor-subquery-field` | A recursive CTE inside a cursor field's subquery, read twice, still fails with "context already in use": a recursive union shares one context number across several contexts and `UnionSourceNode::genBlr` clears `CTX_recursive` on its first generation. | measured: test case `recursive-cte-subquery` | #5646 - stated as not covered |
| #2667 `fix/derived-volatile-column` | Inside a UNION (or a derived table DSQL wraps in one), a WHERE on a column made of GEN_ID, RAND or GEN_UUID is copied into the branch with the expression, so the row is tested on one evaluation and returns another: `where f > 0` calls GEN_ID twice per row. | measured on upstream `36fcb9c344`: `select f, f, gen_id(g, 0) from (select gen_id(g, 1) f, (select 1 from rdb$database) s from rdb$database) where f > 0` gives 3, 3, 3 after one row | #2667 - fixed in the same branch (`genDeliverUnmapped` skips non-deterministic values) |
| #2667 `fix/derived-volatile-column` | A view's column made of GEN_ID changes at each reference, as derived tables did: `create view v as select gen_id(g, 1) f from rdb$database; select f, f from v` gives 4, 3. Views are expanded by the engine, so the DSQL wrap doesn't reach them. | measured on upstream and on the fix | #2667 - stated as not covered |
| #2667 `fix/derived-volatile-column` | Stored functions and UDFs that aren't DETERMINISTIC in a derived table's select list are still called once per reference. | read in source; not wrapped on purpose (join ordering) | #2667 - stated as not covered |
| #2752 (fixed on master) | The COMMIT that fails after `alter trigger v1_bu inactive` reports "attempted update of read-only column <unknown>" - the column name is lost. | measured on master `9ee1900666` | #2752 close-out |
| #4388 `fix/ci-ai-expansion-compare` | Under a UTF-8 locale (LC_ALL=en_US.UTF-8) isql silently drops a CP1252 byte it reads from a script or pipe together with the next few characters - `_win1252 'Ü' collate x` arrives as `_win1252 '\nlate x` and fails with "Expected end of statement". Under LC_ALL=C the bytes pass through. No warning that the input isn't in the locale's encoding. | measured on master `9ee1900666`, macOS | **Reported** as [#5682](https://github.com/FirebirdSQL/firebird/issues/5682) (2016); AlexPeshkoff treats skipping as editline's behaviour, set the locale to match. Not a fix candidate. |
| #5717 testing | **Dropping a column erases every CHECK constraint of its table** - `alter table t drop foo` also removes CHECKs on other columns, silently; bad rows are then accepted. 6.0 only (system trigger reimplemented in C++, 9926ab88b4). | measured on master `9ee1900666` and upstream `36fcb9c344` | **Fixed** on `fix/drop-column-check-cleanup`; needs an issue first (ISSUE.md drafted) |
| #6065 `fix/positioned-row-count` | ROW_COUNT after a MERGE in PSQL is 1 (5 rows updated, 2 inserted), while the same MERGE through DSQL reports "Records affected: 7". The INSERT branch sits under a condition, not under the FOR, so STORE resets the counter. | measured on master and upstream | **fixed** on `fix/merge-row-count-psql` (596e86e735): MERGE now marks its INSERT and the INSERT leaves the counter to the FOR. Test `phoenix/fixes/merge-row-count-psql/test.py`, master 5/9, fix 9/9. Draft issue below, for Andre to post; then the PR |


## Draft issue: ROW_COUNT after MERGE in PSQL counts only the last inserted row

Inside PSQL, ROW_COUNT after a MERGE that updates 5 rows and inserts 2 returns 1. The same MERGE run as a statement reports 7 rows affected. Every INSERT the MERGE does clears the row counter before counting itself, so only the last row is left.

```sql
create table t (id int, v int);
create table s (id int, v int);
insert into t select row_number() over (), 0 from rdb$types rows 5;
insert into s select row_number() over (), 1 from rdb$types rows 7;
set term ^;
execute block returns (r bigint) as begin
  merge into t using s on t.id = s.id
    when matched then update set v = 7
    when not matched then insert values (s.id, s.v);
  r = row_count;
  suspend;
end^
```

Expected 7, got 1 (master 9ee1900666). A MERGE with only a NOT MATCHED branch gives 1 instead of the inserted count. A fix is on andrevanzuydam/tina4-phoenix branch `fix/merge-row-count-psql`.

AI (Claude) helped find and fix this; Andre van Zuydam reviewed it.
