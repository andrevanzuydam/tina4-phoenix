# Review r2a: issue 567 (CVT2_compare across scales), branch fix/numeric-compare-scale-only

Engines: master `/Users/mac/projects/phoenix-slots/ncs-m/gen/Release/firebird`, fix `/Users/mac/projects/phoenix-slots/ncs/gen/Release/firebird`. Embedded isql, dialect 3, one database per run under r2a/ (driver: `r2a/run.sh m|f script.sql`). No isql left running.

## Summary

The change is small and correct. Each operand is read at its own scale, and the one with fewer decimal places is scaled up only while it fits. If it stops fitting, its sign settles the comparison. The bound argument holds for both signs: `|v| > MAX/10` means `|v*10| > MAX >= |other|`, and `-(MAX/10) == MIN/10`, so the negative side needs no extra case. The function only works on values at compare time, so it can't change a plan or a described type, and the measurements agree. Every behaviour change I could find turns an overflow error into an answer, and every one of those answers is right, apart from the index-lookup case the PR already discloses.

## Measurements

1. **Author's test.py**: master 13 pass / 48 fail, fix 61 pass / 0 fail, as the PR says. The only INFO rows that differ are `index-key-rounding-edge` (master overflow, fix 1) and `index-key-rounding-natural` (master overflow, fix 2).
2. **firebird-qa core_0236_test.py**: I ran its script through isql on both engines. With whitespace collapsed, the fix output equals `expected_stdout` exactly. Master gives 12 "Statement failed" (the 10 checked statements, then the 2 that must raise).
3. **My own pairwise sweep** (`r2a/gen1.py`, `s1.sql`, `parse1.py`): 32,041 statements of the form `case when x < y then -1 when x = y then 0 when x > y then 1 end`. The 19 types are SMALLINT, INTEGER, BIGINT, NUMERIC(4,2), (4,4), (9,2), (9,9), (18,0), (18,1), (18,2), (18,5), (18,18), (38,0), (38,1), (38,10), (38,38), DECFLOAT(34), DOUBLE and VARCHAR. Values per type: 0, ±one unit, ±max, ±min, ±max/10 and ±(max/10+1) at the type's scale, ±1.
   - 24,839 answers are identical on both engines. 7,202 go from error to answer. **0 answers changed** between the engines.
   - Every answer on both engines for exact operands matches Python `Decimal`, and every new answer matches too, DOUBLE, DECFLOAT and VARCHAR included.
   - The 1,065 errors left on the fix all come from literals for the INT128 minimum at a scale (`cast(-17014118346046923173168730371588410572.8 as numeric(38,1))`). The cast fails on its own, on both engines.
   - SMALLINT vs SMALLINT/NUMERIC(4,x): 841 pairs, 0 errors on master. That confirms the PR's claim that the short branch needs nothing.
4. **Contexts** (`p2.sql`…`p7.sql`): the merge-join plan (it becomes HASH), non-invariant and invariant IN lists, RANGE window frames, DECODE, MAXVALUE/MINVALUE, aggregates over UNION, GROUP BY + HAVING, correlated, ANY and ALL subqueries, UPDATE … WHERE under a table CHECK, an FK across scales, DECFLOAT/DOUBLE/INT128 mixes, plus `set sqlda_display on` and `set plan on`. The diff is error to answer only. Plans and sqlda are identical, for example:
   ```
   select n, m, iif(n < m, 1, 0) from a join b on a.id = b.id where n < 99999999999999.99;
   both: PLAN HASH ("PUBLIC"."B" NATURAL, "PUBLIC"."A" NATURAL)
         01: sqltype: 580 INT64 Nullable scale: -5 ... 02: ... scale: -2 ... 03: sqltype: 496 LONG
   master: Statement failed, SQLSTATE = 22003 / -numeric value is out of range
   fix:    N 1.00000 M 99999999999999.99 CASE 1 / N 1.50000 M 1.00 CASE 0
   ```
5. **Cost**: 5M comparisons in an EXECUTE BLOCK loop (`perf.sql`), different scales int64, the same scale, and different scales int128, three rounds each. Master 0.95–1.40 s, fix 0.91–1.20 s, so no regression.

## Findings

