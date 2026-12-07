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

## The nine from the close-out audit - posted 2026-12-07 on Andre's "Open as drafted"

### core_2855_test.py (#3240) - posted 2026-12-07 as [firebird-qa#48](https://github.com/FirebirdSQL/firebird-qa/pull/48)

**Title:** Add test for #3240 (CORE-2855): a chain of simple CASE computed columns

> Adds `tests/bugs/core_2855_test.py` for FirebirdSQL/firebird#3240, which has no test yet.
>
> - **Checks:** the reporter's six-level chain of simple-CASE computed columns can be created and read.
> - **Fixed by:** `bf77761d84` (asfernandes, 2011), first released in 3.0.0.
> - **Measured:** passes on master (6.0.0.2550) through firebird-qa and on 3.0.8; on 2.5.9 CREATE TABLE fails with "request size limit exceeded". The searched-CASE form still hits the limit on master and isn't covered.
>
> Prepared with help from Claude (AI); I reviewed it and ran the tests.

### core_1821_test.py (#2251) - posted 2026-12-07 as [firebird-qa#49](https://github.com/FirebirdSQL/firebird-qa/pull/49)

**Title:** Add test for #2251 (CORE-1821): blob parameters in a searched CASE

> Adds `tests/bugs/core_1821_test.py` for FirebirdSQL/firebird#2251, which has no test yet.
>
> - **Checks:** `set sqlda_display` + `planonly` describe both parameters as BLOB subtype 1, and the statement runs through EXECUTE STATEMENT with the values read back.
> - **Fixed by:** `828c4017be` "Refactored searched CASE.", first released in 3.0.0.
> - **Measured:** passes on master (6.0.0.2550) through firebird-qa and on 3.0.8; on 2.5.9 it fails with "Data type unknown" at prepare and inside EXECUTE STATEMENT.
>
> Prepared with help from Claude (AI); I reviewed it and ran the tests.

### core_0429_test.py (#774) - posted 2026-12-07 as [firebird-qa#50](https://github.com/FirebirdSQL/firebird-qa/pull/50)

**Title:** Add test for #774 (CORE-429): DROP/ADD column after backup and restore

> Adds `tests/bugs/core_0429_test.py` for FirebirdSQL/firebird#774, which has no test yet.
>
> - **Checks:** after a backup and restore, dropping and adding a column gives the new column a new implicit domain, not the old column's.
> - **Fixed by:** `07c631f366` "Fixed CORE-3461: DDL operations fail after backup/restore" (2.5 backport `843dfc2c49`), first released in 2.5.1.
> - **Measured:** passes on master (6.0.0.2550) through firebird-qa, and the same statements are green on 2.5.9; I couldn't show it red, as no build older than 2.5.1 runs here.
>
> Prepared with help from Claude (AI); I reviewed it and ran the tests.

### core_0467_test.py (#813) - posted 2026-12-07 as [firebird-qa#51](https://github.com/FirebirdSQL/firebird-qa/pull/51)

**Title:** Add test for #813 (CORE-467): the reporter's script

> Adds `tests/bugs/core_0467_test.py` for FirebirdSQL/firebird#813, which has no test yet.
>
> - **Checks:** the reporter's script, verbatim, in one isql session.
> - **Fixed by:** fixed on master (6.0) only; it still fails on 5.0.4.
> - **Measured:** passes on master (6.0.0.2550) through firebird-qa; on 5.0.4, 4.0.6 and 3.0.12 the insert of 'abc' fails with "string right truncation, expected length 2, actual 3", so the test is marked `>=6.0`.
>
> Prepared with help from Claude (AI); I reviewed it and ran the tests.

### core_0251_test.py (#582) - posted 2026-12-07 as [firebird-qa#52](https://github.com/FirebirdSQL/firebird-qa/pull/52)

**Title:** Add test for #582 (CORE-251): a parameter longer than the column it's compared with

