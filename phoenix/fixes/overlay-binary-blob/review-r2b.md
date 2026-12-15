# Review r2b - overlay-binary-blob (fix/gh-5629, c9fc0df366 on b84db08316)

Issue #5629 (CORE-5356), open upstream. Reviewed fresh from the diff, the source at
`origin/fix/gh-5629` and `upstream/master` (b84db08316, still the upstream head), without
reading earlier rounds.

## What the change does

`evlOverlay` (src/jrd/SysFunction.cpp:5714) opened its blob arguments with a BPB built from
`impure->vlu_desc` as the target, before that descriptor is written (EVL_make_value at
:5841). The change builds a local `dsc blobResultDesc` with
`makeBlob(getResultBlobSubType(value, placing), resultTextType)` at :5769-5771 and uses it as
the BPB target for both reads (:5780, :5801) and for the result's subtype (:5842).

## What `impure->vlu_desc` held before, and now

- The request's impure area is sized with `Array<UCHAR>::grow()` at request creation
  (Statement.cpp:1141), and `grow()` memsets to 0 (array.h:356). `SysFuncCallNode::execute`
  passes the impure straight through (ExprNodes.cpp:12651). So on the first call of a request
  `vlu_desc` is all zero: `dtype_unknown`, `getBlobSubType()` = `isc_blob_text` (non-blob,
  dsc.h:246), `getCharSet()` = `CS_NONE`. The BPB said "target text, NONE".
- From the second call on (and on every call of a re-executed request) it held the previous
  result: `EVL_make_value(value-or-placing)` + `setBlobSubType(getResultBlobSubType)` +
  `setTextType(resultTextType)`. For the BPB only subtype and charset count
  (BLB_gen_bpb_from_descs, blb.cpp:585), and those are exactly what `blobResultDesc` now
  carries (`makeBlob` applies the text type only when the subtype is text, the same as
  `setTextType` on the copied desc; `getCharSet()` gives `CS_BINARY` for any non-text blob in
  both). **So rows 2+ are byte-for-byte unchanged; only the first call changes, and it now
  behaves like every later call did.** That's the right fix: the cause, not the symptom.

## Every argument combination (first call, before -> after; filter decision is blb.cpp:1593-1619)

| value | placing | result subtype / cs | first call before | first call now |
|---|---|---|---|---|
| binary blob | char/varchar (issue) | 0 / OCTETS | 0->text NONE: internal filter 0, bytes become '.' (46) | 0->0, no filter, raw - **fixed** |
| binary blob | binary blob | 0 | both filtered to '.' | raw - **fixed** |
| text blob cs X | binary blob | 0 (subType2 untyped wins) | 1->1 NONE, no filter | 1->0, `to == 0`, no filter - same |
| binary blob | text blob | 0 | placing 1->1 NONE no filter; value filtered | value raw, placing 1->0 raw - **fixed** |
| varchar | binary blob | 0 / OCTETS | placing filtered to '.' | raw - **fixed** |
| text blob X | varchar Y | 1 / X (unless X NONE/ASCII) | X->NONE, no filter | X->X, no filter - same |
| text blob ASCII | varchar/blob UTF8 | 1 / UTF8 | no filter | ASCII->UTF8 filter (as rows 2+) |
| varchar UTF8 | text blob ISO8859_1 | 1 / UTF8 | raw ISO bytes into a UTF8 result (broken UTF8) | transliterated - **fixed** |
| text blob UTF8 | text blob ISO8859_1 | 1 / UTF8 | same corruption | transliterated - **fixed** |
| anything | OCTETS string / NONE text | OCTETS or NONE target | no filter | no filter (`to_charset == CS_BINARY` / NONE skip) - same |
| text blob NONE | text blob UTF8 | 1 / UTF8 | no filter | NONE source, no filter - same |
| blob sub_type -N (user) | varchar or binary blob | -N or 0 | -N->text: no internal filter (from < 0) -> **isc_nofilter on the first row** | -N->-N / -N->0, no filter - works now |
| blob sub_type 2..8 (BLR, ACL...) | varchar | 2..8 | value pretty-printed through the internal filter | raw - **fixed** |
| blob sub_type 2..8 | text blob (or other subtype != 0) | 2..8 | value pretty-printed, placing raw: garbage, no error; rows 2+ raised isc_nofilter (1->N) | isc_nofilter on every row |
| NULL in any argument | - | - | returns before any read; impure untouched | same |
| FOR omitted | - | - | length from `cs` of the result text type, unaffected by the BPB | same |

