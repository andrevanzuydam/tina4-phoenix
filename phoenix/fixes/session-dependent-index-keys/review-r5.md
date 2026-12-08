# Review r5 - session-dependent-index-keys

- Branch: `fix/session-dependent-index-keys`, tip `867c472af88`, previous reviewed tip `47a65e7a55`, merge base `844f240552` (upstream master). Delta: 9 files, +175/-45.
- Read-only review: nothing built or run this round. Every claim below is from source at `867c472af88` (file:line given) and is a **theory** until it's run. The author's measurement on this tip stands: cases.sql r-cases refused, k-cases created, 3 ALTERs refused, 4th allowed, release macOS + debug Linux, no assertions.

## Status of r4 findings

| r4 | Status |
|---|---|
| F1 EXTRACT(TIMEZONE_*) | **Fixed** (`ExtractNode::sessionDependency`, ExprNodes.cpp:5896-5910; r44, r45). TIME WITH TIME ZONE uses `TIME_TZ_BASE_DATE`, so not refusing it is right. |
| F2 TIME to TIMESTAMP | **Fixed for CAST and routine arguments** (`conversionSessionDependency`, ExprNodes.cpp:537-539; r46, r47). **Gap:** the same conversion in a comparison (F4 below). |
| F3 DECFLOAT as length/position/scale | **Fixed** (ExprNodes.cpp:509-517). Wider than the README says, with false positives (F7). |
| F4 ALTER rebuilds | **Fixed for direct dependencies** (DdlNodes.epp:5537/5576, 5949, 11027/11257/11483). **Open:** does the refused ALTER leave the index intact (F2); indirect dependencies not rebuilt (F6). |
| F5 statistical aggregates | **Fixed** (fail-closed, AggNodes.cpp:136-150). **But** the switch to `checkConversions = false` drops checks r4 had (F1). |
| F6 text literals | Agreed non-issue for literals (measured: DSQL fixes the literal; k27, k30). Column text is in the README "not checked" list. |
| F7 frame bounds | **Fixed for ROWS** (RecordSourceNodes.cpp:2928-2933; r53). **Gap:** RANGE frames add a hidden arithmetic node (F5). |
| F8 routine arguments | **Fixed** for PSQL/UDR functions and procedures (r57, r58). UdfCallNode still cross-mixes its arguments (F3). |
| F9 RSA | **Fixed** by name (ExprNodes.cpp:12782-12784; r54). |
| N9 PR.md wording | Not in this delta (PR.md lives on the phoenix branch); not re-checked. |
| N10 DECODE conditions | **Fixed** (ExprNodes.cpp:5065-5067). |

## Checked and fine
- **UdfCallNode null safety** (ExprNodes.cpp:13983-14007). `function(tdbb)` returns null only when neither a cached routine nor a sub-routine is set (Routine.h:226-230), and that's checked. `getInputFormat()` is checked. A sub-function can't appear in an index expression. A package function whose body isn't there yet fails `isDefined()` and falls through to the plain walk: no crash, no false refusal.
- **Parameter indexing.** `fmtDesc[i * 2]` matches `execute()`, which steps `fmtDesc += 2` per argument (ExprNodes.cpp ~14075-14094). `UdfCallNode::parse` resizes `args` to `getInputFields().getCount()` in parameter order, with defaults cloned in, so `args[i]` is parameter `i`. The `i * 2 < count` guard covers a function with no inputs.
- **ProcedureSourceNode targets** (RecordSourceNodes.cpp:1693-1720). `CMP_procedure_arguments` (cmp.cpp:384ff) resizes sources to the field count and builds one `ParameterNode` per field, so the counts match. `ParameterNode::getDesc` reads the message format and needs no request. A parameter default is cloned into the sources, so a default like `CURRENT_DATE` is walked and refused (correct).
- **meaningChanged** (DdlNodes.epp:11027, 11257). It's set only in the final `else`, which runs for TYPE, TYPE OF domain and COMPUTED BY. SET/DROP DEFAULT, DROP IDENTITY and the identity options don't set it. The column rename (DdlNodes.epp:10587) and domain rename (6044) pass the default `false`. ALTER DOMAIN passes `true` only inside the type branch (5947-5950). Domain DEFAULT, CHECK, NOT NULL and rename don't rebuild with a check.
- **ALTER DOMAIN ordering.** `modifyLocalFieldIndex` runs before `updateRdbFields`, but it only queues work. `indexList.exec` runs after END_MODIFY, so the rebuild sees the new type (and the measured refusal confirms it).
- **AggNode names** match the registrations (AggNodes.cpp:1504, 2086, 3379-3380; WinNodes.cpp:397, 458, 519, 697, 732). NTILE takes only an exact argument at DSQL (WinNodes.cpp:789-801), so a DECFLOAT bucket count can't reach it.
- **CastNode** ending with `childrenSessionDependency(..., false)`: its only child is the source, so nothing is mixed, and the widened DECFLOAT rule correctly doesn't fire for `cast(v as varchar)`.