> Adds `tests/bugs/core_0251_test.py` for FirebirdSQL/firebird#582, which has no test yet.
>
> - **Checks:** a client-sent parameter longer than the VARCHAR(10) column it's compared with returns rows instead of a truncation error (python_act, since isql can't bind parameters).
> - **Fixed by:** `11d5d59243` "Fix for #8082 by making engine to use user buffers directly (#8145)", 6.0 only.
> - **Measured:** passes on master (6.0.0.2550) through firebird-qa; on 5.0.4 the three long-parameter queries fail with "expected length 10, actual 13", so the test is marked `>=6.0`. The same comparison through PSQL EXECUTE STATEMENT still fails on master - that's #1361, and the test covers only the client path.
>
> Prepared with help from Claude (AI); I reviewed it and ran the tests.

### core_0882_test.py (#1275) - posted 2026-12-07 as [firebird-qa#53](https://github.com/FirebirdSQL/firebird-qa/pull/53)

**Title:** Add test for #1275 (CORE-882): revoking a privilege that wasn't granted

> Adds `tests/bugs/core_0882_test.py` for FirebirdSQL/firebird#1275, which has no test yet.
>
> - **Checks:** the reporter's grant/revoke sequence, then that the role is still granted.
> - **Fixed by:** `f9b7195280` "Fixed CORE-1083 - engine silently ignored attempt to revoke privilege", first released in 2.1.0.
> - **Measured:** passes on master (6.0.0.2550) through firebird-qa, and the same script is green on 2.5.9, 3.0.8 and 5.0.4; I couldn't show it red, as no build older than 2.1.0 runs here.
>
> Prepared with help from Claude (AI); I reviewed it and ran the tests.

### core_1858_test.py (#2288) - posted 2026-12-07 as [firebird-qa#54](https://github.com/FirebirdSQL/firebird-qa/pull/54)

**Title:** Add test for #2288 (CORE-1858): zero-length and quoted names

> Adds `tests/bugs/core_1858_test.py` for FirebirdSQL/firebird#2288, which has no test yet.
>
> - **Checks:** zero-length names are refused for a table, a view and a procedure, and names needing quotes are shown quoted.
> - **Fixed by:** `3b8491a0bf` "Reject zero length identifiers in the scanner" (first released in 3.0.0) and, for the quoting, `cea9f33e96` (6.0).
> - **Measured:** passes on master (6.0.0.2550) through firebird-qa; on 2.5.9 an empty name gives "Table  does not exist". Expected output differs for 3.x-5.x (unquoted names) and 6.0.
>
> Prepared with help from Claude (AI); I reviewed it and ran the tests.

### core_2035_test.py (#2472) - posted 2026-12-07 as [firebird-qa#55](https://github.com/FirebirdSQL/firebird-qa/pull/55)

**Title:** Add test for #2472 (CORE-2035): `isql -x` order for COMPUTED BY referencing another table

> Adds `tests/bugs/core_2035_test.py` for FirebirdSQL/firebird#2472, which has no test yet.
>
> - **Checks:** the metadata `isql -x` extracts replays into a fresh database, with ORDERS before ORDER_ITEMS.
> - **Fixed by:** `44cf5c717b`, first released in 3.0.0.
> - **Measured:** passes on master (6.0.0.2550) through firebird-qa, and the extract-and-replay is clean on 3.0.14, 4.0.7 and 5.0.4; on 2.5.9 the replay fails with "Table unknown ORDER_ITEMS".
>
> Prepared with help from Claude (AI); I reviewed it and ran the tests.

### core_2574_test.py (#2984) - posted 2026-12-07 as [firebird-qa#56](https://github.com/FirebirdSQL/firebird-qa/pull/56)

**Title:** Add test for #2984 (CORE-2574): altering the structure of a system table

