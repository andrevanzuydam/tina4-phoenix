# Review r2b: issue 567, CVT2_compare across scales (fix.diff)

Engines: master `/Users/mac/projects/phoenix-slots/ncs-m/gen/Release/firebird`, fix `/Users/mac/projects/phoenix-slots/ncs/gen/Release/firebird`. Embedded isql, dialect 3, my own databases under `r2b/`. Everything I ran is in `/private/tmp/claude-501/s/708443145185/scratchpad/only-review2/r2b/` (sweep in `sweep/`, targeted scripts and outputs in `t/`).

## What I measured

1. **test.py** on both engines: fix 61/61 pass; master 13 pass, 48 fail. The INFO lines (hash joins, IN-list common type, index rounding) are the same on both, apart from `index-key-rounding-edge` and `-natural` (master: overflow, fix: 1 and 2). Matches the PR.
2. **Value sweep**, `sweep/gen.py`: 18 exact types (SMALLINT, NUMERIC(4,2), (4,4), INTEGER, (9,2), (9,9), BIGINT, (18,1), (18,2), (18,5), (18,17), (18,18), (38,0), (38,1), (38,2), (38,19), (38,37), (38,38)). Every ordered pair with different scales, both orders. Values at each type's min, min+1, max, max-1, ±(max/10) and ±(max/10 + 1) (the rescale limit), 0, ±1, ±1.0 and ±15. That makes **59,640 comparisons**, each run as `case when a < b then -1 when a = b then 0 when a > b then 1 end`, checked against Python `Decimal`:
   - master: 38,460 answer, 21,180 raise "numeric value is out of range"
   - fix: all 59,640 answer, **0 wrong**
   - **0 comparisons where master answered and the fix answers differently.** The only change is error → correct answer (21,180).
   This covers MIN_SINT64 / MIN_Int128 against fractions, the `limit` and `-limit` boundaries in both branches, int64 vs int128 both ways round, and SMALLINT vs NUMERIC(4,4).
3. **Targeted statements** (`t/body*.sql`, outputs `t/*.out`), with `set plan on` and `set sqlda_display on`. Plans and described types are byte-identical on both engines. Results differ only where master overflowed. Covered: forced MERGE/JOIN plans, a window RANGE frame, the invariant (sorted) IN list, UNION, MAX over a UNION ALL, searched CASE, HAVING, `< ANY`, correlated EXISTS with `<`, DECFLOAT/DOUBLE operands, INT128 vs INT64, text operands with exponent and 40-decimal strings, MIN_Int128 vs -0.5.
4. **core_0236_test.py**: I ran its script body through isql on both engines. The fix output matches `expected_stdout` exactly. On master all 10 statements before the last two fail, as its NOTES say.

Source-only change, runtime-only: nothing at prepare time touches `CVT2_compare`, so the identical plans and sqlda are what the source predicts as well as what I measured.

## Correctness of the code (src/jrd/cvt2.cpp)

- `cmp_rescaled` (cvt2.cpp:144-167) is right. The early return at `value1 > limit` only fires while at least one more `*10` is still pending, so the true value is above the type's maximum and so above `value2`. For the negative side, `-(MAX/10)` equals `MIN/10` for both 2^63 and 2^127 (neither is divisible by 10), and `lowLimit * 10` still fits. The equal-scale path (long vs int64 at the same scale) gives exactly what master gave, because `MIN(scale, scale)` is the own scale.
- Reading each operand at its own scale (lines 631-632, 710-711) can't overflow or round: an operand that reaches these branches is never wider than arg1's type. arg1 is the higher-priority dtype after the swap at cvt2.cpp:516, and text goes to `cmp_numeric_string` first.
- Int128: both implementations in src/common/Int128.h (ttmath, used on little-endian builds and the one tested here; and Abseil, used on big-endian builds per configure.ac:1195-1198) provide `operator>`, `operator==`, unary `-`, `operator*=(unsigned)` and `operator/(unsigned)`. The template only uses those. The Abseil build was not compiled or run in this review.
- The function-local `static const CInt128 limit(MAX_Int128 / 10)` (line 716) is the right choice over a file-scope static: `MAX_Int128` lives in another translation unit, so a file-scope static could hit the static-initialisation-order problem. It matches `Int128::div` (src/common/Int128.cpp:216-217).
- SMALLINT branch (lines 608-621): left alone, and the sweep agrees. SMALLINT vs NUMERIC(4,4) never overflows. Theory, not measured: a SMALLINT with a scale below -4 can only come from hand-edited legacy metadata, not from SQL.

