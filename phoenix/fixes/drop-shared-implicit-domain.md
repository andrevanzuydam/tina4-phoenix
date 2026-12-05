# A routine whose parameter names a column's generated domain can't be dropped (#2856)

**Problem.** A parameter can be declared `TYPE OF RDB$n`, or plain `RDB$n`, naming the generated domain of a table column. `DropProcedureNode::dropParameters` and `DropFunctionNode::dropArguments` erase every generated domain their parameters point at, assuming each is the parameter's own. Erasing the column's domain fails in `delete_field` ("cannot delete DOMAIN RDB$1 - there are 1 dependencies"), so the procedure can never be dropped or altered. A function gets a stranger error ("domain RDB$1 is not defined", parsing its BLR). Measured on master `9ee1900666`: 9 of 14 cases ([red](drop-shared-implicit-domain/red-2026-12-05.md)). Columns and PSQL variables that use `RDB$n` are fine.

**Fix.** Erase a parameter's generated domain only when no column, no other procedure parameter and no other function argument uses it. That's the rule `DropRelationNode::deleteGlobalField` already applies to columns, written the same way: each `NOT ANY` in its own parentheses. This also frees routines already stuck in existing databases.

**Found while fixing (GPRE):**
- Without parentheses, `NOT ANY a WITH ... AND NOT ANY b ...` nests `b` inside `a`'s WITH.
- An outer FOR's field passed into a nested request loses its NULL, so `EQUIV` on a NULL package name never matches. Use the routine's name with `NULLIF(..., '')`, as the surrounding code does.

**Proof.** [test.py](drop-shared-implicit-domain/test.py): one database per case, covering procedures, functions, packages, ALTER, two routines sharing one domain, and recreating after a drop. Controls check that a routine's own generated domains still go with it. 9 red on master, [green 14/14](drop-shared-implicit-domain/green-2026-12-05.md).

**Branch.** `fix/drop-shared-implicit-domain` (`113c55911f`), PR text in [PR.md](drop-shared-implicit-domain/PR.md), not posted.
