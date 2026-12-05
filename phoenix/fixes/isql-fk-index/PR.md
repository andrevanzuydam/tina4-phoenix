# Pull request draft - not posted

**Title:** Fix #5099 - SHOW TABLE and ISQL -X loose info about explicitly assigned index for FK
**From:** `andrevanzuydam/tina4-phoenix:fix/isql-fk-index` (`7bb2c81f12`) **into** `FirebirdSQL/firebird:master`

---

Fixes #5099.

A foreign key created with `USING [DESCENDING] INDEX <name>` loses that clause in `isql -x`, so a database rebuilt from the script gets a differently named, ascending index. SHOW TABLE doesn't mention the index either. Primary and unique keys already get both; this does the same for foreign keys:
- `fb_utils::implicit_fk()` / `IMPLICIT_FK_PREFIX` (`RDB$FOREIGN`), alongside `implicit_pk()`
- `isql -x` writes `USING [DESCENDING] INDEX <name>` after the referential actions when the index is descending or has a name other than `RDB$FOREIGNn` or the constraint's own
- SHOW TABLE adds `uses explicit ascending|descending index <name>`, as it does for primary keys

## Testing

Seven foreign keys - descending, ascending, with referential actions, an unnamed constraint with a named index, and as controls a named constraint, an unnamed one and an index named like its constraint ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/isql-fk-index)). Each is checked in SHOW TABLE and `-x`, and the `-x` script is run into a new database whose indexes must match the original's. On master 5 of the 8 checks fail; with the change all pass.

firebird-qa: the 70 tests with foreign keys and SHOW, extract or USING INDEX fail the same 4 tests on master and with this change. Full suite: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
