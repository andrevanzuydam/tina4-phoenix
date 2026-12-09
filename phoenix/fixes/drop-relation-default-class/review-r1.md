# Review r1 - drop-relation-default-class (fix/drop-relation-default-class, #6868, #8002)

Net diff: 7 lines in `src/dsql/DdlNodes.epp`, `DropRelationNode::execute`, inside the `drq_e_relation` loop right after the relation's own `RDB$SECURITY_CLASS` is deleted: also delete `R.RDB$DEFAULT_CLASS` when it starts with `DEFAULT_CLASS` ("SQL$DEFAULT").

## What I checked

- **Diagnosis, on the master engine** (phoenix-slots/m, embedded isql): fresh DB, `create table` + `create view` + `create global temporary table`, commit, drop all three, commit. RDB$SECURITY_CLASSES 562 -> 568 -> 565 (3 left, the three `SQL$DEFAULTn` rows of the dropped relations); RDB$USER_PRIVILEGES 1261 -> 1276 -> 1261 (clean); no implicit `RDB$n` domains left. So on master the whole remaining residue of #6868/#8002 is exactly the default class, and the change targets it.
- **Where the default class comes from**: `grant.epp` `define_default_class()` names it `SQL$DEFAULT<gen>` from its own generator and stores it in RDB$RELATIONS.RDB$DEFAULT_CLASS of exactly one relation (asserts `package.isEmpty()`, so packaged tables never get one). Not shared between relations; met.epp/scl.epp only read it, per-field classes use `SQL$GRANT` names and are deleted in the RFR loop already. Deleting it with its relation can't break another object.
- **Every path to a dropped relation** goes through `DropRelationNode::execute`: DROP TABLE/VIEW, RECREATE, GTT, packaged private tables (`PackageNodes.epp` `dropItem<DropRelationNode>` ~1538/1803, no default class there anyway), DROP SCHEMA CASCADE (`DdlNodes.epp:19137`). All covered.
- **Lifetimes/requests**: `deleteSecurityClass` uses its own cached `drq_e_class` request, already called the same way two lines above inside the same FOR; a second call per iteration is fine. All in the DDL transaction, so rollback undoes it. Nothing for fb_assert to object to.
- **NULL / legacy names**: NULL checked; the prefix check leaves any non-`SQL$DEFAULT` (legacy GDML / hand-made) default class alone, mirroring the `SQL$` guard on the line above. Old-ODS and restored databases keep `SQL$DEFAULTn` names (gbak restores the name as is), so they're handled too.
- **Threads**: the attachment's security class cache (`SCL_get_class`) may still hold the dropped name; harmless, names are generator-numbered and never reused.
- **Upstream**: no PR or commit for #6868/#8002 (searched by number, `DropRelationNode`, `RDB$DEFAULT_CLASS`, `SQL$DEFAULT`). The RDB$USER_PRIVILEGES half of #8002 (implicit-domain USAGE grants, the "dead privileges on domains RDB$1/RDB$2" comment) was fixed by #8937 (issue #8881), merged to master 2026-03-10 and backported to v5.0 (`09bcb056bc`). GH-6866 (`9ed8645d5b`) fixed procedures/functions the same way and its QA test defers tables/views to "the test for GH-6868", which doesn't exist yet.
- **firebird-qa**: `functional/basic/db/test_26.py` lists RDB$SECURITY_CLASSES of a new database (unchanged by this); `bugs/gh_6866_test.py` covers procs/functions/packages only. Nothing pins the leaked rows.

## Findings

1. **should-fix** - `phoenix/fixes/drop-relation-default-class/PR.md`: the PR says the RDB$USER_PRIVILEGES half "doesn't reproduce on master" and "I didn't find anything to change there". Accurate, but a reviewer will ask why. Say it was fixed by #8937 (#8881, also in v5.0), so #8002 is fully closed by the two together; and keep "Also fixes #8002" only with that sentence. For a v4.0/v5.0 backport, note the privileges half there depends on #8881's backport (v5 has it; v4 I didn't find it).

2. **should-fix (firebird-qa, separate PR)** - no `tests/bugs/gh_6868_test.py`. `gh_6866_test.py` explicitly promises it. Model it on gh_6866: store counts of RDB$SECURITY_CLASSES and RDB$USER_PRIVILEGES in context variables, create/drop a table, a view, a GTT and an external table (#8002's case; needs ExternalFileAccess, or skip it), commit, and print "Number of rows ... was not changed". `min_version='6.0'` unless backported.

3. **nit** - `src/dsql/DdlNodes.epp:12111-12116` (branch). A core developer would probably write it in the same shape as the line above: either the same `SQL_SECCLASS_PREFIX, SQL_SECCLASS_PREFIX_LEN` guard (a default class always starts with `SQL$`) or keep the stricter `DEFAULT_CLASS` check - both are correct; the stricter one is fine. The trailing `- #6868` in the comment is uncommon in this file (the GH-6866 fix put the number in the commit, not the code); suggest:

   ```cpp
   		// Delete the default security class for the relation's columns too
   		if (!R.RDB$DEFAULT_CLASS.NULL &&
   			!strncmp(R.RDB$DEFAULT_CLASS, DEFAULT_CLASS, strlen(DEFAULT_CLASS)))
   		{
   			deleteSecurityClass(tdbb, transaction, R.RDB$DEFAULT_CLASS);
   		}
   ```

4. **nit** - `phoenix/fixes/drop-relation-default-class/test.py`: red on master (4/5 fail), green on the fix, and the "other table keeps its grants/default class" case guards against over-deletion - good. It only counts RDB$SECURITY_CLASSES; adding an RDB$USER_PRIVILEGES "back to baseline" check per case would make it the issue's own script and would catch a regression of #8937 in the same run. A case with a column-level grant (`grant update (x)`, creates `SQL$GRANTn`) on a table that's then dropped is half-covered by table-with-grants; fine as is.

No blockers. The change is the smallest complete fix, covers every drop path, and can't delete anything still in use.

VERDICT: merge after fixes
