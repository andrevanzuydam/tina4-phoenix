# Review r2a - overlay-binary-blob (#5629, CORE-5356)

Diff: `git diff upstream/master origin/fix/gh-5629`, one commit `c9fc0df366` on `b84db08316`,
`src/jrd/SysFunction.cpp` only (+7 -3).

## r1 findings - status

| r1 finding | Status |
|---|---|
| should-fix 1 - first-row charset transliteration untested and unmentioned | **Code/test side done, PR side not.** `test.py` has a `charset-first-row` case (UTF8 blob + ISO8859_1 blob placing), the commit message says "a text blob in another character set wasn't transliterated", and `gh_5629_test.py` has the same case. But `PR.md` doesn't carry the sentence r1 asked for (see should-fix 1 below), and nothing records that the new case is red on master. |
| nit 1 - comment tells history | Done: `// Blob arguments are read as the result blob type; impure->vlu_desc isn't set until below.` |
| nit 2 - subtype computed twice | Done: `impure->vlu_desc.setBlobSubType(blobResultDesc.getBlobSubType());` (SysFunction.cpp:5842). |
| nit 3 - firebird-qa test | Written: `/Users/mac/projects/firebird-qa-wt/overlay-binary-blob/tests/bugs/gh_5629_test.py`, on worktree branch `fix/gh-5629-test`, but **untracked** - not committed, not pushed. |
| Other - PR.md placeholders | Still `QA_RESULT` / `CI_RESULT`; see should-fix 1. |

## Fresh review of the change

The cause is as r1 described and the fix is still the right one. `evlOverlay` built both BPBs from
`impure->vlu_desc`, which `EVL_make_value` only fills further down; on a request's first call it is
zeroed, so `getBlobSubType()` gives `isc_blob_text` and `getCharSet()` gives `CS_NONE`. `blb::open2`
(blb.cpp:1599) then filters a binary source to text (every byte '.'), and the text branch at 1612 skips
transliteration because `to_charset == CS_NONE`. The new `blobResultDesc` is
`makeBlob(getResultBlobSubType(value, placing), resultTextType)` - exactly what `impure->vlu_desc` is set to
for blob results at 5841-5843 - so row 1 now reads its arguments the way rows 2+ already did.

Re-checked:
- **Paths.** Binary/binary, binary value + text/char placing (`getResultTextType`: cs1 = BINARY wins -> OCTETS;
  subtype 0 -> no filter), text value + binary placing (result subtype 0 -> raw, same as later rows), text +
  text same charset (no filter), text + text different charsets (transliterated into `ttype1`, the value's,
  per `getResultTextType`), NONE involved (no transliteration either way, blb.cpp:1612). NULL arguments and
  the negative/zero argument errors return before the new code. The non-blob/non-blob path builds
  `blobResultDesc` but never uses it - a few stores, harmless; making it conditional would cost more lines
  than it saves.
- **Exceptions.** No new failure points. A text blob that can't be transliterated now raises on row 1 (it
  already raised on row 2+); that is the r1 behaviour note, now in the commit message.
- **Buffer size.** With transliteration now on row 1, `len1`/`len2` are sized as
  `blb_length / minBytesPerChar(source) * maxBytesPerChar(result)` - already the bound rows 2+ relied on.
  ISO8859_1 -> UTF8 fits (1 -> up to 2 bytes, buffer allows 4).
- **Threads / lifetimes.** `blobResultDesc` is a stack local; `impure` is per request. No open/close pairs
  added. The two `blb::open2` calls are never closed explicitly - pre-existing, unchanged, out of scope.
- **Siblings.** As r1: the BLOB_APPEND calls (`BLB_gen_bpb_from_descs`) use built descriptors; no other
  `evl*` reads `impure->vlu_desc` before it is set. `grep -n "&impure->vlu_desc, bpb"` on the branch finds
  nothing else.
- **Upstream.** #5629 still OPEN (2 comments, no fix). `gh pr list --search "5629 in:title,body"` and
  `"overlay in:title,body"`: no PR. `git log upstream/master -i --grep=overlay`: only `a5c72b31fa` (merge)
  and `2f62443636` (`__OVERLAY__` define), neither related.
