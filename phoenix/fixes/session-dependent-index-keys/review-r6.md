# Review r6 - session-dependent-index-keys

- Branch: `fix/session-dependent-index-keys`, tip `6f6aaf19fc9`, previous reviewed tip `867c472af88`, merge base `844f240552` (upstream master). Delta: 5 files, +82/-11 (ExprNodes.cpp, WinNodes.cpp/.h, RecordSourceNodes.cpp, README.expression_indices).
- Read-only review: nothing built or run. Claims are from source at `6f6aaf19fc9` (file:line given) and are **theory** until run, unless marked measured. The author's measurement on this tip stands: r01-r65 refused (r56 not in the file), k01-k35 created, A1-A3 refused, n2 allowed, release + debug, no assertions.

## Status of r5 findings

| r5 | Status |
|---|---|
| F1 LAG/LEAD/NTH_VALUE | **Fixed** (WinNodes.cpp:522-531, 635-657; r59-r61, r65, k34). Null safety checked below. |
| F2 refused ALTER and the IRT mark | **Settled by measurement** (index active, used, maintained, droppable, gfix clean). Not re-reported. |
| F3 UdfCallNode cross-mix | **Fixed** (ExprNodes.cpp:14019; k32). Legacy UDFs still skip the per-parameter check (N3). |
| F4 TIME vs TIMESTAMP | **Fixed** (ExprNodes.cpp:509-511, 5094-5095; r63, r64). One false positive class with text in the list (N2). |
| F5 RANGE frame | **Half fixed**: a DECFLOAT order key is refused (RecordSourceNodes.cpp:2934-2947; r62, k35). A DECFLOAT frame *value* still slips, in every frame unit (F1). |
| F6 indirect dependencies | Documented for COMPUTED BY (README.expression_indices, PR.md Not covered). ALTER FUNCTION/PROCEDURE isn't named (N3). |
| F7 DECFLOAT to text BLOB | **Fixed** (ExprNodes.cpp:547-549; k33). README reworded. |
| N8 / N9 | README.expression_indices and the comment are fixed. README.partial_indices:47 still has the old sentence (N3). |

