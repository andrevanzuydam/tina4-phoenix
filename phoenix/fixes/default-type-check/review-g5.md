# Review g5 - checking literal DEFAULT values at DDL time (#1497, #4455)

Patch: `fix/gh-1497` at 2e91c5d5c4 on b84db08316 (six commits), read from
`/private/tmp/claude-501/s/708443145185/scratchpad/gh1497-r5.diff`. The tree's `src/` diff
matches that file line for line. The engine (`plugins/libEngine14.dylib`, 12:20:44) and
`DdlNodes.o` (12:20:44) were built after the last source edit (`DdlNodes.epp`, 12:20:12).

Builds, both embedded:

- **master** - `/Users/mac/projects/phoenix-engines/ovl-m`
- **patch** - `/Users/mac/projects/phoenix-slots/dcc-fix/gen/Release/firebird`

Scripts and outputs are in `/private/tmp/claude-501/s/708443145185/scratchpad/rev1497e/`.
`run.sh <m|p> <file> [charset]` makes a fresh dialect 3 database (character set NONE unless
given), `run1.sh` the dialect 1 version, and `both.sh <file>` runs both builds and writes
`<file>.diff`. The patch's `test.py` passes on the patch build: 83 passed, 0 failed.

The code is in good shape. Every blocker and should-fix from g1 to g4 is fixed in the code,
and I found no new correctness bug. What's left is evidence and PR text: the debug-build
and full firebird-qa runs are from older commits, and the PR doesn't say that two existing
firebird-qa tests change.

---

## 1. Should-fix - the debug and firebird-qa evidence predates this commit

- **Debug build.** PR.md says the Linux debug build ran "the 83 statements and the qa
  script with no assertion". `debug-2026-12-17/summary.log` opens with
  `e913a61212 Check ALTER TABLE defaults once all clauses are done`, the commit before
  this one. The array skip and the `checkFieldDefault()` split in 2e91c5d5c4 never ran
  under `--enable-developer`. The run's `cases` script is an isql version in a UTF8
  database, with 29 expected failures on the patch, so "83 statements" isn't what it ran
  either.
- **Full firebird-qa suite.** `qa-2026-12-05.md` covers `74f9a299db` and `f353324c16`,
  both before the ALTER TABLE deferral and the array skip. Read in source, the later commits
  only accept more DDL than f353324c16 did. That's a theory until the suite runs again on
  2e91c5d5c4, and the release gate wants that run anyway.
- **Placeholders.** `QA_LINE` and `CI_LINE` are still open in PR.md.

**Fix:** re-run the debug build and the full suite on the final commit, then fill in the
lines with that commit's hash.

## 2. Should-fix - PR.md doesn't mention the two firebird-qa tests the fix changes

`qa-2026-12-05.md` shows `core_1842` (`DATE DEFAULT 0`) and `gtcs/test_dsql_domain_06`
(WIN1252 letters in an ISO8859_1 domain default) fail with the fix. They're updated on
firebird-qa `fix/default-type-check` (`4e220e59`). The PR names only the new test on
`fix/core-1075-test`, a separate branch that doesn't carry those two changes
(`git diff --stat master...fix/core-1075-test` vs `...fix/default-type-check`). A
maintainer who runs the suite with only the new test will see two red tests and no
explanation. Name both changes under Tests, and send them with the new test in one
firebird-qa PR, or in two linked PRs.

## 3. Nit - the negate branch's comment is wrong for 6.0, and its guards can't fire

```cpp
// ... A hex literal
// can be the minimum of its type, and negating that overflows, so it's left to the engine.
```

Read in source: in 6.0 the lexer builds hex literals unsigned through `Int128`
(Parser.cpp ~927-948). `0x8000000000000000` comes out as `LIMIT64_INT`, so
`-0x8000000000000000` is a plain `MAKE_const_sint64(MIN_SINT64)` and not a NegateNode.
`scaledNumber.hex` is never set to true, so the hex branch of `ul_numeric_constant` that
wraps a negative value in a NegateNode is dead. `NUMBER32BIT` and `NUMBER64BIT` are never
negative, so `MIN_SLONG` and `MIN_SINT64` can't reach either `return`. Measured (`p2.sql`):
`bigint default -0x80000000` stores -2147483648 on both builds, so `0x80000000` is
positive. `int default -0x8000000000000000` is refused on the patch with "numeric value is
out of range", the same as master's insert. That only works because no NegateNode is
involved.

Either drop the two guards or keep them as cheap insurance with a comment that says so.
"A hex literal can be the minimum" describes 5.0's lexer, not this one. The g3 tidy-up
(read the dtype before `EVL_make_value()`) still applies.

## 4. Nit - the qa test leaves out the ALTER TABLE rule

`core_1075_test.py` covers one clause per statement. The deferred check is the biggest and
newest part of the patch, and the qa test has no statement where a later clause matters.
Add one control and one refusal, both with an explicit character set so master's UTF8 size
bug (g3 note B) stays out of the way:

```sql
create table t_alt (id int, v varchar(1) character set ascii, d date);
alter table t_alt alter v set default 'xx', alter v type varchar(2) character set ascii;  -- accepted
alter table t_alt alter d set default '', alter d type date;                              -- refused
```

## 5. Nit - `test.py` carries a stale comment and still has no UTF8 variant

- Line 97: "a later clause of the same ALTER TABLE changes the type, so the default is
  left to it" describes the round-2 look-ahead. Now the default is checked against the
  final type.
