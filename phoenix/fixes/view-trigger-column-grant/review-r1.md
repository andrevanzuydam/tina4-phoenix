# Review r1 - view-trigger-column-grant (fix/view-trigger-column-grant, #6491 / CORE-6247)

Reviewed: net diff of `origin/fix/view-trigger-column-grant` against its merge base with `upstream/master` (StmtNodes.cpp +15/-2, StmtNodes.h +1), the surrounding code on the branch, `FieldNode::pass1` (ExprNodes.cpp), `pass1Validations`, `pass1Update`, `pass1Modify`, the erase/store callers of `pass1ExpandView`, the issue, test.py, red/green records and PR.md.

## How the bug works, and what the change does

`FieldNode::pass1` posts a privilege for every field it sees unless `csb_validate_expr` is set; a field on a stream flagged `csb_modify` posts `SCL_update`, column-level included. For a view with triggers (WITH CHECK OPTION gives it two system triggers) `pass1Modify` builds two engine-made copies with `pass1ExpandView`:

1. `mapView` (remap=false): view OLD -> view NEW for every column. The target is the view's NEW stream (`csb_modify`, `csb_view_update`), so UPDATE is posted on every column of the view for the current user. This is the reported error.
2. `subMod->statement` (remap=true, only when the view has no user triggers): view NEW -> base NEW for every column. Its *source* is again the view's NEW stream, so UPDATE on every view column is posted a second time; its target posts UPDATE on every base column for the view owner (`csb_view` set by `pass1Update`).

The change wraps the whole `mapView` pass 1 in `csb_validate_expr = true` (StmtNodes.cpp:9264-9269) and marks every `pass1ExpandView` assignment `viewCopy` so its source alone is passed with `csb_validate_expr` set (StmtNodes.cpp:402-406, 13576). Both are needed: the first removes check 1, the second removes the source half of check 2 while keeping the owner's base-column check. It follows the existing precedent (`pass1Validations` uses the same flag for the same reason) and the RAII helper the code already uses.

Paths checked:
- User's own SET columns: still in `statement`, passed before and outside the new scopes - still checked (test case `check-option-id-not-granted`).
- Relation-level UPDATE on the view and on the base (owner): posted by `pass1Update`, not by field nodes - unchanged (`check-option-no-update-grant`).
- Nested views: each level's `viewNode` gets its own `pass1ExpandView(remap=true)` assignments (marked) and its own `ModifyNode::pass1` (wrapped `mapView`), so every level is covered.
- Subqueries hidden in a view column's expression reached through `mapView`'s OLD field: `RseNode::pass1` / `processSource` reset `csb_validate_expr` to false, so their privileges are still posted. No leak.
- Erase path (StmtNodes.cpp ~3616): the marked source is the OLD view field under `csb_erase` -> `SCL_delete`, relation-level only, already posted by `pass1Update`. No behaviour change.
- Store path (StmtNodes.cpp ~10549): source posts `SCL_insert` on view columns; INSERT grants have no column list, so no behaviour change (`check-option-insert`).
- MERGE, UPDATE OR INSERT, positioned UPDATE: all go through `ModifyNode::pass1` - covered.
- `AssignmentNode::copy` carries the flag (StmtNodes.cpp:370); these nodes are made in pass 1 and are JRD-only (no genBlr round trip), so nothing is lost.
- Threads: `csb` is per-compilation, nothing shared. No open/close or attachment lifetimes touched.

## Findings

### should-fix 1 - the same asymmetry one level down is pinned as correct (test.py `owner-base-columns-still-checked`, PR.md)
StmtNodes.cpp:13574-13576 (subMod target) still posts UPDATE on *every* base column for the view owner. Through a plain view an owner with `update (x, y)` on the base can serve `update v set x = 1`; through the same view WITH CHECK OPTION the same statement fails on `TEST2.ID`. That is #6491's bug again, just with the view owner instead of the user (the issue's owner was SYSDBA, so it didn't show). Keeping the check is the safe choice - suppressing the target would let a user granted `update (id)` on the view write `ID` where the owner has no base right - and the correct fix (post owner base-column privileges only for the columns the statement assigns) is a larger change. But the test names it "still refused" as if it were intended, and the PR says "so are the base table's columns for the view's owner" as a feature. Change: in test.py and PR.md, describe this as a known remaining difference from a plain view and say why it was left (security of the target check); upstream should see it as a disclosed limit, not discover it.

### should-fix 2 - no firebird-qa test
`grep -rn "6247\|6491"` in firebird-qa/tests finds nothing, and the three tests that grant column UPDATE near views (bugs/core_5861, gh_7506, core_5804) don't touch views with triggers. Upstream will want `tests/bugs/gh_6491_test.py`: the issue's script (non-privileged user, `grant update (x, y)` on a CHECK OPTION view, UPDATE succeeds) plus the "SET of an ungranted column is still refused" case. The fork's test.py is red before (3 FAIL on sd-base) and green after (8/8) and tests the fix; it can be the source.

### nit 1 - issue reference style (StmtNodes.cpp:403, 9266)
Comments cite "CORE-6247"; the team writes "(see #6491)" now that the tracker is on GitHub. E.g. `// The engine's own copy of a view's row reads columns the user didn't name (see #6491).`

### nit 2 - two mechanisms for mapView (StmtNodes.cpp:9264-9269 vs 402-406)
Inside `mapView` the `viewCopy` flag is redundant (the whole tree already runs with the flag set). It's correct, but a reader may wonder why both exist. One line in the ModifyNode comment helps: the wrap covers the target too, while `viewCopy` alone covers only the source so the base-table target of `subMod` keeps the owner check. Also mark the new block `{	// scope` like the one in AssignmentNode::pass1, and consider `NODE_PRINT(printer, viewCopy);` in `AssignmentNode::internalPrint` (StmtNodes.cpp:348-351) so CMP_DEBUG dumps show it.

## Behaviour change / firebird-qa
Only refusals go away: UPDATE through a view with triggers no longer needs column UPDATE (or the OLD-side column SELECT) on columns the statement doesn't set. Nothing in firebird-qa pins the old refusal (searched tests with column `grant update (...)` and views). PR.md reports the 27 view/grant/CHECK OPTION tests and 59 "no permission" tests unchanged against master.

## Upstream
Issue #6491 open, assigned to AlexPeshkoff, no comments. No PR found for 6491, CORE-6247, pass1ExpandView, mapView or csb_validate_expr (open or closed). upstream/master has 5 commits past the merge base, none touching these functions.

VERDICT: merge after fixes
