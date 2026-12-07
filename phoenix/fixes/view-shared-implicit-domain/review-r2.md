# Review r2 - fix/view-shared-implicit-domain (`8a489ad54c`, base `36fcb9c344`)

Issues: #5140 (CORE-4844), #3440 (CORE-3060), #6384 (CORE-6135). Reviewer, 2026-12-07.

Diff read: `git diff 36fcb9c344 origin/fix/view-shared-implicit-domain` (1 file, `src/dsql/DdlNodes.epp`, +65/-50). Merges clean onto today's upstream/master `54936f761c` (`git merge-tree`); nothing upstream touched `DdlNodes.epp` since `427c899009`. No upstream PR names 5140, 3440, 6384, CORE-4844, CORE-6135, `deleteGlobalField` or `modifyViewFieldSource`; all three issues are still open.

## What I ran

Embedded isql, fresh database per script. master = slot m (`427c899009`); fix = slot s4 (`427c899009` + this diff, the build green-2026-12-07 names), cross-checked on `phoenix-engines/vsd2-gate` (same result). `vsd-fix` (round 0) and `vsd-m` (master copy) as extra controls. Scripts and outputs: `/private/tmp/claude-501/s/708443145185/scratchpad/rv3/` (`run.sh <engine> <file>.sql`).

| Script | Path | master | fix |
|---|---|---|---|
| r1's `orphan_field`, `orphan_expr` | re-alter the dependent | (fails earlier) | 0 unused RDB$n |
| r1's `i6384`, `schema`, `v3440`, `coa`, `deep3`, `proc` | | fail | pass, `schema` now `S2.D` |
| `a2.sql` | ALTER COLUMN TYPE domain -> domain, view on view | v2 stays on `D1`, reading 9000000000 overflows | v2 on `D2`, reads 9000000000 |
| `xschema.sql` | view on view in another schema | cannot delete DOMAIN RDB$1 | all on `PUBLIC.D` |
| `ctx.sql` | join of two tables with the same column name | t2's column untouched | same |
| `dflt.sql` | SET DEFAULT, then TYPE bigint (b1) | ok | ok |
| `self.sql` | view with two columns on the same shared domain, altered one at a time | cannot delete DOMAIN RDB$2 | ok, 0 unused |
| **`a1big.sql`** | **no views**: `alter table t alter column f type d` (int -> bigint domain), a procedure that reads `t`, called in the same attachment | **9000000000** | **Statement format outdated, need to be reprepared** |
| **`a1tof.sql`** | same, procedure `returns (o type of column t.f)` | 9000000000 | **format outdated** |
| **`fn.sql`** | same, a PSQL function reading `t`; a trigger reading `t` | both 9000000000 | **function: format outdated**; trigger ok |
| `samesess.sql` | procedure over `v2` (view on view), same attachment | fails at commit (the bug) | views read 9000000000, **procedure: format outdated** |
| `reconn.sh` | same as above, call from a new attachment | - | ok (stale only in the attachment that ran the DDL; see finding 1 for SuperServer) |
| `a2tof`, `b2tof` | domain -> domain, domain -> internal, procedure | format outdated | format outdated (pre-existing) |
| `b1tof` | internal -> internal | ok | ok |
| `vproc.sql` | ALTER VIEW path, procedure over the view | format outdated | format outdated (pre-existing, not changed) |
| `procview*.sql` | view over a procedure whose output is `type of column t.f` | cannot delete DOMAIN RDB$1 | commits; view column left on RDB$1 (int) while the parameter moves to `D`; after ALTER PROCEDURE, RDB$1 is left orphaned |
| `param2.sql` | procedure with `type of column v1.f` (view column) | RDB$1 erased, the parameters point at a domain that no longer exists | RDB$1 kept, the parameters keep int |

## r1 findings

1. #6384 not fixed - **resolved** (`i6384` commits, reads 7 through view 2, every depth repointed), but the way case a1 now defers the erase causes finding 1 below.
2. Orphan after re-altering the dependent - **resolved** (0 unused on both scripts; the `self.sql` shape, two columns on one shared domain, also ends at 0).
3. Comment wording - **resolved**.
4. Schema name not set on repoint - **resolved** (`S2.D`, and `xschema.sql`).

On the author's reason for not taking r1's literal shape: **it holds.** The loop is shared by a1, a2 and b2; in a2/b2 the old source is a user domain other tables use, so "every row on the old source" is wrong there, and r1's shape (old implicit domain only) would have left a2/b2's views on views stale. Following the base-field chain fixes all three: `a2.sql` shows master leaving view 2 on the old domain (and overflowing) and the fix repointing it. One gap the chain walk has and r1's shape would not: views over a procedure (finding 2).

## Findings

