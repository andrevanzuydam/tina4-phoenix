# Review 1: character set handling in ALTER COLUMN TYPE

Trees: master `2711e1f3be` (PR 9479), 5.0 `f9fda6f18e` + `69ea6b0fb1` (PR 9480).
Method: source reading only. No engine was run for this review. "Read" means the code path was followed in source. "Theory" means the outcome is inferred and needs a run. Line numbers are in the patched trees; `m:` is master, `5:` is 5.0.

## Verdicts

| Tree | Verdict | Must be done first |
|---|---|---|
| master | **Merge after fixes** | 2 (QA test), 3 (NCHAR) |
| 5.0 | **Don't merge as it stands**; merge after fixes | 1 (capacity check), 2 (INTEGER to VARCHAR), 3 (NCHAR), and run test 4 (views) |

The core idea is right. `modifyField()` has the stored row in hand, so passing it in is better than searching `relation->rel_fields`. The crash and the lost character set are both fixed by it, and I found no way back into the null `resolved_type` through this path.

## Findings

### 1. HIGH, 5.0 only: the backport makes a data-loss ALTER reachable (read; run result is theory)

`5:src/dsql/DdlNodes.epp:4491` compares only characters: `newFld.dyn_charlen < origLen`. Master also compares bytes when the new character set is NONE or OCTETS (`m:DdlNodes.epp:5067-5079`, from `991799369b`, issue 5036, 2026-12-09). That commit is not in v5.0-release and not in this branch.

Until now, 5.0 ignored the character set in this statement, so the gap was not reachable this way. After the cherry-pick it is:

```sql
create table t (v varchar(10) character set utf8);
insert into t values ('žluťoučký');            -- 9 characters, 13 bytes
alter table t alter v type varchar(10) character set none;   -- accepted, 10 bytes
select v from t;                               -- string right truncation expected
```

