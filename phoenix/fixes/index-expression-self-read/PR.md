# Pull request draft - not posted

**Title:** Fix #4107 - internal Firebird consistency check when trying to 'wrong' use computed_by index
**From:** `andrevanzuydam/tina4-phoenix:fix/index-expression-self-read` (`73cdc94e0a`) **into** `FirebirdSQL/firebird:master`

---

Fixes #4107.

An expression index whose expression reads its own table is accepted, and the next insert into that table crashes the engine:

```sql
create table t (id int);
create index t_idx on t computed by ((select min(id) from t));
insert into t values (123);   -- SIGSEGV on master (macOS); a consistency check in the report
```

With this change `CREATE INDEX` refuses such an expression with the existing message "Cannot have circular dependencies with computed fields". `defineComputed()` gets an optional out parameter that hands the compiled expression back. `CreateIndexNode::execute` walks it and refuses if any subquery reads the indexed table. The walk includes `AggregateSourceNode` and `UnionSourceNode`, which keep their queries outside `getChildren()`.

Expressions that read *other* tables are still accepted. #3616 asks for all subqueries to be refused; that's a wider choice, and this doesn't make it. Existing databases and restores aren't affected, because the check is only in the DDL.

## Testing

11 cases, each in its own database on the build's own isql, so a crash shows as the exit code ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/index-expression-self-read)). They cover:
- the table read through `min`, `count`, a correlated subquery, a nested subquery, `EXISTS`, a `UNION`, and a unique index
- controls: another table, plain expressions, and a partial index

On master 7 fail, 6 of them by crashing the engine on the insert; with the change all 11 pass.

firebird-qa: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
