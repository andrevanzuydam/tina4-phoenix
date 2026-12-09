# Review r1 - dbkey-concatenation (#4852)

Branch `origin/fix/dbkey-concatenation`, net diff against merge base `36fcb9c344` (upstream/master `427c899009` has not touched `evl.cpp` or `Retrieval.cpp` since). Files: `src/jrd/evl.cpp`, `src/jrd/optimizer/Retrieval.cpp`.

## What the change does

- `findDbKey` only descends into a `ConcatenateNode` whose leaves are all `blr_dbkey` `RecordKeyNode`s (`isDbKeyConcatenation`).
- `matchDbKey` drops range comparisons (`>`, `>=`, `<`, `<=`, `BETWEEN`) when the DB_KEY sits inside a concatenation.
- `EVL_bitmap` (`TYPE_DBKEY`) takes part `id` from any value that is a whole number of 8-byte parts and has that part, instead of only accepting exactly 8 bytes.

Correctness rests on the matched boolean still being evaluated after the bitmap lookup (it is: `same-key-two-values` and `join-short-value` give 0 through the lookup on the green run). So the lookup only has to never miss a row the comparison would accept.

Upstream: issue #4852 (CORE-4534, dyemanov) is open, no PR mentions it (`gh pr list --search "4852"`, "dbkey concatenation", "CORE-4534" all empty).

## Findings

### should-fix 1 - `EVL_bitmap` still misses rows for values with trailing pad bytes
`src/jrd/evl.cpp:261`

`length % sizeof(RecordNumber::Packed) == 0` is a restriction the lookup doesn't need, and it leaves a wrong-result case open. A DB_KEY concatenation is text in OCTETS, whose collation is PAD SPACE with pad character `\0` (`src/jrd/IntlManager.cpp:245`, `src/jrd/intl_builtin.cpp:1517`). So `k.rdb$db_key || k2.rdb$db_key = c` where `c` is a `CHAR(20) CHARACTER SET OCTETS` column holding the two keys (padded with four `\0`) is true when every row is checked, but the lookup sees length 20, rejects it and returns no row. The same goes for a value whose last part is shortened by its trailing zero bytes (on little-endian a key for record 1 ends `01 00 00 00`).

Because the comparison is re-checked, the guard only has to make sure this stream's part is there:

```cpp
const USHORT id = node->id;

if (length >= (id + 1) * sizeof(RecordNumber::Packed))
```

This also lets a plain `rdb$db_key = <CHAR(10) OCTETS column>` find its row, which master misses too (`length == 8`). (Theory from the charset definitions, not run: add a `CHAR(20) OCTETS` case to test.py to prove it red before the change of guard and green after.)

### should-fix 2 - the comment says view DB_KEYs are plain concatenations; they haven't been since CORE-1245
`src/jrd/optimizer/Retrieval.cpp:61-62`

"A DBKEY made by concatenating DBKEYs (as a multi-table view's is)". `RecordKeyNode::pass1` (`src/dsql/ExprNodes.cpp:10486-10590`) wraps a multi-table view's DB_KEY as `IIF(cat = '', NULL, cat)` and each part as `IIF(k IS NOT NULL, k, x'00..')`. `findDbKey` doesn't look into `ValueIfNode`, so a view's DB_KEY never reaches this concatenation branch; the only concatenations it ever sees are written by the user. The `view` control in test.py therefore passes by a natural scan on both trees, not by a lookup.

Change the comment to say what the code is for now, e.g. "A user-written concatenation of DB_KEYs splits into 8-byte parts, one per DB_KEY. Anything else in it moves those parts." And say it in the PR text. It also opens the design question a core developer will ask: since nothing internal builds these concatenations any more, should `findDbKey` stop descending into concatenations at all (the smallest fix: plain `RecordKeyNode` only, `id` always 0, `EVL_bitmap` unchanged)? The PR keeps and repairs the feature, which is fine, but the description should offer that alternative so dyemanov can pick.

