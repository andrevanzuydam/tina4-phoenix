# Pull request - posted 2026-12-18 as https://github.com/FirebirdSQL/firebird/pull/9470

**Title:** Fix #1497 - DDL accepts default '' for a date type
**From:** one squashed commit of `fix/gh-1497` on `b84db08316`, on a fresh branch `fix/gh-1497-pr2` (`87e6721236`) **into** `FirebirdSQL/firebird:master`

**Squash commit message:**

```
Fix #1497 - DDL accepts default '' for a date type

A literal DEFAULT is now converted to the type of its column, domain or
parameter when it's defined, and a value the type can't hold fails the DDL
with the error the INSERT or call would raise. Numeric literals DSQL keeps
as text go through CVT_get_numeric() first, as LiteralNode::parse does.
CREATE TABLE checks a column default at once; ALTER TABLE checks each new
default after its last clause, against the column's final type, so a later
clause may change, rename or drop the column. Array columns aren't checked.
Also fixes #4455.
```
**Template:** the project's AI skill for issues and PRs (https://firebirdsql.org/en/ai-skill-issues-prs/), ASD-STE100.

---

### Summary

Fixes #1497. Also fixes #4455, its closed duplicate.

The DDL now converts a constant DEFAULT to the type of its column, domain or parameter. If the conversion fails, the DDL fails with the error that the INSERT or the call would raise. Before, the DDL was accepted and each later INSERT or call that used the default failed.

```sql
create table t (id int, fromdate date default '');
-- before: accepted, then "insert into t (id) values (1)" fails with conversion error from string ""
-- after:  the CREATE TABLE fails with conversion error from string ""
```

### Cause

The engine stores a DEFAULT as written. It converts the value only when an INSERT or a routine call uses the default. No step converts the value when the DDL defines it.

### Change

- `checkDefaultValue()` in `DdlNodes.epp` moves a literal default into a scratch value of the target's descriptor with `MOV_move`. A literal with a leading minus is also checked.
- A numeric literal that DSQL keeps as text goes through `CVT_get_numeric()` first, as `LiteralNode::parse` does. Thus the check and its error are the same as at INSERT time: `numeric(9,2) default 0.333333333333333333333` stays valid.
- The check runs for:
  - `CREATE TABLE`, `ALTER TABLE ADD` and `ALTER TABLE ALTER ... SET DEFAULT`, including columns based on a domain;
  - `CREATE DOMAIN` and `ALTER DOMAIN ... SET DEFAULT`, against the type that the domain has after the statement;
  - procedure and function parameters, packaged ones included.
- `CREATE TABLE` checks a column default immediately. `ALTER TABLE` records each new column default and checks it after the last clause, against the final type of the column. Thus a later clause in the same statement can change the type, rename the column, drop it or replace the default. `RelationNode::defineDefault()` keeps its arguments and gives the default to the new `checkFieldDefault()`.
- An array column is not checked. Master does not convert a default to the element type, and an INSERT that uses any default of an array column fails.

The check does not include:

