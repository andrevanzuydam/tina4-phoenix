# Comment on FirebirdSQL/firebird#5748 - draft, not posted

Goes up with the engine PR. It follows the "fixed on my fork" comment of 2026-12-05, which pointed at `fix/parameter-types-in-expressions`.

---

The fix I mentioned here on 5 December now lives on its own branch, [fix/cast-parameter-type](https://github.com/andrevanzuydam/tina4-phoenix/tree/fix/cast-parameter-type) (`10ced026ae`), and the pull request is PR_LINK. It's only the CAST part now: the branch I pointed at before also carried #547, which needs more work, so I split this one out.

Tested on 6.0.0.2561 (`52d10d4ff8`) with isql: the reporter's statement describes both parameters as `VARCHAR(255)` and returns the row, while master still says "Data type unknown". The firebird-qa test `tests/bugs/core_5478_test.py` on [my firebird-qa fork](https://github.com/andrevanzuydam/firebird-qa/tree/fix/core-5478-test) fails on master and passes with the fix.

If you need it before it's merged:

```bash
git fetch https://github.com/andrevanzuydam/tina4-phoenix.git fix/cast-parameter-type
git merge FETCH_HEAD
```

Prepared with help from Claude (AI); I reviewed the change and ran the tests.
