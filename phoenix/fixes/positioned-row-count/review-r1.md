# Review r1 - positioned-row-count (fix/positioned-row-count, #6065 / CORE-5803)

Net diff: `src/dsql/StmtNodes.cpp` +14, two hunks - `EraseNode::erase` (req_evaluate) and `ModifyNode::modify` (req_evaluate) clear `req_records_affected` when the node carries `MARK_POSITIONED`, before `bumpModified(false)`.

## What the bug is, checked against the source

- `ROW_COUNT` reads `request->req_records_affected.getCount()` (ExprNodes.cpp:7612): `writeFlag ? modifiedRows : fetchedRows` (exe.cpp:186).
- Resets happen only in: `ForNode::execute` after `cursor->open` (StmtNodes.cpp:7083), explicit `FETCH` (1574), `StoreNode` when its parent is not a FOR (10751), and request start (exe.cpp:1030).
- A PSQL positioned UPDATE/DELETE (`dsqlPass`, 3362 / 8998) is wrapped in a `SavepointEncloseNode` with no `ForNode` of its own, and `pass2` skips `pass2FindForNode` for `MARK_POSITIONED` (3685, 9441). So nothing resets the counter and each positioned statement adds 1. The issue is real and still present on upstream master (36fcb9c344); red run confirms 1,2,3.

## Paths checked

- **Explicit cursor (DECLARE CURSOR / FETCH):** FETCH clears and bumps fetched; the positioned UPDATE then clears again and counts 1. Correct. firebird-qa tests that read `row_count` right after `fetch` (core_0899, core_2817, core_3343, core_4379, functional/gtcs/test_cursors) read it before the UPDATE, so they are unaffected.
- **DSQL client-side positioned (`TYPE_UPDATE_CURSOR` / `TYPE_DELETE_CURSOR`, 3386 / 9073):** these get `MARK_POSITIONED` too but run inside a generated FOR whose open already clears; the extra clear is a no-op. isc_info_sql_records uses `req_records_updated/deleted`, not `req_records_affected`, so client record counts are unchanged.
- **Views with triggers:** `pass1` copies `MARK_POSITIONED` into the substituted `viewNode` (3638, 9388). The inner node's req_evaluate runs after the outer node's req_evaluate but before any `bumpModified(true)`, so the inner clear cannot wipe a counted row. Result equals the searched-statement count on the same view. OK.
- **Failure mid-statement:** clear + writeFlag happen before the record work; if the UPDATE raises and a WHEN handler reads ROW_COUNT it gets 0, same as a failing searched UPDATE (FOR has already cleared). Consistent.
- **Positioned DELETE of an already deleted row / second DELETE:** now reports 0 instead of the stale previous count - an improvement.
- **MERGE / UPDATE OR INSERT / RETURNING:** not `MARK_POSITIONED`; untouched. `MARK_AVOID_COUNTERS` still short-circuits first.
- **Threads/lifetimes:** `req_records_affected` is per-request state; triggers run in their own requests. No open/close pairs touched; nothing for fb_assert to object to.
- **Siblings:** `StoreNode` already resets outside a FOR (10750); the change makes Modify/Erase match it. No other writer of `bumpModified(false)` is left without a reset.

## Upstream

- No upstream PR for #6065 / 5803 / ROW_COUNT / `req_records_affected` (`gh pr list --state all`). Issue open since 2018, no developer comment, no firebird-qa test (`issue-6065` / `core_5803` not present; `core_5535_test.py` says `issue-5803` but that is a different ticket numbering - CORE-5535).
- Upstream master has not changed this code since the merge base.

## Findings

1. **nit** - StmtNodes.cpp:3774-3777 and 9532-9535: the comment cites `CORE-5803`; upstream code comments rarely cite tickets and when they do now use the GitHub number. Suggest dropping the ticket or writing `#6065`, and shortening to one line, e.g. `// Positioned DML has no FOR of its own to reset the counters`. Also `StmtNode::MARK_POSITIONED` can be unqualified (`MARK_POSITIONED`) to match `MARK_AVOID_COUNTERS` on the line above, inside a `StmtNode` member.

2. **nit** - phoenix/fixes/positioned-row-count/test.py: covers only `FOR ... AS CURSOR`. Add one explicit `DECLARE CURSOR` / `FETCH` / `UPDATE ... WHERE CURRENT OF` / `ROW_COUNT` case (the other path that reaches the new code) and one positioned UPDATE through an updatable view. PR.md says DSQL record counts for UPDATE/DELETE/MERGE/UPDATE OR INSERT/RETURNING were checked, but those checks are not in the script - either add them or drop the claim.

3. **nit** - PR.md still has the `QA_RESULT` and `CI_RESULT` placeholders; fill them before posting. For upstream a firebird-qa test `bugs/gh_6065_test.py` (the reporter's script, expecting 1/1/1) is worth offering, though Pavel usually writes his own.

No blockers, no should-fix. The change is the smallest complete one, uses the existing flag that already distinguishes positioned DML, and mirrors the StoreNode reset idiom.

VERDICT: merge as is