- g3 finding 5 is still open: `default-then-type` only passes because the test database is
  NONE. A row with `character set utf8` on both sides would show the rule holds there too.
- g4 measured a rename swap that ends valid (`r1`, accepted). It isn't a row yet, and it's
  the case the name-following code exists for.

## 6. Nit - carried over, still open

- **Package body error** (g3 finding 4), re-measured (`pk.sql`): a body that repeats a
  header default as `a int = 'x'` now gets "conversion error from string "x"" in place of
  master's "Default values for parameters are not allowed in the definition of a
  previously declared packaged procedure". The statement fails on both builds.
- **No column name** in the deferred ALTER TABLE error (g4 finding 4).
- Neither is in the PR. One line each under Compatibility would cover them.

## 7. Nit - style

- `// an array's default is checked against no element type` appears twice and reads
  oddly. Something like `// an array column's default isn't converted to its element type,
  as INSERT never does` says why.
- The parameter loop is the same ten lines in `CreateAlterFunctionNode::dsqlPass` and
  `CreateAlterProcedureNode::dsqlPass`. The `DSC_make_descriptor(...FLD...)` block now
  appears three times (modifyField, ALTER DOMAIN, the deferred check). A small helper for
  each would do, but it matches how the neighbouring code already repeats itself.
- Tabs, braces on their own lines, naming and `{}` on a ctor all match the surrounding code.

---

## What I checked that holds

Measured on both builds unless marked as read in source.

- **Earlier blockers and should-fixes:**
  - g1 #1 (text-held numerics) - the long-fraction, mantissa and parameter rows pass in
    `test.py`.
  - g2 #1 and g3 #1/#2 (ALTER TABLE order) - covered by the deferral and the `test.py`
    rows.
  - g2 #2 (prepare warnings) - dialect 1 `wp` keeps "DATE data type is now called
    TIMESTAMP" (`w1.sql`).
  - g4 #1 (arrays) - see below.
  - g1 #2/#3 and g4 #2 (PR text) - the "does not include" list and the "runs for" list
    now match the code.
  - g4 #5 - the final lookup compiles its request once.
- **Arrays** (`p1.sql`): `int[3] default 'x'` and `varchar(1)[2] default 'xx'` in CREATE
  TABLE, an array domain column with a default, and ALTER TABLE ADD of both all behave as
  master (accepted). `create domain ... int[3] default` and `alter ... set default` on an
  array column give master's msg 225/226. A non-array ADD in the same script is still
  refused.
- **Schemas** (`p2.sql`): a column on `s2.dv` in a PUBLIC table, a table in `s2`, a
  `TYPE public.dv` change across schemas, and `set search_path to s2, public` with an
  unqualified ALTER and CREATE. Each one is refused or accepted against the right domain,
  and the final lookup's `RDB$FIELD_SOURCE_SCHEMA_NAME` join holds.
- **ADD ... NOT NULL on a table with rows** (`p3.sql`): `add c varchar(1) default 'xx' not
  null, alter c type varchar(2)` is accepted on both and the old row reads `xx`;
  `add d date default '' not null` fails on both with the same error, and the patch's carries
  the DDL prefix; `add e smallint default 32768 not null, alter e type int` is accepted on
  both.
- **Dialect 1 in ALTER TABLE** (`d1.sql`, `d2.sql`): text-held literals in the deferred
  path convert as the engine does. `varchar(3) default 12.5` gives the same odd
  "conversion error from string "12.5"" on the patch's DDL as on master's insert, through
  CREATE TABLE and ALTER SET DEFAULT.
- **Float and DECFLOAT overflow** (`n1.sql`): `double precision default 1e309`,
  `int default 1e309` and the same in a procedure parameter give master's insert errors.
  The procedure error comes through the `ThreadStatusGuard` intact.
- **UTF8 lengths in the deferred path** (`u1.sql`, UTF8 database): `'ab'` and `'éé'` into
  `varchar(1)` / `char(1) character set utf8` are refused by character count, not bytes.
  `'é'` is accepted.
- **Node reuse** (`reexec.py`): one prepared swap statement three times gives ok / refused /
  master's "does not exist" bug, the same as g4.
- **gbak and packages**: a master database with bad defaults in a package header, a
  function parameter and table columns backs up with master's gbak and restores with the
  patch's (exit 0). On the restored copy the calls fail as on master,
  `recreate package body` works, and `alter package` that repeats the bad header default is
  refused. That's the intended change.
- **The qa test** (`qa.sql` from `fix/core-1075-test`): on the patch, the output matches
  `expected_stdout` with the echo lines removed. Master runs it with 0 failed statements.
- **Read in source**: `checkFieldDefault()` always records in ALTER TABLE, so the
  `dsql_fld` handed in from `modifyField()` (name only, no type) never reaches
  `DsqlDescMaker::fromField()`. LTT ALTER takes `alterLocalTempTable()` before
  `deferredDefaults` is set and refuses DEFAULT there. `dropDeferredDefault()` removes at
  most one entry, and no clause sequence I can build leaves two entries with one name: ADD
  and SET DEFAULT replace, a rename moves the entry, and a rename onto a live name raises
  msg 205.

---

**Verdict: merge after fixes** - findings 1 and 2 (evidence on the final commit and the
two changed qa tests in the PR), then 3 to 7 as wanted. No code change is needed for
correctness.
