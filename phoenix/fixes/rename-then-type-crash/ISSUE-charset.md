# Issue - posted 2026-12-18 as https://github.com/FirebirdSQL/firebird/issues/9472 (final text in ISSUE-posted-9472.md)

**Title:** ALTER TABLE with another clause before ALTER ... TYPE changes the column's character set to NONE

---

### Summary
In a UTF8 database, a column with no character set of its own uses UTF8. If one ALTER TABLE statement has another clause on that column before ALTER ... TYPE, the TYPE clause stores the column with character set NONE. Versions 3.0 to 5.0 do this without an error. Firebird 6.0 refuses the statement with an error about the column size.

### Environment
| Item | Value |
|---|---|
| Server version | `LI-V3.0.14.33856`, `LI-V4.0.7.3271`, `LI-V5.0.4.1812`, `6.0.0.2575` master `b84db08316` |
| Package | official Docker images `firebirdsql/firebird`; own build of master `b84db08316` |
| OS/CPU | Linux arm64 (Docker); macOS arm64 |
| ServerMode | Embedded |
| Client lib version | the same build |
| Connection | embedded |
| Driver/Version | isql |
| ODS/Page/Dialect/Charset | default / default / 3 / UTF8 |
| Non-default settings | none |

### Steps to reproduce
Delete `repro.fdb` before each run.
```sql
set bail on;
set list on;
create database 'repro.fdb' default character set utf8;
create table sb (id int, v varchar(1));
commit;
alter table sb alter v set default 'x', alter v type varchar(2);
commit;
select f.rdb$character_set_id cs_after, f.rdb$field_length bytes_after
from rdb$relation_fields r
join rdb$fields f on f.rdb$field_name = r.rdb$field_source
where r.rdb$relation_name = 'SB' and r.rdb$field_name = 'V';
insert into sb (id, v) values (1, 'éé');
```

### Expected result
The column keeps UTF8, as it does when ALTER ... TYPE is the only clause:
```
CS_AFTER                        4
BYTES_AFTER                     8
```
The INSERT succeeds.

### Actual result
3.0.14, 4.0.7 and 5.0.4:
```
CS_AFTER                        0
BYTES_AFTER                     2

Statement failed, SQLSTATE = 22001
arithmetic exception, numeric overflow, or string truncation
-string right truncation
-expected length 2, actual 4
```
6.0 master `b84db08316`:
```
Statement failed, SQLSTATE = 42000
unsuccessful metadata update
-ALTER TABLE "PUBLIC"."SB" failed
-New size specified for column "V" must be at least 4 characters.
```

### Affected versions
| Version (full) | Result |
|---|---|
| LI-V3.0.14.33856 | FAIL (character set becomes NONE) |
| LI-V4.0.7.3271 | FAIL (character set becomes NONE) |
| LI-V5.0.4.1812 | FAIL (character set becomes NONE) |
| 6.0.0.2575 master `b84db08316` | FAIL (statement refused) |

`alter table sb alter v type varchar(2)` alone keeps UTF8 on 5.0.4 and on master.

### Analysis
On 6.0 the check from #9430 (commit `991799369b`) refuses a change to NONE that makes the column shorter in bytes. Thus 6.0 does not damage the metadata, but the error is about the size and not about the character set.

On 5.0.4 the TYPE clause loses the character set even when it names one: `alter v set default 'x', alter v type varchar(2) character set utf8` also stores NONE. On master that form keeps UTF8.

### Workaround
Run ALTER ... TYPE in its own ALTER TABLE statement. On 6.0, naming the character set in the TYPE clause also works.

### Additional data
firebird-qa test: `tests/bugs/gh_MMMM_test.py` on [andrevanzuydam/firebird-qa:fix/type-clause-charset-test](https://github.com/andrevanzuydam/firebird-qa/tree/fix/type-clause-charset-test). It fails on master.

---
This text was prepared with AI help. I ran the test and checked all results. I take responsibility for this report and welcome constructive feedback.
