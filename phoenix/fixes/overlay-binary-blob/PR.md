# Pull request draft - not posted

**Title:** Fix #5629 - OVERLAY with binary blob - data corruption
**From:** `andrevanzuydam/tina4-phoenix:fix/overlay-binary-blob` (`66b1f02a3b`) **into** `FirebirdSQL/firebird:master`

---

Fixes #5629.

`evlOverlay` builds the BPB for reading its blob arguments from `impure->vlu_desc`, which isn't set until later. On the first call it's not a blob, `getBlobSubType()` gives `isc_blob_text`, and a binary blob is read through the binary-to-text filter: the first row's result is all '.' except the placed bytes. Later rows reuse the previous result's descriptor and are right.

The change: the result blob descriptor is made up front (result blob subtype and text type) and both BPBs are built from it.

## Testing

11 checks, results compared in full with SUBSTRING || ... || ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/overlay-binary-blob)): the issue's first row, all rows, single-row queries, longer inserts, a binary placing blob; text blobs and VARCHAR unchanged. On master 6 fail; with the change all 11 pass.

firebird-qa: the 9 tests with OVERLAY fail the same tests on master and with this change. Full suite: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
