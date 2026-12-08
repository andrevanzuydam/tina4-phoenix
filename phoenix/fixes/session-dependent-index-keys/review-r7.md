# Review r7 - session-dependent-index-keys

- Branch: `fix/session-dependent-index-keys`, tip `d12a69acf8f`, previous reviewed tip `6f6aaf19fc9`, merge base `844f240552` (upstream master). Delta: 4 files, +35/-6 (ExprNodes.cpp, RecordSourceNodes.cpp, README.expression_indices, README.partial_indices).
- Read-only review: nothing built or run. Claims are from source at `d12a69acf8f` (file:line given) and are **theory** until run, unless marked measured. The author's measurement on this tip stands: r01-r67 refused (r56 not in the file), k01-k36 created, A1-A3 refused, n2 allowed, release + debug, no assertions.

## Status of r6 findings

| r6 | Status |
|---|---|
| F1 DECFLOAT frame value | **Fixed** (RecordSourceNodes.cpp:2937-2947; r66/r67). Every unit, both bounds; the RANGE + DECFLOAT key check stays (2949-2961). |
| N2 TIME + TIMESTAMP gate | **Fixed** (ExprNodes.cpp:509-523). Checked below for anything it now lets through: nothing found. |
| N3 "Not covered" / README | **Fixed** per the commit (legacy UDF, custom aggregate arguments, ALTER FUNCTION/PROCEDURE; README.partial_indices sentence). |

## Checked and fine

- **The N2 gate doesn't open a hole.** A TIME and a TIMESTAMP are only refused now when the node compares (`compares`), is a boolean, or itself returns a timestamp. Every place a TIME is really turned into a timestamp still lands on one of those:
  - Comparisons `=`, `<`, BETWEEN, IN list, IS DISTINCT FROM: `ComparativeBoolNode` / `InListBoolNode` are `KIND_BOOLEAN`. `lts in (select tm from u)` is an `RseBoolNode` whose comparison sits in the inner `rse_boolean`, also boolean. NULLIF is IIF over a `ComparativeBoolNode` (r1).
  - MAXVALUE / MINVALUE / GREATEST / LEAST pass `compares = true` (ExprNodes.cpp:12844), so `maxvalue(tm, lts, '')` is still refused even with a text member.
  - DECODE / simple CASE: the test-vs-condition pairs are checked on their own (ExprNodes.cpp:5107-5108), outside the gate. Only the `values` list goes through the gated base, and that's a `ValueListNode` (not VALUE/BOOLEAN), whose result can only be TIME+TIMESTAMP with a text member (`makeFromList`, DataTypeUtil.cpp:146-192), i.e. VARCHAR: each value is converted to text on its own, no date taken.
  - IIF / searched CASE / COALESCE with TIME and TIMESTAMP and no text are refused by DSQL ("not comparable"); with text the result is VARCHAR. The condition of IIF/CASE is a boolean child, checked on its own.
  - TIME WITH TIME ZONE meeting TIMESTAMP WITH TIME ZONE: `isTime()` / `isTimeStamp()` include the tz types (dsc.h:188-196), so `ttz = ts` is still refused, which is right (`timeTzToTimeStampTz` takes `cb->getLocalDate()`, TimeZoneUtil.cpp:1128).
  - What the gate now allows: DATEDIFF (raises for TIME with TIMESTAMP, r6), POSITION/REPLACE/LPAD of the two (text), and the DECODE/COALESCE text cases of r6 N2. None takes a date.
- **F1 fix, null safety.** `frame` and `frame->value` are both checked; `getDesc` runs on a compiled node with the csb streams alive, the same as the existing ORDER BY key `getDesc`.
- **UNION branches** are unified by DSQL with explicit `CastNode`s (pass1.cpp:2821-2905, `pass1_union_auto_cast`), so `select lts from u union select ts from u2` is refused through `CastNode::sessionDependency`.
- **No new crash risk** in the delta: the extra `getDesc` in the gate runs only on `KIND_VALUE` nodes, the same call the textToTz and DECFLOAT rules already make.

## Findings

