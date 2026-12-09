# Review r6 - 099d45f1a4 (issue 5748)

Fresh reviewer, same inputs plus the draft PR text. Shortened from the returned text; scripts in [r6-sweep/](r6-sweep/).

**VERDICT: merge after fixes** - one comment and the PR text, not the logic. 331 statement runs, 83 prepare or run on master, 0 changed on the fix (types and values). Every difference is a statement that fails on master; all but one now get the CAST's type.

## Findings

- **should-fix:** the FORMAT comment says the source is a string; for `cast(x as varchar(n) format ...)` the source is a date or time. The guard is right either way; suggested "where the source's type isn't the target's". Sibling, pre-existing and identical on both builds: a direct `cast(? as varchar(20) format 'YYYY')` describes its parameter as `VARCHAR(20)` and fails at run time with a timestamp value.
- **should-fix (PR):** "Not covered" misses two behaviours: (1) a NULL branch nested one level down - `cast(case when 1 = 1 then (case when 1 = 1 then ? else null end) else ? end as integer)` fails on master and is LONG/LONG on the fix (`('5', 6)` returns 5), while the branch-swapped shape is `NULL`/`NULL` on both; (2) the type goes through string functions - `cast(upper(iif(1 = 1, ?, ?)) as integer)` is LONG/LONG on the fix, as master's `where id = upper(iif(1 = 1, ?, ?))`.
- **should-fix (PR):** the testing row cites "five independent reviews' sweeps" and a count a maintainer can't check - link the scripts, drop "reviews".
- **nit:** `source &&` can't be false. **nit:** the source's descriptor is made twice on the dsqlPass path - deliberate, negligible. **nit:** the QA test's substitution keeps any line with `R` and a space; anchor it.

## Checked

Style matches (`AtNode::makeZoneDesc` layout); no `fb_assert` in `ParameterNode::setParameterType`; the local `dsc` is zero-initialised; no stale cached descriptor in nested shapes (read, no debug build available to the reviewer). PR claims checked true: IIF and DECODE, nothing changes for statements that prepare today, NOT NULL domain nullable as `c = case ...`, connection charset UTF8 describes as the direct cast. QA test red on master, green on the fix.

## Sweep

| script | runs | work on master | changed |
|---|---|---|---|
| s1 × 3 charset configurations | 258 | 69 | 0 |
| s2 (values, connection UTF8) | 23 | 3 | 0 |
| s3 (CASE/IIF under other nodes) | 31 | 6 | 0 |
| s5 (dialect 1) | 13 | 3 | 0 |
| s6 (FORMAT, COALESCE, subquery) | 6 | 2 | 0 |
