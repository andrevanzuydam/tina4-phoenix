# Review r1 - session-dependent-index-keys

- Branch: `origin/fix/session-dependent-index-keys` (one commit, `49388a888f`), merge base = `upstream/master` `844f240552`.
- Diff: `src/dsql/DdlNodes.epp` (+144), `src/include/firebird/impl/msg/dyn.h` (+1), `src/include/gen/Firebird.pas` (+1).
- Issues: #9420 (main), #9355, #9356, #9280. Upstream PR search: only our own #9413 (narrow #9280 fix). On #9413, hvlad: "The PR is OK, but first let decide where the real bug lies". No maintainer has answered the question on #9280/#9420 about which way to go. #9420, #9355 and #9356 have no comments.
- Measured on the embedded engines: fix = `phoenix-slots/s4`, master = `phoenix-slots/m` (`427c899009`). Scripts are in `/private/tmp/claude-501/s/708443145185/scratchpad/rv-sidx/` (`probe1.sql` false negatives, `probe2.sql` false positives, `probe3.sql` odd nodes, `demo.sql` wrong results on the fixed build).
- `cases.sql` behaves as described on s4: all 15 `r*` refused, all 10 `k*` created.

## Design (read first)

Refusing the definition is the right direction, and it is better than the alternative the issue offered (computing keys in fixed settings). An index lookup is matched against the query's expression, which the query evaluates in its own session. If keys were stored as UTC/default-rounding values, `cast(ts as timestamp) = X` run at +02:00 would look up a key the natural scan doesn't produce, so the mismatch would just move to the read side. PostgreSQL makes the same choice (IMMUTABLE only). Make this argument in the PR text; it answers hvlad's "where does the real bug lie".

