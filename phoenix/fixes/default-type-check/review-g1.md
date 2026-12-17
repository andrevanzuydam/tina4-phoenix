# Review g1 - fix/gh-1497 (default type check)

Patch: `d7b01a056c` + `15281c8eca` on base `b84db08316`, read from
`/private/tmp/claude-501/s/708443145185/scratchpad/gh1497.diff` and the tree at
`/Users/mac/projects/phoenix-slots/dcc-fix`.

Builds:

- **master** - `/Users/mac/projects/phoenix-engines/ovl-m`, embedded.
- **patch** - `/Users/mac/projects/phoenix-slots/dcc-fix/gen/Release/firebird`, engine
  rebuilt 2026-12-17 11:34, after both commits (11:33).

Every script below ran through `rev1497/run.sh <m|p> <file> [charset]`: a fresh dialect 3
database, default character set UTF8, connection charset UTF8 unless named. Dialect 1 runs
used `rev1497/run1.sh`. Scripts are under
`/private/tmp/claude-501/s/708443145185/scratchpad/rev1497/`. Error output is trimmed to the
lines that matter.

The idea is sound and most paths behave. The way it converts numeric literals isn't the way
the engine converts them, though, so valid DDL gets refused.

---

## 1. Blocker - numeric literals held as text are converted differently from the engine, so valid defaults are refused

When DSQL holds a numeric literal as text (`litNumStringLength` set: double, decimal and
INT128 literals), `checkDefaultValue()` moves that text straight into the target with
`MOV_move`. The engine never does that. `LiteralNode::parse` (ExprNodes.cpp ~7737) first
turns the text into the literal's own type with `CVT_get_numeric()` (double, Decimal128,
Int128 or a scaled int), and only then is that value moved to the column. Converting the
text straight into an exact numeric counts every digit as significant. So a long fraction
or a large mantissa with an exponent overflows, even though the value fits.

Measured (t2.sql, t3.sql, t7.sql, t8.sql, t10.sql):

| DDL | master: insert/call | patch: DDL |
|---|---|---|
| `numeric(9,2) default 0.333333333333333333333` (dialect 3) | inserts `0.33` | refused, numeric value is out of range |
| `int default 1.0000000000000000000001` (dialect 3) | inserts `1` | refused, out of range |
| `int default 1.00000000000000000000000001e0` | inserts `1` | refused, out of range |
| `bigint default 12345678901234567890e-5` | inserts `123456789012346` | refused, out of range |
| procedure `(a bigint = 12345678901234567890e-5)` | returns `123456789012346` | refused, out of range |
| dialect 1: `int default 12345678901234567890e-15` | inserts `12346` | refused, out of range |
| dialect 1: `numeric(9,2) default 0.333333333333333333333` | inserts `0.33` | refused, out of range |

The first row is a plausible default ("a third"), not a corner case. Every row is
accepted today, is still valid, and is now refused.

The same mismatch also gives wrong answers in the other direction, and changes error texts
(see finding 5). `varchar(5) default 1.5e0` passes the patch's check, because the text
`1.5e0` fits. Master's insert fails with "expected length 5, actual 17", because the engine
renders the double as `1.500000000000000` (t11.sql, l3).

**Fix** - do what `LiteralNode::parse` does. Build the text with the sign (as now), call
`CVT_get_numeric()` into an aligned buffer to get the literal's dtype and scale, then
`MOV_move` that value into the target. That's the value the engine will move at insert
time, so the result and the error text both match. The separate `negate` branch for
non-text literals can stay as it is.

## 2. Should-fix - ALTER DOMAIN TYPE and ALTER COLUMN TYPE leave an existing default that no longer converts

The check only runs when a default is written. If the type changes under a default that's
already stored, the issue's bug comes back through that door (t6.sql):

