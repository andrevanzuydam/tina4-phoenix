# Review r1 - fix/view-shared-implicit-domain (`a04b9a033c`, base `36fcb9c344`)

Issues: #5140 (CORE-4844), #3440 (CORE-3060), #6384 (CORE-6135). Reviewer, 2026-12-07.

Diff read: `git diff 36fcb9c344 origin/fix/view-shared-implicit-domain` (+7/-2, `src/dsql/DdlNodes.epp`, `CreateAlterViewNode::execute`, field branch of a modified column). Upstream/master `a2a5bd19d0` still has the old `ERASE FLD` at DdlNodes.epp:12736.

## What I ran

Embedded isql, fresh database per script. "master" = slot m (`427c899009`), "fix" = `/Users/mac/projects/phoenix-engines/vsd-fix` (the branch build the green log names). Slot s3 has the patch in its tree but its build failed (`s3-build.log`: BUILD-FAILED, only `libEngine137.dylib`), so I didn't use it. Scripts and outputs: `/private/tmp/claude-501/s/708443145185/scratchpad/rv/` (`run.sh <engine> <file>.sql`, outputs `<file>.m.out`, `<file>.vsd.out`).

| Script | Path it probes | master | fix |
|---|---|---|---|
| `v3440.sql` | #3440 verbatim, autoddl off, ALTER VIEW pair | cannot delete DOMAIN RDB$3 | commits, both views at original source |
| `coa.sql` | CREATE OR ALTER VIEW, #5140 shape | cannot delete DOMAIN RDB$2 | commits, l2 reads 3 |
| `deep3.sql` | 4-level chain l1..l4, alter l1 expression -> column | cannot delete, "3 dependencies" | commits, l4 reads 7, 0 orphans |
| `union3.sql` | UNION column, 3-level chain | cannot delete, "2 dependencies" | commits |
| `proc.sql` | l1 expression -> `select o from p`, then ALTER PROCEDURE output type | cannot delete DOMAIN RDB$2 | commits, l2 reads 5 then 6, 0 orphans |
| `proc2.sql` | l1 over procedure -> expression -> procedure again | ok | ok |
| `e2e.sql` | expression -> expression of another type, dependent shares the domain (in-place MODIFY FLD) | ok, l2 sees varchar(8) | same |
| `recreate.sql` | RECREATE VIEW l1 with l2 on it | cannot delete TABLE L1 (expected: RECREATE is drop + create) | same |
| `orphan_field.sql` | after the fix, re-alter the dependent l2 to another plain column | (unreachable: fails earlier) | **1 orphan RDB$n left** |
| `orphan_expr.sql` | after the fix, re-alter l2 to an expression | (unreachable) | **1 orphan RDB$n left** |
| `i6384.sql` | #6384 verbatim: ALTER TABLE ALTER COLUMN TYPE domain under two chained views | cannot delete DOMAIN RDB$1 | **same failure** |
| `b1.sql` | ALTER TABLE ALTER COLUMN TYPE bigint (internal -> internal) under two views | ok | ok |
| `schema.sql` | ALTER TABLE ALTER COLUMN TYPE `s2.d` (domain in another schema) under a view | v1 points at `PUBLIC.D` (doesn't exist) | same |

So: #5140 and #3440 are fixed on every view path I could build (ALTER, CREATE OR ALTER, any depth, UNION, views over procedures). RECREATE VIEW isn't affected (it can't drop a view with dependents, on master or the fix). #6384 is not fixed.

## Findings

### 1. should-fix - #6384 is a sibling path the change leaves alone; don't claim it as fixed

`AlterRelationNode::modifyField`, upstream/master DdlNodes.epp:11284-11285 (branch 11284-11285):

```
// Case a1: Internal domain -> domain.
ERASE FLD;
```

erases the table column's implicit RDB$n when `ALTER TABLE ... ALTER COLUMN ... TYPE <domain>` runs. Further down, upstream/master 11440-11458, it repoints dependent view columns to the new domain - but only views with a `VCT_TABLE` context on this table, one level:

```
VRL.RDB$CONTEXT_TYPE EQ VCT_TABLE AND ... RFR2.RDB$BASE_FIELD = field->fld_name.c_str()
...
strcpy(RFR2.RDB$FIELD_SOURCE, RFR.RDB$FIELD_SOURCE);
```

A view on that view (`some$view2`) inherited the same RDB$n through view1 and isn't repointed, so the commit-time check fails. Same mistake (an implicit domain erased while a view-on-a-view still holds it), different node, and a different remedy: here the column's type really changes, so leaving view2 on the old domain (what the #5140 fix does) would leave it on a stale type. It needs repointing, transitively.

Recommendation: fix it in the same branch as a second commit, because the three issues are one family and a reviewer of the #5140 PR will ask about the ALTER TABLE path (#6384's own commenter links the two). Shape of the smallest change:

- replace the `VCT_TABLE` one-level loop with one that repoints every `RDB$RELATION_FIELDS` row whose `RDB$FIELD_SOURCE_SCHEMA_NAME`/`RDB$FIELD_SOURCE` equal the old implicit domain and whose `RDB$BASE_FIELD` is not missing (an implicit domain of a table column is only ever shared by view columns derived from it, at any depth), setting both `RDB$FIELD_SOURCE` and `RDB$FIELD_SOURCE_SCHEMA_NAME`;
- move case a1's `ERASE FLD` after that loop as `DropRelationNode::deleteGlobalField(tdbb, transaction, origDom.dyn_fld_source)`, so it can't erase a domain something still uses.

Suspicion to check when writing it: whether the indirect views need `dfw_commit_relation`/format work posted (the existing one-level loop posts none for view1 either; `b1.sql` passes with in-place changes, which proves nothing for a repoint).

If it stays out of this change, take #6384 out of the PR's "fixes" and say plainly the ALTER TABLE path is a separate fix.

### 2. should-fix - the fix leaves an orphan implicit domain when the dependent view is re-altered

DdlNodes.epp (branch) 12716-12745. After the fix, the dependent view's column keeps the old RDB$n. If that view is later altered (to another column, or to an expression), neither branch removes it: both FOR loops only look at the column's domain when `RFL.RDB$BASE_FIELD MISSING`, and the dependent's column has a base field. Measured: `orphan_field.sql` and `orphan_expr.sql` leave 1 unused `RDB$n` (with a stale `RDB$COMPUTED_BLR`) on the fix; nothing removes it afterwards, gbak carries it forever. Only DROP VIEW (via `deleteGlobalField`) cleans up. The PR text's "dropping it later removes it" is accurate; the triage note's "or re-altering test2_view" isn't.

Concrete change - make the cleanup unconditional on the column's old source, for both branches:

```cpp
if (relField)	// modifying a view
{
	// remember the column's current field source before it's repointed
	QualifiedName oldSource;  // read RFL.RDB$FIELD_SOURCE(_SCHEMA_NAME) for (name, fieldStr), no BASE_FIELD filter
	...
	fieldDefinition.modify(tdbb, transaction);

	// erases it only if it's an unused implicit domain - CORE-4844
	DropRelationNode::deleteGlobalField(tdbb, transaction, oldSource);
}
```

One read of the column's field source before the `if (field)` split, and one `deleteGlobalField` after each `fieldDefinition.modify`. In the expression branch the domain modified in place is still used, so `deleteGlobalField` leaves it. This also drops the need for the `oldDomain` capture inside the existing FOR. Add an orphan-count case after re-altering the dependent to `test.py`.

### 3. nit - comment wording

DdlNodes.epp (branch) 12716-12718: "delete its domain once the field has left it - unless a field of another view still uses it, as a view on this one does - CORE-4844." Two dashes in one sentence; core comments are plainer and the issue reference goes on its own: `// If the old field was an expression, delete its implicit domain after the field leaves it, unless another view's field still uses it (CORE-4844).` If finding 2 is taken, the comment moves with the code.

### 4. nit (outside this change) - one-level repoint in modifyField doesn't set the schema name

upstream/master DdlNodes.epp:11456 sets `RFR2.RDB$FIELD_SOURCE` but not `RFR2.RDB$FIELD_SOURCE_SCHEMA_NAME`. Measured (`schema.sql`, master and fix): `alter table t alter column f type s2.d` leaves view `V1` on `PUBLIC.D`, which doesn't exist. A 6.0-only schema bug. If finding 1 is fixed in this branch, the rewritten loop fixes this too; say so in the PR. Search PRS.md/LOG.md and upstream before calling it unreported.

## The other checks

- **Every path / lifetimes:** no attachments, contexts or open/close pairs. `AutoRequest request2` is the same as before. `deleteGlobalField` uses its own cached request `drq_e_l_gfld`, already called from `deleteLocalField` (branch 7310) and DROP VIEW (12063) inside DDL savepoints, so it's safe here; a failure later rolls back under the node's `AutoSavePoint`. `fb_assert(wasInternalDomain)` is unchanged and still holds (a view column with no base field always has an implicit domain), so a debug build won't object.
- **Threads:** the "still used" test runs in the DDL transaction, the same race window DROP VIEW already has; a concurrent CREATE VIEW on the dependent takes the same RDB$n, which then just stays. No new state shared.
- **Behaviour change:** an implicit domain can now outlive the view that created it while a dependent uses it. No firebird-qa test names #5140/#3440/#6384 or CORE-4844/3060/6135, and none expects "cannot delete DOMAIN RDB$" for views (grepped `/Users/mac/projects/firebird-qa/tests`). The branch's 190-test view subset matches master (PR.md).
- **Style:** apart from 2 and 3, it reads like the file: `QualifiedName`, `hasData()`, reuse of `DropRelationNode::deleteGlobalField` rather than a new helper. Good.
- **Test:** `test.py` (9 cases) is red 7/9 on master, green 9/9 on the fix, isql + gbak, fresh database per case. It lacks: #3440's script (measured green above, add it), a 3+ level chain, a view over a procedure, the orphan check after re-altering the dependent (would be red today, finding 2), and #6384 if it's claimed. firebird-qa test needed for upstream: `tests/bugs/core_4844_test.py` (`isql_act`, `>=3.0`), plus `core_3060` (or both shapes in one file); there's none today.
- **Upstream:** no PR mentions 5140, 3440, 6384, CORE-4844/3060/6135 or `deleteGlobalField`; upstream/master still erases at 12736. hvlad (2018, #5140) said "no quick solution" and suggested a workaround, so no competing design on record; still worth one line in the PR on why keeping the shared domain on the dependent is right (it has the same type, since the dependent is a plain reference).

VERDICT: merge after fixes