### 1. blocker - case a1 no longer invalidates the procedures and functions that depend on the column (regression, no views needed)

DdlNodes.epp (branch) 11317-11321 and 11479-11480. Master erased the old implicit domain (`ERASE FLD`) **while `T.F` and its views still pointed at it**. VIO's erase of RDB$FIELDS (vio.cpp 2251-2256) calls `MET_change_fields`, which walks every `RDB$RELATION_FIELDS` row using that source (met.epp 575-700), posts `dfw_commit_relation` for each relation and `dfw_modify_procedure` / `dfw_modify_function` / `dfw_modify_trigger` with `dfw_arg_check_blr` for everything that depends on those fields. The fix now erases through `deleteGlobalField` **after** the `MODIFY RFR` has moved the column (and the views) to the new domain, so `MET_change_fields(RDB$n)` finds no rows and posts nothing, and the `RDB$RELATION_FIELDS` modify itself posts no dependent revalidation (vio.cpp 3574-3613: only `dfw_check_not_null`).

Measured: `alter table t alter column f type d` on a plain integer column, no views anywhere, then `select o from p` (or a function) in the same attachment: master returns the value, the fix fails with "Statement format outdated, need to be reprepared" (`a1big`, `a1tof`, `fn`, on s4 and vsd2-gate; round-0 `vsd-fix` and `vsd-m` pass). A new attachment works in embedded. Suspicion, not measured: with 6.0's shared metadata cache in SuperServer, other attachments holding the old procedure version may hit the same until it's reloaded. That's a common DDL statement, so it's a blocker. `test.py`, the three firebird-qa tests and the full suite don't catch it: none calls a procedure or function after the ALTER in the same attachment.

The same symptom already exists on master for a2 and b2 (`a2tof`, `b2tof`): changing a column's field source never revalidated its dependents; a1 and b1 escaped only because they touch RDB$FIELDS while the column still uses it. So the fix moves a1 into the broken bucket.

Smallest change that restores master's behaviour for a1: do what the erase used to do, at the point the erase used to be, before anything is repointed:

```cpp
if (wasInternalDomain)
{
	// Case a1: Internal domain -> domain.
	// Revalidate what depends on the fields using it now, as the erase used to;
	// the domain itself is deleted once the views on it are moved (CORE-6135).
	oldInternalDomain = origDom.dyn_fld_source;

	dsc schemaDesc, nameDesc;
	schemaDesc.makeText(oldInternalDomain.schema.length(), CS_METADATA,
		(UCHAR*) oldInternalDomain.schema.c_str());
	nameDesc.makeText(oldInternalDomain.object.length(), CS_METADATA,
		(UCHAR*) oldInternalDomain.object.c_str());
	MET_change_fields(tdbb, transaction, &schemaDesc, &nameDesc);
}
```

It touches the same relations master's erase touched (the table and every view sharing RDB$n), so no new `SCL_alter` checks. Don't do it for a2/b2 (the old source there is a user domain; `MET_change_fields` on it would bump and permission-check unrelated tables). The root fix - revalidate a field's dependents in VIO when `RDB$FIELD_SOURCE` of an `RDB$RELATION_FIELDS` row changes - would also cure a2/b2, but it's a separate, pre-existing bug: search PRS.md/LOG.md and upstream for it and report it on its own.

Add to `test.py` and to firebird-qa `core_6135_test.py`: a procedure (and a function) reading the column, called after the ALTER in the same isql session; red on the fix today, green on master and after the change.

### 2. should-fix - a view over a procedure whose output is `TYPE OF COLUMN t.f` is left on the old domain