```sql
create domain dc varchar(5) character set utf8 default 'é';
alter domain dc type varchar(5) character set ascii;      -- accepted on both
create table f1 (id int, x dc);
insert into f1(id) values (1);
-- both: Cannot transliterate character between character sets

create table f2 (id int, v varchar(5) character set utf8 default 'é');
alter table f2 alter v type varchar(5) character set ascii;  -- accepted on both
insert into f2(id) values (1);
-- both: Cannot transliterate character between character sets
```

`checkUpdate()` already refuses most narrowing changes (character to non-character, smaller
numeric, smaller scale - measured in t5.sql and t6.sql). A charset change is the one that
gets through. A full fix would re-check the domain's `RDB$DEFAULT_VALUE` after
`updateRdbFields()` in `AlterDomainNode::execute`, plus the column-level defaults of
columns that use the domain, and the column default in `AlterRelationNode::modifyField`
when its type changes. Parsing stored default BLR at DDL time is more work, so at the least
the PR should say this path isn't covered.

## 3. Should-fix - the PR text overstates two things

`PR.md` says "the DDL fails with the same error the insert would have raised" and "a blob
takes any string, as before".

- **Error text** - mostly true. Finding 5 lists the cases where it isn't.
- **Blobs** - true that the check skips them, but a text blob default can be just as broken
  as the `date default ''` in the issue, and it's still accepted (t11.sql):

```sql
create table l1 (id int, b blob sub_type text character set win1251 default 'é');
insert into l1(id) values (1);
-- both builds: Cannot transliterate character between character sets
create table l2 (id int, b blob sub_type text character set utf8 default x'FF');
insert into l2(id) values (1);
-- both builds: Malformed string
```

Either check text blobs (transliterate the literal into the blob's charset, without
creating a blob) or say in the PR that text blobs aren't checked.

## 4. Nit - PSQL local variables and sub-routine parameters aren't checked

Read in source: `DeclareVariableNode` (StmtNodes.cpp ~3244) and the sub-procedure and
sub-function parameters (`DeclareSubProcNode` / `DeclareSubFuncNode`, ~2734 and ~3062)
compile their defaults without the check. Measured (t7.sql):

```sql
create procedure p3 (a int = 1) as declare x date = ''; begin end   -- accepted on both
execute procedure p3;   -- both: conversion error from string ""
create procedure p4 as
  declare procedure sp (a date = '') as begin end
  declare function sf (a int = 'x') returns int as begin return a; end
begin end               -- accepted on both
```

A local variable's initial value is assigned every time the routine runs, so it fits the
issue less well than a column default does. I'd leave it out of this PR and say so in the
"Where it's checked" list.

## 5. Nit - where the error isn't the one the insert raises

Measured (t2.sql, t3.sql):

| DDL | master insert error | patch DDL error |
|---|---|---|
| `int128 default 170141183460469231731687303715884105728` | Decimal float invalid operation | numeric value is out of range |
| `bigint default 0xFFFFFFFFFFFFFFFF` | Integer overflow | numeric value is out of range |
| `varchar(18) default 1.00000000000000000000e0` | expected length 18, actual 22 | expected length 18, actual 24 |

All three come from the text conversion in finding 1 and will go away with its fix.

Two smaller points about the message:

- **No column name** - with twenty columns, "conversion error from string "abc"" doesn't
  say which one is wrong. The insert error doesn't either, but at DDL time the name is to
  hand (`field->fld_name`, the parameter name, the domain name). Adding it would be a real
  improvement over the insert.
- **Routines have a different shape** - the procedure and function errors come out of
  `dsqlPass` as `CREATE PROCEDURE "PUBLIC"."P1" failed / conversion error ...`, without
  "unsuccessful metadata update" first. Tables and domains include it. That matches other
  `dsqlPass` errors such as "defaults must be last", so it's consistent with the code
  around it. Just don't let a QA test pin the table shape for routines.

## 6. Nit - the scratch buffer isn't aligned for the types written into it

