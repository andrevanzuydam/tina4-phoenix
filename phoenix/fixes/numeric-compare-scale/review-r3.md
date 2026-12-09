# Review r3 - `fix/numeric-compare-scale` `ed93f7cc5a` (issue 567)

Two fresh reviewers (r3a, r3b), same inputs as r2: the issue, the net diff, `test.py`, the firebird-qa test, and both engines (master `cfe5b4e429`, fix `ed93f7cc5a`). The diff they saw is r2 answered: a 64-bit compare that lets the sign decide past the range, and a hash-join key widened only where the type range can overflow.

**Verdicts:** r3a merge after fixes, r3b merge after fixes. Both measured: no statement that works on master changes result, plan line, described type or error; the boundaries of the 64-bit rescale (`MAX/10`, `MIN/10`, both signs, both orders) are right; no speed difference on 3M-row scans or a 1M x 1M hash join (r3a).

## Findings and answers

| # | Finding | From | Answer |
|---|---|---|---|
| S1 | The `dtype_int128` branch of `CVT2_compare` has the same root cause. The reporter's own script with the domain as NUMERIC(38,5) still fails, and so does BIGINT against a NUMERIC(18,18) product (INT128 scale -36). It belongs in this fix. | r3a, r3b | **Fixed**, test first: 5 cases red on `ed93f7cc5a` ([red](red-2026-12-09-r3-ed93f7cc5a.txt)), green now. The 64-bit helper became `cmp_rescaled<V>`, used for `SINT64` and `Int128` - every operator it needs (`>`, `==`, unary `-`, `*=`, `/`) exists in both the ttmath and the Abseil `Int128`. This Mac builds ttmath. |
| S2 | The explain output changes for hash joins that work on master, where the type range can overflow: SMALLINT = NUMERIC(4,2) 2 to 4 bytes, BIGINT = NUMERIC(18,2) and NUMERIC(18,2) = NUMERIC(18,5) 8 to 16, semi joins the same. Plans, rows and types don't change. A descriptor has no precision, so NUMERIC(15,2) = NUMERIC(15,4) widens too. | r3a, r3b (nit) | **PR text** names it, with the cost measured in r2 (+19% on a 2M x 1,000 hash join). Correctness needs it: the narrower key can't hold the rescaled value. |
| S3 | Tests: the exact 64-bit edges, INTEGER = NUMERIC(9,9) and NUMERIC(18,0) = NUMERIC(18,18) hash joins, INT128 as real cases. | r3a, r3b | **Added** (`edge-*`, `integer-vs-9-9-hash`, `18-0-vs-18-18-hash`, `int128-*`): 54 cases. The qa test gained a negative case and the NUMERIC(38,5) domain. |
| N1 | One-step widening isn't explained; switch has no `default`. | r3a, r3b | **Fixed**: comment says why one step is enough; `default: fb_assert(false);`. |
| N2 | After the early return the `MIN(scale)` is dead. | r3a, r3b | **Fixed**: values are fetched at their own scale, compared directly when the scales match. |
| N3 | `get_exact_range` has no comment, `min`/`max` out-params beside the macros, a 104-column line, four declarations on one line, helper name says int64 but takes INTEGER. | r3a, r3b | **Fixed**: one-line comments in C++ style on all three helpers, `lowest`/`highest`, lines under 100, one declaration pair per line, `cmp_rescaled`. |
| N4 | `test.py` doesn't parse on Python before 3.12 (nested f-string). | r3b | **Fixed**. |
| N5 | Squash the branch to one commit before the PR. | r3b | At PR time, on a fresh branch (never a force-push). |
| N6 | PR title reads as a DDL check. | r3a | **PR text**: first paragraph says the CHECK was valid and the comparison was wrong. |

## Left out, named in the PR

- **INT128 hash-join key** (`numeric(38,0) = numeric(18,2)`): no wider exact type to widen to; fails the same on both engines (`test.py` NOT_COVERED).
- **IN list common type**: `InListBoolNode::dsqlPass` casts the items to one common type at prepare time, so `v in (2, 99999999999999, 0.00001)` overflows on both engines while the OR form now works (r3a). Type derivation, not comparison - a separate issue, like `coalesce`/`case`/`union`/`maxvalue` from r2.
