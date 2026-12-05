# Pull request draft - not posted

**Title:** Fix #4852 - Invalid DB_KEY based retrievals when concatenation is involved
**From:** `andrevanzuydam/tina4-phoenix:fix/dbkey-concatenation` (`888b7bcc23`) **into** `FirebirdSQL/firebird:master`

---

Fixes #4852.

A condition that compares a concatenation holding a DB_KEY is turned into a DB_KEY lookup, and the lookup can miss the row, so the query returns nothing where it should return it. For example `rdb$db_key || x'FFFFFFFFFFFFFFFF' = <key> || x'FFFFFFFFFFFFFFFF'`, or `t1.rdb$db_key || t2.rdb$db_key = <t1 key> || <t2 key>` over a join.

Two causes:
- `Retrieval::findDbKey` walks into any concatenation and counts only DB_KEYs, so other parts shift this stream's 8 bytes.
- `EVL_bitmap` only accepts an 8-byte value, so a concatenation of two DB_KEYs never finds its row.

The change:
- `findDbKey` only goes into a concatenation made of DB_KEYs alone.
- Such a concatenation is used for equality and IN only, not ranges.
- `EVL_bitmap` takes this stream's part from a value that's a whole number of DB_KEYs long.

The comparison is still applied after the lookup, as before, so the lookup only needs to find the row, never to prove it matches.

## Testing

17 conditions, each counted as written and wrapped in `IIF` so no lookup can be used ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/dbkey-concatenation)):
- the issue's statements
- literals before and after a DB_KEY
- the same DB_KEY twice
- a join's two DB_KEYs in either order, with `=`, `IN` and a range
- a value too short
- controls: plain DB_KEY lookups, and a join view's own DB_KEY

On master 6 give 0 rows where checking every row gives 1; with the change all 17 agree. Plans: a plain `rdb$db_key = ?` and a join's `t1.rdb$db_key || t2.rdb$db_key = ?` keep their DB_KEY lookup; a concatenation with anything else in it is read naturally.

firebird-qa: the 51 tests that mention DB_KEY fail the same 1 test on master and with this change. Full suite: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
