# Pull request draft - not posted

**Title:** Fix #5248 - FOREIGN KEY CASCADE ON UPDATE CONTAINING SOME NULL FIELDS AND SOME NON-NULL FIELDS NOT CASCADING
**From:** `andrevanzuydam/tina4-phoenix:fix/fk-null-parent-key` (`f2cfb92b93`) **into** `FirebirdSQL/firebird:master`

---

Fixes #5248.

A parent row whose unique key has a NULL in it, such as (1, NULL), can't be updated or deleted while a child row has the same values: "Foreign key references are present for the record", with NO ACTION, CASCADE and SET NULL alike.

The child side already treats a foreign key with a NULL as referencing nothing: `insert_key` skips the check when `key_nulls != 0`, and a child (5, NULL) goes in with no parent. The parent side doesn't: `check_partner_index` looks up the old key (1, NULL) in the child's index and finds the child row. The cascade triggers match with `=`, so they never touch that row, and the check fails after them.

The change: in `check_partner_index`, a primary or unique key with a NULL segment returns OK. A foreign key with a NULL is never checked, and one without can't be equal to it, so nothing references that key. The reporter expected the child to cascade to (1, 1); with the child side's current rule it references nothing, so it's left alone. PostgreSQL does the same on this script.

## Testing

16 cases through isql, a fresh database each ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/fk-null-parent-key)):
- the issue's case, NO ACTION update and delete, CASCADE delete, SET NULL update, the NULL in the other column
- controls: full keys still refused, cascaded and set to NULL; a single-column primary key reference; child inserts with and without a NULL and no parent

On master 5 fail; with the change all 16 pass.

firebird-qa: SUBSET_RESULT. Full suite: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
