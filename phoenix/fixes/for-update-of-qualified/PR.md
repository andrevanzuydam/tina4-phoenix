# Pull request draft - not posted

**Title:** Fix #4070 - FOR UPDATE OF list does not work with columns qualified with a relation alias.
**From:** `andrevanzuydam/tina4-phoenix:fix/for-update-of-qualified` (`9f76816e36`) **into** `FirebirdSQL/firebird:master`

---

Fixes #4070.

`FOR UPDATE OF` only takes bare column names, so a query that qualifies its columns everywhere else can't qualify them there:

```sql
select r.rdb$relation_name from rdb$relations r for update of r.rdb$description;
-- Token unknown - "."
```

With this change the list takes the same column names a select list does - `col`, `alias.col` or `table.col` - through the existing `column_name` rule. The list is still accepted for compatibility and otherwise ignored, as the comment on `for_update_clause` says. btyacc's conflict counts don't change (167 shift/reduce, 10 reduce/reduce).

## Testing

11 statements ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/for-update-of-qualified)):
- an alias, a table name, a quoted alias, mixed and qualified lists, and `WITH LOCK`
- controls: bare names, no list, no `FOR UPDATE`, and an incomplete name, which is still a syntax error

On master 6 fail; with the change all 11 pass. The firebird-qa tests that use `FOR UPDATE` fail the same tests as master. Full suite: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
