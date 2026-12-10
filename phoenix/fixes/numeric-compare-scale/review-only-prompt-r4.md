You are reviewing a proposed fix to the Firebird database engine (C++) before it is offered to the Firebird maintainers as a pull request. Review it the way a Firebird core developer would, and be hard to please: the bar is "would a core developer have written exactly this, and does it change nothing that works today".

Background: earlier review rounds (r3) passed this change apart from one blocker: where master raised "numeric value is out of range" on an indexed lookup, this change gave a wrong count instead, because of an older index bug (the search value is rounded to the column's scale). That index bug is now FirebirdSQL/firebird#9438, fixed by a separate, already-posted PR #9439 (diff given below). This PR is meant to merge after #9439. Your job: is the change now ready, with #9439 underneath?

Inputs (read all of them):
- The issue: /private/tmp/claude-501/s/708443145185/scratchpad/only-review4/issue-567.md (FirebirdSQL/firebird issue 567)
- This PR's net diff against upstream master: /private/tmp/claude-501/s/708443145185/scratchpad/only-review4/fix.diff (only src/jrd/cvt2.cpp)
- The index fix it sits on, #9439: /private/tmp/claude-501/s/708443145185/scratchpad/only-review4/index-fix-9439.diff (context only, reviewed separately)
- The tests: /private/tmp/claude-501/s/708443145185/scratchpad/only-review4/test.py (runs isql embedded against an engine tree) and /private/tmp/claude-501/s/708443145185/scratchpad/only-review4/core_0236_test.py (a firebird-qa test)
- Source tree with both changes applied (read only, do not edit or build): /Users/mac/projects/phoenix-slots/ncs (branch exp/567-on-9438; doc/README.coding.style for style)
- Four built engines you can run, embedded, through isql (read only - do not rebuild, do not edit anything in these trees):
  - master:              /Users/mac/projects/phoenix-engines/ikr-m
  - #9439 alone:         /Users/mac/projects/phoenix-engines/ikr-fix
  - this PR alone:       /Users/mac/projects/phoenix-engines/ncs-only
  - this PR on #9439:    /Users/mac/projects/phoenix-engines/cmb
  Run them like this, each in its own database under your own temp folder (never in the engine trees):
    unset FIREBIRD_BOOT_BUILD; R=<engine root>; FIREBIRD=$R ISC_USER=SYSDBA $R/bin/isql -q -m -i script.sql
  where script.sql starts with `create database '<your temp dir>/x.fdb';` and ends with `quit;`. Dialect 3. If an isql process does not exit after `quit;`, kill it. Use isql, not a Python driver. Never connect through a server port.
  `python3 <test.py> <engine root>` runs the test file against an engine.

What to check:
1. Correctness on every path: every descriptor combination that can reach the changed code (dtype, scale, which side is which, NULLs, text operands, INT128, DECFLOAT, floating types), overflow behaviour.
2. Above all: does any statement that prepares and runs on "#9439 alone" give a different result, plan, described type (isql `set sqlda_display on`) or error on "this PR on #9439"? And does any statement where master overflowed now give a wrong answer on "this PR on #9439" (check against the natural plan or exact arithmetic)? Measure it on the engines - don't argue it from source. Look especially at indexed lookups where master overflowed: every index key type, ascending and descending, compound keys, OR and IN, strict and non-strict bounds.
3. Siblings with the same root cause left out; say whether each belongs in this fix or is separate.
4. Style against doc/README.coding.style; comments say why.
5. Test coverage gaps.

Also read the pull-request text, /private/tmp/claude-501/s/708443145185/scratchpad/only-review4/PR.md (placeholders in capitals - TIP, ISSUE_HASH, QA_LINE, DEBUG_LINE, CI_LINE - are filled in later). Check every claim in it holds on the engines and nothing a maintainer needs is left out.

Report: findings, each labelled blocker / should-fix / nit, with file:line and - for behaviour - the exact SQL and the output from the engines. Then a final line exactly `VERDICT: merge`, `VERDICT: merge after fixes` or `VERDICT: rework`. Don't modify any file outside your own temp folder.
