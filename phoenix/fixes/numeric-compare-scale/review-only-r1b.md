# Review r1b: issue 567, `CVT2_compare` rescaling (fix tree `ncs` at f12a6c2a7e against master `ncs-m` at cfe5b4e429)

## Summary

The change is correct and doesn't touch anything that works today. I measured it on both engines (embedded isql, dialect 3). Every comparison that answers on master gives the same answer on the fix. Every comparison that overflowed on master now gives the exact right answer. Plans, `sqlda_display` types and errors from everything else are the same. I found no blocker. What's left: the PR text should spell out that results now depend on the plan (the hash-join gap), the tests miss a few paths that reach the new code, and there are small code nits.

## How it was measured

Everything is in `/private/tmp/claude-501/s/708443145185/scratchpad/only-review/r1b/`.

1. **`test.py` on both engines.** Master: 12 passed, 39 failed. Fix: 51 passed, 0 failed. The PR's "39 fail / all 51 pass" holds.
2. **Every pair of types, exhaustively (`pairs.py`).** 20 types: SMALLINT, NUMERIC(4,2), (4,4), INTEGER, (9,2), (9,9), BIGINT, (18,1), (18,2), (18,5), (18,17), (18,18), (38,0), (38,1), (38,10), (38,37), (38,38), VARCHAR, DOUBLE, DECFLOAT. Each type holds its edge values: max, min, max/10, max/10+1, the negatives of those two, 0, ±1, 10^s and 5. Every ordered pair of rows is compared in PSQL (`x < y`, `x = y`, `x > y`, nested loop, no hash), with a `when any` catch per row.
   - 38,025 comparisons in total.
   - Master: 9,000 `ERR`. Fix: 0 `ERR`.
   - The diff between the engines is only `ERR->-1` (4,500) and `ERR->1` (4,500). No value that master returned changes.
   - Every exact-typed result on the fix matches Python `Decimal`. The only 8 "mismatches" are varchar-vs-varchar, which compare lexically on both engines, as expected.
   - SMALLINT/NUMERIC(4,x) pairs: no `ERR` on master either (490/44/490). The PR's claim that the SMALLINT branch needs nothing holds.
3. **Other statement shapes (`probe.sql`, `set sqlda_display on`, `set explain on`).** Covered: simple CASE, DECODE, NULLIF, IS [NOT] DISTINCT FROM, a COMPUTED BY column, UPDATE OR INSERT … MATCHING, MERGE, RANGE window frames, IN lists of 2 and 23 items, NOT IN, MAXVALUE/MINVALUE, PSQL `WHEN` handlers, INT128 against INT64, DOUBLE, DECFLOAT, UNION, DISTINCT, ALL, an index range scan and STARTING WITH.
   - Every difference in the diff is an error on master turning into a value on the fix.
   - No plan line and no described type differs.
4. **Plans (`plan.sql`, `big.sql`, with up to 1,500 rows a side).** `set plan on` output is identical on both engines.
5. **Scales past 38 (`scale2.sql`).** INT128 at scale -54 (three NUMERIC(18,18) multiplied) compared with 1 and with -1e37. Master overflows; the fix answers correctly (`LT_ONE 1`, `GT_NEG 1`).
6. **Cost (`perf.sql`).** 1M rows, `n < m` with different scales and `n < s` with the same scale, INT64 and INT128, each run twice. Master: 0.39–0.44 s / 0.34–0.37 s / 0.41–0.44 s. Fix: 0.39 s / 0.32–0.33 s / 0.42 s. No measurable change.
7. **The firebird-qa script `core_0236_test.py`, run through isql.** On the fix the output matches `expected_stdout` (allowing for the whitespace substitution). On master all 12 statements fail, as its NOTES say. There is no `core_0236_test.py` in firebird-qa `origin/master` yet, so there's no name clash.

## Correctness of the code (reasoned, then confirmed by 2 and 5)