Read in source: `HalfStaticArray<UCHAR, 128>` defaults its `AlignT` to `UCHAR`
(array.h:715), so the buffer only has byte alignment. `MOV_move` then writes `double`,
`SINT64`, `Int128`, `Decimal128` and timestamp structures through typed pointers.
That's a theory, not a crash I've seen: it's harmless on arm64 and normally on x86-64. A
compiler is still free to use aligned 16-byte stores for `Int128`. Use
`HalfStaticArray<UCHAR, 128, Int128>` (or the same thing with `Decimal128` / `double`) and
the question goes away. The buffer for finding 1's `CVT_get_numeric()` step needs the same
treatment.

## 7. Nit - say the compatibility change plainly in the release note

A metadata script extracted with `isql -x` from an existing database that holds an unused
bad default won't replay any more. That's the intended change, but it's the visible one
for users, and gbak doesn't hit it. Measured: a database built on master with
`date default ''`, `smallint default 'foo'` and a procedure parameter `date = 'x'`, backed
up with master's gbak and restored with the patch's gbak - exit 0, the default source still
reads `default ''`, and the insert fails as it does on master. `ALTER TABLE` on other
columns of the restored table works.

No On-Disk Structure (ODS) or system-table change, so nothing for an upgrade to do (read in
source).

## 8. Nit - style

- **Thread data** - `checkDefaultValue(JRD_get_thread_data(), ...)` appears twice in
  `dsqlPass`. A local `thread_db* tdbb = JRD_get_thread_data();` at the top of the loop
  reads the way the neighbouring code does.
- **Silent returns** - the `MIN_SLONG` / `MIN_SINT64` cases skip the check without a
  comment saying why (the parser has already produced the negated value). One line saying
  that would help the next reader.
- **`defineDefault` signature** - taking `const dsc&` in place of the unused `dsql_fld*`
  is fine.

---

## What I checked that holds

Each one was measured on both builds. The patch refuses at DDL exactly what master refuses
at insert, with the same error text plus the DDL prefix, and accepts the rest:

- **Issue cases** - `date default ''`, `boolean default 1`, `varchar(3) default 'abcd'`,
  `smallint default -32769`, `int default 0x80000000`, `float default 1e39`,
  `decfloat(16) default 1e400` (t1.sql, t3.sql).
- **Date words** - `'TODAY'`, `'NOW'`, `'tomorrow'` into DATE, TIME and TIMESTAMP,
  accepted (t1.sql).
- **Negative edges** - `smallint -32768`, `-32768.4`, `int -2147483648`,
  `bigint -9223372036854775808`, `-0x8000000000000000`, INT128 minimum, `-1e400` into
  `decfloat(34)`, `-0e0`, `-0.0`, rounding of `-2.5`, all accepted with master's values;
  `-32768.6` refused as master's insert does (t3.sql).
- **Charsets** - introducers (`_win1252 x'E9'`, `_octets '2020-01-01'`), hex into OCTETS
  and UTF8, malformed UTF8, characters missing from WIN1251 and ASCII, a UTF8 multi-byte
  length check, CHARACTER SET NONE, trailing blanks, and a NONE connection. All match
  master's insert (t4.sql, t9.sql).
- **Domains** - CREATE DOMAIN, ALTER DOMAIN SET DEFAULT, SET DEFAULT combined with TYPE in
  both orders (checked against the new type), a domain with COLLATE, and a column on a
  domain (t5.sql, t6.sql).
- **Columns** - ALTER TABLE ADD, ALTER COLUMN SET DEFAULT (t5.sql).
- **Routines** - procedure, function, package header, `TYPE OF COLUMN` parameter (t7.sql).
- **Dialect 1** - `date default ""` (TIMESTAMP) refused as master's insert would;
  `numeric(18,0) default 99999999999999999999` accepted (t8.sql).
- **Restore** - see finding 7.

---

**Verdict: merge after fixes** - finding 1 must be fixed first (a small, local change to
`checkDefaultValue()`), with a test row for each of its table rows. Finding 2 needs either a
fix or a line in the PR, and so does finding 3.
