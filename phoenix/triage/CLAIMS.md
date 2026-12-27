# "Fixed, PR on its way" comments

One short comment on every upstream issue we have a fix for, so nobody else starts on it. Each one says it's fixed on the fork and the PR is on its way, and gives the commands to take the fix early. Related issue numbers are named so GitHub links them both ways and duplicates show. Andre reads them before anything is posted. Once posted, the link goes under the comment, and the issue's row in `PRS.md` points here.

For #791, #739 and #567 the findings comment is already drafted on `triage/<n>`. This text goes at the end of it, so each issue gets one comment, not two. A comment goes up only once its fix is proven (tests, firebird-qa, CI) - #1497 and #1560 are still waiting on firebird-qa and CI.

The 2026-12-09 batch (76 drafts, 5 held back) is in [CLAIMS-2026-12-09.md](CLAIMS-2026-12-09.md); its #1497 and #1560 drafts replace the ones below.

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

# Corrections (audit, 2026-12-07)

From the close-out audit (phoenix/diligence/closeout-audit/SUMMARY.md). Each says what we claimed, why it was wrong and what still fails. Andre reads them first. #2709 now links the regression, #9414.

## #1213 (correction)

I said this was fixed, and that was wrong: my test ran in a dialect 3 database, and the report is about dialect 1. In a dialect 1 database on master, `bin_and(2, 2 + 4)` still fails with "Arguments for BIN_AND must be integral types", and so do BIN_OR and BIN_SHL with `+`/`-`. Please disregard my suggestion to close it.

Prepared with help from Claude (AI); I reviewed it.

