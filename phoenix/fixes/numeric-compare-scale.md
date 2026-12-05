# Why comparing two numbers of different scales overflows

Issues: #567 (closes)
Build tested: upstream master `5d98ffcee2` / `9ee1900666`, macOS arm64
Status: **fix green** - `d0138b91cb` on `fix/numeric-compare-scale` (base `9ee1900666`): 15/15 ([red](numeric-compare-scale/red-2026-12-05.md), [green](numeric-compare-scale/green-2026-12-05.md)); unit tests pass, firebird-qa matches master ([comparison](numeric-compare-scale/qa-2026-12-05.md)), PR drafted; fork CI 22/23 with macOS x64 running. Fix first, the PR is the proposal; held with the others until Andre can focus.
Triage: `triage/567`

## The issue

A `NUMERIC(16,5)` domain with `CHECK (VALUE BETWEEN -99999999999999.99 AND +99999999999999.99)` rejects every insert, even `1.00`, with "numeric value is out of range". It isn't the domain: any comparison of two exact numbers whose scales differ fails once the one with fewer decimals is big enough. `cast(1 as numeric(16,5)) < 99999999999999.99` fails; `< 92233720368547.75` works.

`CVT2_compare` (`src/jrd/cvt2.cpp`) rescales both sides to the smaller scale with `CVT_get_int64`. `99999999999999.99` at scale -5 is `9999999999999999000`, past the int64 maximum, and `ERR_post` raises - although a comparison has no result to store.

## Why it's worth fixing

- A legal CHECK makes a domain unusable, and nothing says so until the first insert.
- The same comparison turns up in WHERE clauses, joins between columns of different scales, and index lookups.

## What we did

When the scales differ, compare in 128 bits - the same code as the `dtype_int128` case two screens further down. Any int64 rescaled by up to 18 digits fits. Same scales keep the 64-bit path.

## Tests

`numeric-compare-scale/test.py`, embedded engine: #567's insert; the comparison both ways round, both signs, with constants, columns and an indexed column; and controls that must not change - same-scale comparisons, and subtraction and storing a too-big value, which still overflow because there the result really doesn't fit.
