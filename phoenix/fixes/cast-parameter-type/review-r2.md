# Review r2 - 7ae1365375 (issue 5748)

Fresh reviewer, same inputs as r1 (diff, issue, tests, source tree), net diff against master `991799369b`. Shortened from the returned text; its scripts are in [r2-sweep/](r2-sweep/).

**VERDICT: merge after fixes.** No blocker. 5,557 statement runs across five configurations: every statement that prepares or runs on master gives the same parameter types, column types and values on the fix.

## Read in source

- The 3-argument `DsqlDescMaker::fromNode` caches nothing; `CastNode::dsqlPass` computes the source's cached descriptor after the parameters are typed, so outer contexts find it known and change nothing. The extra `make()` already ran on master straight after, so no new error path. No `fb_assert` on the new path; `makeFromList` accepts an unknown entry.
- Engine-built CastNodes (IN-list common type, UNION coercion, COLLATE) have a typed source, so the new branch is a no-op for them (also measured).

## Findings

- **should-fix:** `cast(case when id = 1 then ? end as integer)` and `cast(case when 1 = 1 then ? else null end as varchar(5))` describe the parameter as SQL_NULL (32766) on both builds, while `id = case when id = 1 then ? end` gives LONG. `ValueIfNode::dsqlPass` types the `?` from the NULL branch, so the source isn't unknown and the hand-down skips it. Executing with 5 fails on both ("conversion error from string"). Possible remedy (theory): `isUnknown() || isNull()`. Fix here or name it as a follow-up.
- **nit:** QA test NOTES name the old branch and base `fbf44296b7`. The test passes on the fix and fails on master with firebird-qa's default charset NONE (measured).
- **nit:** `makeTargetDesc`'s NOT NULL domain handling has no effect for CASE/IIF (the parameters come out Nullable through the `hasOldDesc` merge). Arguably right - the unused branch may be NULL - but the lambda reads as if NOT NULL survives.
- **nit (out of scope):** named parameters are left out for the whole statement; blunt but safe, say so in the PR.
- **nit (out of scope):** COALESCE, NULLIF, `? || ?`, `-?`, `? + ?`, TRIM, SUBSTRING, MAXVALUE, a subquery and CASE with FORMAT still fail on both builds, mostly in the inner node's own pass. COALESCE belongs in its own issue.
- **nit (style):** the comment is five lines arguing with alternatives - one or two lines like the code around it; no blank line between comment and code; the lambda braces could be indented like `makeZoneDesc`.

## Measured, no action

Explicit charset targets under a UTF8 attachment describe as a plain cast does on master; OCTETS, CHAR(3), values into VARCHAR(3) (truncation error), BOOLEAN, BLOB, INT128 max, DECFLOAT(16), NUMERIC(5,1) rounding all behave; UPDATE OR INSERT ... RETURNING and MERGE with a cast CASE now prepare and run. `cast(lower(?) as integer)` gives LONG, as master's `id = lower(?)` does.

## Sweep

| run | statements | work on master | changed on fix | newly working | fail on both |
|---|---|---|---|---|---|
| sweep-r2.sql, dialect 3, db NONE, attachment NONE | 1345 | 781 | 0 | 249 | 315 |
| same, attachment UTF8 | 1345 | 781 | 0 | 249 | 315 |
| same, db UTF8 + attachment UTF8 | 1345 | 781 | 0 | 249 | 315 |
| sweep-r2-d1.sql, dialect 1 | 1313 | 757 | 0 | 249 | 307 |
| author sweep.sql | 105 | 36 | 0 | 37 | 32 |
| extra.sql | 42 | 8 | 0 | 22 | 12 |
| repro.sql | 7 | 2 | 0 | 5 | 0 |
