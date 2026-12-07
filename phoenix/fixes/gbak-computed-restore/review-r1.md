# Review r1 - gbak-computed-restore (#3540, CORE-3165)

Branch `origin/fix/gbak-computed-restore`, net diff against `upstream/master`: `src/burp/restore.epp` only, +52. Test: firebird-qa `tests/bugs/core_3165_test.py` on `fix/core-3165-test` (tip `10dd35209c`). Read in source; nothing built or run by the reviewer.

## What the change does

In the two-phase restore of `RDB$FIELDS` (CORE-374), `get_global_field` now stores a 3-byte computed BLR `{blr_version5, blr_null, blr_eoc}` in `RDB$COMPUTED_BLR` (default transaction, same as the STORE), while the real BLR still goes into a blob in `global_trans` and is put in place by `update_global_field`. The field is computed from the first `makeVersion`, so it never counts in the record length. All three ODS branches get it; the `else` (no `global_trans`) branch is untouched and stores the real BLR, as before.

## Focus 1 - is `blr_null` the right placeholder?

Yes, and the argument for it is in the engine, not only "smallest thing that parses":

- The field's type never comes from the computed BLR. `RelationNode::makeVersion` (src/dsql/DdlNodes.epp ~8843) builds the descriptor from `RDB$FIELDS.RDB$FIELD_TYPE/LENGTH/SCALE/...`, and `FieldNode::pass1` (src/dsql/ExprNodes.cpp ~6964, CORE-5097) always wraps a computed field's expression in an artificial `CastNode` to that descriptor. A typed `blr_cast <dtype> blr_null` would only duplicate what the engine already does, and would need per-type BLR (charset, collation, scale, blob subtype) built in gbak - more code, more ways to get it wrong, no gain.
- Deferring the record format is not available: data is loaded (`get_relation_data`) before `update_global_field`, so a format must exist; and deferring the real BLR is the whole point of CORE-374.
- The only thing a reviewer could ask is "why not let the engine skip the length check under gbak" - that would put restored tables with a physical-then-computed column history into format 1 with fake physical columns, i.e. worse than this. The placeholder is the change dyemanov's comment on the issue implies ("restore computed fields as regular ones ... the record length check fires for the first table format").

Put the CORE-5097 cast argument in the PR text; it pre-empts the "typed cast" question.

## Focus 2 - the vio.cpp `rel_fields` MODIFY path, now non-null to non-null

src/jrd/vio.cpp 3615-3656 (upstream/master):

- `MET_change_fields` is called for both old and new name: same as before (it does not look at the computed BLR). It makes a new relation version and posts `dfw_commit_relation`; `makeVersion` then rewrites `RDB$RUNTIME` from `RDB$FIELDS`, so the `RSR_computed_blr` copy of the placeholder in the runtime summary is replaced by the real BLR. This matters: `MET_scan_relation` (met.epp ~3501) reads computed BLR from `RDB$RUNTIME`, not from `RDB$FIELDS`. The test's `C_VAL abc!` and `C_LEN 0` prove the runtime was regenerated (the placeholder would give NULL in both).
- `removeDependsFrom`: before, `rc1 != rc2` (NULL -> value) fired it; now `rc1 && MOV_compare(...)` fires it whenever the blobs differ, i.e. always except a real `computed by (null)`, which has no dependencies to remove. Same effect on every real case.
- `dfw_modify_field`: posted as before. Phase 1 only re-collects validation dependencies (unchanged), rename check doesn't apply (same name), phase 5 `check_computed_dependencies` runs on the real BLR as before. `dfw_arg_field_not_null` is unaffected (NULL flag not touched).
- Format: `makeVersion` always increments and calls `makeFormat`; because the physical layout no longer changes in phase two, the restored table ends with one format instead of two (author measured). Data is loaded in a format without the computed columns, instead of with NULL physical columns that phase two then drops - strictly better. No firebird-qa test pins `RDB$FORMAT`/`RDB$FORMATS` after a restore (grepped).
- `gbak_put_search_system_schema_flag` (vio.cpp 3389/4390, pre-schema backups): rewrites both the placeholder on STORE and the real BLR on MODIFY; the placeholder starts with `blr_version5` so the `fb_assert` there holds in a debug build.

