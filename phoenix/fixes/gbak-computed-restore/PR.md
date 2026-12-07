# Pull request - posted 2026-12-07 as [FirebirdSQL/firebird#9415](https://github.com/FirebirdSQL/firebird/pull/9415)

**Title:** Fix #3540 - Incorrect record size when using computed fields
**From:** `andrevanzuydam/tina4-phoenix:fix/gbak-computed-restore` (`9f34dbd571`) **into** `FirebirdSQL/firebird:master`

---

Fixes #3540.

A table whose computed fields would push the record past the size limit can be backed up, but the backup can't be restored: gbak fails with "new record size of ... bytes is too big". In the first phase of a restore gbak stores each computed field with `RDB$COMPUTED_BLR` NULL and only puts the real BLR in at the end (`update_global_field`), so while the data goes in the computed fields count as stored columns - as dimitr described on the issue. This change stores a placeholder computed BLR (`blr_null`) in that first phase, so the field is computed from the start; `update_global_field` then replaces it as before.

## Fix

- `restore.epp`: a new `store_computed_placeholder()` writes `{blr_version5|4, blr_null, blr_eoc}` as the field's computed BLR; the three `att_field_computed_blr` branches of `get_global_field` call it.
- The placeholder needs no type: `FieldNode::pass1` already casts every computed expression to its field's type (CORE-5097), and `makeVersion` rewrites `RDB$RUNTIME` when the real BLR goes in, so it can't survive a completed restore.
- Side effect: a restored table with computed fields gets one record format instead of two, and its data is loaded in the final layout.

## Testing

On master `427c899009`, macOS arm64:

| | master | this branch |
|---|---|---|
| table with 35 `computed by (cast('' as varchar(32000)))` columns, backup + restore | "new record size of 1120082 bytes is too big" | restores; the row and every computed value come back, `isql -x` identical |
| the same backup made by 3.0.14 and 5.0.4, and through the service manager (`-se`) | fails the same way | restores |

firebird-qa: a new test `tests/bugs/core_3165_test.py` on [my firebird-qa fork](https://github.com/andrevanzuydam/firebird-qa/tree/fix/core-3165-test) fails on master and passes with this change; I can open it as a PR there. The 159 restore-related firebird-qa tests give the same results on master and this branch apart from it; the unit tests pass.

The reporter's own table (three `varchar(25000)` computed fields) restores on master already, because #7332 raised the record size limit to 1 MB; on 3.0.14, 4.0.7 and 5.0.4 its restore still fails with "new record size of 75014 bytes is too big".

Not covered: Linux and Windows (the change is platform-neutral; the fork's CI will build it), Classic, and a debug build. Separately, a restore loses computed fields' rows in `RDB$DEPENDENCIES` - that's unchanged by this and I'll report it on its own once I've checked it.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.
