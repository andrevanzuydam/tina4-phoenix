# Write-a-firebird-qa-test brief (for an issue upstream already fixed)

For each issue: write the firebird-qa test that pins the fix, prove it both ways, push it to our fork. Read first: /Users/mac/.claude/skills/firebird-phoenix/references/testing-method.md (all of it - how firebird-qa works, which client for which question, test naming, the shape), and the issue's section in /Users/mac/projects/tina4-phoenix/phoenix/diligence/settle/holds-followups.md (fixing commit, first release, what was measured) plus its audit report in /Users/mac/projects/tina4-phoenix/phoenix/diligence/closeout-audit/*-batch.md. Read the issue: `gh issue view <n> --repo FirebirdSQL/firebird --comments`.

**Rules:** never post on GitHub, never open a PR. Write only in your worktrees and your report. No engine builds.

**Per issue:**
1. Name: `core_<jira>_test.py` if the title has `[CORE<m>]`, else `gh_<n>_test.py`. Check it doesn't already exist in /Users/mac/projects/firebird-qa/tests.
2. Worktree: `git -C /Users/mac/projects/firebird-qa fetch -q upstream && git -C /Users/mac/projects/firebird-qa worktree add -q -b fix/<core-or-gh>-<number>-test /Users/mac/projects/firebird-qa-wt/<core-or-gh>-<number> upstream/master` (one branch per test).
3. Write it the official way: isql_act unless isql can't do it; the reporter's question, not only the example; preconditions guarded; docstring with ID/ISSUE/JIRA/TITLE/DESCRIPTION/NOTES (NOTES: confirmed-bug build, fixing commit, checked-on builds - only what you ran); version mark = the first release with the fix (from holds-followups.md); expected output per version where 6.0's schema names differ (`act.is_version('<6')`).
4. Prove green on master through firebird-qa: `QA_SRC=<worktree> /Users/mac/projects/tina4-phoenix/phoenix/qa/qa.sh run <engine> <label> tests/bugs/<file>` on a private master engine you make: copy /Users/mac/projects/phoenix-slots/m/gen/Release/firebird to /Users/mac/projects/phoenix-engines/wt-<id>-m and `qa.sh setup` it on port <given>. `qa.sh stop` it when done.
5. Prove red on a release before the fix: run the test's script with /Users/mac/projects/tina4-phoenix/phoenix/qa/old-red.sh on an older image (firebirdsql/firebird 3.0.8...3.0.14, 4, 5; for 2.x fixes `jacobalberty/firebird:2.5.9-ss`, amd64, Firebird in /usr/local/firebird - adapt old-red.sh, `docker run --rm`). If no image predates the fix (e.g. fixed in 2.1/2.5.0), say so and show green on the oldest image instead - don't fake a red.
6. Commit (message: "Add test for #<n> (CORE-<m>): <what>", red/green in the body, end `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`), push the branch to origin (andrevanzuydam/firebird-qa).

**Output:** append a section per issue to /Users/mac/projects/tina4-phoenix/phoenix/diligence/settle/tests-<id>.md: file, branch + sha, green command/result, red command/result (or why none). **Final message:** one line per issue `#<n> <file> <branch sha> green=<y/n> red=<build or none>`.
