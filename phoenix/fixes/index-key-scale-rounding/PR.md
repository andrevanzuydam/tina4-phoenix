# Pull request - posted as #9439

**Title:** Fix #9438 - Index lookup with < or > misses rows when the search value has more decimal places than the column
**From:** `andrevanzuydam/tina4-phoenix:fix/gh-9438` - `1ad83dca0d`, then the add-on commit `56e0273224` (fast-forward, 2026-12-15) **into** `FirebirdSQL/firebird:master`

---

Fixes #9438.

An indexed `<` or `>` loses rows when the value searched for is rounded on its way to the index key. On a NUMERIC(18,1) column holding 0 and 1, `v < 0.01` is looked up as `v < 0.0`, the strict bound skips the key 0.0, and the row 0 never comes back. With this change `compress()` checks whether the value was rounded to a key inside the range. If it was, the bound includes that key, the same way it already does for a value that overflows the key.

```sql
create table c1 (v numeric(18,1)); create index c1_v on c1 (v); commit;
insert into c1 values (0); insert into c1 values (1); commit;
select count(*) from c1 where v < 0.01;   -- master 0, fixed 1 (natural plan 1)
select count(*) from c1 where v > 0.96;   -- master 0, fixed 1
```

Also on 5.0.4 (same counts).

## Fix

