# Review r1 - grant-package-acl (fix/grant-package-acl, #5558)

Net diff: `src/jrd/grant.epp` +13, one new `case id_package` in `squeeze_acl()`'s `ACL_id_list` switch.

## Upstream already has this fix in review (decides the verdict)

**blocker - upstream PR FirebirdSQL/firebird#9265** (Ev3nt, "Fix BUGCHECK(293) in squeeze_acl() when relation ACL contains id_package", opened 2026-11-03) adds the same case to the same switch, line for line: `user_type != obj_package_header`, `check_string` on schema, skip, `check_string` on name. asfernandes **approved** it on 2026-11-27; it's open and unmerged. Its body doesn't name #5558/CORE-5280, which is why the `5558` search alone misses it (found with `--search squeeze_acl`). The only differences: #9265 puts the case after `id_privilege`, just before `default:`; ours sits after `id_procedure` and carries a comment.

Posting ours would duplicate an approved core-dev PR. What's left of the fork's work is worth giving upstream another way:
- a comment on #5558 saying #9265 fixes it (the issue repro: `grant select ... to package` then `grant update (id) ...`), so the two link and the issue gets closed when it merges;
- the scenario in `test.py` (column grant, second package, later user grant, REVOKE from one package leaves the other) as a firebird-qa test, `bugs/core_5280_test.py` / `gh_5558`. No firebird-qa test exists for it: no `5280`/`5558` file and no `TO PACKAGE` grant test in /Users/mac/projects/firebird-qa/tests.

## Correctness of the change (for the record)

- Matches the writer: `grant_user()` (grant.epp:702, 731-745 on master) writes `id_package`, a schema string, then the name for `obj_package_header`. The new case reads the same layout; the trailing `a += *a + 1` after the switch skips the name, as in the sibling cases. Correct.
- Matches the other readers: `walk_acl()` in scl.epp:1659 and the ACL filter in filters.cpp:209 already group `id_package` with view/procedure/trigger/function. `squeeze_acl` was the only reader missing it; no other sibling is left broken.
- Every path: `squeeze_acl` runs only from `save_field_privileges()` (grant.epp:831/835/923/927), for both field and relation ACLs; the case covers both. Grantee type comes from `RDB$USER_TYPE` = 18 = `obj_package_header`, so the type match is right and a package can't be mistaken for a procedure of the same name (different tag, different type). No threading concern: the ACL is a local buffer built inside the DFW of one transaction.
- No behaviour change beyond removing a bugcheck; nothing in firebird-qa pins the crash. No ODS or on-disk change; existing ACLs that hold `id_package` start working.
- Release branches: B3_0_Release, v4.0-release and v5.0-release all lack the case (bugcheck at grant.epp 1066/1082). A backport to 3.0 would be different: 3.0's ACL has no schema string, so the case is just `user_type` + `check_string(a, user)`. That's for #9265's backport discussion, not ours.

## Style (moot given #9265)

- **nit** grant.epp:1140 - `// A package grantee (GRANT ... TO PACKAGE) - CORE-5280.` None of the sibling cases carry a comment; upstream doesn't tag code with tracker ids and uses `#5558` when it does. Drop the comment.

## Test

`test.py` tests the fix: red evidence is the SIGABRT (bugcheck 293) at the issue's column grant, green is 11/11, and it covers REVOKE and a second package, which #9265's description doesn't. Good material for the firebird-qa test above.

VERDICT: drop
