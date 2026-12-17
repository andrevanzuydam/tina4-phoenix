# Android x86 crash on the 1497 fix (2026-12-17)

- **Seen:** fork CI build-android-x86-final fails from fd97a6f637 on; isql exits 139 at `create database 'security6.fdb'`. Master, fix/gh-4852 and 15281c8eca pass.
- **Captured** on ci/gh-1497-android-crash (run 50054796261): SIGSEGV, fault addr 0x41, in `DefaultComparator<double>::greaterThan` <- `SortedArray<double, InlineStorage<double,16>>::find/add` <- `Optimizer::estimateSelectivity`, while compiling the CharSetVers scan request. Tombstone in android-x86-tombstone-2026-12-17.txt.
- **Measured:** our code isn't on that path. What changed is that `checkDefaultValue` declared `HalfStaticArray<double, 16>`, the same `Array<double, InlineStorage<double,16>>` base the optimizer's array uses.
- **Theory, not proven:** the two translation units' copies of the shared template members don't agree on 32-bit x86, and the linker kept ours. We couldn't build for i686 Android here to confirm.
- **Change (adb45ac4c9):** the buffer is now `HalfStaticArray<UCHAR, BUFFER_SMALL>` aligned with `FB_ALIGN(..., FB_DOUBLE_ALIGN)`, the pattern in idx.cpp and StmtNodes.cpp. test.py 83/83 (green-2026-12-17-adb45ac4c9.txt).
- **Squash:** fix/gh-1497-pr2 = 87e6721236 (fix/gh-1497-pr is superseded). CI run 50073725466.
- **After the change (measured):** Android x86 final passes on both runs of the new code, 50073725466 (squash 87e6721236, all jobs green) and 50073725288 (adb45ac4c9; only build-macos-arm64 was cancelled). Before it, five runs failed from fd97a6f637 on.
- **Review g7 (2026-12-18): merge.** The buffer is right for every target type; the ODR theory is weak (same header, same flags, and blb.cpp already uses `HalfStaticArray<double, 64>`). So the cause stays a theory: the upstream squash message doesn't mention it, and the change is described as following the upstream aligned-buffer pattern. The fork commit adb45ac4c9 states the theory as cause; it stays (no force-push) and this note corrects it.
