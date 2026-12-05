# Pull request draft - not posted

**Title:** Fix #3129 - ALTER VIEW opens a can of worms for (invalid) recursive views
**From:** `andrevanzuydam/tina4-phoenix:fix/view-cycle` (`59386b80e0`) **into** `FirebirdSQL/firebird:master`

---

Fixes #3129.

`ALTER VIEW` (and `CREATE OR ALTER VIEW`) accepts a definition that makes views select from each other:

```sql
create view v1 as select a from t;
create view v2 as select a from v1;
alter view v1 as select a from v2;   -- accepted
select * from v1;                    -- Too many Contexts of Relation/Procedure/Views
```

Once that's committed, every query on either view, or on any view built on them, fails.

With this change the DDL fails instead, with a new message: "View @1 references itself, directly or through other views". `CreateAlterViewNode::execute` stores the new `RDB$VIEW_RELATIONS` rows as before. Then `checkViewCycle()` starts from what the new definition reads and follows each view's `RDB$VIEW_RELATIONS` and `RDB$DEPENDENCIES` (the dependencies cover a view's subqueries). If that path leads back to the view being defined, the statement is refused. The definition's own sources are its DSQL contexts, union members included, plus a walk of the compiled RSE for subqueries and derived tables, including the aggregate and union sources that don't appear among a node's children.

The message is JRD 1028 (`isc_view_cycle`). My PR for #1560 also adds a message as 1028, so whichever of the two lands second needs 1029.

## Testing

20 cases, one database each, on the build's own isql ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/view-cycle)). They cover:
- cycles of two and three views, from the middle of a chain, through a join, a subquery, an aggregate subquery, a derived table, a `UNION`, and through another view's subquery
- `CREATE OR ALTER`, and the message text
- controls that must still work: diamonds, the same view twice, a new view on top, an `ALTER` onto another table

Each case also selects every view's column afterwards. On master 12 fail; with the change all 20 pass.

firebird-qa: the 197 tests that alter, recreate or create-or-alter a view fail the same 8 tests on master and with this change. Full suite: the same 81 failures as master, nothing new (one timing test, `gh_8219`, passed this time and fails on master). The fork's CI: 23 of 23 green.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
