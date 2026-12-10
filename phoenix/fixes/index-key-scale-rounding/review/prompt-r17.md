You are reviewing a proposed fix to the Firebird database engine (C++) before it is offered to the Firebird maintainers as a pull request. Review it the way a Firebird core developer would, and be hard to please: the bar is "would a core developer have written exactly this, and does it change nothing that works today".

Inputs (read all of them):
- The bug: /private/tmp/claude-501/s/708443145185/scratchpad/ikr-review17/bug.md
- The diff against upstream master: /private/tmp/claude-501/s/708443145185/scratchpad/ikr-review17/fix.diff
- The tests: /private/tmp/claude-501/s/708443145185/scratchpad/ikr-review17/test.py (isql, embedded, against an engine tree: `python3 test.py <engine root>`), a sweep (/private/tmp/claude-501/s/708443145185/scratchpad/ikr-review17/gen.py generates SQL, run.sh <engine root> <out> runs it, compare.py compares outputs - read their docstrings), and a firebird-qa test /private/tmp/claude-501/s/708443145185/scratchpad/ikr-review17/gh_NNNN_test.py.
- Source tree with the fix applied (read only, do not edit or build): /Users/mac/projects/phoenix-slots/ncs (doc/README.coding.style for style)
- Two built engines you can run, embedded, through isql (read only - do not rebuild or edit anything in these trees):
  - master: /Users/mac/projects/phoenix-slots/ncs-m/gen/Release/firebird
  - fix:    /Users/mac/projects/phoenix-slots/ncs/gen/Release/firebird
  Run them like this, each in its own database under your own temp folder (never inside the engine trees):
    unset FIREBIRD_BOOT_BUILD; R=<engine root>; FIREBIRD=$R ISC_USER=SYSDBA $R/bin/isql -q -m -i script.sql
  where script.sql starts with `create database '<your temp dir>/x.fdb';` and ends with `quit;`. Dialect 3. If an isql process doesn't exit after `quit;`, kill it. Use isql, not a Python driver. Make your temp folder under /private/tmp/claude-501/s/708443145185/scratchpad/.

What to check:
1. Correctness on every path that reaches the changed code: every search-value type (exact numerics at every scale, INT128, text, DOUBLE, DECFLOAT, NULL), ascending/descending indexes, compound keys (the numeric segment first, middle, last), IN lists (IndexScanListIterator), navigational scans (ORDER BY through the index), lower/upper bounds, equality, BETWEEN, STARTING WITH, expression and partial indexes, overflow values, platforms where Int128 isn't native.
2. Above all: does any statement give a different result, plan or error on the fix where master was right? Measure it on both engines - don't argue it from source. Who else reads the changed flags (exclusion of the bound), and could the change affect anything other than reads through an index - plans, selectivity, inserts, unique/foreign key checks?
3. Is the rows-to-recheck assumption sound: when the bound is forced inclusive, is the boolean always re-evaluated on the fetched rows, on every path (bitmap scan, navigational scan, IN-list, the optimizer's own plans)?
4. Cost and shape: what does the change cost (extra keys read, plan changes), and is there a simpler or more precise way a core developer would write it? Does the condition cover exactly the cases where the key can be rounded - no fewer, and not needlessly more?
5. Siblings: other code paths with the same root cause that the fix leaves out. Say whether each one belongs in this fix or is a separate issue.
6. Style against doc/README.coding.style and the code around it; comment quality.
7. Test coverage: anything you found that the tests miss.

Report: findings, each labelled blocker / should-fix / nit, each with file:line and - where it's about behaviour - the exact SQL and the output from both engines. Then a final line exactly `VERDICT: merge`, `VERDICT: merge after fixes` or `VERDICT: rework`. Don't modify any file outside your own temp folder.

Also read the pull-request text the author drafted, /private/tmp/claude-501/s/708443145185/scratchpad/ikr-review17/PR.md (placeholders in capitals - ISSUE, TIP, TESTPY, QA_BRANCH, QA_LINK, QA_LINE, DEBUG_LINE, CI_LINE - are filled in later). Check that every claim in it holds on the engines and that nothing a maintainer would need to know is left out.
