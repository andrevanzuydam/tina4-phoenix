# Review r3 - b491e8d764 (issue 5748)

Fresh reviewer, same inputs (diff, issue, tests, source tree). Shortened from the returned text; scripts in [r3-sweep/](r3-sweep/).

**VERDICT: merge after fixes.** No statement that prepares on master changes on the fix (about 140 master-working statements, three attachment charsets, dialect 1). One real gap and two comment points.

## Findings

- **should-fix: a NULL branch still loses the parameter under CAST (measured, both builds).** The branch fires only on `isUnknown()`. A CASE/IIF with a `NULL` branch and a `?` branch gets a descriptor with `DSC_null`, not `dtype_unknown`, so the parameter keeps the SQL_NULL type and its value is lost:
  - `where v = cast(case when 1 = 1 then null else ? end as varchar(20))`: `32766 NULL` on both; without the CAST, `VARYING len: 20`.
  - Through EXECUTE STATEMENT with `'abc'` (and `1 = 0`): `R <null>` - the row is missed, silently. Without the CAST, `R 1`.
  - `select cast(case when 1 = 0 then null else ? end as integer) from t` with `'7'`: "conversion error from string" on both.
  Fix: `isUnknown() || isNull()`. A bare `cast(null as int)` stays harmless (`NullNode::setParameterType` returns false). It changes the description of statements that prepare on master, from SQL_NULL to the target type - that change is the bug fix, but say so in the PR, or split it out.
- **nit:** named parameters are left out entirely (`cast(case when 1 = 1 then :a else :b end as integer)` still fails with no later use) - safe, say it in the PR.
- **nit:** "(CASE, IIF, DECODE)" is narrower than the code, and "as a comparison does" overstates it (a comparison also pushes into NULL branches and typed sources). Suggested: "a source whose type is still unknown (e.g. CASE/IIF/DECODE with only parameter results)".
- **nit:** NOT NULL domain target gives Nullable parameters through CASE - consistent with master's comparison; execution still validates. No action.

## Checked, nothing found

Ordering and caching (read), the named-parameter flag (set before the CAST is processed, can't mix with positional), debug asserts (theory: same `makeFromList` path as master's `col = iif(1=1, ?, ?)`), charsets UTF8/WIN1252 (measured), dialect 1 (measured), FORMAT (measured), style.

## Siblings (not this fix)

Sources that fail in their own pass before the CAST: COALESCE, `? + ?`, SUBSTRING/TRIM/LPAD with parameters, `-?`, `max(?)`, `lag(?)`; derived-table columns `cast(x as integer) from (select ? x from rdb$database)`.

## Sweep

289 runs (s1 143 statements in many contexts; s2 38 × attachment NONE/UTF8/WIN1252 with values; s3 18 in dialect 1; s4 10; s5 4). 137 prepare or run on master, 0 changed, 69 newly working - all with the CAST's type. Author's sweep: 105, 0 changed. firebird-qa `core_5478`: fix matches the expectation, master doesn't (charset NONE, the firebird-qa default).
