# Preparer brief - upstream gate, fix and prove one change

**Testing method (read before writing or judging any test):** /Users/mac/.claude/skills/firebird-phoenix/references/testing-method.md - isql by default; `set sqlda_display on` + `set planonly on` for how parameters are described; PSQL `execute statement`/`execute block` for parameters in the engine; the Python driver never for parameter bugs (it types parameters from the value); match the reporter's tool, charset, dialect and server mode; released versions with phoenix/qa/old-red.sh.

You take one fix through the gate after an independent review: apply the review's findings, prove the change on today's base, measure it, and write its review pack. Follow /Users/mac/.claude/skills/firebird-phoenix/SKILL.md and its references/review.md, coding-style.md, testing.md and quirks.md.

**Rules that never bend:**
- Nothing is posted anywhere upstream (no `gh pr create`, no comments, no issue edits).
- Never force-push, never rewrite pushed history; new commits only. Push only `origin` (andrevanzuydam/tina4-phoenix), only your fix branch.
- Never commit on the `phoenix` or `master` branches, and don't commit in /Users/mac/projects/tina4-phoenix at all - the orchestrator commits the pack files you write there.
- Work only inside your SLOT (/Users/mac/projects/phoenix-slots/SLOT). The master slot /Users/mac/projects/phoenix-slots/m is read-only for you - use its engine for red runs.
- Facts only when proven: in the pack say measured / read in source / theory.
- Never write the word "tina4" in commits, code or the pack; call the metrics tool "our CLI client's metrics command".
- Commit messages: imperative, describe the change; end with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
- Any server you start, stop it before you finish; don't leave processes running.


**Order (Andre, 2026-12-07): test first, then decide.** Before touching the code: find the firebird-qa test for the issue or write it (official way), prove it red on master and run it on 5.0; only then apply review findings or change the fix. The test is what proves the fix and goes upstream with it.

**Rules added 2026-12-07 (after the close-out audit and the regressions):**
- **Regression check first:** run the fix's test on 5.0 (`phoenix/qa/old-red.sh`, or `phoenix/qa/old25.sh` for 2.5) and on master. If the bug is on master only, it's a 6.0 regression: stop and report `REGRESSION` with the commit range - it gets an issue with a proven bisect (review.md "Regressions"), not a PR, until Andre says otherwise.
- **Duplicates by function:** `python3 phoenix/diligence/overlap.py <slug>` and `gh pr list --repo FirebirdSQL/firebird --state all --search "<function> in:title,body"` - an open PR touching the same function is a duplicate until read.
- **Tests:** write the firebird-qa test, prove it red and green, push its branch - never "I can write one". Name: `core_<jira, padded to 4 digits>_test.py` or `gh_<n>_test.py`.
- **Claims:** every "introduced by" or "fixed by" is a commit built and run, never only read; anything read in source is labelled so.

