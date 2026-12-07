# Why gbak can't restore a table whose computed fields pass the record size limit (#3540, CORE-3165)

2026-12-07. Branch `fix/gbak-computed-restore` on andrevanzuydam/tina4-phoenix, tip `45c73f8664`, cut from upstream master `427c899009`. firebird-qa test on andrevanzuydam/firebird-qa `fix/core-3165-test`, tip `10dd35209c`. Nothing posted upstream.

When gbak restores a computed field, it will store the field's `RDB$FIELDS` row with `RDB$COMPUTED_BLR` NULL and keep the real BLR aside; `update_global_field` puts it in at the very end, because the expression may call a procedure or read a table that isn't restored yet (CORE-374). When the metadata is committed in between, the engine sees a plain column, counts it in the record length, and a table that could be created can't be restored. The fix stores a placeholder computed BLR (`blr_null`) in that first phase, so the field is computed from the start; `update_global_field` overwrites it as before. One file, 52 lines added, nothing removed.

## The diff

```diff
diff --git a/src/burp/restore.epp b/src/burp/restore.epp
index ef71e45680..91692f923d 100644
--- a/src/burp/restore.epp
+++ b/src/burp/restore.epp
@@ -184,6 +184,7 @@ USHORT	get_view_base_relation_count(BurpGlobals* tdgbl, const QualifiedMetaStrin
 void	store_blr_gen_id(BurpGlobals* tdgbl, const QualifiedMetaString& gen_name, SINT64 value, SINT64 initial_value,
 	const ISC_QUAD* gen_desc, const char* secclass, const char* ownername, fb_sysflag sysFlag,
 	SLONG increment);
+void	store_computed_placeholder(BurpGlobals* tdgbl, ISC_QUAD&);
 void	update_global_field(BurpGlobals* tdgbl);
 void	update_ownership(BurpGlobals* tdgbl);
 void	update_view_dbkey_lengths(BurpGlobals* tdgbl);
@@ -2478,6 +2479,42 @@ void get_blr_blob(BurpGlobals* tdgbl, ISC_QUAD& blob_id, bool glb_trans)
 		// msg 23 isc_close_blob failed
 }
 
+void store_computed_placeholder(BurpGlobals* tdgbl, ISC_QUAD& blob_id)
+{
+/**************************************
+ *
+ *	s t o r e _ c o m p u t e d _ p l a c e h o l d e r
+ *
+ **************************************
+ *
+ * Functional description
+ *	Store a computed BLR that returns NULL. It marks the field as
+ *	computed from the start, so it's left out of the record format
+ *	until update_global_field puts the real BLR in place (see #3540).
+ *
+ **************************************/
+	const UCHAR version = (tdgbl->runtimeODS >= DB_VERSION_DDL10) ? blr_version5 : blr_version4;
+	const UCHAR blr[] = {version, blr_null, blr_eoc};
+
+	FbLocalStatus status_vector;
+	BlobWrapper blob(&status_vector);
+	if (!blob.create(DB, gds_trans, blob_id))
+	{
+		BURP_error_redirect(&status_vector, 37);
+		// msg 37 isc_create_blob failed
+	}
+
+	if (!blob.putData(sizeof(blr), blr))
+	{
+		BURP_error_redirect(&status_vector, 38);
+		// msg 38 isc_put_segment failed
+	}
+
+	if (!blob.close())
+		BURP_error_redirect(&status_vector, 23);
+		// msg 23 isc_close_blob failed
+}
+
 bool get_character_set(BurpGlobals* tdgbl)
 {
 /**************************************
@@ -5806,6 +5843,11 @@ bool get_global_field(BurpGlobals* tdgbl)
 
 						get_blr_blob (tdgbl, gfield->gfld_computed_blr, true);
 						gfield->gfld_flags |= GFLD_computed_blr;
+
+						// The real BLR may reference metadata not restored yet, but the
+						// field must be computed now or it counts in the record length.
+						X.RDB$COMPUTED_BLR.NULL = FALSE;
+						store_computed_placeholder(tdgbl, X.RDB$COMPUTED_BLR);
 					}
 					else
 					{
@@ -6171,6 +6213,11 @@ bool get_global_field(BurpGlobals* tdgbl)
 
 						get_blr_blob (tdgbl, gfield->gfld_computed_blr, true);
 						gfield->gfld_flags |= GFLD_computed_blr;
+
+						// The real BLR may reference metadata not restored yet, but the
+						// field must be computed now or it counts in the record length.
+						X.RDB$COMPUTED_BLR.NULL = FALSE;
+						store_computed_placeholder(tdgbl, X.RDB$COMPUTED_BLR);
 					}
 					else
 					{
@@ -6520,6 +6567,11 @@ bool get_global_field(BurpGlobals* tdgbl)
 
 						get_blr_blob (tdgbl, gfield->gfld_computed_blr, true);
 						gfield->gfld_flags |= GFLD_computed_blr;
+
+						// The real BLR may reference metadata not restored yet, but the
+						// field must be computed now or it counts in the record length.
+						X.RDB$COMPUTED_BLR.NULL = FALSE;
+						store_computed_placeholder(tdgbl, X.RDB$COMPUTED_BLR);
 					}
 					else
 					{
```

