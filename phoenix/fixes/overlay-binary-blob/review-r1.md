# Review r1 - overlay-binary-blob (#5629, CORE-5356)

Diff: merge-base 36fcb9c344 .. origin/fix/overlay-binary-blob, `src/jrd/SysFunction.cpp` only (+8 -2).

## What the change does

`evlOverlay` built the BPB for reading its blob arguments from `impure->vlu_desc`, which is only set
further down (`EVL_make_value`, ~line 5800). On the first call the impure descriptor is still zeroed:
`dsc::getBlobSubType()` returns `isc_blob_text` for a non-blob and `getCharSet()` returns `CS_NONE`, so a
binary (`sub_type 0`) blob was opened as binary-to-text, `blb::open2` found the filter (`to && from != to`)
and every byte came back as `.` (46). Later rows reuse the previous row's blob descriptor and are right.
That matches the issue exactly (first row 46, others fine).

The fix builds a local `dsc` with `makeBlob(getResultBlobSubType(value, placing), resultTextType)` and
uses it for both BPBs. That is exactly what `impure->vlu_desc` holds on the second and later calls
(SysFunction.cpp ~5801-5803), so every row now reads its arguments the same way.

## Checked

- **Paths.** Binary value + text placing (the issue): result subtype binary (`getResultBlobSubType`
  only picks subtype 2 when it is untyped), target type 0, `open2` skips filtering - raw bytes, right.
  Binary placing blob: same. Text value + binary placing: result binary, read raw - same as later rows on
  master. Text + text same charset: no filter either way. NULL arguments return before the new code.
  Non-blob/non-blob never opens a blob. No exception paths added; the local `dsc` has no cleanup.
- **Threads.** The new state is a stack local; `impure` is per-request. Nothing shared.
- **Siblings.** The only other `BLB_gen_bpb_from_descs` calls in SysFunction.cpp (2393, 2488 - BLOB_APPEND)
  use fully built descriptors. `mov.cpp:397` and `ExtDS.cpp:2511` build their target desc first. No other
  function reads `impure->vlu_desc` before setting it to build a BPB. Nothing left behind.
- **Upstream.** #5629 is still OPEN on FirebirdSQL/firebird; `gh pr list --search "5629"` and
  `"overlay in:title"` find no PR; `git log upstream/master --grep=overlay` has nothing on this.
- **Style.** `dsc::makeBlob` and `DataTypeUtil::getResultBlobSubType` are the engine's own helpers; the
  change is the smallest complete one. Tabs, brace style and naming fit the surrounding code.

## Findings

### should-fix 1 - first-row behaviour also changes for text blobs in another charset, untested and unmentioned
`src/jrd/SysFunction.cpp:5740` (new `blobResultDesc`), effect at 5749 / 5770.

On master the first call's target charset was `CS_NONE` (zeroed desc), so `open2` never transliterated:
a text blob whose charset differs from the result text type was read raw on row 1 and transliterated on
rows 2+. With the fix row 1 is transliterated into the result charset too. Example (firebird-qa
`tests/bugs/core_3231_test.py`, third statement): value `blob sub_type 1 character set utf8`, placing
`blob sub_type 1 character set iso8859_1` - master fed raw ISO-8859-1 bytes `E1 E9` into the UTF8
`cs->length()` / `substring()` on the only row; with the fix they arrive as proper UTF-8. This is a
correct change (it is the same bug, second symptom), but:
- `test.py` doesn't cover it: its text-blob cases are UTF8 blob + UTF8 literal, so the charsets match and
  no transliteration happens on either path.
- A row that can't be transliterated now raises on row 1 instead of silently passing raw bytes - again
  the same as rows 2+, but a visible change.

Change: add a case to `test.py`, e.g.
`overlay(cast('abcdefgh' as blob sub_type text character set utf8) placing cast(_iso8859_1 'áé' as blob sub_type text character set iso8859_1) from 3 for 0)`
compared to `'abáécdefgh'` (red on master, green with the fix), and one sentence in PR.md: "This also
makes the first row transliterate text blob arguments into the result character set, as later rows already did."

### nit 1 - comment tells history rather than the rule
`src/jrd/SysFunction.cpp:5736-5738`. Firebird comments in this file describe the code; ticket references
are rare (one `See CORE-5062` at 2629). Suggest:
```cpp
	// Blob arguments are read as the result blob type; impure->vlu_desc isn't set until below.
```
and keep the CORE-5356 / dots story in the commit message.

### nit 2 - result blob subtype computed twice
`src/jrd/SysFunction.cpp:~5802`. The blob branch calls `getResultBlobSubType(value, placing)` again and
`setTextType(resultTextType)`; it could use `blobResultDesc.getBlobSubType()` (or the local could become
`const auto resultBlobSubType = ...` used in both places). Purely cosmetic; fine to leave.

### nit 3 - firebird-qa test for upstream
No firebird-qa test pins OVERLAY on a binary blob (`grep -rln overlay tests/` - core_3231, core_4599,
core_6542, gh_5534, core_4460, test_overlay_01 - none read the first row of a binary blob and check bytes).
core_3231 executes but does not compare output, so it can't break. Upstream will want a `gh_5629_test.py`;
the issue's query against a 403-byte binary blob, comparing `octet_length` and `crypt_hash(... sha256)`
with the SUBSTRING || equivalent, as `test.py` already does, ports directly. Offer it in the PR or leave
to the QA maintainer.

### Other
- `test.py` is a real red/green test: red log shows 6/11 failing on the merge-base build (first-row
  checks give 46), green log 11/11 on the branch. It compares whole values by hash, not just byte 1. Good.
- PR.md still has `QA_RESULT` / `CI_RESULT` placeholders - fill before posting.

VERDICT: merge after fixes