- **INT64 limit.** `limit = MAX/10`. If `value1 > limit`, then `value1*10 >= 10*limit+10 > MAX >= value2`. If `value1 < -limit`, then `value1*10 <= -(10*limit+10) < MIN`, because 2^63 and 2^127 aren't multiples of 10, so it never lands exactly on MIN. Otherwise `value1*10` fits. The early return is sound for both types, and it never multiplies past the range.
- **Same values as before.** The side with more decimals is read at its own scale. The other side was only ever multiplied up, never rounded, before or after the change. So the fix can only turn an overflow into an answer.
- **Who reaches the branches.** By `CVT2_compare_priority`, the INT64 branch sees only short, long, int64 or text on the other side (text goes to `cmp_numeric_string`, which recurses with an exact descriptor). The INT128 branch sees those plus quad. DOUBLE and DECFLOAT outrank both and don't change.
- **Int128 operators.** The template uses only `>`, `==`, unary `-` and `*=(unsigned)`. Both Int128 implementations have all four: ttmath (little-endian, what was built here) and Abseil (`FB_USE_ABSEIL_INT128`, big-endian only, from configure.ac:1196).
- **Static local.** `static const CInt128 limit(MAX_Int128 / 10)` follows the `MAX_BY10` pattern already in `Int128.cpp:217/510`. It's initialised on first call, after `MAX_Int128` exists.

## Findings

### should-fix 1: the PR doesn't say that results now depend on the plan (PR.md "Not covered")

The hash-join gap is listed, but not what it means for a user. On the fix, the same predicate answers or raises depending on which plan the optimizer picks. On master it raised everywhere, which was at least consistent. The cause is the same MIN-scale rule, kept in `CVT2_get_binary_comparable_desc` (src/jrd/cvt2.cpp:226-229, called from Optimizer.cpp:3444).

Leaving that as a separate issue is reasonable: it's a different mechanism (the key gets a cast type) and it touches plans. But the PR should show these pairs and link the follow-up issue once it's filed.

```sql
create table a (id int, n numeric(18,5));
create table b (id int, m numeric(18,2));
insert into a values (1, 1); insert into a values (2, 1.5);
insert into b values (1, 99999999999999.99); insert into b values (2, 1); insert into b values (3, 1.50);
select count(*) from a where exists (select * from b where b.m = a.n);      -- PLAN HASH (A NATURAL, B NATURAL)
select count(*) from a where not exists (select * from b where b.m = a.n);  -- PLAN (B NATURAL) / (A NATURAL)
select count(*) from a join b on a.n <= b.m and a.n >= b.m;                 -- PLAN JOIN (A NATURAL, B NATURAL)
select count(*) from a join b on a.n = b.m;                                 -- PLAN HASH (B NATURAL, A NATURAL)
```

| statement | master | fix |
|---|---|---|
| EXISTS | 22003 numeric value is out of range | 22003 numeric value is out of range |
| NOT EXISTS | 22003 out of range | `NOT_EXISTS_CNT 0` |
| `<=` and `>=` | 22003 out of range | `JOIN_LT 2` |
| `=` | 22003 out of range | 22003 out of range |

So on the fix, `a.n = b.m` raises while the equivalent `a.n <= b.m and a.n >= b.m` answers 2, and EXISTS raises while NOT EXISTS answers. Adding an index on `b.m` didn't move the `=` join off HASH here. Outer joins and MERGE use a nested loop in this build, so they answer at any size (the 1,500-row LEFT JOIN gives 1501). Inner joins and semi-joins are the ones exposed.

### should-fix 2: tests miss paths that reach the changed code (test.py, core_0236_test.py)

Each of these flips from error to answer on the fix (probe.sql outputs below) and none is pinned:

- simple CASE: `case cast(1 as numeric(18,5)) when 99999999999999.99 then 'a' else 'b' end`. Master 22003; fix `b`.
- DECODE: `decode(cast(1 as numeric(18,5)), 99999999999999.99, 'a', 1, 'one', 'c')`. Master 22003; fix `one`.
- NULLIF, both orders. Master 22003; fix `1.00000` and `99999999999999.99`.
- `is distinct from` / `is not distinct from`. Master 22003; fix `1` / `0`.
- COMPUTED BY `iif(n < 99999999999999.99, 1, 0)`. Master 22003; fix `X 1`.
- `update or insert into b (id, m) values (7, cast(1 as numeric(18,5))) matching (m) returning id, m`. Master 22003; fix `ID 7, M 1.00`.
- The behaviour change the PR itself announces, a PSQL handler that no longer fires:

  ```sql
  execute block returns (r varchar(20)) as
  declare x numeric(18,5) = 1; declare y numeric(18,2) = 99999999999999.99;
  begin r = 'compared';
    begin if (x < y) then r = 'less'; else r = 'notless';
      when sqlcode -802 do r = 'caught -802'; end
    suspend; end
  ```

  Master: `R caught -802`. Fix: `R less`. Pin it, so the change is deliberate and visible.