## Red, then green

Scripts are in `scripts/` next to this file (copied from the needs check and extended). `run.sh <bin> <work> <script>` creates a database embedded, runs the script, backs it up, restores it and counts rows in the copy.

**Master** (`phoenix-slots/m`, 6.0.0.2550 at `427c899009`), measured:

```
$ bash run.sh /Users/mac/projects/phoenix-slots/m/gen/Release/firebird/bin $PWD/w big.sql   # 35 x computed varchar(32000)
ID 1, C35 0          (select on the source is fine)
backup exit 0
gbak: ERROR:unsuccessful metadata update
gbak: ERROR:    new record size of 1120082 bytes is too big
gbak: ERROR:    TABLE "PUBLIC"."TABLE1"
gbak:Exiting before completion due to errors
restore exit 1

$ bash run.sh .../m/.../bin $PWD/w rep.sql    # the reporter's 3 x varchar(25000)
backup exit 0
restore exit 0
RESTORED_ROWS 1      (green on 6.0 only because the limit went from 64 KB to 1 MB, #7332)
```

**Fix** (`phoenix-slots/s2`, same base plus `45c73f8664`), measured:

```
$ bash run.sh /Users/mac/projects/phoenix-slots/s2/gen/Release/firebird/bin $PWD/w big.sql
backup exit 0
restore exit 0
RESTORED_ROWS 1

$ bash run.sh .../s2/.../bin $PWD/w rep.sql
restore exit 0
RESTORED_ROWS 1
```

### Backups made by older versions

`scripts/old-backup.sh <tag>` runs inside `firebirdsql/firebird:<tag>`, builds `big.sql` + `mix.sql`, backs up with that version's gbak and restores with the same gbak. Then master's and the fix's gbak restore those backups:

| backup from | same-version restore | master gbak | fix gbak |
|---|---|---|---|
| 3.0.14.33856 | fails, `new record size of 1120082` | fails, same | **exit 0**, row and all computed values back |
| 5.0.4.1812 | fails, same | fails, same | **exit 0**, same |

### Through the service manager (`gbak -se`)

Both engines as servers through qa.sh (master on m-gate, port 3200; the fix on gbakc-gate, port 3202), `gbak -b -se localhost/<port>:service_mgr`, then `gbak -rep -se ...`, `big.sql` + `mix.sql`:

```
master: gbak: ERROR:    TABLE "PUBLIC"."TABLE1" ... restore exit 1
fix:    restore exit 0;  N 1  C35 0  C_CHAIN 5  C_PROC 2
```

### Every other kind of computed field

