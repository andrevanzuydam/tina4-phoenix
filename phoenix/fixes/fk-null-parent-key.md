# A NULL in a unique key blocks changes to the parent row (#5248)

**Upstream check (2026-12-05).** No upstream PR or other issue covers it; #5248 (2015) has comments from the reporter and one user working around it with triggers. `upstream/master` is `36fcb9c344`; this branch is cut from it, and the error is there too.

**Problem.** A table with a unique key on (A, B) holds a row with B NULL; a child table's foreign key row has the same values, (1, NULL). Updating the parent's key or deleting the parent fails with "Foreign key references are present for the record", with NO ACTION, CASCADE and SET NULL alike. ([red](fk-null-parent-key/red-2026-12-05.md): 5 of 16.)

**Cause (read in source, then measured).**
- On the child side Firebird already follows the SQL default (MATCH SIMPLE): a foreign key with a NULL in it isn't checked against the parent. `insert_key` skips the check when `key_nulls != 0`, and so does building the index. Measured: a child (5, NULL) goes in with no parent at all.
- On the parent side, `IDX_erase` and `IDX_modify_check_constraints` call `check_foreign_key`, then `check_partner_index` looks up the parent's old key (1, NULL) in the child's index and finds the child row with the same key. So the parent side counts a row the child side says references nothing.
- The cascade triggers match on `=`, so they never touch the child with a NULL, and the reference check fails after them.

**Fix.** In `check_partner_index`, a primary or unique key with a NULL segment returns OK straight away. A foreign key with a NULL in it is never checked, and one without can't be equal to a key with a NULL, so nothing can reference it.

**Proof.** [test.py](fk-null-parent-key/test.py), a fresh database per case through isql:
- the issue's case (the parent's update goes through, the child keeps (1, NULL)), NO ACTION update and delete, CASCADE delete, SET NULL update, the child's NULL in the other column
- controls: full keys are still refused with NO ACTION and still cascade and set NULL, a single-column primary key reference, a child with a NULL and no parent goes in, a full child with no parent is refused, a second parent with a NULL
- red 11/16 on upstream `36fcb9c344`, [green 16/16](fk-null-parent-key/green-2026-12-05.md)

**Compared (measured).** PostgreSQL 19 on the same script: the update and the delete of the parent with a NULL go through, the child with a NULL is left alone, and a full key cascades. The fix gives the same results.

**Not covered.** The reporter expected the child (1, NULL) to cascade to (1, 1). Under MATCH SIMPLE a row with a NULL doesn't reference anything, and Firebird's child side already treats it that way, so the fix stops the false error rather than cascading. MATCH FULL or PARTIAL, where that could differ, aren't in Firebird.

**Parked for firebird-devel (measured).** The firebird-qa tests with foreign keys (233) fail two more with this change: `functional/fkey/cascade/test_master_uk_delete_if_no_cascade` and `test_master_uk_update_if_no_cascade`. They were written in June 2025 after #8598, "discussed with Vlad", and state the current rule on purpose: a parent row with a unique key may go only if no child has the same values *or all its key fields are NULL*. So a partly NULL key, such as (1000, NULL, NULL), is meant to stay protected. That's a decision, not an oversight, so changing it is a firebird-devel question: should the parent side follow the child side (MATCH SIMPLE, as PostgreSQL does), or should the child side refuse a partly NULL key with no parent? The branch and test stay as the evidence for that mail.

**Branch.** `fix/fk-null-parent-key` (`f2cfb92b93`), PR text in [PR.md](fk-null-parent-key/PR.md), not posted and not to be until firebird-devel agrees.