- **Style.** Tabs, const-free local is right (it's built by a mutator), engine helpers used, comment says
  why. Commit subject follows `Fix #NNNN - <title>`. Nothing to change.
- **firebird-qa behaviour.** No existing test reads row 1 of a binary OVERLAY or a cross-charset text
  OVERLAY and compares bytes (core_3231 runs a cross-charset case but doesn't check its output). Nothing
  pinned changes.

## The firebird-qa test (`gh_5629_test.py`), read against the code

- **Red on master:** yes, by the code path. Each `select` is its own request, so each first evaluation
  reads through a zeroed `vlu_desc`. Statement 1 (`order by id`, one OVERLAY node) -> `SAME_AS_CONCAT
  <false>` on whichever row is evaluated first (id 1 - the sort carries the stream fields and the select
  list is computed after); statement 2 -> `FIRST_ROW_FIRST_BYTE 46`; statement 3 -> `<false>`; statement 4
  -> raw `E1 E9` in a UTF8 result. Matches the 2026-12-06 red log of `test.py` for the binary cases (46,
  0/1, 2/3).
- **Green with the fix:** yes. Binary cases read raw; charset case: result ttype UTF8, placing
  transliterated, multibyte `substring` keeps 'ab', puts 'áé', then 'cdefgh' -> `abáécdefgh`.
- **Form:** `ID`, `ISSUE`, `TITLE`, `JIRA: CORE-5356`, `NOTES` with build hash, `isql_act`,
  `db_factory(charset='utf8')`, `execute(combine_output=True, charset='utf8')` (valid signature,
  plugin.py:1874). Matches the house style.

## Findings

### should-fix 1 - no recorded red/green for the round-2 tests, and PR.md is stale
`phoenix/fixes/overlay-binary-blob/` holds only `red-2026-12-06.md` / `green-2026-12-06.md`: 11 cases, run
on the old base `36fcb9c344` and the old branch `fix/overlay-binary-blob` `66b1f02a3b`. Nothing shows the
12-case `test.py` or `gh_5629_test.py` red on `b84db08316` and green on `c9fc0df366`; the QA test's NOTES
("Confirmed bug on ...b84db08316 ... Checked ... with the fix") claim runs that left no log. My reading
says both are red/green, but the release gate needs the runs. `PR.md` also still says branch
`fix/overlay-binary-blob` at `66b1f02a3b`, "11 checks ... 6 fail ... all 11 pass", has no word on the
first-row transliteration change r1 asked for, doesn't mention the firebird-qa test, and keeps the
`QA_RESULT` / `CI_RESULT` placeholders.

Change:
- Run `test.py` on the master slot (`b84db08316`) and the fix build; save as `red-<date>.md` /
  `green-<date>.md` (expect 5/12 and 12/12).
- Commit `tests/bugs/gh_5629_test.py` on `fix/gh-5629-test` in the firebird-qa fork and run it with
  `QA_SRC=/Users/mac/projects/firebird-qa-wt/overlay-binary-blob phoenix/qa/qa.sh run <engine> <label> tests/bugs/gh_5629_test.py`
  on both builds; keep the output.
- PR.md: branch `fix/gh-5629` `c9fc0df366`; "12 checks ... 7 fail on master, 12 pass"; add "This also
  makes the first row transliterate a text blob argument into the result character set, as later rows
  already did."; link the firebird-qa test; fill QA/CI results.

### nit 1 - charset case on master may fail as a decode error, not a diff
`gh_5629_test.py`, last `select`. On master the result is `ab\xE1\xE9cdefgh` labelled UTF8; the cast to
`varchar(20) character set utf8` doesn't validate (same charset), so isql emits invalid UTF-8 and the
plugin's UTF-8 decode of stdout may raise instead of showing a clean mismatch. Still red, just uglier.
If the red run shows a traceback, also select `octet_length(overlay(...))` as
`CHARSET_FIRST_ROW_BYTES 12`, which is red as `10` with no decode question. Optional.

### nit 2 - version marker
`@pytest.mark.version('>=6.0')` is right for a master-only fix. If a 5.0 backport is asked for, the test
can go to `>=5.0` (CRYPT_HASH exists since 4.0); leave the marker to the QA maintainer.

VERDICT: merge after fixes
