# Pull request draft - not posted

> **Superseded** by [PR-only.md](PR-only.md), the compare-only split (2026-12-09).
>
> **Do not post.** Round 6 of the gate review found the hash-join half changes plans of working three-way joins (see GATE-2026-12-09.md). The text below describes that version.

**Title:** Fix #567 - Precision and scale are not checked in domain definition
**From:** `andrevanzuydam/tina4-phoenix:fix/numeric-compare-scale-pr` (`TIP`, one commit; the working history is on `fix/numeric-compare-scale`) **into** `FirebirdSQL/firebird:master`

---

Fixes #567.

The domain in #567 is valid, the comparison is what fails: comparing two exact numerics of different scales rescaled both to the smaller scale, and a big value with few decimal places overflowed. `cast(1 as numeric(16,5)) < 99999999999999.99` fails with "numeric value is out of range" on its own, so the CHECK rejects every insert, even `1.00`. This fixes the comparison and adds no DDL check.

## The change

`CVT2_compare`, INT64 and INT128 branches: when the scales differ, each value is read at its own scale and the one with fewer decimal places is multiplied up. If it leaves the type's range on the way, it's out of the other value's range too, so its sign decides. Same scales take the old path. Nothing is widened, so mixed-scale comparisons cost what they did (measured on a 2M-row scan: within noise).

`CVT2_get_binary_comparable_desc`, used for hash-join keys (equi-joins, IN and EXISTS subqueries): the common type is the wider operand's type at the smaller scale, so the other key could overflow in its cast. When the rescaled operand's type range can overflow the common type, the key moves to the next wider type (SMALLINT to INTEGER, INTEGER to BIGINT, BIGINT to INT128).

That second part changes what `set explain on` shows for joins that work today. A descriptor carries no precision, so the decision goes by the type's range, not the declared digits, and every equi-join between two exact columns of the same width and different scales gets the wider key: SMALLINT = NUMERIC(4,1) goes from 2 to 4 bytes, INTEGER = NUMERIC(9,2) from 4 to 8, BIGINT = NUMERIC(18,2) and NUMERIC(18,2) = NUMERIC(18,4) from 8 to 16. Where only one side used to be cast, both are now. A key that can't overflow keeps its size (INTEGER = NUMERIC(18,4) stays 8). Results, plans and described types don't change. The 16-byte key cost about a fifth on a 2M x 1,000 row hash join in one measurement and nothing measurable on a 1M x 1M one. The other way would be a key cast that treats overflow as "no match" in HashJoin and keeps the old size - more code, so I went with widening; happy to change it if you prefer.

Subtraction and assignment still overflow, since there the result really doesn't fit. A PSQL `WHEN` block that caught this overflow won't run for it any more, as the comparison now has an answer. The SMALLINT branch needs nothing: its scale stays within 4 places, and 32767 x 10^4 fits the 32-bit value it compares in.

## Not covered

- A hash-join key whose common type is INT128 has no wider type to move to: any equi-join, IN or EXISTS between NUMERIC(38,x) and another exact type of a different scale (`numeric(38,0) = numeric(18,2)`, `numeric(38,0) = numeric(38,2)`) still overflows once a value doesn't fit. On master `<` on the same columns overflowed too; now it works, so the answer depends on the plan. The fix there is a key cast that treats overflow as "no match", which is HashJoin's business rather than this one.
- A hash join between an exact number and a string casts the string to the number's key type, so `numeric(18,5) = varchar` holding '99999999999999.99' still overflows, as it does on master; the scalar comparison works now.
- Common types derived at prepare time: `x in (2, 99999999999999, 0.00001)`, `coalesce`, `case`, `union` and `maxvalue` of NUMERIC(18,5) and 99999999999999.99 still overflow, because the derived type can't hold the value. That's type derivation rather than comparison, so I left it for a separate issue.

## Testing

63 cases through isql ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/numeric-compare-scale)): #567's insert and the same domain as NUMERIC(38,5); the comparison both ways round and both signs; columns, an index, a partial index, a table CHECK and PSQL (an IF and a FOR range loop); hash, left and full joins with NULL keys, IN, EXISTS, ANY and ALL subqueries, MERGE; against a string; the edges of the 64-bit and 128-bit ranges; hash-key lengths; and subtraction and storing a too-big value, which must still raise. On master 55 fail; with the change all 63 pass.

Nothing that works on master changes: 11,078 statements comparing every pair of 15 numeric types (SMALLINT to NUMERIC(38,10), DECFLOAT, DOUBLE, VARCHAR) through nested loops, hash joins, subqueries, indexes, IN lists, CASE, UNION and aggregates, with `set explain on` and `set sqlda_display on`, run on master and with the change. QA_SWEEP

firebird-qa: QA_LINE

Debug build: DEBUG_LINE

The fork's CI: CI_LINE

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
