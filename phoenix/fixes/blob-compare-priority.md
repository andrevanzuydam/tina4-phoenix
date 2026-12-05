# A blob compares with a number or date as text (#3646)

**Problem.** Reported by dyemanov: compared with a number, date, time or boolean, a blob turns the other value into text and compares strings. A VARCHAR goes the other way, converting the string to the other type, so the two disagree:
- `cast('01' as varchar(3)) = 1` is true, `cast('01' as blob sub_type text) = 1` false
- the same for `'01.01.0001'` against `date '01-JAN-0001'`, for `'10' > 9`, scaled numbers, doubles, times and timestamps

Measured on master `9ee1900666`: 10 of 17 cases ([red](blob-compare-priority/red-2026-12-05.md)).

**Fix.** `compareBlobAsValue()` in `cvt2.cpp` converts the blob to the other value's type with `MOV_move`, the same conversion `CAST(blob AS INTEGER)` already uses, and compares like with like. It's called from the `dtype_blob` case. Blob against string, blob against blob and blob against boolean are unchanged. The last of those is deliberate: firebird-qa `core_5167` (CORE-5167) expects `cast('true' as blob) > false` to raise a conversion error.

**Found on the way.**
- The 524 firebird-qa tests that mention blobs showed the first version changing blob-vs-boolean, which `core_5167` pins as an error; that part was taken back out (`f26a8732f6`).
- Before that, the boolean case went through `-CVT2_compare(arg2, arg1)`, which the priority swap at the top sends straight back: endless recursion, an engine crash in the test. Calling the helper directly avoids the swap.

**Proof.** [test.py](blob-compare-priority/test.py): 17 cases, each run as VARCHAR and as BLOB, which must agree with each other and with the expected answer. 10 red on master, [green 17/17](blob-compare-priority/green-2026-12-05.md). firebird-qa: the 524 tests that mention blobs, then the full suite (see PRS.md).

**Branch.** `fix/blob-compare-priority` (`dd927bfef9`, `f26a8732f6`), PR text in [PR.md](blob-compare-priority/PR.md), not posted.
