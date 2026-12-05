# Pull request draft - not posted

**Title:** Fix #5262 - Unneccessary index recreation occur when doing DDL "Alter table <T> alter <F> set | drop default" and <F> is indexed field
**From:** `andrevanzuydam/tina4-phoenix:fix/default-no-index-rebuild` (`f0b56cb93a`) **into** `FirebirdSQL/firebird:master`

---

Fixes #5262.

`ALTER TABLE ... ALTER c SET DEFAULT` or `DROP DEFAULT`, and the identity options `RESTART WITH` and `SET INCREMENT BY`, rebuild every index on the column. On 100,000 rows that's about 105,000 page fetches per statement, where a column without an index costs 850.

`AlterRelationNode::modifyField` ends with `AlterDomainNode::modifyLocalFieldIndex` whatever the clause was, and that queues each index on the column for a drop and rebuild. The change calls it only for the type branch, not for a default, a dropped default, a dropped identity or identity options, which don't change stored values. `AlterDomainNode` already calls it only on a type change.

## Testing

50,000 rows, seven indices on the table, page fetches from MON$IO_STATS around each statement and its commit ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/default-no-index-rebuild)):
- SET DEFAULT, DROP DEFAULT, identity RESTART and SET INCREMENT: from 66,000-171,000 fetches to about 9,400
- a column type change and a domain type change still rebuild; ALTER DOMAIN SET DEFAULT is unchanged
- every index still answers, the default is used on insert, the unique index still refuses a duplicate

On master 7 of the cases rebuild; with the change all 17 checks pass.

firebird-qa: the 204 tests with defaults, identity options or ALTER DOMAIN fail the same tests on master and with this change. Full suite: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
