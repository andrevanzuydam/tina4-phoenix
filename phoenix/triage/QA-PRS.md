# firebird-qa pull requests - one per test

One PR per test on FirebirdSQL/firebird-qa (Andre, 2026-12-07), opened only after the test is proven green on master and red on the release before the fix. Tests tied to an open engine fix wait for it (core_3559 / #1361, core_3165 / #9415, core_2970 / #9412). After the PR is up, the issue's follow-up links it.

## Template

**Title:** Add test for #<n> (CORE-<m>): <short what>

> Adds `tests/bugs/<file>` for FirebirdSQL/firebird#<n>, which has no test yet.
>
> - **Checks:** <one line: what the test runs and expects>.
> - **Fixed by:** `<hash>` <subject>, first released in <version>.
> - **Measured:** passes on master (<build>) through firebird-qa; <red on the release before the fix, or why no older build could be run>.
>
> Prepared with help from Claude (AI); I reviewed it and ran the tests.

## First one: core_3522_test.py (#3879) - posted 2026-12-07 as [firebird-qa#47](https://github.com/FirebirdSQL/firebird-qa/pull/47)

**Title:** Add test for #3879 (CORE-3522): SIMILAR TO % with ?, *, + and {}

> Adds `tests/bugs/core_3522_test.py` for FirebirdSQL/firebird#3879, which has no test yet.
>
> - **Checks:** `'abc' similar to 'a%?'`, `'a%*'`, `'a%+'` and `'a%{1,2}'` are all refused with "Invalid SIMILAR TO pattern", with `'a%'` as a control.
> - **Fixed by:** `28e18749ff`, the reimplementation of SIMILAR TO on re2, first released in 4.0.0.
> - **Measured:** passes on master (6.0.0.2550) through firebird-qa; on 3.0.14 `'a%?'` still matches while the other three are refused, so the test is marked `>=4.0`.
>
> Prepared with help from Claude (AI); I reviewed it and ran the tests.
