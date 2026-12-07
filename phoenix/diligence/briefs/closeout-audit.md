# Close-out audit brief

**Testing method (read before writing or judging any test):** /Users/mac/.claude/skills/firebird-phoenix/references/testing-method.md - isql by default; `set sqlda_display on` + `set planonly on` for how parameters are described; PSQL `execute statement`/`execute block` for parameters in the engine; the Python driver never for parameter bugs (it types parameters from the value); match the reporter's tool, charset, dialect and server mode; released versions with phoenix/qa/old-red.sh.

Our close-out comments said "fixed / can't reproduce, I think this can be closed" on upstream Firebird issues. Two were wrong (#3352: no code changed, rounding not hit in our environment; #1361: the Python driver hid the bug by sending parameters as their value's type). You audit a list of our other close-outs against the standard in /Users/mac/.claude/skills/whats-needed/SKILL.md ("Before saying this can be closed") and references/firebird.md. Read both first.

**Rules:** read-only on GitHub (`gh issue view`, `gh pr list/view`, `gh api` GETs only - never comment, label or close). Don't edit files except your report. Builds: none. You may run SQL on the master engine at /Users/mac/projects/phoenix-slots/m/gen/Release/firebird (embedded isql: `FIREBIRD=<root> <root>/bin/isql`; never set FIREBIRD_BOOT_BUILD) in a scratch folder under /private/tmp/claude-501/s/708443145185/scratchpad/audit-<your id>/; stop anything you start.

**Inputs:** a list of issue numbers. For each: our comment (`gh issue view <n> --repo FirebirdSQL/firebird --comments`, author andrevanzuydam), our triage script and output (the comment links `phoenix/triage/issues/<n>` on branch `triage/<n>`: `git -C /Users/mac/projects/tina4-phoenix show origin/triage/<n>:phoenix/triage/issues/<n>/<file>`), the issue text, the source (`git -C /Users/mac/projects/tina4-phoenix log/show/blame upstream/master`).

**For each issue decide:**
1. **Fixing commit:** find the commit that changed the behaviour (`git log -S`, `-G`, `--grep 'CORE-<m>'`, blame on the code path). Give the hash and one line. If you can't find one, say what you searched.
2. **Reporter's path:** did our test reproduce the way the reporter did (tool, driver, typed parameters, dialect, charset, server mode, platform)? If our test used the Python driver for a parameter bug, say whether that hides it.
3. **The reporter's question:** did we answer the actual complaint or only replay one example?
4. **Verdict**, one of:
   - `HOLDS` - fixing commit found, our test exercises the reporter's path; the close-out stands.
   - `HOLDS-NEEDS-TEST` - holds, and a firebird-qa test would let them close it (none exists: check /Users/mac/projects/firebird-qa/tests for gh_<n>/core_<m> or the issue in a test header).
   - `WEAK` - plausibly fixed but no commit found or the path differs; say exactly what would settle it.
   - `WRONG` - our claim doesn't stand (no change and a likely environment effect, or the driver hid it); draft a 2-3 sentence correction in Andre's plain voice ending `Prepared with help from Claude (AI); I reviewed it.`

**Output:** write /Users/mac/projects/tina4-phoenix/phoenix/diligence/closeout-audit/<first-issue>-batch.md with one section per issue (verdict, commit or what was searched, path, question, draft correction if WRONG, what a firebird-qa test would check). **Final message**, one line per issue: `#<n> <VERDICT> <commit or ->: <8-15 words>`.
