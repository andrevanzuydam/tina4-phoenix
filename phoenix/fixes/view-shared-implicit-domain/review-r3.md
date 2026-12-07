# Review r3 - fix/view-shared-implicit-domain (`26c58918bc`, base `36fcb9c344`)

Issues: #5140 (CORE-4844), #3440 (CORE-3060), #6384 (CORE-6135). Reviewer, 2026-12-07.

Diff read: `git diff 36fcb9c344 origin/fix/view-shared-implicit-domain` (1 file, `src/dsql/DdlNodes.epp`, +134/-50), and `8a489ad54c..26c58918bc` for what changed since r2 (+74/-5). Merges clean onto today's upstream/master `54936f761c` (`git merge-tree`); nothing upstream touched `DdlNodes.epp` or `met.epp` since the base. No upstream PR names 5140, 3440, 6384, CORE-3060/4844/6135 or `modifyViewFieldSource`; the one open PR that names `MET_change_fields` is #9177 (rowtype feature), unrelated. All three issues still open.

## What I ran

Embedded isql, fresh database per script. master = slot m (`427c899009`); fix = slot s4, checked to be the tip: `src/dsql/DdlNodes.epp` in s4 is byte-identical to `26c58918bc`'s, the generated `DdlNodes.cpp` has `replaceFieldSource`, and s4's `libEngine14.dylib` is byte-identical to `phoenix-engines/vsd3-gate`'s (the engine the QA runs used). r2's scripts in `scratchpad/rv3/`, new ones in `/private/tmp/claude-501/s/708443145185/scratchpad/rv4/`.

