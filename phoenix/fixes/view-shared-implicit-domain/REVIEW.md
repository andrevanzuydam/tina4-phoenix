# view-shared-implicit-domain - review pack, round 1 (2026-12-07)

Issues: #5140 (CORE-4844), #3440 (CORE-3060), #6384 (CORE-6135). Branch `fix/view-shared-implicit-domain`, tip `8a489ad54c` (pushed to origin, fast-forward from `a04b9a033c`). Proof: the branch's net diff applied onto master `427c899009` in slot s4 (the slot can't merge, see the slot notes); it also merges clean onto today's `upstream/master` `a2a5bd19d0`, which hasn't touched `DdlNodes.epp` since `427c899009`. Nothing posted upstream.

## Commits

- `a04b9a033c` Fix #5140 - CREATE OR ALTER VIEW and column type (domain) bug (round 0)
- `146838ecc6` Delete the implicit domain a view field leaves once nothing uses it (review finding 2 and 3)
- `8a489ad54c` Fix #6384 - Move the fields of views on views to the new domain in ALTER COLUMN TYPE (review findings 1 and 4)

## Net diff (against the merge base `36fcb9c344`, 1 file, +65/-50)

```diff
diff --git a/src/dsql/DdlNodes.epp b/src/dsql/DdlNodes.epp
index bc2b5a0845..8cc10ef2ad 100644
--- a/src/dsql/DdlNodes.epp
+++ b/src/dsql/DdlNodes.epp
@@ -128,6 +128,8 @@ static void checkFkPairTypes(const rel_t masterType, const QualifiedName& master
 	const rel_t childType, const QualifiedName& childName);
 static void modifyLocalFieldPosition(thread_db* tdbb, jrd_tra* transaction,
 	const QualifiedName& relationName, const MetaName& fieldName, USHORT newPosition);
+static void modifyViewFieldSource(thread_db* tdbb, jrd_tra* transaction,
+	const QualifiedName& relationName, const MetaName& fieldName, const QualifiedName& fieldSource);
 static rel_t relationType(SSHORT relationTypeNull, SSHORT relationType) noexcept;
 static void saveField(thread_db* tdbb, DsqlCompilerScratch* dsqlScratch, const MetaName& fieldName);
 static dsql_rel* saveRelation(thread_db* tdbb, DsqlCompilerScratch* dsqlScratch,
@@ -834,6 +836,37 @@ static void modifyLocalFieldPosition(thread_db* tdbb, jrd_tra* transaction,
 	END_FOR
 }
 
+// Point the fields of the views based on a relation field, and of the views based on those at
+// any depth, to the field's new source.
+static void modifyViewFieldSource(thread_db* tdbb, jrd_tra* transaction,
+	const QualifiedName& relationName, const MetaName& fieldName, const QualifiedName& fieldSource)
+{
+	AutoRequest request;
+
+	FOR(REQUEST_HANDLE request TRANSACTION_HANDLE transaction)
+		RFR IN RDB$RELATION_FIELDS CROSS
+		VRL IN RDB$VIEW_RELATIONS
+		WITH VRL.RDB$RELATION_SCHEMA_NAME EQ relationName.schema.c_str() AND
+			 VRL.RDB$RELATION_NAME EQ relationName.object.c_str() AND
+			 VRL.RDB$PACKAGE_NAME EQUIV NULLIF(relationName.package.c_str(), '') AND
+			 VRL.RDB$CONTEXT_TYPE BETWEEN VCT_TABLE AND VCT_VIEW AND
+			 RFR.RDB$SCHEMA_NAME EQ VRL.RDB$SCHEMA_NAME AND
+			 RFR.RDB$PACKAGE_NAME MISSING AND
+			 RFR.RDB$RELATION_NAME EQ VRL.RDB$VIEW_NAME AND
+			 RFR.RDB$VIEW_CONTEXT EQ VRL.RDB$VIEW_CONTEXT AND
+			 RFR.RDB$BASE_FIELD EQ fieldName.c_str()
+	{
+		MODIFY RFR
+			strcpy(RFR.RDB$FIELD_SOURCE_SCHEMA_NAME, fieldSource.schema.c_str());
+			strcpy(RFR.RDB$FIELD_SOURCE, fieldSource.object.c_str());
+		END_MODIFY
+
+		modifyViewFieldSource(tdbb, transaction,
+			QualifiedName(RFR.RDB$RELATION_NAME, RFR.RDB$SCHEMA_NAME), RFR.RDB$FIELD_NAME, fieldSource);
+	}
+	END_FOR
+}
+
 // Convert RDB$RELATION_TYPE to rel_t type.
 static inline rel_t relationType(SSHORT relationTypeNull, SSHORT relationType) noexcept
 {
@@ -11045,6 +11078,7 @@ void AlterRelationNode::modifyField(thread_db* tdbb, DsqlCompilerScratch* dsqlSc
 	try
 	{
 		bool found = false;
+		QualifiedName oldInternalDomain;
 		AutoRequest request;
 
 		FOR(REQUEST_HANDLE request TRANSACTION_HANDLE transaction)
@@ -11278,11 +11312,12 @@ void AlterRelationNode::modifyField(thread_db* tdbb, DsqlCompilerScratch* dsqlSc
 					DDL_resolve_intl_type(dsqlScratch, field, dummyCollationName);
 
 					// If the original definition was a base field type, remove the
-					// entries from RDB$FIELDS.
+					// entries from RDB$FIELDS once the fields of the views on it are moved
+					// to the new domain (CORE-6135).
 					if (wasInternalDomain)
 					{
 						// Case a1: Internal domain -> domain.
-						ERASE FLD;
+						oldInternalDomain = origDom.dyn_fld_source;
 					}
 				}
 				else
@@ -11436,31 +11471,14 @@ void AlterRelationNode::modifyField(thread_db* tdbb, DsqlCompilerScratch* dsqlSc
 			}
 			END_FOR
 
-			request2.reset();
-
-			FOR (REQUEST_HANDLE request2 TRANSACTION_HANDLE transaction)
-				RFR2 IN RDB$RELATION_FIELDS CROSS
-				VRL IN RDB$VIEW_RELATIONS
-				WITH VRL.RDB$RELATION_SCHEMA_NAME EQ name.schema.c_str() AND
-					 VRL.RDB$RELATION_NAME EQ name.object.c_str() AND
-					 VRL.RDB$PACKAGE_NAME EQUIV NULLIF(name.package.c_str(), '') AND
-					 VRL.RDB$CONTEXT_TYPE EQ VCT_TABLE AND
-					 RFR2.RDB$SCHEMA_NAME EQ VRL.RDB$SCHEMA_NAME AND
-					 RFR2.RDB$PACKAGE_NAME MISSING AND
-					 RFR2.RDB$RELATION_NAME EQ VRL.RDB$VIEW_NAME AND
-					 RFR2.RDB$VIEW_CONTEXT EQ VRL.RDB$VIEW_CONTEXT AND
-					 RFR2.RDB$BASE_FIELD = field->fld_name.c_str()
-			{
-				MODIFY RFR2
-				{
-					strcpy(RFR2.RDB$FIELD_SOURCE, RFR.RDB$FIELD_SOURCE);
-				}
-				END_MODIFY
-			}
-			END_FOR
+			modifyViewFieldSource(tdbb, transaction, name, field->fld_name,
+				QualifiedName(RFR.RDB$FIELD_SOURCE, RFR.RDB$FIELD_SOURCE_SCHEMA_NAME));
 		}
 		END_FOR
 
+		if (oldInternalDomain.object.hasData())
+			DropRelationNode::deleteGlobalField(tdbb, transaction, oldInternalDomain);
+
 		if (!found)
 		{
 			// msg 176: "column %s does not exist in table/view %s"
@@ -12699,6 +12717,24 @@ void CreateAlterViewNode::execute(thread_db* tdbb, DsqlCompilerScratch* dsqlScra
 		fieldDefinition.position = position;
 		fieldDefinition.fieldSource.schema = name.schema;
 
+		QualifiedName oldFieldSource;
+
+		if (relField)	// modifying a view
+		{
+			AutoRequest request2;
+
+			FOR(REQUEST_HANDLE request2 TRANSACTION_HANDLE transaction)
+				RFL IN RDB$RELATION_FIELDS
+				WITH RFL.RDB$FIELD_NAME EQ fieldStr AND
+					 RFL.RDB$SCHEMA_NAME EQ name.schema.c_str() AND
+					 RFL.RDB$PACKAGE_NAME EQUIV NULLIF(name.package.c_str(), '') AND
+					 RFL.RDB$RELATION_NAME EQ name.object.c_str()
+			{
+				oldFieldSource = QualifiedName(RFL.RDB$FIELD_SOURCE, RFL.RDB$FIELD_SOURCE_SCHEMA_NAME);
+			}
+			END_FOR
+		}
+
 		// CVC: Not sure if something should be done now that isc_dyn_view_context is used here,
 		// but if alter view is going to work, maybe we need here the context type and package, too.
 		if (field)
@@ -12712,33 +12748,7 @@ void CreateAlterViewNode::execute(thread_db* tdbb, DsqlCompilerScratch* dsqlScra
 				fieldDefinition.collationId = field->collationId;
 
 			if (relField)	// modifying a view
-			{
-				// We're now modifying a field and it will be based on another one. So if the old
-				// field was an expression, delete it now.
-
-				AutoRequest request2;
-
-				FOR(REQUEST_HANDLE request2 TRANSACTION_HANDLE transaction)
-					RFL IN RDB$RELATION_FIELDS CROSS
-					FLD IN RDB$FIELDS
-					WITH RFL.RDB$FIELD_NAME EQ fieldStr AND
-						 RFL.RDB$SCHEMA_NAME EQ name.schema.c_str() AND
-						 RFL.RDB$PACKAGE_NAME EQUIV NULLIF(name.package.c_str(), '') AND
-						 RFL.RDB$RELATION_NAME EQ name.object.c_str() AND
-						 RFL.RDB$BASE_FIELD MISSING AND
-						 FLD.RDB$SCHEMA_NAME EQ RFL.RDB$FIELD_SOURCE_SCHEMA_NAME AND
-						 FLD.RDB$FIELD_NAME EQ RFL.RDB$FIELD_SOURCE
-				{
-					const bool wasInternalDomain = fb_utils::implicit_domain(FLD.RDB$FIELD_NAME);
-					fb_assert(wasInternalDomain);
-
-					if (wasInternalDomain)
-						ERASE FLD;
-				}
-				END_FOR
-
 				fieldDefinition.modify(tdbb, transaction);
-			}
 			else
 				fieldDefinition.store(tdbb, transaction);
 		}
@@ -12837,6 +12847,11 @@ void CreateAlterViewNode::execute(thread_db* tdbb, DsqlCompilerScratch* dsqlScra
 			}
 		}
 
+		// If the field left an implicit domain, delete it unless another view's field
+		// still uses it, as a field of a view on this one does (CORE-4844).
+		if (oldFieldSource.object.hasData())
+			DropRelationNode::deleteGlobalField(tdbb, transaction, oldFieldSource);
+
 		if (fieldStr)
 			saveField(tdbb, dsqlScratch, fieldStr);
 	}
```

