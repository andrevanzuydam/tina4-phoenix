# Review r1 - index-expression-self-read (fix/index-expression-self-read, #4107)

Reviewed: net diff of `origin/fix/index-expression-self-read` against its merge-base with `upstream/master` (one file, `src/dsql/DdlNodes.epp`). Line numbers are on the branch.

## What the change does

`defineComputed()` gains an optional out parameter that returns the DSQL-passed expression. `CreateIndexNode::execute` walks that expression with a new `readsRelation()` and raises `isc_circular_computed` if any `RelationSourceNode` in it has `ctx_relation->rel_name` equal to the indexed table. The walk adds `AggregateSourceNode::dsqlRse` and `UnionSourceNode::dsqlClauses`, which `getChildren()` doesn't return.

The mechanics are sound for what it covers. `relation->dsqlName` is schema-qualified by `CreateIndexNode::dsqlPass` (`qualifyExistingName`) before `execute`, so the `QualifiedName` comparison works. The `NodeRefsHolder` walk matches how DSQL walks nodes elsewhere. LTT indexes refuse expressions earlier anyway. There are no lifetime pairs to check: no attachments, contexts or open/close pairs change, and fb_assert has nothing to object to.

## Findings

### Blocker 1 - it guards one DDL spelling and leaves the engine crash in place. Upstream has already pushed back on this approach.

DdlNodes.epp:14470-14477. Issue #4107 is an engine crash: a consistency check on 2.5 Windows, SIGSEGV on master per our red run. The change doesn't touch the crash. It only stops `CREATE INDEX` from storing the most direct form of the expression. The same index still reaches the engine through paths the DDL check can't see:

- **Restore.** gbak restores `RDB$INDICES` (expression BLR included) directly, not through `CreateIndexNode`. A database from any earlier version that has such an index still crashes on its first insert after restore. Today that is every version, 2.x to 5.x.
- **Indirection created or altered after the index.** Examples: `computed by ((select x from p(id)))` with procedure `p` later altered to read `t`, a PSQL function that reads `t`, or a view over `t`. The DSQL tree only holds `ProcedureSourceNode`, the function call, or a `RelationSourceNode` whose `ctx_relation` is the view, so `readsRelation` returns false. Even a perfect walk can't see an `ALTER PROCEDURE` issued later. firebird-qa `bugs/core_6015_test.py` (#6265) pins exactly that pattern: index over a procedure, procedure altered afterwards to touch the indexed table. The engine's answer there is the runtime guard in `IndexExpression::IndexExpression` (btr.cpp ~656, "Attempt to evaluate index expression recursively"), not a DDL refusal.
- **A computed column of `t` that reads `t`.** The index expression `computed by (c)` holds only a `FieldNode`. DSQL doesn't expand `c`'s COMPUTED BY source, so the walk finds no subquery. This is a concrete hole in the static check itself, not an alteration-order problem.

Upstream review of the same kind of change: open PR #9232 ("Restrict computed indexes over system tables", Ev3nt) refuses an expression index at DDL time to avoid a recursion crash. aafemt answered "This is not a fix. Break the recursion instead." and pointed at delaying computed-index loading during the relation scan (`REL_being_scanned` / `REL_rescan`). dyemanov questioned the use case but didn't overrule him. Expect this PR to get the same reply.

Concrete change: find where the self-read actually crashes. That is either recursive compilation of the index expression while the relation's indexes are being loaded or scanned (idx.cpp ~770 `MET_parse_blob` of `idx_expression`, reached again from the subquery's optimizer looking at `t`'s indexes), or a path that bypasses the existing `findRequest` guard. Then turn it into a clean error at that point, the way #6265 did. Notice that `count(*)` and the `union` case don't crash on master but `min(id)`, the correlated subquery and `exists` do. The difference is whether the subquery's optimizer considers `t`'s indexes, which points at index-expression loading or compilation, not evaluation. That is a theory: confirm it in a debugger before writing the fix. A DDL refusal can ride along as a usability extra, but it isn't the fix for #4107.

### Should-fix 2 - it refuses definitions that work today, which is a design question (#3616)

