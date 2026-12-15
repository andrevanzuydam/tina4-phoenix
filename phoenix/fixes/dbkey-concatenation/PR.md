# Pull request - posted as https://github.com/FirebirdSQL/firebird/pull/9456 (2026-12-15)

**Title:** Fix #4852 - Invalid DB_KEY based retrievals when concatenation is involved
**From:** `andrevanzuydam/tina4-phoenix:fix/gh-4852` (`8503ea9570` + `c51a9d4cca` comment only, on `b84db08316`) **into** `FirebirdSQL/firebird:master`

---

Fixes #4852.

A condition on a concatenation that holds RDB$DB_KEY is looked up by DB_KEY, and the lookup misses the row it should find. With this change the optimizer doesn't look into a concatenation any more, so those conditions are checked row by row and find their rows.

```sql
select count(*) from t
 where rdb$db_key || x'FFFFFFFFFFFFFFFF' = (select rdb$db_key from t where id = 1) || x'FFFFFFFFFFFFFFFF';
-- master 0, fixed 1
```

## Fix

`Retrieval::findDbKey` walked into any concatenation and took the DB_KEY it found there as the lookup key. A literal in front shifts this stream's 8 bytes, and two DB_KEYs make a 16-byte value `EVL_bitmap` never matches. Each lookup came back with no row, even though the condition itself is true.

The only concatenation of DB_KEYs the engine builds is a multi-table view's, and since CORE-1245 `RecordKeyNode::pass1` wraps it in IIF. So `findDbKey` never sees it as a plain concatenation, and a lookup by a view's DB_KEY already plans NATURAL on master and on 5.0.4. Every concatenation that reached this code was written by a user, which is your point on the issue. So the change removes that branch and nothing else.

## Changes you'll see

- The issue's statements: `rdb$db_key || '' = ...`, `rdb$db_key || x'FF..' = ...` and `rdb$db_key || rdb$db_key = ...` now plan NATURAL. A plain `rdb$db_key = ...` keeps `INDEX ()`.
- `t1.rdb$db_key || t2.rdb$db_key = ...` over a join plans a HASH join instead of two DB_KEY lookups, and finds its row.
- A range on a concatenation of two DB_KEYs, `a.rdb$db_key || b.rdb$db_key > x'00'`, stops a debug build of master on `Assertion (n == 0) failure` in Retrieval.cpp. With this change it isn't a lookup and returns its row.
- `position` in `findDbKey` is now always 0. I've left the signature alone so the patch stays small, and can tidy it in a follow-up if you'd like.

An alternative is to keep these lookups and repair them: only DB_KEY-only concatenations, equality only, and `EVL_bitmap` taking this stream's 8 bytes. That's on [fix/gh-4852-repair](https://github.com/andrevanzuydam/tina4-phoenix/compare/b84db08316...fix/gh-4852-repair). It's bigger, it still plans `rdb$db_key || rdb$db_key = ?` with `INDEX ()`, and it touches `EVL_bitmap`, so I've proposed the removal.

## Testing

- 25 checks ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/blob/phoenix/phoenix/fixes/dbkey-concatenation/test.py)). Each condition is counted as written and wrapped in `IIF`, so no lookup can be used, plus six plans. On master 10 fail, with the change all 25 pass.
- firebird-qa: new test on [andrevanzuydam/firebird-qa:fix/gh-4852-test](https://github.com/andrevanzuydam/firebird-qa/blob/fix/gh-4852-test/tests/bugs/gh_4852_test.py), with the issue's plans and the row counts. It fails on master and passes with the change. The 52 firebird-qa tests that mention DB_KEY and the full suite fail nothing on the change that passes on master: the full suite has 123 failures on each. Three tests failed once on the change, two with a temporary-file fopen error and one timing test, and passed three runs out of three on both builds.
- Debug build: a Linux debug build of the change runs the qa script and the range query with no assertion; master's asserts on the range query as above.
- Fork CI: [run 49493192388](https://github.com/andrevanzuydam/tina4-phoenix/actions/runs/49493192388) on `c51a9d4cca`, all 23 builds green.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