## Review findings and what was done

1. **should-fix - #6384 not fixed (ALTER TABLE ... ALTER COLUMN ... TYPE <domain>).** Done, `8a489ad54c`. The one-level `VCT_TABLE` loop is now `modifyViewFieldSource`, which repoints the views on the column and recurses into the views on those (`VCT_TABLE` or `VCT_VIEW` context, matched by `RDB$BASE_FIELD`), setting both `RDB$FIELD_SOURCE` and `RDB$FIELD_SOURCE_SCHEMA_NAME`. Case a1's `ERASE FLD` is now `deleteGlobalField` after the outer loop, so it can't erase a domain something still uses.
   - I didn't take the review's literal shape (repoint every RFR row whose source is the old implicit domain): it only works for case a1. Cases a2 (domain -> domain) and b2 (domain -> internal) also go through this loop, and their old source is a user domain other tables use. Following the view chain covers all three (measured: a1, a2 and b2 on a 3-level chain, every view ends on the new source; on master they stay on RDB$1 or fail).
   - The review's suspicion about `dfw` / format work for the indirect views: measured, not a problem. After `alter column f type dbig` (integer -> bigint domain), `insert 9000000000` reads back through the third-level view in the same session and after gbak backup/restore. The old loop posted none either; the RFR modify itself goes through `VIO_modify`'s `rel_rfr` path (read in source).
   - Side effect, read in source: `deleteGlobalField` also deletes `RDB$FIELD_DIMENSIONS` rows, which the old `ERASE FLD` left behind for an array column changed to a domain. And it keeps an implicit domain that carries validation, NOT NULL or a default on the RDB$FIELDS row (only possible in very old databases - theory, not measured); those used to be erased. It's the same rule DROP TABLE applies to a column's domain (`deleteLocalField`).
