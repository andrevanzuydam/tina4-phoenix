# isql stops a script at a COMMIT after DROP DATABASE (#5550)

**Upstream check (2026-12-06).** No upstream PR covers it and #5550 (2016) has no comments. `upstream/master` is `36fcb9c344`; this branch is cut from it.

**Problem.** With SET BAIL ON, a COMMIT (or ROLLBACK) after DROP DATABASE ends the script with exit code 1, so a CREATE DATABASE after it never runs. In quiet mode (`-q`, as scripts and firebird-qa run isql) it stops without a word.

**Cause (read in source).** With no database attached every SQL statement gets the NO_DB message - suppressed by `-q` - and under BAIL returns FAIL. COMMIT and ROLLBACK are SQL statements there like any other, though without a database they have nothing to end.

**Fix.** In that branch a plain COMMIT or ROLLBACK (optionally WORK and/or RETAIN, comments allowed) is skipped. Any other statement still stops a BAIL script, and the NO_DB message is now printed under BAIL even with `-q`, so a script never stops without saying why.

**Proof.** [test.py](isql-commit-without-db/test.py), `isql -q` with SET BAIL ON:
- COMMIT, COMMIT WORK, ROLLBACK, ROLLBACK WORK, COMMIT RETAIN, both, and a commented COMMIT after DROP DATABASE: the second database runs, exit 0
- still stopped, now with "Use CONNECT or CREATE DATABASE to specify a database": a SELECT, ROLLBACK TO SAVEPOINT, `commit everything`
- red 0/10 on upstream `36fcb9c344`, [green 10/10](isql-commit-without-db/green-2026-12-06.md)
- firebird-qa: the 415 tests with DROP DATABASE or SET BAIL fail the same tests as master, apart from core_5488_session_idle (a trace line's timing) and gh_6875 (a performance threshold, 1,010 ms against 559 ms) - both pass when rerun alone

**Branch.** `fix/isql-commit-without-db` (`9ffcc998bc`), PR text in [PR.md](isql-commit-without-db/PR.md), not posted.
