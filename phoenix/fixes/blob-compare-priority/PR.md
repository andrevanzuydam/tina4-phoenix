# Pull request draft - not posted

**Title:** Fix #3646 - Heterogenous blob vs non-blob comparisons do not work correctly
**From:** `andrevanzuydam/tina4-phoenix:fix/blob-compare-priority` (`f26a8732f6`) **into** `FirebirdSQL/firebird:master`

---

Fixes #3646.

Compared with a number, date or time, a blob converts the other value to text and compares strings. A VARCHAR with the same text converts the other way, as the data type priority says:

| | VARCHAR | BLOB |
|---|---|---|
| `'01' = 1` | true | false |
| `'01.01.0001' = date '01-JAN-0001'` | true | false |
| `'10' < 9` | false | true |

With this change the blob is converted to the other value's type with `MOV_move`, the same conversion `CAST(blob AS INTEGER)` already uses, and then compared like with like. A blob now compares the same as a VARCHAR holding the same text. The new `compareBlobAsValue()` in `cvt2.cpp` is called from the `dtype_blob` case of `CVT2_compare`. Comparisons of a blob with a string or another blob are unchanged. So is a blob against a boolean, which stays a conversion error: firebird-qa `core_5167` (CORE-5167) expects exactly that. Making it convert too would be one more call from the `dtype_boolean` case, if you'd like it.

A behaviour change to note: `cast('abc' as blob sub_type text) = 1` now raises "conversion error from string", as the same VARCHAR comparison always has.

## Testing

17 cases, each run once as `VARCHAR` and once as `BLOB SUB_TYPE TEXT`; the two must agree, and match the expected answer ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/blob-compare-priority)). They cover:
- numbers, scaled and bigint values, doubles, dates, times and timestamps, and a boolean that must stay an error
- both argument orders, a stored blob column, and text that isn't a number
- controls: against strings, against another blob, and NULL

On master 10 fail; with the change all 17 pass.

firebird-qa: of the 524 tests that mention blobs, none fail beyond master's list. Full suite: the same failures as master, nothing new. One test, `dtt_recursive_calls`, failed once because another test wrote to firebird.log while it was watching; it passes 3 of 3 on its own. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
