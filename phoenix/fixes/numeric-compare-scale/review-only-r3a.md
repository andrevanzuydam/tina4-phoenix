# Review r3a: issue 567, numeric compare across scales (fix.diff)

Engines: master = /Users/mac/projects/phoenix-slots/ncs-m/gen/Release/firebird, fix = /Users/mac/projects/phoenix-slots/ncs/gen/Release/firebird, both run embedded through isql, dialect 3, fresh database per run under r3a/. All scripts and outputs are in /private/tmp/claude-501/s/708443145185/scratchpad/only-review3/r3a/.

## What I ran

- `test.py` on both: master 16 pass / 52 fail, fix 68/68 pass (r3a/test_master.txt, r3a/test_fix.txt). Matches the PR.
- The firebird-qa script body (core_0236_test.py) through isql on both: master gives 12 x "numeric value is out of range" (the table CHECK one with `-At trigger "PUBLIC"."CHECK_1"`); fix gives exactly the expected_stdout (r3a/qa_master.out, r3a/qa_fix.out).
- My own sweep (r3a/bin/sweep.py, r3a/bin/classify.py, outputs in r3a/sweep/): 13 exact types (SMALLINT, INTEGER, BIGINT, NUMERIC(4,2), (9,3), (9,9), (18,2), (18,5), (18,9), (18,18), (38,0), (38,10), (38,38)), every ordered pair with different scales, edge values per type (0, +-1 ulp, +-max, min, +-max/10, +-(max/10+1), max/100, 10^(p-1), 5), `iif(a < b, 'LT', iif(a = b, 'EQ', 'GT'))`, checked against Python Decimal. 20,160 statements: 12,696 identical and right on both; 7,464 overflow on master and are right on the fix; 0 changed answers, 0 wrong answers, 0 errors on the fix.
- Timing (r3a/perf_*.sql): 3M compares each of NUMERIC(18,5) vs (18,2), same-scale, and NUMERIC(38,5) vs (38,2) in PSQL, 3 runs per engine: 677-1314 ms on both, noise dominates, no measurable difference.
- No isql left running; no .fdb left behind.

## Code reading

The logic is right. `cmp_rescaled` (src/jrd/cvt2.cpp:143-167) multiplies the side with the larger scale (fewer decimals) up by 10 per step, and stops as soon as the value passes MAX/10 or -MAX/10. At that point the true rescaled value is beyond the type's range, and the other value is inside it, so the sign decides. The bounds are tight: 922337203685477580 x 10 fits, 922337203685477581 x 10 doesn't, and the same holds on the negative side. MIN_SINT64 is never negated or multiplied. Positive scales (legacy metadata) work too, because only the difference matters. Reading each operand at its own scale (`CVT_get_int64(arg, arg->dsc_scale)`) can't raise for short/long/int64, so the only behaviour change is overflow -> answer, which the sweep confirms.

Int128: the template uses `>`, `==`, unary `-`, `*= unsigned` and `/ unsigned`. Both the ttmath class (all little-endian builds, including this one: autoconfig.h has `FB_USE_ABSEIL_INT128` undefined) and the Abseil class (big-endian only, configure.ac:1196) have all of them. The function-local `static const CInt128 limit(MAX_Int128 / 10)` gets thread-safe initialization on first use, after `MAX_Int128` has been constructed.

Prepare-time paths don't call it: plans and sqlda come out identical (spot-checked with `set plan on` / `set sqlda_display on`, r3a/claims_*.out).

## Findings

### 1. BLOCKER (as a standalone PR): under the default plan, an index range scan now gives a silently wrong count where master raised an error, and it takes ordinary values, not values "within a step of the type's range"

Location: the interaction between src/jrd/cvt2.cpp:636-640 (the new answer) and the pre-existing rounding of the index search key to the column's scale (btr.cpp key building; `BTR_types_comparable`, btr.cpp:3875-3889, documents the intent that "index scans ... always deliver the same results as the generic boolean evaluation").

The PR says the wrong count "needs only values within a step of the type's range" and shows it with a forced `PLAN (bx INDEX (bx_v))`. Both parts understate it. Any value whose magnitude x 10^(scale difference) passes 2^63 is enough. So a NUMERIC(18,2) money column holding one trillion, searched with a 7-decimal literal, hits it, and the optimizer picks the index on its own.

