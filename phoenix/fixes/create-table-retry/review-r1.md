# Review r1 - create-table-retry (`fix/create-table-retry`, `531065b604`, #4067)

Net diff: one hunk in `CreateRelationNode::execute` (src/dsql/DdlNodes.epp:9996-10014 on the branch). Base `36fcb9c344`; upstream master has moved 5 commits since, none touching DdlNodes.epp, met.epp, vio.cpp, Relation.cpp, CacheVector.h or dfw.epp.

## What the change does, checked against the source

- The new cache version is first made in `beforeInsertRelation()` (src/jrd/SystemTriggers.epp:1566-1596): the STORE into RDB$RELATIONS calls `MetadataCache::newVersion<Cached::Relation>(tdbb, relId)`. Storing RDB$RELATION_FIELDS rows later adds nothing (vio.cpp:4590 -> `RelationPermanent::newVersion` -> `isAvailable()` == MODIFIED). `relation` in `execute()` is only set at DdlNodes.epp:9966, so any throw between the STORE and line 9966 left that NOCOMMIT element in the cache while the savepoint undid the rows.
- In the catch, `jrd_rel::getIdByName()` reads through `getMetaTransaction()`, which borrows the user transaction's number (Attachment.cpp:900-914), and the catch runs before `AutoSavePoint`'s destructor (it is declared outside the `try`, DdlNodes.epp:9748). So the row is still visible and the id is found. Correct.
- `CacheElement::rollback()` (CacheVector.h:895-905) drops this transaction's uncommitted entries and, with the list empty, releases locks and cleans the element up - the same thing the existing `if (relation)` branch does, minus `DPM_delete_relation`, which is right because `DPM_create_relation` (line 9977) can't have run when `relation` is null.
- The posted `dfw_commit_relation` work is savepoint-scoped (`DFW_delete_deferred`, Savepoint.cpp:468), so nothing is left behind there.
- Debug build: `ListEntry::rollback`'s `fb_assert(entry->traNumber == currentTran)` (CacheVector.h:403) holds - the entry was made by this transaction in this statement.
- Released 5.0.4 (old-red.sh, embedded): `set autoddl off; create table t (id int, x unknown_domain); create table t (id int primary key); commit; insert ...` works (count 1). On 4.0.7/5.0.4 the issue's "record too big" error is raised at commit, not at the CREATE. So the crash this fixes is a master-only regression from the new metadata cache.

## Findings

