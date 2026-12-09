# Review r1a: Fix #567, `CVT2_compare` rescaling (f12a6c2a7e on cfe5b4e429)

Engines: master `ncs-m` (cfe5b4e429), fix `ncs` (f12a6c2a7e). Everything ran embedded through isql, one database per engine, under `r1a/run/`. `fix.diff` matches `git diff cfe5b4e429 -- src` in the fix tree exactly.

## What I measured

| Check | Result |
|---|---|
| `test.py` | master 12 pass / 39 fail, fix 51 / 0. The 17 NOT_COVERED lines overflow on both. Matches the PR. |
| firebird-qa `core_0236_test.py` script, run through isql | fix output equals `expected_stdout` exactly. Master fails all 12 statements, matching the test's NOTES. No existing `core_0236_test.py` in firebird-qa master. |
| Oracle sweep, `scripts/sweep.py`: 17 exact types (SMALLINT, INTEGER, BIGINT, NUMERIC(4,2)/(4,4)/(9,2)/(9,9)/(18,1)/(18,2)/(18,5)/(18,17)/(18,18)/(38,0)/(38,1)/(38,19)/(38,37)/(38,38)) × edge values (max, min, max/10, max/10+1 ulp, their negatives, 0, ±1 ulp, ...) plus 6 VARCHAR operands. 51,493 pairs, `<`, `=` and `>` each, checked against Python `Decimal` | 36,763 identical on both engines, 14,730 overflow on master and answer on fix, **0 other differences, 0 wrong answers on fix, 0 errors on fix**. |
| Index sweep, `scripts/idxsweep.py`: 9 indexed column types holding their own edge values, filtered by every value above with `< = > >= <=`, forced `INDEX` plan and forced `NATURAL` plan. 20,430 queries | 11,818 identical, 8,612 overflow on master and answer on fix, 0 other differences. Natural plans: 0 wrong. Index plans: 55 of the new answers are **wrong** (finding 1, a pre-existing index bug, not this code). |
| Described types and plans (`set sqlda_display on`, `set explain on`): constant and column compares, hash/nested/three-way joins, IN/EXISTS subqueries, string keys, MAXVALUE, COALESCE, CASE, UNION, IN list, DISTINCT | byte-identical apart from overflow turning into rows. Expected: the diff doesn't touch DSQL or `CVT2_get_binary_comparable_desc`. |
| Newly answering paths, each overflows on master and answers correctly on fix | simple CASE, DECODE, NULLIF, IS DISTINCT FROM, IN list (`1 in (99999999999999.99, 1.00)`), an INT128 index, BIGINT vs NUMERIC(18,18) with an index and without, exponent strings (`< '1E20'`, `= '1.5e1'`), INT128-range strings vs NUMERIC(38,38). |
| Still overflows on both (as the PR says) | hash join, `PLAN MERGE` (becomes a hash join in 6.0), MAXVALUE/COALESCE/CASE/UNION/IN-list common types, RANGE window frame offset (that's arithmetic). |
| Speed: 6M different-scale compares in PSQL, runs alternated | master 2.89/2.91/2.83/2.62 s, fix 2.74/2.59/2.86/2.77 s. No measurable change. |

By reading the code: the INT64 branch only sees SHORT/LONG/INT64/text as arg2 (compare priority ≤ 10, text goes to `cmp_numeric_string` first). The INT128 branch also sees QUAD. Reading each value at its own scale just loads the raw value, so the new code can't raise where master didn't. Where master didn't overflow, the multiply-by-10 loop does exactly what `adjustForScale` did. Past `MAX/10` the sign decides, which is right because the rescaled value would be outside the other operand's whole range. `MIN_SINT64/10 == -(MAX_SINT64/10)`, and the same holds for Int128, so `lowLimit = -limit` is exact. The operators used (`>`, unary `-`, `*= unsigned`, `==`) exist in both the abseil and the ttmath `Int128` (Int128.h:137-203, :460-498). I couldn't run a ttmath (Windows) build here, so the fork's Windows CI is the evidence for that platform.

## Findings

### 1. should-fix (PR text, plus a separate issue): through an index, some of the new answers are wrong, because of a pre-existing index-key bug
Not caused by this diff. Index lookups appear to key the search value at the column's scale, rounding it, and then apply the strict bound. Master returns wrong rows for ordinary values too. Where master overflowed because a far-away row was re-checked by the boolean, the fix now returns a wrong count instead of an error. The PR says "1,707 that overflow on master now answer", and a maintainer will read that as "now answer correctly". 55 of the 8,612 index-plan answers in my sweep are wrong, and every natural-plan answer is right.

```sql
create table c (v numeric(18,1)); create index c_v on c (v);
create table bb (v bigint); create index bb_v on bb (v);
commit;
insert into c values (0); insert into c values (1);
insert into bb values (-922337203685477581); insert into bb values (5); insert into bb values (-9223372036854775808);
commit;
select count(*) idx_small from c where v < 0.01 plan (c index (c_v));
select count(*) nat_small from c where v < 0.01 plan (c natural);
select count(*) bb_idx from bb where v < cast(-922337203685477580.8 as numeric(18,1));
select count(*) bb_nat from bb where v < cast(-922337203685477580.8 as numeric(18,1)) plan (bb natural);
```

| | master | fix |
|---|---|---|
| IDX_SMALL (expected 1) | 0 | 0 |
| NAT_SMALL | 1 | 1 |
| BB_IDX (expected 2) | `-numeric value is out of range` | **1** |
| BB_NAT | `-numeric value is out of range` | 2 |

The fix shouldn't fix this, since the root cause is index key composition. The PR should name it under "Not covered" with the repro, and the bug needs its own issue. I couldn't find an existing upstream one (`gh search` came back empty, so check by hand), and nothing in `phoenix/triage/LOG.md` matches it. It looks like a relative of #7145 and #9391 (values cast to the column's type). Also add it to `test.py` NOT_COVERED as an INFO line.

### 2. nit (PR text): say the outcome now depends on the plan
`select count(*) from a join b on a.n = b.m` still overflows (hash join). On the fix, `... on a.n = b.m or 1=0` (nested loop) answers 2, where master overflowed. An indexed equality join answers on both. The PR says this in effect ("an equality join without an index still overflows"), but adding "so the same predicate can answer or overflow depending on the plan" saves a maintainer from finding it.

### 3. nit: src/jrd/cvt2.cpp:138-141, comment wording
"Return (-1, 0, 1) if a<b, a=b, or a>b" names `a`/`b`, but the parameters are `value1`/`value2`, so write "value1 < value2". The rest of the comment says why, which is good.

### 4. nit: src/jrd/cvt2.cpp:153, `if (lowLimit > value1)`
This reads backwards next to `value1 > limit`. The reason is that `Int128` has no `operator<`. Either say so in four words or use `value1.compare(lowLimit) < 0`-style for both. Otherwise the next reader will "fix" it.

### 5. nit: src/jrd/cvt2.cpp:632-645 and :711-719, the equal-scale special case is redundant
`cmp_rescaled` with equal scales skips the loop and does the plain compare. Calling it unconditionally drops the `if` and the duplicated tail in the INT64 branch. Keeping the old path is defensible ("equal scales untouched"), so take it or leave it.

### 6. nit: src/jrd/cvt2.cpp:636-637 vs :715, formatting
The INT64 call is wrapped and the INT128 call is left at 99 columns. The file already has long lines, but the two sibling calls should match. Int128.cpp:217/510 names the same constant `MAX_BY10`. Using that name here makes the link obvious.

### 7. nit (siblings), named so the maintainer sees they were considered
- `dtype_quad` branch (cvt2.cpp ~650): same `MIN(scale)` pattern. QUAD isn't reachable from SQL, so leave it.
- SMALLINT branch: correct as the PR argues. The sweep's SMALLINT/NUMERIC(4,2)/(4,4) pairs never overflow on either engine.
- Hash-join keys (`CVT2_get_binary_comparable_desc`, Optimizer.cpp:3444): same root cause, separate change (plan risk is documented). Recommend opening that follow-up issue and linking it from the PR.
- DSQL common-type derivation (IN list, COALESCE, CASE, UNION, MAXVALUE): a different root cause, correctly left out.
- Index key rounding (finding 1): different root cause, pre-existing.

### 8. nit (tests)
- `test.py` has no case comparing SMALLINT-backed values of different scales (only key-length cases), and nothing for DECODE / simple CASE / NULLIF / IS DISTINCT FROM / an INT128-range string. All of these pass on the fix, measured above. One or two lines would pin them.
- Add finding 1's `bb_idx` and `idx_small` to NOT_COVERED as INFO.
- `core_0236_test.py` is fine. `version('>=6.0')` is right for master. Change it if a backport is wanted.

## PR text check
- "fails with numeric value is out of range on its own": true, measured.
- "Equal scales take the old path, nothing is widened, costs what it did": true, timing shows no difference.
- "Subtraction and assignment still overflow": true (`subtract-overflows`, `store-too-big`, QA test tail).
- "A PSQL WHEN block that caught this overflow won't run any more": true by construction.
- "SMALLINT branch needs nothing": true, measured.
- Hash joins / IN / EXISTS / ANY still overflow, key lengths and plans are master's: true (test.py INFO lines, explain outputs identical).
- Common types (IN list, COALESCE, CASE, UNION, MAXVALUE) still overflow: true, measured.
- "On master 39 fail; with the change all 51 pass": true.
- "Nothing that works on master changes ... no plan or described type changes": consistent with my 51,493 + 20,430-statement sweeps and the sqlda/explain spot checks. I didn't rerun the author's 11,078 / 2,970 sweeps.
- Missing: finding 1 (some new answers are wrong through an index, pre-existing cause), and finding 2's plan-dependence sentence.
- Title "Fix #567 - ..." follows upstream convention. The body says it adds no DDL check, which is right for an issue whose title asks for one.

No blockers. The code is correct on every descriptor combination I could reach, and it changes nothing that runs on master. What's left is PR text, comments and test lines.

VERDICT: merge after fixes
