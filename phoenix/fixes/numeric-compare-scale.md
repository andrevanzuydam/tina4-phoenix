# Why comparing two numbers of different scales overflows

Issues: #567 (closes)
Build tested: upstream master `5d98ffcee2` / `9ee1900666`, macOS arm64
Status: **stopped at the release gate, 2026-12-09** - the comparison half is proven; the hash-join half changes plans of working three-way joins (review r6, both reviewers). Choices in [GATE-2026-12-09.md](numeric-compare-scale/GATE-2026-12-09.md). Branches `fix/numeric-compare-scale` (`d88e95a53c`) and `fix/numeric-compare-scale-pr` (`ed7b61dd59`, one commit). Earlier: `d0138b91cb` 15/15 on 12-05.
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
