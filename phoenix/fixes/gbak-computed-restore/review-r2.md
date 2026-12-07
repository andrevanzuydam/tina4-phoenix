# Review r2 - gbak-computed-restore (#3540, CORE-3165)

Branch `origin/fix/gbak-computed-restore` at `9f34dbd571` (2 commits on `427c899009`, which is still the tip of upstream/master for restore.epp, vio.cpp and DdlNodes.epp; merges cleanly). Net diff: `src/burp/restore.epp` only, +51. firebird-qa test `tests/bugs/core_3165_test.py` on `origin/fix/core-3165-test` at `78f9b098`. Read in source; nothing built or run by the reviewer.

## Round 1 findings

1. **should-fix, test version marker** - resolved. `@pytest.mark.version('>=6.0')`.
2. **nit, NOTES named 4.0.7 unmeasured** - resolved. NOTES now say "also 5.0.4 and 3.0.14", both measured in WORK.md (old-backup.sh). See new nit A for the byte count.
3. **nit, definition placement** - resolved. `store_computed_placeholder` now sits between `store_blr_gen_id` and `update_global_field`, matching its declaration. The second commit is a pure move (the body is byte-identical to the r1 version).
4. **nit, PR text** - resolved. PR.md names the one-format side effect and the CORE-5097 cast.

## Net diff - anything new?

Nothing. The three `get_global_field` branches are unchanged from r1; the helper is unchanged; the move doesn't touch logic. My r1 analysis of the vio.cpp MODIFY path, the runtime summary rewrite, the data load and lifetimes stands. No upstream PR for `3540`, `CORE-3165`, `get_global_field`, `update_global_field` (searched again); the issue is open.

## PR text against source and WORK.md

Backed: the cause (RDB$COMPUTED_BLR NULL in phase one, put in by `update_global_field`; dyemanov's comment on the issue - "dimitr" is his usual nickname, fine); the `{blr_version5|4, blr_null, blr_eoc}` placeholder in all three branches; the CORE-5097 cast (`FieldNode::pass1`, src/dsql/ExprNodes.cpp 6963-6990, non-view relations, which is the only place the placeholder matters); `makeVersion` rewriting the runtime summary (`putSummaryBlob(... RSR_computed_blr ...)`, DdlNodes.epp 8780); one format instead of two (WORK.md, q.sql format count); master's "new record size of 1120082 bytes" for the 35-column table (WORK.md, big.sql); 3.0.14 and 5.0.4 backups and `-se` (WORK.md); firebird-qa red/green and the 159-test comparison (WORK.md, rerun of core_3165 after the move in REVIEW.md); unit tests; #7332 is the merged "Remove/increase the record size limit" PR, fix-version 6.0.

Not backed:

- **A. nit** - PR.md, Testing table, first row: "`isql -x` identical" for the 35-column table. WORK.md runs `isql -x` source-vs-copy only in `mixrun.sh`, on `mix.sql`, which has no big table (`run.sh` for `big.sql` only counts rows). Move "`isql -x` identical" to its own line for the mixed metadata set (functions, procedure, subquery, chained computed, `computed by (null)`, expression index, view, CHECK domain), where it was measured on master and the fix - or run `isql -x` on the big table and keep it.
- **B. nit** - PR.md, last-but-one paragraph: the reporter's table "still fails on 3.0, 4.0 and 5.0". `rep.sql` was run on master and the fix only; old-backup.sh uses `big.sql` + `mix.sql`, and 4.0 was never measured. Say what was measured: "it still fails where the limit is 64 KB (3 x 25000 bytes); the 35-column table fails the same way on 3.0.14 and 5.0.4" - or run `rep.sql` through old-backup.sh on 3.0, 4.0 and 5.0.
- **C. nit** - firebird-qa NOTES: "new record size of 1120082 bytes is too big" is big.sql's `TABLE1`; the test's own `TEST` table (extra `s` and `c_val`) fails with **1120140** per WORK.md's qa.sh run. Use 1120140, or drop the number.

Not in the PR text, for the record only: WORK.md still names tip `45c73f8664`, the old helper placement and `>=3.0`; REVIEW.md records the round-1 changes, so nothing is lost.

## Findings

| # | severity | where | change |
|---|---|---|---|
| A | nit | PR.md Testing table | move "`isql -x` identical" to the mix.sql line, or measure it on the big table |
| B | nit | PR.md, reporter's-table paragraph | claim only the measured versions, or measure rep.sql on 3.0/4.0/5.0 |
| C | nit | core_3165_test.py NOTES | 1120082 -> 1120140 |

The code needs nothing; the three nits are text, but they are claims that go upstream, so fix them before posting.

VERDICT: merge after fixes
