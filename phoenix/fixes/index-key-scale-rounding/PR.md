# Pull request draft - not posted

**Title:** Fix #ISSUE - Index lookup with < or > misses rows when the search value has more decimal places than the column
**From:** a fresh one-commit branch cut from `fix/index-key-scale-rounding` (tip `TIP`) **into** `FirebirdSQL/firebird:master`

---

Fixes #ISSUE.

An indexed `<` or `>` loses rows when the value searched for is rounded on its way to the index key: on a NUMERIC(18,1) column holding 0 and 1, `v < 0.01` is looked up as `v < 0.0`, the strict bound skips the key 0.0, and the row 0 never comes back. With this change `compress()` checks whether the value was rounded to a key inside the range and, if it was, the bound includes that key - the same way it already does for a value that overflows the key.

```sql
create table c1 (v numeric(18,1)); create index c1_v on c1 (v); commit;
insert into c1 values (0); insert into c1 values (1); commit;
select count(*) from c1 where v < 0.01;   -- master 0, fixed 1 (natural plan 1)
select count(*) from c1 where v > 0.96;   -- master 0, fixed 1
```

Also on 5.0.4 (same counts).

## Fix

- `BTR_make_bounds()` tells `BTR_make_key()`/`compress()` which side matters for a bound that excludes its key: for "v < x" (the ascending upper key, or the descending lower one) a key is inside the range when the value lies above it, for "v > x" when it lies below. Only the key's last segment is checked, and only on a lookup - inserts, unique and foreign key checks pass nothing and don't change.
- INT64 and INT128 keys (NUMERIC(18,x), NUMERIC(38,x), BIGINT): when the value can have been rounded (it isn't exact, or it's finer than the key's scale), `keyRounded()` compares it with the key as a value of the column's type and scale through `MOV_compare()` - the comparison the boolean makes on every row - and sets `forceInclude` when the key is inside the range. If that comparison fails where the conversion didn't (an overflow at the finer scale, or text like `'0x10'` the conversion takes and the comparison refuses), the bound stays as it was.
- Double keys of exact columns (SMALLINT, INTEGER, NUMERIC up to 9 digits): the optimizer now hands their scale to `compress()` too (`irb_scale`, which only INT64/INT128 segments had). Such a column value has at most 10 digits, so the only one that can have the key is the key rounded to the column's scale; `doubleKeyRounded()` compares the value with it the same way. `v < 1.00000000000000000001` on an INTEGER column holding 1 was looked up as `v < 1.0`.
- Under an OR the optimizer copies the index scratch for each branch, and `IndexScratchSegment`'s copy constructor left out `scale` - the member the two points above rely on. The copy then keyed the value at its own scale, so even an equality missed rows: `a = '0.5' and (b = 1 or b = 2)` on an index (b, a) with a NUMERIC(18,1) `a` gives 1 instead of 2, on master and 5.0.4. One line in the copy constructor.
- DOUBLE and FLOAT columns: the optimizer marks their segments `irb_scale_approx` (a column scale is never positive), and a DECFLOAT value - the only one compared with them as something other than a double - is checked against the key directly.

Why the check is made per lookup rather than by the value's type in the optimizer, as the DATE against TIMESTAMP case next to it is: by type, every lookup whose value *could* round would read the bound key's rows, even when the value converts exactly. With 100 rows equal to the bound, `v < 1.00` and `v < '1'` on NUMERIC(18,1), `v < '1'` on INTEGER and `v < cast(1 as decfloat(16))` on DOUBLE PRECISION read 1 index entry, as on master, instead of 101. The check costs one comparison when the bound is built: 300,000 PSQL lookups on an INTEGER index with a NUMERIC(18,2) or NUMERIC(38,2) value ran within noise of master (0.20-0.21 s on both), and a 300,000-probe nested-loop join that does nothing but these lookups came out 2-6% slower.

## Testing

- [`test.py`](TESTPY) (isql, embedded): 144 cases, master fails 89, the fix passes all. It covers ascending and descending indexes, INT64, INT128 and double keys, text, DOUBLE, FLOAT and DECFLOAT values, compound keys (the rounded segment first, middle, last), IN lists, OR, expression and partial indexes, joins, a LEFT JOIN, EXISTS, PSQL variables, DML, DECFLOAT traps and rounding modes, and index read counts that pin both sides: rounded into the range reads the key's rows, exact or rounded away reads none.
- A sweep of 12,781 statements, each through the index and with a natural plan (`gen.py`): master 344 disagree, the fix 42, all of them among master's and outside this bug (below). The optimizer's own plans and every printed plan are unchanged; 6 of them now return the right count.
- A random differential sweep (7,500 index/natural pairs, three seeds): 0 statements where master was right and the fix isn't, 385 corrected.
- firebird-qa: new test on [QA_BRANCH](QA_LINK), fails on master, passes with the fix. QA_LINE
- Debug build: DEBUG_LINE
- Fork CI: CI_LINE

## Changes you'll see

- A DELETE or UPDATE with such a condition now reaches the rows the index used to skip - and so raises a foreign key violation where one applies, as a natural plan does. Master changed nothing there, silently.

## Not covered

These give wrong answers on master and with this change alike, each for a different reason, so each is its own issue:

- A value too wide for the key's INT64/INT128 at the scale it's keyed at (`v = 1.0000000000000000000000` on BIGINT, long text on NUMERIC(18,x), DECFLOAT infinities with traps off) is keyed as MIN/MAX or worse - also on equality.
- FLOAT (32-bit) columns, DECFLOAT(16) columns with finer values, text converted to the wrong double (`cast('0.9999999999999999999' as double precision)` gives 1.0000000000000002), BIGINT against DOUBLE (compared in double), DATE against TIMESTAMP WITH TIME ZONE and TIME against TIMESTAMP.
- INT128 columns of ODS 13.0 databases, keyed as DECFLOAT - not reachable on master.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
