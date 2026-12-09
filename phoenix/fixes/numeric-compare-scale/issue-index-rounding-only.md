# Issue draft - not posted

**Title:** Index lookup on a NUMERIC(18,x) or NUMERIC(38,x) column misses rows when the value has more decimal places

---

An indexed comparison on a BIGINT- or INT128-backed numeric column can return fewer rows than the same comparison without the index, when the value searched for has more decimal places than the column. INTEGER, NUMERIC(9,1) and plain BIGINT columns gave the right counts for the same small values.

Tested on 6.0.0.2561 (`cfe5b4e429`), embedded isql:

```sql
create table c1 (v numeric(18,1)); create index c1_v on c1 (v);
create table n38 (v numeric(38,1)); create index n38_v on n38 (v);
commit;
insert into c1 values (0); insert into c1 values (1);
insert into n38 values (0); insert into n38 values (1);
commit;
set list on;
select count(*) idx_lt from c1 where v < 0.01;      -- 0, expected 1
select count(*) nat_lt from c1 where v + 0 < 0.01;  -- 1
select count(*) idx_gt from c1 where v > 0.96;      -- 0, expected 1
select count(*) n38_lt from n38 where v < 0.01;     -- 0, expected 1
select count(*) n38_gt from n38 where v > 0.96;     -- 0, expected 1
```

The plan for `idx_lt` is `PLAN ("PUBLIC"."C1" INDEX ("PUBLIC"."C1_V"))`. It looks like the search value is converted to the column's scale, with rounding, before the index range is built - a theory, I haven't traced it in the source yet.

It matters more once #567 is fixed (PR_LINK): on master a big value in the table makes the comparison overflow, which hides the miss. With NUMERIC(18,2) rows -1000000000000.00, 0 and 1000000000000.00 and an index, `v < 0.0000001` raises on master and gives 1 with the #567 fix, with the optimizer's own index plan; the natural plan gives 2. `<=`, `>=` and BETWEEN are right. Near the end of the range the same shows up on a plain BIGINT: `select count(*) from bx where v < cast(-922337203685477580.8 as numeric(18,1)) plan (bx index (bx_v))` with rows -922337203685477581, 5 and -9223372036854775808 gives 1 through the index and 2 without it.

Prepared with help from Claude (AI); I reviewed it and ran the scripts.
