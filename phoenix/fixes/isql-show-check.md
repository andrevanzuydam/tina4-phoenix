# isql SHOW CHECK needs a table name, and only a table name (#5471)

**Upstream check (2026-12-06).** No upstream PR covers it and #5471 (2016) has no comments. `upstream/master` is `36fcb9c344`; this branch is cut from it.

**Problem.** `help show` lists `SHOW <object> [<name>]` with CHECK amongst the objects, but `show check` gives "Command error: show check", and `show check test_chk` (a constraint's name) says "There is no table TEST_CHK in this database". Only `show check <table>` works.

**Cause (read in source).** `show_check` returns `ps_ERR` when there's no name and filters its query by relation name only.

**Fix.** `show_check` with no name lists every table's check constraints as `CONSTRAINT <name> ON <table>:` and their source; with a name it lists that table's, as before, and if there are none it looks the name up as a check constraint. With no name and no check constraints at all, a new isql message 217 says "There are no check constraints in this database".

**Proof.** [test.py](isql-show-check/test.py), a fresh database per case:
- the issue's `show check test_chk` shows the constraint; `show check` lists both tables' checks; an empty database gets the new message
- as before: a table name, a table without checks, an unknown name, a schema-qualified table
- red 4/7 on upstream `36fcb9c344`, [green 7/7](isql-show-check/green-2026-12-06.md)
- firebird-qa: the 49 tests with SHOW CHECK, SHOW TABLE or SHOW VIEW all pass

**Branch.** `fix/isql-show-check` (`23b120497d`), PR text in [PR.md](isql-show-check/PR.md), not posted.