- context variables such as `CURRENT_USER`, and date words such as `'NOW'` and `'TODAY'`: their value depends on when the statement runs;
- text BLOB defaults, which can still fail at INSERT time (for example a character that the BLOB's character set does not have);
- an existing default after `ALTER DOMAIN ... TYPE` or `ALTER TABLE ALTER ... TYPE`: a change of character set can make the stored default invalid;
- PSQL local variables and the parameters of sub-procedures and sub-functions.

Each of these items fails the same way on master. A different change can add them.

Rejected alternatives:

- Convert the literal text directly into the target. That counts every digit as significant, so it refuses valid defaults such as `numeric(9,2) default 0.333333333333333333333`.
- In `ALTER TABLE`, check each default when its clause runs. Then `alter c set default 'xx', alter c type varchar(2)` on a `varchar(1)` column fails, but master accepts it.

The independent reviews found both problems in earlier versions.

### Tests

- Verified on: macOS arm64, embedded and SuperServer, `UA-T6.0.0.2575 Firebird 6.0 Initial` (snapshot of 2026-12-15, master `b84db08316`), with and without the change.
- Result: Before (FAIL) → After (OK).
  - [`test.py`](https://github.com/andrevanzuydam/tina4-phoenix/blob/phoenix/phoenix/fixes/default-type-check/test.py), 83 statements: 27 bad defaults, 39 valid DDL statements, and 17 INSERTs or calls that use the defaults. Master accepts all 27 bad defaults. With the change, all 83 statements give the expected result. The bad defaults include a wrong type, an out-of-range value and a value that is too long, in each place that the check covers. The controls include:
    - the date words, `-32768` into `SMALLINT` and rounding into `NUMERIC`;
    - long fractions and a mantissa with an exponent;
    - BLOBs, `BOOLEAN`, `USER`, `INT128` and `DECFLOAT`;
    - `ALTER TABLE` statements with more than one clause on the same column, and array columns.

    The review compared the full error texts with master's INSERT for each kind of failure, and they are the same.
  - firebird-qa: new test `core_1075_test.py` on [andrevanzuydam/firebird-qa:fix/core-1075](https://github.com/andrevanzuydam/firebird-qa/blob/fix/core-1075/tests/bugs/core_1075_test.py). It fails on master and passes with the change. The full firebird-qa suite, run on the same firebird-qa tree for both builds, has 122 failures on master and 123 with the change. The two tests below are the only tests that fail with the change and not on master. Of the 169 tests that define a DEFAULT, only those two tests give a different result.
  - Two existing firebird-qa tests define a default that their type cannot hold. Each has an update on its own branch, and each update passes on master and with the change:
    - `core_1842` checks that a DATE default is not evaluated when the INSERT gives a value. It used `DEFAULT 0`, which the change refuses. The update uses `DEFAULT USER`, which every version accepts and which a DATE cannot store ([fix/core-1842-default-user](https://github.com/andrevanzuydam/firebird-qa/tree/fix/core-1842-default-user)).
    - `functional/gtcs/test_dsql_domain_06`: the ISO8859_1 defaults used WIN1252 letters. The update uses Latin-1 letters ([fix/gtcs-domain-06-latin1](https://github.com/andrevanzuydam/firebird-qa/tree/fix/gtcs-domain-06-latin1)).
  - Debug build: macOS arm64 with `--enable-developer`, with the change at `adb45ac4c9`. The 83 statements and the qa script run in a UTF8 database with no assertion in `firebird.log`. An earlier version also ran on a Linux arm64 debug build, for master and the change, with no assertion.
  - Fork CI: every job passes on the squashed commit, Linux, macOS, Windows and Android included ([run 50073725466](https://github.com/andrevanzuydam/tina4-phoenix/actions/runs/50073725466)).
- All released versions have the bug: `LI-V3.0.14.33856`, `LI-V4.0.7.3271` and `LI-V5.0.4.1812` accept `date default ''` and refuse the INSERT.

### Compatibility

- No change to ODS, BLR, API, configuration or plugins.
- Replication: the result of the DDL can depend on the session's DECFLOAT traps (next item). Hypothesis, not tested on a replica: the replica applies DDL without the primary's traps, so it can refuse a DDL that the primary accepted.
- gbak restores a database that has a bad default: it writes the stored default and does not use this DDL. Measured: a backup from master restores with the change, and the INSERT then fails as on master.
- A metadata script that defines a bad default fails with the change, even if nothing uses that default. This includes a script that `isql -x` extracts from an older database.
- The check uses the settings of the DDL session, as an INSERT uses its own session's settings. For example, with DECFLOAT traps off, `decfloat(16) default 1e400` is accepted.
- An error does not name the column or parameter. The INSERT error on master does not name it either.
- A package body that repeats a default of its header now fails with the conversion error. Master fails the same statement with a different error.
- For a procedure, function or package parameter, the error comes when the statement is prepared. Thus it does not start with "unsuccessful metadata update", the same as the other prepare-time errors of these statements.

### Documentation

Not necessary. The release notes can mention the compatibility item for metadata scripts.

### Backport

None proposed. The change refuses DDL that released versions accept.

---
This PR was prepared with AI help. I reviewed all changes and ran the tests. I take responsibility for this contribution and welcome constructive critique during the review process.
