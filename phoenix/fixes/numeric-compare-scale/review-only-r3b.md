# Review r3b: issue 567 (CORE-236), comparing exact numerics of different scales

Reviewed: fix.diff (net diff equals `git diff cfe5b4e429 HEAD -- src` in /Users/mac/projects/phoenix-slots/ncs, src/jrd/cvt2.cpp only, +54/-7), test.py, core_0236_test.py, PR.md.
Engines: master = ncs-m/gen/Release/firebird, fix = ncs/gen/Release/firebird, both embedded isql, each in its own database under r3b/. Both builds use the ttmath Int128 (`FB_USE_ABSEIL_INT128` is undefined in autoconfig.h; Abseil is selected only on big-endian, configure.ac:1196).

## What I measured

1. **test.py**: master 16 passed / 52 failed; fix 68 passed / 0 failed. In the INFO block only `index-key-rounding-natural` differs (master: overflow, fix: 2). Everything else in NOT_COVERED (hash joins, IN/EXISTS/ANY subqueries, IN-list common type) overflows on both engines.
2. **QA test body** (core_0236_test.py script through isql): the fix's output matches expected_stdout exactly, apart from column padding. On master the first ten statements all fail with 22003 and the last two fail too, as the NOTES say.
3. **Typed sweep** (r3b/sweep/gen.py, ana.py). 21 types: SMALLINT, NUMERIC(4,2), NUMERIC(4,4), INTEGER, NUMERIC(9,2), NUMERIC(9,9), BIGINT, NUMERIC(18,1/2/5/17/18), INT128, NUMERIC(38,1/10/37/38), DECFLOAT(16), DECFLOAT(34), DOUBLE and VARCHAR. Each exact type gets 14-18 edge values: 0, ±1, ±5, ±1 and ±1.5 at its scale, MAX/MIN, MAX-1/MIN+1, and ±(MAX/10) with its neighbours. All 441 ordered type pairs run as `<`, `=` and `>` on PSQL variables of the declared types, with a `WHEN ANY` around each comparison. That's 108,900 value pairs on each engine:
   - 80,474 rows identical, **0 rows where master answered and the fix answers differently**.
   - 28,426 rows that raised on master now answer, and every one matches Python Decimal.
   - On the fix no comparison raises any more.
   - The only rows that disagree with Decimal are DECFLOAT(16) rows (the stored value is rounded to 16 digits) and VARCHAR-vs-VARCHAR rows (a string comparison). They're the same on both engines.
4. **Probes** (r3b/probe/p1-*.out, c-*.out). Plans and `sqlda_display` are identical on both engines. Results differ only where master raised.
5. **Timing**: 5M mixed-scale comparisons in PSQL, three loops (INT64 5 vs 2 places, INT128 10 vs 2, INT128 37 vs 0), three runs each. The fix runs 2.1-4.2 s, master 2.8-5.4 s. The machine was busy with a QA run, so this is noise-level, but there's no slowdown.

The arithmetic in `cmp_rescaled` is right. `limit` is exactly master's limit: `MAX_SINT64 / 10` == cvt.cpp `INT64_LIMIT`, and `MAX_Int128 / 10` == the ttmath `I128limit`. `adjustForScale` uses the same `val > limit || val < -limit` test. So the fix exits early exactly where master raised, and multiplies exactly where master multiplied. Reading each side at its own scale (`CVT_get_int64(arg, arg->dsc_scale)`) never rescales, so it can neither round nor raise. Only short/long/int64 (plus quad for INT128) or text can reach the two branches as arg2, by CVT2_compare_priority, and text leaves through `cmp_numeric_string` first. DECFLOAT and floating types never reach the changed code: they take arg1 by priority. NULLs never get here.

## Findings