The domain route already has this hole on 5.0. That is no reason to open a second one in a point release. Backport `991799369b` with this (the `checkUpdate()` part; the local temporary table part doesn't exist in 5.0).

### 2. HIGH, both: INTEGER to VARCHAR now contradicts an existing QA test, and can refuse statements that worked (read)

`m:DdlNodes.epp:11334,11346` and `5:8230,8242` pass `nullptr` when the column has no character set, so `ddl.cpp` (`m:287`, `5:291`) attaches the default one.

- **It breaks a test in both trees.** `tests/functional/table/alter/test_06.py` (`version >=3`, database UTF8) alters a TIMESTAMP to `varchar(50)` and expects `FIELD_CSET_ID 0`, `CSET_NAME NONE`. It will now get 4 / UTF8.
- **Long columns are refused.** `assign_field_length()` (`m:423`) multiplies by 4. In a UTF8 database `alter table t alter i type varchar(10000)` on an INTEGER column was accepted (10000 bytes) and now fails with the implementation limit error, because 40002 is over `MAX_COLUMN_SIZE` 32767.
- **Indexed columns can fail at commit (theory).** `5:src/jrd/idx.cpp:888` checks the key length. `varchar(600)` is 600 bytes in NONE and 2400 in UTF8, against a limit of about 2048 on an 8K page.
- **Stored bytes.** Applications that put arbitrary bytes into that NONE column get malformed string or transliteration errors after the change. External tables get a different record layout, 4 bytes per character (theory).

Judgement:
- **Master: right choice.** CREATE TABLE, ADD COLUMN and ALTER DOMAIN (`resolve(dsqlScratch)` at `m:5877`) all give the default, so ALTER COLUMN was the odd one out. Change the QA test in the same round and put it in the release notes.
- **5.0: take it out.** It isn't part of issue 4538, 9471 or 9472, and it changes the result of a common, valid statement in a point release. Always pass `&storedField`, with `charSetId = CS_NONE` when the column has none. The one cost: "rename, then INTEGER to VARCHAR" gives NONE instead of the UTF8 that 5.0.5 gives. If the maintainers want the default in 5.0 as well, it should be its own commit so that they can say so.

### 3. MEDIUM, both: NCHAR is still ignored, silently (read)

`m:ddl.cpp:275-281`, `5:ddl.cpp:279-285`. The "keep the stored one" branch tests `charSet` and `collate` but not `FLD_national`, and then clears the flag. NCHAR does name a character set (`NATIONAL_CHARACTER_SET` = ISO8859_1, `m:src/jrd/intl.h:86`).

```sql
create table t (v varchar(10) character set win1250);
alter table t alter v type nchar varying(12);   -- no error, V stays WIN1250
```

This is issue 4538 again under another spelling. It is older than this patch, but the patch copies it forward and makes it inconsistent: an INTEGER column altered to NCHAR now becomes ISO8859_1, because that path gets `nullptr`. On master, adding COLLATE also honours NCHAR.

The test matrix hid this. Its "to nchar" row expects nothing, shows `UTF8/UTF8/48` for all five builds, and was counted as good. The right result is `ISO8859_1/ISO8859_1/12`. The sentence "An ALTER that names a character set now changes it" in PR 9480 is not true until this is fixed.

Suggested shape, which also fixes 5:

```cpp
if (storedField && field->charSet.isEmpty() && !(field->flags & FLD_national))
{
	field->charSetId = storedField->charSetId;

	if (field->collate.isEmpty())
	{
		field->collationId = storedField->collationId;
		assign_field_length(...);
		return;
	}
}
```

### 4. MEDIUM, both; newly reachable by this statement on 5.0: a view over the column keeps the old collation id (read for 5.0; outcome is theory)

A view column stores its own `RDB$COLLATION_ID` for text (`5:9067-9068`, `m:12746-12747`). `modifyField()` updates only `RDB$FIELD_SOURCE` in the view's row (`5:8369-8373`, `m:11485-11489`). Collation ids are per character set, so the old id now means something else.

On 5.0, `MET_change_fields()` (`5:src/jrd/met.epp:1030-1037`) schedules a new format for every relation on that field source, the view included. `make_version` prefers the view's own collation id and validates the pair (`5:src/jrd/dfw.epp:6166-6196`).

```sql
create table t (v varchar(10) character set win1250 collate win_cz);  -- id 7
create view w as select v from t;
commit;
alter table t alter v type varchar(10) character set utf8;
commit;     -- expected: "Implementation of text subtype 1796 not located" for W
```

Worse when the id exists in both sets: UTF8 `UNICODE_CI` (3) altered to WIN1250 leaves the view on `PXW_PLK` (3), with no error. The domain route has the same defect today. Fix: when the character set changes, set `RFR2.RDB$COLLATION_ID` from the new column in that same MODIFY.

### 5. MEDIUM, master only, older than this patch: COLLATE without CHARACTER SET is refused (read)

Master's grammar allows COLLATE inside the type (`m:parse.y:5777-5789`). With a stored character set and only COLLATE given, both blocks in `ddl.cpp` are skipped (`m:275`, `m:287`), `charSetId` is still empty, and the collation is looked up under NONE (`m:345`).

```sql
create table t (v varchar(10) character set utf8);
alter table t alter v type varchar(20) collate unicode_ci;
-- COLLATION UNICODE_CI for CHARACTER SET NONE is not defined
```

The stored character set is now right there in `storedField`, so the fix is the snippet in 3. An INTEGER column with the same clause works after this patch, which makes the refusal look odder. 5.0 is not affected: its grammar has no COLLATE here (`5:parse.y:4349-4356, 4741-4751`).

### 6. LOW, both: a text column with a NULL character set id is treated as "no character set" (read; whether such rows exist is theory)

`hasCharSet` looks at `RDB$CHARACTER_SET_ID.NULL`, not at whether the old column was text. DSQL DDL in 2.5 through 6.0 always writes the id for text (`m:956-957`), so only very old databases could have NULL there. gbak keeps the NULL (`5:src/burp/backup.epp:3274`). Such a NONE column would be relabelled to the default set by `type varchar(20)`; before it stayed NONE. The 5.0 suggestion in 2 removes this too. On master, test the old type instead.

### 7. LOW, master: local temporary tables don't keep the character set (read, older than this patch)

`m:DdlNodes.epp:11739` calls `field->resolve(dsqlScratch)` with no stored field, although `lttField.charSetId` and `collationId` are available a few lines down. `alter table ltt alter v type varchar(12)` on a WIN1250 column gives the default set. A permanent or global temporary table keeps WIN1250. The new parameter makes this easy to fix; a follow-up is fine.

### 8. LOW, both: expression indexes are not rebuilt (theory)

`modifyLocalFieldIndex()` finds indexes through `RDB$INDEX_SEGMENTS` (`5:4926-4930`), and an expression index has none. Its stored key type stays the old character set (`idx_itype`, `5:src/jrd/btr.cpp:995`). After WIN1250 to UTF8, inserting Cyrillic into a column with an index on `upper(v)` should fail to transliterate while building the key. The domain route is the same. Newly reachable by this statement on 5.0. Test 7 settles it.

### 9. LOW, both: leftovers

- `textType` is copied from `storedField`, which never sets it (`m:ddl.cpp:280`, `5:284`), so the line always assigns 0. The old code did the same, because METD never sets it either. Later readers use `charSetId` and `collationId`, so nothing breaks. Drop the line or compute the real value.
- `field->flags &= ~FLD_national` goes away with 3.
- The function header still says "since we don't allow changes to those attributes" and speaks of "the correct old length" (`m:ddl.cpp:141-146`). That has been wrong since `11dec10f9f`. Rewrite it for `storedField`.
- In `ddl_proto.h` only the last parameter has a name. Harmless.
- A whole `dsql_fld` to carry two ids is heavy. A `const std::optional<...>` pair or a tiny struct would say more. Taste, not a blocker.
- 5.0: the `explicitCollation` branch from the cherry-pick (`5:8260`) can't be true there, since ALTER TYPE has no COLLATE. Keep it, to stay close to master.

## Answers to the questions

**1. Callers and gpre.** Only `modifyField()` passed `true` with a list to search; the package constant passed `true` with none. Every other caller of `resolve()` and `DDL_resolve_intl_type()` uses the default and behaves as before, because `nullptr` equals the old `false`. Reading `FLD.` and `RFR.` there is valid: it is inside the FOR body, both come from the fetched message, the earlier `MODIFY RFR` blocks are in other `else if` branches, and the same loop already reads `FLD.RDB$COLLATION_ID` for `origDom`. A second TYPE clause opens a new request and sees the first one's changes. (Read.)

**2. What differs.**

| Case | Effect of the patch |
|---|---|
| Binary blob | None: `resolve()` returns before the changed code |
| Text blob | A stored column is still refused by `checkUpdate()`. A computed one that names a new set now changes it on 5.0 |
| Array | Refused as before (`origDom.dyn_dtype = blr_blob`) |
| Column on a domain | Keeps the domain's set; a column-level collation wins over the domain's, as METD did |
| Domain as the new type | Different branch, unchanged |
| Computed, no type given | Unchanged: `defineComputed()` already set `charSetId`, so `resolve()` returns early, blobs too |
| Computed, type given | Stored set kept; INTEGER to text gets the default |
| NCHAR | Finding 3 |
| View | Can't be the target of ALTER TABLE; dependent views: finding 4 |
| Identity | Unaffected: must stay exact numeric |
| Relation-level collation | Kept, but moves from RFR to FLD. Engine and isql fall back to FLD |
| Global temporary table | Same code as a permanent one |
| Local temporary table | Finding 7 |
| Default NONE | INTEGER to VARCHAR stays NONE, no change |

**3. FLD_national and leftovers.** Findings 3 and 9.

**4. PackageNodes.epp.** Correct, and as far as I can read it changes nothing. `dsqlPass()` has already resolved the type (`m:PackageNodes.epp:608-609`), and that always sets `charSetId` for text, because the default character set name is never empty: a database created without one stores `NONE` (`m:src/jrd/ini.epp:785`, `797`). The second `resolve()` then returns early. With COLLATE, both versions take the normal path, as `charSet` was filled in by the first pass. NCHAR and binary types set the id too. So I found no SQL that crashes the old code. It would need an empty default character set. The commit should call this line cleanup, not a fix. (Read.)

**5. Follow-ups to `11dec10f9f`.**

| Commit | Needed in 5.0? |
|---|---|
| `991799369b` (issue 5036) | **Yes**, finding 1 |
| `120d2f6faa` (issue 8434, implicit collations after ALTER DOMAIN) | Not needed here. It repairs a nearby case and includes a grammar change |
| `0b49fa85e2` (issue 8601), `f8e6148327` | No, 6.0 only |

The `MODIFY RFR` block of the cherry-pick is present and needed. The one conflict was resolved correctly.

QA for 5.0: `core_5093_test.py` hard-codes `CHARSET: 0 NONE` for `B_ADDED_CHARSET` on versions below 6. It will now be UTF8, so that test fails until its version check changes. `gh_7924_1`, `gh_7924_2` and `core_1058_addi` are `>=6` and should be opened to 5.0.5.

**The existing 15-form script** prints results without an expected column, which is how the NCHAR row got through. It also always connects as UTF8 to a UTF8 database, and has no case for a view, NONE/OCTETS, a computed column, a constraint, an expression index, a default of NONE or COLLATE alone.

## Tests still wanted

Run each file with `isql -q -ch utf8 -user SYSDBA -i <file>`, with no `r.fdb` present. Save as UTF-8. Expected results are in the comments. Tests 1 to 8 are for both trees; 9 to 11 are master only.

```sql
-- 1_none_capacity.sql: finding 1
create database 'r.fdb' default character set utf8;
create table t (v varchar(10) character set utf8);
create table o (v varchar(10) character set utf8);
commit;
insert into t values ('žluťoučký');
insert into o values ('žluťoučký');
commit;
alter table t alter v type varchar(10) character set none;
alter table o alter v type varchar(10) character set octets;
commit;
-- expected: both ALTERs refused, "at least 40 characters"; both rows readable
select octet_length(v) from t;
select octet_length(v) from o;
select v from t;
```

```sql
-- 2_no_charset_source.sql: finding 2
create database 'r.fdb' default character set utf8;
create table t (i int, d date, b boolean, big int, ix int);
create index t_ix on t(ix);
commit;
insert into t values (1, date '2026-12-21', true, 2, 3);
commit;
alter table t alter i type varchar(12);
alter table t alter d type varchar(12);
alter table t alter b type varchar(5);   -- 6.0 only (issue 8945), 5.0 refuses it
commit;
-- accepted before the patch, implementation limit error after it
alter table t alter big type varchar(10000);
commit;
-- accepted before the patch, may fail with "key size" after it
alter table t alter ix type varchar(600);
commit;
rollback;
select r.rdb$field_name, f.rdb$character_set_id, f.rdb$field_length
from rdb$relation_fields r join rdb$fields f on f.rdb$field_name = r.rdb$field_source
where r.rdb$relation_name = 'T' order by r.rdb$field_position;
select * from t;
```

```sql
-- 3_nchar.sql: finding 3. Expected: 21 (ISO8859_1), length 12, in all three rows
create database 'r.fdb' default character set utf8;
create table t (a varchar(10) character set win1250, b varchar(10), c int);
commit;
alter table t alter a type nchar varying(12);
alter table t alter b type nchar varying(12);
alter table t alter c type nchar varying(12);
commit;
select r.rdb$field_name, f.rdb$character_set_id, f.rdb$field_length
from rdb$relation_fields r join rdb$fields f on f.rdb$field_name = r.rdb$field_source
where r.rdb$relation_name = 'T' order by r.rdb$field_position;
```

```sql
-- 4_view.sql: finding 4. Expected: both commits succeed, T and its view agree on the collation
create database 'r.fdb' default character set utf8;
create table t1 (v varchar(10) character set win1250 collate win_cz);
create view w1 as select v from t1;
create table t2 (v varchar(10) character set utf8 collate unicode_ci);
create view w2 as select v from t2;
commit;
insert into t1 values ('žába');
insert into t2 values ('žába');
commit;
alter table t1 alter v type varchar(10) character set utf8;
commit;
rollback;
alter table t2 alter v type varchar(10) character set win1250;
commit;
rollback;
select r.rdb$relation_name, c.rdb$character_set_name, l.rdb$collation_name,
       r.rdb$collation_id rfr_coll, f.rdb$collation_id fld_coll
from rdb$relation_fields r
join rdb$fields f on f.rdb$field_name = r.rdb$field_source
join rdb$character_sets c on c.rdb$character_set_id = f.rdb$character_set_id
left join rdb$collations l on l.rdb$character_set_id = f.rdb$character_set_id
  and l.rdb$collation_id = coalesce(r.rdb$collation_id, f.rdb$collation_id)
where r.rdb$relation_name in ('T1', 'W1', 'T2', 'W2') order by 1;
select * from w1;
select * from w2;
```

```sql
-- 5_domain_and_collation.sql. Expected: 51 (WIN1250), PXW_CSY for A, WIN_CZ for B
create database 'r.fdb' default character set utf8;
create domain d_win varchar(10) character set win1250 collate win_cz;
create table t (a d_win collate pxw_csy, b d_win);
commit;
insert into t values ('žába', 'žába');
commit;
alter table t alter a to a2, alter a2 type varchar(12), alter b set default 'x', alter b type varchar(12);
commit;
select r.rdb$field_name, f.rdb$character_set_id, l.rdb$collation_name
from rdb$relation_fields r
join rdb$fields f on f.rdb$field_name = r.rdb$field_source
join rdb$collations l on l.rdb$character_set_id = f.rdb$character_set_id
  and l.rdb$collation_id = coalesce(r.rdb$collation_id, f.rdb$collation_id)
where r.rdb$relation_name = 'T' order by r.rdb$field_position;
select * from t;
```

```sql
-- 6_computed.sql. Expected: C1 WIN1250, C2 UTF8, C3 follows its expression, B1 text UTF8, no crash
create database 'r.fdb' default character set utf8;
create table t (
  v varchar(10) character set win1250,
  c1 varchar(10) character set win1250 computed by (v),
  c2 varchar(10) character set win1250 computed by (v),
  c3 int computed by (1),
  b1 blob computed by ('x'));
commit;
insert into t (v) values ('žába');
commit;
alter table t
  alter c1 type varchar(12) computed by (v || 'a'),
  alter c2 type varchar(12) character set utf8 computed by (v || 'a'),
  alter c3 computed by (v || 'b'),
  alter b1 type blob sub_type text character set utf8 computed by (v || 'c');
commit;
select r.rdb$field_name, f.rdb$field_type, f.rdb$field_sub_type, f.rdb$character_set_id
from rdb$relation_fields r join rdb$fields f on f.rdb$field_name = r.rdb$field_source
where r.rdb$relation_name = 'T' order by r.rdb$field_position;
set blob all;
select * from t;
```

```sql
-- 7_expression_index.sql: finding 8. Expected: the INSERT works and each pair of counts matches
create database 'r.fdb' default character set utf8;
create table t (id int, v varchar(20) character set win1250);
create index t_x on t computed by (upper(v));
commit;
insert into t values (1, 'žába');
commit;
alter table t alter v type varchar(20) character set utf8;
commit;
insert into t values (2, 'Привет');
commit;
select count(*) from t where upper(v) = 'ŽÁBA' plan (t index (t_x));
select count(*) from t where upper(v) = 'ŽÁBA' plan (t natural);
select count(*) from t where upper(v) = 'ПРИВЕТ' plan (t index (t_x));
select count(*) from t where upper(v) = 'ПРИВЕТ' plan (t natural);
```

```sql
-- 8_default_none.sql. Expected: A 51, then 0 (NONE) for B and C; no crash
create database 'r.fdb';
create table t (a varchar(10) character set win1250, b varchar(10), c int);
commit;
alter table t alter a to a2, alter a2 type varchar(12),
  alter b to b2, alter b2 type varchar(12),
  alter c to c2, alter c2 type varchar(12);
commit;
-- text kept as NONE must stay NONE after the default changes
alter database set default character set utf8;
commit;
alter table t alter b2 type varchar(14);
commit;
select r.rdb$field_name, f.rdb$character_set_id, f.rdb$field_length
from rdb$relation_fields r join rdb$fields f on f.rdb$field_name = r.rdb$field_source
where r.rdb$relation_name = 'T' order by r.rdb$field_position;
```

```sql
-- 9_collate_only.sql, master: finding 5. Expected: UTF8 / UNICODE_CI, WIN1250 / WIN_CZ
create database 'r.fdb' default character set utf8;
create table t (a varchar(10), b varchar(10) character set win1250);
commit;
alter table t alter a type varchar(12) collate unicode_ci;
alter table t alter b type varchar(12) collate win_cz;
commit;
show table t;
```

```sql
-- 10_local_temporary.sql, master: finding 7. Connect without -ch. Expected: WIN1250 in the SQLDA
create database 'r.fdb' default character set utf8;
create local temporary table ltt (v varchar(10) character set win1250) on commit preserve rows;
commit;
alter table ltt alter v type varchar(12);
commit;
set sqlda_display on;
select v from ltt;
```

```sql
-- 11_package_constant.sql, master: question 4. Expected: no crash before or after the patch
create database 'r.fdb';
set term ^;
create package p as begin constant c varchar(5) = 'a'; constant n nchar(5) = 'a'; end^
commit^
alter package p as begin constant c varchar(10) = 'bb'; constant n nchar(10) = 'bb'; end^
commit^
create or alter package p as begin constant c varchar(12) collate none = 'cc'; constant n nchar(12) = 'cc'; end^
commit^
set term ;^
select p.c, p.n from rdb$database;
```
