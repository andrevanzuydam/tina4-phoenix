# Review r2 - session-dependent-index-keys

- Branch: `origin/fix/session-dependent-index-keys`, tip `f4fb2f716d` (the docs commit landed during the review, on top of `09bab9a94a`). Merge base = `upstream/master` `844f240552`, and upstream has no new commits since. Net diff: `Nodes.h`, `ExprNodes.cpp/.h`, `BoolNodes.cpp/.h`, `DdlNodes.epp/.h`, `dyn.h`, `Firebird.pas`, plus `README.expression_indices` and `README.partial_indices`.
- Measured on the embedded engines: fix = `phoenix-slots/s4` (the engine has the r2 strings: the `AT LOCAL` and `SET DECFLOAT ROUND` messages), master = `phoenix-slots/m`. Scripts are in `/private/tmp/claude-501/s/708443145185/scratchpad/rv-sidx2/`: `probe.sql` (58 shapes), `probe3.sql` (r1's odd nodes plus subqueries), `demo.sql` (wrong rows on the fix), `conv.sql`/`conv2.sql`/`fp.sql` (single-session checks).
- `cases.sql` on s4: all 22 `r*` refused with the documented keyword, and all 14 `k*` created.
- Upstream: no PR for #9420/#9355/#9356 other than our #9413. On #9280, hvlad says the bug is wider than parallel builds, and the author agreed. No maintainer has said whether to refuse the definition or fix the keys.

## Status of r1 findings

| r1 | Status |
|---|---|
| B1 direction / six qa tests | **Half fixed.** The six tests are updated, one commit each, on firebird-qa `fix/session-index-test-updates` (I read core_2833: it splits 5.x/6.x expected output correctly, and `set bail on` comes after the refused DDL). The direction is **still open**: nobody upstream has chosen refuse vs. fix the keys. This is still a gate before posting (see B1 below). |
| B2 computed column bypass | **Fixed.** `r16` (`computed by (c_loc)`) is refused, because the check runs after pass1 has expanded the computed field. |
| S1 false negatives | **Mostly fixed.** AT LOCAL, QUANTIZE, the IN list, `i64 + v` and `v = i64` are refused. `v = i64` really is session-dependent: `fp.sql` gives 1 under HALF_EVEN and 0 under FLOOR. **Answered:** the author is right about COALESCE/IIF/CASE with a text branch. The result is VARCHAR and is the same in every zone, so `k14` is correctly kept. IIF/CASE with a TZ result are refused (`f15`, `f16`). **Still open:** DECFLOAT arithmetic and math functions (see S3), `cast(...'NOW'...)` and stored functions (documented as not covered). **Regressed:** subqueries (see B3). |
| S2 PR text #9280/#9356 | **Fixed** in PR.md ("fixes #9356. Related to #9280", #9413 named for the parallel part). Testing is still a placeholder. |
| S3 compat notes | **Fixed** in PR.md. |
| S4 test | **Mostly fixed.** `gh_9420_test.py` now includes the computed-column case (`T_COMP`). The text still says "Checked on 6.0.0.2550-427c899 with the fix". 427c899 is master, so give the real build id (N6). |
| S5 where the check lives | **Fixed.** It's a virtual on ExprNode, run on the compiled tree. |
| N1 orphaned comment | Fixed (the DSQL code is gone). |
| N2 double walk | Fixed by the redesign. |
| N3 English in @2 | Fixed: @2 is now an SQL keyword. Small wording point in N3 below. |
| N4 false positives | LIKE/STARTING are now kept (`k10`, `k11`). The `cast(v as double precision)` suspicion stays: one value checked under FLOOR gave the same double. One new false positive (N2 below). |
| N5 message number | Still consistent: upstream dyn.h still ends at 336. |

## Lifetimes on the error path (asked to probe)

- **create()**: `Statement::makeBoolExpression` builds the statement in `tdbb->getDefaultPool()`, which is `new_pool` under the `ContextPoolHolder` (Statement.cpp:388). `MET_get_dependencies` allocates the csb in the same pool (met.epp:1236). The new path runs `delete csb` (as upstream does), then `release()`, which deletes `new_pool` once (Statement.cpp:807-811). The node tree lived in that pool and is never touched again. Nothing is freed twice, and nothing is leaked.
- **createExpression()**: there are two pools. The expression's csb pointer is overwritten by the condition's `MET_get_dependencies`, as upstream already does, so the first csb dies with the expression pool. The new block releases both statements after `delete csb`, which mirrors the normal-path release at the end of the function. No double free. One leak is upstream's and not this change's: an exception thrown while the condition compiles deletes only the condition pool, and the expression statement's pool leaks.
- **Debug build**: `Statement::release` asserts `!isUsed()` only on requests, and none exist yet (requests are made on the first `findRequest`). I see no `fb_assert` on this path. Not run on a debug build.
- **The GPRE FOR loop**: in `create()` the raise happens inside `FOR (REQUEST_HANDLE request ...)`. Upstream already raises `ERR_post(isc_idx_seg_err ...)` inside that same loop, and `AutoCacheRequest::~AutoCacheRequest` → `release()` handles it the same way. No new state.
- **The `dependency` pointer outlives the pool.** Every value it can hold is static: string literals, `SysFunction::name` (const char* in the static table), `INFO_TYPE_ATTRIBUTES[].alias`. Safe.
- **getDesc on compiled children**: it runs while the csb is still alive (before `delete csb`) and inside the `ContextPoolHolder`, so any allocation lands in the statement pool. DSQL-only nodes (`DsqlMapNode`, `DsqlAliasNode`) no longer exist at this point. None of the 58 + 27 probes crashed or raised a wrong error. Parameters still give master's errors (`x17` "undefined message number", the same as r1 saw on master).

## Findings

### B1 - blocker (posting gate, carried from r1) - the direction still isn't agreed
The code side of r1 B1 is done (the six tests are updated). But no maintainer has answered refuse vs. fix keys on #9280/#9420, and hvlad's comment widens the question rather than choosing. Hold the PR, or post it explicitly as the proposal in reply to hvlad on #9280 with the "why refuse" paragraph from PR.md. Don't open it as a plain fix.

### B3 - blocker (regression since r1) - nothing inside a subquery is checked
The JRD `RseNode::getChildren(holder, false)` adds nothing (RecordSourceNodes.h, `RseNode::getChildren`, upstream: the children are only added `if (dsql)`). So `ExprNode::sessionDependency` never sees a subquery's WHERE, its select list under an aggregate, or anything else inside it. r1's DSQL walk refused `x02`/`x03`. On s4 they are now accepted:

```sql
create index x02 on t (id) where exists (select 1 from u where u.dd = current_date);          -- accepted
create index x03 on t (id) where id in (select k from u where u.dd > current_date);           -- accepted
create index y05 on t (id) where exists (select 1 from u where u.dd > d
                                         and rdb$get_context('USER_SESSION','X') = '1');      -- accepted
create index f22 on t (id) where d > (select max(cast(ts as date)) from u);                   -- accepted
create index f49 on t (id) where ts in (select u.lts from u);                                 -- accepted
```

Only a subquery's top-level value (`SubQueryNode::value1`) is seen (`x01`, `x04`, `y04` are refused). That is #9355's own `CURRENT_DATE` condition, one EXISTS away. PR.md "Not covered" lists subqueries only as "whose key depends on other rows". Fix, simplest first:
- (a) Refuse any record source in an index expression/condition. For example, `RseNode::sessionDependency` (or `RecordSourceNode`) returns `"SELECT"`. This also covers the other-rows problem (`x16`) and needs no walk. Compat cost: partial indexes with subqueries, which are already unsafe.
- (b) Override `RseNode::sessionDependency` to walk `rse_relations`, `rse_boolean`, `rse_first`/`rse_skip`, `rse_sorted`/`rse_projection` and the `AggregateSourceNode`/`UnionSourceNode` maps.

Either way, add `x02` and `f22` to `cases.sql`.

### S1 - should-fix - text meets a TZ value inside a non-boolean that compares: DECODE, simple CASE, MAXVALUE/MINVALUE. Wrong rows shown.
`childrenSessionDependency` counts text+TZ only when the node is a boolean or returns a TZ type (ExprNodes.cpp, the `textToTz` block). DECODE and simple CASE (`DecodeNode`) compare `test` with each condition but return the result type. MAXVALUE/MINVALUE compare their arguments and, with a text argument, return VARCHAR. All accepted on s4. `demo.sql`, row inserted at UTC and at +02:00, queried at UTC:

| index | through the index | natural |
|---|---|---|
| `decode(ts, '2026-01-01 12:00:00', 1, 0)` (also `case ts when '...' then 1 else 0 end`) | 1 | 2 |
| `maxvalue(ts, '2026-01-01 13:00:00')` (also `minvalue`) | 1 | 2 |

Fix: add `DecodeNode::sessionDependency`, which runs the text/TZ mix check on `test` together with `conditions->items` (ignoring the result type), then falls through to the base. For `SysFuncCallNode`, treat MAXVALUE/MINVALUE like a comparison: TZ plus text among the args means "SET TIME ZONE". The cleaner way is a SysFunction flag (see N4) rather than a name check.

### S2 - should-fix - BLOB SUB_TYPE TEXT is not counted as text. Wrong rows shown.
`dsc::isText()` is false for blobs, so `cast(b as timestamp with time zone)` (`f09`) and `where ts = b` (`f10`) are accepted. `conv2.sql`: the same blob text gives `12:00 UTC` at UTC and `12:00 +02:00` at +02:00. `demo.sql`: an index on the cast returns 1 row, natural returns 2. Fix: in `addDesc` and in `CastNode::sessionDependency`, treat `desc.isBlob() && desc.getBlobSubType() == isc_blob_text` as text. The same applies to the DECFLOAT side: `cast(b as decfloat(16))` rounds like text.

### S3 - should-fix - DECFLOAT arithmetic rounds in the session mode, and `k13` claims it doesn't. Wrong rows shown.
`cases.sql` keeps `k13 v + 1` under "none of these depends on the session". DECFLOAT(16) + INTEGER is computed in DECFLOAT(34) and rounded with the session mode. With `v = 1E40`, an index on `v + 1` returns 1 row and natural returns 2 (`demo.sql`: row 2 inserted under `set decfloat round ceiling`). The same goes for `w + 1` (`conv2.sql`: ...124 vs ...123), and for `v / 3`, `w * w`, `w - v`, `v + 1.5`, `sqrt(v)`, `ln(v)`, `power(w, 2)` (all accepted, `f01`-`f04`, `f25`-`f28`, `f55`, `f56`, `f58`). The README says only "a cast or ROUND/QUANTIZE that rounds a DECFLOAT" is refused. #9420's title names DECFLOAT rounding, so this is the reported family, not an edge case. Fix: `ArithmeticNode::sessionDependency` returns "SET DECFLOAT ROUND" when its own desc `isDecFloat()`. Do the same in `SysFuncCallNode` for a DECFLOAT result from the math functions; TRUNC/ABS/SIGN/MAXVALUE don't round. If the author keeps them allowed instead, move `k13` out of "kept" and put `v + 1` next to `v / 3` in "Not covered" and in README.expression_indices. As it stands, the test file asserts something false.

### N1 - nit - Nodes.h: the access-specifier dance
```cpp
	virtual const char* sessionDependency(thread_db* tdbb, CompilerScratch* csb);

protected:
	const char* childrenSessionDependency(...);

public:

	// Check if expression could return NULL ...
```
This splits the run of public virtuals, and it leaves a blank line after `public:`. Core code puts protected helpers at the end of the class, or keeps the helper public, the way `deterministic()`/`possiblyUnknown()` keep their logic in the base virtual. Move the helper's declaration to the protected section at the bottom of `ExprNode`.

### N2 - nit - false positive: `ts || lts` is refused (`f29`)
Concatenation converts each operand to text on its own. The text keeps the zone, so nothing depends on the session. The base rule sees TZ+non-TZ and refuses. The PR's own reasoning for LIKE applies here too: `ConcatenateNode` could skip conversions as `ComparativeBoolNode` does for LIKE. That's conservative and harmless, so at least mention it.

### N3 - nit - the @2 keyword for non-deterministic functions
`GEN_UUID`, `RAND` and `RSA_*` don't depend on the session. They differ on every call. "depends on the session (GEN_UUID)" reads oddly. Acceptable, but one message argument like "non-deterministic GEN_UUID" or a second message would be more accurate.

### N4 - nit - `strcmp(function->name, "ROUND") / "QUANTIZE"` (ExprNodes.cpp, `SysFuncCallNode::sessionDependency`)
A core developer would more likely add a flag to the `SysFunction` table (like `DETERMINISTIC`/`CONSTANT`) for "rounds with the session DECFLOAT mode" and "compares its arguments" (MAXVALUE/MINVALUE, S1). Name compares do exist (`strcmp(function->name, "CRYPT_HASH")` in SysFunction.cpp:197), so this is a preference.

### N5 - nit - `MAKE_DBKEY('T', ...)` resolves the name through the session's search path
`evlMakeDbkey` calls `attachment->qualifyExistingName` (SysFunction.cpp, around line 5510), so in 6.0 the result depends on `SET SEARCH_PATH`. It is accepted (`f23`). It's an odd thing to index, so list it in "Not covered", or refuse MAKE_DBKEY with a non-literal or unqualified name.

### N6 - nit - test and docs text
- `gh_9420_test.py` "Checked on 6.0.0.2550-427c899 with the fix": 427c899 is master. Use the build id from the PR head.
- README.expression_indices says "EXTRACT, DATEDIFF and TRUNC ... are allowed". `datediff(hour from lts to ts)` is refused (`f18`, correctly). Say "on a single value with a time zone" or similar.
- PR.md "Testing" is still a placeholder.

## Checked and fine
- Kept and correct: `coalesce/iif/case` returning text, `substring/lpad/position` over TZ, `cast(ts as varchar)`, `ts at time zone <column>`, `extract(hour from ts at time zone 'UTC')`, `first_day(of month from ts)`, `hash(ts)`, `d = lts`, `trunc(w, 2)`, `cast(i64 as decfloat(34))`, `cast(i as decfloat(16))`, `v > 0.1`.
- Refused and correct: TIME WITH/WITHOUT TZ casts (`f11`, `f12`), DATE→TZ (`f13`, `f14`), `nullif(ts, text)`, `is not distinct from text`, mixed BETWEEN, `ts - timestamp`, `round(w, 2)`, `cast(dbl as decfloat(34))`, `cast(w as numeric(38,2))`, `v > 1e0`.
- `INACTIVE` indexes are checked too: the check runs before `if (active)`. `ALTER INDEX ... ACTIVE`, constraint indexes and gbak restore keep `checkSessionIndependent = false`.
- Style otherwise matches `deterministic()`: a base virtual that walks `getChildren(holder, false)` and short-circuits, with inline one-line overrides on the CURRENT_* nodes. It's non-const because `getDesc` is non-const, which is fine.

VERDICT: merge after fixes
