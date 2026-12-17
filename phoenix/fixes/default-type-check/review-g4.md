# Review g4 - checking literal DEFAULT values at DDL time (#1497, #4455)

Patch: `fix/gh-1497` at e913a61212 on b84db08316 (five commits), read from
`/private/tmp/claude-501/s/708443145185/scratchpad/gh1497-r4.diff`. The tree's `src/` diff
matches that file line for line, and the engine (`plugins/libEngine14.dylib`, 12:10) was
built after the last source edit (12:08).

Builds, both embedded:

- **master** - `/Users/mac/projects/phoenix-engines/ovl-m`
- **patch** - `/Users/mac/projects/phoenix-slots/dcc-fix/gen/Release/firebird`

Scripts and outputs are in `/private/tmp/claude-501/s/708443145185/scratchpad/rev1497d/`.
`run.sh <m|p> <file> [charset]` makes a fresh dialect 3 database, default character set NONE
unless given (NONE keeps g3's note B, the UTF8 size error on master, out of the way);
`both.sh <file>` runs both builds and writes `<file>.diff`. `reexec.py` and `reexec2.py`
run one prepared ALTER TABLE several times through firebird-driver. The patch's own
`test.py` passes on the patch build: 81 passed, 0 failed.

The deferred check does what it says. I ran every clause type of ALTER TABLE next to a
SET DEFAULT or ADD ... DEFAULT, renames in chains and swaps, drops and re-adds under the
same name, quoted and mixed-case names, domain columns with a collation override, GTTs,
and one prepared statement executed three times. In each case the patch accepts what ends
valid and refuses what ends with a default the column can't hold. What's left is outside
the new mechanism: arrays, the PR text, and small things.

---

## 1. Should-fix - array columns: the default is checked against the element type

`checkDefaultValue()` returns early for `target.dsc_dtype == dtype_array`, but no caller
ever hands it that. An array column keeps its element type in `dtype` and the array part
in `dimensions` (`DsqlDescMaker::fromField()` in make.cpp, read in source), and the final
ALTER TABLE check builds its target from `RDB$FIELD_TYPE` without looking at
`RDB$DIMENSIONS`. So the default is converted to one element (`t2.sql`, `t3.sql`,
`t6.sql`):

| statement | master | patch |
|---|---|---|
| `create table a1 (id int, arr int[3] default 1)` | accepted | accepted |
| `create table a2 (id int, arr int[3] default 'x')` | accepted | conversion error from string "x" |
| `create table ta (id int, c varchar(1)[3] default 'xx')` | accepted | string right truncation |
| `alter table q3 add arr2 int[3] default 'x'` | accepted | conversion error from string "x" |
| `alter table q3 add arr3 darr default 'x'` (darr is `int[3]`) | accepted | conversion error from string "x" |

On master every INSERT that uses any of these defaults fails with "Unsupported conversion
to target type ARRAY", `default 1` included (`t3.sql`). So no working table is lost. Still,
the patch refuses some with an error about the element type, accepts `default 1` that's
just as broken, and the guard it carries for arrays never fires.

CREATE DOMAIN and SET DEFAULT already refuse any array default ("Default value is not
allowed for array type", msg 225/226, both builds, `t6.sql`). Only CREATE TABLE and
ADD COLUMN let it through.

**Fix:** skip the check when `field->dimensions` is set in `defineField()` and when
`FLD.RDB$DIMENSIONS` is set in the final ALTER TABLE check, and drop the dead
`dtype_array` test. That keeps master's behaviour for arrays. Refusing array defaults in
CREATE TABLE and ADD the way domains do is a fair change, but a separate one.

## 2. Should-fix - PR.md describes the previous round

- Line 40 still lists "a column default in an `ALTER TABLE` statement that changes the
  type of the same column in a later clause ... the check does not run". It runs now, after
  the last clause, against the final type. Move it to the "runs for" list, and say there
  that ALTER TABLE checks each default once all its clauses are done, so a later TYPE,
  rename, DROP or DROP DEFAULT counts.
- Line 34 says `defineDefault()` takes the target in place of `dsql_fld*`. It also takes the
  column name now.
- "72 statements" is 81 now.

## 3. Nit - `defineDefault()` has a target and a name, and each caller uses only one

In ALTER TABLE `deferredDefaults` is always set, so the target that `modifyField()` passes
(`&origDom.dyn_dsc`) and the one `defineField()` builds with `DsqlDescMaker::fromField()`
are computed and thrown away. In CREATE TABLE the name is passed and never used. Both
callers pass `fieldName`, so the `fieldName == nullptr` case is dead too. A simpler shape:
`defineDefault()` returns the passed node (or takes an out pointer), and the caller decides -
CREATE TABLE checks it at once, ALTER TABLE records it. That also removes the node member
that only means something while `execute()` runs. (The member itself has a precedent:
`indexList` is per-execution state on the same node, so this isn't a blocker.)

## 4. Nit - the deferred error doesn't say which column

`alter table p2 alter a set default 'x', alter b set default 'yy', alter c set default 'z'`
fails with "string right truncation / expected length 1, actual 2" and nothing names B
(`t4.sql`). The INSERT on master gives the same text, so it matches the issue's rule. With
several defaults in one statement, though, the user has to guess. Fine to leave; worth
a line in the PR if a maintainer asks.

## 5. Nit - one request compile per deferred default

`AutoRequest request;` sits inside the `for (const auto& deferred : defaults)` loop, so
the FOR is compiled again for every entry. Declare it once above the loop; the handle can
be reused with new values. Few statements have more than two or three defaults, so this is
tidiness.

---

## What I checked that holds

All measured, both builds, outputs next to the scripts.

- **Each clause after a SET DEFAULT / ADD ... DEFAULT** (`t1.sql`, `t2.sql`, `t4.sql`):
  TYPE to a wider type (accepted, insert gives the default), TYPE to a domain (accepted /
  refused by the domain's length), TYPE from a domain to a built-in type (`t7.sql`),
  POSITION, SET NOT NULL, DROP NOT NULL, ADD CONSTRAINT UNIQUE / CHECK on the same column,
  COMPUTED BY on another column, RESTART and DROP IDENTITY on another column, SQL SECURITY,
  DISABLE PUBLICATION. Where the column ends too narrow the patch refuses and master stores
  the bad default; where it ends wide enough both accept and the insert gives the value.
  SET DEFAULT on an identity column still gets master's msg 275 first.
- **Several clauses on one column:** SET DEFAULT then DROP DEFAULT, then TYPE, then a
  new SET DEFAULT (`r11`): accepted, insert gives the last default. SET DEFAULT replaced by
  a later one, and SET DEFAULT then DROP DEFAULT on a domain column with its own default
  (`q4`): same result as master.
- **Renames:** a swap through a temporary name in both directions (`r1` accepted, `r2`
  refused with "expected length 1, actual 5", the column the default ended on); rename
  away and ADD under the old name with its own default (`r3`); DROP and re-ADD under the
  same name with and without a default (`r4`, `r5`); rename into a name just dropped,
  either way round (`n1`, `n2`); rename into a name freed by a rename, then SET DEFAULT on
  the moved column (`n3`); `drop if exists` of the old name after a rename (`r10`, the
  entry stays with the moved column); SET DEFAULT after a rename and DROP DEFAULT under the
  new name (`p1`). Master doesn't crash on SET DEFAULT after a rename; only TYPE after a
  rename does (g3 note A).
- **Case and quoting:** `"a"`, `A` and `"a b"` in one table (`q1`): SET DEFAULT on `"a"`
  and on `A` then DROP `A` leaves `"a"`'s entry alone; `"a b"` renamed to `"A B"` follows.
- **Collation override:** a `varchar(2) character set utf8` domain column with
  `collate unicode_ci`, and a built-in one with an explicit collation (`q2`): `'éé'`
  accepted, `'ééé'` refused. The final check reads the collation from RDB$FIELDS and not
  RDB$RELATION_FIELDS, but the conversion doesn't depend on it.
- **ADD IF NOT EXISTS:** on an existing column it adds no entry, so an earlier SET DEFAULT on
  that column is checked against the existing type (`t4.sql`).
- **RDB$ records from the same statement:** the final FOR runs on the statement's
  transaction and sees the new RDB$FIELDS record of a TYPE change, a new column and a
  renamed RDB$RELATION_FIELDS row (all of the above depend on it).
- **Temporary tables:** a GTT behaves like a table (`g1`). An LTT takes the
  `alterLocalTempTable()` path before `deferredDefaults` is set and refuses DEFAULT
  on ADD and CREATE; its SET DEFAULT fails on both builds with "MODIFY
  RDB$RELATION_FIELDS failed" (`t5.sql`), master's own message.
- **Node reuse:** one prepared `alter b set default 'xxxxx', alter b to tmp, alter a to b, alter tmp to a`
  executed three times (`reexec.py`): run 0 accepted on both; run 1 accepted on master
  (stores `'xxxxx'` on a `varchar(1)`) and refused on the patch, so the second execution
  gets a fresh list and checks again. The same ALTER three times through EXECUTE STATEMENT
  in an EXECUTE BLOCK loop is accepted on both. `AutoSetRestore` puts the pointer back on
  an exception too (read in source), and statements are per attachment, so another
  attachment can't see the list.
- **Node lifetime:** the recorded nodes come from `doDsqlPass()` in the statement's pool
  and the literal's text lives in the same pool (read in source); the check runs inside the
  same `execute()`.
- **DDL triggers:** a BEFORE ALTER TABLE trigger runs, then the check refuses, and the
  savepoint takes the trigger's insert back (`t4.sql`, `ddl_log` empty on the patch).

## Side note - master bug found on the way (not the patch's)

A prepared ALTER TABLE that fails once reports "Table "PUBLIC"."T" does not exist" on
every later execution, on master and on the patch alike (`reexec2.py`, with
`alter table t alter b set default 'x', alter b to a` where A exists). The `catch` in
`AlterRelationNode::execute()` drops the DSQL relation (`METD_drop_relation`) and the next
execution finds `dsqlScratch->relation` empty (theory, from the message and source). The
patch makes more ALTER TABLE statements fail, so this shows up more, but it isn't the
patch's. Worth a screen of its own.

---

**Verdict: merge after fixes** - finding 1 (a two-line skip for arrays) and finding 2 (the
PR text); 3 to 5 as wanted.
