# A metadata change doesn't reach what's already compiled against it

Issues: #1739 (procedure parameters change under a caller), #1496 (a procedure keeps a column's old default), #3076 (a view on a view keeps the old column type)
Build tested: master `9ee1900666` (6.0.0.2548), embedded, macOS arm64
Status: **brief only - for firebird-devel, not a PR.** Both are a design choice the maintainers have left open on purpose; no code until the list has said which way.
Triage: `triage/LOG.md` batch 4, scripts `triage/repro/1739.sql` and `1496.sql`

## The issues

Both come from one gap: when an object changes, the routines and requests compiled against its old shape aren't checked again.

- **#1739.** `inner_p (a, b)` is called by `outer_p` as `inner_p(1, 2)`. `alter procedure inner_p (a)` is accepted. Measured:
  - `outer_p` then fails with "Statement format outdated".
  - It stays `RDB$VALID_BLR = 1`, so nothing marks it as broken.
  - **The backup doesn't restore**: gbak stops on "Parameter mismatch for procedure INNER_P - wrong number of arguments on call - Error while parsing procedure OUTER_P's BLR".
- **#1496.** A procedure inserts into `t1` without naming `f2`, which has `default 1`. After `alter table t1 alter f2 set default 2` and a commit, a plain insert gets 2 but the procedure still inserts 1. asfernandes on the issue: it isn't specific to procedures but to all compiled statements, and constraints have the same problem.

- **#3076.** `vw_view_from_view` selects from `vw_view`. `alter view vw_view` changes its column from `VARCHAR(1)` to `fld_str || 'S'`, but the view on top keeps `VARCHAR(1)`, and selecting from it fails with "string right truncation - expected length 1, actual 2". Measured on master `9ee1900666`.

## What the engine does today (read in source)

- **Domain and column type changes already do the right thing.** `MET_change_fields` (`met.epp`) finds every procedure, trigger and function that depends on the changed column. It posts `dfw_modify_procedure` (and the trigger and function equivalents) with `dfw_arg_check_blr`. Phase 5 of the routine manager (`dfw.epp`) compiles each one and stores the result in `RDB$VALID_BLR`.
- **Changing a routine posts nothing for its callers.** `RDB$DEPENDENCIES` records the call (`OUTER_P` -> `INNER_P`, one row with `RDB$FIELD_NAME = R`, one with it NULL), but no check runs on `OUTER_P`.
- **The parameter check exists and is switched off.** `ProcedureManager::checkParamDependencies` refuses to drop an *output* parameter a caller reads by name. `delete_parameter`'s check for the rest is commented out by hvlad: "temporary disable procedure parameters dependency check until proper solution (something like dyn_mod_parameter) will be implemented".
- **gbak can't restore a routine whose BLR no longer parses**, whatever `RDB$VALID_BLR` says.
- **A default is taken into the compiled request.** A column default is copied into the insert when the request is compiled. `ALTER ... SET DEFAULT` changes `RDB$RELATION_FIELDS` without making requests compiled against the relation recompile. That's a theory from #1496's behaviour, not yet traced in source.

## Possible solutions

1. **Recheck the callers, as `MET_change_fields` does.** When a routine's parameters change, post `dfw_arg_check_blr` work for every dependent routine and trigger, so a broken caller gets `RDB$VALID_BLR = 0`. Then make gbak restore a routine whose BLR fails to parse as invalid, with a warning, instead of stopping. The ALTER still succeeds, which keeps the usual "change the inner one, then the outer one" workflow. The backup always restores, and the invalid flag tells you what to fix. **This is the one we'd propose.**
2. **Refuse the ALTER when a caller would break.** The strictest option and the simplest to explain, but it blocks changing a signature in steps. In isql with autocommit DDL, the outer procedure has to be changed first. Likely why the old check was switched off.
3. **Only fix gbak.** Restore what doesn't parse as invalid. The backup problem goes away; the silent `RDB$VALID_BLR = 1` stays.

For #1496, under any of these: a change to a column default should make the relation's dependents recompile. Firebird 6's metadata cache gives every relation a version, so the open question is whether `SET DEFAULT` creates a new one (`MetadataCache::newVersion<Cached::Relation>`) and whether a cached request notices it. That needs reading before anything is proposed.

## Why it's worth raising

- A backup that won't restore is the worst outcome Firebird has, and here two ordinary DDL statements cause it.
- The pieces exist already - `dfw_arg_check_blr`, `RDB$VALID_BLR`, versioned metadata. This is mostly about using them in two more places.

## What goes to firebird-devel

A short mail: the two repros, the `MET_change_fields` precedent, and solution 1 as the proposal, asking which of the three they'd accept. Andre reads it before it's sent. If they agree, it becomes `fix/stale-dependents` with tests first:
- the #1739 chain, ending with a restore
- the #1496 default
- a trigger and a function as callers
- controls: an ALTER that keeps the signature, and the domain path that already works

## Not known yet

- How gbak's restore order and its "commit and retry" pass deal with a routine stored as invalid.
- Whether #1496 is the relation version not changing or the request cache not checking it (read in source).
- Packages: a packaged routine's signature can't change without its header, so a package may not have the gap at all (theory).
