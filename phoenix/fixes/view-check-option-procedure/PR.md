# Pull request draft - not posted

**Title:** Fix #3191 - Views based on procedures shouldn't accept WITH CHECK OPTION
**From:** `andrevanzuydam/tina4-phoenix:fix/view-check-option-procedure` (`6dadd4c278`) **into** `FirebirdSQL/firebird:master`

---

Fixes #3191.

On current master this doesn't just get accepted - it crashes the engine:

```sql
create procedure p returns (rc int) as begin rc = 1; suspend; end;
create view v2 as select rc from p where rc > 0 with check option;   -- SIGSEGV
```

The crash is in `PASS1_make_context`, called from `CreateAlterViewNode::createCheckTrigger`. The "Only one table allowed for VIEW WITH CHECK OPTION" check looks at the parser's `FROM` item, and the parser makes every name a `ProcedureSourceNode` until it's resolved, so a real procedure passes. The check triggers are then built against a source that isn't a table.

With this change the resolved contexts decide. If the view's source is a procedure, it's refused with the existing message, "Only one table allowed for VIEW WITH CHECK OPTION". No new message, and nothing changes for tables and views.

## Testing

9 cases, each in its own database on the build's own isql, so a crash shows as the exit code ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/view-check-option-procedure)):
- a procedure with and without arguments, with an alias, and `ALTER VIEW` onto one
- controls: a table, a check that's still enforced, a view on a view, and a procedure view without the option

On master 4 crash; with the change all 9 pass.

firebird-qa full suite: the same failures as master, nothing new. One test, `gh_9072`, failed once because another test's database wrote a warning to firebird.log while it was watching; it passes 3 of 3 on its own. The fork's CI: 23 of 23 green.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
