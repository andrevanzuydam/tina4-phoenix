# OVERLAY on a binary blob corrupts the first row (#5629)

**Upstream check (2026-12-06).** No upstream PR covers it; #5629 (2016) has only the reporter's note that 2.5.5 got every row wrong. `upstream/master` is `36fcb9c344`; this branch is cut from it.

**Problem.** `overlay(prava placing ascii_char(1) from 200 for 1)` on a binary blob returns, for the first row of the query, a blob where every byte except the placed one is 0x2E ('.'). The following rows are right. A single-row query is always "the first row".

**Cause (read in source).** `evlOverlay` opens the blob arguments with a BPB built by `BLB_gen_bpb_from_descs(value, &impure->vlu_desc, ...)` - the impure result descriptor, which is only set further down. On the first call it's still empty; as a non-blob, `getBlobSubType()` answers `isc_blob_text`, so the binary blob is read through the binary-to-text filter, which prints its bytes as dots. From the second call on, the descriptor holds the previous result's blob type and the read is right.

**Fix.** The result's blob descriptor (`getResultBlobSubType`, result text type) is made before the blobs are read, and both BPBs are built from it.

**Proof.** [test.py](overlay-binary-blob/test.py), each result compared in full (SHA-256) with SUBSTRING || ... ||:
- the issue's first row of 403 bytes, all three rows, the first byte, the length, the placed byte, a single-row query
- a longer insert, a binary blob as the placing value
- unchanged: UTF8 text blobs on first and later rows, VARCHAR
- red 5/11 on upstream `36fcb9c344`, [green 11/11](overlay-binary-blob/green-2026-12-06.md)
- firebird-qa: the 9 tests with OVERLAY fail the same 2 as master

**Branch.** `fix/overlay-binary-blob` (`66b1f02a3b`), PR text in [PR.md](overlay-binary-blob/PR.md), not posted.
