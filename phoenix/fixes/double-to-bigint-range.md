# DOUBLE -> BIGINT at 2^63 flips sign on x86 (#8959)

**Upstream check (2026-12-06).** No upstream PR mentions #8959; no comments. `upstream/master` is `36fcb9c344`; this branch is cut from it.

**Problem.** The report (x86): `cast(9.223372036854775e18 as bigint)` gives -9223372036854775808. Measured here (arm64): 9223372036854775807; `cast(power(2e0, 63) as bigint)` and inserting `power(2e0, 63)` into a BIGINT column the same. Neither is right - 2^63 doesn't fit in a BIGINT.

**Cause (read in source).** `CVT_get_int64` refuses a double when `(double) QUAD_MAX_real < d`; `(double) 9223372036854775807.` rounds to 2^63, so `d == 2^63` passes and is cast to SINT64 - undefined behaviour: INT64_MIN on x86, saturated on ARM. The literal lands on 2^63 because of the string-to-double rounding madorin traced in #8647.

**Fix.** Refuse `d >= 2^63` (written as `-(double) QUAD_MIN_real`, exact); -2^63 still fits.

**Proof.** [test.py](double-to-bigint-range/test.py):
- `power(2e0, 63)`, the report's literal, an INSERT into a BIGINT column: out of range
- unchanged: -2^63 fits, 2^62, 9.3e18 refused, the string cast
- [red 4/7](double-to-bigint-range/red-2026-12-06.md) on master `9ee1900666` (arm64), [green 7/7](double-to-bigint-range/green-2026-12-06.md)
- firebird-qa: the 92 numeric cast tests (89 run) fail the same 5 as master

The report's literal now gives "out of range" rather than 9223372036854774784; that remaining inaccuracy is #8647's.

**Branch.** `fix/double-to-bigint-range` (`152ba040fc`), PR text in [PR.md](double-to-bigint-range/PR.md), not posted.