### should-fix 1: an overflow error becomes a silent wrong count through an index (disclosed, but it's the worst behaviour change)
`src/jrd/cvt2.cpp:631-640` combined with the index key rounding in `src/jrd/btr.cpp:4526` (`MOV_get_int64(tdbb, desc, scale)` rounds the search value to the column's scale).
```sql
create table bx (v bigint); create index bx_v on bx(v);
insert into bx values (-922337203685477581); insert into bx values (5); insert into bx values (-9223372036854775808);
commit;
select count(*) bx_idx    from bx where v <  cast(-922337203685477580.8 as numeric(18,1));
select count(*) bx_nat    from bx where v <  cast(-922337203685477580.8 as numeric(18,1)) plan (bx natural);
select count(*) bx_idx_le from bx where v <= cast(-922337203685477580.8 as numeric(18,1));
```
| | master | fix |
|---|---|---|
| bx_idx | 22003 numeric value is out of range | **1** |
| bx_nat | 22003 numeric value is out of range | 2 (right) |
| bx_idx_le | 22003 numeric value is out of range | **1** (right answer is 2) |

The cause is older: on both engines `c1 (v numeric(18,1))` with an index and rows 0 and 1 gives 0 through the index for `v < 0.01` and for `v > 0.96`, and 1 each through `plan natural`. The PR states this accurately. A core developer will still notice that a statement which used to fail loudly now returns a wrong count. Either land the ISSUE_INDEX fix first or together with this one, or keep the paragraph up top in the PR and say plainly that this is a wrong result where master raised. I checked INT128 too: the NUMERIC(38,0) index with a NUMERIC(38,1) bound near MIN gives the right count on the fix (idx 1 = natural 1), so only the int64 key has this problem.

### should-fix 2: the hash join is the obvious sibling and stays out; is this split what maintainers want? (PR text only)
`CVT2_get_binary_comparable_desc` (`src/jrd/cvt2.cpp:170`, scale = MIN at :231) builds hash-join keys at the smaller scale, so it has the same root cause. On the fix, `select count(*) from a join b on a.n = b.m` (NUMERIC(18,5) vs NUMERIC(18,2) holding 99999999999999.99) and `exists (select * from b where b.m = a.n)` still raise 22003, while the LEFT JOIN with the same ON answers 1. An explicit `PLAN JOIN (a natural, b natural)` and `PLAN MERGE (...)` are both silently turned into `PLAN HASH` on both engines, so users can't route around it. Keeping it as a separate issue is defensible: the change stays plan-neutral, and the PR's three-way-join reason is concrete. But the PR says "So the answer now depends on the plan". That isn't new. Master already depends on the plan, because the indexed join answers there:
```sql
-- a(n numeric(18,5)) = {1}, bi(m numeric(18,2), indexed) = {99999999999999.99, 1}, b same without index
select count(*) from a join bi on a.n = bi.m;   -- master 1,   fix 1
select count(*) from a join b  on a.n = b.m;    -- master 22003, fix 22003
select count(*) from a left join b on a.n = b.m;-- master 22003, fix 1
```
Reword it as "it already depended on the plan (an indexed join answers on master too); now nested loops and NOT EXISTS answer as well, and only the hash join still raises." For the separate issue, one idea: a key that doesn't fit the common type (which is the finer-scaled side's type) can't equal any key of the other side, so an overflow while building the key could mean "no match" instead of widening the key type.

### nit 3: the comment order in the helper header
`src/jrd/cvt2.cpp:138-142`. The "Return (-1, 0, 1) …" sentence sits between the description and the line explaining `limit`. Put the `limit` line straight after the sentence that talks about leaving V's range, and keep the return-value sentence last. That matches the function headers elsewhere in the file. The other comments are good why-comments: ":155 Written with > as Int128 has no operator <" and ":634".

### nit 4: the `limit` parameter and the function-local static
`src/jrd/cvt2.cpp:144` and `:716`. The caller has to pass `MAX/10`, and the INT128 caller needs a function-local `static const CInt128` (thread-safe static guard on every call; there's precedent in `Int128::div`, `src/common/Int128.cpp:216-217`, `MAX_BY10`). A core developer might give the helper an overload or traits pair for SINT64 and Int128 instead, so callers can't pass the wrong bound. The top-level `const V limit` on a by-value parameter is also unusual in this file. Optional.

### nit 5: a stale comment
`src/jrd/cvt2.cpp:625`: "Since longs may overflow when scaled, use int64 instead". Nothing is scaled in this branch any more. Either drop the comment or say "read as int64".

### nit 6: the quad branch keeps the old rescale
`src/jrd/cvt2.cpp:649-658`. The PR says SQL doesn't produce quads, and I agree it isn't reachable from SQL. Leave it, but the PR sentence is enough; there's no need to touch it.

### nit 7: test coverage gaps (small)
- No control case for the `dtype_long` fall-through with different scales that never overflowed, such as INTEGER vs NUMERIC(9,2) or NUMERIC(9,9) in a WHERE. The new `cmp_rescaled` path now runs for it. My sweep shows those pairs unchanged, but a control row in test.py would pin it.
- The index wrong-count case (should-fix 1) is only an INFO row. If the PR stays as is, a counted case that records today's output (fix: idx 1, natural 2) would make the later ISSUE_INDEX fix show up as a change instead of passing silently.
- The QA test NOTES line "every statement before the last two failed" is loose: the DDL and plain inserts succeed on master. "Every checked statement" is accurate. Also `edge_less` is computed as `n > b`, which is fine but reads oddly next to `edge_greater` on `b > n`.

### nit 8: a PR text detail
"the comparison now has an answer, so a handler that caught its overflow doesn't run": accurate and worth keeping. The PR could add the general consequence in one line too: CHECK constraints and domain checks that rejected every non-NULL value now accept them, which is the fix itself, but it changes what existing databases accept. Everything else in PR.md held on the engines: the opening `cast(1 as numeric(16,5)) < 99999999999999.99` raises on master and returns 1 on the fix, the coalesce/CASE/union/maxvalue/IN-list overflows remain, the c1 index numbers are right, the bx "one row short" is right, and 48 fail / 61 pass. The 11,078-statement sweep and the 51,493 / 38,025 pairs I can't re-run from here, but my independent 32,041 pairs agree: no answer changes, and every new answer is right.

## Style
The tabs, brace placement, spacing, the `//` comments and line lengths (at most 93 columns, within the file's norm) follow doc/README.coding.style and the code around it. `int shift` is a generic type, but it's common in jrd loops. The template sits at the right place, next to `QUAD_COMPARE`.

## Platforms
Int128 has two implementations: ttmath (the default on little-endian, used by this macOS build and on Windows) and Abseil (big-endian, `FB_USE_ABSEIL_INT128`). The helper only uses `>`, `==`, unary `-`, `*=(unsigned)` and `/(unsigned)`, which both provide. Overflow in `*=` can't happen because the bound check runs before each multiply. I couldn't run the Abseil build.

VERDICT: merge after fixes
