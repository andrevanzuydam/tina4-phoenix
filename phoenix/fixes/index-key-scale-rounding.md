# Brief: index lookups on NUMERIC(18,x) round the search value to the column's scale

Draft brief, not read by Andre yet. No fix code written. Found by review round 3 of the issue 567 compare-only split (2026-12-09), measured here on master `cfe5b4e429` and on `fix/numeric-compare-scale-only`.

## The issue

An index lookup on a BIGINT-backed numeric column with a nonzero scale, NUMERIC(18,x) here, misses rows when the search value has more decimal places than the column and the comparison is strict:

```sql
create table c1 (v numeric(18,1)); create index c1_v on c1 (v); commit;
insert into c1 values (0); insert into c1 values (1); commit;
select count(*) from c1 where v < 0.01;      -- 0 through the index, 1 natural
select count(*) from c1 where v > 0.96;      -- 0 through the index, 1 natural
```

Measured: NUMERIC(18,1) and NUMERIC(38,1) are wrong; INTEGER, NUMERIC(9,1) and BIGINT (scale 0) gave the right counts for the same small values (scratch runs, 2026-12-09). `<=`, `>=` and BETWEEN are right (review r3a). No upstream issue found (gh issue search, several phrasings).

## Why it matters now

On master, a table with a big enough value makes these lookups overflow in the comparison, so the wrong count is hidden behind an error. The issue 567 fix gives the comparison an answer, so the same statement returns the index's wrong count: NUMERIC(18,2) rows -1000000000000.00, 0 and 1000000000000.00, `v < 0.0000001` with the optimizer's own index plan gives 1 (right: 2); master raises. Both round 3 reviewers want this fixed first or in the same PR.

## Where (read in source, theory until tested)

`compress()` in `src/jrd/btr.cpp`, `idx_numeric2` branch (around line 4526): `MOV_get_int64(tdbb, desc, scale)` converts the search value to the column's scale with rounding, then `make_int64_key`. With a strict `<`/`>`, the retrieval has `irb_exclude_upper`/`irb_exclude_lower`, so the scan skips every key equal to the rounded value - which includes rows that satisfy the condition (0 < 0.01, but 0.01 rounds to 0.0 and 0 is excluded).

The same function already has the escape hatch for overflow: when the conversion overflows it keys MIN/MAX and sets `*forceInclude = true`, so the bound is scanned inclusively and the boolean filters the rows (lines ~2628-2671).

## Possible solutions

1. **Force include when the conversion wasn't exact** (smallest): in the `idx_numeric2` branch, when the value's scale is finer than the column's and converting back doesn't give the same value, set `*forceInclude = true`. The bound becomes inclusive and the residual boolean drops the extra rows. Same mechanism as the overflow case.
2. Round towards the right side per bound (floor for an upper bound, ceiling for a lower one). Needs to know which bound is being built; more code.
3. Check whether the INT128 index path (`idx_numeric` / its own key) has the same shape - r3a measured NUMERIC(38,2) giving the same wrong answer on both builds, so it likely does.

## Plan (once read)

1. Tests first: `c1`/`nx` cases above, both strict operators, both signs, INT64 and INT128 columns, ascending and descending indexes, compound keys - red on master.
2. Option 1, then the 567 compare sweep and the index sweeps from the 567 reviews.
3. Decide with Andre: separate PR first, or in the 567 PR.
