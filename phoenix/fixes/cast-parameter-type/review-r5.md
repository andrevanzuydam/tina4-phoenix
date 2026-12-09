# Review r5 - bcfb13d81f (issue 5748)

Fresh reviewer, same inputs plus the draft PR text, read as a maintainer would. Shortened from the returned text; scripts in [r5-sweep/](r5-sweep/).

**VERDICT: merge after fixes** - fixes to the PR text only, no problem in the code. 147 distinct statements: every one that prepares or runs on master describes the same and returns the same on the fix, under database default charsets NONE, UTF8 and WIN1252, connection charsets (`-ch`) UTF8 and WIN1252, and dialect 1. firebird-qa test: red on master, green on the fix.

## Findings

- **should-fix (PR text):** the Testing table says "connection charsets", but `run.sh` only sets the database default charset. With a real connection charset UTF8 a WIN1252 target describes as `len: 40 charset: 4 UTF8`, as the direct cast does. The reviewer reran with `-ch UTF8` and `-ch WIN1252`: nothing changed. Say "database default charsets" or back it with `-ch` runs.
- **nit (PR text):** "Not covered" misses shapes that still fail: CASE/DECODE whose test and results are all parameters, a subquery source, `max(?)`, `lag(?) over (...)`, a derived-table column.
- **nit (PR text):** the NULL-branch reasoning: a comparison does retype a CASE parameter typed from NULL (by merging), so "needs the CASE itself retyped" isn't the reason; the reason is that it would change the description of a statement that prepares today.
- **nit (PR text):** "nothing is cached on the source" - the source node itself; its children cache `dtype_unknown`, which is recomputed. Name both builds in the Testing line; say this is the CAST part split from `fix/parameter-types-in-expressions`, which the issue comments point at.
- **nit (style):** the new comment line sits under ASF's signed note and reads as part of it - blank line or above the lambda. Placement in `setParameterType` vs `dsqlPass` is taste.
- **nit (tooling):** `compare.py` mislabels one-line `execute block ... end^` statements and misses `merge`/`with`; the author's multi-line blocks aren't affected.

## Checked, no defect

Named-parameter gate; repeated typing through `hasOldDesc` (target type, nullable - matches `col = case ...`); types through CASE describe as a direct cast for CHAR, charsets, OCTETS, BLOB, BOOLEAN, time zones, DECFLOAT, INT128, NUMERIC, FLOAT, SMALLINT, TYPE OF COLUMN, domains; values and errors match the direct cast; FORMAT; CTEs, recursive CTE, UPDATE OR INSERT, MERGE; no `fb_assert` on these paths (read).

## Sweep

| Script | Statements | Work on master | Changed | Newly working |
|---|---|---|---|---|
| sweep5.sql (5 charset configurations) | 103 | 55 | 0 | 29 |
| sweep5-d1.sql | 103 | 53 | 0 | 27 |
| extra5.sql | 31 | 7 | 0 | 8 |
| types5.sql | 13 | 0 | 0 | 12 |
