# Why an index lookup on BIGINT misses a value written with a decimal place

A separate finding from the index-key rounding fix, kept out of its PR. Found by the earlier agent on 2026-12-09, measured here on master `52d10d4ff8` (`phoenix-engines/ikr-m`) and on the fix (first `e3de0beb31`, then `b85c78d745`, `5c2aad5436`, `1807bb8b83`, `1039c7281e`, `9218f9329a`, `2b51b15acf`, `b19f853143`, `8b904bc52f`, `fa3ba83920` and later tips up to `b8955fdecb` after reviews r1-r15, `phoenix-engines/ikr-fix`). Both builds give byte-identical output ([master](int64-key-edge-master-52d10d4ff8.out), [fix](int64-key-edge-fix-b8955fdecb.out)), so the rounding fix doesn't touch it and it doesn't share that cause. Script: [int64-key-edge.sql](int64-key-edge.sql), embedded isql.

## What happens

On a BIGINT (or NUMERIC(18,0)) column with an index, a search value close to the end of the INT64 range, written with one decimal place, misses the row through the index:

```sql
create table bx (id integer, v bigint); create index bx_v on bx (v); commit;
insert into bx values (1, -922337203685477581); insert into bx values (3, -9223372036854775808); commit;
select count(*) from bx where v = -922337203685477581.0 plan (bx index (bx_v));   -- 0, natural plan 1
select count(*) from bx where v <= -922337203685477581.0 plan (bx index (bx_v));  -- 1, natural plan 2
select count(*) from bx where v = -922337203685477581 plan (bx index (bx_v));     -- 1 (control)
```

The same with the positive value (`v = 922337203685477581.0`: index 0, natural 1) and on NUMERIC(18,0). It needs no big value either. `92233720368547758.0` finds its row through the index, `92233720368547758.00` doesn't (natural overflows there, issue 567). And with BIGINT rows 0, 1 and 2:

```sql
select count(*) from sx where v = 1.0000000000000000000000 plan (sx index (sx_v));   -- 0, natural plan 1
select count(*) from sx where v <= 1.0000000000000000000001 plan (sx index (sx_v));  -- 1, natural plan 2
```

The fix's sweep finds the same shape: 8 statements on BIGINT and NUMERIC(18,0) with `1.0000000000000000000001`, wrong on master and on the fix alike ([sweep](sweep-cmp-2026-12-09-b8955fdecb.txt)).

## Cause (read in source, the measurements above agree)

For an INT64 or INT128 column, the optimizer hands `compress()` the column's scale in `irb_scale` (`Retrieval.cpp`, "Scale for big exact numerics"), and `compress()` reads a zero as "no scale" - `scale = matchScale ? matchScale : desc->dsc_scale`. On a scale-0 column the search value keeps its own scale, so `-922337203685477581.0` goes into `MOV_get_int64(tdbb, desc, -1)` as -9223372036854775810, which doesn't fit an INT64. The overflow branch then keys the value as `MIN_SINT64` / `MAX_SINT64` and forces the bound inclusive. That's right for a value beyond the INT64 range, but this value is inside it at scale 0, so an equality looks up the wrong key and an upper bound stops at the minimum. The small case is the same branch: `1.0000000000000000000001` is an INT128 at scale 22, too big for an INT64 at that scale, so it's keyed as `MAX_SINT64` at scale 22 - about 0.00092.

The earlier theory - `make_int64_key` not rescaling its remainder - didn't hold up: the scale-0 literals give the right counts through the same `make_int64_key`, only the scaled literals that overflow at their own scale miss.

## Possible fix (not written)

Key a scale-0 column at scale 0 (pass the column's scale even when it's zero, or fall back to scale 0 when the conversion at the value's scale overflows), so only values beyond the column's range take the MIN/MAX branch. Tests first: the statements in `int64-key-edge.sql`, red on master. Its own brief and PR, after the rounding fix.
