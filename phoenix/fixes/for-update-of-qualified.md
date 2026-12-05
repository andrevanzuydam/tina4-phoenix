# FOR UPDATE OF doesn't take qualified columns (#4070)

**Upstream check (2026-12-05).** Before writing it: no upstream PR mentions #4070, `upstream/master` was still `9ee1900666`, and nothing had touched `parse.y` since.

**Problem.** `select r.x from t r ... for update of r.x` fails with "Token unknown" at the `.`. The grammar's `for_update_list` takes `column_list`, which is bare names only. Measured on master `9ee1900666` ([red](for-update-of-qualified/red-2026-12-05.md)).

**Fix.** `for_update_list` takes a new `for_update_column_list` built on `column_name`, the rule a select list uses, which allows `col`, `alias.col` and `table.col`. The list stays parsed-and-ignored, as the existing comment says. btyacc's conflict counts are unchanged, 167 and 10 (`parse-conflicts.txt` doesn't change).

**Proof.** [test.py](for-update-of-qualified/test.py): 11 statements covering alias, table name, quoted alias, mixed lists and `WITH LOCK`, plus controls. 6 red on master, [green 11/11](for-update-of-qualified/green-2026-12-05.md). The firebird-qa tests that use FOR UPDATE match master.

**Branch.** `fix/for-update-of-qualified` (`9f76816e36`), PR text in [PR.md](for-update-of-qualified/PR.md), not posted.
