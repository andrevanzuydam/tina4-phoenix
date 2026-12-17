# Review g3 - checking literal DEFAULT values at DDL time (#1497, #4455)

Patch: `fix/gh-1497` at 7758529348 on b84db08316 (four commits), read from
`/private/tmp/claude-501/s/708443145185/scratchpad/gh1497-r3.diff`. The tree's `src/` diff
matches that file line for line.

Builds, both embedded:

- **master** - `/Users/mac/projects/phoenix-engines/ovl-m`
- **patch** - `/Users/mac/projects/phoenix-slots/dcc-fix/gen/Release/firebird`, engine built
  11:57, after the last source edit (11:56).

Scripts and outputs are in `/private/tmp/claude-501/s/708443145185/scratchpad/rev1497c/`.
`run.sh <m|p> <file>` makes a fresh dialect 3 database with default character set UTF8;
`run1.sh` is the dialect 1 version. The patch's own `test.py` passes on the patch build
(72/72).

The value conversion is right now. The g1 and g2 literal cases hold, and the prepare
warnings survive (below). What's left is the ALTER TABLE rule from round 2. It looks only
for a later TYPE clause, so it misses the other ways a later clause changes what the
default has to fit. Some statements that work today are refused, and the issue's own
`date default ''` still gets through one door.

---

## 1. Should-fix - a SET DEFAULT that a later clause makes moot is refused; master accepts it

Each statement below is accepted on master, and the column ends up valid. The patch refuses
it with "string right truncation / expected length 1, actual 2", because the default is
checked against the column's type at the time of its own clause (`a1s_05.sql`,
`a1s_06.sql`; table `r6` is `(id int, v varchar(1))`, `r7` has four `varchar(1)` columns):

| statement | master | patch |
|---|---|---|
| `alter table r6 add c varchar(1) default 'xx', alter c type varchar(2)` | accepted, insert gives `xx` | refused |
| `alter table r7 alter w set default 'xx', drop w` | accepted | refused |
| `alter table r7 alter x set default 'xx', alter x set default 'x'` | accepted, default `'x'` | refused |
| `alter table r7 alter y set default 'xx', alter y drop default` | accepted, no default | refused |

The first row is the case g2 finding 1 asked about, reached through ADD and not ALTER:
`defineField()` checks right away and has no "later clause" look-ahead. The other three are
rare. They're still DDL that runs today, and a migration script can contain them.

For contrast, `alter z set default 'xx', alter z position 2` is refused on the patch and
accepted on master, and master's end state really is a bad default. That one is the fix
working.

## 2. Should-fix - a later TYPE clause turns the check off, even when the new type is no wider

Here the rule leaves the default unchecked. It doesn't check it against the type the later
clause sets. A TYPE clause to the same type therefore lets the issue's own case through
(`a1s_02.sql`, `f1.sql`):

```sql
create table r3 (id int, s smallint, d date);
alter table r3 alter s set default 99999, alter s type smallint;   -- accepted on both
alter table r3 alter d set default '', alter d type date;          -- accepted on both
insert into r3(id) values (1);
-- both: numeric value is out of range
```

ALTER DOMAIN doesn't have the gap. `alter domain dd set default '' type date` is refused on
the patch (conversion error from string ""), because that check runs after
`updateRdbFields()` against the final type. So ALTER TABLE and ALTER DOMAIN still disagree,
in a new way. This isn't a regression, because master accepts both, but the code comment
"it's left unchecked, as before" hides it, and the PR should say it.

The rule also matches renamed columns by name. A rename between the clauses breaks that
(see note A on the crash this runs into). A swap (`alter a to z, alter b to a, alter a type ...`)
would point the look-ahead at the wrong column. I couldn't get a swap past master's own
length check (`a1s_04.sql`, refused the same on both), so that one is a theory.

**Fix for 1 and 2:** drop the look-ahead and check once, after the clause loop in
`AlterRelationNode::execute`. As each SET DEFAULT or ADD ... DEFAULT runs, record the
column's `RDB$FIELD_ID` and the passed default node. After the last clause, re-read
RFR+FLD for each recorded id that still exists and still has a local default, and run
`checkDefaultValue()` against its final `DSC_make_descriptor()`. The field id survives a
rename, a dropped column falls out, and a second SET DEFAULT or a DROP DEFAULT replaces or
removes the entry. That covers every row above and makes ALTER TABLE behave like ALTER
DOMAIN. If that's too much for this PR, keep the look-ahead, run the check against the
later clause's resolved type (not skip it), extend it to `defineField()` for ADD, and list
the remaining gaps in the PR.

## 3. Nit - the look-ahead counts clauses that don't change the type

`!otherClause->defaultValue && !otherClause->dropDefault` also matches DROP IDENTITY,
RESTART / SET INCREMENT / SET GENERATED, and the bare `computed by` form. All of them are
`AlterColTypeClause` too. Read in source and measured: none of them can let a default
through today. A column with a default can't be an identity column (msg 275), and a
computed column refuses SET DEFAULT (msg 233 / 249). `alter v set default 'xx', alter v restart`
fails on both builds with "Column V is not an identity column" (`c1.sql`). The real test is
"the clause has a data type": `otherClause->field->dtype != dtype_unknown && !otherClause->computed`,
or whatever fix 2 lands on. It goes away with the deferred check.

