You are reviewing a proposed fix to the Firebird database engine (C++) before it is offered to the Firebird maintainers as a pull request. Review it the way a Firebird core developer would, and be hard to please: the bar is "would a core developer have written exactly this, and does it change nothing that works today".

Inputs (read all of them):
- The issue: /private/tmp/claude-501/s/708443145185/scratchpad/only-review3/issue-567.md (FirebirdSQL/firebird issue 567)
- The net diff against upstream master: /private/tmp/claude-501/s/708443145185/scratchpad/only-review3/fix.diff
- The tests: /private/tmp/claude-501/s/708443145185/scratchpad/only-review3/test.py (runs isql embedded against an engine tree) and core_0236_test.py (a firebird-qa test)
- Source tree with the fix applied (read only, do not edit or build): /Users/mac/projects/phoenix-slots/ncs  (doc/README.coding.style for style)
- Two built engines you can run, embedded, through isql (read only - do not rebuild, do not edit anything in these trees):
  - master: /Users/mac/projects/phoenix-slots/ncs-m/gen/Release/firebird
  - fix:    /Users/mac/projects/phoenix-slots/ncs/gen/Release/firebird
  Run them like this, each in its own database under your own temp folder (never in the engine trees):
    unset FIREBIRD_BOOT_BUILD; R=<engine root>; FIREBIRD=$R ISC_USER=SYSDBA $R/bin/isql -q -m -i script.sql
  where script.sql starts with `create database '<your temp dir>/x.fdb';` and ends with `quit;`. Dialect 3. If an isql process does not exit after `quit;`, kill it. Use isql, not a Python driver.
  `python3 <test.py> <engine root>` runs the test file against an engine.

What to check:
1. Correctness on every path: every descriptor combination that can reach the changed code (dtype, scale, which side is which, NULLs, text operands, INT128, DECFLOAT, floating types), overflow behaviour, platforms where Int128 is not a native type.
2. Above all: does any statement that prepares and runs on master give a different result, a different plan, a different described type (isql `set sqlda_display on`), or a different error on the fix? Measure it on both engines - don't argue it from source. Think about who else calls the changed functions (grep the callers) and what the changed descriptor flows into (casts, hash tables, sort keys, index keys, partial/expression indices, IN lists, window functions, MERGE, UPDATE OR INSERT matching, DISTINCT/GROUP BY, constraints, PSQL).
3. Siblings: other code paths with the same root cause that the fix leaves out. Say whether each one belongs in this fix or is a separate issue.
4. Style against doc/README.coding.style and the code around it; comment quality (comments say why); would a core developer write it differently or more simply?
5. Test coverage: is anything you found missing from the tests?

Report: findings, each labelled blocker / should-fix / nit, each with the file:line and - where it's about behaviour - the exact SQL and the output from both engines. Then a final line exactly `VERDICT: merge`, `VERDICT: merge after fixes` or `VERDICT: rework`. Don't modify any file outside your own temp folder.

Also read the pull-request text the author drafted, /private/tmp/claude-501/s/708443145185/scratchpad/only-review3/PR.md (placeholders in capitals - TIP, ISSUE_HASH, ISSUE_INDEX, QA_LINE, DEBUG_LINE, CI_LINE - are filled in later). Check that every claim in it holds on the engines and that nothing a maintainer would need to know is left out.
