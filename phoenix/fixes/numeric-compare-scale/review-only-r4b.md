🐦‍🔥🌊 Review r4b: issue 567 compare-only change (src/jrd/cvt2.cpp) on top of #9439

Everything below was run embedded through isql on the four engines (ikr-m = master, ikr-fix = #9439 alone, ncs-only = this PR alone, cmb = this PR on #9439). Scripts and raw output are in /private/tmp/claude-501/s/708443145185/scratchpad/only-review4/r4b-work (gen.py/an.py = index sweep, gen2.py = scalar sweep, rep.sql = minimal repros, p1.sql = the #9439 interplay case).

## What I measured

- test.py: master 56 fail, ikr-fix 55 fail, ncs-only 3 fail (the three index lookups), cmb 72/72. Matches the PR text.
- Scalar comparison sweep, 49,115 statements: every pair of 16 exact types (SMALLINT through NUMERIC(38,38), with the edge values of each range), 13 text operands and NULL, both orders, `case when A < B then -1 when A = B then 0 when A > B then 1 else 9 end`. Checked against Python Decimal. cmb: 34,029 the same as ikr-fix, 15,086 overflow on ikr-fix and now answer, 0 wrong, 0 errors, 0 where ikr-fix gave a value and cmb gave a different one. The comparison itself is right.
- Index sweep, 31,840 statements: 17 column types (SMALLINT, NUMERIC(4,2), (4,4), INTEGER, (9,2), (9,9), BIGINT, (18,1), (18,2), (18,5), (18,18), (38,0), (38,2), (38,20), (38,38), DOUBLE, DECFLOAT(34)) x ascending, descending and compound (g, v) indexes plus a natural-plan control, x <, <=, =, >=, >, IN of two values, OR of two bounds, BETWEEN, with search values of 14 exact types near the rows and at the edges of their ranges. Checked against Decimal (exact columns) or cmb's natural plan (DOUBLE/DECFLOAT). 8,899 statements overflow on ikr-fix and answer on cmb; no statement that answers on ikr-fix answers differently on cmb; **45 statements that overflow on master and on ikr-fix give a wrong count on cmb** (finding 1).
- Prepare-time: the same 31,840 statements with `set planonly`, `set explain on`, `set sqlda_display on`: ikr-fix and cmb output identical byte for byte (527,910 lines).
- Timing: 5M NUMERIC(18,5) < NUMERIC(18,2) comparisons in PSQL, and the same at NUMERIC(38,x): ikr-fix 1.94 s / 1.96 s, cmb 1.98 s / 1.97 s. The PR's "timed the same" holds.
- core_0236 script through isql: master fails from the first statement; cmb and ncs-only give exactly the expected output.

## Findings

### 1. BLOCKER - the r3 blocker comes back through three older index bugs that #9439 doesn't fix

It's the same class as r3: where master raised "numeric value is out of range" on an indexed lookup, cmb gives a wrong count. In the index sweep that's 45 statements. All three causes are older index-key bugs that already give wrong answers on master in non-overflowing variants (so they're not this diff's bug), but this PR is what turns the overflowing variants into silent wrong answers, and the PR text says #9439 covers all of them. It doesn't. Minimal repro (rep.sql):

```sql
create table p1 (v bigint);  create index p1_v on p1 (v);
create table p2 (v bigint);  create index p2_v on p2 (v);
create table p3 (v numeric(4,2));  create index p3_v on p3 (v);
commit;
insert into p1 values (-9223372036854775808); insert into p1 values (-7); insert into p1 values (5);
insert into p2 values (0); insert into p2 values (922337203685477580); insert into p2 values (922337203685477581); insert into p2 values (9223372036854775807);
insert into p3 values (-0.07); insert into p3 values (0.05); insert into p3 values (327.67);
commit;
-- A: BIGINT index, INT128 search value at a fine scale
select count(*) a_idx from p1 where v <= cast(5 as numeric(38,25));
select count(*) a_nat from p1 where v <= cast(5 as numeric(38,25)) plan (p1 natural);
-- B: BIGINT index, NUMERIC(18,1) value near the INT64 limit
select count(*) b_idx from p2 where v >= cast(922337203685477580.0 as numeric(18,1));
select count(*) b_nat from p2 where v >= cast(922337203685477580.0 as numeric(18,1)) plan (p2 natural);
-- C: SMALLINT-based column (double key), INT128 search value at scale 38
select count(*) c_idx from p3 where v >= cast(-0.07 as numeric(38,38));
select count(*) c_nat from p3 where v >= cast(-0.07 as numeric(38,38)) plan (p3 natural);
```

| | master | #9439 alone | this PR alone | this PR on #9439 |
|---|---|---|---|---|
| A index / natural | out of range / out of range | out of range / out of range | 2 / 3 | **2** / 3 |
| B index / natural | out of range / out of range | out of range / out of range | 1 / 3 | **1** / 3 |
| C index / natural | out of range / out of range | out of range / out of range | 2 / 3 | **2** / 3 |

The same bugs on master with no overflow (after `delete from p1 where v < -7`, and with a scale the rescale survives):

| | master | cmb |
|---|---|---|
| `p1 where v <= cast(5 as numeric(38,25))` index / natural | 1 / 2 | 1 / 2 |
| `p2 where v = cast(922337203685477580.0 as numeric(18,1))` index / natural | 0 / out of range | 0 / 1 |
| `p3 where v >= cast(-0.07 as numeric(38,25))` index / natural | 2 / 3 | 2 / 3 |

Causes, from the source with both changes (/Users/mac/projects/phoenix-slots/ncs):
- A and B: src/jrd/btr.cpp:4312, `SSHORT scale = (matchScale && matchScale != irb_scale_approx) ? matchScale : desc->dsc_scale;`. A column scale of 0 (BIGINT, NUMERIC(18,0), NUMERIC(38,0)) reads as "no scale", so the key gets made at the search value's scale. In A, 5 at scale -25 doesn't fit INT64, and the overflow fallback at btr.cpp:4588 (`MAX_SINT64`) is about 9.2e-7 at that scale, not "infinity", so the upper bound cuts off 5. In B the key is made at scale -1 (9223372036854775800, -1), and `make_int64_key` doesn't give the same key as for the row's (922337203685477580, 0) this close to the INT64 limit. #9439 edits this exact line and gives `segment->scale` a value for every exact column (Retrieval.cpp:2123), so the 0 means "scale 0" now. That makes it the natural place to fix A and B: compare `matchScale` against a real "unset" marker instead of 0.
- C: an INT128 value at scale -38 (or -25) is converted to a double that isn't the double of the column value -0.07, so an inclusive bound misses the row. `double_key_rounded` only runs for excluded bounds (`roundSign != 0`), so `>=`/`<=`/`=` aren't covered.

Ways out, any one of them: fix A/B (and ideally C) in #9439 or in another PR that goes underneath this one, or file them as issues and say in this PR that master's overflow on these lookups becomes a wrong count until they're fixed. By the r3 bar, only the first one clears the blocker.

### 2. SHOULD-FIX - a statement that answers on #9439 alone answers differently on cmb (correctly), and the PR doesn't say so

```sql
create table n2 (v numeric(18,2)); create index n2a on n2 (v);
create table n2d (v numeric(18,2)); create descending index n2dd on n2d (v);
insert into n2 values (-92233720368547.76); insert into n2d values (-92233720368547.76);
select count(*) from n2  where v <  cast(-92233720368547.75808 as numeric(18,5));
select count(*) from n2d where v <  cast(-92233720368547.75808 as numeric(18,5));
select count(*) from n2  where v <= cast(-92233720368547.75808 as numeric(18,5));
```

master: 0, 0, out of range. #9439 alone: 0, 0, out of range. This PR alone: 0, 0, 1. cmb: 1, 1, 1. The natural plan gives 1 (cmb); exact arithmetic gives 1. So master and #9439 return a wrong 0 with no error. #9439's `key_rounded` (btr.cpp:7989-8029) calls `MOV_compare`, which overflows at the finer scale, takes the catch branch and leaves the bound excluded. With this PR the comparison answers, so the bound is included and the row comes back. The change is a fix, but it contradicts "Nothing that works on master changes" and needs a sentence in the PR plus a test case. It also makes part of #9439's comment stale: btr.cpp:8002-8004 says "comparing at the value's finer scale can overflow". After this PR that can't happen for two exact numerics, only for text and DECFLOAT. Worth updating in whichever PR lands second.

### 3. SHOULD-FIX - PR text claims that don't hold

- "Four independent reviews ... the only wrong counts were the index lookups above, which #9439 fixes": false, see finding 1 (45 of 31,840 here).
- "Nothing that works on master changes": false as worded, see finding 2. The accurate claim: no result master gave correctly changes, and no plan or described type changes.
- "Not covered" should name the index-key bugs from finding 1 the way it names #9438, with their issue numbers once filed.
- "with this change alone the three index lookups above fail": the text above describes two (the NUMERIC(18,1) `v < 0.01` and the NUMERIC(18,2) `v < 0.0000001`). The third is the `v > -0.0000001` mirror. Name it or say "three lookups like these".
- Checked and correct: #567's `cast(1 as numeric(16,5)) < 99999999999999.99` overflows on master; the FOR-loop wording (cmb: SQLSTATE 22003 "Integer overflow..." at col 125, master: 22003 "numeric value is out of range" at col 73); WHEN handler; hash join, `PLAN JOIN`, `PLAN MERGE` still overflow and the `<= and >=` rewrite answers 1; UNION and MAXVALUE still overflow; the NUMERIC(18,2) index example gives out of range / 1 / 2 on master / alone / on #9439; the 72 / 56 / 3 counts; plans and key lengths unchanged.

### 4. SHOULD-FIX - test coverage

- test.py and core_0236 have no case for findings 1 and 2. Once the underlying index bugs are fixed, add A, B and C (and a descending and a compound variant) to test.py. Add the n2 case from finding 2 now, since it's the one place where the PR changes a result master gave.
- test.py's index cases are ascending only, and the index columns are NUMERIC(18,1), NUMERIC(18,2) and BIGINT only. Not covered: descending or compound indexes, IN / OR / BETWEEN through an index, SMALLINT/INTEGER/NUMERIC(9,x) columns (double keys), INT128 columns, and text search values on an index. In my sweep the asc/desc/compound results always agreed, so one descending and one compound case would be enough as regression guards.
- core_0236_test.py has no indexed lookup at all, so it passes the same on this PR alone and on cmb. That's fine for #567, but its NOTES should say the index behaviour depends on #9439 and is tested there.

### 5. NIT - style (doc/README.coding.style)

- cvt2.cpp:138-167: tabs, braces and spacing are fine, and the comments say why. The other static helpers in this file (QUAD_COMPARE, cmp_numeric_string) carry the `/****** name / Functional description ******/` header block; cmp_rescaled has a free-form comment. Either is accepted in newer code, but matching the file's own helpers is the safer choice.
- cvt2.cpp:151 `for (int shift = ...)`: the style doc asks for the abstract types (`SSHORT` here, which also matches the scale parameters).
- cvt2.cpp:716 `static const CInt128 limit(MAX_Int128 / 10);`: a function-local static, initialised on first use after MAX_Int128 exists, so there's no init-order problem; it costs a guard check per call. Fine as is. A file-scope constant isn't safe here because of cross-TU init order, so the local static is the right choice. No change needed, mentioned only because a maintainer will ask.
- Template correctness checked: `>`, `==`, unary `-`, `*=` (unsigned) exist on both Int128 implementations (Int128.h abseil branch lines 137-203, ttmath branch 460-498). The `*= 10` never overflows because of the guard; the bounds work for both signs, including MIN (the (MAX/10+1)*10 step goes past MIN as well as MAX).

### 6. Siblings with the same root cause

- dtype_quad branch (cvt2.cpp:649-657): same MIN-scale rescale, unreachable from SQL. Leaving it is right; one line in the PR (already there) is enough.
- dtype_short branch (cvt2.cpp:608-622): can't overflow (32767 x 10^4 fits SLONG); confirmed by the scalar sweep (no errors for any SMALLINT pair). Nothing needed.
- Hash-join keys, IN-list/UNION/MAXVALUE common type: still overflow on cmb, as the PR says. Separate (type derivation, not comparison); correctly left out.
- The index-key bugs in finding 1: separate root cause (key building, not comparison), but they decide whether this PR can merge, so they belong underneath it, either in #9439 (A/B sit on the line #9439 already edits) or in their own PR.

VERDICT: merge after fixes
