# 6.0 regression: foreign key type check skipped for a master table created in the same transaction

**Found:** 2026-12-07, by the close-out audit of #2709. **Reported as [#9414](https://github.com/FirebirdSQL/firebird/issues/9414)** on 2026-12-07; test `gh_9414_test.py` on our firebird-qa fork, branch `fix/fk-type-check-test`.

**Symptom (measured):** with `set autoddl off`, `create table m1 (id varchar(10) primary key); create table d1 (id integer references m1(id)); commit;` - [fkcheck.sql](fkcheck.sql):

| Build | Result |
|---|---|
| 3.0.14, 4.0.7, 5.0.4 (official Docker images) | refused: "partner index segment no 1 has incompatible data type" |
| master `427c899009` (6.0.0.2550) | accepted - D1 gets an INTEGER foreign key on a VARCHAR key |

**Cause (measured, bisected):** `b2833be6f4` refuses, `e19bbc7846` (Dmitry Yemanov, 2026-10-13, "Move the relation locks back to the permanent part of the relation") accepts. Both built in `phoenix-slots/s1`, same script, `old-red.sh ... master`.

**Where (read in source):** `StoreIndexNode` in `src/dsql/DdlNodes.epp` (~line 13623) now runs `IDX_check_master_types` only `if (const auto relVer = partnerRelation->getVersioned(tdbb, idx.idx_primary_relation, CacheFlag::AUTOCREATE))`; for a master table created earlier in the same uncommitted transaction `getVersioned` returns nothing, so the check is skipped silently. Before, the check ran unconditionally on `partnerRelation`.

**Side effect:** it masks #8714 on master (and is why our #2709 close-out looked right).

**Fix:** not attempted - the right call is asking the new metadata cache for the transaction's own (uncommitted) version, which is the author's design; proposed as an issue with a firebird-qa test.