## 4. Nit - a package body that repeats a default now gets a different error

```sql
create package pk as begin procedure p(a int = 1); end
create package body pk as begin procedure p(a int = 'x') as begin end end
```

Master: "Default values for parameters are not allowed in the definition of a previously
declared packaged procedure". Patch: "conversion error from string "x"" (`c2.sql`). The
statement fails on both. The patch's check runs in `dsqlPass()`, before the package body
compares the routine to its header, so the more useful error is hidden. A body default
that converts (`a int = 2`) still gets master's message. Skipping the check for a body
routine that's declared in the header would keep master's message, but that may not be
worth the code. Mention it if a QA test pins master's text.

## 5. Nit - `test.py` only shows the default-then-type case in a NONE database

`default-then-type` (`alter table host2 alter v set default 'xx', alter v type varchar(2)`)
passes because `create_database()` gives the test database character set NONE. In a UTF8
database the same statement fails on **both** builds with "New size specified for column
"V" must be at least 4 characters" (`b1.sql`, table `q3`). That's a master bug (note B),
not the patch's. Still, the row only proves the rule under NONE. Add a variant with an
explicit `character set utf8` on both sides. That passes on both builds (`b1.sql`, table
`q4`).

## 6. Nit - small things in `checkDefaultValue()`

- **Negate branch:** `EVL_make_value()` runs before the dtype switch. Every type except
  long and int64 returns straight after, so read the dtype from `literal->litDesc` first.
  NegateNode only folds numeric literals (`NegateNode::genBlr`), and the grammar refuses
  `default -'abc'` (`c1.sql`), so this is tidying, not a bug. g2 finding 3, that the
  `MIN_SLONG` arm can't trigger, still applies.
- **Comment:** "as before" in the look-ahead comment describes the change, not the code.
  Upstream comments say what the code does.
- **Commits:** squash to one "Fix #1497 - ..." (g2 finding 8, still open: four commits now).

---

## What I checked that holds

- **Prepare warnings (g2 finding 2):** dialect 1,
  `create procedure wp (d date = '2020-01-01', n double precision = 99999999999999999999)`
  now keeps "DATE data type is now called TIMESTAMP", as master does. So do six more
  string-to-number and number-to-string parameter defaults (`d1.sql`, `d2.sql`). Only
  `n int = '12345678901234567'` changes: refused at DDL with "numeric value is out of
  range", which is the intended result, and the warning still follows it.
- **CREATE DOMAIN with `domainValue` (g2 finding 5):** `domainValue` is set from the same
  resolved `type` a few lines above and isn't touched before the default is passed. Right.
- **ALTER COLUMN and ALTER DOMAIN targets:** `DSC_make_descriptor()` adds the 2-byte
  prefix for VARCHAR (read in source). A default that exactly fills `varchar(3) character set ascii`
  or `char(3)` is accepted. `'éé'` into `varchar(2) character set utf8` (with and without
  `collate unicode_ci`) is accepted and `'ééé'` is refused, through both ALTER TABLE SET
  DEFAULT and ALTER DOMAIN SET DEFAULT. Master stores `'ééé'` and the insert fails
  (`e1.sql`).
- **Later TYPE to a domain:** `alter v set default 'xx', alter v type dv2` (dv2 is
  varchar(2)) is accepted on both, and the insert gives `xx` (`a1s_07.sql`).
- **Paths that can't carry a default:** local temporary tables refuse DEFAULT
  (`validateLttColumnClause`), array domains refuse SET DEFAULT (msg 226), and views
  can't be altered with ALTER TABLE (`c1.sql`). None of them needs the check.
- **Routines:** `TYPE OF COLUMN` parameter, package header function, and DDL run through
  EXECUTE STATEMENT inside EXECUTE BLOCK are all refused the same way (`c1.sql`, `c2.sql`).

## Side notes - master bugs found on the way (not the patch's)

- **A. Crash:** `create table q5 (id int, v varchar(1)); alter table q5 alter v to v2, alter v2 type varchar(2);`
  segfaults isql (exit 139) on master **and** on the patch, embedded (`b2.sql`, `b3.sql`).
  With a SET DEFAULT in front, the patch refuses the default first and never gets to the
  crash. I found nothing about it in the phoenix records. It's worth a screen of its own.
- **B. Wrong size error:** in a UTF8 database,
  `alter table q3 alter v set default 'x', alter v type varchar(2)` (v is varchar(1)) fails
  on master with "must be at least 4 characters". The same TYPE clause alone, or after
  POSITION, works (`b1.sql`). The same error shows up after a rename (`a1s_01.sql`).

---

**Verdict: merge after fixes** - findings 1 and 2 (one fix covers both: check after the
last clause), then 3 to 6 as wanted.
