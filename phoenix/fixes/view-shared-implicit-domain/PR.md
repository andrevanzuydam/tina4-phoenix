# Pull request - posted 2026-12-07 as [#9418](https://github.com/FirebirdSQL/firebird/pull/9418)

**Title:** Fix #5140, #3440 and #6384 - an implicit domain erased while a view on a view still uses it
**From:** `andrevanzuydam/tina4-phoenix:fix/view-shared-implicit-domain` (`26c58918bc`) **into** `FirebirdSQL/firebird:master`

---

Fixes #5140, fixes #3440, fixes #6384.

A view on a view takes the base view's field source for its column, so when that source is an implicit domain RDB$n, both views share it. ALTER VIEW (an expression column becoming a plain one) and ALTER TABLE ... ALTER COLUMN ... TYPE <domain> erased RDB$n while the view on the view still used it, and the commit failed with "cannot delete DOMAIN RDB$n, there are 1 dependencies". With this change ALTER COLUMN TYPE moves everything on the column to the new domain first, and the old domain is dropped only once nothing uses it.

## Fix

- `CreateAlterViewNode::execute`: reads the view field's field source before the field changes and passes it to `DropRelationNode::deleteGlobalField` afterwards, on the field and on the expression path. A dependent view keeps the shared domain (it has the same type, since its column is a plain reference); once the dependent is altered or dropped too, the domain goes.
- `AlterRelationNode::modifyField`: the loop that moved only the views one level above the table is now `modifyViewFieldSource`, which follows views on views and also sets `RDB$FIELD_SOURCE_SCHEMA_NAME` (before, a domain in another schema left the view pointing at the table's schema). It runs only when the column's field source changes. This also changes TYPE domain -> domain and domain -> type: views on views used to keep the old source and overflowed on a wider value; now they follow.
- Case a1 (implicit domain -> domain): where `ERASE FLD` was, `MET_change_fields` now runs on the old RDB$n, as the erase did, so procedures, functions and triggers on the column are revalidated as before. After the views are moved, the rows still on RDB$n (a view over a procedure returning `TYPE OF COLUMN` of the column, parameters typed on a view column) move to the new domain, and `deleteGlobalField` removes RDB$n.
- `deleteGlobalField` is the rule DROP TABLE, DROP VIEW and DROP column already use: an implicit domain is erased only when nothing uses it and it has no validation, NOT NULL or default of its own (those only come from pre-SQL metadata). It also deletes the domain's dimension rows and privileges, which the bare `ERASE FLD` left.

## Testing

[Test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/view-shared-implicit-domain), isql and gbak, a fresh database per case, 29 cases: the three issues' scripts, CREATE OR ALTER and UNION shapes, two dependents, four levels of views, a view over a procedure, a three-level chain where ALTER COLUMN TYPE widens the column to BIGINT (9000000000 reads through the top view), the same for domain -> domain, a domain in another schema, unused domains removed after the dependent is altered or dropped, a procedure, a `TYPE OF COLUMN` procedure and a function called in the same attachment after the change, a view over a procedure returning `TYPE OF COLUMN`, and backup/restore. On master `427c899009` 27 fail; with the change all 29 pass. Unit tests pass.

firebird-qa: new tests `core_3060_test.py`, `core_4844_test.py` and `core_6135_test.py` (6.0) fail on master and pass with this change. Full suite, master and this change built from the same base: 80 and 81 failures, the same tests apart from `gh_8219`, a timing ratio that fails on master too when run alone.

## Not covered
- A column in another table declared on an implicit domain by its `RDB$n` name (contrived) now follows the domain's new type; master fails that commit instead.
- Packaged routines are covered by the same repoint, but the tests only exercise standalone procedures and functions.
- A procedure reading a view over the column, called in the attachment that ran ALTER COLUMN TYPE, still fails with "Statement format outdated"; so does a procedure over the column itself after TYPE domain -> domain or domain -> type. Master does the same, and a new attachment works. Changing `RDB$FIELD_SOURCE` of a column doesn't revalidate its dependents; that needs its own issue.
- After TYPE domain -> domain, a view over a procedure returning `TYPE OF COLUMN` of the column keeps the old domain, as on master.
- RECREATE VIEW of a view another view uses still fails with "cannot delete TABLE": that's drop and create, unchanged and expected.
- Databases that already carry an orphan RDB$n from earlier workarounds keep it.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
