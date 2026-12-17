# Review g7 - 2026-12-18 - adb45ac4c9 (aligned byte buffer)

**Verdict: merge.**

1. Size and alignment: no defect. dsc_length is the full storage size for every dtype MOV_move can write here; `+ FB_DOUBLE_ALIGN` covers the align slack; blob/quad return early and arrays are skipped; Int128 and Decimal128 need no more than double alignment. Same pattern as idx.cpp:1976 and StmtNodes.cpp:5128.
2. Compiles as written: FB_ALIGN returns UCHAR*; BUFFER_SMALL (256) is in scope.
3. Lifetime: buffer outlives MOV_move.
4. Rest of checkDefaultValue unaffected.
5. Android theory weak (medium, text only): same header and flags, COMDAT folding can't change behaviour, blb.cpp:2012 already has HalfStaticArray<double, 64>. No HalfStaticArray<double> or InlineStorage<double> remains in the diff. Fix: don't claim the cause upstream. Done - the squash message and PR don't mention it; android-x86-crash.md labels it a theory. Measured instead: Android x86 passed on both runs of the new code after five failures on the old.