## Checked and fine
- **Null safety in the new overrides.** `rows`, `row`, `from` and `outExpr` are never null at the jrd level: parse.y:9439-9452 always fills them (`MAKE_const_slong(1)`, `NullNode::instance()`, `nth_from`'s constant), `genBlr` writes all three and `parseArgs` reads all three with `PAR_parse_value`, which raises rather than returning null. `arg` is required by the grammar. The `if (outExpr)` guard is harmless.
- **NULL default.** At jrd, `NullNode::getDesc` is `makeLong(0)` + null (ExprNodes.cpp:9489-9493), not `dtype_unknown` and not the DSQL CHAR(1). `conversionSessionDependency(long, x)` returns null for every `x` (long isn't text, a date/time, INT64, INT128 or approximate), so `lag(ts)`, `lag(v)`, `lag(tm)` with no default stay allowed. The `dtype_unknown` guard never fires in practice, but nothing is missed through it.
- **Direction of the LAG/LEAD check.** `conversionSessionDependency(default, arg)` is the right way round: the default is moved into a target typed like `arg` (`LagLeadWinNode::getDesc` = `arg`). `lag(lts, 1, tm)` is refused (TIME to TIMESTAMP), `lag(tm, 1, lts)` allowed (the time part only), `lag(d, 1, ts)` refused (zone to DATE), `lag(name, 1, v)` allowed (DECFLOAT to text).
- **AggNode pass list.** "LAG", "LEAD" and "NTH_VALUE" are in it (AggNodes.cpp:139-140) and match the registrations (WinNodes.cpp:519, 735, 770), so `lag(uv) over (...)` isn't refused for returning a DECFLOAT. The overrides call `AggNode::sessionDependency` first, which still walks `rows`/`row`/`from`/`outExpr` each on its own (`getChildren`, WinNodes.h:259-264, 297-302).
- **RANGE key access.** DSQL guarantees exactly one ORDER BY key when a RANGE bound has a value (ExprNodes.cpp:9689-9705), and `WindowedStream` builds the hidden node from `window.order->expressions[0]` too (WindowedStream.cpp:379-382, 652-656), so `[0]` is the right key and isn't null. `frame1`/`frame2` are dereferenced unconditionally by WindowedStream, so the extra null checks are just defensive.
- **DATEDIFF(unit FROM tm TO lts).** Refused by the new base rule (through the args `ValueListNode`), but `evlDateDiff` raises for TIME with TIMESTAMP for every unit: YEAR..WEEK with any TIME (SysFunction.cpp:4207-4219), HOUR..MILLISECOND with TIME and TIMESTAMP (4224-4233), anything else as an invalid part. An index on it can't hold a non-NULL row, so the refusal costs nothing. Note it doesn't take today's date (`timestamp_date = 0`, 4116, 4152), so "CURRENT_DATE" is the wrong reason, but it doesn't matter.
- **Other places the base rule could misfire.** DATEADD, EXTRACT, FIRST_DAY/LAST_DAY take one date/time. `DATE + TIME` has no TIMESTAMP child; `TIMESTAMP +/- TIME` is refused by DSQL (ExprNodes.cpp:1028-1060). ConcatenateNode, CastNode, AtNode, AggNode, UdfCallNode, ProcedureSourceNode and the LIKE family walk with `checkConversions = false`. Record source parts (select list, ORDER BY, GROUP BY, PARTITION BY, union maps) go through `sessionDependencyOf` one value at a time. COALESCE / IIF / CASE / MAXVALUE of TIME and TIMESTAMP alone are refused by DSQL as "not comparable" (DataTypeUtil.cpp:185-192). The one gap is with a text member (N2).
- **Cross-table rebuild.** `modifyLocalFieldIndex` finds expression/condition dependencies by `DEPENDED_ON_NAME` = the altered relation, not the index's relation (DdlNodes.epp:5641-5651), so a partial index on T whose subquery reads U.K is rebuilt and checked by `ALTER TABLE U ALTER K TYPE ...`.

## Findings

### F1 - minor - a DECFLOAT frame value isn't checked: ROWS/GROUPS round it into a count, RANGE adds it to a DATE/TIMESTAMP/numeric key
The new block (RecordSourceNodes.cpp:2934-2947) looks only at the ORDER BY key. The frame value is walked by `window.frameExtent->sessionDependency` (2930), but `Frame` and `FrameExtent` are list nodes (ExprNodes.h:1496-1500, 1577-1582), so the base walk's "DECFLOAT child, non-DECFLOAT result" rule (ExprNodes.cpp:516-523) never fires for them (`getKind() != KIND_VALUE`). DSQL lets a DECFLOAT through as a frame value: it only asks for `isNumeric()` (ExprNodes.cpp:9715-9722), and `DTYPE_IS_NUMERIC` includes DECFLOAT (dsc.h:78-82). The value can be any expression (parse.y:9569).

Where it's rounded in the session's mode:
- ROWS and GROUPS: `getFrameValue` does `MOV_get_long(tdbb, desc, 0)` (WindowedStream.cpp:1441), and `locateFrameGroups` again (1637). That's the same DECFLOAT-to-integer rounding the fix already refuses for `RIGHT(NAME, D)` and `LAG(X, D)`.
- RANGE with a DATE key: the hidden `ArithmeticNode` (WindowedStream.cpp:652-660) runs `addSqlDate`, which takes the days with `MOV_get_int64` (ExprNodes.cpp:2945).
- RANGE with a TIMESTAMP key: `getDayFraction` converts with `CVT_move(d, &result, att_dec_status)` (ExprNodes.cpp:14938) (theory whether decfloat-to-double uses the mode).
- RANGE with a numeric key: the hidden node is DECFLOAT arithmetic, which `ArithmeticNode::sessionDependency` refuses everywhere else (ExprNodes.cpp:801-810; r23 `v + 1`).

```sql
create index f1a on t (id) where id in (select count(*) over (order by k
    rows between cast(1.5 as decfloat(16)) preceding and current row) from u);   -- theory: accepted; 1.5 -> 2 (HALF_UP) or 1 (FLOOR)
create index f1b on t (id) where id in (select count(*) over (order by k
    groups between cast(1.5 as decfloat(16)) preceding and current row) from u); -- theory: accepted
create index f1c on t (id) where id in (select count(*) over (order by dd
    range between cast(1.5 as decfloat(16)) preceding and current row) from u);  -- theory: accepted; dd - 2 or dd - 1
create index f1d on t (id) where id in (select count(*) over (order by k
    range between uv preceding and current row) from u);                         -- theory: accepted; k - uv is DECFLOAT arithmetic
```
Only reachable through a subquery in a partial index, the same reach as r60-r62. r5 F5 suggested "refuse if the first ORDER BY key **or the value** is DECFLOAT"; only the key half went in.

Fix: in the frame block, for each of `frame1`/`frame2` with a `value`, `getDesc` the value and refuse "SET DECFLOAT ROUND" if it's DECFLOAT, whatever the unit; keep the key check for RANGE. Add f1a and f1c to cases.sql, and a kept case with a NUMERIC frame value over a DATE key (`range between 1 preceding`, exact) if there isn't one (k35 covers the INTEGER key). Then the PR.md line "a `RANGE` bound on a DECFLOAT order key refused" becomes "a DECFLOAT frame bound, or a `RANGE` bound on a DECFLOAT order key, refused".

### N2 - nit - the CURRENT_DATE base rule ignores the result type, so TIME and TIMESTAMP with a text member are refused
ExprNodes.cpp:509-511 refuses whenever a TIME and a TIMESTAMP are both children. `makeFromList` only rejects them when no text or BLOB is in the list (DataTypeUtil.cpp:146-167, 185-192); with one, the result is VARCHAR, each value is converted to text on its own and no date is taken:

```sql
create index n2a on t computed by (coalesce(tm, lts, ''));                         -- refused (CURRENT_DATE); result VARCHAR
create index n2b on t computed by (case when id > 0 then tm when id < 0 then lts else '' end);  -- refused
create index n2c on t computed by (decode(id, 1, tm, 2, lts, ''));                  -- refused through values->sessionDependency
```
(r5's note "COALESCE/IIF/CASE values are safe: makeFromList rejects TIME with TIMESTAMP" was only right without a text member.) None is a likely index, and the zone rule has the same shape for tz + no-tz + text, so this is consistency, not a blocker. If wanted, gate it like `textToTz` (ExprNodes.cpp:493-505): refuse when `compares || getKind() == KIND_BOOLEAN`, or when a value node's own result `isTimeStamp()`. The comparisons (r63) and the DecodeNode pair loop (r64) keep refusing.

### N3 - nit - "Not covered" is missing three things the code doesn't check, and README.partial_indices still has the pre-N8 sentence
- Legacy UDF arguments: `!func->fun_entrypoint` skips the per-parameter check (ExprNodes.cpp:14001), and with F3's fix the arguments aren't cross-mixed either, so a legacy UDF declared with a TIMESTAMP parameter and called with a `TIMESTAMP WITH TIME ZONE` column is accepted (theory; `FUN_evaluate` moves it in the session zone). PR.md says the bodies aren't checked "(their arguments are)", which isn't true for legacy UDFs.
- Custom (PSQL/UDR) aggregate arguments: `CustomAggNode` has no override, so `AggNode::sessionDependency` walks each argument but never compares it with the parameter type (theory, same shape as F3/r57).
- ALTER FUNCTION / ALTER PROCEDURE changing a parameter type under an index (r5 F6's second half): `k31 fd(d)` then `alter function fd (x timestamp with time zone) ...` isn't rebuilt or checked.
- README.partial_indices:47 still ends "Existing indices, and indices restored by gbak, are not checked." README.expression_indices got the "so an older index that depends on the session stops such an ALTER" sentence; copy it.

Fix: one line each under PR.md "Not covered" and the README "Nor ..." sentence.

VERDICT: merge after fixes (F1 before posting, a few lines plus two cases; N2 optional; N3 is wording; B1 still gates posting)
