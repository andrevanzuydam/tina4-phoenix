# Pull request draft - not posted

**Title:** Fix #567 - Precision and scale are not checked in domain definition
**From:** `andrevanzuydam/tina4-phoenix:fix/numeric-compare-scale` (`d0138b91cb`) **into** `FirebirdSQL/firebird:master`

---

Fixes #567.

The domain in #567 fails because of the comparison, not the domain: comparing two exact numerics of different scales rescales both to the smaller scale in 64 bits, and a large value with few decimal places overflows. `cast(1 as numeric(16,5)) < 99999999999999.99` fails with "numeric value is out of range" on its own. When the scales differ, this compares in 128 bits, as the `dtype_int128` case of `CVT2_compare` already does.

## Problem

`CVT2_compare` rescales both sides with `CVT_get_int64` to the smaller (more negative) scale. `99999999999999.99` at scale -5 is `9999999999999999000`, past the int64 range, so `ERR_post` raises - although a comparison has no result to store. #567's domain, `NUMERIC(16,5)` with `CHECK (VALUE BETWEEN -99999999999999.99 AND +99999999999999.99)`, rejects every insert because of it, even `1.00`. The same happens in WHERE clauses and joins between columns of different scales.

## Fix

In the `dtype_long`/`dtype_int64` case of `CVT2_compare`, when the scales differ, get both values with `CVT_get_int128` and compare those. Any int64 rescaled by the scale difference fits in 128 bits. Equal scales keep the 64-bit path. Subtraction and assignment are unchanged: there the result really doesn't fit, so they still overflow.

## Testing

15 statements on the embedded engine ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/numeric-compare-scale)): #567's insert; the comparison both ways round and both signs, with constants, columns, and an indexed column; and controls that must not change - equal scales, and subtraction and storing a too-big value, which still raise. On master 11 fail; with the change all 15 pass.

firebird-qa, full suite on macOS arm64: master and this branch fail the same tests by name, apart from `core_4880`, a timing test that fails either way with run order. Unit tests pass. The fork's CI builds Linux, Windows, macOS and Android green: [https://github.com/andrevanzuydam/tina4-phoenix/actions/runs/47482806417](https://github.com/andrevanzuydam/tina4-phoenix/actions/runs/47482806417).

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
