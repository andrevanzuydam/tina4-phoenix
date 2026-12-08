# Review r9 - session-dependent-index-keys

- Branch: `fix/session-dependent-index-keys`, tip `ea92b1636ed`, previous reviewed tip `486c2357898`, merge base `844f240552` (upstream master). Delta: 1 commit, 1 file (src/jrd/RecordSourceNodes.cpp), +4/-3.
- Read-only review: nothing built or run. Claims are from source at `ea92b1636ed` (file:line given) and are **theory** until run, unless marked measured. The author's measurement on this tip stands: r01-r72 refused (r56 not in the file, 71), k01-k39 created (39), ALTERs as before, release + debug, no assertions; r72 (binary BLOB UNLIST returning TIMESTAMP WITH TIME ZONE) accepted at r8, refused now; master creates all 110.

## Status of r8 findings

| r8 | Status |
|---|---|
| F1 UNLIST of a non-text blob | **Fixed** (RecordSourceNodes.cpp:4732-4735). `from` is now text for every input, not only blobs; wider than the one-line fix proposed, and matches the run path. r72 is the case. |
| N2 DECFLOAT input RETURNING an exact type | **Fixed** as a side effect: `from` is text, so the "out of DECFLOAT" rule (src/dsql/ExprNodes.cpp:561-562) no longer fires. The comment now names UNLIST and says why GEN_SERIES is skipped. |

## Answers to the questions asked

- **Is `funcId` the right discriminator?** Yes. It's read from BLR in `TableValueFunctionSourceNode::parse` (RecordSourceNodes.cpp:4641), handed to `parseFunction` (4642, which only knows `blr_table_value_fun_unlist` and `_gen_series`, 4705-4709), and stored on the `jrd_table_value_fun` straight after it's created (4647-4649), before the alias and format are read. `copy()` passes the same `m_csbTableValueFun` to the new node (4841) and uses its `funcId` to build it (4837-4838), so a copied source keeps it. It's a `USHORT` (exe.h:418) compared with an `unsigned char` constant (blr.h:525): a plain integer promotion, no sign or width trap. GEN_SERIES (2) never enters the block, which r8 showed is correct: its column is exact and its input is exact.
- **Is `makeText(1, CS_NONE)` a valid stand-in for every rule?** Yes. `conversionSessionDependency` (src/dsql/ExprNodes.cpp:542-574) reads `from` only through `isText()`, `isBlob()`/`getBlobSubType()`, `isDateTime()`/`isDateTimeTz()`/`isTime()`, `isDecFloat()`, `isApprox()` and `dsc_dtype`. No rule looks at length, charset, collation or scale. Any text descriptor gives the same answers: `fromText` true, every date/time and DECFLOAT test on `from` false. So the rules that can fire are exactly "text into a zoned type" (SET TIME ZONE) and "text into DECFLOAT" (SET DECFLOAT ROUND), which are the two conversions the run really does (r8: every piece reaches `MOV_move` as text, TableValueFunctionScan.cpp:114, 211-290).
- **Can a DSQL-built node reach the check with a null `m_csbTableValueFun`?** Not into a deref. `format` is `nullptr` when `m_csbTableValueFun` is null (4730), and `&&` evaluates left to right and stops at the first false, so `m_csbTableValueFun->funcId` (4732) is only read when `format` is non-null, which needs `m_csbTableValueFun` non-null. A DSQL node has no `recordFormat` at all and leaves the check with no refusal, as at r8 (and the check runs on the compiled JRD tree anyway, Statement.cpp:414-435).
- **Dropping `inputList->items.hasData() && items[0]`** is safe: the descriptor no longer comes from the input, and `childrenSessionDependency` (4726) already walked whatever inputs there are. `inputList` itself is null-checked at 4722.

## Findings

None that block.

### N1 - nit - conservative refusals that are now wider
With `from` as text, UNLIST of an INTEGER, DOUBLE or DECFLOAT(34) input RETURNING DECFLOAT is refused ("SET DECFLOAT ROUND"), where r8 let INTEGER -> DECFLOAT(34) and DECFLOAT(34) -> DECFLOAT(34) through. The run does go through text (`MOV_make_string2`) and the text parse, so the reason given is the real path; for short integers the result can't actually move. Odd constructs, the error is right about the path, and keeping one rule is better than special-casing digit counts. Leave it.

### N2 - out of scope (theory, not checked) - text literals `'NOW'` / `'TODAY'` into a date/time type
Text into DATE or TIMESTAMP (no zone) is not flagged by any rule, and the special strings take the current date or time (in the session zone for `'NOW'` into TIMESTAMP). This is shared with CAST and predates the delta; not a regression here and not part of this fix's reach. Note it, don't widen this PR.

VERDICT: merge (delta is correct, null-safe and matches the run path; B1 still gates posting)
