# A column GRANT doesn't reach procedures and triggers compiled before it (#5392)

**Upstream check (2026-12-06).** romansimakov's PR #81 (2016, metadata cache reset on field-privilege changes) was closed in February 2025 as aimed at the unsupported 2.5; nothing replaced it. `upstream/master` is `36fcb9c344`; this branch is cut from it.

**Problem.** User TEST may execute procedure P, which updates T.I. Before any column grant TEST is refused, correctly. After `grant update(i) on t to test` and a commit, TEST's direct `update t set i = 3` works but `execute procedure p` still fails with "no permission for UPDATE access to COLUMN T.I" - until the engine is restarted (a fresh process runs it). The same for a trigger.

**Cause (read in source).** A column without a security class of its own uses the table's default class (SQL$DEFAULTn). The first GRANT on the column gives it its own class. A procedure or trigger compiled before keeps an access list naming the default class for that column (`CMP_post_access` stores `fld_security_name`), and `Statement::verifyAccess` checks that stale class, whose ACL doesn't hold the column grant. A DSQL statement checks at prepare, so it compiles with the new class.

**Fix.** `verifyAccess` asks, for a column access item, the relation's current version for that column's security class (falling back to the stored name), in all three checks: the statement's own list, routines it calls, and triggers.

**Proof.** [test.py](column-security-class-cache/test.py), embedded, one process (the shared metadata cache):
- refused before the grant: procedure, trigger, a selectable procedure
- a grant to another user gives TEST nothing
- after the grant: the issue's procedure and a trigger run; a direct update runs; the other column stays refused
- after REVOKE: procedure and trigger refused again
- red 8/11 on upstream `36fcb9c344`, [green 11/11](column-security-class-cache/green-2026-12-06.md)
- firebird-qa: the 197 tests with GRANT or REVOKE fail the same 4 as master (gh_8176 left out: the known profiler hang)

**Cost.** One relation and field lookup per column access item at each request start, from the metadata cache.

**Branch.** `fix/column-security-class-cache` (`92f3f9831c`), PR text in [PR.md](column-security-class-cache/PR.md), not posted.
