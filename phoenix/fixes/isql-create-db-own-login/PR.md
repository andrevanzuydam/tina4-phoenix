# Pull request draft - not posted

**Title:** Fix #8385 - ISQL: presence of credentials ('-user SYSDBA -pas masterkey') causes "Different logins in connect and attach packets - client library error" if new DB is created by privileged user
**From:** `andrevanzuydam/tina4-phoenix:fix/isql-create-db-own-login` (`cdbf38e1a0`) **into** `FirebirdSQL/firebird:master`

---

Fixes #8385.

`create_db` puts isql's command-line USER, PASSWORD and ROLE into the CREATE DATABASE text before the statement's own clauses, so `create database '...' user tmp_boss password '123'` run by an isql started with `-user SYSDBA` carries two logins and the client refuses it. The change scans the statement's own words and adds the command-line clauses only where the statement doesn't give them (its own USER also drops the command-line PASSWORD and ROLE).

## Testing

3 checks ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/isql-create-db-own-login)) through the server, reading CURRENT_USER in the new database: the statement's TMP_BOSS wins over a command-line SYSDBA; with no USER in the statement the command-line SYSDBA is used; with no command line the statement's user. On master the first fails; with the change all 3 pass.

firebird-qa: of the 62 tests with CREATE DATABASE, 59 run; they fail the same tests on master and with this change. Full suite: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