2. **should-fix - orphan RDB$n when the dependent view is re-altered.** Done, `146838ecc6`, as the review sketched: the column's field source is read once before the `if (field)` split (no `BASE_FIELD` filter) and passed to `deleteGlobalField` after either branch. The capture inside the old FOR (and its `fb_assert`) is gone. Measured: `orphan_field.sql` and `orphan_expr.sql` leave 0 unused RDB$n (1 on the round-0 build).
3. **nit - comment wording.** Done: one sentence, the issue in brackets, next to the new call.
4. **nit - the repoint didn't set the schema name.** Fixed by finding 1's helper. Measured: with two views over `t`, `alter table t alter column f type s2.d` leaves `V2` on `S2.D` (master: fails at commit; one view only: `PUBLIC.D`, which doesn't exist). Searched PRS.md, triage/LOG.md and upstream issues and PRs (2026-12-07): no report of it. No upstream PR names 5140, 3440, 6384, CORE-4844, CORE-6135 or `deleteGlobalField` (CORE-3060 only matches #6983, BLOB_APPEND, unrelated). Named in the PR text.

The review's other gaps in `test.py` are now cases: #3440's script, four levels, a view over a procedure, unused domains after re-altering the dependent (to a column and to an expression), and #6384 (as reported, a three-level chain with a new type, all views on the new domain, no leftover, another schema, backup/restore).

## Re-run of the review's scripts (embedded isql, `/private/tmp/claude-501/s/708443145185/scratchpad/rv2/`)

Every script the reviewer ran gives the same output on the new build as on the round-0 build, except: `orphan_field` and `orphan_expr` now 0 unused domains (were 1), `i6384` now commits and reads 7 through view 2 (was "cannot delete DOMAIN RDB$1"), `schema` now `S2.D` (was `PUBLIC.D`). `recreate.sql` still fails with "cannot delete TABLE L1", as on master - expected.

## Red / green on `427c899009`

`test.py`, 21 cases: master (slot m) **2/21**, fix **21/21** - [red](red-2026-12-07.md), [green](green-2026-12-07.md). On the round-0 build (`phoenix-engines/vsd-fix`) it's 13/21: the two re-alter cases and the six #6384 cases fail, as the review said.

Unit tests (`make run_tests`, slot s4): all three suites "No errors detected".

## firebird-qa tests

Branch `fix/view-shared-domain-tests` on andrevanzuydam/firebird-qa (`22e6a9f6`, pushed, no PR), in `isql_act` form, `>=3.0`:

- `tests/bugs/core_3060_test.py` (#3440) - written earlier, `88cbfdf9`
- `tests/bugs/core_4844_test.py` (#5140) - the CREATE OR ALTER shape from test.py (the issue's attachment isn't available), then re-alter the dependent, the UNION shape, and a count of unused implicit domains
- `tests/bugs/core_6135_test.py` (#6384) - the reporter's script, the three relations' field sources, a value through view 2, unused domains

| | master (m-gate, `427c899009`) | fix (vsd2-gate) |
|---|---|---|
| core_3060 | FAILED - "Statement failed, SQLSTATE = 42000" (cannot delete DOMAIN) | PASSED |
| core_4844 | FAILED - same | PASSED |
| core_6135 | FAILED - same | PASSED |

`QA_SRC=/Users/mac/projects/firebird-qa-wt/view-domain qa.sh run <engine> vsd2-new-<engine> tests/bugs/core_4844_test.py tests/bugs/core_6135_test.py tests/bugs/core_3060_test.py`: master "3 failed", fix "3 passed". Checked on 6.0 only; the NOTES lines say so.

## firebird-qa full suite

Default config, master and fix built from `427c899009` and run side by side (master on a private copy, `phoenix-engines/vsd-m` port 3207, not the shared m-gate; fix on `vsd2-gate` port 3206; firebird-qa fork default checkout), logs `/Users/mac/projects/phoenix-qa-runs/logs/vsd2-full-{m,fix}.log`:

| | master | fix |
|---|---|---|
| Result | 81 failed, 2,970 passed, 181 skipped (45:25) | 81 failed, 2,970 passed, 181 skipped (45:15) |

Failing tests compared by name, both ways: 80 in common.

- Only with the fix: `core_4880` - a timing ratio (commit time / compile time of 1,500 standalone PSQL objects: 0.50 against a 0.50 limit), taken with two suites sharing the machine. Run alone it **fails on master too** (and on the fix): a timing test, nothing to do with views or domains.
- Only on master: `core_3323` - **passes on both** run alone.

So no test fails because of the change. This was run because the review changed engine code (the earlier full-suite note in PRS.md was for `a04b9a033c` only).

## Metrics and Carbonah

The changed file is `src/dsql/DdlNodes.epp`. Our CLI client's metrics command (3.8.118) refuses it as is: "NOT MEASURED - only 86% of lines parsed" (the GPRE `FOR ... END_FOR` blocks). So I measured the gpre output each build compiles, `temp/Release/dsql/DdlNodes.cpp`, from slot m (master `427c899009`) and slot s4 (fix), parse health 0.999 both. Carbonah (0.4.0) ran on the `.epp` itself as well as on the generated C++.

| `DdlNodes` (generated C++) | master | fix |
|---|---|---|
| Lines of code | 37,352 | 37,366 |
| Functions | 314 | 315 (+ `modifyViewFieldSource`) |
| Total / average complexity | 3,123 / 9.95 | 3,126 / 9.92 |
| `CreateAlterViewNode::execute` complexity / lines | 96 / 697 | 97 / 693 |
| `AlterRelationNode::modifyField` complexity / lines | 56 / 699 | 55 / 658 |
| `modifyViewFieldSource` | - | below the top-15 list (one FOR, one recursive call) |
| Maintainability index | 0.0 | 0.0 |
| Offenders (listed) | 20: 18 duplication, 2 complexity (`GrantRevokeNode::grantRevoke` 157, `AlterDomainNode::checkUpdate` 135) | the same 20 |
| Carbonah on `.epp` | 5 warnings (E002 x4, E004 x1) | the same 5, only line numbers move |
| Carbonah on generated C++ | 0 | 0 |

No new offenders. `CreateAlterViewNode::execute` gains one branch (the `if (relField)` read) and loses its FOR; `modifyField` loses its inline loop to the helper.

## PR text

See [PR.md](PR.md).

## Issue comments

Drafted in [ISSUE-COMMENT.md](ISSUE-COMMENT.md): #5140 and #6384 new, #3440 a follow-up to the correction posted 2026-12-07. All say "I'll send the pull request when the maintainers are ready for it" - Andre hasn't chosen to release this one.