DdlNodes.epp:14476. Our own red run shows `count` and `union` don't crash on master: the CREATE succeeds and the insert works. They "fail" only because the test expects a refusal. After this change they're errors. #3616 (which replaces #4107) is the open request to forbid SELECT in expression indexes. In that thread Sean Leyne argued against killing the feature, and nobody has decided it. Narrowing the ban to self-reads is still a behaviour change to accepted DDL, and it belongs on firebird-devel or in the PR description as a question, not as a silent part of a crash fix. If the runtime fix (blocker 1) lands, this refusal may be unnecessary.

### Should-fix 3 - the wrong message

DdlNodes.epp:14477. `isc_circular_computed` reads "Cannot have circular dependencies with computed fields". The user is creating an index, not a computed field. A core developer would add a message (jrd.h msg) along the lines of "Expression index @1 cannot read its own table @2", or use `isc_no_meta_update` + `isc_random` as PR #9232 does for prototyping. Without the index and table names the error is hard to act on in a script.

### Should-fix 4 - sibling: a partial-index condition gets no check

DdlNodes.epp:14488-14498 (`definePartial`). `create index i on t (a) where (select count(*) from t) > 0` goes through the same DSQL pass and stores a condition BLR that is evaluated per record at insert, through the same `idx_condition_statement` machinery (idx.cpp ~775). The test's only partial case is `where a > 0`. Suspicion, unproven: it crashes the same way as the expression case. Either cover it with the same rule or test it and record why it's safe. This becomes moot if blocker 1 fixes the recursion in the engine.

### Should-fix 5 - the walk misses procedure and table-function arguments

DdlNodes.epp:392-434. `ProcedureSourceNode::inputSources` and table-value function arguments (`UnlistFunctionSourceNode`, `GenSeriesFunctionSourceNode`) aren't reached by `getChildren()`, the same way aggregate and union weren't. So `computed by ((select x from p((select min(id) from t))))` passes the check. If the static check stays, handle these the way `AggregateSourceNode`/`UnionSourceNode` are handled, or (better) look for an existing DSQL visitor such as `SubSelectFinder` or `dsqlFieldFinder`-style overrides that already know every node's children.

### Nit 6 - the comment is now orphaned

DdlNodes.epp:391-392. The new function was inserted between `// Define a COMPUTED BY clause, for a field or an index.` and `defineComputed`, so that comment now sits above the wrong function and readsRelation's own comment sits under it. Move `readsRelation` above the existing comment, or after `defineComputed`.

### Nit 7 - the out parameter

DdlNodes.epp:115-116, 466-467. The optional `ValueExprNode** compiled = nullptr` on a static helper is fine. A core developer would more likely have `defineComputed` return the `ValueExprNode*` (both other callers ignore it) rather than add a defaulted out pointer. Style only.

### Nit 8 - the pool argument

DdlNodes.epp:476. `*tdbb->getDefaultPool()` is passed only to build `NodeRefsHolder`. Elsewhere in DSQL the pool comes from `dsqlScratch->getPool()`. It doesn't matter functionally (short-lived holder), but use `dsqlScratch->getPool()` for consistency with the rest of the DSQL-side code.

## Test

`test.py` is a good shape: isql embedded, one database per case, and a crash shows in the exit code. It goes red on master (7/11) and green on the fix (11/11). But it only tests the DDL refusal. It has no case for the crash paths that stay open: a restored or pre-existing index, a procedure altered after the index, a view over `t`, a computed column of `t`, or a partial condition with a self-read. For upstream, a firebird-qa test is needed. There is none for issue-4107/CORE-3763 (`grep` finds nothing). It should pin the engine error on insert, not just the DDL error, the way `bugs/core_6015_test.py` does.

## firebird-qa behaviour check

No qa test creates an expression index that reads its own table. `gh_7062`, `core_6015` and `remove_old_db_versions_on_rollback` read other tables or procedures, so the change wouldn't break them. `core_6015` is the precedent that argues for a runtime guard (blocker 1).

## Upstream status

There's no upstream fix and no PR for #4107, #3616 or CORE-3763/3247. Related: open PR #9232 (system-table expression indexes, refused at DDL) has the "break the recursion instead" pushback quoted above.

VERDICT: rework