| Script | Path | master | fix (tip) |
|---|---|---|---|
| r2's `a1big`, `a1tof`, `fn` | a1, no views, procedure / `type of column` procedure / function / trigger in the same attachment | 9000000000 | **9000000000** (r2's blocker gone) |
| `pv1` | a1, procedure over a one-level view, same attachment | format outdated | format outdated (identical) |
| `pv1`, new attachment | | 9000000000 | 9000000000 |
| `a2tof`, `b2tof` | a2 / b2, procedure over the column | format outdated | format outdated (identical) |
| `pva2` | a2, view over a `type of column` procedure | VP.O stays on D1, overflow | identical |
| `a2pv2` (new) | a2, procedures over v1 and over v2 | both format outdated, v2 overflows | both format outdated, v2 reads 9000000000 |
| `samesess` | a1, procedure over v2 | commit fails (the bug) | views read, procedure format outdated |
| `pkg` (new) | a1 with views; packaged procedure/function `type of column t.f`, a view over a packaged procedure | commit fails, "2 dependencies" | every row (T, V1, V2, VPP, PK.PP.O, PK.PF.X/RET) on D, 0 orphans; new attachment reads 3000000000 / 9000000000 / 9000000000 |
| `pkg2` (new) | a1, no views, packaged procedure reading `t`, same attachment | format outdated | format outdated (identical: `MET_change_fields` skips packaged routines, met.epp `PRC.RDB$PACKAGE_NAME MISSING`) |
| `xs` (new) | table in S1, domain in S2, `type of column s1.t.f` procedure and `type of column s1.v1.f` parameters in S2, view over the procedure and a view on that view in S2 | commit fails | all rows on `S2.D`, 0 implicit left, top view reads 3000000000 |
| `explicit2` (new) | a second table declared on the domain by name, `create table t2 (x "RDB$1")` | commit fails, "cannot delete DOMAIN RDB$1" | **commits; T2.X silently moves to D (integer -> bigint)** - nit 1 |
| `explicit` (new) | same, plus a procedure with parameters declared `"RDB$1"` | commit fails | commit fails, same (the domain dependency row stops `deleteGlobalField`'s erase); rolled back cleanly |
| `viewcol` (new) | ALTER TABLE on a view column (could a1 run on a view?) | "Table V does not exist" | identical; a1 never runs on a view |
| r2's `a2`, `ctx`, `dflt`, `self`, `xschema` | | - | output byte-identical to r2's fix run |
| r2's `procview`, `param2` | | - | VP.O on D, reads 9000000000, 0 unused; RDB$1 gone |

## r2 findings

1. **blocker - a1 stopped revalidating dependents: resolved.** `DdlNodes.epp` 11373-11383 calls `MET_change_fields` on the old `RDB$n` at the point `ERASE FLD` stood, inside the FOR while the column, its views and views over its procedures still use `RDB$n`, so it walks exactly the rows master's erase walked (vio.cpp 2251-2256 -> met.epp 575ff), with the same `SCL_check_relation(SCL_alter)` and the same deferred work. It runs before `checkUpdate`, as master's erase did, so a type-check failure unwinds the same way. The later `deleteGlobalField` ERASE calls `MET_change_fields` again and finds nothing, harmless. a2/b2 untouched (`oldInternalDomain` is set only under `wasInternalDomain` in the `typeOfName` branch). Measured: `a1big`, `a1tof`, `fn` match master; core_6135 now pins it in server mode.
2. **should-fix - view over a `TYPE OF COLUMN` procedure: resolved**, for a1, by `replaceFieldSource` (875-922) after the chain walk. Checked every path it touches: packaged procedure parameters and function arguments (no package filter, so they move - `pkg`), other schemas (`xs`, it matches on `RDB$FIELD_SOURCE_SCHEMA_NAME`, and it also catches the cross-schema `type of column` parameter that `modifyField`'s own PRM loop misses because that loop filters on the procedure's schema), views on views over a procedure (`xs`: S2.VV), parameters typed on a view column (`xs`, `param2`). The dependents of everything it moves were revalidated by finding 1's `MET_change_fields`, which ran while they were still on `RDB$n`. a2/b2 left as on master on purpose and measured so (`pva2` identical on both) and listed in PR.md "Not covered".
3. **should-fix - firebird-qa `>=3.0`: resolved.** `b3bb7e81` on `fix/view-shared-domain-tests` (pushed): all three `@pytest.mark.version('>=6.0')`, NOTES "Checked on 6.0.0.2550-427c899 with the fix (26c58918)". The branch is three commits on upstream `13233fb9`, only the three new files. core_6135 runs a procedure and a function before and after the ALTER in one session.
4. **nit - recursion on every ALTER COLUMN: resolved.** `modifyViewFieldSource` runs only when `newFieldSource` is set, i.e. in the `MODIFY RFR` that changes `RDB$FIELD_SOURCE` (a1, a2, and b2 where `storeGlobalField` fills the generated name). `dflt` output unchanged.
5. **nit - PR.md: resolved** (see the claim check below).
6. **nit - `.NULL = FALSE`: resolved** in both helpers.

## Findings

### 1. nit - `replaceFieldSource` also retypes an unrelated table column declared on the implicit domain by name

DdlNodes.epp 875-890 (the RFR loop) and the comment at 11545. The comment and REVIEW.md say "in a1 everything on RDB$n is derived from t.f (implicit domains are per column)". Not quite: the engine accepts `create table t2 (x "RDB$1")`. On master `alter table t alter column f type d` then fails at commit ("cannot delete DOMAIN RDB$1"); with the fix it commits and T2.X silently changes from INTEGER to the new domain (`explicit2`). It's permission-checked (`MET_change_fields` ran `SCL_alter` on T2 while it was on RDB$1) and type-checked (T2.X had the same old type, so `checkUpdate` covered it), and the state is contrived, hence a nit. Smallest change if wanted: restrict the RFR loop to view fields (`RFR.RDB$VIEW_CONTEXT NOT MISSING`), so a table column on RDB$n keeps it and `deleteGlobalField` leaves the domain alone; otherwise just drop "implicit domains are per column" from the comment/REVIEW.md. Parameters declared `"RDB$1"` by name are already safe: their dependency row makes the erase fail, as on master (`explicit`).

### 2. nit - PR.md "Not covered": packaged routines

A packaged procedure reading the column, called in the attachment that ran the ALTER, still fails with "format outdated" after a1, on master too (`pkg2`): `MET_change_fields` only revalidates standalone procedures and functions. Same root bug family as the first "Not covered" bullet; one clause there ("... and packaged routines over the column, which `MET_change_fields` skips") would keep the list complete.

## PR.md claims against the evidence

- "29 cases ... On master 27 fail; with the change all 29 pass": red-2026-12-07.md 2/29, green-2026-12-07.md 29/29, both on the builds REVIEW.md names; s4 is the tip. True. (The A1 cases set up views, so on master they fail at commit rather than show master's same-attachment behaviour; the regression they guard is shown by REVIEW.md's 23/29 on the round-1 build and by r2's no-view scripts, which I re-ran. Fine as is.)
- "core_3060, core_4844, core_6135 (6.0) fail on master and pass with this change": the three-way table in REVIEW.md; version marks checked. True.
- "Full suite ... 80 and 81 failures, the same tests apart from `gh_8219`": logs `phoenix-qa-runs/logs/vsd3-full-{m,fix}.log` say 80 / 81 failed; failing names compared both ways: the only difference is `gh_8219` (fix only). True; the "fails on master too when run alone" part I took from REVIEW.md.
- Fix bullets (deleteGlobalField rule, dimension rows/privileges, schema name set, runs only when the source changes, a2/b2 views on views now follow, a1 revalidates via `MET_change_fields`, rows still on RDB$n moved for a1): all match the code and the measurements above.
- "Unit tests pass": not re-run (no builds in a review); REVIEW.md reports it.
- Not covered 1 ("format outdated" for a procedure over a view after a1, and over the column after a2/b2, master the same, a new attachment works): `pv1`, `a2tof`, `b2tof`, `a2pv2` identical on master and fix; `pv1` in a new attachment works on both. True.
- Not covered 2 (a2: view over a `type of column` procedure keeps the old domain, as on master): `pva2` identical. True.

## The separate "Statement format outdated" bug

Not caused or made worse by this branch. Wherever master gets past the commit, the fix gives the same result (`pv1`, `a2tof`, `b2tof`, `pkg2`, the procedure half of `a2pv2`). Where master fails the commit (views on views, `samesess`), the fix commits and only the procedure call in that same attachment hits the pre-existing error; a new attachment works. The cause is as the author says: changing `RDB$FIELD_SOURCE` of an `RDB$RELATION_FIELDS` row posts no revalidation (vio.cpp 3574-3613, only `dfw_check_not_null`), and for a view the dependents of the view field aren't re-checked against the new format in the attachment that made the change. It deserves its own issue, as PR.md says.

## The other checks

- **Every path / lifetimes:** no attachments, contexts or open/close pairs. `replaceFieldSource`'s three `AutoRequest` FORs with `reset()` between them, nothing reentrant. `MET_change_fields` uses `AutoCacheRequest` (`irq_m_fields*`), not in use by the caller. Everything runs under the node's savepoint; `explicit` shows a failed commit leaves the metadata untouched. Nothing for fb_assert.
- **Threads:** cross-attachment cache state is what master's erase touched (same `MET_change_fields` call); `newVersion` for the same relations and routines.
- **Siblings:** `modifyField`'s own PRM/ARG loops (11506-11532, pre-existing) filter on the routine's schema, so a2/b2 miss a cross-schema `type of column` parameter; a1 is covered by `replaceFieldSource`. Pre-existing, a2/b2 only; not this PR's job.
- **Behaviour change / firebird-qa:** full suite, no new failure.
- **Style:** the helpers read like the file (`QualifiedName`, `AutoRequest`, `.NULL = FALSE` before `strcpy`, same 12-line FOR shape as the neighbouring PRM/ARG loops). The dsc set-up for `MET_change_fields` matches the one in `met.epp`. Comments fine apart from nit 1's clause.
- **Test:** `test.py` 29 cases (read, not run), red/green files as above. firebird-qa tests present and right for 6.0.
- **Upstream:** not fixed, no PR.

VERDICT: merge as is
