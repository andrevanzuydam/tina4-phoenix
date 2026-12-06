# isql's CREATE DATABASE with its own USER fails when isql got -user (#8385)

**Upstream check (2026-12-06).** No upstream PR; reported as a regression since 6.0.0.570. `upstream/master` is `36fcb9c344`; this branch is cut from it.

**Problem.** `isql base.fdb -i s.sql -user SYSDBA -pas masterkey` with `create database '...' user tmp_boss password '123'` in the script fails: "Your user name and password are not defined ... Different logins in connect and attach packets - client library error". Measured through SuperServer.

**Cause (read in source).** `create_db` in isql.epp builds the statement as `create database <file>` + its command-line `USER`, `PASSWORD`, `ROLE` + the statement's own words, so the statement carries two USER clauses.

**Fix.** `create_db` looks for USER, PASSWORD and ROLE among the statement's own words and adds the command-line ones only where the statement has none (a statement USER also drops the command-line PASSWORD and ROLE).

**Proof.** [test.py](isql-create-db-own-login/test.py), starts its engine's server, reads CURRENT_USER in the new database:
- command line SYSDBA, statement `user tmp_boss password '123'`: TMP_BOSS
- unchanged: command line SYSDBA and no USER in the statement: SYSDBA; no command line: TMP_BOSS
- [red 2/3](isql-create-db-own-login/red-2026-12-06.md) on upstream `36fcb9c344`, [green 3/3](isql-create-db-own-login/green-2026-12-06.md)
- firebird-qa: CREATE DATABASE subset, see PRS.md

**Branch.** `fix/isql-create-db-own-login` (`cdbf38e1a0`), PR text in [PR.md](isql-create-db-own-login/PR.md), not posted.