`scripts/mixrun.sh <bin> <work>` builds `mix.sql`: a computed field calling a PSQL function, one selecting from a procedure (the CORE-374 shape), a correlated subquery, a computed field built on another computed field, `computed by (null)`, an expression index on a computed field, a view with an expression column and a computed column, and a table on a CHECK domain with a computed field. It restores, diffs `isql -x` of source and copy, and runs `q.sql` on both (rows, the view, the index plan, `RDB$UPDATE_FLAG`, format count, `RDB$DEPENDENCIES`).

- master and fix: `isql -x` identical between source and restored copy; all values, the view and the plan `INDEX ("PUBLIC"."IX_MIX_C")` identical.
- The only difference between master and fix: restored tables have **one format instead of two** with the fix (the second phase no longer changes the physical layout, so no new format is made). Measured, harmless, arguably better.

## Unit tests

`make tests -j8 && make run_tests` on the fix build: common_test 119, libEngine14_test 35, isql_test 8 - "No errors detected" in all three.

## firebird-qa

`tests/bugs/core_3165_test.py` (`python_act`, `act.gbak`): a table with an integer, a varchar, `c_val computed by (s || '!')` and 35 `computed by (cast('' as varchar(32000) character set none))`; backup, `gbak -rep`, expect no restore output, then the row, `C_VAL abc!` (so the placeholder was replaced), `char_length` 0 and 36 computed fields in the copy. Version `>=3.0` (35 x 32000 passes both the 64 KB and the 1 MB limit).

```
QA_SRC=/Users/mac/projects/firebird-qa-wt/core-3165 phoenix/qa/qa.sh run <engine> <label> tests/bugs/core_3165_test.py
m-gate (master):      FAILED  gbak: ERROR:    new record size of 1120140 bytes is too big / TABLE "PUBLIC"."TEST"
gbakc-gate (fix):     PASSED
```

### Restore-related tests, master against fix

159 test files: every `*_test.py` that mentions `restore` or `gbak` (list in `scripts/restore-tests.txt`; the qa.sh exclusions left out). Run one after the other, never together, on a private master copy (`phoenix-engines/gbakc-m`, port 3203) and on the fix (`phoenix-engines/gbakc-gate`, port 3202):

| | passed | failed | skipped |
|---|---|---|---|
| master `gbakc-restore-m2` | 132 | 12 | 4 |
| fix `gbakc-restore-fix` | 133 | 11 | 4 |

By name: **only on master** `core_3165` (the new test). **Only on the fix: none.** Both: `core_2216`, `core_3168`, `core_4928`, `core_6319`, `gh_6785`, `gh_7086`, `gh_7398`, `gh_7499`, `gh_7553`, `gh_8946`, `functional/table/external/external_file_all_datatypes` - baseline on macOS arm64.

The tests the needs check named as the ones that restore computed fields all pass on both: `core_5201`, `core_2650`, `core_1865`, `core_5576`, `core_6116`, `core_5118`, `gh_8091`, `gh_8749`, `gh_8793`, and `functional/ltt/test_ltt_restrictions.py` (run on its own). `core_6411` is marked `<6` and doesn't run on master.

All engines stopped afterwards (`qa.sh stop` on gbakc-m, gbakc-gate and m-gate; nothing left listening on 3200-3203).

## What I checked in the code (read in source unless it says measured)

