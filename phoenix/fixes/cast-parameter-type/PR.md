# Pull request - draft, not posted

**Title:** Fix #5748 - Parameter type inference does not work with explicit cast around CASE [CORE5478]
**From:** `andrevanzuydam/tina4-phoenix:fix/cast-parameter-type` (`10ced026ae`) **into** `FirebirdSQL/firebird:master`

---

Fixes #5748. This is the CAST part of the branch I mentioned on the issue (`fix/parameter-types-in-expressions`), split out on its own.

A comparison already hands a column's type to the parameters of a CASE, but a CAST around the same CASE doesn't, so `where value1 = cast(case when 1 = 1 then ? else ? end as varchar(255))` fails with "Data type unknown". With this change the CAST hands its target type down to the parameters of a source whose type is still unknown - a CASE, IIF or DECODE whose results are parameters, or a function such as UPPER around one - so both parameters are described as `VARCHAR(255)`. Nothing changes for a statement that prepares today.

## Fix

- `CastNode::setParameterType`: when the source isn't a parameter, make the source's descriptor; if it's still unknown, pass the target type down with `PASS1_set_parameter_type`. The three lines that type a direct parameter become the `makeTargetDesc` lambda, used by both branches.
- Not with FORMAT, where the source's type isn't the target's, and not in a statement with named parameters: there a later use of the same name would be merged with the CAST's type instead of deciding it, as it does today.
- The source's descriptor is made into a local, so nothing is cached on the source node itself before its parameters are typed (its children may cache the type they have at that point); `CastNode::dsqlPass` makes the source's descriptor straight afterwards, as it does today.

## Testing

Master `52d10d4ff8` against this branch, both built on macOS arm64, isql: the types from `set planonly` + `set sqlda_display on`, the values through `EXECUTE STATEMENT`, so the engine passes them in the described types.

| | master | this branch |
|---|---|---|
| the reporter's statement | "Data type unknown" | both parameters `VARCHAR(255)`, the row comes back |
| `cast(iif(id = 1, ?, ?) as integer)`, `cast(case id when 1 then ? else ? end as numeric(10,2))` | "Data type unknown" | `INTEGER`, `NUMERIC(10,2)` |
| statements that prepare on master ([sweep scripts](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/cast-parameter-type), `sweep-all.sh` runs them all and `sweep-all-<tip>.txt` holds its output) - CAST shapes in WHERE, IN, BETWEEN, LIKE, COALESCE, CASE, arithmetic, subqueries, derived tables, UNION, INSERT/UPDATE/MERGE/UPDATE OR INSERT ... RETURNING, ORDER BY, GROUP BY; database default charsets NONE, UTF8 and WIN1252, connection charsets (`isql -ch`) UTF8 and WIN1252; dialect 1 | about 2,850 statements and value runs prepare or run in the base configuration, and the sweeps repeat them in the others | the same described types and the same values for every one |

firebird-qa: a new test `tests/bugs/core_5478_test.py` on [my firebird-qa fork](https://github.com/andrevanzuydam/firebird-qa/tree/fix/core-5478-test) fails on master and passes with this change; it also pins two statements that must keep today's types. I can open it as a PR there. The 115 firebird-qa tests that use `sqlda_display` or put a CAST around a parameter give the same results on master and this branch apart from the new test; The full firebird-qa suite on macOS arm64 gives 85 failures on master and 85 here, the same list apart from two tests. `core_5478`, the new test, fails only on master. `gh_8219`, a timing test, failed once here and passed three times out of three on each build when run alone. Unit tests pass. A Linux arm64 debug build (`--enable-developer`) ran every sweep and test script with no assert of its own: the one assert it hit, `stack.hasData()` in `Optimizer.h`, comes from a correlated `exists (select 1 from rdb$database where ...)` and fires on master's debug build too, even with no CAST or parameter (`where id = 1`).

Not covered:
- A searched CASE or IIF with a NULL branch or no ELSE inside a CAST: `cast(case when id = 1 then ? end as integer)` prepares today with the parameter described as `NULL`, and only a NULL can be passed. Handing the CAST's type down there would change how a statement that prepares today is described, so it's left as it is. A simple CASE or DECODE spelled the same way (`cast(case id when 1 then ? end as integer)`) fails today and now gets the CAST's type, so the two spellings differ. The searched form holds where the NULL branch is the CAST's own source; nested one level down, inside a CASE that is otherwise only parameters, the outer CASE's type is still unknown, so both parameters now get the CAST's type - that statement fails on master.
- Sources that already have a type when the CAST looks at them. Some functions make a type of their own from an unknown argument (TRIM, concatenation, SUBSTRING), so `cast(trim(?) as varchar(10))` and `cast(? || ? as varchar(10))` still fail, although a comparison (`v = trim(?)`) types them today. Others fail in their own pass before the CAST is reached: `coalesce(?, ?)` (the question in #6432), `nullif(?, ?)`, `? + ?`, `? + 1`, a subquery, an aggregate or window function, a derived-table column. A CASE whose test and results are all parameters has nothing to work from and still fails.
- Named parameters inside a CAST source still fail, even when each name is used once.
- COLLATE on a CASE of parameters (`v = (case when 1 = 1 then ? else ? end collate none)`) still fails: the cast COLLATE builds around it has no type to hand down.
- `cast(? as varchar(20) format 'YYYY')` describes its parameter as `VARCHAR(20)` rather than a date or time, on master and here; that's the direct-parameter path this change leaves alone.
- A NOT NULL domain target describes the parameters as nullable through CASE, as `col = case when ... then ? else ? end` does today: the CASE has already touched its parameters, so the CAST's type is merged with an unknown one, which makes it nullable. Passing a NULL still fails the domain check.

My fork's CI ([run 48357972857](https://github.com/andrevanzuydam/tina4-phoenix/actions/runs/48357972857)) passes on every platform apart from the Android arm32 and arm64 jobs. Those fail the same way on master, on a unit test I added in #9407; a fix for that is on its way.

The branch has a few review follow-up commits; please squash it into one when merging.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
