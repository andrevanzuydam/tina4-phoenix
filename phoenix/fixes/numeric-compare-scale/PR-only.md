# Pull request draft - not posted

**Title:** Fix #567 - Precision and scale are not checked in domain definition [CORE236]
**From:** `andrevanzuydam/tina4-phoenix:fix/numeric-compare-scale-only` (`TIP`, on `cfe5b4e429`) **into** `FirebirdSQL/firebird:master`

---

Fixes #567.

The domain in #567 is valid, the comparison is what fails. When two exact numerics of different scales are compared, both are rescaled to the smaller scale first, so a big value with few decimal places overflows: `cast(1 as numeric(16,5)) < 99999999999999.99` fails with "numeric value is out of range" on its own, and the domain's CHECK rejects every insert, even `1.00`. This fixes the comparison and adds no DDL check, so a CHECK or domain like this one, which rejected every non-NULL value, will now accept them.

## The change

`CVT2_compare`, INT64 and INT128 branches: when the scales differ, each value will be read at its own scale and the one with fewer decimal places will be multiplied up to the other's. If it leaves the type's range on the way, it is out of the other value's range too, so its sign decides. Equal scales take the old path and nothing is widened, so a comparison costs about what it did (5M and 6M comparisons in PSQL timed the same on both builds).

Subtraction and assignment still overflow, since there the result really doesn't fit. A PSQL `WHEN` block that caught this overflow won't run for it any more, as the comparison now has an answer, and a FOR loop such as `for i = 1 to 99999999999999.99 by 50000000000000` with a NUMERIC(18,5) `i` now fails on the increment with "Integer overflow" instead of on the bound with "numeric value is out of range" (the same SQLSTATE). The SMALLINT branch needs nothing: its scale stays within 4 places, and 32767 x 10^4 fits the 32-bit value it compares in.

## Not covered

- **Hash joins.** A hash join casts both keys to one common type before it compares anything, so an equality join without an index still overflows as it does on master: `a join b on a.n = b.m` with NUMERIC(18,5) and NUMERIC(18,2), and IN, EXISTS and ANY subqueries the optimizer turns into a hash join. INT64, INT128 and string keys alike. An explicit `PLAN JOIN` or `PLAN MERGE` is turned into the hash join too, so only rewriting the condition (`a.n <= b.m and a.n >= b.m`) gets the answer. The answer already depended on the plan on master, where an indexed join answers; now nested loops, outer joins and NOT EXISTS answer as well, and only the hash join raises. I tried widening the key type, and it changed the plan of three-way joins that work today (`PLAN HASH (A, B, C)` became `PLAN HASH (A, HASH (B, C))`), so hash-join keys go in a separate issue: ISSUE_HASH.
- **Index lookups.** An index lookup on a NUMERIC(18,x) or BIGINT column rounds the search value to the column's scale, an older bug that's on master too: with NUMERIC(18,1) rows 0 and 1 and an index, `v < 0.01` and `v > 0.96` find nothing; without the index they find one row each. **Where master raised an overflow on such a lookup, this change gives the index's wrong count instead**, with the optimizer's own plan and ordinary values: a NUMERIC(18,2) index holding -1000000000000.00, 0 and 1000000000000.00 gives 1 for `v < 0.0000001` and `v > -0.0000001`, where the natural plan gives 2; master raised on all of them. `<=`, `>=` and BETWEEN are right, and INT128 indexes give the same answer as on master. The index fix is ISSUE_INDEX. DECISION_INDEX
- **Common types derived at prepare time**: `x in (2, 99999999999999, 0.00001)`, `union` and `maxvalue` of NUMERIC(18,5) and 99999999999999.99 still overflow, because the derived type can't hold the value. That's type derivation rather than comparison.
- The `dtype_quad` branch has the same rescale, but SQL doesn't produce quad values, so I left it.

## Testing

72 cases through isql ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/blob/phoenix/phoenix/fixes/numeric-compare-scale/test.py)): #567's insert and the same domain as NUMERIC(38,5); the comparison both ways round and both signs; columns, an index, a partial index, a table CHECK, a COMPUTED BY column and PSQL (an IF, a FOR range loop and a WHEN handler); nested loop, left and full joins, NOT EXISTS and ALL subqueries, MERGE, UPDATE OR INSERT ... MATCHING; simple CASE, DECODE, NULLIF, IS [NOT] DISTINCT FROM, MINVALUE; against a string; the edges of the 64-bit and 128-bit ranges against fractions, a string with 40 decimal places and an INT128 value at scale -54; INTEGER against NUMERIC(9,x), which never overflowed; and subtraction and storing a too-big value, which must still raise. On master 55 fail; with the change all 72 pass. Hash-join plans and key lengths are master's, and the index lookups above are pinned at today's counts.

Nothing that works on master changes. [11,078 statements](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/numeric-compare-scale/sweep) compare every pair of 15 numeric types (SMALLINT to NUMERIC(38,10), DECFLOAT, DOUBLE, VARCHAR) through nested loops, hash joins, subqueries, indexes, IN lists, CASE, UNION and aggregates, with `set explain on` and `set sqlda_display on`: 1,707 that overflow on master now answer, the only other change is a row that's there because the issue's insert now works, and no plan or described type changes. 2,970 three-way joins over 11 types, with `set explain on`, give output identical to master's byte for byte. Four independent reviews checked between 32,041 and 59,640 value pairs each against Python's Decimal: every new answer is right, no answer master gave changed, and the only wrong counts are the index lookups above. All of this ran on little-endian builds. Int128 has a second implementation for big-endian ones; the template uses only operators both have, but I didn't build it.

firebird-qa: a new test, `tests/bugs/core_0236_test.py`, is drafted on [my fork](https://github.com/andrevanzuydam/firebird-qa/tree/fix/core-0236-test-only); it fails on master and passes with this change. The 467 tests on numerics, domains, data types, literals and the optimizer fail the same 10 on master and with this change, plus core_0236 on master. Full suite (3,258 tests, same firebird-qa checkout): master fails 82 and 1 error, this change 80 and the same error; the two that failed only with the change (core_2966, core_4880) behave the same on both when run alone.

Debug build (Linux arm64, gcc, `--enable-developer`): the sweeps and the test script raise no assert. One statement in the sweep, an indexed NUMERIC(18,18) column with an IN list of DECFLOAT values, trips `tdbb_bdbs[n] == NULL` (tdbb.h 237) on master's debug build too.

The fork's CI: CI_LINE

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
