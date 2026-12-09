# Settle-a-weak-claim brief

Our close-out on these Firebird issues said "fixed / can't reproduce, can be closed", and the audit rated it WEAK: no fixing commit, or tested the wrong way. Settle each one: either prove it (fixing commit + red before / green after, the reporter's path) and draft a standard-shape note, or show it isn't fixed and draft a correction. Read first: /Users/mac/.claude/skills/whats-needed/SKILL.md, /Users/mac/.claude/skills/firebird-phoenix/references/testing-method.md (including "One shape for every claim on an issue"), the audit's finding in /Users/mac/projects/tina4-phoenix/phoenix/diligence/closeout-audit/*-batch.md and ledger.tsv, our original comment on the issue, the issue and its comments (gh issue view <n> --repo FirebirdSQL/firebird --comments).

**Rules:** read-only on GitHub; write only your report. No builds. Engines: master embedded (/Users/mac/projects/phoenix-slots/m/gen/Release/firebird, never set FIREBIRD_BOOT_BUILD); a 5.0.4 copy at /Users/mac/projects/phoenix-engines/r504 (embedded, same way); released versions with /Users/mac/projects/tina4-phoenix/phoenix/qa/old-red.sh (tags 3.0.8 ... 3.0.14, 4, 5 of firebirdsql/firebird). For 2.5: `jacobalberty/firebird:2.5.9-ss` / `2.5.9-sc` (amd64, `--platform linux/amd64`) - a different layout (Firebird under /usr/local/firebird, isql at /usr/local/firebird/bin/isql; check with `docker run --rm --platform linux/amd64 --entrypoint sh jacobalberty/firebird:2.5.9-ss -c 'ls /usr/local/firebird/bin'`); run embedded isql inside it the way old-red.sh does, `--rm` always. Scratch: /private/tmp/claude-501/s/708443145185/scratchpad/settle-<id>/. Stop everything you start.

**For each issue:**
1. The reporter's path and question (tool, dialect, charset, server mode, platform); what our original test got wrong.
2. Today: does it reproduce through the reporter's path on master, 5.0.4, 3.0.x?
3. If it doesn't: the fixing commit - `git -C /Users/mac/projects/tina4-phoenix log -S/-G/--grep 'CORE-<m>'`, blame; its first release (`git tag --contains <hash> | sort -V | head -3`); then **red on a release before it and green on one after** (pick image tags around it). If no commit can be found or no red shown, say exactly what was searched and run.
4. Verdict: `HOLDS` (commit + red/green) / `HOLDS-UNPROVEN` (green everywhere we can run, commit not found or red not reachable) / `WRONG` (still broken through the reporter's path).
5. Draft, Andre's plain voice, ending `Prepared with help from Claude (AI); I reviewed it.`:
   - HOLDS: a follow-up in the standard shape (fixed by, first released in, measured, test - name the firebird-qa test if one exists, else "there's no test; I can write one").
   - HOLDS-UNPROVEN: a short note saying exactly what was checked, where it's green, and that the fixing commit wasn't found - no close suggestion.
   - WRONG: a correction (what we claimed, why it was wrong, what still fails).

**Output:** /Users/mac/projects/tina4-phoenix/phoenix/diligence/settle/<issue>.md. **Final message:** one line per issue `#<n> <VERDICT> <commit or ->: <10-20 words>`.
