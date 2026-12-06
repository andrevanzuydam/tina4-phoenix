# Pull request draft - not posted

**Title:** Fix #6065 - ROW_COUNT is incremented  by 1 all subsequent UPDATE statements that are executed within cursor and actually can affect only 1 record
**From:** `andrevanzuydam/tina4-phoenix:fix/positioned-row-count` (`b75e1b0c07`) **into** `FirebirdSQL/firebird:master`

---

Fixes #6065.

ROW_COUNT's counters are reset when a FOR opens its cursor (searched UPDATE/DELETE) or by STORE outside a FOR. A positioned UPDATE or DELETE (WHERE CURRENT OF) never resets them, so in a cursor loop they count 1, 2, 3.

The change: MODIFY and ERASE marked `MARK_POSITIONED` clear the counters before counting their row.

## Testing

8 checks in PSQL ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/positioned-row-count)): positioned UPDATEs and DELETE count 1 each; searched UPDATE/DELETE, INSERT, SELECT INTO unchanged. DSQL record counts for UPDATE, DELETE, MERGE, UPDATE OR INSERT and RETURNING are unchanged too. On master 3 fail; with the change all 8 pass.

firebird-qa: the 688 tests with ROW_COUNT, CURRENT OF or SET COUNT fail the same tests on master and with this change (three load flakes passed on rerun). Full suite: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
