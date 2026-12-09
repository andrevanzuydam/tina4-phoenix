# Why an equality through an OR misses rows on a NUMERIC(18,x) compound index

A separate finding, found by review rounds 13 and 14 of the index-key rounding fix and kept out of its PR (one root cause per PR). Measured on master `52d10d4ff8` (`phoenix-engines/ikr-m`) and on the rounding fix with the copy-constructor line taken back out: both builds give the same output ([master](or-scratch-scale-master-52d10d4ff8.out), [fix](or-scratch-scale-fix-b8955fdecb.out)). Script: [or-scratch-scale.sql](or-scratch-scale.sql), embedded isql.

## What happens

```sql
create table cl (b integer, a numeric(18,1)); create index cl_ba on cl (b, a); commit;
insert into cl values (1, 0.5); insert into cl values (2, 0.5); insert into cl values (1, 0.0); commit;
select count(*) from cl where a = '0.5' and (b = 1 or b = 2);                        -- 1, natural plan 2
select count(*) from cl where a = cast(0.5 as double precision) and (b = 1 or b = 2); -- 1, natural plan 2
select count(*) from cl where a = '0.5' and b in (1, 2);                              -- 2 (control)
```

## Cause (read in source; the reviewers measured the same)

The OR path in `Retrieval.cpp` (around line 2361) copies the index scratch, and `IndexScratchSegment`'s copy constructor (`Optimizer.h`) copies every member except `scale`. With the scale gone, `compress()` keys an INT64/INT128 segment at the value's own scale - 0 for text and DOUBLE - so the equality looks up a rounded key. Which branch of the OR loses the row is a theory until traced.

## Possible fix (written, then taken out of the rounding PR)

One line, `scale(other.scale)`, in the copy constructor. Review round 12 asked for it, rounds 13 and 14 measured that it fixes the equality above and asked for it to be its own issue and commit. Tests first: the statements in `or-scratch-scale.sql`, red on master.