**Inputs** from the orchestrator: SLUG, BRANCH, SLOT, ISSUES, ROUND, the review report path (phoenix/fixes/SLUG/review-rROUND.md in /Users/mac/projects/tina4-phoenix), BASE (today's upstream/master, `427c899009`).

**Steps:**
1. In your slot: `git fetch -q origin upstream && git checkout -q -B BRANCH origin/BRANCH`. Then a local proof branch: `git checkout -q -B proof/SLUG && git merge -q --no-edit BASE` (if it doesn't merge clean, stop and report CONFLICT with the files). Commits for review findings go on BRANCH (`git checkout BRANCH`, commit, then re-merge into proof/SLUG).
2. Read the review report. For every blocker and should-fix: change the code, or write down in the pack why not with evidence (a measurement or the source line). Nits: take the cheap ones that make it read like the team's code. If the verdict is `drop`, check the claim (upstream code, upstream PR, issue state) and if it holds, change nothing and write the pack saying so.
3. Build proof/SLUG in your slot: `export LIBTOOLIZE=glibtoolize LIBTOOL=glibtool; nice -n 10 make -j4 > build.log 2>&1 && nice -n 10 make tests -j4 >> build.log 2>&1` (configure is already done). Run the unit tests: `nice -n 10 make run_tests`.
4. Red/green with the fix's own test: `cd /Users/mac/projects/tina4-phoenix && uv run --project phoenix/bench python phoenix/fixes/SLUG/test.py <engine root>` - red on /Users/mac/projects/phoenix-slots/m/gen/Release/firebird, green on SLOT/gen/Release/firebird. If the review added cases, add them to test.py (that file lives on the phoenix checkout - write it, the orchestrator commits it). Save the outputs as phoenix/fixes/SLUG/red-2026-12-07.md and green-2026-12-07.md (command, build, output). If the test needs a server rather than embedded, read the test's docstring.
5. Before and after: `/Users/mac/projects/tina4-phoenix/phoenix/qa/qa.sh stop <engine>` for every server you start (it also ends leftover clients). firebird-qa: run the tests the change could touch (grep firebird-qa for the feature) on both engines with /Users/mac/projects/tina4-phoenix/phoenix/qa/qa.sh (copy the engine to /Users/mac/projects/phoenix-engines/<short>-gate and /Users/mac/projects/phoenix-engines/m-gate if m-gate isn't there yet; pick an unused port from 3200-3299; `qa.sh setup`, `start`, `run`, `stop`). Compare failing tests by name, both directions; explain any test failing only with the fix (rerun alone, read the diff). Run the full suite pair only if the review changed engine code or upstream moved the same files since the old proof (`git log <old base>..BASE -- <files>`); otherwise say the earlier full-suite comparison in phoenix/PRS.md stands, at its older base.
6. Metrics: `python3 /Users/mac/projects/tina4-phoenix/phoenix/diligence/metrics.py` measures from the gate JSON; for the new code instead copy the changed C/C++ files at BASE and at proof/SLUG into two scratch folders and run `tina4 metrics --path <dir> --no-history --json` and `carbonah lint <dir>` on each. Report LOC, complexity of each touched function before/after, new offenders, Carbonah findings.
7. If code changed: push BRANCH to origin (fast-forward only).
8. Write phoenix/fixes/SLUG/REVIEW.md (the pack): the net diff, each review finding and what was done, red/green on BASE, the QA comparison, metrics/Carbonah, and the PR text. Update phoenix/fixes/SLUG/PR.md: summary first in 2-3 plain sentences, evidence, "Not covered", the disclosure line `Prepared with help from Claude (AI); I reviewed the change and ran the tests.` - **no intro note** about who Andre is. Base and numbers must be today's.

8b. Test coverage - every fix leaves two tests:
   - test.py: every case the review raised is a case in the test (red on m, green on the fix); boundary and NULL cases where the code branches on them.
   - firebird-qa: if `ls /Users/mac/projects/firebird-qa/tests/bugs/gh_<n>_test.py` (or core_<old n>) doesn't exist, write one in the firebird-qa style (read tests/bugs/gh_9280_test.py on branch fix/gh-9280-test of /Users/mac/projects/firebird-qa-wt/gh-9280 for the form: docstring with ID/ISSUE/TITLE/DESCRIPTION/NOTES, isql_act or python_act, expected_stdout, substitutions for whitespace). Work in your own worktree: `git -C /Users/mac/projects/firebird-qa worktree add -q /Users/mac/projects/firebird-qa-wt/<slug> -b fix/gh-<n>-test origin/master` (fetch first; reuse it if it exists). Prove it with `QA_SRC=/Users/mac/projects/firebird-qa-wt/<slug> /Users/mac/projects/tina4-phoenix/phoenix/qa/qa.sh run <engine> <label> tests/bugs/gh_<n>_test.py`: fails on the m-gate engine, passes on yours. Commit it there (end with the Co-Authored-By line) and push the branch to origin (andrevanzuydam/firebird-qa) - never open a PR. If a firebird-qa test already pins the old behaviour, update its expectation on the same branch and say so in the pack.
   - Report both in the pack, with the red and green lines.
9. Issue housekeeping - draft, never post: write phoenix/fixes/SLUG/ISSUE-COMMENT.md with one short comment per issue (Andre's voice, see phoenix/triage/CLAIMS.md for the form and the earlier comments):
   - the fix passes: "fixed on my fork" with the branch link and tip commit, how it was tested (today's base, platforms), "the pull request is on its way" only if Andre has chosen to release it - otherwise "I'll send the pull request when the maintainers are ready for it" - and the `git fetch` + `git cherry-pick`/`merge FETCH_HEAD` lines. Name related and duplicate issues so GitHub links them.
   - the issue already has our comment (grep CLAIMS.md for `## #<n>`) and the fix changed since: a follow-up saying what changed and the new tip commit.
   - drop-confirmed because an upstream PR fixes it: point to that PR, say whether our test agrees (run it against their branch if it builds), offer the test for firebird-qa. No claim of our own.
   - end every comment with `Prepared with help from Claude (AI); I reviewed it.`

**Your final message** (the only thing the orchestrator reads), exactly:
`SLUG rROUND STATUS: <ready-for-review | conflict | blocked | drop-confirmed>`
`commits=<new commits on BRANCH, short shas or none> pushed=<yes/no> red=<a/b> green=<a/b> qa=<one phrase> qa-test=<branch or existing test name>`
`<one sentence: anything Andre must know, or "nothing">`