> Adds `tests/bugs/core_2574_test.py` for FirebirdSQL/firebird#2984, which has no test yet.
>
> - **Checks:** SYSDBA can't add a foreign key to a monitoring table; the expected message per version.
> - **Fixed by:** `1a9830ebd6` "Do not let SYSDBA modify structure of system tables", first released in 3.0.0.
> - **Measured:** passes on master (6.0.0.2550) through firebird-qa; 3.0.14, 4.0.7 and 5.0.4 match the 5.x expectation; on 2.5.9 it's accepted up to 'persistent table "MON$STATEMENTS" cannot reference persistent table "T"'.
>
> Prepared with help from Claude (AI); I reviewed it and ran the tests.


## The view-domain three (with firebird#9418) - posted 2026-12-07 on Andre's "Open them"

Opened while #9418 is still open, so each body says it should wait for the fix. One branch per test, `fix/core-<m>-test`, cut from upstream master.

### core_3060_test.py (#3440) - posted 2026-12-07 as [firebird-qa#57](https://github.com/FirebirdSQL/firebird-qa/pull/57)

**Title:** Add test for #3440 (CORE-3060): ALTER VIEW of two related views in one transaction

> Adds `tests/bugs/core_3060_test.py` for FirebirdSQL/firebird#3440, which has no test yet.
>
> - **Checks:** the reporter's sequence (two related views altered to a placeholder and back, one transaction each) commits, and both views end up with their original definitions and dependencies.
> - **Fixed by:** FirebirdSQL/firebird#9418, not merged yet, so this should wait for it.
> - **Measured:** fails on master (6.0.0.2550, `427c899009`) with "cannot delete DOMAIN RDB$.., there are 1 dependencies" and passes with #9418 (`26c58918bc`) through firebird-qa. 3.0.14, 4.0.7 and 5.0.4 fail the same way, so the test is marked `>=6.0` until the fix is backported.
>
> Prepared with help from Claude (AI); I reviewed it and ran the tests.

### core_4844_test.py (#5140) - posted 2026-12-07 as [firebird-qa#58](https://github.com/FirebirdSQL/firebird-qa/pull/58)

**Title:** Add test for #5140 (CORE-4844): CREATE OR ALTER VIEW and an implicit domain shared by a view on a view

> Adds `tests/bugs/core_4844_test.py` for FirebirdSQL/firebird#5140, which has no test yet.
>
> - **Checks:** CREATE OR ALTER VIEW turns an expression column into a plain one (and a UNION column the same way) while a second view selects from it; the commit succeeds, reads through the second view work, and once the second view is altered too no implicit domain is left unused.
> - **Fixed by:** FirebirdSQL/firebird#9418, not merged yet, so this should wait for it.
> - **Measured:** fails on master (6.0.0.2550, `427c899009`) with "cannot delete DOMAIN RDB$.., there are 1 dependencies" and passes with #9418 (`26c58918bc`) through firebird-qa. Marked `>=6.0`.
>
> Prepared with help from Claude (AI); I reviewed it and ran the tests.

### core_6135_test.py (#6384) - posted 2026-12-07 as [firebird-qa#59](https://github.com/FirebirdSQL/firebird-qa/pull/59)

**Title:** Add test for #6384 (CORE-6135): ALTER COLUMN TYPE <domain> with views on views

> Adds `tests/bugs/core_6135_test.py` for FirebirdSQL/firebird#6384, which has no test yet.
>
> - **Checks:** the reporter's script with a BIGINT domain: ALTER COLUMN ... TYPE <domain> under two levels of views commits, both views use the new domain, a value wider than INTEGER reads through the top view, no implicit domain is left unused, and a procedure and a function reading the table still run in the same attachment.
> - **Fixed by:** FirebirdSQL/firebird#9418, not merged yet, so this should wait for it.
> - **Measured:** fails on master (6.0.0.2550, `427c899009`) with "cannot delete DOMAIN RDB$.., there are 1 dependencies" and passes with #9418 (`26c58918bc`) through firebird-qa. Marked `>=6.0`.
>
> Prepared with help from Claude (AI); I reviewed it and ran the tests.
