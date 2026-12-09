# Review r1 - column-security-class-cache (#5392 / CORE-5108)

Branch `origin/fix/column-security-class-cache` (92f3f9831c) on upstream 36fcb9c344. Net diff: one file, `src/jrd/Statement.cpp`, a new static `currentSecurityName()` and three call sites in `verifyAccess` (routine access lists, the statement's own list) and `verifyTriggerAccess`.

## What the change does, checked against the source

- A column without its own class carries `RDB$DEFAULT_CLASS` in `fld_security_name` (met.epp `RSR_field_id` / `RSR_field_name` / end of scan), and `FieldNode` posts exactly that name into the access list (ExprNodes.cpp ~6902, `CMP_post_access(..., field->fld_security_name, ..., obj_column, ...)`).
- The first column-level GRANT gives the column an `SQL$GRANTnnn` class in `save_field_privileges` (grant.epp 762-947) and calls `ensure_relation_reload()`, so the relation gets a new version whose field carries the new class. Cached procedure/trigger statements keep the old access list naming the default class, which never receives the column grant - the reported failure.
- The field ACL is started from the relation ACL (`Acl field_acl(relation_acl)`), so switching a check from the default class to the column's own class cannot drop a table-level privilege. The fix makes a cached request check exactly what a fresh compile would check. No widening: the new class only holds what was granted on the table or the column.
- Relation and schema classes are fixed at creation, so `obj_column` is the only access type whose class moves; the other `acc_security_name` uses are not siblings. `tra.cpp:4258` (blob access) and `scl.epp:1003` already read the current field. DSQL statement cache: `verifyCache` skips `verifyAccess` on a hit, but `dfw.epp:1454` purges the cache on DFW, and GRANT goes through DFW, so no stale verify there.
- Lookup failure paths fall back to the compiled name: relation gone (null), column dropped (`MET_lookup_field` -1), field slot null. No new exception paths beyond what `getVersioned(..., AUTOCREATE)` already does three times in the same function. No open/close pairs touched; nothing for fb_assert to object to.
- Threads: reads `rel_fields`/`fld_security_name` of the current relation version the same way `FieldNode` and `tra.cpp` already do; no new shared state.

## Findings

### should-fix 1 - comment split: `src/jrd/Statement.cpp:595-602`
The helper is inserted between `verifyAccess`'s header comment ("Check that we have enough rights to access all resources this request touches...") and `verifyAccess` itself, so that comment now sits on top of `currentSecurityName`'s own comment and reads as if it describes the helper. Move the helper (with its comment) above the existing "Check that we have enough rights" comment, leaving that comment directly over `void Statement::verifyAccess`.

### should-fix 2 - test check that is not red for the reason it names: `phoenix/fixes/column-security-class-cache/test.py` ("table-select-grant-after-compile")
On master it returns `1` (the SELECT succeeds); it is red only because `trigger-after-grant` failed earlier and never wrote 5. It is not an independent check of a table-level grant after compile. Either assert the SELECT on its own (`ok`/`denied`) and keep the value check separate, or rename it to what it measures. Also: the change touches the packaged-routine branch (`id_package`) and functions, and view columns (`acc_ss_rel_id`), none of which the test runs - add a packaged procedure, a PSQL function and a column through a view, each compiled before the grant.

### should-fix 3 - firebird-qa test needed for upstream
No QA test covers this (`grep core_5108 / gh_5392` in firebird-qa: nothing; `tests/bugs/core_5392_test.py` is the unrelated backout CORE-5392). Upstream will want `tests/bugs/gh_5392_test.py`: SYSDBA creates T and P, TEST runs P (denied), SYSDBA grants `update(i)`, TEST in a new attachment runs P (ok), plus REVOKE back to denied. The bug needs a shared metadata cache, so note in the test that it is meaningful on SuperServer/embedded (Classic recompiles per attachment and passes either way).

### nit 4 - type and condition style: `src/jrd/Statement.cpp:609-612`
`MET_lookup_field` returns `ElementBase::ReturnedId` (SLONG); storing it in `SSHORT` narrows. The declare-then-assign-in-condition `const jrd_fld* field; if (id >= 0 && (field = ...) && ...)` is not how the file writes it, and the line runs past 100 columns. Smaller and in the team's style:

```cpp
// A column's security class can change after the request was compiled: the first GRANT on
// the column gives it its own class instead of the table's default one (see #5392).
static MetaName currentSecurityName(thread_db* tdbb, const AccessItem& access)
{
	if (access.acc_type != obj_column || access.acc_col_name.isEmpty())
		return access.acc_security_name;

	if (const auto relation = MetadataCache::getVersioned<Cached::Relation>(tdbb,
			access.acc_name, CacheFlag::AUTOCREATE))
	{
		const auto id = MET_lookup_field(tdbb, relation, access.acc_col_name);
		const jrd_fld* const field = (id >= 0) ? MET_get_field(relation, id) : nullptr;

		if (field && field->fld_security_name.hasData())
			return field->fld_security_name;
	}

	return access.acc_security_name;
}
```

### nit 5 - issue reference: `src/jrd/Statement.cpp:599`
"CORE-5108" - the tracker is GitHub now; write "(see #5392)".

### nit 6 - cost and the design question to pre-empt in the PR text
Every `obj_column` item now costs a relation lookup by name plus a linear scan of `rel_fields` on each `verifyAccess` (compile, `jrd.cpp:4870`, DSQL cache verify miss). Small next to a compile, but a core developer may ask why not fix the cause instead: invalidate dependent routines/triggers from `save_field_privileges` when it first creates a column class (it already calls `ensure_relation_reload`), or give every column a class at creation (Roman's first idea in the issue - a metadata behaviour change). The PR text names #81 (reset the whole metadata cache) but not why re-resolving at check time beats invalidation. Add one sentence: a GRANT should not force recompiles of every dependent routine, and the stored class name is only a cache of a value the relation version already holds.

## Behaviour change
Intended only: requests compiled before a column's first GRANT now see that grant (and later REVOKEs, which already worked through the column class). PR text reports the 197 GRANT/REVOKE firebird-qa tests unchanged between master and the fix; I found no QA test pinning the old behaviour.

## Upstream
Not fixed on upstream/master (36fcb9c344 still passes `acc_security_name`). Only prior PR is #81 (red-soft, 2.5, different approach: `MET_clear_cache` via DFW on field-privilege change), closed 2025-02 by dyemanov as aimed at unsupported 2.5 - no design objection in its thread. No open duplicate.

VERDICT: merge after fixes