### should-fix 1 - the explanation (code comment and PR text) names the wrong mechanism
DdlNodes.epp:9998-10000 and PR.md paragraph 3 say the stale version comes from "storing the privileges and fields" and that "the next CREATE TABLE in this transaction gets the same id and finds it".
- The version is made by the RDB$RELATIONS STORE itself (`beforeInsertRelation`, SystemTriggers.epp:1592), before privileges or fields.
- The retry very likely does not get the same id: `RelationNode::generateRelId` (DdlNodes.epp:6794ff) advances `RELATIONS_GENERATOR` with `DPM_gen_id(tdbb, RELATIONS_GENERATOR, true, relId + 1)`, which the savepoint does not undo. The retry finds the stale element **by name**: `RelationPermanent::newVersion(tdbb, name)` (Relation.cpp:891) -> `CacheVector::lookup()` (CacheVector.h:1250-1278) walks the elements, matches `nameIs(name)` on the stale one, and `getEntry()` returns its NOCOMMIT entry for this transaction. The test case `other-table-between` (crash on master: fail `t`, create `u`, create `t`) fits the name lookup, not id reuse. (Suspicion on the exact crash site - I didn't run a debugger - but the id claim is contradicted by the generator code.)
- Concrete change: comment along the lines of
  `// Storing RDB$RELATIONS (beforeInsertRelation) has already put a new version in the cache.`
  `// The savepoint undoes the rows but not the cache, so roll it back here or the next`
  `// CREATE TABLE of this name in the transaction finds the stale element by name.`
  and the same correction in PR.md. A core developer will check this against `generateRelId` first.

### should-fix 2 - a throw inside `rollback()` sends the catch into the pages-cleanup branch
DdlNodes.epp:10003-10013. The lookup is assigned to `relation`, which is reset to `nullptr` only after `rollback()` returns. If `rollback()` (its `releaseLocks()`/`cleanup()`) throws, the empty catch swallows it and `relation` is still set, so the following `if (relation)` block runs `getVersioned(NOCOMMIT)` (may be null: `fb_assert` in debug, null deref at `newVersion->getPages()` in release) and `IDX_delete_indices`/`DPM_delete_relation` on a relation whose pages were never created. Unlikely, but it's the exception path, and keeping the found element in a local removes it and reads simpler:

```cpp
	catch (const Exception&)
	{
		if (!relation)
		{
			// comment from should-fix 1
			try
			{
				if (const auto id = jrd_rel::getIdByName(tdbb, name))
				{
					if (const auto perm = MetadataCache::getPerm<Cached::Relation>(tdbb, *id, CacheFlag::MINISCAN))
						perm->rollback(tdbb);
				}
			}
			catch (const Exception&)
			{}	// keep the original error
		}
		else
		{
			... existing block unchanged ...
		}
```

(`std::optional` converts to bool in the `if`, so the C++17 init-statement isn't needed; upstream uses it only ~10 times in jrd/dsql.)

### nit 1 - a narrow gap the lookup can't see
If the RDB$RELATIONS STORE fails after `beforeInsertRelation` has run (any later error in the store itself), the row isn't there and `getIdByName()` finds nothing, so the version still leaks. `DYN_UTIL_check_unique_name` (line 9754) covers the obvious duplicate, so I found no reachable case; worth one line in the PR's "what it doesn't cover", not code.

### nit 2 - sibling: CREATE VIEW has no catch at all
`CreateAlterViewNode::execute` (DdlNodes.epp:12330-12950) stores RDB$RELATIONS (line 12434, same `beforeInsertRelation` version) and has no `catch` that rolls the cache back. A CREATE VIEW that fails after that store under AUTODDL OFF, followed by a CREATE VIEW/TABLE of the same name, likely hits the same stale-element-by-name problem. Suspicion - not reproduced. Worth one isql case before posting; if red, either fix it in the same PR or name it as a follow-up.

### nit 3 - root cause vs. symptom
The general problem is that metadata-cache versions made under a savepoint aren't undone when the savepoint is (only `DFW_delete_deferred` is). Each DDL node patches it in its own catch (functions DdlNodes.epp:2049, procedures 3164, drop relation 12267, this one). The change follows that existing pattern, which is the right size for a bug-fix PR; say in the PR that it follows the per-node pattern so the reviewer doesn't ask "why not in Savepoint".

### nit 4 - red and green on different bases
red-2026-12-05.md is on `9ee1900666`, green on `36fcb9c344` (2 commits later, no relevant files). Rerun red on `36fcb9c344` (the branch's merge-base) so the pair is clean.

### nit 5 - PR text: say it's master-only
5.0.4 doesn't crash (see above), so: "master only (new metadata cache); 5.0 not affected, no backport". Also note the issue's original 2.5 symptom (error at CREATE, then "cannot create index") isn't what 4.0/5.0 do (error at commit), so "Fixes #4067" covers the issue's script on master; that's fine, but say it.

## Test
`phoenix/fixes/create-table-retry/test.py` - isql, embedded, AUTODDL OFF, one DB per case, and it checks the table actually works afterwards (insert, duplicate refused, count). Red 7/12 on master, green 12/12 with the change. Good coverage: issue case, several failure kinds, two failures, other table in between, RECREATE, GTT, controls. Missing: a CREATE VIEW case (nit 2). firebird-qa has no test for issue 4067 (CORE-3719; `bugs/core_4067_test.py` is a different issue) - a new `tests/bugs/gh_4067_test.py` with the issue's script under `set autoddl off` is needed for upstream.

## Upstream
No upstream PR for #4067 / CORE-3719 / this code path (`CreateRelationNode`, `beforeInsertRelation` searches: only #9121, closed, unrelated external-file validation). The issue is open; no fix on upstream/master.

VERDICT: merge after fixes
