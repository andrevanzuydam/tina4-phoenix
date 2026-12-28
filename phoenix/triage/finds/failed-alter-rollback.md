# A failed ALTER FUNCTION loses an earlier ALTER of it in the same transaction (found 2026-12-27)

Found in review of the DROP PACKAGE BODY fix. Measured on master `1e3faa8d16`, embedded, autoddl off,
`failed-alter-rollback/t1-failed-alter.sql` and `t2-…`:

- `ALTER FUNCTION f` (returns 20), then an `ALTER FUNCTION f` that fails (unknown column), COMMIT:
  the same attachment runs 18 after the COMMIT, while RDB$FUNCTIONS holds 20 and a new attachment
  runs 20. With or without a call in between.
- 5.0.4: 18 inside the transaction (its cache isn't transactional), 20 after the COMMIT.

Cause (read in source): `CreateAlterFunctionNode::execute` catches the failure and calls
`permanent->rollback()`, which is `ListEntry::rollback` over every uncommitted entry of the
transaction, the first ALTER's included. At COMMIT the first ALTER's DFW commits the top entry,
the old committed one, so nothing new is published.

Same root breaks any statement-level undo of cache versions (v3/v4 of the DROP PACKAGE BODY fix).
Fix direction: a rollback that removes only the entries the failing statement added. Next after the
current PRs; probably also a question for the metacache's author.

## 2026-12-28: traced and fixed

- **Measured:** the same for procedures (t3) and packaged functions (t6); in SuperServer every attachment keeps the old body after the COMMIT (t8). A regression since `cbc687dbe7` (`5a65d481da` gives 20).
- The table form (t4: ADD COLUMN, failed ALTER TABLE) is #9517: C2 unknown in a new attachment and "Format 2 missing"; #9518 fixes it.
- Fixed on `fix/failed-ddl-keeps-earlier-version` (builds on #9534): the statement gets its own cache version and undoes only that. Drafts in `fixes/failed-ddl-keeps-earlier-version/`.
