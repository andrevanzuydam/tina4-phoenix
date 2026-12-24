# Issue - posted 2026-12-24 as [#9496](https://github.com/FirebirdSQL/firebird/issues/9496)

**Title:** DROP TABLE doesn't free the table's pages: the database grows with every create/fill/drop cycle (regression in 6.0)

---

Since the shared metadata cache (`cbc687dbe7`, Merge branch 'metacache'), the pages of a dropped table aren't freed. The next table can't reuse them, so a database that creates, fills and drops tables keeps growing, and `gfix -v -full` reports the pages as orphans. 5.0 and 6.0 before that commit reuse them.

A table of 20,000 rows (200 bytes each) is created, filled and dropped, with a commit after each step, repeatedly. Database size in pages, orphan pages reported by `gfix -v -full` in brackets:

| Build | 1 cycle | 3 cycles | 10 cycles |
|---|---|---|---|
| 5.0.4 | 389 (0) | 389 (0) | 389 (0) |
| 6.0 at `5a65d481da`, parent of `cbc687dbe7` | 465 (0) | 465 (0) | 465 (0) |
| 6.0 at `cbc687dbe7` | 465 (2) | 796 (2) | 1843 (2) |
| master `ab8ca77377` (6.0.0.2610) | 465 (4) | 796 (308) | 1907 (1394) |

```sql
-- isql, a new database; run these lines 10 times
create table t (id int, pad varchar(200));
commit;
set term ^;
execute block as declare i int = 0; begin
  while (i < 20000) do begin insert into t values (:i, lpad('', 200, 'x')); i = i + 1; end
end^
set term ;^
commit;
drop table t;
commit;
-- then
select mon$pages from mon$database;
-- and gfix -v -full on the database
```

The script as it stands gives 389 pages and no orphans on 5.0.4, 1843 pages and 6 orphans on master. The table above comes from the same cycles with one more table created first; the number of orphans changes with that, the growth doesn't.

It's the same embedded and through a SuperServer, and still there after a reconnect. After two such drops, `RDB$PAGES` keeps rows for both dropped relation ids: the pointer page (type 4), the index root page (type 6) and a type 256 row, which becomes 257 after a reconnect. I read that `DPM_scan_marker()` should free those pages once the oldest active transaction is past the marker. I haven't traced why it doesn't. A table created afterwards gets a new id and sees none of the old rows, so it's space and not data.

A firebird-qa test, green on 5.0.4 and red on master, is on my fork: [fix/drop-table-page-leak-test](https://github.com/andrevanzuydam/firebird-qa/tree/fix/drop-table-page-leak-test). I'll name it after this issue.

Prepared with help from Claude (AI); I reviewed it and ran the tests.
