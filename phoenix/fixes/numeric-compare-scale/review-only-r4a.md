🐦‍🔥🌊 Review r4a: issue 567 compare-only fix (src/jrd/cvt2.cpp) on top of #9439

All of this was measured on the four engines (embedded isql, dialect 3, my own databases under r4a-work/). The scripts and raw outputs are in /private/tmp/claude-501/s/708443145185/scratchpad/only-review4/r4a-work/ (sweep/, join/, misc/, pre/).

## What I ran

- test.py on each engine. Master 16 pass / 56 fail, #9439 alone 17/55, this PR alone 69/3 (index-key-rounding, -default-plan, -default-plan-gt), PR on #9439 72/0. That matches the PR text.
- Sweep 1 (sweep/): 35,720 statements. 19 column types (SMALLINT, INTEGER, BIGINT, NUMERIC(4,2), (9,2), (9,9), (18,0), (18,1), (18,2), (18,5), (18,18), INT128, NUMERIC(38,0), (38,2), (38,10), (38,38), DOUBLE, DECFLOAT(16), DECFLOAT(34)). Rows at the storage limits, at limit/10, and around 0 and 1. 47 search values: exact literals at every scale up to 38 places, INT128 limits, strings, DOUBLE and DECFLOAT casts. Predicate shapes: = < <= > >=, IN (x, 1), (v < x or v > x), BETWEEN x AND 0. Each shape ran on an ascending index, a descending index, a compound (k, v) index with k = 1, a table with no index, and PLAN NATURAL. `set plan on` was on throughout. Every count was checked against Python Decimal where the comparison is exact.
- Sweep 2 (join/): 2,640 indexed nested-loop joins over 12 exact types, `o join i on i.v OP o.v` with PLAN JOIN (o NATURAL, i INDEX) on asc, desc and compound indexes, plus the natural join, all checked against exact pair counts.
- misc/: CASE, IIF, MINVALUE/MAXVALUE, NULLIF, DECODE, IS DISTINCT, window RANGE frames, explicit PLAN JOIN/MERGE, text against INT128/BIGINT, DOUBLE/DECFLOAT/FLOAT operands, PSQL FOR loops with WHEN handlers, and `set sqlda_display on` describes.
- Timing: 3M comparisons in PSQL, three shapes, twice each. #9439 alone and PR on #9439 were within 1% of each other (0.50/0.36/0.47 s against 0.50/0.37/0.47 s).

Headline results:
- Where #9439 alone answers, PR on #9439 never gives a different result, plan, error text or described type. Sweep 1 had 0 differences in 35,720 statements, sweep 2 had 0 in 2,640, and misc had 0.
- Sweep 1: 9,980 statements went from overflow to an answer, and none of those answers is wrong against Decimal. 218 statements are wrong on all four engines with identical output (pre-existing, listed below).
- Sweep 2: 1,286 statements went from overflow to an answer, and 12 of those answers are wrong (blocker 1).

## Findings

### Blocker 1: a BIGINT / NUMERIC(18,0) index with a search value at a scale finer than -18 gives wrong counts where master raised overflow

This is the same class as the r3 blocker: a second index bug that master's overflow was hiding, and #9439 doesn't fix it.

Repro (pre/b4.sql):

```sql
create table bx (v bigint);
create index bx_v on bx (v);
create table o (w numeric(38,38));
commit;
insert into bx values (-9223372036854775808);
insert into bx values (-5);
insert into bx values (-1);
insert into bx values (0);
insert into bx values (1);
insert into bx values (5);
insert into bx values (9223372036854775807);
insert into o values (0.5);
insert into o values (-0.5);
commit;
select count(*) from bx where v < cast(-0.5 as numeric(38,38)) or v > cast(0.5 as numeric(18,1));
select count(*) from bx where v < cast(-0.5 as numeric(38,38)) or v > cast(0.5 as numeric(18,1)) plan (bx natural);
select count(*) from o join bx on bx.v < o.w;
select count(*) from o join bx on bx.v < o.w plan join (o natural, bx natural);
```