Posted 2026-12-07: [comment](https://github.com/FirebirdSQL/firebird/issues/1213#issuecomment-7489350631)

## #1916 (correction)

I was wrong to say this can be closed. My test created the index before inserting the data. The report creates it after, and on master (6.0.0.2550) a single U+FDFA in a `VARCHAR(6) CHARACTER SET UTF8 COLLATE UNICODE` column still makes `CREATE INDEX` fail. It's now "key size exceeds implementation restriction" rather than the consistency check, while inserting the same value into an already-indexed column works, so the key-length limit Adriano described is still there.

Prepared with help from Claude (AI); I reviewed it.

Posted 2026-12-07: [comment](https://github.com/FirebirdSQL/firebird/issues/1916#issuecomment-7489351296)

## #2709 (correction)

Sorry, I got this one wrong. On master the first COMMIT doesn't fail because the foreign key type check is skipped when both tables are created in the same transaction - a regression I've reported as #9414, so my script never reached the second-commit path this issue is about. On 3.0.14, 4.0.7 and 5.0.4 the second COMMIT fails cleanly with the same error and no bugcheck, but I haven't found the commit that changed that, so I withdraw the suggestion to close it.

Prepared with help from Claude (AI); I reviewed it.

Posted 2026-12-07: [comment](https://github.com/FirebirdSQL/firebird/issues/2709#issuecomment-7489352004)

## #3440 (correction)

I said this was fixed, and that was wrong: my script stopped after the first pair of ALTER VIEWs, and the error comes from the second. With the full script from the report, master still fails at the commit with "cannot delete DOMAIN RDB$3, there are 1 dependencies". Please disregard my suggestion to close it.

Prepared with help from Claude (AI); I reviewed it.

Posted 2026-12-07: [comment](https://github.com/FirebirdSQL/firebird/issues/3440#issuecomment-7489352766)

## #3540 (correction)

I said this was fixed, and that's not accurate. The example restores on master only because #7332 raised the record size limit to 1 MB. A table with 35 `computed by (cast('' as varchar(32000)))` columns works fine but its backup still fails to restore with "new record size of 1120082 bytes is too big", so gbak still counts computed fields while restoring. Please disregard my suggestion to close it.

Prepared with help from Claude (AI); I reviewed it.

Posted 2026-12-07: [comment](https://github.com/FirebirdSQL/firebird/issues/3540#issuecomment-7489353449)

## #4010 (correction)

I said this was fixed, and I can't back that up. No commit changed it: 2.5's duplicate check already refused a second (1, 2, NULL), and 3.0, 4.0 and 5.0 do the same, so my script only shows what the engine always did. The report is about duplicates already in existing databases (hvlad suspected a damaged index), which a fresh script can't reach, so please disregard my suggestion to close it.

Prepared with help from Claude (AI); I reviewed it.

Posted 2026-12-07: [comment](https://github.com/FirebirdSQL/firebird/issues/4010#issuecomment-7489354281)

## #4263 (correction)

I was wrong to call this fixed. My test missed the condition given when this was reopened: with the database created as `default character set utf8 collation unicode_ci_ai` and isql connected with `-ch utf8`, `ci_ai_field collate unicode = 'c'` still finds both 'c' and 'C' while `like 'c'` finds one. That's on master (6.0.0.2550) and on 3.0.14 and 5.0.4, so this is still open.

Prepared with help from Claude (AI); I reviewed it.

Posted 2026-12-07: [comment](https://github.com/FirebirdSQL/firebird/issues/4263#issuecomment-7489355015)

## #3352 (follow-up: the fix and a test)

Thanks for the fix in #9412. To complete the record:

- **Fixed by:** #9412 (not merged yet) - ACOS and ASIN treat an overshoot of a few units in the last place as -1 or 1.
- **Measured:** on master (6.0.0.2550) `acos(1e0 + 2.220446049250313e-16)`, `acos(-1e0 - 2.220446049250313e-16)` and `asin(1e0 + 2.220446049250313e-16)` fail with the range error; with #9412 applied they return 0, pi and pi/2, and `acos(1.0001e0)` still fails.
- **Test:** #9412 has none, so I've written `core_2970_test.py` - [branch on my firebird-qa fork](https://github.com/andrevanzuydam/firebird-qa/blob/fix/core-2970-test/tests/bugs/core_2970_test.py). It uses literals exactly one ULP outside the range, so the result doesn't depend on how a platform rounds a longer expression. Red on master, green with #9412, both through firebird-qa. I can open it as a PR when #9412 is merged.

Prepared with help from Claude (AI); I reviewed it and ran the tests.

Posted 2026-12-07: [comment](https://github.com/FirebirdSQL/firebird/issues/3352#issuecomment-7489880797)

# Questions to the developers (needs check, 2026-12-07)

Drafts in phoenix/diligence/needs/<n>.md, section 7.

## #1916 (question: which fix for the key-length limit)

Posted 2026-12-07: [comment](https://github.com/FirebirdSQL/firebird/issues/1916#issuecomment-7489980354)

## #4263 (question: literal collation vs INTL_compare MAX)

Posted 2026-12-07: [comment](https://github.com/FirebirdSQL/firebird/issues/4263#issuecomment-7489981287)

# Resolution notes after the corrections (drafts, 2026-12-07)

Facts from the needs check (phoenix/diligence/needs/<n>.md). The needs check advised saying nothing more on these three; these drafts are for Andre to decide whether each earns its place. No close suggestions - none of them meets the standard for one.

## #4010 (resolution note)

For anyone who lands here, what I could establish after my correction:

- **Today:** the report's table and a second `(1, 2, NULL)` insert are refused as duplicates on 3.0.14, 5.0.4 and master (6.0.0.2550), and index and natural counts agree - the unique check skips a key only when all of its segments are NULL.
- **The two known ways duplicates got into unique indices** were both fixed in 2.5.2 and have firebird-qa tests: #3964 (concurrent NO WAIT transactions, `core_3610_test.py`) and #4025 (NULL and '' treated as equal in compound keys on 2.5.1, `core_3675_test.py`).
- **Not established:** whether the reporter's damaged databases came from either of those - that needed the gfix output asked for in 2011.

Prepared with help from Claude (AI); I reviewed it.

Posted 2026-12-07: [comment](https://github.com/FirebirdSQL/firebird/issues/4010#issuecomment-7490072814)

## #2709 (resolution note)

What I could find after my correction:

- **Today:** the reporter's script, with both COMMITs, no longer bugchecks on 3.0.14, 4.0.7 and 5.0.4 - each COMMIT fails cleanly with "partner index segment no 1 has incompatible data type" and the connection stays usable. On master the first COMMIT currently succeeds because of #9414, so master can't show this path until that's fixed.
- **Likely fix:** #2710 - the same script, about the RDB$PAGES rows the failed commit left behind - was fixed in 3.0.3 by `caa21df151` "Fixed CORE-5677: RDB$PAGES is dirty after error after phase 3 of create_relation" (Roman Simakov), with the postfix `9afef198c1`. That cleanup removes the state hvlad described here in 2009. I couldn't run a build older than 3.0.8 to show it red, so this is a likely fix, not a proven one.

Prepared with help from Claude (AI); I reviewed it.

Posted 2026-12-07: [comment](https://github.com/FirebirdSQL/firebird/issues/2709#issuecomment-7490073600)

## #1213 (resolution note)

For anyone who lands here: in dialect 1 the engine computes `int + int` as a double on purpose, so integer addition can't overflow - which is why `bin_and(2, 2 + 4)` is refused there, on 3.0.14, 4.0.7, 5.0.4 and master alike. Adriano said in 2010 there's no good fix short of leaving dialect 1. The workaround is a cast: `bin_and(2, cast(2 + 4 as integer))` returns 2, and the same works for BIN_OR, BIN_XOR and BIN_SHL.

Prepared with help from Claude (AI); I reviewed it.

Posted 2026-12-07: [comment](https://github.com/FirebirdSQL/firebird/issues/1213#issuecomment-7490074517)

## #9416 (follow-up: cause confirmed)

I've confirmed the cause by experiment. Master at 427c899009, built twice: unchanged, the restore keeps 21 of the 33 dependency rows in my script and the function can be dropped; with one line added in `VIO_modify`, `case rel_fields`, after `rel->removeDependsFrom(fldName);` - `rel->rel_flags |= REL_get_dependencies;` - it keeps all 33 and the drop is refused. I'm not proposing that line as the fix: whether the flag belongs there, and whether the old rows need removing too (the commented-out `removeDepends()` in `commit_relation`), is your call in the new cache.

Prepared with help from Claude (AI); I reviewed it and ran the tests.

Posted 2026-12-07: [comment](https://github.com/FirebirdSQL/firebird/issues/9416#issuecomment-7491439231)

## #9414 (correction to our own issue)

A correction to what I wrote above about #8714: I said its script passes on 6.0 only because this check is skipped. That overstates it. The script does lean on this bug, but #8714's symptom - the table that can't be dropped after a failed RECREATE - is gone on master for another reason too: with a foreign key that does fail the type check (master table committed first), master still drops and recreates cleanly. So the two are related only through #8714's own script.

Prepared with help from Claude (AI); I reviewed it and ran the tests.

Posted 2026-12-07: [comment](https://github.com/FirebirdSQL/firebird/issues/9414#issuecomment-7497188897)

## #5140, #3440, #6384 (fixed - PR #9418)

Text in `fixes/view-shared-implicit-domain/ISSUE-COMMENT.md`, with "The pull request is #9418." in place of the fetch commands.

Posted 2026-12-07: [#5140](https://github.com/FirebirdSQL/firebird/issues/5140#issuecomment-7497046837), [#3440](https://github.com/FirebirdSQL/firebird/issues/3440#issuecomment-7497047495), [#6384](https://github.com/FirebirdSQL/firebird/issues/6384#issuecomment-7497048095)

## #9418 (links the firebird-qa tests)

The three firebird-qa tests are up as their own pull requests: FirebirdSQL/firebird-qa#57 (`core_3060`, #3440), FirebirdSQL/firebird-qa#58 (`core_4844`, #5140) and FirebirdSQL/firebird-qa#59 (`core_6135`, #6384). Each fails on master and passes with this change, so they should go in after it.

Prepared with help from Claude (AI); I reviewed it.

Posted 2026-12-07: [comment](https://github.com/FirebirdSQL/firebird/pull/9418#issuecomment-7497147652)

## Lean footprint proposal (for comment)

Posted 2026-12-08: [issue](https://github.com/FirebirdSQL/firebird/issues/9419), body as `proposals/lean-footprint/ISSUE.md`. No build work until the developers answer.

## #9280 (reply to Vlad)

Text in `fixes/parallel-index-session-settings/wider/REPLY.md` (below its `---`), closing with our intent: a separate issue with a firebird-qa test, then a fixing PR; asks Vlad which direction.

Posted 2026-12-08: [comment](https://github.com/FirebirdSQL/firebird/issues/9280#issuecomment-7511912794)

## Session-dependent expression index keys (#9420)

Text in `fixes/parallel-index-session-settings/wider/ISSUE.md`. Test on firebird-qa `fix/session-index-test` (`6c12abc4`), red on master through firebird-qa (index 1, natural 2, both cases). Posted 2026-12-08 as [#9420](https://github.com/FirebirdSQL/firebird/issues/9420) on Andre's word; test renamed `gh_9420_test.py`.

## #724 (reply to hvlad's CORE-2672 pointer)

Thank you, that's the one I missed. CORE-2672 (`789b069820`, 2009) is the commit I couldn't find for the drop from the 10-20x in the report. What's left is the growth inside one transaction - 1.35 s, 3.39 s, 5.52 s for three updates of the same 500,000 rows on master. Is that expected from the undo log, or is it worth an issue of its own?

Prepared with help from Claude (AI); I reviewed it.

Posted 2026-12-20 on Andre's "post it": [comment](https://github.com/FirebirdSQL/firebird/issues/724#issuecomment-7886418395)

## #9443 - posted 2026-12-27

https://github.com/FirebirdSQL/firebird/issues/9443#issuecomment-8124297421 (PR #9530, qa#77). Text: fixes/unimplemented-packaged-function/COMMENT.md
