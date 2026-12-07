# Review r1 - acl-name-case (fix/acl-name-case, #8212)

Diff reviewed: `git diff $(git merge-base origin/fix/acl-name-case upstream/master) origin/fix/acl-name-case` - one hunk, `src/jrd/grant.epp` `check_string()`.

## What the change does

`squeeze_acl()` (grant.epp:1062) merges ACL elements for the same grantee while `save_field_privileges()` builds the relation and field ACLs. It matched grantee names with `check_string()`, which compared with `UPPER7`, so P1 and "p1" (or users JOE and "joe") were treated as one grantee and one ACL element was absorbed into the other. The runtime check in scl.epp (`check_string`, scl.epp:1448) compares exactly with `MetaName::compare`, so the absorbed grantee never matches and is refused. The fix makes grant.epp's `check_string` use `MetaName::compare(ptr, len)`, the same body as scl.epp's.

## Checks

1. **Fixes the issue on every path.** Yes. All callers in `squeeze_acl` (id_person, id_sql_role, id_view/id_procedure/id_function/id_trigger schema and object, id_group, id_privilege) now compare exactly, which is what SCL does for each of them at access-check time. Trailing blanks: `MetaName::compare` -> `adjustLength` trims trailing spaces from the ACL string and MetaName is stored trimmed, so the old `*string != ' '` tail check is covered. Length mismatch in either direction returns non-zero (`length() - len`). Empty names (length 0) compare equal to an empty MetaName, as before. Names in the ACL are written by `grant_user` from the same `RDB$USER_PRIVILEGES` values the squeeze compares against, so exact comparison cannot miss a real duplicate. No charset issue: names are UTF-8 bytes in both places; the old `UPPER7` only folded ASCII anyway.
2. **Threads/processes.** Pure function over a local `Acl` built inside the DFW transaction; nothing shared.
3. **Siblings.** No other case-folding ACL name comparison in src/jrd (`git grep "UPPER7(c1)"` hits only this and yvalve/user_dsql.cpp, which is cursor names, unrelated). Two pre-existing suspicions in the same function, *not* caused or required by this fix (see below).
4. **Behaviour change.** Intended only: grantees whose names differ only in case now keep separate ACL elements. No firebird-qa test reads `RDB$ACL` (`grep -rln 'rdb$acl' firebird-qa/tests` - none); the two "8212" grep hits are unrelated datatype tests. Existing databases keep their broken ACLs until something rebuilds the relation's security class (any GRANT/REVOKE on that table) - worth one sentence in the PR text.
5. **Style.** Smallest complete change, matches scl.epp's helper line for line. Minor comment nit below.
6. **Test.** phoenix/fixes/acl-name-case/test.py covers both reported shapes (procedures P1/"p1" and users JOE/"joe") plus the negative cases (each still refused the other's column). red-2026-12-06.md: 4/6 on base, the two absorbed grantees fail; green-2026-12-06.md: 6/6 with the fix. A firebird-qa test is not needed for the PR; the QA maintainers usually add one from the issue's script (the issue body is already a complete reproduction).
7. **Upstream.** Issue #8212 is OPEN, no comments. `gh pr list --state all --search 8212` returns nothing. upstream/master grant.epp:1302-1317 still has the `UPPER7` loop.

## Findings

- **nit** - src/jrd/grant.epp:1300-1301: the added comment ends "P1 and \"p1\" are different objects - #8212." The team's habit is "(see #8212)" and a why, not a story. Suggest:
  ```
   *      Names are compared exactly, as SCL does at access-check time (see #8212).
  ```
  and drop the second line. Optional.

- **nit** - PR.md: add one sentence that existing ACLs are corrected only when the table's privileges are next rebuilt (any GRANT/REVOKE on it), so the reporter's database needs a re-grant after upgrading. Also fill QA_RESULT / CI_RESULT placeholders before posting.

## Suspicions (pre-existing, out of scope - do not fold into this PR)

- src/jrd/grant.epp `squeeze_acl` (1098-1201) has no `case id_package:`, while `grant_user` (703) writes `id_package` for `obj_package_header` grantees. Walking a relation ACL that contains a package grantee would hit `default: BUGCHECK(293)` once `save_field_privileges` squeezes any later grantee. Not reproduced; worth a separate probe (table-level grant to a package plus a column grant to someone else).
- src/jrd/grant.epp:815 - the control break in `save_field_privileges` is keyed on (field, user, schema) and not `RDB$USER_TYPE` (get_user_privs at 642 does sort by it). A user X and a role X with column grants on the same field would merge into one grantee with the first row's type. Not reproduced; separate issue if real.

VERDICT: merge as is
