# Review r10 - fafeca95ab (issue 5748)

Fresh reviewer, same inputs plus the PR text after r9 and the Linux debug build. Shortened; scripts in [r10-sweep/](r10-sweep/).

**VERDICT: merge.** The net diff holds up; no statement that prepares or runs on master changes on the fix, in the release build or the debug build. Three nits, none blocking.

## Read in source, confirmed by measurement

- The new `make()` call raises nothing master wouldn't raise at the same point (`dsqlPass` calls `fromNode(source)` straight afterwards). CASTs built outside `dsqlPass` (COLLATE, IN-list casts, UNION auto-cast) already have their source's descriptor made.
- A parent's second call finds the source's descriptor cached and known, so the branch returns false as on master; callers that read the return value (BETWEEN, UPDATE/MERGE) see what they saw before.
- "Data type unknown" is raised late, in `gen.cpp`; no positional parameter left untyped at the CAST is typed later by another context (CTE referenced twice, UPDATE OR INSERT/MERGE RETURNING, UNION all fail on master and work on the fix). Named parameters, where it does happen, are gated.
- Lambda shape and comment match the local idiom.

## Findings

1. **nit (PR text):** "its children cache an unknown type, which is made again later" overstates it - a child CASE with a NULL branch caches a NULL-typed descriptor. Measured harmless (nested shapes return the right values, debug build clean); reword.
2. **nit (Not covered):** COLLATE on a CASE of parameters fails on both builds - `CollateNode::pass1Collate` wraps it in a CAST built from an unknown type, so there's nothing to hand down. One line.
3. **nit (style):** `source &&` redundant; the lambda is built on every call. No change asked.

All PR claims checked true; some shapes outside its list now work too (CASE with a parameter test, NULLIF/UPPER inside IIF), all failing on master. firebird-qa script matches on the fix, differs on master.

## Sweep

212 statement comparisons (main file under NONE and UTF8, plus 7 smaller files incl. COLLATE, values, dialect 1, nested NULL branches): 52 prepare or run on master, all identical on the fix; 122 newly work; 38 fail on both; 0 changed. Debug build: main file output identical to the release fix build, no assert.
