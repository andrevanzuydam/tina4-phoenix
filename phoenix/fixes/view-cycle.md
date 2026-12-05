# ALTER VIEW makes views select from each other (#3129)

**Problem.** `v2` reads `v1`; `alter view v1 as select a from v2` is accepted and committed. From then on every query on `v1`, `v2`, or any view on them fails with "Too many Contexts of Relation/Procedure/Views". Measured on master `9ee1900666` ([red](view-cycle/red-2026-12-05.md)). A view on itself is already refused (DSQL can't see the view it's defining).

**Fix.** In `CreateAlterViewNode::execute`, right after the new `RDB$VIEW_RELATIONS` rows are stored, `checkViewCycle()` walks from the definition's sources and raises `isc_view_cycle` ("View @1 references itself, directly or through other views", JRD 1028, SQLCODE -607) if it gets back to the view.
- **The definition's sources:** its DSQL contexts (union members included) plus a walk of the compiled RSE (`collectViewSources`, via `getChildren`) for subqueries and derived tables, and into `AggregateSourceNode`/`UnionSourceNode`, which keep their queries outside `getChildren()` (follow-up `59386b80e0`, found while fixing #4107).
- **What other views read:** their `RDB$VIEW_RELATIONS` rows plus their `RDB$DEPENDENCIES` (view or table), which cover their subqueries.

**Message number.** #1560's fix (`fix/view-check-option`) also takes JRD 1028. Whichever lands second moves to 1029 - noted in both PR drafts.

**Proof.** [test.py](view-cycle/test.py): 20 cases, each also selecting every view's column afterwards. Cycles direct, longer, middle-of-chain, through a join, subquery, derived table, UNION, and through another view's subquery; CREATE OR ALTER; the message. Controls: diamonds, the same view twice, a new view on top, ALTER to another table. Each case also checks every view still answers. 12 red on master, [green 20/20](view-cycle/green-2026-12-05.md). The 197 firebird-qa tests that touch view DDL fail the same 8 as master.

**Branch.** `fix/view-cycle` (`a347132573`, `59386b80e0`), PR text in [PR.md](view-cycle/PR.md), not posted.
