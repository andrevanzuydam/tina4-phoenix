# A GRANT on a table granted to a package stops the engine (#5558)

**Upstream check (2026-12-06).** No upstream PR covers it and #5558 (2016) has no comments. `upstream/master` is `36fcb9c344`; this branch is cut from it.

**Problem.** `grant select on test to package new_package` and then any further GRANT on TEST (`grant update (id) on test to test1`) fails with "internal Firebird consistency check (bad ACL (293))". On 6.0 embedded it's worse: the process aborts (SIGABRT, exit 134) - a server would lose every attachment.

**Cause (read in source).** A GRANT rebuilds the object's ACL with `squeeze_acl` in grant.epp, which walks the existing entries by grantee type. GRANT ... TO PACKAGE writes an `id_package` entry (`CHECK_AND_MOVE(acl, id_package)`, schema and name), and the run-time reader in scl.epp handles it beside procedures and views, but `squeeze_acl` has no case for it and falls into `BUGCHECK(293)`.

**Fix.** `squeeze_acl` handles `id_package` as it does `id_procedure`: a hit for an `obj_package_header` grantee with the same schema and name.

**Proof.** [test.py](grant-package-acl/test.py), embedded, one process:
- a package procedure reads the table through its grant; the issue's column grant then succeeds and the package still reads
- a grant to a second package, a grant to a user afterwards, the first package still reads
- REVOKE from the package denies it; the other package is unaffected; RDB$USER_PRIVILEGES lists the remaining package grant
- red: the process aborts at the column grant on upstream `36fcb9c344`; [green 11/11](grant-package-acl/green-2026-12-06.md)
- firebird-qa: the 197 tests with GRANT, REVOKE or packages fail the same 4 as master

**Branch.** `fix/grant-package-acl` (`80d6601d79`), PR text in [PR.md](grant-package-acl/PR.md), not posted.
