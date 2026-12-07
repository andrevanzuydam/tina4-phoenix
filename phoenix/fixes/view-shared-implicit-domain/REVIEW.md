# view-shared-implicit-domain - review pack, round 2 (2026-12-07)

Issues: #5140 (CORE-4844), #3440 (CORE-3060), #6384 (CORE-6135). Branch `fix/view-shared-implicit-domain`, tip `26c58918bc` (pushed to origin, fast-forward from `8a489ad54c`). Proof: the branch's net diff applied onto master `427c899009` in slot s4 (the slot can't merge, see the slot notes). It also merges clean onto today's `upstream/master` `54936f761c` (`git merge-tree`), which hasn't touched `DdlNodes.epp` or `met.epp` since `427c899009`. Nothing posted upstream.

## Commits

- `a04b9a033c` Fix #5140 - CREATE OR ALTER VIEW and column type (domain) bug (round 0)
- `146838ecc6` Delete the implicit domain a view field leaves once nothing uses it (r1 findings 2 and 3)
- `8a489ad54c` Fix #6384 - Move the fields of views on views to the new domain in ALTER COLUMN TYPE (r1 findings 1 and 4)
- `26c58918bc` Revalidate the dependents of a column in ALTER COLUMN TYPE <domain> again (r2 findings 1, 2, 4, 6)

## Net diff (against the merge base `36fcb9c344`, 1 file, +134/-50)

