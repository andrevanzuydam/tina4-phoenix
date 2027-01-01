# Brief: an index on a text column gives other rows than the comparison without it (issue 9536, with issue 4263)

**Status 2027-01-01:** brief only, no code. Same root cause as #4263, where we asked the maintainers on 2026-12-07 which fix they'd take ([comment](https://github.com/FirebirdSQL/firebird/issues/4263#issuecomment-7489981287)); no answer yet.

## The issue

- [#9536](https://github.com/FirebirdSQL/firebird/issues/9536) (adhammomen, 2026-12-28): a UTF8 column compared with a UNICODE_CI column or literal ignores case without an index and matches only the same case with one. A `DELETE ... WHERE NOT EXISTS` then removes rows that do have a match.
- **Measured 2027-01-01** on 5.0.4 and master `e93472a054`, embedded ([cases](../triage/finds/unicode-ci-index/cases.sql), [expected](../triage/finds/unicode-ci-index/EXPECTED.md), [output](../triage/finds/unicode-ci-index/cases-red.out)): the join gives 3 rows without the index and 2 with it; the literal gives 2 and then 1; the inner join through the index counts 1; the DELETE leaves only `anna`. The reporter saw the same on 3.0.14 and 4.0.7, so it's not a regression.
- **Wrong results and lost rows**, so it's high on impact.

## Cause (read in source)

- Without an index, `INTL_compare` (intl.cpp:380) compares with `compare_type = MAX(t1, t2)`, the text type with the higher id, marked "YYY" in the code. UNICODE_CI has a higher id than UTF8's default, so it wins.
- With an index, the value is turned into a key in the index's own collation, binary UTF8 here. `BTR_types_comparable` (btr.cpp) accepts any text for a text index, and its own comment asks "should we also check for the INTL stuff here?". The optimizer asks it in one place, Retrieval.cpp:1905.

## Possible solutions

1. **Make the index agree with the comparison** (theory): in `BTR_types_comparable`, for text against a text index, refuse the index when the comparison would use a collation other than the index's. It must not refuse when both collations are binary, because a UTF8 column against a literal in a WIN1252 connection has two text types with the same equality and uses its index today. `TEXTTYPE_DIRECT_MATCH` may be the test for that. It still has to be checked in source.
   - It doesn't decide which collation should win, so it fits either answer to #4263.
   - Cost: a query that uses such an index today, and gets the wrong rows, would scan instead.
2. **Change the rule in `INTL_compare`** or give a literal the other operand's collation in `ComparativeBoolNode::dsqlPass`. That's our #4263 question, and it changes results without an index. It's the maintainers' call.

## Plan

- Wait for an answer on #4263, or propose 1 there as the part that is a bug whatever the answer is.
- Tests first: the cases above, plus a WIN1252 connection against a UTF8 column (the index must stay in use), a UNICODE_CI column indexed and compared with a UTF8 column (the index stays, since its collation wins), and the same with `STARTING WITH` and `IN`.
