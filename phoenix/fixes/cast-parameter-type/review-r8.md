# Review r8 - fafeca95ab (issue 5748)

Fresh reviewer, same inputs plus the PR text as answered after r7. Shortened from the returned text; scripts in [r8-sweep/](r8-sweep/).

**VERDICT: merge after fixes** - the code is right, no regressions, no blocker. The fixes are about getting the PR ready.

## Read in source

The `FLAG_NAMED_PARAMS` gate is exact (set while the source is passed; named and positional can't mix). Outside callers reach the branch after `dsqlPass` has cached the source's descriptor - known (no-op, returns false as on master) or still unknown because the source failed to type itself - so their return values match master. Through CASE the type, length, scale, charset and collation equal the direct `cast(? as X)` path, except NOT NULL (the `hasOldDesc` merge). No `fb_assert` on the new path (read; no debug build available to the reviewer).

## Findings

1. **should-fix:** the debug build hasn't been run yet (`DEBUG_LINE`, `CI_LINE` placeholders) - don't post until the `--enable-developer` run with the sweeps and firebird-qa has happened.
2. **should-fix:** squash the history - seven commits, six of them comment and review follow-ups; upstream should get one commit with the plain subject.
3. **nit:** `sweep.sql`'s "already have a type (must not change)" section mostly fails on master, so it guards nothing - relabel it or add typed shapes that prepare.
4. **nit:** sibling the reporter hits next: `? + 1` outside a comparison fails on both builds (`where 5 = ? + 1` types it). Name `? + 1` in "Not covered".
5. **nit:** `cast(lower(iif(1 = 1, ?, ?)) as date)` gives DATE parameters - odd, but master's `where dt = lower(iif(...))` does the same; the PR covers it.
6. **nit (style):** `source &&` is noise; the code could live in `dsqlPass`. Optional; consistent with the direct-parameter path.
7. **nit:** named parameters used once still fail (`iif(1 = 1, :a, :b)`) - listed in "Not covered", reason right.

PR claims checked true one by one; "about 2,850" not rerun by the reviewer. firebird-qa test read, fine.

## Sweep

499 statement and value runs (own s1-s8 in dialect 3 and 1, the author's sweep in dialect 3 and 1 with connection UTF8, charsets NONE/UTF8/WIN1252 + connection UTF8, values through EXECUTE STATEMENT): 125 work on master, 0 changed on the fix. Every statement that changed failed on master with "Data type unknown".
