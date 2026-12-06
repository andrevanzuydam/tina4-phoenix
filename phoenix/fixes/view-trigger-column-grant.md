# UPDATE through a view WITH CHECK OPTION needs every column granted (#6491)

**Upstream check (2026-12-06).** No upstream PR mentions #6491 or CORE-6247; assigned to AlexPeshkoff in 2020, no comments. `upstream/master` is `36fcb9c344`; this branch is cut from it.

**Problem.** User FOO has SELECT and UPDATE (X, Y) on two views of TEST(ID, X, Y). `update v set x = 1, y = 2` works through the plain view and fails through the view WITH CHECK OPTION: "no permission for UPDATE access to COLUMN V_TEST2.ID". The same happens for any view with triggers, not only CHECK OPTION.

**Cause (read in source).** For a view with triggers (CHECK OPTION adds two), `ModifyNode::pass1Modify` builds two internal copies with `pass1ExpandView`: OLD to NEW of the view (`mapView`), and the view's NEW to the base table's NEW (`subMod`). Each copy assigns every column. Pass 1 posts privileges for each field it meets, and the view's NEW stream is flagged for modify, so reading the view's NEW.ID asks FOO for UPDATE on ID. Measured: the refusal comes at prepare (`set planonly`), before any trigger runs.

**Fix.**
- `AssignmentNode::viewCopy`, set by `pass1ExpandView` (and kept by `copy`): pass 1 of its source runs as a validation expression, so the engine's read posts no privilege.
- `mapView`'s pass 1 runs the same way; it only moves the view's OLD row into its NEW row.
- Unchanged: columns FOO sets, and the base table's columns checked for the view's owner. A view owner without UPDATE on the base's ID is still refused.

**Proof.** [test.py](view-trigger-column-grant/test.py), through the server, users FOO and VOWN:
- the issue's CHECK OPTION view, a view with a user BEFORE UPDATE trigger
- still refused: SET ID without the grant, no UPDATE grant at all, the CHECK OPTION violation, the owner lacking base columns
- unchanged: the plain view, INSERT through the CHECK OPTION view
- [red 5/8](view-trigger-column-grant/red-2026-12-06.md) on upstream `36fcb9c344`, [green 8/8](view-trigger-column-grant/green-2026-12-06.md)
- firebird-qa: views with grants or CHECK OPTION, 26 run, all pass; every "no permission" test, 54 run, the same 1 failure as master

**Branch.** `fix/view-trigger-column-grant` (`4e483868eb`), PR text in [PR.md](view-trigger-column-grant/PR.md), not posted.
