# Pull request draft - not posted

**Title:** Fix #8811 - LIST() and LISTAGG() produce space-padding of characters wher datatype is Char(N)
**From:** `andrevanzuydam/tina4-phoenix:fix/list-distinct-char-padding` (`19ccc64f96`) **into** `FirebirdSQL/firebird:master`

---

Fixes #8811.

With DISTINCT, `AggNode::execute` reads values back from the sort using `asb->desc`, which carries the column's byte length, and doesn't apply `INTL_adjust_text_descriptor` as the record path does - so a UTF8 `CHAR(7)` value comes back as 28 characters, and `list(distinct u)` of 'ab' and 'cd' is 57 characters long. The change adjusts a per-value copy of the descriptor for CHAR.

## Testing

8 checks ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/list-distinct-char-padding)): LIST(DISTINCT) and LISTAGG(DISTINCT) of a UTF8 CHAR(7) give 15 characters; MAX/MIN(DISTINCT), LIST without DISTINCT, WIN1250 CHAR, UTF8 VARCHAR and COUNT(DISTINCT) as before. On master 2 fail; with the change all 8 pass.

firebird-qa: of the 183 tests with LIST, LISTAGG or DISTINCT, 172 run; they fail the same 14 tests on master and with this change. Full suite: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