### F1 - minor - a DECFLOAT FIRST / SKIP / OFFSET / FETCH is rounded into a row count in the session's mode
`RseNode::sessionDependency` walks `rse_first` and `rse_skip` as expressions (RecordSourceNodes.cpp:3381-3390), but never looks at their type. DSQL doesn't type-check them either: `PASS1_limit` only types a parameter (pass1.cpp:1648-1673). At run time `FirstRowsStream` and `SkipRowsStream` take the count with `MOV_get_int64(tdbb, desc, 0)` (FirstRowsStream.cpp:62-63, SkipRowsStream.cpp:57-58), and for a DECFLOAT that's `Decimal128::toInt64`, which quantizes with the session's rounding (DecFloat.cpp:767-773, cvt.cpp:3659-3668). Same mechanism as r6 F1 (frame offsets) and r5 F1 (LAG offset), one clause over.

```sql
create index f1a on t (id) where id in (select first cast(1.5 as decfloat(16)) k from u order by k);              -- theory: accepted; 2 rows (HALF_UP) or 1 (FLOOR)
create index f1b on t (id) where id in (select k from u order by k offset cast(0.5 as decfloat(16)) rows);        -- theory: accepted; skips 1 or 0
create index f1c on t (id) where id in (select k from u order by k fetch first cast(1.5 as decfloat(16)) rows only); -- theory: accepted
```
`ROWS m TO n` is already refused: it becomes `n - m + 1` / `m - 1`, and `ArithmeticNode` refuses a DECFLOAT result. Plain `ROWS n`, `FIRST`, `SKIP`, `OFFSET` and `FETCH` pass the value through as is. Reach: a subquery in a partial index, like r60-r67.

Fix: in `RseNode::sessionDependency`, after walking `rse_first` / `rse_skip`, `getDesc` each and refuse "SET DECFLOAT ROUND" if it's DECFLOAT. Add f1a and f1b to cases.sql.

### F2 - minor - UNLIST ... RETURNING converts each piece of text in the session (time zone, DECFLOAT)
`TableValueFunctionSourceNode::sessionDependency` walks only `inputList` (RecordSourceNodes.cpp:4707-4710). The conversion into the RETURNING type isn't in the tree: `UnlistFunctionScan` makes each piece a text descriptor and `assignParameter` does `MOV_move(tdbb, fromDesc, &toDescValue)` into the record format (TableValueFunctionScan.cpp:98-118, 203, 245-248). Text into a type with a time zone takes the session zone, and text into DECFLOAT(16) (or a long string into DECFLOAT(34)) rounds in the session's mode. A `CAST(txt AS TIMESTAMP WITH TIME ZONE)` doing the same thing is refused (r04, `conversionSessionDependency`); here it isn't, and since the literal is split at run time DSQL doesn't fix it either.

```sql
create index f2a on t (id) where ts in (select x from unlist('2026-01-01 10:00', ',' returning timestamp with time zone) as l(x));  -- theory: accepted; key set moves with SET TIME ZONE
create index f2b on t (id) where v in (select x from unlist('1.12345678901234567', ',' returning decfloat(16)) as l(x));           -- theory: accepted; last digit per SET DECFLOAT ROUND
create index f2c on t (id) where ttz in (select x from unlist('10:00', ',' returning time with time zone) as l(x));                  -- theory: accepted
```
(Check first that DSQL takes these RETURNING types; I didn't find a restriction, but didn't run it.)

Fix: in `TableValueFunctionSourceNode::sessionDependency`, after the input walk, for each `fmt_desc` of `m_csbTableValueFun->recordFormat` run `ExprNode::conversionSessionDependency(<text desc>, fmtDesc)` with a plain text descriptor as `from`; that refuses the zone and DECFLOAT cases and keeps `returning integer`/`varchar`/`date`. Text to a date/time type without a zone (a zone in the text, 'NOW') stays under the existing "Not covered" sentence. Add f2a and f2b to cases.sql.

VERDICT: merge after fixes (F1 and F2 are a few lines each plus cases; same reach and shape as r6 F1; B1 still gates posting)
