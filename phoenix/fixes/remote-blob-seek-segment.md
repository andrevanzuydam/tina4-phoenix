# Reading a blob after a seek over the network runs past its end (#9101)

**Upstream check (2026-12-06).** No comments, no upstream PR. The nearest is #7424 (#7422, a seek in a temporary blob), merged for 5.0. `upstream/master` is `36fcb9c344`; this branch is cut from it.

**Problem.** The issue's own program, measured on `sd-base`: over `inet://`, `seek(0, 35)` on a 40-byte stream blob written as 13 + 22 + 5 bytes, then `getSegment`, returns 9 bytes, "third" plus 4 zero bytes. Embedded returns 5. Reading on to the end is worse: 28 to 45 KB come back instead of the 5-18 bytes left, so the client is walking through memory past its buffer.

**Cause (read in source).** The report blames `op_seek_blob`, but that path isn't reached here. A small blob fetched by a select arrives inline (#8318), so `Blob::seek` goes to `seekCached`. `rem_port::sendInlineBlob` packs a stream blob in pieces of `max_segment` bytes - 22 + 18 here. It sends the engine's info unchanged, though, and `num_segments` there counts the `putSegment` calls (3). `seekCached` takes 3 as its number of pieces, decides piece 2 isn't the last, and sets the fragment to `max_segment - offset % max_segment` = 9 where only 5 bytes remain.

**Fix.** `seekCached` counts the pieces the way the server packed them: `ceil(total_length / max_segment)`. It only runs for stream blobs; segmented ones are refused before that. `num_segments` stays as the engine reported it, so `getInfo` still answers the same.

**Proof.** [test.py](remote-blob-seek-segment/test.py) builds [seekread.cpp](remote-blob-seek-segment/seekread.cpp) against the engine, then seeks to every offset, reads to the end and compares with the blob's real tail. It runs remote and embedded:
- the issue's seek to 35
- every offset of the 13 + 22 + 5 blob (41 seeks)
- every offset of a 4,650-byte blob written in 60 pieces of 1 to 150 bytes
- a segmented blob still refuses the seek
- [red 5/8](remote-blob-seek-segment/red-2026-12-06.md) on `sd-base` (all three remote sweeps), [green 8/8](remote-blob-seek-segment/green-2026-12-06.md)
- firebird-qa: blob subset (47 tests), see PRS.md

**Branch.** `fix/remote-blob-seek-segment` (`b2ff96b0f5`), PR text in [PR.md](remote-blob-seek-segment/PR.md), not posted.