## Findings

### should-fix (PR / follow-up, not code): the change turns an overflow into a wrong count on an index edge case
src/jrd/btr.cpp:4526 (`MOV_get_int64(tdbb, desc, scale)` rounds the search value to the column's scale; the root cause is there, outside this diff).
```sql
create table bx (v bigint); create index bx_v on bx (v);
insert into bx values (-922337203685477581); insert into bx values (5); insert into bx values (-9223372036854775808);
select count(*) from bx where v < cast(-922337203685477580.8 as numeric(18,1)) plan (bx index (bx_v));
select count(*) from bx where v < cast(-922337203685477580.8 as numeric(18,1)) plan (bx natural);
```
| | index plan | natural plan |
|---|---|---|
| master | `-numeric value is out of range` | `-numeric value is out of range` |
| fix | `1` (wrong) | `2` (right) |

The same rounding bug gives wrong counts on master already where no overflow is involved:
```sql
create table c1 (v numeric(18,1)); create index c1_v on c1 (v); insert into c1 values (0); insert into c1 values (1);
select count(*) from c1 where v < 0.01;   -- both engines: 0 (index); natural plan: 1
select count(*) from c1 where v > 0.96;   -- both engines: 0 (index); natural plan: 1
```
The PR states all of this accurately. A maintainer will still weigh "an error became a silently wrong answer", narrow as it is: only values within 10^k of the type's range limits. File ISSUE_INDEX with the `c1` reproduction before posting, and link it. That makes clear the wrong answer belongs to the index, not to this comparison.

### should-fix (PR text): the plan dependence also can't be avoided with an explicit PLAN
```sql
create table a (id int, n numeric(18,5)); create table b (id int, m numeric(18,2));
insert into a values (1, 1); insert into a values (2, 1.5);
insert into b values (1, 99999999999999.99); insert into b values (2, 1); insert into b values (3, 1.50);
select count(*) from a join b on a.n = b.m plan join (a natural, b natural);
select count(*) from a join b on a.n = b.m plan merge (sort (a natural), sort (b natural));
select count(*) from a join b on a.n <= b.m and a.n >= b.m;
```
- Both engines: the first two print `PLAN HASH ("PUBLIC"."B" NATURAL, "PUBLIC"."A" NATURAL)` and raise `-numeric value is out of range`. The user's `PLAN JOIN` / `PLAN MERGE` is replaced by a hash join.
- Third statement: master raises, fix answers `2`.

The PR already says the result now depends on the plan. It should add that a user can't pick the plan to get the answer: only rewriting the predicate (or an index on the other side) does. That is the first thing a maintainer will ask about. The hash-join keys belong in the separate ISSUE_HASH, as proposed, but file it before posting so the PR can link it.

### nit: cvt2.cpp:713, comment
`// The same as for int64 above` says what, not why. Something like `// As above: the rescaled value may not fit in 128 bits` reads on its own.

### nit: cvt2.cpp:138-142, 144, 631-632, 634-635, 638, 710-711, 717: lines over 80 columns
doc/README.coding.style says "Prefer to keep lines shorter than 80 chars". The changed lines run 85-93 columns at tab 4. The file already has 52 lines over 86, so this is only a preference, but the new comment block rewraps at 80 at no cost.

### nit: cvt2.cpp:149, 155-157, `lowLimit = -limit` plus the "Int128 has no operator <" comment
`Int128::div` (Int128.cpp:216-224) uses `MIN_BY10` / `MAX_BY10`. Passing a low and a high limit, or comparing in the same `>=`/`<=` shape, would match existing code and drop the comment. The current form is correct, so this is taste.

### nit: core_0236_test.py, `edge_less`
`select count(*) as edge_less from e where n > b;` is the flipped `>`, not a `<`. test.py calls the same query `edge-flipped`. Rename it, or use `where b < n`.

### nit: test coverage
Missing from both tests, and all pass on the fix (outputs in `t/fix2.out`):
- MIN_Int128 against a fraction: `cast(-170141183460469231731687303715884105728 as numeric(38,0)) < cast(-0.5 as numeric(38,1))` gives master overflow, fix `1`.
- A text operand that parses to INT128 at a large scale, so `cmp_numeric_string` lands in the 128-bit branch with a shift over 19: `cast(9223372036854775807 as bigint) > '0.0000000000000000000000000000000000000001'` gives master overflow, fix `1`.
- MIN_SINT64 equal/unequal to a fraction: `cast(-9223372036854775808 as bigint) = cast(-922337203685477580.8 as numeric(18,1))` gives master overflow, fix `0`.
- Nothing in either test pins down the "error → wrong count through the index" edge (the `bx` case). test.py prints it as INFO only. If ISSUE_INDEX is filed, test.py could assert the current value so a later index fix shows up.

## Siblings
- **Hash-join keys** (`CVT2_get_binary_comparable_desc` / the common key type). Same root cause, with the rescale done at prepare time. Separate issue, as the PR proposes; filing it first is the should-fix above.
- **Index search keys rounded to the column scale** (btr.cpp:4526, and the INT128 branch at :4315). A different root cause, pre-existing, now reachable where master used to overflow. Separate issue (above).
- **Prepare-time common types** (IN list `(2, 99999999999999, 0.00001)`, COALESCE, CASE, UNION, MAXVALUE). I measured these: they overflow on both engines. Type derivation, separate, correctly listed under "Not covered".
- **`dtype_quad` branch** (lines 649-658): same rescale, not reachable from SQL. Leaving it is fine. A core dev might ask for it to go through `cmp_rescaled` too, for symmetry, but there's no way to test it.
- **SMALLINT branch**: no overflow possible from SQL (sweep). Leaving it is right.
- DECFLOAT, DOUBLE and REAL branches compare without rescaling, so they don't share this bug. Measured: same answers on both engines.

## PR.md claims
| Claim | Result |
|---|---|
| `cast(1 as numeric(16,5)) < 99999999999999.99` overflows on master | holds (test.py `lt`) |
| 61 cases, 48 fail on master, all pass with the change | holds |
| Hash-join plans and key lengths are master's | holds (test.py `three-way-plan`, `key-*`) |
| `not exists`, an indexed join or `<= and >=` answer | holds (`le-ge`: master overflow, fix 2; indexed join answers on both in my data) |
| NUMERIC(18,1) rows 0 and 1: `v < 0.01` and `v > 0.96` find nothing through the index, one row each without it | holds on both engines |
| BIGINT index `v < -922337203685477580.8`: master overflow, fix one row short | holds (1 vs 2) |
| IN-list common type, coalesce, CASE, union, maxvalue still overflow | holds, all five |
| Subtraction and assignment still overflow; the WHEN handler no longer runs | holds |
| SMALLINT branch needs nothing | holds (sweep) |
| "Nothing that works on master changes" | holds: 0 of 38,460 answered comparisons changed; plans and sqlda identical |
| "a comparison costs what it did" | slightly overstated: equal scales are untouched, but different scales now go through the loop instead of a scaled read. The cost is about the same; "costs about what it did" would be accurate. |

Missing from PR.md:
- An explicit PLAN can't steer a mixed-scale equality join away from the hash join (finding above).
- The core_0236 test and its expected output. QA_LINE will presumably carry this.
- No mention that the Abseil (big-endian) Int128 build is untested. DEBUG_LINE/CI_LINE may cover this. If the CI has no big-endian job, say so.

## Housekeeping
I started no servers. Every isql I started exited on `quit;`. The one isql still running (pid 2489, `phoenix-engines/cpt-m`, a firebird-qa run) is not mine and I left it alone. No file outside `r2b/` was modified.

VERDICT: merge after fixes
