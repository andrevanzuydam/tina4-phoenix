# SHOW TABLE and isql -x drop a foreign key's own index (#5099)

**Upstream check (2026-12-05).** No upstream PR mentions #5099 or a foreign key's index in isql. The issue has no comments. `upstream/master` is `36fcb9c344`; this branch is cut from it.

**Problem.** `... FOREIGN KEY (a) REFERENCES p USING DESCENDING INDEX c_a_desc` is shown by SHOW TABLE as a plain foreign key, and `isql -x` writes it without the USING clause. A database rebuilt from the script gets a different index: named after the constraint (or `RDB$FOREIGNn`), and ascending. Measured on master, the test's rebuild loses four index names and both descending indexes ([red](isql-fk-index/red-2026-12-05.md)). Primary and unique keys already get their USING clause; only foreign keys miss out.

**Fix.** The same rule isql already uses for primary keys, applied to foreign keys, in both places:
- `fb_utils::implicit_fk()` and `IMPLICIT_FK_PREFIX` (`RDB$FOREIGN`), next to `implicit_pk()`.
- An index is explicit when its name isn't `RDB$FOREIGNn` and isn't the constraint's own name (what the engine picks for a named constraint).
- `isql -x` (`list_foreign`) adds `USING [DESCENDING] INDEX <name>` after the referential actions, where the grammar has it.
- SHOW TABLE adds `uses explicit ascending|descending index <name>`, word for word as it does for primary keys.

**Proof.** [test.py](isql-fk-index/test.py): seven foreign keys - descending, ascending, with ON UPDATE/ON DELETE, unnamed constraint with a named index, and as controls a named constraint, an unnamed one, and an index named the same as its constraint. Each is checked in SHOW TABLE and in `-x`, then the `-x` script is run into a new database and its indexes compared with the original's. Red 3/8 on master, [green 8/8](isql-fk-index/green-2026-12-05.md).

**Branch.** `fix/isql-fk-index` (`7bb2c81f12`), PR text in [PR.md](isql-fk-index/PR.md), not posted.
