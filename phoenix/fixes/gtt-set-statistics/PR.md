# PR - draft 2027-01-01, not posted

**Title:** Fix #9507 - SET STATISTICS ignores rows of a temporary table with ON COMMIT PRESERVE ROWS
**From:** `andrevanzuydam/tina4-phoenix:fix/gh-9507` (`65f3cf95b8`, one commit) **into** `FirebirdSQL/firebird:master` (`e93472a054`)

---

@AlexPeshkoff, the issue is assigned to you. This is a small fix in case it's useful; if you have something else in mind, I'll close it.

On master, SET STATISTICS on an index of a GTT with ON COMMIT PRESERVE ROWS leaves its selectivity at -1, even after the attachment filled the table, so the optimizer uses every index (#9507). 5.0 measures the attachment's rows. This PR makes `set_statistics` look at the attachment's instance of the table again.

**Cause.** `DFW_perform_work` runs every deferred task with `TDBB_use_db_page_space` set. Before the metadata cache merge `cbc687dbe7`, SET STATISTICS was done in `create_index`, reached through `modify_index`, which cleared the flag for a `REL_temp_conn` relation. Since the merge it's a task of its own, `set_statistics`, without that step. So `getPages()` returns the base instance's pages, `isTempInstance` is false, and the index isn't measured.

**Fix** (dfw.epp). In `set_statistics`, clear `TDBB_use_db_page_space` for a relation with `REL_temp_conn` while the pages are found and the index measured. It uses `AutoSetRestoreFlag`, as the rest of dfw.epp does. Permanent tables and ON COMMIT DELETE ROWS tables keep the flag, as now.

**Testing.** macOS arm64. The isql cases are in [gtt-set-statistics](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/gtt-set-statistics), and I wrote the expected results in `EXPECTED.md` before running. Each table has 100,000 rows, with a unique column B.

| Index (RDB$STATISTICS after SET STATISTICS) | 5.0.4 | master `e93472a054` | with this change |
|---|---|---|---|
| IB: PRESERVE ROWS, rows in this attachment | 0.00001000 | **-1.00000000** | 0.00001000 |
| DB: DELETE ROWS, same transaction | -1.00000000 | -1.00000000 | -1.00000000 |
| EB: PRESERVE ROWS, no rows | -1.00000000 | -1.00000000 | -1.00000000 |
| PB: permanent table | 0.00001000 | 0.00001000 | 0.00001000 |
| Plan for `where a = 1 and b = 1` on the PRESERVE ROWS table | `INDEX (IB)` | **`INDEX (IA, IB)`** | `INDEX ("PUBLIC"."IB")` |

- **firebird-qa:** `tests/bugs/gh_9507_test.py` (new, FirebirdSQL/firebird-qa#NN) fails on master and passes with this change, through SuperServer. Its SQL gives the expected output on 5.0.4 too.
- **Full suite** through SuperServer, master `e93472a054` against this change: no test fails only with the change. 94 fail on master and 91 with it; the 3 that fail only on master (`core_4388`, `gh_8219`, `test_disconnect_05`) measure timing (a lock loop, database creation speed, a disconnect timeout).
- **Debug build:** every case above, no assertion.
- **Review:** an independent read found nothing worse than master; 5.0 ran this same block, the RDB$INDICES update included, with the flag cleared.
- **Fork CI:** 21 jobs green, macOS arm64 cancelled for want of a runner; Windows x64 failed building the builder image before any source compiled, re-run running.

This PR was prepared with AI help. I reviewed all changes and ran the tests. I take responsibility for this contribution and welcome constructive critique during the review process.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
