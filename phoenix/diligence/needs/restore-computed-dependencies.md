# Needs check n5: a restore loses computed fields' rows in RDB$DEPENDENCIES

Find: phoenix/triage/finds/restore-computed-dependencies.md (from the #3540 fix work, WORK.md "Surprises").
Checked 2026-12-07. Scratch: /private/tmp/claude-501/s/708443145185/scratchpad/needs-n5/ (`run.sh`, `objs.sql`, `deps.sql`, `drop.sql`, `alt.sql`).

**Verdict: REGRESSION-ISSUE.** Master only. 3.0.14, 4.0.7 and 5.0.4 keep every row; master drops every computed-field dependency on restore, and nothing else. This hits restores of 5.0 backups too, so it's on the 5.0 -> 6.0 upgrade path. Nobody has reported it. The cause is in the engine, not in gbak (read below). The bisect is still open: it needs two builds (see "Bisect").

## 1. Is it real, and what's lost

The test is `objs.sql`, run by `run.sh <bindir> <workdir>`. It sets up a computed field for each kind of dependency (function, procedure + its output column, subquery on another table, another column of the same table, sequence, domain in a CAST, and a computed field on a domain-typed table). It also adds a trigger (function, sequence, exception, column), a procedure (function, table), a view with an expression column (function), and two check constraints (one with a function, one with a subquery). The script runs `gbak -b` then `gbak -c`, and diffs `RDB$DEPENDENCIES` row by row (`deps.sql`). It then runs `drop function f_twice; commit; select c_fn from t_mix;` on both databases.

Master (UA-T6.0.0.2550, `427c899009`, embedded):

```
rows before: 33  after: 21
< RDB$18 t3 -> F_TWICE t15 -          c_fn   computed by (f_twice(id))
< RDB$18 t3 -> T_MIX t0 ID
< RDB$19 t3 -> P_CNT t5 -             c_proc computed by ((select n from p_cnt))
< RDB$19 t3 -> P_CNT t5 N
< RDB$20 t3 -> T_MIX t0 ID            c_sub  computed by ((select count(*) from t_ref ...))
< RDB$20 t3 -> T_REF t0 -
< RDB$20 t3 -> T_REF t0 ID
< RDB$21 t3 -> T_MIX t0 C_FN          c_chain computed by (c_fn + 1)
< RDB$22 t3 -> G_SEQ t14 -            c_seq  computed by (gen_id(g_seq, 0))
< RDB$23 t3 -> D_CMP t9 -             c_cast computed by (cast(id as d_cmp))
< RDB$23 t3 -> T_MIX t0 ID
< RDB$24 t3 -> T_DOM t0 ID            t_dom.c computed by (id * 10)
--- drop on source:   cannot delete -Function "PUBLIC"."F_TWICE" -there are 1 dependencies
--- drop on restored: (drop succeeds) ... invalid request BLR at offset 1
                      -function "PUBLIC"."F_TWICE" is not defined
```

- **Lost:** every row whose dependent type is 3 (`obj_computed`) for a table column: functions, procedures and their output columns, other tables, other columns of the same table, sequences and domains. **Nothing is gained.**
- **Kept:** trigger rows (TR_REF -> F_TR, G_SEQ, E_BAD, T_REF.V), procedure rows (P_USE, P_CNT), the view's rows (V_REF -> T_REF) and **the view's expression column** (RDB$27 t3 -> F_VW, T_REF.V), check constraints (CHECK_1..4 -> F_CK, T_REF.V).
- Column position doesn't matter (`ord.sql`): a computed column first, last, or two in a row are all lost.
- **A 5.0.4 backup restored by master** loses the same 12 rows (21 left), and the dropped function then breaks the table: `function "SYSTEM"."F_TWICE" is not defined`. This is the upgrade path to 6.0.
- `ALTER TABLE ta ALTER c COMPUTED BY (fb(id))` through DDL is fine on master: the dependency moves to FB and `drop function fb` is refused (`alt.sql`). So it's only the path gbak takes.

Consequence: after a restore you can drop or alter a function, procedure, sequence, domain or column that a computed field uses, and the table then fails when it's read. The table can't be selected until the object is put back.

## 2. Since when

| build | rows before / after | drop f_twice on the restored db |
|---|---|---|
| 3.0.14.33856 (docker `firebirdsql/firebird:3`) | 33 / 33 | refused, 1 dependency |
| 4.0.7.3271 (`:4`) | 33 / 33 | refused |
| 5.0.4.1812 (`:5`) | 33 / 33 | refused |
| 6.0.0.2179 (phoenix-engines/b2833-gate, ~2026-10-11) | 33 / 21 | succeeds, table broken |
| 6.0.0.2535 (phoenix-engines/master-182205ff3e) | 33 / 21 | succeeds |
| 6.0.0.2550 master `427c899009` | 33 / 21 | succeeds, table broken |

Released versions ran backup + restore inside one `docker run --rm` (the scripts went in through tar on stdin, because the scratch folder isn't shared with the Docker VM).

**Regression in 6.0 master.** The oldest 6.0 build on disk (2179) already has it, so the bisect window is from the v5 branch point to ~2026-10-11.

### Bisect (needs builds, not done)

The likely commit is the **metacache merge `cbc687dbe7` (AlexPeshkoff, 2026-02-21, "Merge branch 'metacache'")**. That merge replaced the 5.0 mechanism (read below) with `removeDependsFrom`, and nothing re-collects the dependencies afterwards. To prove it: a master build at **`cbc687dbe7^1`** (expected 33/33) and one at **`cbc687dbe7`** (expected 33/21), then `run.sh` on each. `git blame` on `commit_relation` (dfw.epp 3973-3981) points the same way. Every line is from the metacache branch: `removeDepends` came in with `533d3188f8` ("WIP - take care about relation depends", 2025-10-03), and `610f99430e` (2026-01-23) commented it out. The same blame on the `vio.cpp` `removeDependsFrom` lines timed out. If `^1` is already red, bisect `upstream/master` between the v5.0 branch point and `cbc687dbe7^1` on `run.sh`'s "after" count. The orchestrator should provide these builds; I built nothing, and slot s3 is broken.

## 3. Already known?

Nothing found.
- `gh search issues/prs` (FirebirdSQL/firebird) for "dependencies restore", "dependencies gbak", "RDB$DEPENDENCIES", "computed restore", "dependency computed", "computed field function drop", "is not defined after restore", "REL_get_dependencies", "deps_to_disk", plus every issue mentioning "computed" or "dependencies" since 2025-01-01. None of them is this.
- Related, not the same: #7220 / #7227 "Dependencies of subroutines are not preserved after backup restore" (5.0, fixed, tests `gh_7220_test.py`, `gh_7227_test.py`), #6477 / CORE-6233 "Wrong dependencies of stored function on view after backup and restore" (`core_6233_test.py`), #9003 "Restore failed" (procedure parameter mismatch, open), #8021 (DROP FUNCTION + DROP TABLE in one transaction, open, not restore).
- AlexPeshkoff's `depend_update` branch (#9165 work: versioned index expressions) doesn't touch `vio.cpp`'s rel_fields path or `MET_change_fields`. No PR touches it.
- Our own records: PRS.md and triage/LOG.md have nothing on this (only #2472 / #3240 / #8021, all different).
- firebird-qa: no test checks computed-field dependencies after a restore. That gap is why this went unnoticed.

## 4. Cause, read in source

1. **gbak puts computed BLR in late, by UPDATE.** `restore.epp` stores each RDB$FIELDS row with `RDB$COMPUTED_BLR` NULL and keeps the blob in `gfld_computed_blr` (`GFLD_computed_blr`, ~line 5807). It writes the blob later in `update_global_field()` (line 12318, called at 11961), after functions and procedures exist, with `MODIFY X ... X.RDB$COMPUTED_BLR = ...`. All four branches do this. So when the table is created there is no computed expression to scan, and the dependencies have to come from the UPDATE.
2. **5.0: the UPDATE re-collects dependencies.** `vio.cpp` VIO_modify `case rel_fields` (v5.0-release ~3545-3567): if `RDB$COMPUTED_BLR` changed, it posts `dfw_arg_force_computed` on the relation's work from `MET_change_fields`. `dfw.epp` (v5.0 ~6362-6375) then calls `MET_delete_dependencies(..., obj_computed)` and sets **`relation->rel_flags |= REL_get_dependencies`**. The rescan (`MET_scan_relation`, `RSR_computed_blr` -> `MET_get_dependencies(..., obj_computed, ...)`) stores the new rows.
3. **Master: the UPDATE never asks for them again.** `vio.cpp` (master ~3615-3645) gets the new relation version from `MET_change_fields()` and only calls `rel->removeDependsFrom(fldName)`. That just pushes the name onto `rel_clear_deps` (Relation.cpp:406). `dfw_arg_force_computed` no longer exists, and **nothing sets `REL_get_dependencies` on the new version**. So the scan in `RelationPermanent::scan` (met.epp ~3222, 3501-3509) takes the `PAR_blr` branch, not `MET_get_dependencies`. Also, `removeDepends()` is commented out in `commit_relation` phase 3 (dfw.epp ~3973-3978), so the old rows wouldn't be deleted either. That doesn't matter on restore, where there are none.
   - The DDL path is fine because `AlterRelationNode` sets `newRel->rel_flags |= REL_get_dependencies` itself (DdlNodes.epp ~10943), and so does `CreateRelationNode` (~9967). On restore, `beforeInsertRelation` (SystemTriggers.epp ~1597) sets the flag when RDB$RELATIONS is inserted. At that point the computed BLR is still NULL, so that scan finds nothing.
   - The view's expression column keeps its rows, which fits this reading: a view's dependencies come from its own BLR through `REL_get_dependencies` on view creation. That part I haven't traced line by line.
4. Smallest fix (theory, not built or tested): in `vio.cpp` `case rel_fields`, where `removeDependsFrom` is called, also set `rel->rel_flags |= REL_get_dependencies`. Bring back the deletion of the old rows (the commented-out `removeDepends`, or delete before the rescan) so a changed expression doesn't leave stale rows. The dependencies then go through `MET_store_dependencies` -> `tra_dependencies` -> `deps_to_disk` (phase 7, "must be first"). Whether a scan that runs after phase 7 still gets them stored needs a run, not a reading. This is AlexPeshkoff's metacache code, and his recent `880e1abb3d` ("Fixed regression when check dependencies of computed fields", 2026-11-18) is right next to it. The fix is his to choose. We report it; we don't send a PR.

## 5. Recommendation: REGRESSION-ISSUE

Report it upstream, once the two-build bisect has confirmed (or replaced) `cbc687dbe7`. Proposed firebird-qa test `gh_<n>_test.py`: create a function, a procedure, a sequence and a domain, and a table whose computed columns use each of them and another column. Back up and restore through `act.gbak` pipe (as `core_6233_test.py` does), then check:
(a) the `RDB$DEPENDENCIES` rows with `rdb$dependent_type = 3` match the source, and
(b) `drop function f` on the restored copy fails with "cannot delete ... there are 1 dependencies".
On 5.0.4 it passes; on master it fails today.

### Draft issue

**Title:** Regression: after backup/restore, computed fields lose their rows in RDB$DEPENDENCIES; used functions can be dropped

> After `gbak -b` / `gbak -c` on 6.0 master, `RDB$DEPENDENCIES` has no rows for table computed fields (dependent type 3). It loses the functions, procedures, sequences, domains, other tables and other columns they use. Triggers, procedures, views (including view expression columns) and check constraints keep theirs. Because the rows are gone, a function used by a computed field can be dropped on the restored database, and the table then fails:
>
> ```sql
> set term ^;
> create function f_twice(x int) returns int as begin return x * 2; end^
> set term ;^
> create table t (id int, c computed by (f_twice(id)));
> insert into t values (1);
> commit;
> -- gbak -b db.fdb db.fbk ; gbak -c db.fbk r.fdb ; then on r.fdb:
> select count(*) from rdb$dependencies where rdb$dependent_type = 3;  -- 0 on 6.0, 2 on 5.0.4
> drop function f_twice; commit;  -- refused on the source and on 5.0.4; succeeds on 6.0
> select c from t;                -- invalid request BLR at offset 1 / function "PUBLIC"."F_TWICE" is not defined
> ```
>
> 3.0.14, 4.0.7 and 5.0.4 keep every row. Master 6.0.0.2550 (`427c899009`) loses them, and so does a 5.0.4 backup restored by master. gbak writes `RDB$COMPUTED_BLR` with a later UPDATE (`update_global_field`). In 5.0 that UPDATE posted `dfw_arg_force_computed`, and the DFW set `REL_get_dependencies` so the rescan stored the rows. On master `vio.cpp` only calls `removeDependsFrom()` and never sets the flag, so the rescan doesn't collect them. Bisect: <fill in>.
>
> Prepared with help from Claude (AI); I reviewed it.