| statement | master | #9439 alone | PR alone | PR on #9439 | exact |
|---|---|---|---|---|---|
| OR, optimizer's plan `INDEX (BX_V, BX_V)` | numeric value is out of range | same | 3 | **3** | 6 |
| OR, PLAN NATURAL | out of range | same | 6 | 6 | 6 |
| join, optimizer's plan `JOIN (O NATURAL, BX INDEX (BX_V))` | out of range | same | 4 | **4** | 7 |
| join, natural | out of range | same | 7 | 7 | 7 |

None of these use a plan hint on the wrong rows: the optimizer picks the index itself. In sweep 2 all 12 new wrong answers are this case: outer NUMERIC(38,38) against a BIGINT index, with < <= > >= on asc, desc and compound indexes (for example `<` asc gave 28 against an exact 41).

Root cause, src/jrd/btr.cpp:4312 (in the tree with #9439):
`SSHORT scale = (matchScale && matchScale != irb_scale_approx) ? matchScale : desc->dsc_scale;`
A column scale of 0 is read as "no scale", so a BIGINT/NUMERIC(18,0) key is made at the search value's own scale. At scale -19 and finer, `MOV_get_int64()` overflows, the catch clamps the key to MIN/MAX_SINT64 and sets forceInclude, and the bounds come out wrong. #9439's own `key_rounded()` check is skipped too, because `desc->dsc_scale >= scale` holds trivially. Master shows the same root cause without any overflow:
- `select count(*) from bx where v = cast(1 as numeric(38,38))` gives 0 through the index on all four engines. PR on #9439 natural gives 1.
- `v >= cast(1 as numeric(38,38)) plan (bx index (bx_v))` gives 0 on all four, and the natural plan on PR on #9439 gives 3.
- The 27 pre-existing wrong joins in sweep 2 (NUMERIC(38,2) and (38,10) driving a BIGINT index) and the 24 pre-existing indexed wrongs in sweep 1 (BIGINT/NUMERIC(18,0) against 26- and 38-place literals) look like the same line.

Where it belongs: #9439 already edits this exact line and already sets `segment->scale` for dtype_int64 columns in Retrieval.cpp, so the fix is to make a column scale of 0 count as a scale for idx_numeric2 (a sentinel for "no scale", or always passing the column scale). That goes into #9439 or into a third PR that lands before this one. This PR then needs a test.py case for it, like the r3 index cases.

### Should-fix (PR text): "every new answer is right ... the only wrong counts were the index lookups above, which #9439 fixes"

The repros above refute this. Either fix blocker 1 underneath first, or name it under "Index lookups" with the repro.

### Should-fix (PR text): the FOR loop change is bigger than "the same SQLSTATE"

```sql
set term ^;
execute block returns (r varchar(60)) as declare i numeric(18,5); begin
  for i = 1 to 99999999999999.99 by 50000000000000 do begin r = i; suspend; end
  when sqlcode -802 do begin r = 'caught -802'; suspend; end end^
```
- #9439 alone: `R caught -802`. `when gdscode arith_except` catches it too, giving `arith -802`.
- PR on #9439: rows `1.00000` and `50000000000001.00000` come back, then `Statement failed, SQLSTATE = 22003 / Integer overflow...`. Neither handler runs. With `when any`, the codes are sqlcode -901 and gdscode 335544779.

The loop body now runs twice (side effects) before failing, and SQLCODE/GDSCODE change from -802/arith_except to -901/integer overflow, so `WHEN SQLCODE -802` and `WHEN GDSCODE arith_except` stop catching it. The text should say so: a maintainer will ask about it.

### Should-fix (tests)

- test.py has no case for blocker 1. Add the OR and join statements above with the natural counts.
- test.py covers index lookups only on ascending single-column indexes. Add one descending, one compound, and one OR or IN case. The engines pass them, so they'd be cheap regressions guards.
- core_0236_test.py has no index lookup. That's acceptable if #9439's QA test covers the index side. Say so in the NOTES.

### Nit: src/jrd/cvt2.cpp:138-167, `cmp_rescaled` header

Its neighbours in the file (`QUAD_COMPARE` line 113, `cmp_numeric_string` line 238) use the boxed "Functional description" header. The comments otherwise say why, and do it well: the `limit` line, and "Written with > as Int128 has no operator <" (line 155).

### Nit: cvt2.cpp:151

`for (int shift = ...)`: README.coding.style prefers the abstract types. The rest of cvt2.cpp mixes them, so this is optional.

### Nit: cvt2.cpp:716

`static const CInt128 limit(MAX_Int128 / 10);` is a function-local static on a hot path (a guard check per call). Int128.cpp does the same with MAX_BY10, so it has precedent. Measured cost: none (timing above).

## Correctness of the cvt2.cpp change itself

I found no fault in it.
- `cmp_rescaled`: the `value1 > limit` and `lowLimit > value1` early returns are exact at both ends. floor(MAX/10)+1 times 10 exceeds MAX. -floor(MAX/10)-1 times 10 goes below MIN for both INT64 and INT128. A value equal to ±limit is still multiplied, and the result fits.
- The sweeps hit the ±limit edges and the ±limit-1 edges for INT64 and INT128, both orders.
- Equal scales take the old path.
- Text goes through cmp_numeric_string as before. NULLs never reach the function. DECFLOAT, DOUBLE and FLOAT go to their own branches, unchanged. dtype_quad is unchanged.
- Only the int64 branch (reached by dtype_long/dtype_int64 against short/long/int64) and the int128 branch (also against quad) change.
- The SMALLINT branch claim holds: 32767 × 10^4 fits in SLONG.
- Int128: `operator-()`, `*=(unsigned)`, `>`, `==` and `/(unsigned)` exist in both the abseil and ttmath implementations (src/common/Int128.h:137-203 and 414-498). The big-endian claim is plausible, but it isn't built.

## Siblings

- Hash-join keys, prepare-time common types (IN lists, UNION, MAXVALUE/MINVALUE over columns) and dtype_quad: disclosed. These are separate.
- Window RANGE frames with a finer offset still overflow, for example `count(*) over (order by m range between 0.00001 preceding and current row)` with NUMERIC(18,2) m = 99999999999999.99. That's arithmetic on the bound, not a comparison, so it's separate. It could go in "Not covered".
- Blocker 1 (btr.cpp:4312): belongs under this fix's base (#9439 or a new prerequisite), not in cvt2.cpp.
- Pre-existing on all four engines, not this PR's. I'd file them with #9438's family or separately:
  - BIGINT index with a string search value of more than 18 significant digits: `select count(*) from bx where v < '-922337203685477580.9'` with rows MIN, MIN+1 and 0 gives 1 through the index and 2 natural. Parsing the string overflows, and the key clamps to MIN for an upper bound.
  - Text against INT128 goes through Decimal128 (34 digits): with h = MAX_Int128, `h < '170141183460469231731687303715884105727.5'` is false on all four engines.
  - IN list items are cast at prepare time: `v in ('0.0000001', 1)` matches v = 0 on integer and scaled columns on all four engines.

## PR text claims checked

- Held:
  - #567's insert and the standalone comparison overflow on master and answer with the change.
  - Equal-scale speed.
  - "Subtraction and assignment still overflow" (subtract-overflows, store-too-big).
  - Hash-join plans and key lengths unchanged (three-way-plan and key-* cases).
  - The NUMERIC(18,1) `v < 0.01` and NUMERIC(18,2) `v < 0.0000001` numbers: master overflows, PR alone gives 1, PR on #9439 gives 2.
  - "On master 56 fail ... all 72 pass ... with this change alone the three index lookups above fail."
  - MAXVALUE still overflows.
  - No plan or described type changes against #9439 alone.
- Wrong or incomplete:
  - "every new answer is right / only wrong counts were the index lookups above": refuted by blocker 1.
  - FOR loop "same SQLSTATE": true, but it omits the SQLCODE/GDSCODE change and the iterations that now run.
- Not checked (no build or suite run here): the debug-build assert line, firebird-qa suite counts, and the 11,078-statement sweep numbers.

VERDICT: merge after fixes