```sql
create table nx (v numeric(18,2));
create index nx_v on nx (v);
commit;
insert into nx values (-1000000000000.00);
insert into nx values (0);
insert into nx values (1000000000000.00);
commit;
set plan on;
select count(*) nx_lt from nx where v < 0.0000001;
select count(*) nx_lt_nat from nx where v < 0.0000001 plan (nx natural);
select count(*) nx_gt from nx where v > -0.0000001;
select count(*) nx_gt_nat from nx where v > -0.0000001 plan (nx natural);
```

master:
```
PLAN ("PUBLIC"."NX" INDEX ("PUBLIC"."NX_V"))
Statement failed, SQLSTATE = 22003
arithmetic exception, numeric overflow, or string truncation
-numeric value is out of range
PLAN ("PUBLIC"."NX" NATURAL)
Statement failed, SQLSTATE = 22003 ... -numeric value is out of range
PLAN ("PUBLIC"."NX" INDEX ("PUBLIC"."NX_V"))
Statement failed, SQLSTATE = 22003 ... -numeric value is out of range
PLAN ("PUBLIC"."NX" NATURAL)
Statement failed, SQLSTATE = 22003 ... -numeric value is out of range
```
fix:
```
PLAN ("PUBLIC"."NX" INDEX ("PUBLIC"."NX_V"))
NX_LT                           1      <- wrong, the right count is 2 (-1e12 and 0)
PLAN ("PUBLIC"."NX" NATURAL)
NX_LT_NAT                       2
PLAN ("PUBLIC"."NX" INDEX ("PUBLIC"."NX_V"))
NX_GT                           1      <- wrong, the right count is 2 (0 and 1e12)
PLAN ("PUBLIC"."NX" NATURAL)
NX_GT_NAT                       2
```
The same table holding only the 0 row gives 0 through the index on both engines (the right count is 1), so the rounding bug itself is older. What this change adds is a new way to reach it: statements that used to fail loudly now return a wrong count on the plan the optimizer picks. Strict `<` and `>` are affected, BETWEEN/`<=`/`>=` are not (r3a/idx1_*.out). INT128 columns (NUMERIC(38,2)) give the same wrong 1 on both engines, so they aren't changed. A core developer will not want "error becomes wrong result" to land on its own. Land the index-key fix (ISSUE_INDEX) first or in the same PR, which the PR already offers. Then make that the plan rather than an option, and correct the PR text (finding 6).

### 2. SHOULD-FIX (test coverage): the index interaction is pinned only with edge-of-range values and forced plans

test.py `index-key-rounding` / `index-key-rounding-edge` use `plan (... index ...)` and values next to 2^63. Add the default-plan, ordinary-value case from finding 1 (NUMERIC(18,2), +-1e12, `v < 0.0000001` and `v > -0.0000001`, with `set plan on` so the plan is pinned too). If the index fix lands first, it goes into the QA test as a right answer. The QA test (core_0236_test.py) has no index-range case at all, so add one there once the index fix is in.

### 3. NIT (comment): src/jrd/cvt2.cpp:625 `// Compare longs as int64 too`

The original line, "Since longs may overflow when scaled, use int64 instead", gave the reason. The reason still holds: the rescale loop runs in 64 bits, so a long is never multiplied in 32. The new line says what, not why. Keep the original, or say why ("rescaled in 64 bits, so a long can't overflow").

### 4. NIT (simplicity): duplicate of an existing helper's limit logic

src/common/cvt.cpp:1256 `adjustForScale` (with `INT64_LIMIT`, identical to `MAX_SINT64 / 10`) and `Int128::setScale` (`i128limit`) already hold the "can I multiply by 10" check. The new template is small and self-contained, so this is acceptable. A core developer might still ask why the INT64 branch doesn't simply read both operands as Int128 at the smaller scale. It can't overflow for any scale difference an INT64/INTEGER pair can have (<= 18 from SQL), and it would reuse `Int128::compare`. That's simpler for INT64, but it puts ttmath arithmetic on every mixed-scale compare, and INT128 still needs the loop. I'd keep the template and mention the alternative in the PR so the reviewer doesn't have to ask.

### 5. NIT (test readability): test.py `three-way-plan`

