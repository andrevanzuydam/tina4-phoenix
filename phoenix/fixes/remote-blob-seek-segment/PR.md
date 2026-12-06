# Pull request draft - not posted

**Title:** Fix #9101 - Remote protocol: getSegment() after seek() on a stream blob opened without a stream BPB returns wrong length (garbage past the blob remainder)
**From:** `andrevanzuydam/tina4-phoenix:fix/remote-blob-seek-segment` (`b2ff96b0f5`) **into** `FirebirdSQL/firebird:master`

---

Fixes #9101.

The blob in the report is small enough to arrive inline, so the seek goes to `Blob::seekCached`, not `op_seek_blob`. `rem_port::sendInlineBlob` packs a stream blob in pieces of `max_segment` bytes (22 + 18 for the report's blob) but sends the engine's `num_segments` unchanged, and that counts the `putSegment` calls (3). `seekCached` used that count as the number of pieces, so after seeking into the last piece it still set the fragment length as if a full piece followed. The change counts the pieces as `ceil(total_length / max_segment)`, the way the server packed them. `num_segments` itself is untouched, so `getInfo` answers as before.

## Testing

[Test on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/remote-blob-seek-segment): a small C++ program seeks to every offset, reads to the end and compares with the blob's real tail, over `inet://` and embedded. It covers the report's blob (41 offsets), a 4,650-byte blob written in 60 uneven pieces (4,651 offsets), and a segmented blob that must still refuse the seek. On master the remote sweeps fail; reading on after the bad length returns tens of KB. With the change all pass, remote and embedded.

firebird-qa: QA_SUBSET. Full suite: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