- `BTR_make_bounds()` tells `BTR_make_key()`/`compress()` which side matters for a bound that excludes its key: for "v < x" (the ascending upper key, or the descending lower one) a key is inside the range when the value lies above it, for "v > x" when it lies below. Only the key's last segment is checked, and only on a lookup - inserts, unique and foreign key checks pass nothing and don't change.
- INT64 and INT128 keys (NUMERIC(18,x), NUMERIC(38,x), BIGINT): when the value can have been rounded (it isn't exact, or it's finer than the key's scale), `key_rounded()` compares it with the key as a value of the column's type and scale through `MOV_compare()` - the comparison the boolean makes on every row - and sets `forceInclude` when the key is inside the range. If that comparison overflows (at the value's finer scale), the key is included, and its rows raise what the boolean raises, as the natural plan does; if it refuses text the conversion took (`'0x10'`), the bound stays as it was.
- Double keys of exact columns (SMALLINT, INTEGER, NUMERIC up to 9 digits): the optimizer now hands their scale to `compress()` too (`irb_scale`, which only INT64/INT128 segments had). Such a column value has at most 10 digits, so the only one that can have the key is the key rounded to the column's scale; `double_key_rounded()` compares the value with it the same way. `v < 1.00000000000000000001` on an INTEGER column holding 1 was looked up as `v < 1.0`.
- Under an OR the optimizer builds the first branch's index scratch with `IndexScratchSegment`'s copy constructor, and that left out `scale` - the member the two points above rely on; the second branch is assigned and always kept it. So the first branch keyed the value at its own scale and missed rows even on an equality, and which row went missing depended on the order of the OR: on an index (b, a) with a NUMERIC(18,1) `a`, `a = '0.5' and (b = 1 or b = 2)` finds only b = 2, and `(b = 2 or b = 1)` only b = 1 - 1 row instead of 2, on master and 5.0.4. IN lists next to the OR miss the same way. One line in the copy constructor, which now copies what the assignment does.
- INT128 values finer than the key (the second commit, found by our own review after this PR went up). A BIGINT, NUMERIC(n,0) or other scale-0 column's scale reached `compress()` as 0, which there means "no scale given", so the key was made at the value's own scale. Three things went wrong from there, on master too:
  - a NUMERIC(38,38) value that doesn't fit a 64-bit key was clamped to the end of the key range, so `bigint_col = cast(1 as numeric(38,38))` and `= cast(0 as numeric(38,38))` found nothing;
  - a value finer than scale -18 ran past the powers of 10 `make_int64_key()` normalises with;
  - a whole number near the INT64 limit got a key of its own, so `= 922337203685477580.0` found nothing.

  The optimizer now marks those columns `irb_scale_zero`. Their key is made at scale 0, as the column's own values' keys are, in four cases: a whole number, a 64-bit key past scale -18, a value whose integer at its own scale is in the top range `make_int64_key()` keeps unscaled, and a value whose own scale would overflow (`key_at_column_scale()`). If even scale 0 overflows, the clamp to the end of the range is at scale 0 too. Any other value with a fraction keeps its own scale, so an equality that can't match still reads no key.
- INT128 values on columns keyed as doubles were converted with two roundings, so `numeric(4,2)_col = cast(-0.07 as numeric(38,38))` got a double next to the column's -0.07 and missed it. Now the key will be the nearest column value's double if the value's own double lands on it or past it. Otherwise the value's own double still is.
- DOUBLE and FLOAT columns: the optimizer marks their segments `irb_scale_approx` (a column scale is never positive), and a DECFLOAT value - the only one compared with them as something other than a double - is checked against the key directly.

Why the check is made per lookup, and not by the value's type in the optimizer as the DATE against TIMESTAMP case is: by type, every lookup whose value *could* round would read the bound key's rows. That holds even when the value converts exactly. With 100 rows equal to the bound, `v < 1.00` and `v < '1'` on NUMERIC(18,1), `v < '1'` on INTEGER and `v < cast(1 as decfloat(16))` on DOUBLE PRECISION read 1 index entry, as on master, instead of 101. The check costs one comparison when the bound is built, and it isn't free. A PSQL loop doing nothing but 600,000 of these lookups on an INTEGER index ([`timing.py`](https://github.com/andrevanzuydam/tina4-phoenix/blob/phoenix/phoenix/fixes/index-key-scale-rounding/timing/timing.py)) was timed with the builds interleaved, 16 runs each. Every run landed within 0.02 s of its median. With a NUMERIC(18,2) value it takes 0.40 s on master and 0.41 s with the fix; with NUMERIC(38,2), 0.42 s against 0.45 s. That's roughly 20 and 50 nanoseconds a lookup. The first commit alone takes 0.41 s and 0.43 s, so two thirds of the NUMERIC(38,2) cost is the second commit's. On the first commit, a 300,000-probe nested-loop join that does nothing but these lookups came out 2-6% slower. Under an OR, an exact value finer than the column (`a = 0.55 and (b = 1 or b = 2)`) now reads the rows on the key it's rounded to and filters them out. The same condition without the OR, or with `b in (1, 2)`, already does that on master.

## Testing

- [`test.py`](https://github.com/andrevanzuydam/tina4-phoenix/blob/phoenix/phoenix/fixes/index-key-scale-rounding/test.py) (isql, embedded): 191 cases, master fails 124, the fix passes all. It covers ascending and descending indexes, INT64, INT128 and double keys, text, DOUBLE, FLOAT and DECFLOAT values, compound keys (the rounded segment first, middle, last), IN lists, OR, expression and partial indexes, joins, a LEFT JOIN, EXISTS, PSQL variables, DML, DECFLOAT traps and rounding modes, and index read counts that pin both sides: rounded into the range reads the key's rows, exact or rounded away reads none.
- A sweep of 12,781 statements, each through the index and with a natural plan (`gen.py`): master 344 disagree, the fix 34, all of them among master's and outside this bug (FLOAT, below). The optimizer's own plans and every printed plan are unchanged; 6 of them now return the right count.
- An OR sweep of 4,908 index/natural pairs ([`or-sweep/`](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/index-key-scale-rounding/or-sweep)): OR on the leading column of compound indexes, ascending and descending, INT64, INT128 and double keys, IN lists and ranges next to it. Master 669 wrong, the fix 131, all of them among master's and the same on both (the overflow cases below); plans unchanged.
- firebird-qa: new test on [andrevanzuydam/firebird-qa:fix/gh-9438-test](https://github.com/andrevanzuydam/firebird-qa/blob/fix/gh-9438-test/tests/bugs/gh_9438_test.py), fails on master, passes with the fix. It has four more checks for the second commit, each red on master. The full firebird-qa suite on both commits fails nothing that passes on master: 85 failures against master's 86, the one fewer being this test itself.
- Debug build: a Linux debug build fails the same statements as master's debug build on the test cases and both sweeps, apart from `v < 922337203685.4775807` above, which now raises what its natural plan raises, and asserts only where master's does.
- Fork CI: [run 49467932099](https://github.com/andrevanzuydam/tina4-phoenix/actions/runs/49467932099) on both commits over `b84db08316`, 22 of 23 builds green. macOS arm64 never got a runner on the fork (cancelled after 15 minutes with no step, eight tries); the tests above ran on macOS arm64 builds.

## Changes you'll see

- A navigational scan (ORDER BY through the index) with such a bound now returns the rows it used to skip, the same as the bitmap scan.
- A DELETE or UPDATE with such a condition now reaches the rows the index used to skip - and so raises a foreign key violation where one applies, as a natural plan does. Master changed nothing there, silently.
- Where the index used to skip a row the comparison itself can't handle yet, the statement now raises what its natural plan raises: on NUMERIC(18,1) near the limit `v < 922337203685.4775807`, and on BIGINT rows 0 to 3 `v > cast(0.5 as numeric(38,38))`, gave a count without an error and now give "numeric value is out of range", as without the index. That's the comparison of different scales overflowing (#567), not the index; with #567 fixed both plans answer. The other way round, an index scan that never reaches the rows whose comparison overflows now answers where the natural plan raises: `v < cast(0.5 as numeric(38,38))` on those rows gives 1 (right), where master's index plan raised too.
- A value too fine for a scale-0 column's 64-bit key at its own scale (`bigint_col = cast(0.5 as numeric(38,20))`) is keyed at scale 0. The rows of the key it rounds to are read and the boolean drops them. Master clamped it to the end of the range and read none, which is how it missed `= cast(1 as numeric(38,38))`. An INT128 value whose double crosses the nearest SMALLINT, INTEGER or NUMERIC(<=9) value's will read that value's rows the same way.

## Not covered

These give wrong answers on master and with this change alike, each for a different reason, so each is its own issue:

- A value too wide for the key's INT64/INT128 at the scale it's keyed at (long text on NUMERIC(18,x), DECFLOAT infinities with traps off) is keyed as MIN/MAX or worse - also on equality.
- FLOAT (32-bit) columns, FLOAT values against INTEGER columns, DECFLOAT(16) columns with finer values, DOUBLE columns against DECFLOAT(16) values, text values converted to the wrong double (`cast('0.9999999999999999999' as double precision)` gives 1.0000000000000002; `v > '2147483646.99999999999'` on an INTEGER index gives 0, natural plan 1), BIGINT against DOUBLE (compared in double), DATE against TIMESTAMP WITH TIME ZONE and TIME against TIMESTAMP.
- INT128 columns of ODS 13.0 databases, keyed as DECFLOAT - not reachable on master.
- Text the key conversion and the comparison read differently (`'- 1'`, 20-digit text on BIGINT), text that underflows (`'1e-7000'`, keyed as MAX), double keys that raise on a DECFLOAT Infinity or NaN or on `'1e400'` where the natural plan answers, and DECODE returning a value of another type than it describes.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
