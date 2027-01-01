# Comment on PR #9542 (mariuz) - draft 2027-01-01, not posted

---

I got to the same cause independently (bisected to `11d79a7459`), so I ran this change on master `e93472a054` with my cases. All six give what I expected:
- the #9505 query is back to `PLAN HASH`;
- with no PARTITION BY, and with GROUP BY, it's HASH, as before;
- LATERAL with the outer reference in the window's ORDER BY, in an aggregate, or only in PARTITION BY gives the right counts, as on master.

The firebird-qa tests with a window, LATERAL or PARTITION BY (216) give the same results as master, apart from the new test, which passes. gh_9333 and gh_8628 pass on both.

I have a firebird-qa test for #9505 (`gh_9505_test.py`, the plan and the count) that fails on master and passes with this PR. I'll send it to firebird-qa, pointing at this PR, if that's useful. Cases: [window-map-computable](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/window-map-computable).

Prepared with help from Claude (AI); I reviewed it.
