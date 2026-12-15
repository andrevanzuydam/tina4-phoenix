# Review r2 - fix/gh-4852 (8503ea9570) on b84db08316

Read as a Firebird core developer would. Source read only, nothing built.

## What the change is

`Retrieval::findDbKey` (src/jrd/optimizer/Retrieval.cpp) no longer walks into a `ConcatenateNode`. Only a bare
`RecordKeyNode` with `blr_dbkey` of the stream being retrieved is taken as a DB_KEY. Every concatenation
(`rdb$db_key || <anything>`, `a.rdb$db_key || b.rdb$db_key`) now falls through to `return nullptr`, so
`matchDbKey` builds no DB_KEY inversion or range for it and the condition is checked row by row.
13 lines go, a 3-line comment comes in.

## Paths checked

- **Who builds a ConcatenateNode at all.** `grep ConcatenateNode(` / `blr_concatenate`: the parser (`parse.y:8819`,
  user `||`), `ConcatenateNode::parse` (any BLR carrying `blr_concatenate`), `ConcatenateNode::copy`
  (ExprNodes.cpp:4142, copies what already exists), `ConcatenateNode::dsqlPass` (ExprNodes.cpp:4317, same) and
  `RecordKeyNode::catenateNodes` (ExprNodes.cpp:10710). Only the last one is engine-made.
- **catenateNodes, the view DB_KEY.** `RecordKeyNode::pass1` (ExprNodes.cpp:10489-10603). `expandViewNodes`
  (ExprNodes.cpp:160) flattens nested views to base streams, so the stack holds only base-table RecordKeyNodes.
  With `blr_dbkey` and more than one stream, each leaf is wrapped in `IIF(key IS NOT NULL, key, x'00..00')`
  (10513-10552) before concatenating, and the whole concatenation is wrapped again in
  `IIF(cat = '', NULL, cat)` (10559-10591). So findDbKey sees a `ValueIfNode`, not a `ConcatenateNode`, and the
  leaves of the inner concatenation are `ValueIfNode`s too: master's recursion could never reach a
  RecordKeyNode through it. With one stream it returns the bare RecordKeyNode (still matched). The only plain
  concatenation catenateNodes makes is for `blr_record_version` (RDB$RECORD_VERSION of a multi-table view),
  which findDbKey rejects on `blrOp != blr_dbkey` before and after. This matches the measured fact that master
  and 5.0.4 plan a two-table view's DB_KEY lookup NATURAL.
- **DSQL.** `RecordKeyNode::dsqlPass`/`genBlr` (ExprNodes.cpp:10228, 10361) emit `blr_dbkey <view context>`, never
  a concatenation; expansion happens only in pass1 on the server.
- **WHERE CURRENT OF / positioned DML.** `dsqlPassCursorReference` (StmtNodes.cpp:12975-13010) builds
  `RDB$DB_KEY = <param>` on the target relation. For a multi-table view (updatable through triggers) that DB_KEY
  goes through pass1 and arrives IIF-wrapped, so it was a NATURAL scan on master too. Unchanged.
- **MERGE.** StmtNodes.cpp:8350 and 8566 use `blr_dbkey` of one context only (target key, `IS NULL` test). No
  concatenation.
- **gbak.** backup.epp:5255/5276 uses `blr_dbkey` ranges with `MAKE_DBKEY` on a single table. No concatenation,
  still matched (plain RecordKeyNode, range).
- **gpre.** cme.cpp:1484 emits `blr_dbkey <ctx>`; `nod_concatenate` (cme.cpp:125) only for user `||`.
- **Replication / utilities.** No DB_KEY concatenation anywhere under src/jrd/replication, src/burp,
  src/utilities.
- **Stored BLR (triggers, procedures, views).** View expansion of DB_KEY is done at compile (pass1), not stored,
  so stored BLR can only carry a concatenation the user wrote.
- **Results vs plans.** `Optimizer::compileRelation` (Optimizer.cpp:3245-3270) composes every conjunct that
  touches the stream into the filter when an inversion exists, CONJUNCT_MATCHED included. A matched DB_KEY
  condition is therefore re-checked per row, so master's bad lookups could only *lose* rows, never add them.
  The red run agrees: every master failure is "as written 0, every row checked 1". With the fix nothing is
  looked up through a concatenation, so the filter alone decides: results can only change where master missed
  rows. Plain DB_KEY lookups (`=`, `IN`, ranges, single-table view) take the unchanged first branch.
- **`position`.** After the change a non-null return only comes from the `recStream == stream` branch, which
  doesn't touch `*position`. In `matchDbKey` (Retrieval.cpp:2164-2190) `n` is reset to 0 before each probe of
  `arg2`/`arg3`; on the IN-list path `n` may become 1 but then `dbkey` is null and we return. So `n == 0`
  whenever it is used: `InversionNode(value, n)` always gets id 0, `fb_assert(n == 0)` at the range path is
  now always true, and `EVL_bitmap` (evl.cpp:260) always reads `numbers[0]`.