```diff
diff --git a/src/dsql/DdlNodes.epp b/src/dsql/DdlNodes.epp
index bc2b5a0845..1b6e0701fc 100644
--- a/src/dsql/DdlNodes.epp
+++ b/src/dsql/DdlNodes.epp
@@ -128,6 +128,10 @@ static void checkFkPairTypes(const rel_t masterType, const QualifiedName& master
 	const rel_t childType, const QualifiedName& childName);
 static void modifyLocalFieldPosition(thread_db* tdbb, jrd_tra* transaction,
 	const QualifiedName& relationName, const MetaName& fieldName, USHORT newPosition);
+static void modifyViewFieldSource(thread_db* tdbb, jrd_tra* transaction,
+	const QualifiedName& relationName, const MetaName& fieldName, const QualifiedName& fieldSource);
+static void replaceFieldSource(thread_db* tdbb, jrd_tra* transaction,
+	const QualifiedName& oldSource, const QualifiedName& newSource);
 static rel_t relationType(SSHORT relationTypeNull, SSHORT relationType) noexcept;
 static void saveField(thread_db* tdbb, DsqlCompilerScratch* dsqlScratch, const MetaName& fieldName);
 static dsql_rel* saveRelation(thread_db* tdbb, DsqlCompilerScratch* dsqlScratch,
@@ -834,6 +838,89 @@ static void modifyLocalFieldPosition(thread_db* tdbb, jrd_tra* transaction,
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
+			RFR.RDB$FIELD_SOURCE_SCHEMA_NAME.NULL = FALSE;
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
+// Point the relation fields and the procedure and function parameters still using a field source
+// to another one.
+static void replaceFieldSource(thread_db* tdbb, jrd_tra* transaction,
+	const QualifiedName& oldSource, const QualifiedName& newSource)
+{
+	AutoRequest request;
+
+	FOR(REQUEST_HANDLE request TRANSACTION_HANDLE transaction)
+		RFR IN RDB$RELATION_FIELDS
+		WITH RFR.RDB$FIELD_SOURCE_SCHEMA_NAME EQ oldSource.schema.c_str() AND
+			 RFR.RDB$FIELD_SOURCE EQ oldSource.object.c_str()
+	{
+		MODIFY RFR
+			RFR.RDB$FIELD_SOURCE_SCHEMA_NAME.NULL = FALSE;
+			strcpy(RFR.RDB$FIELD_SOURCE_SCHEMA_NAME, newSource.schema.c_str());
+			strcpy(RFR.RDB$FIELD_SOURCE, newSource.object.c_str());
+		END_MODIFY
+	}
+	END_FOR
+
+	request.reset();
+
+	FOR(REQUEST_HANDLE request TRANSACTION_HANDLE transaction)
+		PRM IN RDB$PROCEDURE_PARAMETERS
+		WITH PRM.RDB$FIELD_SOURCE_SCHEMA_NAME EQ oldSource.schema.c_str() AND
+			 PRM.RDB$FIELD_SOURCE EQ oldSource.object.c_str()
+	{
+		MODIFY PRM
+			PRM.RDB$FIELD_SOURCE_SCHEMA_NAME.NULL = FALSE;
+			strcpy(PRM.RDB$FIELD_SOURCE_SCHEMA_NAME, newSource.schema.c_str());
+			strcpy(PRM.RDB$FIELD_SOURCE, newSource.object.c_str());
+		END_MODIFY
+	}
+	END_FOR
+
+	request.reset();
+
+	FOR(REQUEST_HANDLE request TRANSACTION_HANDLE transaction)
+		ARG IN RDB$FUNCTION_ARGUMENTS
+		WITH ARG.RDB$FIELD_SOURCE_SCHEMA_NAME EQ oldSource.schema.c_str() AND
+			 ARG.RDB$FIELD_SOURCE EQ oldSource.object.c_str()
+	{
+		MODIFY ARG
+			ARG.RDB$FIELD_SOURCE_SCHEMA_NAME.NULL = FALSE;
+			strcpy(ARG.RDB$FIELD_SOURCE_SCHEMA_NAME, newSource.schema.c_str());
+			strcpy(ARG.RDB$FIELD_SOURCE, newSource.object.c_str());
+		END_MODIFY
+	}
+	END_FOR
+}
+
 // Convert RDB$RELATION_TYPE to rel_t type.
 static inline rel_t relationType(SSHORT relationTypeNull, SSHORT relationType) noexcept
 {
@@ -11045,6 +11132,7 @@ void AlterRelationNode::modifyField(thread_db* tdbb, DsqlCompilerScratch* dsqlSc
 	try
 	{
 		bool found = false;
+		QualifiedName oldInternalDomain, newFieldSource;
 		AutoRequest request;
 
 		FOR(REQUEST_HANDLE request TRANSACTION_HANDLE transaction)
@@ -11278,11 +11366,20 @@ void AlterRelationNode::modifyField(thread_db* tdbb, DsqlCompilerScratch* dsqlSc
 					DDL_resolve_intl_type(dsqlScratch, field, dummyCollationName);
 
 					// If the original definition was a base field type, remove the
-					// entries from RDB$FIELDS.
+					// entries from RDB$FIELDS once what uses them is moved to the new
+					// domain (CORE-6135).
 					if (wasInternalDomain)
 					{
 						// Case a1: Internal domain -> domain.
-						ERASE FLD;
+						oldInternalDomain = origDom.dyn_fld_source;
+
+						// Revalidate what depends on the fields using it, as erasing it here did.
+						dsc schemaDesc, nameDesc;
+						schemaDesc.makeText(oldInternalDomain.schema.length(), CS_METADATA,
+							(UCHAR*) oldInternalDomain.schema.c_str());
+						nameDesc.makeText(oldInternalDomain.object.length(), CS_METADATA,
+							(UCHAR*) oldInternalDomain.object.c_str());
+						MET_change_fields(tdbb, transaction, &schemaDesc, &nameDesc);
 					}
 				}
 				else
@@ -11369,6 +11466,8 @@ void AlterRelationNode::modifyField(thread_db* tdbb, DsqlCompilerScratch* dsqlSc
 
 				if (newDomainName.object.hasData())
 				{
+					newFieldSource = newDomainName;
+
 					MODIFY RFR USING
 						RFR.RDB$FIELD_SOURCE_SCHEMA_NAME.NULL = FALSE;
 						strcpy(RFR.RDB$FIELD_SOURCE_SCHEMA_NAME, newDomainName.schema.c_str());
@@ -11436,31 +11535,19 @@ void AlterRelationNode::modifyField(thread_db* tdbb, DsqlCompilerScratch* dsqlSc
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
+			if (newFieldSource.object.hasData())
+				modifyViewFieldSource(tdbb, transaction, name, field->fld_name, newFieldSource);
 		}
 		END_FOR
 
+		if (oldInternalDomain.object.hasData())
+		{
+			// Case a1: what else uses the old implicit domain is based on this field, as a view
+			// over a procedure returning TYPE OF COLUMN of it.
+			replaceFieldSource(tdbb, transaction, oldInternalDomain, newFieldSource);
+			DropRelationNode::deleteGlobalField(tdbb, transaction, oldInternalDomain);
+		}
+
 		if (!found)
 		{
 			// msg 176: "column %s does not exist in table/view %s"
@@ -12699,6 +12786,24 @@ void CreateAlterViewNode::execute(thread_db* tdbb, DsqlCompilerScratch* dsqlScra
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
@@ -12712,33 +12817,7 @@ void CreateAlterViewNode::execute(thread_db* tdbb, DsqlCompilerScratch* dsqlScra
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
@@ -12837,6 +12916,11 @@ void CreateAlterViewNode::execute(thread_db* tdbb, DsqlCompilerScratch* dsqlScra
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

## r2 findings and what was done

1. **blocker - case a1 stopped revalidating the procedures and functions that depend on the column.** Done, `26c58918bc`, the review's shape: at the point case a1 used to `ERASE FLD`, before anything is repointed, `modifyField` calls `MET_change_fields` on the old `RDB$n`. That's what VIO's erase of the RDB$FIELDS row did (vio.cpp 2251-2256, read in source), so it walks the same `RDB$RELATION_FIELDS` rows master's erase walked (the column and every view sharing `RDB$n`), posts the same `dfw_commit_relation` and `dfw_modify_procedure` / `dfw_modify_function` / `dfw_modify_trigger` with `dfw_arg_check_blr`, and runs the same `SCL_alter` checks. Only case a1, not a2/b2: there the old source is a user domain other tables use. I didn't find a better shape: keeping `ERASE FLD` where it was would revalidate too, but it erases the row before the views and parameters are moved, which is what `deleteGlobalField` after the move is there to avoid.
   - Measured (embedded, the review's scripts, `rv3/`): `a1big`, `a1tof` and `fn` (procedure, procedure returning `type of column t.f`, PSQL function, trigger) all read 9000000000 in the same attachment on the new build; on the round-1 build (vsd2-gate) the procedure and function fail with "Statement format outdated, need to be reprepared".
   - Also measured in server mode: firebird-qa `core_6135` now runs a procedure and a function in the same attachment after the change; it fails on vsd2-gate and passes on vsd3-gate (below). The SuperServer suspicion: the change posts what master posted, so cross-attachment behaviour is master's (theory, not measured beyond the same-attachment case).
   - Pre-existing and left alone, measured on master too: a procedure reading a **view** over the column, in the attachment that ran the DDL, still fails with "format outdated" after a1 (`pv1.sql`: one view, master and fix the same; `samesess` and `vproc` in the review), and so do procedures over the column after a2/b2 (`a2tof`, `b2tof`). New attachments are fine. That's the root bug the review names: changing `RDB$FIELD_SOURCE` of an `RDB$RELATION_FIELDS` row doesn't revalidate the field's dependents in VIO. Searched PRS.md, triage/LOG.md and upstream issues ("format outdated", "alter column type procedure", 2026-12-07): no report. It's in PR.md under "Not covered"; it needs its own issue.
2. **should-fix - a view over a procedure returning `TYPE OF COLUMN t.f` stayed on the old domain.** Done, case a1 only: after `modifyViewFieldSource`, the new `replaceFieldSource` points every `RDB$RELATION_FIELDS`, `RDB$PROCEDURE_PARAMETERS` and `RDB$FUNCTION_ARGUMENTS` row still on the old `RDB$n` to the new domain, then `deleteGlobalField` runs. In a1 everything on `RDB$n` is derived from `t.f` (implicit domains are per column), so this is the review's second option, as a complement to the chain walk that a2/b2 need. It also takes the related case: parameters declared `type of column v1.f` (a view on the column) now move to the new domain instead of keeping `RDB$1`. Measured: `procview.sql` - `VP.O` on `PUBLIC.D`, reads 9000000000, 0 unused implicit domains after ALTER PROCEDURE; `param2.sql` - RDB$1 gone, both parameters on `D`. On vsd2-gate: `VP.O` on `RDB$1`, numeric overflow reading the view, parameters on `RDB$1`.
   - The revalidation of those dependents comes from finding 1: `MET_change_fields` ran while they were still on `RDB$n`.
   - Not done for a2/b2, measured: a view over a procedure returning `type of column t.f`, after `alter column f type d2` from user domain `d1`, stays on `D1` on master and on the fix (`pva2.sql`); the procedure itself isn't revalidated there either (the pre-existing bug above). In "Not covered".
3. **should-fix - firebird-qa tests marked `>=3.0`.** Done, `b3bb7e81` on `fix/view-shared-domain-tests`: all three are `>=6.0`, and NOTES say "Checked on 6.0.0.2550-427c899 with the fix (26c58918)".
4. **nit - the recursion ran for every ALTER COLUMN.** Done: `modifyViewFieldSource` runs only when `modifyField` repointed the column (`newFieldSource`, set in the `MODIFY RFR` that changes `RDB$FIELD_SOURCE`: a1, a2, b2). SET/DROP DEFAULT, identity options, computed and b1 no longer touch the views (`dflt.sql` still reads 5, views stay on `RDB$1`).
5. **nit - PR.md.** Done: both one-sided QA names, a2/b2 views on views now follow the type change, the `deleteGlobalField` rule and the dimension rows/privileges, and the a1 revalidation.
6. **nit - `RDB$FIELD_SOURCE_SCHEMA_NAME.NULL`.** Done in `modifyViewFieldSource` and in the new helper.

The review's other checks (r1 findings resolved, the `deleteGlobalField` rule, lifetimes, threads) needed no change. The rule's theory line stays a theory: only pre-SQL metadata puts validation, NOT NULL or a default on an `RDB$n`; I haven't built such a database.

## Re-run of the review's scripts (embedded, `/private/tmp/claude-501/s/708443145185/scratchpad/rv3/`, slot s4)

| Script | round 1 (vsd2-gate) | round 2 (s4) |
|---|---|---|
| `a1big`, `a1tof` | format outdated | 9000000000 |
| `fn` | function format outdated, trigger ok | both 9000000000 |
| `procview` | `VP.O` on RDB$1 | `VP.O` on `D`, reads 9000000000, 0 unused |
| `param2` | RDB$1 kept | RDB$1 gone, parameters on `D` |
| `self`, `xschema`, `ctx`, `dflt` | ok | same output |
| `b1tof` | ok | ok |
| `a2tof`, `b2tof`, `vproc` | format outdated | format outdated (pre-existing, master the same) |

## Red / green on `427c899009`

`test.py`, 29 cases (8 new: the a1 procedure, `type of column` procedure and function in the same attachment, the a2 view on view, a view over a procedure (reads, field source, no leftover after ALTER PROCEDURE), parameters typed on a view column): master (slot m) **2/29**, fix **29/29** - [red](red-2026-12-07.md), [green](green-2026-12-07.md). On the round-1 build (`phoenix-engines/vsd2-gate`) it's 23/29: the three same-attachment cases and the three view-over-procedure/parameter cases fail. The a2 view-on-view case passes on round 1 (that was already fixed) and fails on master. The A1 cases run the procedures and the function once before the ALTER, so the attachment has them loaded: without that, round 1 passes too (measured), which is how the review's scripts differ from my first try.

Unit tests (`make run_tests`, slot s4): all three suites "No errors detected".

## firebird-qa tests

Branch `fix/view-shared-domain-tests` on andrevanzuydam/firebird-qa, tip `b3bb7e81` (pushed, no PR). `core_6135` now uses a BIGINT domain (the reporter's is INTEGER; the type has to change for the format to move), inserts 9000000000, and runs `some$proc` and `some$func` before and after the ALTER in the same isql session.

`QA_SRC=/Users/mac/projects/firebird-qa-wt/view-domain qa.sh run <engine> vsd3-tests-<engine> tests/bugs/core_3060_test.py tests/bugs/core_4844_test.py tests/bugs/core_6135_test.py`:

| | master (vsd-m, `427c899009`) | round 1 (vsd2-gate) | fix (vsd3-gate) |
|---|---|---|---|
| core_3060 | FAILED (cannot delete DOMAIN) | PASSED | PASSED |
| core_4844 | FAILED (cannot delete DOMAIN) | PASSED | PASSED |
| core_6135 | FAILED (cannot delete DOMAIN, then overflow) | FAILED - `VIA_PROC`/`VIA_FUNC`: "Statement format outdated, need to be reprepared" | PASSED |

## firebird-qa full suite

Rerun because round 2 changed engine code. Default config, master and fix built from `427c899009`, side by side (master on the private copy `phoenix-engines/vsd-m` port 3207; fix on `vsd3-gate` port 3213; firebird-qa fork default checkout `bd487b6f`), logs `/Users/mac/projects/phoenix-qa-runs/logs/vsd3-full-{m,fix}.log`:

| | master | fix |
|---|---|---|
| Result | 80 failed, 2,971 passed, 181 skipped (46:06) | 81 failed, 2,970 passed, 181 skipped (46:06) |

Failing tests compared by name, both ways: 80 in common, none only on master.

- Only with the fix: `gh_8219` - a timing ratio (database creation time against a SHA512 loop, measured with two suites sharing the machine). Run alone it **fails on master too** (`vsd3-8219-vsd-m`: 1 failed) and on the fix: timing, nothing to do with views or domains. It's the same noise PRS.md notes for `fix/view-cycle` and #9280.

So no test fails because of the change. Round 1's `core_4880` and `core_3323` passed on both this time.

## Metrics and Carbonah

Our CLI client's metrics command refuses the `.epp` (GPRE blocks), so as in round 1 I measured the gpre output each build compiles, `temp/Release/dsql/DdlNodes.cpp`, from slot m (master `427c899009`) and slot s4 (fix), parse health 0.999 both. Carbonah 0.4.0 on the `.epp` and on the generated C++.

| `DdlNodes` (generated C++) | master | fix |
|---|---|---|
| Lines of code | 37,352 | 37,731 |
| Functions | 314 | 316 (+ `modifyViewFieldSource`, `replaceFieldSource`) |
| Total / average complexity | 3,123 / 9.95 | 3,134 / 9.92 |
| `CreateAlterViewNode::execute` complexity / lines | 96 / 697 | 97 / 693 |
| `AlterRelationNode::modifyField` complexity / lines | 56 / 699 | 56 / 666 |
| `modifyViewFieldSource`, `replaceFieldSource` | - | below the top list |
| Duplicate blocks / lines | 85 / 4,381 | 88 / 4,627 |
| Offenders (listed) | 20: 18 duplication, 2 complexity | 20: 18 duplication, 2 complexity |
| Carbonah, `.epp` and generated C++ | 0 findings | 0 findings |

The three extra duplicate blocks are the gpre message structs and `MODIFY` code of `replaceFieldSource`'s three FOR blocks (generated lines 18218-18324) and the `MODIFY` tail they share with `modifyViewFieldSource`; in the `.epp` they're three 12-line loops over three different tables, the same shape as `modifyField`'s own PRM and ARG loops. The listed offenders differ by one entry, a regrouping of pre-existing gpre code at generated line 15913 (`71 lines x 3` replaces `33 lines x 4` at 1399), outside the changed functions. No new complexity offender. (Round 1's pack reported 5 Carbonah warnings on the `.epp`; today 0.4.0 reports 0 on both master's and the fix's `.epp`, measured.)

## PR text

See [PR.md](PR.md).

## Issue comments

Drafted in [ISSUE-COMMENT.md](ISSUE-COMMENT.md), tip `26c58918bc`: #5140 and #6384 new, #3440 a follow-up to the correction posted 2026-12-07. All say "I'll send the pull request when the maintainers are ready for it" - Andre hasn't chosen to release this one.
