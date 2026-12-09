# Review r1 - drop-column-check-cleanup (fix/drop-column-check-cleanup)

Net diff: one commit, 90196807b2, merge base 36fcb9c344. `src/jrd/SystemTriggers.epp`, `beforeDeleteRelationField`, request3: two conditions added to the `WITH` clause.

## What the change is

```
CHK.RDB$SCHEMA_NAME = RCL.RDB$SCHEMA_NAME AND
CHK.RDB$CONSTRAINT_NAME = RCL.RDB$CONSTRAINT_NAME
```

Without them the FOR joins RCL (every CHECK of the table) to CHK/DEP (the check triggers that read the dropped field) with nothing tying CHK to RCL. Every CHECK of the table matches as soon as one check trigger reads the field, and `ERASE RCL` removes them all. With them only the constraint that owns the trigger matches. Correct.

## Is it a regression, and from where

Yes, 6.0 only. The 5.0 BLR of `RDB$RELATION_FIELDS` trigger 23 (before delete), in `git show 9926ab88b4^:src/jrd/trig.h` lines 917-958, carries the join:

```
blr_eql,
   blr_field, 8, 19, 'RDB$CONSTRAINT_NAME',   // CHK
   blr_field, 7, 19, 'RDB$CONSTRAINT_NAME',   // RCL
```

9926ab88b4 ("Reimplement system triggers in C++/GDML code", 2024-08) dropped it when converting the trigger. The fix puts back what 5.0 had, plus the schema half of the key, which every other RCL/CHK join in the file uses (`afterDeleteRelationField`, `beforeDeleteTrigger`). No backport needed.

## Paths checked

- Two RDB$CHECK_CONSTRAINTS rows per CHECK (insert and update trigger): the same RCL row still matches twice, as it did before the fix and in 5.0's BLR. Nothing new.
- Check reading the dropped field and another field: request4 still raises `isc_cnstrnt_fld_del`; unchanged (test case `multi-column-check-blocks`).
- Column-level checks (`INTEG_n`), several checks on the dropped column, unrelated column dropped: covered by the test, logic sound.
- NOT NULL constraints: handled in `afterDeleteRelationField`, not touched.
- Packaged tables: return early at the top, unchanged.
- Threads: system-trigger work runs in the DDL transaction; no shared state beyond the cached request, whose BLR changes with the source. Nothing to add.
- gpre: a `//` comment inside a GDML `WITH` clause has precedent (`dfw.epp` around line 3306, `extract.epp` 1667), so it compiles.

## Findings

1. **should-fix** - `phoenix/fixes/drop-column-check-cleanup/ISSUE.md` and the `test.py` docstring name the wrong function. They say the code is in `afterDeleteRelationField`; the query and the fix are in `beforeDeleteRelationField` (SystemTriggers.epp:883-915). The issue goes upstream, so it has to point at the right place. Also say it is a regression from 9926ab88b4 and that 5.0's trigger 23 had the join. That tells the maintainers it's 6.0 only and needs no backport, and makes the patch obviously right.

2. **should-fix** - no firebird-qa test. Nothing in firebird-qa pins this (grep for `alter table ... drop <col>` alongside `check (` finds only core_1518 and gh_8799, neither about CHECK cleanup). Upstream will want a `bugs/gh_NNNN_test.py`, min_version 6.0, built from the issue script: two CHECKs, drop the column one reads, show that the other is still in RDB$RELATION_CONSTRAINTS and still rejects a bad row. `test.py` cases 1-4 do this and are red before, green after by construction. A firebird-qa port is the upstream form.

3. **nit** - SystemTriggers.epp:897, the comment. A core developer would probably add the two conditions without a comment, since 5.0 had the join with none. If it stays, make it say why: `// tie each check trigger to its own constraint, or every CHECK of the table is erased`. "the constraint whose check trigger reads the dropped field" describes the whole query, not these two lines.

4. **nit, sibling, out of scope** - `beforeUpdateTrigger` (upstream/master SystemTriggers.epp around 1147-1152) joins `RCL.RDB$CONSTRAINT_NAME = CHK.RDB$CONSTRAINT_NAME` without `RCL.RDB$SCHEMA_NAME = CHK.RDB$SCHEMA_NAME`, unlike its neighbour `beforeDeleteTrigger`. A same-named CHECK in another schema can then match. It only affects which error is raised, never which rows are erased, so it's a different (minor) defect. Note it, but keep it out of this PR.

Suspicion, not a finding: 5.0's trigger 23 used `blr_leave` where the C++ raises `isc_cnstrnt_fld_del` (both loops). Dropping a column that a multi-column check reads may report differently in 6.0 than in 5.0. This isn't part of this change, and the test pins the 6.0 behaviour as it stands.

## Upstream

- upstream/master (427c899009) has the same unfixed code; `git diff 36fcb9c344 upstream/master -- src/jrd/SystemTriggers.epp` is empty.
- No matching PR or issue: searching "drop column check constraint" turns up #8135, a 3.0 "no current record for fetch" report that is unrelated and already answered as working in 3.0.12.

## Style

Tabs and alignment match the clause. The schema-then-name order matches the file. It is the smallest complete change.

VERDICT: merge after fixes
