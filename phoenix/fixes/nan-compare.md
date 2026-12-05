# Floating-point NaN compares inconsistently (#2591)

**Problem.** `CVT2_compare` compares `FLOAT` and `DOUBLE PRECISION` with `==` and `>`, so a NaN is "less than" everything, including another NaN. Sort and index keys order doubles by their bits, which puts NaN above every number. Measured on master `9ee1900666`, NaN rows sent through a parameter ([red](nan-compare/red-2026-12-05.md)):
- MAX and MIN depend on row order. With rows 5, NaN, 7, both return 7, so MIN isn't even the smallest number.
- `where d < 1` counts the NaN row without an index and not with one.
- Two NaNs group as two values.
- NaN prints as `an`: `float_to_text` strips a leading blank that `snprintf` never put before `nan`.

**Fix.** Two commits:
1. `compareFloating()` in `cvt2.cpp`: NaN equals NaN and is greater than any number, which agrees with ORDER BY and the index, and is what PostgreSQL documents. Four call sites.
2. `float_to_text` prints NaN as `NaN`, the way DECFLOAT does.

**Effect to call out in the PR.** `MAX` over a column with a NaN now returns NaN, every time. Before, you got NaN or a number depending on row order. Someone who wants NaN left out has to say so in the WHERE clause. Note that `d = d` is now true for a NaN, so that old trick no longer filters it.

**Proof.** [test.py](nan-compare/test.py): 50 cases, each with and without an index, on both float types. 27 red on master, [green 50/50](nan-compare/green-2026-12-05.md). firebird-qa and CI: see PRS.md.

**Branch.** `fix/nan-compare` (`53b9dd961f`, `d102b72f37`), PR text in [PR.md](nan-compare/PR.md), not posted.