### 1. should-fix: with the optimizer's own plan, an indexed BIGINT lookup now returns a wrong count where master raised
src/jrd/btr.cpp:4526 (`MOV_get_int64(tdbb, desc, scale)` rounds the search value to the column's scale), exposed by src/jrd/cvt2.cpp:636-640.

The PR mentions this, but its example uses a PLAN hint, and test.py pins it only with `plan (bx index (bx_v))`. With no hint the optimizer picks the index anyway:

```sql
create table bx (v bigint); create index bx_v on bx (v);
insert into bx values (-922337203685477581); insert into bx values (5);
insert into bx values (-9223372036854775808); insert into bx values (9223372036854775807);
insert into bx values (922337203685477581); commit;
set plan on;
select count(*) as p1  from bx where v < cast(-922337203685477580.8 as numeric(18,1));
select count(*) as p1n from bx where v + 0 < cast(-922337203685477580.8 as numeric(18,1));
select count(*) as p2  from bx where v > cast(922337203685477580.7 as numeric(18,1));
select count(*) as p2n from bx where v + 0 > cast(922337203685477580.7 as numeric(18,1));
select count(*) as p8  from bx where v >= 922337203685477580.8;
select count(*) as p8n from bx where v + 0 >= 922337203685477580.8;
```

| query | plan (both engines) | master | fix | right answer |
|---|---|---|---|---|
| p1 | INDEX (BX_V) | 22003 numeric value is out of range | **1** | 2 |
| p1n | NATURAL | 22003 | 2 | 2 |
| p2 | INDEX (BX_V) | 22003 | **1** | 2 |
| p2n | NATURAL | 22003 | 2 | 2 |
| p8 | INDEX (BX_V) | 22003 | **1** | 2 |
| p8n | NATURAL | 22003 | 2 | 2 |

The fix doesn't break anything that works today, but on a plain indexed `WHERE` it turns an error into a silent wrong count. That needs values within one step of the INT64 range. The index bug itself is older: `c1 numeric(18,1)` with rows 0 and 1 and an index gives `v < 0.01` → 0 and `v > 0.96` → 0 on both engines, against 1 and 1 with `v + 0`. The INT128 index (`h > 17014118346046923173168730371588410572.6`, `>= ...572.7`) is right on the fix, with 2 and 2 through both plans.

Recommendation: send the btr.cpp fix (keep the boundary inclusive when the rounding loses digits, as the clamp path already does with `forceInclude`) with this PR or ahead of it. If it stays separate, the PR should say plainly that no PLAN clause is needed. Add default-plan cases (p2, p8) to test.py.

### 2. should-fix (PR text): the "Not covered" CASE/COALESCE example doesn't reproduce as written
PR.md, "Common types derived at prepare time".

```sql
select coalesce(cast(1 as numeric(18,5)), 99999999999999.99) as coal from rdb$database;  -- master 1.00000, fix 1.00000
select case when 1 = 1 then cast(1 as numeric(18,5)) else 99999999999999.99 end as cs from rdb$database; -- both 1.00000
select count(*) from (select cast(1 as numeric(18,5)) x from rdb$database union select 99999999999999.99 from rdb$database); -- both 22003
select maxvalue(cast(1 as numeric(18,5)), 99999999999999.99) from rdb$database;           -- both 22003
```

COALESCE and CASE overflow only when the big value is the one returned. That's a plain assignment into the common type, not a comparison, and it doesn't belong next to the comparison siblings. Keep the IN list, UNION and MAXVALUE (MAXVALUE compares fine, then casts the winner), or reword to "when the big value is the result".

### 3. nit (PR text): one more behaviour change to mention
A statement that used to stop at the comparison can now get further and fail somewhere else with a different error. PSQL FOR range loop:

```sql
execute block returns (r integer) as declare i numeric(18,5);
begin r = 0; for i = 1 to 99999999999999.99 by 50000000000000 do r = r + 1; suspend; end
```

- master: `22003 numeric value is out of range` at col 76 (the bound comparison)
- fix: `22003 Integer overflow. The result of an integer operation caused the most significant bit of the result to carry.` at col 128 (the increment)

It's the same SQLSTATE and still -802, so WHEN handlers keyed on SQLCODE or SQLSTATE still catch it, but the GDS code differs. The PR's "a WHEN block won't run any more" paragraph covers the general case. One sentence saying "or will catch a later error instead" would make it complete.

### 4. nit (sibling, separate issue): the Abseil Int128 overflow limit is wrong on master
src/common/Int128.h:347-356 against :602-611. The Abseil `I128limit` builds 2^126 and then does `v *= 5`, which wraps to 2^126. The ttmath one does `DivInt(5)`, giving 2^126/5 = MAX/10. On big-endian builds, master's `Int128::setScale` overflow check (Int128.cpp:116) therefore lets values in (MAX/10, 2^126] be multiplied by 10 without raising, and they wrap silently.

So on big-endian master some INT128 mixed-scale comparisons in this range are *silently wrong* rather than raising, and this fix (which passes its own `MAX_Int128 / 10`) would correct them. The PR's "no answer master gave changed" holds for the little-endian builds measured. This deserves its own issue (it also hits plain casts and assignments), not this PR. I couldn't run it, so it's argued from source.

### 5. nit (sibling): the dtype_quad branch, the hash-join keys, and the index keys
- `dtype_quad` (cvt2.cpp:648-656) keeps the min-scale rescale. DSQL never produces quads, so leaving it is defensible, and the PR says so.
- The hash-join keys (`CVT2_get_binary_comparable_desc`, cvt2.cpp:170-235) are a separate issue, as the PR says. Confirmed: `plan join (a natural, b natural)` and `plan merge (...)` on `a.n = b.m` both turn into `PLAN HASH (B, A)` and overflow on both engines. The rewrite `a.n <= b.m and a.n >= b.m` gives `PLAN JOIN`: master overflows, fix 2.
- The index-key rounding is finding 1.

### 6. nit (style): the dtype_long comment lost its reason
cvt2.cpp:625. The old comment "Since longs may overflow when scaled, use int64 instead" still explains why `dtype_long` falls through: the rescale still happens in 64 bits. "Compare longs as int64 too" says what, not why. Keep the original.

### 7. nit (style)
- cvt2.cpp:144: the template signature is 91 columns, and the two call sites wrap. README.coding.style only *prefers* under 80, and the file has longer lines, so this is cosmetic.
- The helper's style matches `adjustForScale` (`const V limit` parameter, the same `> limit` idiom). The function-local `static const CInt128 limit(MAX_Int128 / 10)` avoids static-init-order trouble with the extern `MAX_Int128`, so it's a good choice. Its comment ("Written with > as Int128 has no operator <") says why, which is right: neither Int128 implementation has `operator<`.
- A core developer would probably write the same thing. The only simplification I'd consider is computing the INT64 limit inside the template rather than passing it, but the parameter mirrors cvt.cpp, so leave it.
- The branch has three commits with the identical title (f12a6c2a7e, 4669693579, e9366cb595). Squash them before opening the PR.

### 8. nit (tests)
- Add default-plan index cases (finding 1), so that fixing the btr.cpp bug later shows up in the test as a count change.
- test.py has no control with DECFLOAT or DOUBLE against a scaled exact numeric, to show those paths are untouched. My sweep shows they are, but one line each would document it.
- core_0236_test.py: good coverage of both early-exit edges (±MAX/10 and ±MAX/10±1), text, INT128 and the must-still-raise statements. Fine as it is.

## PR claims checked

| claim | result |
|---|---|
| `cast(1 as numeric(16,5)) < 99999999999999.99` overflows on master | yes (test.py `lt`) |
| the domain rejects every insert, even 1.00 | yes, on master; the fix inserts 1.00 and 92233720368547.75807, and still rejects ±99999999999999.99 at the store |
| equal scales take the old path | yes, from source |
| timed the same | yes, within noise (above) |
| subtraction and assignment still overflow | yes |
| PSQL WHEN no longer runs | yes (`psql-when`); see finding 3 for the other half |
| SMALLINT branch needs nothing | yes: sweep pairs s0/s2/s4 × everything, no errors and no changes |
| PLAN JOIN / PLAN MERGE become a hash join | yes |
| nested loop, outer join and NOT EXISTS now answer; hash join still raises | yes |
| three-way hash plans unchanged | yes (test.py `three-way-plan`; my 3-way probe gives `PLAN HASH (A, HASH (B, C))` and 1 on both) |
| index `v < 0.01` / `v > 0.96` find nothing; natural finds one each | yes, on both engines |
| BIGINT index lookup gives 1 where the natural plan gives 2 | yes, and **also without any PLAN clause** (finding 1) |
| coalesce / CASE overflow | only when the big value is the result (finding 2) |
| 68 cases: 52 fail on master, 68 pass on the fix | yes |
| 11,078-statement sweep, four reviews | not rerun. My independent 108,900-pair sweep agrees: 0 changed answers, all new answers right |
| "Int128 has two builds…" | accurate, but see finding 4: on big-endian master the Abseil limit is wrong, so answers there can change (for the better) |

Nothing a maintainer needs is missing from the PR except the default-plan point in finding 1. The QA_LINE, DEBUG_LINE and CI_LINE placeholders are still to be filled in.

VERDICT: merge after fixes