- An INT128 comparison with a scale difference above 38, so the loop runs past the type's digit count: `iif(cast(0.00000000000000001 as numeric(18,18)) * cast(0.00000000000000001 as numeric(18,18)) * cast(0.00000000000000001 as numeric(18,18)) < 1, 1, 0)`. Master 22003; fix `1`.
- A control for the untouched SMALLINT branch, e.g. `cast(32767 as smallint) > cast(0.9999 as numeric(4,4))`. Answers on both.

### nit 1: the reversed comparison needs a why (src/jrd/cvt2.cpp:154)

`if (lowLimit > value1)` reads backwards. It's written that way because `Int128` has no `operator<`. Say so in a comment, or a reader will "fix" it to `value1 < lowLimit` and break the INT128 instantiation.

### nit 2: the function comment talks about a/b (src/jrd/cvt2.cpp:138-142)

The comment says "a<b", but the parameters are `value1`/`value2`. Lines 138-141, 634 and 636/715 run past 80 columns; README.coding.style says "prefer", so this is cosmetic. It would read more simply as one sentence of contract plus the limit rationale.

### nit 3: sibling, `dtype_quad` (src/jrd/cvt2.cpp:652)

It keeps the MIN-scale rescaling. SQL can't produce quad descriptors, so leave it, but the PR could say it was looked at.

### nit 4: sibling, prepare-time common types (not this fix)

The PR's "Not covered" list is accurate. On both engines, `maxvalue(cast(1 as numeric(18,5)), 99999999999999.99)` and `select n from a union select m from b` (n NUMERIC(18,5), m holding 99999999999999.99) raise 22003. `minvalue(...)` answers on the fix, because the smaller value fits the derived type. That's type derivation, a separate issue.

RANGE frames (`order by n range between 99999999999999.99 preceding ...`) raise on both. The frame arithmetic overflows there, not the comparison, so they're correctly out of scope.

### nit 5: PR.md, "Testing" can't be checked

The 11,078-statement and 2,970-join sweeps aren't among the files a maintainer gets. Link the script and its two outputs, or trim the claim to what the linked test shows. Also check the fork link: `tree/phoenix/phoenix/fixes/numeric-compare-scale` doubles `phoenix`. I couldn't verify it offline.

My own sweep (38,025 comparisons, plans and sqlda) supports the claim "nothing that works on master changes".

### nit 6: PR.md doesn't mention the Abseil Int128 path

Only the ttmath path was built and run. The Abseil path is used on big-endian builds only, and nobody built it. The template uses only operators that path has, so the risk is low, but it's worth a line.

## PR.md claims, checked

| claim | result |
|---|---|
| `cast(1 as numeric(16,5)) < 99999999999999.99` overflows on master and the domain rejects `1.00` | Holds (test.py `lt`, `567-insert`). |
| Equal scales take the old path; costs unchanged | Holds (the code; perf.sql shows no difference). |
| Subtraction and assignment still overflow | Holds (`subtract-overflows`, `store-too-big`, QA last two). |
| A WHEN handler that caught this won't run any more | Holds (master `caught -802`, fix `less`). Untested, see should-fix 2. |
| SMALLINT branch needs nothing | Holds (pairs sweep: no master `ERR` among short types). |
| Hash joins, IN/EXISTS/ANY via hash still overflow | Holds (test.py INFO lines identical on both engines). Missing what it means for users, see should-fix 1. |
| The IN-list common type, coalesce/case/union/maxvalue still overflow | Holds for the forms tested (union, maxvalue, `in (2, 99999999999999, 0.00001)`). Simple CASE/DECODE comparisons now answer; only CASE *results* need a common type. |
| 39 fail on master, all 51 pass with the fix | Holds. |
| No plan or described type changes | Holds in every probe here. |

VERDICT: merge after fixes