Worth adding to the PR text as well: master reads out of bounds here. With `length == 8` and `id >= 1` (`k.rdb$db_key || k2.rdb$db_key = <8 bytes>`, lookup on `k2`), `numbers[id]` reads 8 bytes past the value. The new guard closes that, and nobody sees it unless the PR says so.

### should-fix 3 - the test checks rows, the issue is about plans
`phoenix/fixes/dbkey-concatenation/test.py`

The issue's four statements are plan bugs ("PLAN (RDB$DATABASE INDEX ()) -- wrong"), and on master they already return the right rows (red run: `4852-literal-after` and `4852-twice` PASS on master). So the test can't show the issue's own report red-then-green. Add plan assertions (`set planonly` / `cur.plan` or `explain`) for:
- `rdb$db_key || x'FF..' = ...` -> NATURAL after, INDEX () before
- `rdb$db_key || '' = ...` -> NATURAL after (a visible plan change, which the reporter called "does not hurt")
- `rdb$db_key || rdb$db_key = x'00..'` -> still `INDEX ()` after the change. Say in the PR why that's now harmless (the part is taken from the value and the comparison re-checks), since the reporter marked this plan "wrong".
- `k.rdb$db_key || k2.rdb$db_key = ?` keeping its lookup, and a range on it going NATURAL.

Upstream will want this as a firebird-qa test, `tests/bugs/gh_4852_test.py`, with plans and row counts, including the `CHAR(n) OCTETS` case from finding 1.

### nit 1 - nested ternary to recover the compared argument
`src/jrd/optimizer/Retrieval.cpp:2230-2234`

The argument holding the DB_KEY is already known where `dbkeyArg` is chosen (lines 2195-2214). Keep it there instead of rebuilding it with a nested `?:`:

```cpp
ValueExprNode* dbkeyExpr = nullptr;
...
dbkey = findDbKey(dbkeyExpr = cmpNode->arg1, &n);
```

or a plain `ValueExprNode* const dbkeyExpr = ...` set next to each `dbkeyArg = N`. Then the check reads `if (cmpNode && dbkeyExpr != dbkey && cmpNode->blrOp != blr_eql && cmpNode->blrOp != blr_equiv)` (put `cmpNode` first: it's the guard).

### nit 2 - `isDbKeyConcatenation` runs again at every level of the recursion
`src/jrd/optimizer/Retrieval.cpp:1262`

`findDbKey` calls it on each nested `ConcatenateNode`, walking the same subtree again. Harmless for real sizes, but checking once (in `matchDbKey` before `findDbKey`, or only on the outermost call) says the rule in one place.

### nit 3 - spelling
The new comments write "DBKEY"; the surrounding code says "dbkey" in comments and the SQL name is DB_KEY. Use one of those.

## Behaviour change and firebird-qa

- `rdb$db_key || ''` no longer gets a DB_KEY retrieval. `bugs/core_4809_test.py` and `bugs/core_4528_test.py` join on `rdb$db_key||''` and expect HASH plans; dropping the DB_KEY candidate can only push those further towards HASH. PR.md reports the 51 DB_KEY-mentioning QA tests fail the same 1 on master and with the change, so these are covered; the full-suite result is still a placeholder (`QA_RESULT`, `CI_RESULT`) in PR.md.
- Range comparisons over a concatenation lose a lookup that, on master, was a no-op anyway (`EVL_dbkey_bounds` ignores values that aren't 8 bytes), so the only change is the plan text.

## Threads

Nothing shared: `matchDbKey` runs on the compiler scratch, `EVL_bitmap` on the request's impure area. No new state.

## Siblings

`EVL_dbkey_bounds` (`src/jrd/evl.cpp:323`, `:355`) keeps `length == sizeof(RecordNumber::Packed)`. That's correct now that ranges through a concatenation are refused, but it has the same trailing-pad miss as finding 1 for a plain `rdb$db_key > <CHAR(10) OCTETS>` (pre-existing; a bound that's ignored just widens the scan, so no wrong result there).

VERDICT: merge after fixes
