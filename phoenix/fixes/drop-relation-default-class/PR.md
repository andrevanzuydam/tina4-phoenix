# Pull request draft - not posted

**Title:** Fix #6868 - Orphan records remain in RDB$SECURITY_CLASSES and RDB$USER_PRIVILEGES after CREATE/DROP TABLE/VIEW
**From:** `andrevanzuydam/tina4-phoenix:fix/drop-relation-default-class` (`110de2c617`) **into** `FirebirdSQL/firebird:master`

---

Fixes #6868. Also fixes #8002 (the same residue, reported for regular and external tables; its RDB$USER_PRIVILEGES half doesn't reproduce on master either).

`DropRelationNode::execute` deletes the relation's RDB$SECURITY_CLASS but not its RDB$DEFAULT_CLASS, the `SQL$DEFAULTn` class created for its columns, so each CREATE/DROP of a table or view leaves one row in RDB$SECURITY_CLASSES. The change deletes the default class too when it's a `SQL$DEFAULT` class (they're numbered per relation). On master RDB$USER_PRIVILEGES comes back to its starting count, so I didn't find anything to change there.

## Testing

5 checks ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/drop-relation-default-class)): no classes left after dropping a table and a view, a table with grants, a recreated table and a GTT; another table keeps its grants and default class. On master 4 fail; with the change all 5 pass.

firebird-qa: of the 719 tests touching security classes, privileges, DROP or RECREATE, 695 run (core_2668 left out: it stalled once in the long list and passes alone on master and with this change); they fail the same 29 tests on master and with this change. Full suite: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
