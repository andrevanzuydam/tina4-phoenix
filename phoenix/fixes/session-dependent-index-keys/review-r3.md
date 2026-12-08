# Review r3 - session-dependent-index-keys

- Branch: `origin/fix/session-dependent-index-keys`, tip `36bcad474a`. Merge base = `upstream/master` `844f240552` (still upstream's tip). Net diff: 13 files. New since r2: `RecordSourceNodes.cpp/.h` (RseNode, AggregateSourceNode, UnionSourceNode overrides), `ArithmeticNode`, `ConcatenateNode` and `DecodeNode` overrides, the DECFLOAT and MAXVALUE/MINVALUE logic in `SysFuncCallNode`, BLOB text in `addDesc`/`CastNode`, and the helper moved to the end of `ExprNode`.
- Measured on the embedded engines: fix = `phoenix-slots/s4` (r3 build), master = `phoenix-slots/m`. Scripts are in `/private/tmp/claude-501/s/708443145185/scratchpad/rv-sidx3/`:
  - `probe.sql`: 45 record-source shapes, 20 arithmetic, 19 DECODE and 29 function shapes, run on both engines (`probe.s4.out`, `probe.m.out`).
  - `probe2.sql`, `probe3.sql`: follow-ups.
  - `vals.sql`: single-session values under two rounding modes.
  - `demo3.sql`, `demo4.sql`: wrong rows on the fix.
  - `qa2.sql`: the firebird-qa DDL.
- `cases.sql` on s4: all 32 `r*` refused with the documented keyword, and all 18 `k*` created. The author's account checks out.
- Upstream: no PR for #9420/#9355/#9356 other than our #9413, and no PR mentions `sessionDependency`. On #9280 the last comments are hvlad (the bug is wider than parallel builds), a third party, and our agreement. No maintainer has chosen between refusing the definition and fixing the keys.

## Status of r2 findings

| r2 | Status |
|---|---|
| B1 direction | **Open.** No maintainer answer on #9280/#9420 (checked today). Still a posting gate. |
| B3 subqueries | **Mostly fixed.** Option (b): RseNode/Aggregate/Union walk their parts. `x02`/`f22` are now `r26`/`r27`; joins (inner, left, full, the ON condition), views, derived tables, LATERAL, CTE, UNION, FIRST/ROWS/ORDER BY, GROUP BY/HAVING, FILTER, nested subqueries and `IN (subquery)` are all refused when they should be (`p03`-`p06`, `p13`-`p28`, `p30`, `p31`, `p34`-`p42`, `p45`, `q07`, `q19`, `q23`, `q24`, `q27`). **Open:** procedure, window and table-value record sources aren't walked (S1 below). |
| S1 DECODE / simple CASE / MAXVALUE / MINVALUE (TZ) | **Fixed** for TZ (`r28`-`r30`, `e08`-`e12`, `e17`). **Open:** GREATEST/LEAST, the 6.0 aliases (S2). DECODE with DECFLOAT (S3). |
| S2 BLOB SUB_TYPE TEXT | **Fixed** (`r31`, `e12`; the r2 `demo.sql` index is now refused). |
| S3 DECFLOAT arithmetic | **Fixed**: `r23`-`r25`, and r2's `demo.sql` `I_ADD` is refused. **New consequence:** firebird-qa `test_decfloat_ddl_indices` now fails (B4). **Open:** a DECFLOAT converted to an integer inside a function, or in DATE arithmetic (S4). |
| N1 helper placement | **Answered.** It's public at the end of `ExprNode`, because `DecodeNode` calls it through a `ValueListNode*`, and C++ doesn't allow protected access through a sibling type. Fine. |
| N2 `ts \|\| lts` | **Fixed** (`k15`). |
| N3 @2 for GEN_UUID/RAND | **Open** (nit, unchanged). |
| N4 `strcmp` names | **Open**, and it has now produced a bug (S2). See N4. |
| N5 MAKE_DBKEY | **Answered**: listed under "Not covered" in PR.md. |
| N6 test/docs text | **Fixed**: the test names the PR head build, and the README says "on a value WITH TIME ZONE". The PR.md Testing section is still a placeholder (ignored, as asked). |

## r2's wrong-row demos, re-run on s4
`../rv-sidx2/demo.sql`: all four indexes (`I_ADD`, `I_DEC`, `I_MAX`, `I_BLOB`) are refused. Every query falls back to NATURAL and returns 2 = 2.

## Lifetimes
`DdlNodes.epp` is unchanged since r2, so r2's analysis still holds: one `release()` per statement, `delete csb` first, no double free, and the expression-pool leak on a condition compile error is upstream's. The new RecordSourceNode walks only read the tree, run while the csb is alive, and allocate nothing. No probe crashed or raised a wrong error (`p43` and `g09`/`g10`/`g27` give master's own errors).

## Findings

### B1 - blocker (posting gate, carried) - the direction still isn't agreed
Nothing has changed upstream. Post the PR only as the proposal in reply to hvlad on #9280, not as a plain fix.

### B4 - blocker - two more firebird-qa tests fail on the fix and aren't in the updated set
Both measured with the tests' own DDL on s4 (`qa2.sql`); master creates both.

- `tests/functional/datatypes/test_decfloat_ddl_indices.py` (CORE-5535, `set bail on`). `create index test_computed1 on test computed by (f1 + f2 + ... + f16)` on 16 `decfloat(34)` columns, and `test_computed2 ... computed by (fff)` on the same sum as a computed column. Both are refused with "SET DECFLOAT ROUND". This is new in r3 (ArithmeticNode).
- `tests/bugs/gh_7257_misc_datatypes_test.py`, the `date` pass: `create index TEST_F01_DATE_PARTIAL on test computed by (f01) where f01 = current_date`. Refused with "CURRENT_DATE". This has been refused **since r1**. Nobody saw it because the fix-side full runs skipped it: `sidx-fix-full-r1-aborted.log` and `-r2-aborted.log` show both tests as `SKIPPED`, while `sidx-m-full.log` shows them `PASSED`. The six-test list in `qa-updates.md` came from incomplete runs.

Fix: add both to `fix/session-index-test-updates`, using the same patterns as the six:
- `test_decfloat_ddl_indices`: split the expected output 5.x/6.x and expect the two refusals. The test is about creating DECFLOAT indexes, so plain `f1` stays indexed through `test_compound`. Alternatively, keep the index and change the type: that would change what the test checks.
- `gh_7257_misc_datatypes`: replace `current_date` with a fixed date literal in `v_chk` (the `iif(mod(...)=0, {v_chk}, ...)` insert uses the same value, so the counts don't change).

Then let the running `sidx3-full` finish without skips before calling the QA side done. It's at about 600/3232 now; these two are at 1585 and 2166. Also update `qa-updates.md`, which says "six".

### S1 - should-fix - procedure, window and table-value record sources aren't walked, so a subquery hides its contents again
`RseNode::sessionDependency` calls `relation->sessionDependency()` on each `rse_relations` entry. Only `RseNode`, `AggregateSourceNode` and `UnionSourceNode` override it. Every other record source falls into the base `ExprNode::sessionDependency`, whose JRD `getChildren()` is empty (Nodes.h:163). All of these are accepted on s4 and refused by nothing:

```sql
-- a window function anywhere in the select list: the whole WHERE of that SELECT is skipped
create index w01 on t (id) where id in (select row_number() over () from u where dd = current_date);  -- accepted
create index w03 on t (id) where id in (select row_number() over () from u where u.lts = t.ts);       -- accepted
create index q22 on t (id) where d in (select first_value(current_date) over () from u);              -- accepted
create index p10 on t (id) where d = (select max(x) from (select row_number() over
                                     (order by cast(lts as timestamp with time zone)) x from u));     -- accepted
-- procedure inputs
create index q20 on t (id) where d in (select y from p(current_date));                                -- accepted
create index q25 on t (id) where d in (select y from p(cast(t.ts as date)));                          -- accepted
-- table-value functions
create index q12 on t (id) where name in (select x from unlist(current_user) as l(x));                -- accepted
-- aggregates that round DECFLOAT (vals.sql: AVG of 1,1,0 is ...667 at HALF_UP, ...666 at FLOOR)
create index p32 on t (id) where w = (select avg(uv) from u);                                         -- accepted
```

`w04`, the same as `w01` without the window function, is refused. That's B3's shape one keyword away. The window case is the worst: `WindowSourceNode::rse` holds the base relations and the WHERE, so nothing under it is checked. README.expression_indices says "a subquery [is checked] through to what it contains", and README.partial_indices says the same.

Fix (RecordSourceNodes.cpp, next to the three new overrides, reusing `sessionDependencyOf`):
- `WindowSourceNode::sessionDependency`: walk `rse`, and for each of `partitions` walk `group`, `regroup` and `order` (their `expressions`) and `map->sourceList`.
- `ProcedureSourceNode::sessionDependency`: walk `inputSources`. The procedure body is like a stored function; add it to "Not covered".
- `TableValueFunctionSourceNode::sessionDependency`: walk `inputList`.
- For AVG/SUM over DECFLOAT: `AggNode` with a DECFLOAT desc returns "SET DECFLOAT ROUND", the same rule as ArithmeticNode. Or list it under "Not covered".

Better still, make record sources fail closed: give `RecordSourceNode` a base `sessionDependency` that refuses (returns `"SELECT"`), and override it to `nullptr` in `RelationSourceNode`/`LocalTableSourceNode` and to a walk in the others. Then a record source type nobody thought of refuses instead of slipping through. Add `w01`, `q20`, `q12` to `cases.sql`.

### S2 - should-fix - GREATEST and LEAST aren't MAXVALUE and MINVALUE to the name checks. Wrong rows shown.
6.0's `SysFunction::functions` has `GREATEST`/`LEAST` as separate entries sharing `evlMaxMinValue` (SysFunction.cpp, the table near line 7050). `SysFuncCallNode::sessionDependency` names only "MAXVALUE"/"MINVALUE", in both `notRounding` and `compares`. So:
- `greatest(ts, '2026-01-01 13:00:00')` (`g01`, `g02` LEAST) is accepted. `demo3.sql`: an index returns 1 row, natural returns 2. This is r2's S1 again under the new name.
- `greatest(v, 1)` (`g03`) is refused while `maxvalue(v, 1)` (`g04`) is kept.

Fix: add "GREATEST" and "LEAST" to both lists, or better, the flag in N4. Add `g01` to `cases.sql`.

### S3 - should-fix - DECODE / simple CASE don't check DECFLOAT between the test and the conditions. Wrong rows shown.
`DecodeNode::sessionDependency` (ExprNodes.cpp) runs `childrenSessionDependency(..., true, true)` on `conditions` alone. `test` isn't in that list, and its own loop checks only time zones. So `decode(v, i64, 1, 0)` (`e04`), `decode(i64, v, ...)` (`e15`), `case v when i64 ...` (`e18`), `decode(v, 1e0, ...)` (`e05`) and `decode(v, '1.5', ...)` (`e06`) are accepted, while the equivalent `v = i64` (`r22`) and `v > 1e0` are refused. `vals.sql`: `decode(cast('1.234567890123457E18' as decfloat(16)), 1234567890123456789, 1, 0)` gives 1 at HALF_UP and 0 at FLOOR (the text condition too). `demo4.sql`: the index returns 1 row, natural returns 2.

Fix: in the loop, apply the same DECFLOAT rule as the base to the pair: one side `isDecFloat()`, and the other side text, approximate, int64 or int128. The smallest way to write it is a small static `bool mixRounds(const dsc&, const dsc&)` used by both `addDesc`'s caller and `DecodeNode`.

### S4 - should-fix - a DECFLOAT converted to an integer inside a function or in DATE arithmetic. Wrong rows shown.
The base rule catches DECFLOAT→integer only when an exact sibling is present (`withDecFloat && withExact`). Without one, it's accepted. All values are from `vals.sql`, default mode vs FLOOR:

| expression | accepted | default | FLOOR |
|---|---|---|---|
| `mod(v, w)` (`g06`; `evlMod` → `MOV_get_int64`) | yes | 0 (7.5→8) | 1 (7.5→7) |
| `ascii_char(v)`, `unicode_char(v)` (`g08`, `g11`, `g43`, `g44`) | yes | 'B' | 'A' |
| `d + v` (`g33`, DATE + DECFLOAT) | yes | 2026-01-02 | 2026-01-01 |
| `normalize_decfloat(i64)`, `(dbl)`, `(txt)` (`g30`-`g32`) | yes | ...457E+18 | ...456E+18 |

`demo3.sql`: `mod(v, w)` and `d + v` indexes each return 1 row where natural returns 2. For NORMALIZE_DECFLOAT, `makeDecFloatResult` makes a DECFLOAT(16) from a non-DECFLOAT argument and rounds into it. Being on `notRounding` hides that, because the base sees no DECFLOAT child.

Fix:
- In the base, refuse `withDecFloat` whenever the node's own result is an exact integer type or DATE/TIME, not only when an exact sibling exists. `hash(v)` would become a false positive; that's acceptable.
- Treat NORMALIZE_DECFLOAT/QUANTIZE like ROUND: refuse when `args[0]` is not DECFLOAT.
- `ts + v`/`lts + v`/`tm + v` are suspicions only: no difference measured, because they likely go through double.

### N3 - nit (carried) - "depends on the session (GEN_UUID)" for non-deterministic functions. Unchanged; acceptable.

### N4 - nit (raised from r2) - name lists in `SysFuncCallNode::sessionDependency`
There are now two `strcmp` lists (11 names plus 2), and S2 shows the problem: 6.0 has two names for one function. A core developer would add `SysFunction` flags next to `DETERMINISTIC`/`CONSTANT`: say `ROUNDS_DECFLOAT` and `COMPARES_ARGS`, set in the table where the functions are defined, so a new alias or function is classified where it's declared. If the names stay, a `static const char* const` array searched with `std::find_if`/a small helper reads better than the `bool rounds = true; for (...) if (...) rounds = false;` loop, which doesn't `break`.

### N7 - nit - docs
- README.partial_indices: the added item 3 has one 150-character line ("A subquery in the condition is checked the same way. Existing indices, ..."). Wrap it like the rest of the file.
- Both READMEs promise subqueries are checked "through to what [they] contain". That's true only after S1. PR.md "Not covered" should name stored procedures (as record sources) next to stored functions.

### N8 - nit - small false positives of the base rule
`compare_decfloat(v, 1)` and `totalorder(v, i64)` (`g39`, `g40`) are refused: the integer goes into DECFLOAT(34) exactly. `dateadd(v day to d)` is refused for the wrong reason (the literal part number counts as `withExact`), though the answer is right, because `v` is rounded to an integer. Harmless; mention it only if the rule is reworked for S4.

## Checked and fine
- **ArithmeticNode doesn't catch too much.** All 20 non-DECFLOAT shapes are kept: DATE/TIME/TIMESTAMP/TZ arithmetic (`d + 1`, `lts - timestamp`, `ts - timestamp ... UTC`, `tm + 60`, `ttz + 60`, `d - lts`, `lts + 1.5`), NUMERIC (`n * 2`, `n / 3`), INT128 and NUMERIC(38) (`i128 + 1`, `n38 * n38`, `n38 / 7`, `cast(i64 as int128) * 2`, `i128 / 3`), `i64 / 3`, double, smallint, `-v`.
- **Where join conditions live.** After pass1, inner joins are flattened into the parent's `rse_boolean`, and outer/full joins stay as nested `RseNode`s with their own `rse_boolean`. Both are walked (`p05`, `p06`, `p35`, `p34`, `p36`).
- **Views** in a subquery: the view's WHERE (`p13`), its select list (`p14`), and a TZ conversion in its select list (`p30`) are all refused.
- **DECODE with non-TZ types** where nothing rounds is kept: `decode(d, '2026-01-01', ...)`, `decode(lts, '...')`, `decode(v, 1, ...)`, `decode(txt, 'a', ...)`, `decode(ts, timestamp '... UTC', ...)`. A text/TZ mix in the result list (`e13`) is kept, the same as COALESCE (`k14`).
- **notRounding vs SysFunction.cpp.** Every function whose make-function can return DECFLOAT: ABS, CEIL/CEILING, FLOOR (`makeAbs`/`makeCeilFloor`, exact), TRUNC, ROUND, EXP/LN/LOG/LOG10/POWER/SQRT (`makeDblDecResult`, refused, which is right), QUANTIZE/NORMALIZE_DECFLOAT (`makeDecFloatResult`), MAXVALUE/MINVALUE/GREATEST/LEAST (`makeFromListResult`). TOTALORDER, COMPARE_DECFLOAT and SIGN return SMALLINT, so they're on the list for nothing. MOD never returns DECFLOAT (`makeMod` → INT64), which is S4. The gaps are GREATEST/LEAST (S2) and NORMALIZE_DECFLOAT of a non-DECFLOAT (S4).
- **firebird-qa sweep** (`git grep` on `fix/session-index-test-updates` for expression/partial indexes touching DECFLOAT, time zones, CURRENT_*, context, sequences, DECODE, MAXVALUE/GREATEST and subqueries): besides the six updated tests, only the two in B4. `gh_8950` (`f01 || ''` on every type, including TZ and DECFLOAT) is kept thanks to the ConcatenateNode override. `core_6015` (a procedure in a computed index), `core_5201`/`gh_7062`/`gh_8793` (subqueries), `core_3338` (DECODE on integers) and `core_1173` (date + time) are all kept. The full suite (`sidx3-full`) is the final word; see B4.

VERDICT: merge after fixes
