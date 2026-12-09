# Review r1 - bin-shift-width (fix/bin-shift-width, #5509 / CORE-5230)

Diff reviewed: `git diff $(git merge-base origin/fix/bin-shift-width upstream/master) origin/fix/bin-shift-width`, one commit `3321da62d8`, `src/jrd/SysFunction.cpp` only. Upstream master has not touched `SysFunction.cpp` since the merge base.

## What the change does

`evlBinShift2` now takes the count as `SINT64` (it was narrowed to `int`, so `bin_shl(1, 4294967296)` shifted by 0) plus the value's width (64 or 128). From the width on, SHL gives 0 and SHR clamps the count to `bits - 1`, which gives 0 or -1 by the sign. Below the width the code is the old `target << shift` / `target >> shift`.

## Correctness

- Issue as reported: every line of the issue (`bin_shr(+-120, 63/64/65)`) now gives 0 / -1. Red file shows 12 of 28 checks failing on master, green shows 28/28.
- Language rules: the tree builds with `-std=c++20` (`configure.ac:1031`, `CMakeLists.txt:22`), so a left shift of a negative SINT64 and an overflow into or past the sign bit are defined (modulo 2^N), and `>>` on a negative value is arithmetic. `(target << 63) << 1` is therefore defined and 0. Under C++17 this would be UB, but that is not a supported mode for master.
- INT128: both `Int128` implementations (`src/common/Int128.h:169/176` abseil, `:421/428` ttmath) take an `int` count. The clamp keeps it at most 127, so the call is in range for abseil (where a shift of 128 or more is UB on `__int128`). On master the 128 cases happened to give the right answer on the test machine; the change makes it defined instead of lucky. The count-truncation case (`4294967297` -> 1) was wrong on INT128 too and is fixed.
- NULLs and negative counts: untouched code in `evlBinShift` (NULL returns, `shift < 0` raises `isc_sysf_argmustbe_nonneg`) still runs before `evlBinShift2`. `MOV_get_int64` on value2 already rejected non-exact/scaled types in `makeBinShift`.
- Result type: `makeBinShift` makes BIGINT or INT128, matching the `bits` passed (64 for every non-INT128 input, including SMALLINT/INTEGER, because the value goes through `MOV_get_int64`). Correct.
- Threads: pure function on per-request impure storage; nothing shared.
- No lifetimes, attachments or contexts involved.

## Siblings

- `funBinShlRot` / `funBinShrRot` (same function) use `shift % sizeof(SINT64)` = modulo 8, and `sizeof(SINT64) - rotshift` instead of the bit width, so they are wrong for any width. They are registered in the SysFunction table (`SysFunction.cpp:7008-7009`) but have no parser token (`parse.y:9671-9672` lists only BIN_SHL/BIN_SHR), so DSQL can't reach them; only hand-written BLR (`blr_sys_function` by name, `ExprNodes.cpp:12484`) can. Leaving them alone is right for a #5509 fix; the PR draft says so. With `shift` now `SINT64`, `shift % sizeof(SINT64)` becomes an unsigned 64-bit modulo; since `shift >= 0` the value is unchanged.

## Behaviour change / firebird-qa

- Changes results only for counts >= 64 (BIGINT) or >= 128 (INT128), or counts >= 2^31. Not documented anywhere (`doc/sql.extensions/README.builtin_functions.txt` just says "first << second").
- firebird-qa pins nothing in that range: `bugs/core_4569_test.py` (shift 32 on BIGINT), `functional/intfunc/binary/test_shl_01.py`/`test_shr_01.py` (shift 1), `functional/datatypes/test_int128_binary_operations.py` (127), `functional/sqlancer/doi_10_1145_3428279_example_15_test.py` (63/127). All below the width, all unchanged.

## Findings

1. **nit** - `src/jrd/SysFunction.cpp` (funBinShl case): `(target << (bits - 1)) << 1` is a trick to produce zero that a reader has to work out, and it relies on C++20 shift semantics. Plainer:
   ```cpp
   case funBinShl:
       if (shift < bits)
           acc = target << (int) shift;
       else
           acc = 0;
       break;
   ```
   Both `Int128` classes have `operator=(SINT64)` (`Int128.h:87`, `:390`), so `acc = 0` compiles for both instantiations. (A `?:` with `0` would not, since `Int128` has no constructor from int - which is probably why the author wrote the double shift.)
2. **nit** - comment in `evlBinShift2` cites `CORE-5230`; the commit and PR use `#5509`. Upstream comments for migrated tickets normally use the GitHub number (`#5509`); pick one, preferably `#5509`.
3. **nit** - `const int rotshift = shift % sizeof(SINT64);` now narrows a `SINT64 % size_t` to `int` silently; harmless (result < 8) but some compilers will warn with `-Wconversion`. Leave it or `(int)` it; not worth more.
4. **nit (upstream ask)** - a firebird-qa test (`tests/bugs/gh_5509_test.py`) with the issue's lines plus the INT128 and >2^32 cases would pin this. Upstream QA usually writes its own after the merge, so it need not block the PR; offering the cases from `test.py` in the PR body is enough.

## Test

`phoenix/fixes/bin-shift-width/test.py` uses the tree's isql, covers the issue's lines, both signs, SMALLINT input, counts past 32 bits on both types, columns rather than literals (so no constant folding hides anything), unchanged small shifts, NULL and the negative-count error. Red on master (12 fail), green with the change. It tests the fix.

## Upstream

No upstream PR found for `5509`, `CORE-5230`, `evlBinShift` or `BIN_SHR` (all states). Issue #5509 is open with no comments; the reporter's suggestion ("maximized at 64") is what the change does. Not fixed on master.

VERDICT: merge as is
