# Review r1 - 26466e646d (issue 5748)

Fresh reviewer, given only the diff, the issue, the tests and the source tree. Saved as returned, shortened only where marked. Its scripts are in [r1-sweep/](r1-sweep/) (`rerun.sh` reruns them).

**VERDICT:** merge after fixes

The idea is sound and the code is small. In `CastNode::setParameterType`, when the source has no type, the CAST's target type is handed to the parameters inside it. The reporter's statement and the CASE/IIF/DECODE shapes now work, and none of the 949 statements that run on master returned different values on the fix. But six statements that prepare on master describe their parameters differently on the fix, and two of them now fail to prepare. One of the two also fails at run time through EXECUTE STATEMENT. All six use a named parameter (`:a`) more than once, and in each the CAST comes before the other use of that parameter.

## Findings

**1. blocker: named parameters used again after the CAST change type or stop preparing (measured).** The hand-down types `:a` with the CAST's target. A later use, such as `id = :a`, then goes through `ParameterNode::setParameterType` with `hasOldDesc` set, and `makeFromList` merges the two types. On master `:a` is still untyped at the CAST, so the later use decides its type alone.

| statement (`select id from t where …`) | master `:a`/`:b` | fix |
|---|---|---|
| `cast(case when 1 = 1 then :a else :a end as varchar(10)) = 'x' and id = :a` | LONG | VARYING(11) |
| `cast(iif(1 = 1, :a, :a) as varchar(10)) = 'x' or n = :a` | INT64 scale -2 | VARYING(21) |
| `cast(upper(:a) as varchar(5)) = 'x' and id = :a` | LONG | VARYING(11) |
| `cast(case when 1 = 1 then :a else :a end as varchar(10)) = 'x' and dt = :a` | DATE | VARYING(10) |
| `cast(case when 1 = 1 then :a else :b end as integer) = 1 and v = :a and dt = :b` | A VARYING(20), B DATE | **fails:** "Datatypes are not comparable in expression B" |
| `cast(case when 1 = 1 then :a else :a end as integer) = 1 and ts = :a` | TIMESTAMP WITH TIME ZONE | **fails:** "Datatypes are not comparable in expression A" |

The same six change under connection charset UTF8 and dialect 1. Through EXECUTE STATEMENT the fifth one returns no rows on master and fails on the fix. In mitigation, master already does this for a parameter that is the CAST's direct source (`cast(:b as integer) = 1 and dt = :b` fails on master), so the fix spreads an existing rule to statements that work today. Options: (a) hand down only to parameters still unknown at the end; (b) skip parameters used more than once; (c) keep it and argue it.

**2. should-fix: the commit message's guard example doesn't prepare on either build (measured).** `cast(? + 1 as varchar(10))`, `cast(id + ? …)`, `cast(? || 'x' …)` give "Data type unknown" on both. The message implies the statement works.

**3. should-fix: the hand-down goes through UPPER (read in source + measured).** `cast(upper(?) as integer)` fails on master and prepares on the fix with the parameter LONG. Arithmetic, concatenation, SUBSTRING, TRIM, GEN_ID, EXTRACT and AT pass `makeDesc` to their arguments too; only the `isUnknown()` guard keeps them out today. Consider handing down only through result-passing nodes (ValueIf, Decode), or say in the comment why a broader hand-down is safe.

**4. nit: a NOT NULL domain loses NOT NULL through CASE (measured).** `cast(? as dnn)` is LONG without Nullable on both; `cast(case when 1 = 1 then ? else ? end as dnn)` on the fix gives LONG Nullable. Harmless, but differs from the direct form.

**5. nit: style (read in source).** The local lambda is named `makeDesc` beside the commented-out `/*makeDesc*/` parameter - rename it; capture `[this]` instead of `[&]`; the comment "eg: CAST(CASE ...) case." is awkward. It could arguably live in `CastNode::dsqlPass`; as written, outer calls find the source's cached descriptor, so it is harmless.

**6. nit: QA test (read).** NOTES names `fix/parameter-types-in-expressions`; the fix is on `fix/cast-parameter-type`. Add a known-typed case such as `cast(case when 1 = 1 then ? else v end as integer)` (stays VARYING(20)) and whatever finding 1 settles on.

**7. Debug asserts and cached descriptors (read in source, theory).** `DsqlDescMaker::fromNode(…, &sourceDesc, source)` doesn't cache, and the `make()` it calls is the one `CastNode::dsqlPass` already runs on master straight after, so no new error or `fb_assert` path. No crash or abort in any run.

## Siblings (measured, separate issues)

- `cast(coalesce(?, ?) …)`, `cast(nullif(?, ?) …)` and `v = coalesce(?, ?)` fail on both builds: `CoalesceNode::setParameterType` returns false, NULLIF has no override. COALESCE is what the reporter would hit next.
- `v = ? || ?` and `id = ? + 1` prepare on both, but `cast(? || ? as varchar(10))` and `cast(? + 1 as varchar(10))` fail on both.

## Sweep

- Author's `sweep.sql` and `repro.sql`: 0 statements that work on master changed; 39 fixed.
- `sweep-r1.sql`: 43 CAST shapes × 19 query contexts and 7 DML contexts, plus 12 named-parameter and 35 edge statements - 1,165 statements, 816 prepare on master, **6 changed on the fix** (finding 1), 20 newly prepare. Same under UTF8 and dialect 1.
- `run-r1.sql`: 1,678 EXECUTE STATEMENT runs, 949 run on master, 0 changed. Same under UTF8 and dialect 1.
- `probe4.sql`: named parameters through EXECUTE STATEMENT, 1 of 3 changed (finding 1).
