# A blob compares with a number or date as text (#3646)

**Problem.** Reported by dyemanov: compared with a number, date, time or boolean, a blob turns the other value into text and compares strings. A VARCHAR goes the other way, converting the string to the other type, so the two disagree:
- `cast('01' as varchar(3)) = 1` is true, `cast('01' as blob sub_type text) = 1` false
- the same for `'01.01.0001'` against `date '01-JAN-0001'`, for `'10' > 9`, scaled numbers, doubles, times and timestamps
- a blob against a boolean fails outright with a conversion error

Measured on master `9ee1900666`: 11 of 17 cases ([red](blob-compare-priority/red-2026-12-05.md)).

**Fix.** `compareBlobAsValue()` in `cvt2.cpp` converts the blob to the other value's type with `MOV_move`, the same conversion `CAST(blob AS INTEGER)` already uses, and compares like with like. It's called from the `dtype_blob` case, and from the `dtype_boolean` case, because boolean outranks blob in `CVT2_compare_priority`. Blob against string and blob against blob are unchanged.

**Found on the way.** The boolean case first went through `-CVT2_compare(arg2, arg1)`, which the priority swap at the top sends straight back: endless recursion, an engine crash in the test. Calling the helper directly avoids the swap.

**Proof.** [test.py](blob-compare-priority/test.py): 17 cases, each run as VARCHAR and as BLOB, which must agree with each other and with the expected answer. 11 red on master, [green 17/17](blob-compare-priority/green-2026-12-05.md). firebird-qa: the 524 tests that mention blobs, then the full suite (see PRS.md).

**Branch.** `fix/blob-compare-priority` (`dd927bfef9`), PR text in [PR.md](blob-compare-priority/PR.md), not posted.
