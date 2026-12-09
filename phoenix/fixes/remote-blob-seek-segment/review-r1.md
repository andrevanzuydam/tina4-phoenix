# Review r1 - remote-blob-seek-segment (#9101)

Branch `origin/fix/remote-blob-seek-segment` (`b2ff96b0f5`), net diff: `src/remote/client/interface.cpp` +7/-2, in `Blob::seekCached`.

## What the change does, checked against the source

- The reporter thinks the bug is on the non-cached `op_seek_blob` path. It isn't. `Attachment::openBlob` (interface.cpp ~5960) hands out the cached inline `Rbl` only when `bpb_length == 0`; with a BPB it releases the cache and does a real `op_open_blob2`. That explains every row of the issue's table: no BPB means cached, which is wrong; stream BPB means non-cached, which is right. So `seekCached` is the right place, and the PR text says so correctly.
- `rem_port::sendInlineBlob` (server.cpp 6122-6225 on the branch) opens the blob without a BPB and, for a stream blob, overwrites its local `num_segments` with `ceil(total_length / max_segment)`. It then fills `max_segment`-sized pieces (`inLen = MIN(end - ptr, max_segment)`; the engine's stream `getSegment` fills the buffer), and `fb_assert(ptr == end)` pins that layout. The info block sent to the client is the raw engine answer, though, so the client's `rbl_info.num_segments` is the engine's `blb_count` (one per `putSegment`, blb.cpp:1695). For the report's blob that is 3, while the client holds 2 pieces (22 + 18).
- Old code: offset 35, `seg = 35/22 + 1 = 2`, `2 < 3`, so `rbl_fragment_length = 22 - 13 = 9` while only 5 bytes remain. That matches the reported `got=9`. In `getSegment`'s cached loop, `blob->rbl_length -= l` then underflows the `USHORT` (remote.h `rbl_length`), and the next calls read past `rbl_data`. The red run shows 28-45 KB returned. So this is an out-of-bounds heap read in fbclient, not only a wrong length.
- New code: `chunks = ceil(total_length / max_segment)`, the same formula the server packs with. `seg == chunks`, so `rbl_fragment_length = rbl_length = 5`. Correct.
- Edge cases:
  - `total_length == 0`: the `offset == total_length` branch runs first, so there is no division by zero. In the `else` branch `offset < total_length`, so `total_length > 0` and `max_segment > 0`.
  - Segmented blobs: refused at the top of the function, unchanged.
  - Types: `chunks` is `FB_UINT64` and `seg` is `ULONG`, so the comparisons are unsigned on both sides with no sign warnings.
  - `num_segments >= chunks` always holds for putSegment-written blobs. So the old and new results differ only when the seek lands in the last piece while `num_segments > chunks`, which is exactly the bug. Every other seek behaves as before.
- Debug build: `fb_assert(seg <= chunks)` holds because `offset < total_length`. `fb_assert(rbl_ptr < rbl_data.end())` holds because `offset + 2*seg < total + 2*chunks`. Neither assert objects.
- Threads: `seekCached` runs under the caller's port guard in `Blob::seek` (the `RefMutexGuard` is taken before `isCached()`). It touches only this `Rbl`, and nothing else shares a cached `Rbl` (`Rbl::USED`).
- `getInfo` on the cached blob still answers the engine's `num_segments`, because `rbl_info` is untouched. Good: no visible info change.

## Findings

1. **nit** - interface.cpp:5730-5752 (cached branch of `Blob::getSegment`). The bug turned into an out-of-bounds read because nothing bounds `l` (taken from `rbl_fragment_length`) by `rbl_length`. A one-line guard would keep any future accounting slip from reading past the buffer, for example `fb_assert(l <= blob->rbl_length);` after `l` is picked up, or clamping in release builds. This is optional hardening, not needed for the fix. Upstream may prefer the fix alone.
2. **nit** - interface.cpp:7007-7009, the comment. Firebird comments rarely carry `#NNNN`, and three lines is more than the surrounding code uses. Something like `// sendInlineBlob() packs stream blob by max_segment bytes, num_segments may be greater` is closer to house style. Keep or drop the issue number.
3. **nit, out of scope** - the issue's table also shows the first `getSegment` with a 63-byte buffer returning 22 bytes remote and cached, but 40 embedded or non-cached. That comes from the cached loop stopping at each piece boundary (`!(rbl_flags & SEGMENT)`). A stream blob may legally return short reads, so it isn't a bug. Worth one sentence in the PR so the reviewer doesn't think it was missed.
4. **should-fix (upstream test)** - firebird-qa `tests/functional/blob/test_small_blob_caching.py` already sweeps seek/read on inline stream blobs. It writes each blob in one piece, though (from a file), so `num_segments == chunks` and it can't see this bug. That explains why it stayed green. Add `tests/bugs/gh_9101_test.py`, or extend that test, so the blob is created with a stream BPB through `con._att.create_blob(...)`, written with several uneven `put_segment` calls (13 + 22 + 5 is enough), fetched over the network with `cur.stream_blobs`, then sweeps seek and read to the end. The fork's `seekread.cpp` covers this well (red 5/8, green 8/8, 4651-offset sweep) but upstream won't run a C++ program. Suspicion, not checked: whether `BlobReader` opens the blob without a BPB. The existing test's notes say it does (line 31), which keeps it on the cached path.
5. **nit (test)** - seekread.cpp: `im`, `om` and `ins` are never released or freed. Harmless in a one-shot process, but tidy them if this becomes the published sample.
6. **note, not a finding** - upstream `v5.0-release` has the same `seekCached` (interface.cpp:6954/6961) and the same server packing (server.cpp:6145). The fix is a backport candidate for 5.0.x, and the PR could say "affects 5.0.3+".

## Duplicates / upstream

`gh pr list --search "9101"` returns nothing, and so does `--search "seekCached"`. The only related PR is #8318 (inline blobs, merged). The issue is open with no comments, and `upstream/master` (54936f761c) still has the old code. Not fixed upstream.

## Style

This is the smallest complete change, in the right function. It leaves the server and the wire format alone and keeps `num_segments` intact for `getInfo`. `const auto` matches the neighbouring `seg`. A core developer would write it the same way, maybe with a shorter comment.

VERDICT: merge after fixes