It is still a behaviour change to DDL that Firebird has accepted since 2.x (core_2833 / #3219 had a user relying on a `CURRENT_DATE` index plus a nightly restore, and dimitr answered "fix the crash", not "refuse it"). Nobody upstream has chosen a direction yet. Ask the question on #9420 (or firebird-devel) and link this branch as the proposal before opening the PR. That is finding B1.

## Findings

### B1 - blocker - the direction isn't agreed, and the PR breaks six firebird-qa tests without touching them
Every one of these creates an index the fix now refuses, so the test's setup or expected output fails on 6.0:

| Test | Statement | Refused for |
|---|---|---|
| `tests/bugs/core_2833_test.py:63` (>=3) | `case ... coalesce(ablauf, current_date+1) <= current_date ...` | CURRENT_DATE |
| `tests/bugs/core_4937_test.py:57` (>=3) | `case when tms < current_timestamp then 1 else 0 end` | CURRENT_TIMESTAMP |
| `tests/bugs/core_5606_test.py:50` (>=4.0) | `rdb$get_context('SYSTEM', s)` | RDB$GET_CONTEXT |
| `tests/bugs/gh_8793_test.py:32` (>=6.0, `db_factory` init) | `unique index ... rdb$get_context('USER_SESSION','TMP') ...` | RDB$GET_CONTEXT. The init script fails, so the whole test errors. The test exists to get an index that fails on restore, and it will need another way to build one. |
| `tests/functional/metacache/test_79b12a6f.py` (>=6.0) | `rdb$get_context('SYSTEM', s)` | RDB$GET_CONTEXT |
| `tests/functional/index/create/test_all_cases_basic.py:207,250` (>=4) | `... where dt = current_date` (two indexes, both listed in its expected output) | CURRENT_DATE |

Fix: hold the PR until a maintainer answers on #9420. Then go through each test on a firebird-qa branch: split the expected output for 6.x, or rewrite the index to a session-independent one where the test is about something else (core_4937 is about view/union index use, core_5606 is about the error message, test_79b12a6f is about metacache). List the test changes in the PR.

### B2 - blocker - an expression index on a COMPUTED BY column bypasses the check, and #9420's own case still returns wrong rows on the fixed build
`sessionDependency` (DdlNodes.epp:397) only looks at the DSQL tree. A `FieldNode` for a computed column is a leaf there, and its `COMPUTED BY` expression is never examined.

```sql
alter table t add c_loc computed by (cast(ts as timestamp));
create index i_c on t computed by (c_loc);     -- accepted on the fix
-- row 1 inserted at UTC, row 2 (same instant) at +02:00, then queried at UTC:
-- PLAN (T INDEX (I_C)) -> 1,  PLAN (T NATURAL) -> 2   (s4, demo.sql)
```

This is the exact #9420 expression, one column away. Fix: when a `FieldNode` refers to a computed field, check that field's expression as well. That means loading the computed BLR, or running the whole check in JRD on the compiled expression, where computed fields are already expanded (see S5).

### S1 - should-fix - more false negatives, all accepted on s4 (probe1.sql). Four were shown to return wrong rows.
| Construct | Why it depends on the session | Wrong rows shown |
|---|---|---|
| `extract(hour from ts at local)`, `cast(ts at local as varchar(60))`, `extract(timezone_hour from ts at local)` | `AtNode` with no `zoneArg` (AT LOCAL) converts to the session time zone. `TYPE_AT` isn't in the switch. | yes: index 1 / natural 2 |
| `quantize(v, 1)` | QUANTIZE rounds with the session DECFLOAT rounding mode. Only ROUND is special-cased (line 431). | yes: index 1 / natural 2 |
| partial `where ts in ('2026-01-01 12:00:00', ...)` | Text converted to TZ in the session zone. The IN list's literals sit under a `ValueListNode` (KIND_LIST), so the mixing loop at the IN node never sees them. | yes: index 1 / natural 2 |
| `coalesce(ts, '2026-01-01 00:00:00')`, `iif(c, ts, '...')`, `case ... ts else '...'`, `minvalue(ts, '...')` | The result type is TZ and the text branch is converted in the session zone. Text only counts in a boolean node (line 493). | same mechanism, not run |
| `sqrt(v)`, `exp(v)`, `v / 3`, `v * 1.123456789012345`, `i64 + v`, partial `v = i64` | DECFLOAT arithmetic and implicit conversion follow the session rounding and traps | (PR's "Not covered" names arithmetic, but not functions or implicit conversion) |
| `d > (select max(cast(ts as date)) from t t2)` | The cast is under an aggregate in a subquery. The walk doesn't reach it (probably through `DsqlMapNode`), although `x02`/`x03` (CURRENT_DATE inside a subquery's WHERE) are caught. | - |
| stored function returning `localtimestamp` (`f_now()`), and `cast('NOW' as date)` / `d > 'TODAY'` | Listed under "Not covered". `UdfCallNode` already has `fun_deterministic` (ExprNodes.cpp:13519), so refusing non-DETERMINISTIC functions is cheap. That's a compat call for the maintainers, so mention it as an option. | - |

Fix: add `TYPE_AT` with `!zoneArg`. Treat QUANTIZE like ROUND (and, if the direction is "be strict", the DECFLOAT-result math functions). When a node's own result type is TZ, count text children as "without TZ" in any node, not only booleans. Look through `ValueListNode` children in the mixing loop (or run the mixing check on the IN node with its list items). Every case the code still lets through should be listed in "Not covered".

### S2 - should-fix - PR text overclaims #9280 and leaves out #9356
- #9280 is a parallel build that is inconsistent with itself, in one session with consistent settings. The refusal only stops the reported expressions from being created. Anything still accepted (B2, S1) and every existing index rebuilt by `ALTER INDEX ... ACTIVE` with `ParallelWorkers > 1` in a session with non-default `SET TIME ZONE`/`SET DECFLOAT` still produces a mixed index: worker attachments use default settings and the owner uses its own (from the code path described on #9280; not run here). So #9413 is still needed. Write "Related #9280" (or "Fixes the reported cases of #9280; #9413 fixes the parallel build"), not "fixes #9280".
- #9356 (`CURRENT_TIMESTAMP` partial index) is fixed by this change exactly as #9355 is. Add "Fixes #9356".
- "Fixes #9355" is fair for the reported `CURRENT_DATE` condition. Note that `d <= 'TODAY'` / `cast('NOW' as date)` still get through.
- "Testing" is still a placeholder.

### S3 - should-fix - compat notes missing from the PR text
- `isql -x` scripts and DDL scripts from 3.0-5.0 that create these indexes now fail on 6.0. gbak restore still works: it stores RDB$INDICES directly and never goes through `CreateIndexNode`.
- Replicated DDL from a 5.0 primary to a 6.0 replica would now fail on the replica.
- LTT indexes: `defineLocalTempIndex` already refuses expression and partial indexes, so that path is unaffected (checked, fine).

### S4 - should-fix - firebird-qa test checks refusal only, not the reported symptom across sessions
`gh_9420_test.py` is red on master (all five indexes created) and green on the fix, so it does test the change. Add one of the S1/B2 holes once they're closed (e.g. the computed-column case) so the test covers the indirection. The test text "Checked on 6.0.0.2550-427c899 with the fix" needs the real build id once it's built from the PR head.

### S5 - should-fix (style/design) - where the check lives
A core developer would probably not put a type switch in `DdlNodes.epp`. `ExprNode::deterministic(thread_db*)` (Nodes.h:706, overridden by `SysFuncCallNode`, `UdfCallNode`, `CurrentDate`... ) is the existing per-node virtual for the same kind of question. A sibling virtual (e.g. `bool sessionIndependent(...) const`, default = all children independent, overridden by CAST, AT, SYSFUNC, UDF, the CURRENT_* nodes and FIELD for computed fields) would let each node own its rule and expose its implicit conversions. If it runs on the compiled JRD expression at `CREATE INDEX` time, computed fields come expanded for free (fixes B2), and `getDesc` gives the real argument types after implicit coercion (helps S1). At the least, expect the reviewer to ask for this.

### N1 - nit - DdlNodes.epp:393 - orphaned comment
`// Define a COMPUTED BY clause, for a field or an index.` now sits above `sessionDependency`, separated from `defineComputed` by ~130 lines. Move the new functions above that comment.

### N2 - nit - DdlNodes.epp:397-500 - `getChildren` is called twice per node
Once in `sessionDependency` (mixing loop) and once in `checkIndexSessionIndependent`. Also, `DsqlDescMaker::fromNode` is re-run on every child at every level. Harmless for index-sized expressions, but one walk that returns the children's descriptors would be cleaner.

### N3 - nit - English fragments passed as message argument @2
"the session time zone", "the DECFLOAT rounding mode", "a sequence", "a session or transaction value" are untranslatable text inside a message argument. Either use one message per reason, or pass only SQL keywords (`CURRENT_DATE`, `AT LOCAL`, `SET TIME ZONE`, `SET DECFLOAT ROUND`).

### N4 - nit - minor false positives (conservative, acceptable but worth a line in the PR)
- `where ts like '2026%'` / `starting with '2026'` are refused (LIKE converts the TZ value to text in its own zone, so they don't depend on the session).
- `cast(v as double precision)` is refused: it's unclear whether the decfloat-to-double conversion follows the session rounding mode. Suspicion only.
- `rdb$get_context('SYSTEM','ENGINE_VERSION')` is refused (fine).
- A text literal with an explicit zone (`ts > '... UTC'`) is kept, because DSQL folds it to a TZ literal (checked: `r13` folds to `blr_timestamp`, so refusing it is correct).

### N5 - nit - message numbering
DYN 337 / `isc_dyn_index_session_dependent = 336068945` are consistent with dyn.h (last 336 = 336068944) and Firebird.pas, and no other file references the DYN numbers. Re-check for a collision when rebasing, since any upstream DYN addition takes 337 first.

### Safety of `DsqlDescMaker::fromNode` on arbitrary children
No crash or wrong error on s4 for subqueries (`x01`-`x04`, `x16`, `x19`), `rdb$db_key`, DECODE, NULLIF, `AT TIME ZONE <col>`, SUBSTRING SIMILAR, TRIM, OVERLAY, IN list, window/aggregate functions (refused earlier with "Invalid aggregate reference" as on master), or parameters (same errors as master). The kind check skips list and rec-source nodes before `fromNode`. Not run on a debug build, so I can't say whether an `fb_assert` would fire in `make()`. That is a suspicion for `DsqlMapNode`/`DerivedFieldNode` inside aggregated subqueries; run `probe3.sql` on a debug build.

### Other paths
- `ALTER INDEX ... ACTIVE`, gbak restore and `COMPUTED BY` columns are not checked. That's intended and documented, and it keeps old databases working. But see B2: the unchecked computed column is the way around the check.
- No `RECREATE INDEX` / `CREATE OR ALTER INDEX` exist in the grammar. `CREATE INDEX IF NOT EXISTS` runs the check after the existence test, which is fine.
- Sibling, pre-existing and out of scope: subqueries in a partial index condition (`x16`: `where (select count(*) from u where u.dd > t.d) > 0`) are accepted on master and on the fix. Such an index depends on other rows, which is a worse version of the same bug. Mention it, or refuse subqueries too.

VERDICT: rework