- **Every branch.** `get_global_field` has three copies of the `att_field_computed_blr` case, one per target ODS (`>= DDL12`, `>= DDL10`, older). All three get the placeholder. For a target older than ODS 10 the placeholder uses `blr_version4`, as `store_blr_gen_id` does; that branch can only run when gbak restores through an old server, and wasn't measured.
- **Who else stores computed BLR in phase one.** `get_field` (relation fields) only flags `FLD_computed` for the data layout; it stores no BLR. Domains made by `CREATE DOMAIN` can't be computed, so every computed `RDB$FIELDS` row is an implicit one, and all of them come through `get_global_field`. View expression columns are such rows too (measured: `V_MIX.EXPR` sits on a computed `RDB$13`), so they get the placeholder; the restored view answers the same.
- **The `else` branch (no `global_trans`) is untouched.** `global_trans` is always started in `restore()`, so it's practically dead, and it stores the real BLR anyway.
- **The second phase overwrites it.** `update_global_field` does `MODIFY` with the real blob id whenever `GFLD_computed_blr` is set - the flag is set in the same block as the placeholder, so a placeholder can't be left behind. The engine side of that `MODIFY` (`vio.cpp` `rel_fields` update): both old and new `RDB$COMPUTED_BLR` are now non-null, so the "computed became physical" check compares the two blobs; they differ unless the real BLR is itself `blr_null` (`computed by (null)`), in which case dependency cleanup is skipped - there are none. `dfw_modify_field` is posted as before.
- **What reads the field in between.** gbak's data load skips `FLD_computed` fields (restore.epp `get_data`), so nothing writes them. `RelationNode::makeFormat` now leaves them out of format 1 and sets `RDB$UPDATE_FLAG` 0 early; phase two recomputes it the same way. `create_field`'s phase 4 (`check_computed_dependencies`) finds no dependencies on the placeholder. `MET_scan_relation` parses `blr_null` fine (measured: restores pass).
- **Expression index on a computed field.** Measured: the restored copy uses the index and finds the right row on both builds.
- **Parallel restore and `-se`.** Data workers don't touch `RDB$FIELDS`. `-se` runs the same code in the server (measured green).
- **Style.** Helper next to `get_blr_blob`, same `BlobWrapper` calls and message numbers (37, 38, 23), header block in the file's own format, forward declaration in alphabetical order, `const` locals, tabs.

## Unsure of

- **The placeholder shape is a proposal.** A maintainer may prefer a typed `blr_cast` of NULL to the field's type, or to defer only the relation format. `blr_null` is the smallest thing the engine accepts as a computed expression, and the field's type comes from `RDB$FIELDS` anyway. The PR should say so and ask.
- **Debug build not run.** No lifetime or attachment change, so the release build seemed enough; a `--enable-developer` run would settle any `fb_assert` in DFW on the placeholder.
- **Linux, Windows and Classic not run.** Nothing here is platform-specific (gbak code only).
- **The ODS < 10 branch** is read, not measured.

## Surprises

- **Pre-existing, separate bug: a restore loses most computed-field dependencies** (measured on master and the fix alike, unchanged by this fix). In the source database `RDB$DEPENDENCIES` holds the computed fields' references to `F_TWICE`, `P_CNT`, `T_REF` and their own table; after `gbak -c` only the view expression column's dependencies (on `T_MIX.ID` and `T_MIX.C_FN`) survive. Then `drop function f_twice` succeeds on the restored copy (it's refused on the source) and `select c_fn from t_mix` fails with `function "PUBLIC"."F_TWICE" is not defined`. Reproduce with `scripts/mixrun.sh` and `drop function f_twice; commit; select c_fn from t_mix;`. Not searched upstream beyond a quick `gh search issues` (nothing found); worth its own needs check.
- **This slot's configure got `OdsVersion = 127`** in `gen/Make.Version` (the probe program in `src/misc/writeBuildNum.sh` didn't run), so it built `libEngine127.dylib`, nothing could load the engine and `make` died creating `metadata.fdb` with "Unable to complete network request". Fixed in the build tree by setting `OdsVersion = 14` and rebuilding; nothing in the source changed.
- **m-gate is shared.** My first restore-suite run on m-gate (port 3200) collided with another agent's `c3060-m-gate` run and the server went away mid-run ("5 consecutive" skips). The verdict above comes from a private copy of the same master engine, `phoenix-engines/gbakc-m` on port 3203.

---
Orchestrator, 2026-12-07: separate find recorded in phoenix/triage/finds/restore-computed-dependencies.md - needs its own needs check (regression or long-standing?) before anything is said upstream.
