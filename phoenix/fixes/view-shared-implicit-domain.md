# CREATE OR ALTER VIEW fails when another view uses its expression column's domain (#5140)

**Upstream check (2026-12-06).** No upstream PR covers it. #5140 (2015): asfernandes reproduced it; hvlad "no quick solution"; the reporter called it a blocker twice and added the UNION shape in FB 3 and 4. `upstream/master` is `36fcb9c344`; this branch is cut from it.

**Problem.** `view_level1 (id) as select cast(null as xint) ...`, `view_level2 (id) as select id from view_level1`, then `create or alter view view_level1 (id) as select id from t` fails at commit: "cannot delete DOMAIN RDB$1, there are 1 dependencies". The same when the first view was a UNION (every UNION column gets an implicit domain). There's no workaround short of dropping the dependent views.

**Cause (read in source).** An expression column of a view gets an implicit domain RDB$n. A view on it takes that same RDB$n as its own column's field source. When ALTER VIEW turns the expression into a plain column reference, `CreateAlterViewNode` erases the old RDB$n straight away, while view_level2 still uses it. (Expression to expression modifies RDB$n in place and works.)

**Fix.** The old domain's name is noted, the column is changed first, and the domain is then removed through `DropRelationNode::deleteGlobalField`, as DROP VIEW does: it erases an implicit domain only when no relation field, procedure parameter or function argument still uses it. view_level2 keeps RDB$1 as its own column's domain; dropping view_level2 later removes it.

**Proof.** [test.py](view-shared-implicit-domain/test.py), a fresh database per case:
- the issue's views commit; view_level2 and view_level1 read the table's row; view_level1 is now on XINT
- the UNION shape; two dependent views
- dropping the dependent view removes RDB$1; with no dependent view the old domain is removed at once
- expression to expression unchanged; gbak backup and restore of the result
- red 2/9 on upstream `36fcb9c344`, [green 9/9](view-shared-implicit-domain/green-2026-12-06.md)
- firebird-qa: the 190 tests with ALTER VIEW, CREATE OR ALTER VIEW or RECREATE VIEW fail the same 8 as master

**Not covered.** The issue's first point - `cast(null as xint)` in a view gives an implicit domain instead of XINT - is how view expressions are typed and is left alone.

**Branch.** `fix/view-shared-implicit-domain` (`a04b9a033c`), PR text in [PR.md](view-shared-implicit-domain/PR.md), not posted.
