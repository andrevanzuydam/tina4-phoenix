# Comment on FirebirdSQL/firebird#791 - draft, not posted

Goes up with the engine PR. It follows the "fixed on my fork" comment of 2026-12-05 ([link](https://github.com/FirebirdSQL/firebird/issues/791#issuecomment-7435374263)), which said to cherry-pick `6c2136c3f3`.

---

The pull request for this is PR_LINK. The fix grew a little since 5 December. String literals like `'COUNT'` and `'DATE'` were refused too, and `'NULL'` and `'USER'` in an INSERT were stored as a null and as the current user. The change now covers every quoted token, not only C strings, so one commit isn't enough to pick up any more. If you need it before it's merged:

```bash
git fetch https://github.com/andrevanzuydam/tina4-phoenix.git fix/gpre-quoted-keywords
git merge FETCH_HEAD
```

Tested on 6.0.0.2561 (`52d10d4ff8`) with small embedded SQL programs that are preprocessed, compiled and run. The firebird-qa test `tests/bugs/core_0445_test.py` on [my firebird-qa fork](https://github.com/andrevanzuydam/firebird-qa/tree/fix/gh-791-test) fails on master and passes with the fix. One case from the report's wording stays open: a C string that names an open `FOR` context, like `"X"` inside `FOR X`, which is a name, not a keyword.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.
