# Needs-check brief - what does an open issue actually need?

You decide, for open Firebird issues that we wrongly called fixed (we've posted corrections), what is actually needed before anyone writes code. Read and apply /Users/mac/.claude/skills/whats-needed/SKILL.md and references/firebird.md, and /Users/mac/.claude/skills/firebird-phoenix/references/testing-method.md, first.

**Rules:** read-only on GitHub (gh issue/pr view and list, gh api GETs). Write only your report. No builds. You may run SQL on master (/Users/mac/projects/phoenix-slots/m/gen/Release/firebird, embedded isql, never FIREBIRD_BOOT_BUILD) and on released versions with `/Users/mac/projects/tina4-phoenix/phoenix/qa/old-red.sh <script.sql> [tags] [master]` (`OLDRED_CHARSET` for the database charset), in a scratch folder under /private/tmp/claude-501/s/708443145185/scratchpad/needs-<id>/; stop anything you start.

**Inputs per issue:** the issue and all its comments (`gh issue view <n> --repo FirebirdSQL/firebird --comments` - read the old Jira-era discussion carefully, maintainers often stated the design there), our correction and the audit's finding in /Users/mac/projects/tina4-phoenix/phoenix/diligence/closeout-audit/*-batch.md, and the source (`git -C /Users/mac/projects/tina4-phoenix show upstream/master:<path>`, `git log`, `git blame`).

**Answer for each issue:**
1. **Already being done?** PRs by number in every spelling (#n, GH-n, CORE-m) and by the function the fix would touch; linked or duplicate issues; anything a maintainer said they'd do.
2. **What the maintainers said:** quote the deciding sentences (under 15 words each) with who and when. Did they call it by design, a limitation, wanted, or a design question?
3. **Bug, by design, limitation, or design question?** Your judgement with the evidence.
4. **Still reproducible today, the official way:** the reporter's path (isql first), master and at least one release - show the command and the deciding output lines.
5. **If it's a bug: the smallest fix,** read in source - the function and line, what to change, what it might break (firebird-qa tests that pin the current behaviour: grep /Users/mac/projects/firebird-qa/tests). Say how sure you are.
6. **The test** that would prove it: firebird-qa name (`core_<jira>_test.py` for old issues, `gh_<n>_test.py` otherwise) and what it checks.
7. **Recommendation:** `FIX` (clear bug, clear small fix, nobody on it) / `ASK` (design question or the right behaviour is unclear - draft the question for the developers, 3-6 sentences, Andre's plain voice, ending `Prepared with help from Claude (AI); I reviewed it.`) / `LEAVE` (by design, not reproducible from a script, or someone else has it - say what, if anything, we should comment).
8. **Cost** of the fix if FIX: rough size (lines, files), risk, whether it needs a debug build or a server-mode run.

**Output:** /Users/mac/projects/tina4-phoenix/phoenix/diligence/needs/<issue>.md, one file per issue. **Final message:** one line per issue: `#<n> <FIX|ASK|LEAVE>: <10-20 words>`.
