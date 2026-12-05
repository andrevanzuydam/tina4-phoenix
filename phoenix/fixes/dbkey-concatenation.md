# A DB_KEY lookup through a concatenation finds the wrong rows (#4852)

**Upstream check (2026-12-05).** No upstream PR mentions #4852 or DB_KEY concatenation. dyemanov filed the issue himself and it has no comments. `upstream/master` is `36fcb9c344`; this branch is cut from it.

**Problem.** When a condition compares a concatenation that holds a DB_KEY, the optimizer looks the row up by DB_KEY, and the lookup finds the wrong record or none. The issue shows the plans; measured on master, it also gives **wrong results** - 6 of the 17 cases in the test find 0 rows where checking every row finds 1 ([red](dbkey-concatenation/red-2026-12-05.md)):
- `rdb$db_key || x'FF..' = <key> || x'FF..'` and `x'FF..' || rdb$db_key = x'FF..' || <key>`
- `rdb$db_key || rdb$db_key = <key> || <key>`
- `k.rdb$db_key || k2.rdb$db_key = <k key> || <k2 key>` over a join, with `=` and with `IN`, either order

**Cause (read in source).** Two things in the DB_KEY lookup:
- `Retrieval::findDbKey` walks into any concatenation and counts only the DB_KEYs in it, so a literal inside moves this stream's 8 bytes somewhere the count doesn't know about.
- `EVL_bitmap` only uses a value of exactly 8 bytes, so a lookup on a concatenation of two DB_KEYs (16 bytes) finds nothing, even though `findDbKey` worked out which 8 bytes are this stream's.

The comparison itself is still applied afterwards (`Optimizer` composes matched conjuncts into the filter), so a lookup that finds too much is harmless. These two make it find too little.

**Fix.**
- `findDbKey` only goes into a concatenation made purely of DB_KEYs (new `isDbKeyConcatenation`). Anything else isn't a DB_KEY lookup and is checked row by row.
- A concatenation is used only for `=` (and `IN`, which is equalities). A range over the whole concatenation says nothing exact about one part.
- `EVL_bitmap` takes this stream's 8 bytes from any value that's a whole number of DB_KEYs long and has that part.

**Proof.** [test.py](dbkey-concatenation/test.py): each condition counted as written and wrapped in `IIF` (no lookup possible); both must give the expected count. The issue's statements, literals before and after, the same key twice, a two-table join in both orders with `=`, `IN` and a range, a short value, and the plain lookups and a join view as controls. Red 11/17 on master, [green 17/17](dbkey-concatenation/green-2026-12-05.md).

Plans with the fix (measured): a literal mixed in gives `NATURAL`; `k.rdb$db_key || k2.rdb$db_key = ?` over a join keeps `INDEX ()` on both tables; a range over that concatenation gives a hash join; a plain `rdb$db_key = ?` keeps `INDEX ()`.

**Branch.** `fix/dbkey-concatenation` (`888b7bcc23`), PR text in [PR.md](dbkey-concatenation/PR.md), not posted.
