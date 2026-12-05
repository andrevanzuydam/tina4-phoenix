# isql's HELP SET and SET leave things out (#3386)

**Problem.** isql accepts, and its READMEs document, `SET EXEC_PATH_DISPLAY`, `SET LOCAL_TIMEOUT`, `SET SQLDA_DISPLAY` and `SET WARNINGS` (alias `WNG`), but `HELP SET` doesn't list them, and plain `SET` doesn't show the SQL dialect. Measured on master `9ee1900666` ([red](isql-help-set/red-2026-12-05.md)).

**Fix.**
- Four new isql messages (ISQL 217-220), added to `help_set_ids` in alphabetical place.
- `print_sets()` shows "SQL dialect:". Until a connection or `SET SQL DIALECT` sets it, that's `requested_SQL_dialect`, the same fallback isql uses when it creates a database.
- SQLDA_DISPLAY stays out of `SET`'s listing, because `README.isql_enhancements` says it's deliberately not accounted for there. The issue's other point, showing the character set when it's the default, is left alone: it needs a decision on what to print for "not set".

**firebird-qa.** `functional/basic/isql/test_00` and `test_autoterm_01` pin this output. Updated on our firebird-qa fork, `fix/isql-help-set` (`169e6483`), for 6.0 only; both pass.

**Proof.** [test.py](isql-help-set/test.py): 12 checks on `HELP SET` and `SET` output. 6 red on master, [green 12/12](isql-help-set/green-2026-12-05.md).

**Branch.** `fix/isql-help-set` (`87240167b2`), PR text in [PR.md](isql-help-set/PR.md), not posted.
