# Pull request draft - not posted

**Title:** Fix #2856 - System domains blocking dropping of objects
**From:** `andrevanzuydam/tina4-phoenix:fix/drop-shared-implicit-domain` (`113c55911f`) **into** `FirebirdSQL/firebird:master`

---

Fixes #2856.

A procedure or function parameter can be declared `TYPE OF RDB$n`, or plain `RDB$n`, naming the generated domain of a table column. Dropping or altering the routine then fails:

```
unsuccessful metadata update
-cannot delete
-DOMAIN "PUBLIC"."RDB$1"
-there are 1 dependencies
```

The routine can never be dropped. `DropProcedureNode::dropParameters` and `DropFunctionNode::dropArguments` erase every generated domain a parameter points at, on the assumption that it's the parameter's own, and erasing the column's domain is refused. A function gets "domain RDB$1 is not defined" instead.

With this change a parameter's generated domain is erased only when no column, other procedure parameter or other function argument uses it. That's the rule `DropRelationNode::deleteGlobalField` already uses for columns, written the same way. A routine's own generated domains still go with it, and routines already stuck in a database can now be dropped.

## Testing

14 cases, one database each, on the build's own isql ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/drop-shared-implicit-domain)):
- input and output parameters, function arguments and return types, `ALTER PROCEDURE`, packages, two procedures sharing one domain, and recreating after a drop
- controls: a routine's own generated domains, PSQL variables and user domains

Each case checks that the routine is gone, which generated domains are left, and that the table still works. On master 9 fail; with the change all 14 pass.

firebird-qa: the full suite fails the same 82 tests as master, nothing new and nothing gone. The fork's CI: 22 of 23 green, the Android job stopped on Maven Central's "429 Too Many Requests" before it built anything.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
