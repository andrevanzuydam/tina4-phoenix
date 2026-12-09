# Answer to review r8 - PR.md, `sweep.sql` and the gate's own steps (no code change; tip stays `fafeca95ab`)

| Finding | What was done |
|---|---|
| should-fix: debug build not run | Gate step 5: every sweep and test script run on the Linux `--enable-developer` build of `fafeca95ab` in `fb9280`, connection charsets NONE and UTF8 - see the gate file for the result. The PR's debug line is filled from it. |
| should-fix: squash | Not by rewriting the branch - it's pushed, and we never force-push. The PR asks for a squash merge, which keeps one commit with the plain "Fix #5748 - ..." subject upstream. |
| nit: section 4 of `sweep.sql` guards nothing | Relabelled, and five typed-source shapes that prepare on master added (`cast(id + 1 as varchar(10)) ... where id = ?` and the like): all `same`. |
| nit: `? + 1` | Named in "Not covered". |
| nit: LOWER to DATE | Covered by the existing UPPER line; no change. |
| nit: `source &&`, placement | Kept (r6 answer). |
| nit: named parameters used once | Already in "Not covered". |
