# Pull request draft - not posted

**Title:** Fix #3646 - Heterogenous blob vs non-blob comparisons do not work correctly
**From:** `andrevanzuydam/tina4-phoenix:fix/blob-compare-priority` (`dd927bfef9`) **into** `FirebirdSQL/firebird:master`

---

Fixes #3646.

Compared with a number, date, time or boolean, a blob converts the other value to text and compares strings. A VARCHAR with the same text converts the other way, as the data type priority says:

| | VARCHAR | BLOB |
|---|---|---|
| `'01' = 1` | true | false |
| `'01.01.0001' = date '01-JAN-0001'` | true | false |
| `'10' < 9` | false | true |
| `'true' = true` | true | conversion error |

With this change the blob is converted to the other value's type with `MOV_move`, the same conversion `CAST(blob AS INTEGER)` already uses, and then compared like with like. A blob now compares the same as a VARCHAR holding the same text. The new `compareBlobAsValue()` in `cvt2.cpp` is called from the `dtype_blob` case of `CVT2_compare`, and from the `dtype_boolean` case, because boolean outranks blob in the priority table. Comparisons of a blob with a string or another blob are unchanged.

A behaviour change to note: `cast('abc' as blob sub_type text) = 1` now raises "conversion error from string", as the same VARCHAR comparison always has.

## Testing

17 cases, each run once as `VARCHAR` and once as `BLOB SUB_TYPE TEXT`; the two must agree, and match the expected answer ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/blob-compare-priority)). They cover:
- numbers, scaled and bigint values, doubles, dates, times, timestamps and booleans
- both argument orders, a stored blob column, and text that isn't a number
- controls: against strings, against another blob, and NULL

On master 11 fail; with the change all 17 pass.

firebird-qa: the 524 tests that mention blobs: QA_SUBSET. Full suite: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