- **firebird-qa.** Searched tests/ for `rdb$db_key` with `||`: three hits.
  `bugs/core_4528_test.py` and `bugs/core_4809_test.py` join derived tables on `rdb$db_key||''` and expect
  `HASH (...)` on all versions. Master already chooses HASH over the DB_KEY nested-loop there; the fix only
  removes the DB_KEY candidate, so HASH stays. `functional/lateral/test_lateral_derived_eval.py:732/780` has
  `t.k >= r.rdb$db_key || cast(...)`: the DB_KEY matched for the inner stream is the bare `t.k` side, unchanged;
  the concatenated side belongs to the outer stream, where master's match was already dropped as not
  computable (the inner stream isn't active yet). No expected plan in firebird-qa should move.

## Findings

1. **should-fix - Retrieval.cpp:1229-1231, stale header.** "Search a dbkey (possibly a concatenated one) for a
   dbkey for specified stream" now describes the removed code. Say what it does: returns the expression if it
   is this stream's DB_KEY, counts other streams' DB_KEYs in `position`.

2. **should-fix - Retrieval.cpp:1246-1248, orphan comment.** The new comment sits above a bare
   `return nullptr;` and explains code that no longer exists. A core developer reading the file cold will find
   it odd; move the reasoning into the function header (one or two lines) and drop the inline block. The
   wording "can't be told apart from it" is also loose: the actual problem is that this stream's 8 bytes sit at
   an unknown offset (a literal shifts them) and a range over the whole string says nothing about the part.
   Suggested header:
   ```
   //
   // Return the dbkey if it's the dbkey of the specified stream. A concatenation isn't looked into:
   // its value can't be split back into this stream's dbkey reliably, and a multi-table view's
   // dbkey arrives wrapped in IIF, not as a plain concatenation.
   //
   ```

3. **nit - Retrieval.cpp:1233 / Optimizer.h:801 / Retrieval.cpp:2164-2190, 2294, 2304, 2311, evl.cpp:260,
   `position` is dead.** It is always 0 where used (see Paths checked). Options: (a) leave the signature as is
   so the patch stays a clean backport to 5.0/4.0 and do the cleanup (drop `position`, inline findDbKey into
   matchDbKey, drop `InversionNode::id` and the `numbers[id]` indexing, drop `fb_assert(n == 0)`) as a second
   commit on master only; (b) do it all here. I'd ask for (a). Leaving it dead silently invites someone to
   "fix" EVL_bitmap again.

4. **nit - commit message.** "found the wrong rows or none" overstates it: the matched condition is re-checked
   per row (Optimizer.cpp:3262), so master only ever lost rows; measured red agrees (all failures are 0 vs 1).
   Say "missed matching rows" and mention the debug-build assert below as a second reason. The "Fix #4852 - "
   subject follows Firebird's convention; the body's line about views is accurate per pass1.

5. **nit - worth stating in the PR, not a code change.** Master had a second defect the fix removes: for
   `a.rdb$db_key || b.rdb$db_key > ?` retrieved on `b`, findDbKey returned position 1 and the range path hit
   `fb_assert(n == 0)` (Retrieval.cpp:2311) in a debug build; a release build built a DbKeyRangeNode from the
   whole 16-byte value. That shape is now NATURAL. (Read, not run; a debug-build test would pin it.)

No blocker. No engine-internal producer of a plain `ConcatenateNode` of `blr_dbkey` RecordKeyNodes reaches
findDbKey, so no lookup that worked on master is lost; the view lookup was already lost to the IIF wrapping
(CORE-1245) long ago.

## Comparison with the repair branch (fix/gh-4852-repair)

The repair keeps concatenation lookups when every leaf is a `blr_dbkey` RecordKeyNode (`isDbKeyConcatenation`),
allows only equality/IN for them, and changes `EVL_bitmap` to accept any multiple of 8 bytes and take part
`id`.

What a core developer would hold against it:

- **It keeps the issue's fourth example as a lookup.** `rdb$db_key || rdb$db_key = x'00..00'` passes
  `isDbKeyConcatenation`, is equality, finds the stream at position 0, and plans `INDEX ()`. The reporter
  (dyemanov) marked exactly that plan "wrong". The results are right only because of the per-row re-check.
- **It touches the hot evaluator for a non-goal.** `EVL_bitmap` TYPE_DBKEY runs for every DB_KEY lookup. The
  change also alters plain `rdb$db_key = <16-byte value>`: master returned an empty bitmap, the repair now
  looks up the first 8 bytes. Harmless (re-checked) but it's new behaviour outside the issue.
- **It optimises a shape no engine code produces.** The only engine producer of DB_KEY concatenations is the
  view expansion, and that arrives IIF-wrapped, so the repaired path serves user-written `a.k || b.k = ?` only.
  That's a feature nobody asked for, carried as permanent complexity in Retrieval and evl.
- **More surface for backport review:** two files, a helper, a ternary picking `arg1/arg2/arg3` that duplicates
  `dbkeyArg` bookkeeping, and an equality-only special case inside matchDbKey.

What it has going for it: user-written multi-table DB_KEY concatenations (join-concatenated, join-reversed,
join-in-list) stay index lookups instead of filters. If someone wants a view's DB_KEY lookup back (the original
purpose of the concatenation code), the right place is to recognise the IIF-wrapped form from pass1, which is a
separate improvement ticket, and neither branch does it.

A core developer would merge the removal. It is the smaller, obviously-safe change, it is backportable as is,
it fixes all four of the issue's statements (plan and rows), and it deletes code whose only real producer was
retired when view DB_KEYs got wrapped. The repair would likely draw "why keep this at all?" in review.

VERDICT: merge after fixes
