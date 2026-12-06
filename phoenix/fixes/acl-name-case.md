# Grants to P1 and "p1" overwrite each other in the ACL (#8212)

**Upstream check (2026-12-06).** No upstream PR mentions #8212; no comments. `upstream/master` is `36fcb9c344`; this branch is cut from it.

**Problem.** Measured through SuperServer: procedures P1 and "p1" get UPDATE on N1 and N2 of T1; P1 is refused ("no permission for UPDATE access to TABLE T1"), "p1" works. Wider than reported: users JOE and "joe" with UPDATE on N1 and N2 - JOE is refused on the whole table.

**Cause (read in source).** When grant.epp builds a relation's ACL it merges entries for the same grantee (`squeeze_acl`), finding them with `check_string`, which compared with `UPPER7` - case-insensitively. The access check in scl.epp compares names exactly (`MetaName::compare`). So P1's entry was absorbed into "p1"'s, and nothing in the ACL matched P1 any more.

**Fix.** grant.epp's `check_string` compares exactly, as scl.epp does.

**Proof.** [test.py](acl-name-case/test.py), starts its engine's server:
- P1 and "p1" each update their column; JOE and "joe" each update their column
- still refused: JOE on N2, "joe" on N1 (now at column level, as it should be)
- [red 4/6](acl-name-case/red-2026-12-06.md) on upstream `36fcb9c344`, [green 6/6](acl-name-case/green-2026-12-06.md)
- firebird-qa: the 147 GRANT / permission tests (139 run) fail the same 5 as master

**Branch.** `fix/acl-name-case` (`39a051a916`), PR text in [PR.md](acl-name-case/PR.md), not posted.
