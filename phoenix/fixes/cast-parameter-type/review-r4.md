# Review r4 - f1f0840764 (issue 5748)

Fresh reviewer, same inputs (diff, issue, tests, source tree). Shortened from the returned text; scripts in [r4-sweep/](r4-sweep/).

**VERDICT: merge after fixes.** Correct and safe: across 330 prepared statements, every one that works on master describes and returns the same on the fix. Small asks: one gap to document or close, and wording.

## Read in source

The new branch only runs with no FORMAT, no named parameters and a source type still `dtype_unknown`. The source's descriptor comes from `make()` into a zeroed local, so nothing is cached before its parameters are typed; children are cached as `dtype 0`, which counts as not cached, and are recomputed at `CastNode::dsqlPass`. A source with an unknown type either holds an untyped `?` (master fails "Data type unknown") or no parameter (the branch finds nothing), so master can't change; the earlier `make()` adds no error path because master calls it straight afterwards anyway.

## Sweep (measured)

Author's `sweep.sql` (NONE and UTF8): 114 statements, 42 work on master, 0 changed, 38 newly working. Own sweep (LIKE family, IS DISTINCT FROM, IN/EXISTS/ANY subqueries, derived tables, CTEs, UNION, window PARTITION BY, GROUP BY, ROWS, inside LPAD/DATEADD/EXTRACT/LIST/MAX/GEN_ID/SUBSTRING, INT128/DECFLOAT/NUMERIC arithmetic, UPDATE OR INSERT/MERGE/INSERT/UPDATE/DELETE ... RETURNING, CASE with `?` as the test, FORMAT): 88 statements (NONE and UTF8), 0 changed. Dialect 1: 11, 0 changed. Values through EXECUTE STATEMENT: 0 changed; LIKE, UPDATE OR INSERT ... RETURNING, CHAR(3) padding, INT128 max and overflow, NOT NULL domain validation all behave. Charsets and dialect 1 describe as the direct cast does. QA test `core_5478`: fix matches the expectation exactly, master is red.

## Findings

- **S1 should-fix (document in the PR, or extend):** a CASE with a NULL or missing ELSE is still broken on both builds - `cast(case when id = 1 then ? end as integer)` prepares as `32766 NULL` and fails with `(5)`. The source type is the NULL type, not unknown. Either widen the guard and add it to the QA test, or say in the PR it is a known gap.
- **S2 should-fix (wording):** "eg" should be "e.g."; a line saying `makeDesc` and `forceVarChar` are ignored on purpose would help.
- **N1 nit:** NOT NULL domain gives Nullable parameters through CASE/IIF/DECODE - same as `col = case ... end` on master; worth a line in the PR.
- **N2 nit:** named parameters excluded for the whole statement - deliberate, pinned by the QA test; mention in the PR.
- **N3 nit:** other untyped sources still fail on both builds (COALESCE, NULLIF, `-?`, `? + ?`, TRIM, SUBSTRING, MAXVALUE, subquery, `? at time zone`, FORMAT) - their own issues.
- Style fine. No new `fb_assert` path (theory; no debug build available to the reviewer).