It passes on the plan text, but the statement itself raises "numeric value is out of range" (LI holds 2147483647, and it's hash-joined to NUMERIC(9,2)). Correct as a plan pin, but confusing in the log. Either use rows that don't overflow or say so in the case comment.

### 6. SHOULD-FIX (PR text): claims checked on the engines

Hold on both engines:
- `cast(1 as numeric(16,5)) < 99999999999999.99` fails on master on its own; the issue's domain rejects every non-NULL insert (the literal is what overflows, whatever the value).
- PSQL `WHEN` no longer fires for this case (`psql-when`).
- An explicit `PLAN JOIN (a natural, b natural)` and `PLAN MERGE` both come out as `PLAN HASH ("PUBLIC"."B" NATURAL, "PUBLIC"."A" NATURAL)` and still overflow. `a.n <= b.m and a.n >= b.m` gives `PLAN JOIN` and 2 on the fix (overflows on master).
- 68 cases, 52 red on master, 68 green on the fix.
- "Nothing that works on master changes" (my 20,160-pair sweep agrees: no changed answer).
- Performance: no measurable difference.
- Int128: only operators both builds have.

Wrong or missing:
- "That needs only values within a step of the type's range": wrong, see finding 1. Say instead that it needs a value whose magnitude times 10^(scale difference) passes 2^63, that a 7-decimal literal against a NUMERIC(18,2) column holding 1e12 is enough, and that the optimizer picks the index on its own (no PLAN clause needed). State the sequencing (index fix first or together) as the plan.
- The bullet says "Index lookups on a BIGINT or INT128 column": INT128 indexes are wrong on master too but don't change with this patch (no overflow there in my cases). Worth saying they're unchanged, so the reviewer knows the regression surface is INT64-stored columns only.
- Worth a line: the comparison no longer goes through `Int128::setScale` / `CVT_get_int128(..., smaller scale)`, so its 128-bit overflow check is no longer used here (see the pre-existing aside below).

### 7. Siblings, and where they belong

- Hash-join keys (cvt2.cpp:231, `CVT2_get_binary_comparable_desc` takes `MIN(scale)` in the wider dtype and both keys are cast to it): same root cause. The answer now depends on the plan: NL/outer/NOT EXISTS answer, HASH raises, and PLAN JOIN/MERGE are rewritten to HASH. The PR's reason for splitting it off (widening the key changed three-way join plans) is sound. A separate issue is fine because it stays an error, never a wrong answer.
- Index search-key rounding: a different root cause, but see finding 1. It belongs before this or with it, not after.
- Prepare-time common types (DataTypeUtil.cpp:140, ExprNodes.cpp:1273/1441/1883, IN lists, COALESCE, CASE, UNION, MAXVALUE): type derivation, not comparison. Separate.
- Window `RANGE BETWEEN 99999999999999.99 PRECEDING` over NUMERIC(18,5) and `GENERATE_SERIES` common scale (RecordSourceNodes.cpp:4841): arithmetic in the derived type. Both engines raise identically. Not this issue.
- `dtype_short` branch (cvt2.cpp:613): its scales from SQL are within -4..0, and 32767 x 10^4 fits SLONG. Not reachable, so leave it.
- `dtype_quad` branch (cvt2.cpp:654): not produced by SQL, so leave it.

### Aside (pre-existing, not this PR, separate issue): Abseil `I128limit` is wrong

src/common/Int128.h:347-357 (Abseil build, big-endian only) computes `2^126 * 5`, which wraps to 2^126 (about 8.5e37), where the ttmath build computes `2^126 / 5` (MAX/10, about 1.7e37). So on big-endian builds `Int128::setScale`'s overflow check lets values between 1.7e37 and 8.5e37 wrap silently when multiplied by 10. Master's INT128 comparison went through it. This patch no longer does, so on big-endian it will turn some silent wrong answers into right ones. I can't test it here (no big-endian build). It deserves its own issue.

## Style

Tabs, C++ comments, camelCase locals, a snake_case static helper next to `cmp_numeric_string`: all consistent with doc/README.coding.style and the file. The comments on the template and in the branches say why. `// Written with > as Int128 has no operator <` is accurate for both Int128 classes.

## Summary

The comparison change is correct, minimal and well commented. On 20,160 value pairs plus the 68 cases and the QA script, it changes nothing that answered on master. Its one real cost is finding 1: on the default index plan, a range lookup that used to fail now returns a wrong count, with ordinary money-sized values. That needs the index-key fix to land first or alongside, and the PR text needs correcting to match.

VERDICT: merge after fixes
