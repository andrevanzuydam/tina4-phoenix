# Issue draft - not posted

**Title:** Index lookup with < or > misses rows when the search value has more decimal places than the column

An indexed `<` or `>` can return fewer rows than the same query without the index, when the value searched for has more decimal places than the column - the key is built from the rounded value, and the strict bound skips it. I've tested it on 6.0.0.2561 (master `52d10d4ff8`) and on 5.0.4, and it is still an issue on both.

```sql
create table c1 (v numeric(18,1)); create index c1_v on c1 (v); commit;
insert into c1 values (0); insert into c1 values (1); commit;
select count(*) from c1 where v < 0.01;      -- 0 through the index, should be 1
select count(*) from c1 where v > 0.96;      -- 0 through the index, should be 1
select count(*) from c1 where v + 0 < 0.01;  -- 1 (natural plan)
```

The plan for the first two is `PLAN ("PUBLIC"."C1" INDEX ("PUBLIC"."C1_V"))`. The same happens with:

- NUMERIC(38,x) columns, ascending and descending indexes, compound keys, expression and partial indexes, joins, and a DELETE with such a condition;
- BIGINT and NUMERIC(18,0)/(38,0) when the value is text, DOUBLE PRECISION or DECFLOAT (`v < '0.1'`);
- SMALLINT, INTEGER and NUMERIC(<=9,x), which are keyed as doubles, with a value a double can't hold (`v < 1.00000000000000000001` on INTEGER rows 0 and 1 gives 1, should be 2);
- DOUBLE PRECISION columns with a DECFLOAT value;
- an OR on the column in front of a NUMERIC(18,x) one in a compound index, where even `=` misses: on an index (b, a) with rows (1, 0.5), (2, 0.5), (1, 0.0), `a = '0.5' and (b = 1 or b = 2)` gives 1, should be 2 (`b in (1, 2)` gives 2).

Otherwise `<=`, `>=`, `=` and BETWEEN give the right counts. Released 5.0.4, embedded isql, same script: `v < 0.01` and `v > 0.96` give 0, the natural plan 1.

It looks like `compress()` in `btr.cpp` converts the value to the key's type and scale with rounding, and nothing tells the scan that the key it excludes is no longer the value. The overflow case next to it already makes the bound inclusive. The OR case is a different line: the optimizer's copy of the index scratch (`IndexScratchSegment` in `Optimizer.h`) leaves out the segment's scale.

On master a big value in the table can make the same comparison fail with "numeric value is out of range" instead (#567), which hides the miss.

Found with help from Claude (AI); I reviewed it and ran the scripts.
