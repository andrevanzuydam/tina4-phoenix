# "Fixed, PR on its way" comments

One short comment on every upstream issue we have a fix for, so nobody else starts on it. Each one says it's fixed on the fork and the PR is on its way, and gives the commands to take the fix early. Related issue numbers are named so GitHub links them both ways and duplicates show. Andre reads them before anything is posted. Once posted, the link goes under the comment, and the issue's row in `PRS.md` points here.

For #791, #739 and #567 the findings comment is already drafted on `triage/<n>`. This text goes at the end of it, so each issue gets one comment, not two. A comment goes up only once its fix is proven (tests, firebird-qa, CI) - #1497 and #1560 are still waiting on firebird-qa and CI.

## #791

This is fixed on my fork, [fix/gpre-quoted-keywords](https://github.com/andrevanzuydam/tina4-phoenix/tree/fix/gpre-quoted-keywords) (`6c2136c3f3`): gpre no longer treats a quoted token as a keyword in dialect 3. Tested on macOS and through the fork's CI. The pull request is on its way. If you need it before then:

```bash
git fetch https://github.com/andrevanzuydam/tina4-phoenix.git fix/gpre-quoted-keywords
git cherry-pick 6c2136c3f3
```

Prepared with help from Claude (AI); I reviewed it.

Posted 2026-12-05: [comment](https://github.com/FirebirdSQL/firebird/issues/791#issuecomment-7435374263)

## #739

This is fixed on my fork, [fix/deep-expression-crash](https://github.com/andrevanzuydam/tina4-phoenix/tree/fix/deep-expression-crash) (`236902e3ee`): a stack guard on POSIX raises "stack size insufficient" instead of losing the server, the way #8255 does on Windows. Tested on macOS and Linux, and firebird-qa matches master. The pull request is on its way. If you need it before then:

```bash
git fetch https://github.com/andrevanzuydam/tina4-phoenix.git fix/deep-expression-crash
git cherry-pick 236902e3ee
```

Prepared with help from Claude (AI); I reviewed it.

Posted 2026-12-05: [comment](https://github.com/FirebirdSQL/firebird/issues/739#issuecomment-7435374807)

## #567

This is fixed on my fork, [fix/numeric-compare-scale](https://github.com/andrevanzuydam/tina4-phoenix/tree/fix/numeric-compare-scale) (`d0138b91cb`): numbers with different scales are compared through 128 bits. Tested, and firebird-qa matches master. The pull request is on its way. If you need it before then:

```bash
git fetch https://github.com/andrevanzuydam/tina4-phoenix.git fix/numeric-compare-scale
git cherry-pick d0138b91cb
```

Prepared with help from Claude (AI); I reviewed it.

Posted 2026-12-05: [comment](https://github.com/FirebirdSQL/firebird/issues/567#issuecomment-7435375261)

## #547

This is fixed on my fork, [fix/parameter-types-in-expressions](https://github.com/andrevanzuydam/tina4-phoenix/tree/fix/parameter-types-in-expressions) (`e18c594953`): a `?` in arithmetic takes its type from the number beside it. Tested, and firebird-qa matches master. It's one branch with #5748 and #6432 - all three are a `?` not getting its type from where it sits, one commit each. The pull request is on its way. If you need it before then:

```bash
git fetch https://github.com/andrevanzuydam/tina4-phoenix.git fix/parameter-types-in-expressions
git merge FETCH_HEAD
```

Prepared with help from Claude (AI); I reviewed it.

Posted 2026-12-05: [comment](https://github.com/FirebirdSQL/firebird/issues/547#issuecomment-7435375642)

## #5748

This is fixed on my fork, [fix/parameter-types-in-expressions](https://github.com/andrevanzuydam/tina4-phoenix/tree/fix/parameter-types-in-expressions) (`e18c594953`): the `CAST` hands its type through the `CASE` to the parameters. It's one branch with #547 and #6432, one commit each. The pull request is on its way. If you need it before then:

```bash
git fetch https://github.com/andrevanzuydam/tina4-phoenix.git fix/parameter-types-in-expressions
git merge FETCH_HEAD
```

Prepared with help from Claude (AI); I reviewed it.

Posted 2026-12-05: [comment](https://github.com/FirebirdSQL/firebird/issues/5748#issuecomment-7435376054)

## #6432

This is fixed on my fork, [fix/parameter-types-in-expressions](https://github.com/andrevanzuydam/tina4-phoenix/tree/fix/parameter-types-in-expressions) (`e18c594953`): `COALESCE` takes its type from the other side of the comparison, so the parameter is no longer `CHAR(0)`. It's one branch with #547 and #5748, one commit each. The pull request is on its way. If you need it before then:

```bash
git fetch https://github.com/andrevanzuydam/tina4-phoenix.git fix/parameter-types-in-expressions
git merge FETCH_HEAD
```

Prepared with help from Claude (AI); I reviewed it.

Posted 2026-12-05: [comment](https://github.com/FirebirdSQL/firebird/issues/6432#issuecomment-7435376480)

## #1497

This is fixed on my fork, [fix/default-type-check](https://github.com/andrevanzuydam/tina4-phoenix/tree/fix/default-type-check) (`74f9a299db`): a constant DEFAULT is converted to its column, domain or parameter type when it's defined, so the DDL fails instead of every insert. Still happens on 6.0.0.2548 without it. It covers #4455 too, which was closed as a duplicate of this one. The pull request is on its way. If you need it before then:

```bash
git fetch https://github.com/andrevanzuydam/tina4-phoenix.git fix/default-type-check
git cherry-pick 74f9a299db
```

Prepared with help from Claude (AI); I reviewed it.

Posted: -

## #1560

This is fixed on my fork, [fix/view-check-option](https://github.com/andrevanzuydam/tina4-phoenix/tree/fix/view-check-option) (`4b82b8465d`): a view's CHECK OPTION gets its own message instead of an empty constraint name, with the same SQLSTATE. Still happens on 6.0.0.2548 without it. The pull request is on its way. If you need it before then:

```bash
git fetch https://github.com/andrevanzuydam/tina4-phoenix.git fix/view-check-option
git cherry-pick 4b82b8465d
```

Prepared with help from Claude (AI); I reviewed it.

Posted: -

## Not claimed

- **#1739 and #1496** - one design question (`fixes/stale-dependents.md`) for firebird-devel. Not fixed, so nothing is said until the list agrees on a direction.
- **The parser memory fix** - no upstream issue exists. The PR is the first anyone hears of it.
- **#9407** (remote profiler hang) - already an open PR.
