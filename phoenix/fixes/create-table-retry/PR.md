# Pull request draft - not posted

**Title:** Fix #4067 - ERROR cannot create index RDB$PRIMARYxx
**From:** `andrevanzuydam/tina4-phoenix:fix/create-table-retry` (`531065b604`) **into** `FirebirdSQL/firebird:master`

---

Fixes #4067.

With AUTODDL off, a CREATE TABLE that fails (unknown domain, duplicate column, record too big) followed by a CREATE TABLE of the same name in the same transaction crashes the engine in `DPM_create_relation`: `getVersioned(tdbb, CacheFlag::NOCOMMIT)` returns null. A RECREATE TABLE there leaves no table.

Before its fields are stored, the failing CREATE TABLE has already tagged a version for the new relation id in the metadata cache (from storing privileges in `grant.epp` and field rows in `vio.cpp`). The catch block rolls the cache back only when `relation` is set, which comes later. The savepoint undoes the RDB$RELATIONS row, so the retry gets the same relation id, finds the entry already modified by this transaction, adds no version, and gets null.

The change: when the failure comes before `relation` is set, the catch looks up the new relation's id by name and rolls back that cache element, as it already does in the later case. An error in that lookup is ignored so the original error is the one raised.

## Testing

12 cases through isql, each in its own database, ending with the table being used ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/create-table-retry)):
- the issue's case, unknown domain, duplicate column, two failures in a row, another table in between
- RECREATE TABLE and a global temporary table after the failure
- controls: a failing foreign key, a different name, AUTODDL on, a rollback in between, a plain CREATE TABLE

On master 6 crash and RECREATE loses the table; with the change all 12 pass.

firebird-qa: the 123 tests that set AUTODDL OFF fail the same 8 tests on master and with this change. Full suite: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