DdlNodes.epp (branch) 852: `modifyViewFieldSource` follows `VCT_TABLE` and `VCT_VIEW` contexts only. The `PRM` loop (11445-11457) moves `p.o` (`type of column t.f`) to the new domain, but a view `select o from p` shares RDB$n through the parameter and is not moved. Master fails the commit ("cannot delete DOMAIN RDB$1", the #6384 symptom by another road); the fix commits and leaves the view column on RDB$1 (old type) while the procedure returns the new one; `deleteGlobalField` keeps RDB$1 because the view still uses it; a later ALTER PROCEDURE repoints the view (DdlNodes 3442-3460) and leaves RDB$1 orphaned (`procview.sql`: 1 unused). Turning a hard error into a stale type plus an orphan isn't better.

Either: after the `PRM` loop, repoint the views over each changed parameter and recurse (the same helper with a `VCT_PROCEDURE` entry point keyed on the procedure name and parameter name), or, for a1 only, after `modifyViewFieldSource` repoint any `RDB$RELATION_FIELDS` row still on `oldInternalDomain` (in a1 everything on RDB$n derives from `t.f`; this is r1's shape, as a complement and not a replacement). Or, at the least, list it under "Not covered" in PR.md.

Related, for the PR text: parameters declared `type of column v1.f` (on a view over the column) aren't repointed either; master erased RDB$1 under them (they pointed at a domain that no longer existed, `param2.sql`), the fix keeps RDB$1 so they keep the old type. An improvement, still stale; worth one line.

### 3. should-fix - firebird-qa tests are marked `>=3.0` for a fix that only goes into 6.0

`tests/bugs/core_3060_test.py`, `core_4844_test.py`, `core_6135_test.py` on `fix/view-shared-domain-tests` (`22e6a9f6`): `@pytest.mark.version('>=3.0')`, and core_3060's own NOTES confirm the bug on 3.0.14, 4.0.7 and 5.0.4. Run against 3/4/5 they fail. Use `>=6.0` (widen only if the fix is backported), and add "Checked on 6.0.0.xxxx-<fix>" to NOTES once there is a build. Add finding 1's same-session procedure call to `core_6135`.

### 4. nit - the recursion runs for every ALTER COLUMN, not just a type change

DdlNodes.epp (branch) 11474: `modifyViewFieldSource` is called for SET/DROP DEFAULT, identity options and the in-place b1 case too, rewriting every view column at every depth to the value it already has. The old one-level loop did the same, so it's not new, but now it's recursive with a fresh request compiled per level. Call it only when the source changed (`newDomainName.object.hasData() && newDomainName != origDom.dyn_fld_source`, i.e. a1, a2, b2). `AutoRequest` (not `AutoCacheRequest`) is right here, since the request is reentered by the recursion.

### 5. nit - PR.md

- "81 failures each, the same tests apart from one timing ratio (`core_4880`)": REVIEW.md shows two differences (`core_4880` fix-only, `core_3323` master-only, passes on both alone). Name both.
- Say that ALTER COLUMN TYPE domain -> domain and domain -> type now also move views on views (before, view 2 kept the old domain and overflowed on a wider value, `a2.sql`). That's a behaviour change a reviewer will want to see.
- One line on the `deleteGlobalField` rule (next section) and that it now also removes the dimension rows and privileges the bare `ERASE FLD` left.
- After finding 1: say the a1 path still revalidates dependents as before.

### 6. nit - `RDB$FIELD_SOURCE_SCHEMA_NAME.NULL`

DdlNodes.epp (branch) 860-861: `modifyField`'s own `MODIFY RFR` sets `.NULL = FALSE` before the `strcpy` (11407-11412); the helper doesn't. Harmless in ODS 14 views (never NULL), but match the surrounding code.

## The claimed behaviour change (implicit domain with validation / NOT NULL / default now kept)

Right, and the change a core developer would accept. The `VALIDATION_SOURCE MISSING AND NULL_FLAG MISSING AND DEFAULT_SOURCE MISSING` rule is in the InterBase import (`delete_gfield_for_lfield`, dyn_del.epp in 2.5, here since `6681f4852e`, 2001) and is what DROP TABLE, DROP VIEW and ALTER TABLE DROP column (`deleteLocalField`, branch 7343) already apply; one rule for "drop a column's implicit domain" beats a second, stricter-erasing one in a single path. Since IB4, SQL DDL puts column NOT NULL and DEFAULT on `RDB$RELATION_FIELDS` and CHECK in a table constraint, so only pre-SQL (gdef-era) metadata carries them on an RDB$n; there the domain stays as an unused row with a unique generated name - clutter, no conflict. It's a theory (not measured), and labelled so in REVIEW.md; PR.md should carry the one line.

## The other checks

- **Every path / lifetimes:** no attachments, contexts or open/close pairs. Recursion depth is bounded by view nesting (no cycles possible). Each level's `AutoRequest` is released on unwind; an exception rolls back under the node's savepoint. `fb_assert(wasInternalDomain)` in the view path is gone with its loop; nothing a debug build would object to.
- **Threads:** the "still used" check in `deleteGlobalField` runs in the DDL transaction, as DROP VIEW's does. Finding 1's SuperServer concern is the only cross-attachment state touched.
- **Behaviour change / firebird-qa:** full suite on fix vs master shows no new failure (REVIEW.md), which is also why finding 1 got through. a2/b2 views on views now follow the type change (improvement, say so).
- **Style:** helper, naming, `QualifiedName`, reuse of `deleteGlobalField` all read like the file. Comments fine.
- **Test:** `test.py` 21 cases, red 2/21 on master, green 21/21 on the fix (red/green files match PR.md's "19 fail"). Missing: finding 1's same-session procedure/function call, an a2 view-on-view case (`a2.sql`: red on master, green on the fix), finding 2's view over a procedure.
- **Upstream:** not fixed, no PR.

VERDICT: merge after fixes