Pre-existing, not changed by this fix (relevant to the separate find `phoenix/triage/finds/restore-computed-dependencies.md`): the comment above `removeDependsFrom` says a computed field's implicit domain is used by one relation only, but a view column over a table's computed column has `RDB$FIELD_SOURCE` = the same `RDB$n`, so `MET_change_fields` can return the view as "the last relation affected". Worth reading when that find gets its needs check.

## Focus 3 - every way a backup carries computed fields; can the placeholder survive?

- **Relation-local computed fields**: always an implicit `RDB$n` row in `RDB$FIELDS`, always through `get_global_field`. `CREATE DOMAIN` can't be computed. Covered.
- **View expression columns**: computed `RDB$n` rows, get the placeholder; `makeVersion` never marks view fields `TFB_computed` (`null_view` check), and before this fix their phase-one runtime had an empty `RSR_base_field` instead - the placeholder is cleaner. View columns over a table's computed column have `RDB$VIEW_CONTEXT` set and take the `RSR_view_context/RSR_base_field` branch; unaffected.
- **Data load**: `get_data` skips `FLD_computed`, set from `att_field_computed_flag`, which every backup format writes (present since the 2001 import). So no old backup sends a value for a computed column; an assignment would now raise `isc_read_only_field`, but none is generated.
- **Indexes / triggers / procedures**: indices and triggers go in `global_trans` and are activated/compiled at its commit, after the MODIFY in the same transaction; expression index on a computed field measured green by the author.
- **Older backups** (3.0.14, 5.0.4) restored by the fix: measured green. **`-se`**: same code in the server; measured. **Parallel restore**: workers only write data. **`-o`**: per-relation commits; `update_global_field` still runs at the end. **`-n`**: only touches validation BLR. **`-m`**: same metadata path. Old ODS < 10 targets: `blr_version4`, read not run (mirrors `store_blr_gen_id`).
- **Survival**: only if `update_global_field` doesn't run or its `FOR` finds no row. (a) A restore that dies between the phase-one commit and `update_global_field` leaves committed placeholders - but it also leaves validation constraints missing, and the database not brought on-line (`flag_on_line`); before the fix the same failure left computed fields as plain physical columns with no BLR, equally wrong. (b) A name/schema mismatch in `update_global_field` would leave the placeholder silently - but that would already lose every CHECK domain constraint, and `core_3165`/`mix.sql` show it matches for pre-6 and 6.0 backups. Not a regression on either path.

## Findings

1. **should-fix** - firebird-qa `tests/bugs/core_3165_test.py`: `@pytest.mark.version('>=3.0')`. The fix exists only on 6.0 (master); 3.0/4.0/5.0 snapshot runs of the suite will go red (the author measured 3.0.14 and 5.0.4 failing). firebird-qa marks the first fixed version. Change to `'>=6.0'` (or to the backport versions if a core developer backports it), and say so in NOTES.
2. **nit** - same test, NOTES: "Confirmed bug on ... (also 5.0.4, 4.0.7 and 3.0.14)". WORK.md measures 3.0.14 and 5.0.4 only; 4.0.7 isn't measured. Drop 4.0.7 or measure it.
3. **nit** - src/burp/restore.epp 2482: the definition of `store_computed_placeholder` sits between `get_blr_blob` and `get_character_set`; the declaration is (correctly) next to `store_blr_gen_id`. Put the definition next to `store_blr_gen_id` too, so the file's rough alphabetical order holds and it's found where it's declared. Optional.
4. **nit** - PR text: state the side effect (restored tables with computed fields get one format instead of two, data loaded in the final layout) and the CORE-5097 cast as the reason the placeholder needs no type. Both pre-empt reviewer questions.

Duplicates/upstream: `gh pr list` for `3540`, `CORE-3165`, `get_global_field`, `update_global_field` - nothing. Issue still open; dyemanov's comment confirms the regression from CORE-374 and the cause this fixes.

Test: red on master (measured by author: `new record size of 1120140 bytes is too big`), green on the fix; `C_VAL`/`C_LEN` prove the placeholder was replaced in the runtime summary, not just in `RDB$FIELDS`. A firebird-qa test is needed and present.

Lifetimes: one `BlobWrapper` per call, created/closed on every path (`BURP_error_redirect` throws). No attachment or transaction change. Placeholder blob is in `gds_trans`, the same transaction as the STORE that takes it.

VERDICT: merge after fixes
