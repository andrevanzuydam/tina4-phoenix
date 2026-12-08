# Review r8 - session-dependent-index-keys

- Branch: `fix/session-dependent-index-keys`, tip `486c2357898`, previous reviewed tip `d12a69acf8f`, merge base `844f240552` (upstream master). Delta: 2 files, +37/-2 (RecordSourceNodes.cpp, README.expression_indices).
- Read-only review: nothing built or run. Claims are from source at `486c2357898` (file:line given) and are **theory** until run, unless marked measured. The author's measurement on this tip stands: r01-r71 refused (r56 not in the file, 70), k01-k38 created (38), A1-A3 refused, release + debug, no assertions; master creates all 108.

## Status of r7 findings

| r7 | Status |
|---|---|
| F1 DECFLOAT FIRST / SKIP / OFFSET / FETCH | **Fixed** (RecordSourceNodes.cpp:3381-3392). Both counts, before the expression walk. |
| F2 UNLIST ... RETURNING conversion | **Fixed for every input but a non-text blob** (RecordSourceNodes.cpp:4720-4744); see F1 below. |

## Answers to the questions asked

- **Is `m_csbTableValueFun` / `recordFormat` valid at check time?** Yes. Both are set in `TableValueFunctionSourceNode::parse` (RecordSourceNodes.cpp:4647, 4689), which is BLR parse, before pass1/pass2; nothing clears them. `copy()` shares the same pointer with the new node (4840), so a copied source (view expansion, a reused subquery) carries it too. A DSQL-side node has it null and the code checks for that (4729). The check itself runs in `makeStatement`'s `beforeCsbRelease`, after pass1/pass2 (Statement.cpp:414-419, 430-435), so the csb streams `getDesc` needs are alive.
- **Does `recordFormat->fmt_desc` hold only the returned columns?** Yes. `Format::newFormat(pool, count)` with `count` read from the BLR output-field list (4665-4687), one `PAR_desc` per declared column; null flags live in the record's flag bytes (`FLAG_BYTES`, 4668), not in `fmt_desc`. UNLIST allows one column (4994-5001), GEN_SERIES one. No internal descriptor that could cause a false refusal.
- **What is `inputList->items[0]` for UNLIST?** The input value with its own type, unchanged: DSQL types only a parameter there (4969-4970), and the default output type is derived from it (4987-4993). At run time the input never reaches the target as itself: a non-blob value is turned into text first (`MOV_make_string2`, TableValueFunctionScan.cpp:211, 229), and a blob is read raw with `BLB_get_data` (304) and each piece wrapped as text (`makeText`, 213, 246, 290). So the real `from` of the `MOV_move` (114) is always text. The new code uses the input's declared type instead. For text, text blob, DATE/TIME/TIMESTAMP (with or without zone), integers, INT128, DOUBLE and DECFLOAT that's as strict or stricter than the text path (text into a zone type, into DECFLOAT(16), or 17+ digits into DECFLOAT) and matches what the CAST rule already refuses. The one type where it's weaker is a blob that isn't `SUB_TYPE TEXT`: F1.
- **`ROWS m TO n` counted twice?** Harmless. `rse_first` is `n - m + 1` and `rse_skip` is `m - 1` (ArithmeticNode); with a DECFLOAT operand the new type check returns "SET DECFLOAT ROUND" first (3384-3389), which is what `ArithmeticNode::sessionDependency` would have returned on the walk. Same message, first wins, no extra work of note.
- **GEN_SERIES goes through the same override.** `items[0]` is the start value, which DSQL requires to be exact (5048-5059), and the column is BIGINT or INT128 of the common scale; exact to exact gives no rule in `conversionSessionDependency` (ExprNodes.cpp:542-575). No false refusal.

## Checked and fine (end-to-end, not settled in r4-r7)

- **Views in a subquery.** `RelationSourceNode::sessionDependency` returns nullptr (RecordSourceNodes.cpp:1088-1091), but the check runs after pass1, where a view's `RelationSourceNode` has been replaced by its expanded RSE, so the view body is walked like any subquery. No hole there.
- **Outer join ON conditions** sit in the nested `RseNode`'s `rse_boolean` and are reached through `rse_relations` (3417-3423).
- **A text, DOUBLE or INT128 FIRST/SKIP** is converted by `CVT_get_int64`'s own parse or rounding (cvt.cpp:3671-3720), not the session's: correctly not refused.
- **Crash risk in the delta:** none found. Every `getDesc` runs on a compiled node with the csb alive; `items[0]` and `format` are null-checked; `fmt_desc` is iterated by range.

## Findings

### F1 - minor (theory) - UNLIST of a non-text blob still converts in the session
`conversionSessionDependency` counts a blob as text only when it's `SUB_TYPE TEXT` (ExprNodes.cpp:544). UNLIST doesn't care: a `BLOB SUB_TYPE BINARY` input is read raw (TableValueFunctionScan.cpp:221, 304) and every piece goes in as text (290), then `MOV_move` (114) into the RETURNING type. With `from` = binary blob, none of the rules fire (no text, no date/time, no DECFLOAT), so the zone and DECFLOAT cases of r7 F2 come back for this one input type.

```sql
create index f1a on t (id) where ts in (select x from unlist(cast('2026-01-01 10:00' as blob sub_type binary), ',' returning timestamp with time zone) as l(x));  -- theory: accepted; key set moves with SET TIME ZONE
create index f1b on t (id) where v in (select x from unlist(cast('1.12345678901234567' as blob sub_type binary), ',' returning decfloat(16)) as l(x));           -- theory: accepted; last digit per SET DECFLOAT ROUND
```
(A correlated `unlist(t.bin_col, ...)` is the realistic form. Check first that UNLIST takes a binary blob; I found no restriction in `makeField`, 4965-5005, but didn't run it.)

Fix (one line, local to UNLIST): after `getDesc` at 4733, `if (from.isBlob()) from.makeText(1, CS_NONE);` so a blob of any sub-type is treated as the text it becomes. Keep `conversionSessionDependency` as is; CAST of a binary blob isn't this path. Add f1a to cases.sql.

### N2 - nit - DECFLOAT input with RETURNING INTEGER (or another exact type) is refused though the run converts through text
`from` = DECFLOAT, `to` = INTEGER gives "SET DECFLOAT ROUND" (ExprNodes.cpp:562-563), but the run goes DECFLOAT -> text (`MOV_make_string2`) -> INTEGER via CVT's own parse, which rounds half-up regardless of the session. A false refusal of an odd construct; conservative, leave it unless it's free. The comment at 4727 says "UNLIST" while the override also covers GEN_SERIES; harmless (see above), wording only.

VERDICT: merge after fixes (F1 is one line plus one case, same reach as r7 F2; N2 optional; B1 still gates posting)
