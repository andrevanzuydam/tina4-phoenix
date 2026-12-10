You are reviewing a change to the Firebird database engine (C++) that will be pushed as a new commit to an open pull request, FirebirdSQL/firebird#9439 (issue #9438: an index lookup misses rows when the search value has more decimal places than the column). Review it the way a Firebird core developer would, and be hard to please: the bar is "would a core developer have written exactly this, and does it change nothing that works today".

The PR was reviewed many rounds already; this round is about the new commit only, in the context of the whole PR:
- The new commit: /private/tmp/claude-501/s/708443145185/scratchpad/ikr-review18/new-commit.diff. It (1) gives scale-0 exact columns (SMALLINT, INTEGER, BIGINT, NUMERIC(n,0)) their own marker irb_scale_zero, so compress() makes their 64-bit/128-bit keys at scale 0 instead of the search value's scale (a NUMERIC(38,38) value on BIGINT clamped to MIN/MAX: "bigint = cast(1 as numeric(38,38))" found nothing); (2) for double keys of exact columns, converts an INT64/INT128 search value finer than the column through Decimal128 (no traps) to get the correctly rounded double, since CVT_get_double's int128->double then divide-by-10^n rounds twice ("numeric(4,2) = cast(-0.07 as numeric(38,38))" found nothing).
- The whole PR against upstream master: /private/tmp/claude-501/s/708443145185/scratchpad/ikr-review18/pr.diff
- The test script: /private/tmp/claude-501/s/708443145185/scratchpad/ikr-review18/test.py (python3 test.py <engine root>; runs isql embedded). The PR text: /private/tmp/claude-501/s/708443145185/scratchpad/ikr-review18/PR.md (to be updated for the new commit).
- Source tree with the PR applied (read only): /Users/mac/projects/phoenix-slots/ncs (doc/README.coding.style for style)
- Engines you can run, embedded, through isql (read only, never rebuild or edit them):
  - master:          /Users/mac/projects/phoenix-engines/ikr-m
  - PR before this:  /Users/mac/projects/phoenix-engines/ikr-fix
  - PR with this:    /Users/mac/projects/phoenix-engines/ikr2
  Run: unset FIREBIRD_BOOT_BUILD; R=<engine root>; FIREBIRD=$R ISC_USER=SYSDBA $R/bin/isql -q -m -i script.sql, where script.sql starts with `create database '<your temp dir>/x.fdb';` and ends with `quit;`. Each in its own database under your own temp folder. Never connect through a server port. Use isql.

Measured by the author (check, don't trust): test.py 175/175 on ikr2, 19 failures on ikr-fix, 112 on master; the 12,781-statement index sweep goes from 42 to 34 index/natural mismatches with no new one; an OR sweep goes from 139 to 131 wrong with none new; one statement that gave a silent wrong 0 through the index now raises "numeric value is out of range", as its natural plan does on master (issue 567): bigint v between 922337203685477580.0 and 922337203685477581.0.

What to check:
1. Every path into the changed code: dtype and scale of value and column, signs, NULL, text, DECFLOAT and DOUBLE values (untouched?), ascending/descending/compound/expression/partial indexes, IN lists, OR, joins, PSQL, DML, unique/foreign key checks (do inserts or constraint checks ever pass the new marker? could a key be built differently at insert than at lookup?), index creation, navigational scans (ORDER BY through the index), DECFLOAT traps and rounding modes (SET DECFLOAT ROUND / TRAPS).
2. Above all: does any statement that gives the right answer on "PR before this" give a different result, plan or error on "PR with this"? Measure on the engines. Any statement that newly raises?
3. Is the Decimal128 route right in every case it's taken (int64 too, values beyond 34 digits, values far outside the column's range, negative zero), and is it needed for INT64 values?
4. Siblings left out; style; comments say why.
5. Test gaps.

Report findings labelled blocker / should-fix / nit, with file:line and for behaviour the exact SQL and outputs. End with exactly `VERDICT: merge`, `VERDICT: merge after fixes` or `VERDICT: rework`. Don't modify any file outside your own temp folder.
