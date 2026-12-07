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

This is fixed on my fork, [fix/default-type-check](https://github.com/andrevanzuydam/tina4-phoenix/tree/fix/default-type-check) (`f353324c16`): a constant DEFAULT is converted to its column, domain or parameter type when it's defined, so the DDL fails instead of every insert. Still happens on 6.0.0.2548 without it. It covers #4455 too, which was closed as a duplicate of this one. The pull request is on its way. If you need it before then:

```bash
git fetch https://github.com/andrevanzuydam/tina4-phoenix.git fix/default-type-check
git merge FETCH_HEAD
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

# Pointing to someone else's fix

When an upstream PR already fixes an issue and the issue doesn't link it, the issue gets a short comment that does, so the next person finds the fix instead of writing another. No claim of our own; our test is offered where it helps. Drafted 2026-12-07 after the gate review dropped two of our fixes for exactly this reason. Andre reads them first.

## #5558

There's a fix for this in #9265, already approved: it adds the missing `id_package` case to `squeeze_acl()`. I'd made the same change on my fork, and my test of it against this report passes 11 of 11 - the column grant after `GRANT ... TO PACKAGE` no longer stops the engine with bugcheck 293, the package keeps its rights, and REVOKE still removes them. If it's useful, the test can go into firebird-qa as `core_5280_test.py` once #9265 is merged.

Prepared with help from Claude (AI); I reviewed it.

Posted 2026-12-07: [comment](https://github.com/FirebirdSQL/firebird/issues/5558#issuecomment-7487939687)

## #6843

#6844 fixes this and has been open since 2021. I'd tried a smaller fix on my fork and dropped it for #6844: mine stopped the crash, but left the garbage collector's external engine context open, which #6844 closes. The open point in its review is the error a UDR should get when it runs without an attachment, rather than a null.

Prepared with help from Claude (AI); I reviewed it.

Posted 2026-12-07: [comment](https://github.com/FirebirdSQL/firebird/issues/6843#issuecomment-7487940452)

# Corrections

Where a close-out of ours was wrong. Plain and short: what we claimed, why it was wrong, what we'll do. Drafted 2026-12-07; Andre reads them first.

## #3352 (reply to asfernandes)

You're right, and thanks for checking it. The report's row happened to come out at exactly 1 on my machine, so the query said nothing about the rounding this issue is about, and I didn't find a commit that changed the code - I shouldn't have suggested closing it. I've withdrawn that, and I'm changing how I check these: a "fixed" from me will name the commit that fixed it from now on.

Prepared with help from Claude (AI); I reviewed it.

Posted 2026-12-07: [comment](https://github.com/FirebirdSQL/firebird/issues/3352#issuecomment-7488332073)

## #1361 (reply to aafemt)

Thanks - you're right. My script went through the Python driver, which sends each parameter as its own value's type, so it never sent the longer-than-the-column parameter this report describes. I'll retest with the parameter typed as the column and report what that shows, without suggesting a close unless I can point at the commit that fixed it.

Prepared with help from Claude (AI); I reviewed it.

Posted 2026-12-07: [comment](https://github.com/FirebirdSQL/firebird/issues/1361#issuecomment-7488332710)

## #1361 (follow-up with the retest I promised)

I retested with isql only, so no driver is involved, on 3.0.14, 4.0.7, 5.0.4 and master (6.0.0.2550), with a WIN1252 database as in the report. On every version `set sqlda_display on` describes the pattern parameter of LIKE, SIMILAR TO, STARTING WITH and CONTAINING as `VARCHAR(10)`, the column's length, and the reporter's case fails inside the engine: `execute statement ('select count(*) from t where field1 like ?') ('%abc%xxxxxxxxxxx')` gives "string right truncation, expected length 10, actual 16". So it's still there, as you suspected. Script and output: [phoenix/triage/issues/1361](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/triage/issues/1361).

Prepared with help from Claude (AI); I reviewed it.

Posted 2026-12-07: [comment](https://github.com/FirebirdSQL/firebird/issues/1361#issuecomment-7488763323)

## #1361 (question to the developers - how do you want it fixed?)

Since it's still there, I'd like to fix it, and I can go either way - which would you prefer?

1. **EXECUTE STATEMENT sizes the parameter to the value.** `Statement::doSetInParams` (ExtDS.cpp) moves each value into the input message as described, so a longer pattern is truncated. The engine already takes a longer parameter from a client that builds its own message - I checked that through the C API on master - so EXECUTE STATEMENT could size a text parameter to its actual value instead. The description stays as it is and nothing changes for clients. That's the direction Adriano suggested in 2011.
2. **Describe the pattern parameter longer.** LIKE, SIMILAR TO, STARTING WITH and CONTAINING currently take the column's length (`PASS1_set_parameter_type` in `ComparativeBoolNode::dsqlPass`). Vlad suggested VARCHAR(255), Mark the standard's maximum; Dmitry's concerns about the 64K message and 16-bit lengths would still apply.
3. **Both** - 1 for the engine's own path, and a fixed, modest length like 255 for clients.

Either way I'd add a firebird-qa test of the reporter's EXECUTE STATEMENT case, using `set sqlda_display` so it pins the described length too.

Prepared with help from Claude (AI); I reviewed it.

Posted 2026-12-07: [comment](https://github.com/FirebirdSQL/firebird/issues/1361#issuecomment-7488897391)

# Follow-ups in the standard shape

Every claim on an issue: verdict, fixed by, first released in, measured, test, duplicates (firebird-phoenix `references/testing-method.md`, "One shape for every claim on an issue"). These complete earlier comments that said "fixed" without the rest.

## #3879 (follow-up after the close)

To complete the record for this one:

- **Fixed by:** `28e18749ff`, the reimplementation of SIMILAR TO on re2.
- **First released in:** 4.0.0 (the label says 6.0 Alpha 1).
- **Measured:** on 3.0.14 `'abc' similar to 'a%?'` still matches while `'a%*'`, `'a%+'` and `'a%{1,2}'` are refused; on 4.0.7, 5.0.4 and master (6.0.0.2550) all four are refused with "Invalid SIMILAR TO pattern". Isql, official Docker images for the releases.
- **Test:** there was none, so I've written `core_3522_test.py` - [branch on my firebird-qa fork](https://github.com/andrevanzuydam/firebird-qa/blob/fix/core-3522-test/tests/bugs/core_3522_test.py). It passes on master through firebird-qa; I can open it as a PR if you'd like it.

Prepared with help from Claude (AI); I reviewed it.

Posted 2026-12-07: [comment](https://github.com/FirebirdSQL/firebird/issues/3879#issuecomment-7489043301)