## Findings

### F1 - major - AggNode no longer checks LAG/LEAD defaults or DECFLOAT offsets (regression from r4)
AggNodes.cpp:152: `return childrenSessionDependency(tdbb, csb, false);`. The comment says an aggregate doesn't mix its arguments, but two window functions do:
- LAG/LEAD return `outExpr` as is when the offset leaves the partition (WinNodes.cpp:677-683). WindowedStream then does `MOV_move(tdbb, desc, EVL_assign_to(tdbb, *target), true)` into a target typed like `arg` (WindowedStream.cpp:1351-1357; `LagLeadWinNode::getDesc` = `arg`'s desc, WinNodes.cpp:654-657). DSQL doesn't require the default's type to match.
- LAG/LEAD `rows` and NTH_VALUE `row`/`from` go through `MOV_get_int64`/`MOV_get_long` (WinNodes.cpp:579, 587, 670), which round a DECFLOAT with the session's mode.

At 47a65e7a55 these went through the base walk with `checkConversions = true` and were refused: tz + no-tz, DECFLOAT + INT128, and the old "DECFLOAT child, exact result" rule. Now:

```sql
create table u5 (k int, tz timestamp with time zone, lts timestamp, d decfloat(16), big int128, uv decfloat(34));
create table t5 (id int, ts timestamp with time zone, w decfloat(34));
create index f1a on t5 (id) where id in (select lag(k, u5.d) over (order by k) from u5);          -- accepted; offset 1.5 -> 2 or 1
create index f1b on t5 (id) where id in (select nth_value(k, u5.d) over (order by k) from u5);    -- accepted
create index f1c on t5 (id) where ts in (select lag(u5.tz, 1, u5.lts) over (order by k) from u5); -- accepted; lts -> tz in the session zone
create index f1d on t5 (id) where w in (select lag(u5.uv, 1, u5.big) over (order by k) from u5);  -- accepted; INT128 rounded into DECFLOAT(34)
```
Only reachable through a subquery, but it's a regression of cases r4's code refused.

Fix: keep `false` for the generic walk (it's what keeps `count(v)`/`list(v)` from false positives), and add to `LagLeadWinNode`/`NthValueWinNode` (or in `AggNode::sessionDependency`, by name) (a) refuse if `rows`/`row`/`from` is DECFLOAT, and (b) for LAG/LEAD, `conversionSessionDependency(outExpr desc, arg desc)`. Add f1a and f1c to cases.sql.

### F2 - major (unmeasured) - a refused ALTER may leave the index marked for drop in the index root page
The check now throws from `StoreIndexNode::step2` inside `ModifyIndexList::exec` (DdlNodes.epp:13328-13340). For each rebuilt index, `upgradeSingleIndex` first runs `DropIndexNode::drop` (DdlNodes.epp:5541-5542). That calls `indexRelation->oldIndexVersion(tdbb, idxId, CacheFlag::OLD_DROP)` straight away (15161), renames the row to `TEMP_DEPEND...` with `MET_index_deferred_drop`, and pushes the drop node ahead of the store node. In `exec` the drop node's `step2` runs first: `IDX_mark_index` -> `BTR_mark_index_for_delete(..., transaction->tra_number)` (DdlNodes.epp:15267-15284, idx.cpp, btr.cpp:1569ff). That's a page change, not a record version. Then the store node throws.

The AutoSavePoint in `AlterRelationNode::execute` (DdlNodes.epp ~10516 / 10981) undoes the RDB$INDICES and RDB$DEPENDENCIES changes, but I can't see anything that undoes the IRT mark or the `OLD_DROP` cache version. If the user then **commits** (cases.sql does, straight after the three refused ALTERs), the IRT entry is "drop when transaction N is committed" with N committed, while RDB$INDICES says the index is active.

This path existed before (a rebuild that fails on key size or a compile error), but this fix makes it the normal outcome of a refused ALTER. cases.sql only checks the column types afterwards, not the indexes.

Measure: after the refused `alter table t4 alter n type decfloat(16); commit;`, reconnect and check:
```sql
select rdb$index_name, rdb$index_inactive, rdb$index_id from rdb$indices where rdb$relation_name = 'T4';  -- A1..A3 by their own names, active
set plan on; select id from t4 where n / 3 = 1;     -- PLAN (T4 INDEX (A1)), right rows after inserts
insert into t4 (id, n, n2, m) values (1, 3, 3, 3); commit;
drop index a1; commit;                               -- works
```
plus `gfix -v -full`. Also run it once without the reconnect, to see the in-memory cache state.

Fix if it reproduces: check before anything is marked. For example, a first pass in `ModifyIndexList::exec` that compiles and checks every `StoreIndexNode` with `checkSessionIndependent` before any node's `modify()` runs, or do the check in `upgradeSingleIndex` before `node->drop(...)`. Either way it should also fix the same hole for the older failure causes.

### F3 - minor - UdfCallNode still cross-mixes its arguments, so the new per-parameter check is undercut by false refusals
ExprNodes.cpp:14006: `return childrenSessionDependency(tdbb, csb, false);`. The only child is `args`, a `ValueListNode` with no override, so its own `sessionDependency` is the base with `checkConversions = true` (ExprNodes.cpp:418-421). That mixes all the arguments as if one were converted into another. `ProcedureSourceNode` was changed to `inputSources->childrenSessionDependency(tdbb, csb, false)` (RecordSourceNodes.cpp:1700). UdfCallNode wasn't:

```sql
set term ^;
create function fmt (amount decfloat(34), cur varchar(3)) returns varchar(60) deterministic
  as begin return cur || ' ' || amount; end ^
create function fd2 (a timestamp with time zone, b timestamp) returns int deterministic
  as begin return datediff(second from b to cast(a as timestamp)); end ^
set term ;^
create index f3a on t computed by (fmt(w, name));   -- refused (DECFLOAT + text); w -> DECFLOAT(34), name -> VARCHAR: no conversion
create index f3b on t computed by (fd2(ts, lts));   -- refused (zone + no zone); each goes to its own type
```
(`fd2`'s body is session-dependent, but bodies aren't checked by design; the refusal comes from the argument list.)

Fix: `if (args) if (auto d = args->childrenSessionDependency(tdbb, csb, false)) return d;` then the per-parameter loop. Related, smaller: the per-parameter check skips legacy UDFs (`fun_entrypoint`), whose arguments FUN_evaluate converts too, and `CustomAggNode` arguments (a custom aggregate's parameters) aren't checked at all. List both under "not checked" if they're not done.

### F4 - minor (theory) - TIME vs TIMESTAMP in a comparison takes today's date too
F2 of r4 was fixed in `conversionSessionDependency` (CAST, routine arguments), but the same move happens in comparisons. `CVT2_compare` converts the lower-priority operand to the higher (TIMESTAMP 21 > TIME 19, cvt2.cpp:95-97, 484-526) with `CVT_move`, and TIME -> TIMESTAMP sets `cb->getLocalDate()` (cvt.cpp:1845-1849). DSQL's ComparativeBoolNode doesn't check date/time comparability (BoolNodes.cpp, `dsqlPass`). The base walk sees two types without a zone and the DecodeNode pair loop only looks at zones and DECFLOAT:

```sql
create index f4a on t (id) where tm < lts;                                    -- theory: accepted; flips at midnight
create index f4b on t computed by (decode(tm, timestamp '2026-01-01 10:00:00', 1, 0));  -- theory: accepted
```
Check whether DSQL accepts `tm < lts` first. If it does: in the base (`compares || KIND_BOOLEAN`) and in the DecodeNode pair loop, refuse a TIME meeting a TIMESTAMP (with or without zone) with "CURRENT_DATE". COALESCE/IIF/CASE values are safe: `makeFromList` rejects TIME with TIMESTAMP (DataTypeUtil.cpp:147-167).

### F5 - minor (theory) - RANGE frames add a hidden DECFLOAT (or date) arithmetic node
`WindowedStream` builds `ArithmeticNode(order key +/- frame value)` at compile time for RANGE frames with a value bound (WindowedStream.cpp:634-660). That node isn't in the tree the check walks. The frame value is walked now (r53), but `1` alone isn't session-dependent. The arithmetic is, when the ORDER BY key is a DECFLOAT (ArithmeticNode.sessionDependency refuses any DECFLOAT result, ExprNodes.cpp:792-801) or a DATE with a DECFLOAT offset:

```sql
create index f5a on t (id) where id in (select count(*) over (order by uv range between 1 preceding and current row) from u);
-- uv = 1E+40: uv - 1 needs 41 digits; HALF_UP gives 1E+40, FLOOR 9.99..9E+39, so the frame (and the count) changes
```
Fix: in `WindowSourceNode::sessionDependency`, when `frameExtent->unit == RANGE` and a bound has a value, refuse if the first ORDER BY key or the value is DECFLOAT.

### F6 - minor (theory) - indexes that reach the altered column through a COMPUTED BY column, or through a routine, aren't rebuilt or checked
`modifyLocalFieldIndex` finds indexes through RDB$INDEX_SEGMENTS and RDB$DEPENDENCIES rows naming the altered field (DdlNodes.epp:5600-5603, 5641-5651). An index on `c`, where `c computed by (n / 3)`, depends on `c` only: the computed BLR is parsed by MET_scan_relation in its own csb, and dependencies are collected at parse time (par.cpp:500, 574, 590), so `n` isn't recorded for the index. `modifyField` has no dependency check on a type change.

```sql
create table t6 (id int, n integer, c computed by (n / 3));
create index f6a on t6 computed by (c);     -- accepted correctly
alter table t6 alter n type decfloat(16);   -- theory: allowed; F6A neither rebuilt nor checked, now DECFLOAT division
```
(This also leaves stale keys, integer division vs DECFLOAT, an upstream bug in its own right; worth a separate issue with a repro.) ALTER FUNCTION/PROCEDURE changing a parameter type under an index (`k31`'s `fd(d)` then `alter function fd (x timestamp with time zone) ...`) is the same shape. Fix: name both under "not checked" in the READMEs and PR.md. A full fix would follow dependencies transitively, which is too big for this PR.

### F7 - minor - the widened DECFLOAT rule refuses text and comparison functions of a DECFLOAT; the README describes it more narrowly
ExprNodes.cpp:509-517 now refuses any value node with a direct DECFLOAT child whose own result isn't DECFLOAT. Only `ConcatenateNode` and `CastNode` opt out. New refusals for expressions that don't round (DECFLOAT to text is exact, and SIGN, comparisons and lengths don't round):

```sql
create index f7a on t computed by (upper(v));                -- refused; text of a DECFLOAT
create index f7b on t computed by (trim(v));                 -- refused
create index f7c on t computed by (substring(v from 1 for 4));  -- refused (the value, not the position)
create index f7d on t computed by (sign(v));                 -- refused
create index f7e on t computed by (compare_decfloat(v, w));  -- refused
create index f7f on t computed by (char_length(v));          -- refused (accepted trade in r4)
create index f7g on t computed by (cast(v as blob sub_type text));  -- refused: conversionSessionDependency treats only isText() as text
```
None is common for an index; all are safe. The README says only "a DECFLOAT used where a whole number is taken (a length, position or scale ...)". Either opt StrCaseNode, TrimNode, StrLenNode and SIGN/COMPARE_DECFLOAT/TOTALORDER out, or reword the README: "any DECFLOAT argument of a function that doesn't return a DECFLOAT, except CAST and ||; cast it to VARCHAR first". Add f7a to cases.sql as a documented refusal either way.

### N8 - nit - ALTER now blocks on an index created before the fix; the README still says existing indexes aren't checked
`meaningChanged` is set for any TYPE clause, including the same type or a harmless widening. An index created by an older server on `cast(ts as timestamp) || name` makes `alter table t alter name type varchar(40)` fail with "depends on the session". The README (expression_indices:54-56, partial_indices:45-47) says ALTER checks rebuilt indexes and, in the next sentence, "Existing indices ... are not checked". Add: "an existing index that depends on the session must be dropped before ALTER COLUMN ... TYPE / ALTER DOMAIN ... TYPE of a column it uses."

### N9 - nit - UdfCallNode comment claims the DETERMINISTIC flag is checked
ExprNodes.cpp:13985-13986: "only its DETERMINISTIC flag is, as before". Nothing in the check, nor in CREATE INDEX upstream, reads `fun_deterministic` (grep: only `UdfCallNode::deterministic` and the optimizer use it). A non-DETERMINISTIC function returning `current_date` is accepted. Fine as a documented limit; the comment should say "the body isn't checked, nor its DETERMINISTIC flag".

VERDICT: merge after fixes (F1 and F3 before posting; measure F2 and fix it if it reproduces; F4-F7 fixed or listed under "not checked"; B1 still gates posting)
