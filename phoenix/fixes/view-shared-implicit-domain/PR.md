# Pull request draft - not posted

**Title:** Fix #5140, #3440 and #6384 - an implicit domain erased while a view on a view still uses it
**From:** `andrevanzuydam/tina4-phoenix:fix/view-shared-implicit-domain` (`8a489ad54c`) **into** `FirebirdSQL/firebird:master`

---

Fixes #5140, fixes #3440, fixes #6384.

A view on a view takes the base view's field source for its column, so when that source is an implicit domain RDB$n, both views share it. ALTER VIEW (an expression column becoming a plain one) and ALTER TABLE ... ALTER COLUMN ... TYPE <domain> erased RDB$n while the view on the view still used it, and the commit failed with "cannot delete DOMAIN RDB$n, there are 1 dependencies". With this change the old domain goes through `DropRelationNode::deleteGlobalField`, which erases an implicit domain only when nothing uses it, and ALTER COLUMN TYPE moves the views at every depth to the new domain first.

## Fix

- `CreateAlterViewNode::execute`: reads the view field's field source before the field changes and passes it to `deleteGlobalField` afterwards, on the field and on the expression path. A dependent view keeps the shared domain (it has the same type, since its column is a plain reference); once the dependent is altered or dropped too, the domain goes.
- `AlterRelationNode::modifyField`: the loop that moved only the views one level above the table to the new field source is now `modifyViewFieldSource`, which follows views on views and also sets `RDB$FIELD_SOURCE_SCHEMA_NAME` (before, a domain in another schema left the view pointing at the table's schema). Case a1's `ERASE FLD` becomes `deleteGlobalField` after that move.

## Testing

[Test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/view-shared-implicit-domain), isql and gbak, a fresh database per case, 21 cases: the three issues' scripts, CREATE OR ALTER and UNION shapes, two dependents, four levels of views, a view over a procedure, a three-level chain where ALTER COLUMN TYPE widens the column to BIGINT (9000000000 reads through the top view), a domain in another schema, unused domains removed after the dependent is altered or dropped, and backup/restore. On master `427c899009` 19 fail; with the change all 21 pass. Unit tests pass.

firebird-qa: new tests `core_3060_test.py`, `core_4844_test.py` and `core_6135_test.py` fail on master and pass with this change. Full suite, master and this change built from the same base: 81 failures each, the same tests apart from one timing ratio (`core_4880`) that fails on master too when run alone.

## Not covered

- RECREATE VIEW of a view another view uses still fails with "cannot delete TABLE": that's drop and create, unchanged and expected.
- Databases that already carry an orphan RDB$n from earlier workarounds keep it.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