`resultTextType` and the `cs` used for lengths are unchanged; the only thing that moved is the
read target. The length estimates (`blb_length / minBPC(arg cs) * maxBPC(result cs)`) now see
the filter's `ctl_total_length` (transliteration estimate, filters.cpp:876) on the first row
too - the same as rows 2+, so no new truncation path.

Threads: the state is the request's own impure area; no sharing. Lifetimes: both blobs are
closed by `BLB_get_data(..., true)` (it always closes), the result blob by `BLB_close`; the
change adds no open/close and no debug-build assertion is near it.

## Findings

### nit - PR.md "Changes you'll see" misses the subtype cases
`phoenix/fixes/overlay-binary-blob/PR.md`. Two visible changes on the first row aren't said:
1. OVERLAY on a blob with a user (negative) subtype used to fail on the first row with
   "filter not found to convert type -N to type 1" (open_blob, blob_filter.cpp:379) and now
   works.
2. A value blob with an internal subtype 2..8 and a text (or other non-binary) placing blob:
   a single-row query used to return the value's filtered text form with no error and now
   raises isc_nofilter, as rows 2+ always did.
Add one sentence: "Blobs of other subtypes now behave on the first row as on later rows:
user subtypes no longer fail with 'filter not found', and a text blob placed into a BLR or
other internal-subtype blob raises it on every row, not only from the second." Both are
consistent results, so no code change.

### nit - SysFunction.cpp:5769 comment runs to 95 columns
`// Blob arguments are read as the result blob type; impure->vlu_desc isn't set until below.`
The guide prefers < 80. The surrounding function already has long lines, so it's only a nit;
e.g. split it:
```
	// Read blob arguments as the result blob type: impure->vlu_desc isn't
	// set until the result is made below.
```
The comment itself is good - it states the invariant that caused the bug.

### Style otherwise
Smallest complete change; follows the `ExprNodes.cpp` concatenate pattern (a local result desc
as the BPB target, ExprNodes.cpp:4272/4293). `blobResultDesc` can't be `const` (built by
`makeBlob`). Tabs correct, braces untouched, reuses `blobResultDesc.getBlobSubType()` instead of
calling `getResultBlobSubType` twice. Nothing to change.

## Siblings

None. Every other `BLB_gen_bpb_from_descs` / `open2` in SysFunction.cpp (2420, 2515, 3126,
3622, 3726) and ExprNodes.cpp (4272, 4293, 12923) builds its target from a desc it already
holds or uses `streamBpb`. Only OVERLAY read through the not-yet-made result.

## firebird-qa tests that could change

`grep -rli overlay tests`: core_3231 (python_act, executes the UTF8/ISO8859_1 blob queries
but never fetches or compares - the ISO case is now transliterated, nothing pinned),
gh_5534 (same-typed blob/varchar, no change), core_4599 and test_overlay_01 and core_4460
(varchar only, no blob path), core_6542 (timing ratio note), gh_0310 (keyword list). None
pins a result this change alters.

## Proposed firebird-qa test (`firebird-qa-wt/overlay-binary-blob/tests/bugs/gh_5629_test.py`)

Red on master, green with the fix, by the code path. Every statement is its own request, so
each OVERLAY node's first call reads a zeroed `vlu_desc` on master:
- issue query: one row (whichever is evaluated first) is read through filter 0 -> hash differs
  -> `<false>`; with the fix all `<true>`.
- `FIRST_ROW_FIRST_BYTE`: master 46, fix 0.
- binary placing: both blobs filtered on master -> `<false>`.
- charset: master 2 raw ISO bytes -> 10 bytes (and the varchar cast gets broken UTF8 or a
  malformed-string error); fix transliterates -> 12 and `abáécdefgh`. Traced through the
  UTF8 `substring` path with `from 3 for 0`: 2 + 4 + 6 = 12.
It compares full results (hash against SUBSTRING || concat), not one byte, and runs
single-row and multi-row. isql, UTF8 connection - matches the reporter's path closely enough
(the reporter's tool isn't named). Name `gh_5629_test.py` with `ID: issue-5629` and
`JIRA: CORE-5356` follows the maintainer's current practice for old CORE issues (gh_5588,
gh_5082, gh_5009 do the same), even though our testing-method.md says `core_5356` - the
skill's rule is the stale one here. `@pytest.mark.version('>=6.0')` is fine for a master-first
PR; widen it if a backport goes in. No change needed.

## Upstream

No PR for 5629, 5356, "overlay" or evlOverlay (`gh pr list --state all`). Issue still open;
upstream/master is b84db08316, the branch base, and its evlOverlay is the unfixed code.

VERDICT: merge as is
